# Security policy

## Supported versions

Security fixes go into the latest release and the `main` branch. Before you report a problem, check that it occurs in the latest release.

## Report a vulnerability

Don't open a public issue for a security problem. Report it privately in one of these ways:

1. Use GitHub's private vulnerability reporting, which is the preferred way. On the repository's **Security** tab, click **Report a vulnerability**.
1. Send an email to kew@edbn.me with "OldMacDoc security" in the subject.

Include the following information:

- What you found.
- The steps to reproduce it.
- The macOS version and the app version.
- The impact that you expect.

You get an acknowledgment within 7 days and an update on the plan within 14 days. When a fix is released, you're credited, unless you ask not to be.

## Security model

This section describes what the app does, so that you can judge what counts as a vulnerability.

### Distribution and updates

Released builds are signed with a Developer ID, use the hardened runtime, and are notarized by Apple. Updates are delivered by Sparkle 2 over HTTPS. Each update must have a valid EdDSA signature that matches the public key in the app.

### Sandbox and permissions

The app isn't sandboxed, because it changes Apple's Dock preferences. It asks for Accessibility once, on first launch. It never asks for Screen Recording or Full Disk Access.

With Accessibility, the app does the following:

- Reads the windows of the app whose menu you open: their titles and whether they're minimized. The app uses this information to list and raise the windows.
- Opens, reads, and closes the menus of the apps on the dock in Apple's parked Dock. It does this when you open an app's menu and while your screen is off, to show each app's own items. It does it again to choose an item that you pick.
- Resizes maximized windows so that they end above the dock, when auto-hide is off.

The item titles that the app reads can include the names of recent files. The app stores them in `~/Library/Caches/OldMacDoc/apple-menus.json`, which only you can read, so that they're available after a restart. Turning off **App items in menus** stops the reading and deletes that file.

The app reads nothing else through Accessibility and sends nothing anywhere.

### Apple's Dock

The app writes `autohide`, `autohide-delay`, and `no-bouncing` in `com.apple.dock`. When a side of the main display is free, it also writes `orientation`, `tilesize`, and `magnification`. It restarts the Dock with `killall Dock`. It keeps the original values in `~/Library/Application Support/OldMacDoc/apple-dock-backup.json`.

### Crash recovery

If the app stops unexpectedly, a detached watchdog restores the backup. The watchdog is `/bin/sh` with a fixed script. It uses `/dev/null` for standard input and output, and inherits no file descriptors.

### Window information

The app reads the window list: owners, levels, and sizes, but never window contents or titles. It receives WindowServer window events through private SkyLight calls. These calls are read-only.

### Badges and background apps

The app reads each running app's Dock badge, and the records of apps still running in the background, from LaunchServices through private calls. These calls are read-only.

### Files

- Files dropped on the Trash are moved to the Trash with `FileManager.trashItem`.
- Files dropped on a folder in the dock are moved into it, or copied if they come from another disk or you hold Option. They never replace files already in the folder.
- The app lists the contents of the folders that you put in the dock.
- The app copies images that you choose as icons into its Application Support folder, and caches rendered icons in `~/Library/Caches/OldMacDoc`.

### Automation

Only when you choose **Empty Trash…**, the app runs `osascript` to ask Finder to empty the Trash. The first time, macOS asks for your permission.

### Network

The app connects to the network only for Sparkle's update checks. It has no telemetry, no analytics, and no account.

## What counts as a vulnerability

Examples of vulnerabilities:

- A way to make the app run or load code that it shouldn't.
- A way to make the app change preferences other than the Dock keys listed in [Apple's Dock](#apples-dock).
- A way to tamper with an update so that the app accepts it.
- A way to read or leak data that the app shouldn't access.
