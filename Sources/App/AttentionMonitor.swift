import AppKit

/// Tells the dock which apps want attention, the way Apple's Dock learns it.
///
/// `NSApp.requestUserAttention` sets the `LSWantsAttention` key on the app's LaunchServices record,
/// and AppKit clears it again when the app is activated, when the request is cancelled, or (for an
/// informational request) after a second. LaunchServices announces each change to its clients with
/// notification 0x233 (`kLSNotifyApplicationWantsAttentionChanged`), which is what Apple's Dock
/// bounces on. There's no public API for either, so the private LaunchServices functions are looked
/// up at runtime. They need no entitlement or permission: `lsappinfo listen` uses the same ones. If
/// they're ever unavailable, icons simply don't bounce for attention.
final class AttentionMonitor {
    /// Called on the main thread with an app's process id and whether it now wants attention.
    var onChange: ((pid_t, Bool) -> Void)?

    private typealias Callback = @convention(c) (Int, Double, UnsafeRawPointer?, UnsafeRawPointer?,
                                                 UnsafeRawPointer?, Int, UnsafeRawPointer?) -> Void
    private typealias Schedule = @convention(c) (Int, Callback, UnsafeRawPointer?, Int, CFRunLoop, CFString) -> UnsafeRawPointer?
    private typealias Modify = @convention(c) (UnsafeRawPointer?, Int, UnsafePointer<Int>?, Int, UnsafePointer<Int>?,
                                               UnsafeRawPointer?, UnsafeRawPointer?) -> Int32
    private typealias Unschedule = @convention(c) (UnsafeRawPointer?) -> Int32
    private typealias CopyItem = @convention(c) (Int, UnsafeRawPointer?, CFString) -> Unmanaged<CFTypeRef>?
    private typealias ASNForPID = @convention(c) (CFAllocator?, Int32) -> Unmanaged<CFTypeRef>?

    private struct Functions {
        let schedule: Schedule, modify: Modify, unschedule: Unschedule?, copyItem: CopyItem, asnForPID: ASNForPID

        static let shared: Functions? = {
            let path = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/LaunchServices"
            guard let ls = dlopen(path, RTLD_LAZY),
                  let schedule = dlsym(ls, "_LSScheduleNotificationFunction"),
                  let modify = dlsym(ls, "_LSModifyNotification"),
                  let copyItem = dlsym(ls, "_LSCopyApplicationInformationItem"),
                  let asnForPID = dlsym(ls, "_LSASNCreateWithPid") else { return nil }
            return Functions(schedule: unsafeBitCast(schedule, to: Schedule.self),
                             modify: unsafeBitCast(modify, to: Modify.self),
                             unschedule: dlsym(ls, "_LSUnscheduleNotificationFunction").map { unsafeBitCast($0, to: Unschedule.self) },
                             copyItem: unsafeBitCast(copyItem, to: CopyItem.self),
                             asnForPID: unsafeBitCast(asnForPID, to: ASNForPID.self))
        }()
    }

    /// LaunchServices' default session (`kLSDefaultSessionID`).
    private static let session = -2
    private static let wantsAttentionChanged = 0x233
    private static let wantsAttentionKey = "LSWantsAttention" as CFString
    private var notification: UnsafeRawPointer?

    /// Starts listening. Returns false if the private functions aren't there.
    @discardableResult
    func start() -> Bool {
        guard notification == nil, let ls = Functions.shared else { return notification != nil }
        // The callback can't capture: the monitor comes back as its context.
        let callback: Callback = { code, _, info, asn, context, _, _ in
            guard code & 0xFFFF_FFFF == AttentionMonitor.wantsAttentionChanged, let context, let asn,
                  let info = info.map({ Unmanaged<CFTypeRef>.fromOpaque($0).takeUnretainedValue() }) as? [String: Any],
                  let wants = info["LSWantsAttention"] as? Bool else { return }
            let monitor = Unmanaged<AttentionMonitor>.fromOpaque(context).takeUnretainedValue()
            guard let pid = monitor.pid(of: asn) else { return }
            monitor.onChange?(pid, wants)
        }
        notification = ls.schedule(Self.session, callback, UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque()), 0,
                                   CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        guard let notification else { return false }
        var codes = [Self.wantsAttentionChanged]
        _ = ls.modify(notification, codes.count, &codes, 0, nil, nil, nil)
        return true
    }

    func stop() {
        if let notification { _ = Functions.shared?.unschedule?(notification) }
        notification = nil
        onChange = nil
    }

    deinit { stop() }

    /// Whether the app with this process id wants attention now (for apps that asked before we started).
    func wantsAttention(_ pid: pid_t) -> Bool {
        guard let ls = Functions.shared, let asn = ls.asnForPID(nil, pid)?.takeRetainedValue() else { return false }
        let value = ls.copyItem(Self.session, UnsafeRawPointer(Unmanaged.passUnretained(asn).toOpaque()), Self.wantsAttentionKey)
        return (value?.takeRetainedValue() as? Bool) ?? false
    }

    private func pid(of asn: UnsafeRawPointer) -> pid_t? {
        guard let ls = Functions.shared else { return nil }
        let value = ls.copyItem(Self.session, asn, "pid" as CFString)
        return (value?.takeRetainedValue() as? NSNumber).map { pid_t($0.int32Value) }
    }
}
