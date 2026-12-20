import Foundation

/// Apps that Apple's Dock shows as "Running in Background" (macOS 27): an app that has quit while work it
/// started still runs (a helper, an updater, a child process). LaunchServices keeps the quit app's record,
/// marked as exited with work remaining, until that work ends, and Apple's Dock keeps its tile where it
/// was for as long: a faint light under it and "Running in Background" under its name. NSWorkspace
/// forgets the app as soon as its own process is gone, so these come from LaunchServices.
///
/// An app that stays open with no windows, or one that turns itself into an agent before it quits, is
/// not one of these: Apple's Dock shows the first as running and drops the second.
enum BackgroundApps {
    struct App: Equatable {
        var bundleID: String?
        var path: String
        var name: String?
        var id: String { bundleID ?? path }
    }

    /// LaunchServices' keys, as `lsappinfo` and Apple's Dock read them.
    static let includeExitedKey = "LSApplicationCopyMatchingApplicationsIncludeExitedApplicationsKey"
    static let exitedWithWorkKey = "LSApplicationExitedButHasRemainingCoalitionPIDsOrNonForegroundChildrenApplicationsKey"
    static let typeKey = "ApplicationType"
    static let pathKey = "LSBundlePath"
    static let bundleIDKey = "CFBundleIdentifier"
    static let nameKey = "LSDisplayName"
    /// The type of an app that has a place in the Dock (agents are "UIElement", daemons "BackgroundOnly").
    static let foregroundType = "Foreground"
    static let infoKeys = [typeKey, pathKey, bundleIDKey, nameKey, exitedWithWorkKey]

    /// The apps among LaunchServices' records that Apple's Dock shows as running in the background:
    /// Dock apps (not agents or helpers) that have quit with work still running. An app opened again since
    /// (its bundle identifier or path is in `running`) is just running, and each app is listed once.
    static func apps(in records: [[String: Any]], running: Set<String> = []) -> [App] {
        var result: [App] = []
        var seen = Set<String>()
        for record in records {
            guard record[typeKey] as? String == foregroundType,
                  AppBundleInfo.flag(record[exitedWithWorkKey]),
                  let path = record[pathKey] as? String, path.lowercased().hasSuffix(".app") else { continue }
            let app = App(bundleID: record[bundleIDKey] as? String, path: path, name: record[nameKey] as? String)
            let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
            guard !(app.bundleID.map(running.contains) ?? false), !running.contains(standardized),
                  seen.insert(app.id).inserted else { continue }
            result.append(app)
        }
        return result
    }

    /// The order of the apps that aren't kept in the dock: the running ones as given, and each app running
    /// in the background where its tile was, just after the nearest tile before it that's still there.
    /// One that wasn't on the dock goes at the end.
    static func order(running: [String], background: [String], previous: [String]) -> [String] {
        var result = running
        let fresh = background.filter { !previous.contains($0) && !running.contains($0) }
        for (i, id) in previous.enumerated() where background.contains(id) && !result.contains(id) {
            let after = previous[..<i].last { result.contains($0) }.flatMap { result.firstIndex(of: $0) }
            result.insert(id, at: after.map { $0 + 1 } ?? 0)
        }
        return result + fresh
    }

    /// The line Apple's Dock shows under the app's name, in the user's language where it has it.
    static func label(dockPath: String = "/System/Library/CoreServices/Dock.app") -> String {
        let english = "Running in Background"
        guard let bundle = Bundle(path: dockPath) else { return english }
        let value = bundle.localizedString(forKey: "RUNNING_IN_BACKGROUND", value: nil, table: "Localizable")
        return value.isEmpty || value == "RUNNING_IN_BACKGROUND" ? english : value
    }
}
