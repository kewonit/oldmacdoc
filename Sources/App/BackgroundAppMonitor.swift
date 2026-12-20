import Foundation

/// LaunchServices' records of apps that have quit with work still running (see `BackgroundApps`).
/// Private calls, looked up at runtime like the badges': if they're missing, no app is ever shown as
/// running in the background.
final class BackgroundAppMonitor {
    /// The records marked as exited with work remaining, with `BackgroundApps.infoKeys`.
    private(set) var records: [[String: Any]] = []
    /// Called when the records change, other than from `refresh()`.
    var onChange: (() -> Void)?

    private typealias CopyMatching = @convention(c) (Int32, CFDictionary?) -> Unmanaged<CFArray>?
    private typealias CopyInfo = @convention(c) (Int32, CFTypeRef, CFArray?) -> Unmanaged<CFDictionary>?
    private let copyMatching: CopyMatching?
    private let copyInfo: CopyInfo?
    private var timer: Timer?

    init() {
        let ls = dlopen("/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/LaunchServices", RTLD_LAZY)
        copyMatching = dlsym(ls, "_LSCopyMatchingApplications").map { unsafeBitCast($0, to: CopyMatching.self) }
        copyInfo = dlsym(ls, "_LSCopyApplicationInformation").map { unsafeBitCast($0, to: CopyInfo.self) }
    }

    deinit { timer?.invalidate() }

    /// Reads the records now (a launch or a quit may have changed them; one LaunchServices query, plus
    /// one for each app it finds). Returns whether they changed.
    @discardableResult
    func refresh() -> Bool {
        let next = read()
        // LaunchServices says nothing when the remaining work ends, so look again each second until it has.
        if next.isEmpty {
            timer?.invalidate()
            timer = nil
        } else if timer == nil {
            let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                guard let self, self.refresh() else { return }
                self.onChange?()
            }
            t.tolerance = 0.3
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
        guard !(next as NSArray).isEqual(to: records) else { return false }
        records = next
        return true
    }

    private func read() -> [[String: Any]] {
        guard let copyMatching, let copyInfo else { return [] }
        // Only the records of apps that have exited with work remaining (quit apps are left out unless asked for).
        let query = [BackgroundApps.includeExitedKey: true, BackgroundApps.exitedWithWorkKey: true] as CFDictionary
        guard let asns = copyMatching(-2, query)?.takeRetainedValue() as? [CFTypeRef] else { return [] }
        let keys = BackgroundApps.infoKeys as CFArray
        return asns.compactMap { copyInfo(-2, $0, keys)?.takeRetainedValue() as? [String: Any] }
    }
}
