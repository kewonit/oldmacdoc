# Contributing to OldMacDoc

This guide describes how to set up the project, the rules that changes must follow, and how to submit a change.

These contributions are welcome:

- Bug reports and bug fixes.
- Performance improvements.
- Accessibility improvements.
- Changes that bring the dock closer to the original 3D glass Dock.

For a change larger than a small fix, open an issue first to agree on the approach.

## Project rules

- **Don't add third-party or Apple artwork to the app.** The app restyles app icons at runtime, on the user's Mac. It draws the shelf, the Trash, the indicators, and all other art in code. Don't commit app icons or images extracted from macOS. The website is the only exception: its screenshots show a real dock, so they include other apps' icons.
- **Don't add permissions.** The app asks only for Accessibility. It doesn't ask for Screen Recording or Full Disk Access. If a feature needs another permission, the feature must be optional and off by default. Discuss it in an issue first.
- **Always restore Apple's Dock.** Back up any change to `com.apple.dock`, and restore it when the app quits, when it crashes (through the watchdog), and from older backups. Add a test for the change.
- **Give private APIs a fallback.** The app loads a few private SkyLight and LaunchServices calls at runtime. A new private call must fail safely when its symbol is missing. Document the reason for the call in the code.
- **Use no CPU when idle.** When the pointer is away from the dock, the app must use close to 0% CPU. Stop timers and display links when nothing is moving.
- **Follow the code of conduct.** Everyone who takes part must follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Set up the project

### Requirements

- macOS 14 Sonoma or later.
- Xcode 16 or later.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen).

### Build and run

```sh
brew install xcodegen
git clone https://github.com/kewonit/oldmacdoc.git
cd oldmacdoc
make project         # Generate OldMacDoc.xcodeproj from project.yml.
make test            # Run the unit tests.
make run             # Build and run a Debug build, signed ad hoc.
make icon            # Redraw the app icon from the shelf art. Run this only after you change that art.
make dmg-background  # Redraw the disk image background from the shelf art.
```

The Xcode project is generated and isn't checked in. To change targets, build settings, or resources, edit `project.yml` and run `make project` again.

### Restore your Dock after debugging

While the app runs, it parks Apple's Dock. It turns on auto-hide, sets a very long reveal delay, and turns off bouncing. If a side edge of the main display is free, it also moves Apple's Dock to that edge at its smallest size. The app restores Apple's Dock when you quit from the menu bar icon.

If a debugging session leaves Apple's Dock parked, follow the steps in [Troubleshooting](README.md#apples-dock-stays-hidden).

The app keeps your original values in `~/Library/Application Support/OldMacDoc/apple-dock-backup.json` until it restores them.

### Drive the dock without the mouse

Debug builds accept commands through a distributed notification. Use them to test visual changes without moving the real pointer. For the list of commands, see [Testing](docs/TESTING.md).

## Project layout

- `Sources/Core`: Logic with no UI, including Dock parking, the icon engine, plate detection, layout math, and shelf geometry. The unit tests compile this folder. Put new logic here when you can, and add a test.
- `Sources/App`: The dock window and view, the model, the menu bar item and its settings panel, and the WindowServer monitor.
- `Tests`: XCTest unit tests. Run them with `make test`.
- `docs`: Design notes, testing notes, and the release process.
- `scripts`: Tools for releases, the disk image, the app icon, and the website.
- `website`: The project website, in plain HTML and CSS with no build step. Its screenshots show the running app: your own dock on a transparent background. To regenerate them, run `scripts/website/capture.sh` while a Debug build runs (`make run`). The script needs `cwebp`, which you can install with `brew install webp`.

## Code style

- Use Swift with 4-space indentation and lines of up to about 130 characters. See `.editorconfig`.
- Match the surrounding code. Prefer small, focused types. Keep platform calls out of `Sources/Core` so that the code there stays testable.
- Write comments that explain why the code does something, not what it does. Add doc comments to anything that isn't obvious, especially workarounds for macOS behavior. Note the macOS version where you saw the behavior.
- Don't force-unwrap, except where a failure is a programming error.
- Treat new warnings as bugs. The build must stay free of warnings.

## Tests

Run `make test` before you open a pull request. CI runs the same tests and a universal Release build on every push and pull request.

Some UI behavior can't be covered by unit tests, such as Mission Control or the auto-hide slide. For these changes, describe what you checked in the pull request, and include the macOS version. For visual changes, add screenshots or a short screen recording.

## Commits and pull requests

- Keep each pull request to one topic.
- Write a commit message with a short imperative subject line of up to about 72 characters, a blank line, and a body that explains what changed and why.
- For user-visible changes, update `CHANGELOG.md` under the unreleased version. If behavior changes, update the docs.
- Fill in the pull request template, including how you tested.

## License

By contributing, you agree that your contributions are licensed under the project's [MIT License](LICENSE).
