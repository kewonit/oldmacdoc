# Testing

This page describes how to test OldMacDoc and records the results of testing on macOS 27.0.1.

## Run the unit tests

`make test` runs the XCTest suite in `Tests/`. The suite covers plate detection, the retro finish, magnification, shelf geometry, and parking and restoring Apple's Dock. One test runs the real crash watchdog against a throwaway preferences domain.

CI runs the suite on every push and pull request.

## Drive a Debug build

Debug builds listen for commands, so you can drive the dock without moving the real pointer. Release builds don't include these commands.

To send a command, post a distributed notification:

```swift
DistributedNotificationCenter.default().postNotificationName(
    .init("com.kewonit.oldmacdoc.debug"), object: "pointer 760", userInfo: nil, deliverImmediately: true)
```

`scripts/website/send.swift` sends commands the same way. It joins its arguments into one command, for example `send hold on`.

In the tables, `x` and `y` are screen points.

### Pointer and dock

| Command | Effect |
| --- | --- |
| `pointer <x>` | Hovers at `x`. The pointer stays there until you send `pointer` with no value. |
| `hold on`, `hold off` | Ignores the real mouse and rests the dock. While the hold is on, real clicks pass through the dock. The hold ends by itself after a minute. Always end with `hold off`. |
| `press <x>` | Shows the pressed state of the icon at `x`. |
| `poof <x>` | Plays the puff animation at `x`. |
| `click <tile-id>` | Sends a plain click to a tile. |
| `drop <x> <paths>` | Drops files on the dock at `x`, as if you dragged them there. Separate paths with `\|`. |
| `reveal`, `hide` | Shows or hides the dock. |
| `autohide on`, `autohide off` | Turns **Hide automatically** on or off. |
| `keep <bundle-id> on`, `keep <bundle-id> off` | Turns **Keep in Dock** on or off for an app. |

### Menus

| Command | Effect |
| --- | --- |
| `menu <x>` | Opens the menu of the icon at `x` for 2 seconds. |
| `menu <tile-id> [press\|sticky]` | Opens a tile's menu, as a right-click would, until it's closed. Use `::separator` as the tile ID for the separator. With `press`, the button stays down until `menu-release`. With `sticky`, the menu stays open. |
| `menu-move <x> <y>` | Moves the pointer in the menu, as with a held button. |
| `menu-release <x> <y>` | Releases a held button. |
| `menu-key <key>` | Presses a key in the open menu: `down`, `up`, `left`, `right`, `return`, `esc`, or a letter. |
| `menu-option on`, `menu-option off` | Holds or releases Option while the menu is open. |
| `menu-choose <title>/<title>` | Chooses a row, through submenus. |
| `menu-choose-dry <title>/<title>` | Highlights a row, through submenus, without choosing it. |
| `menu-close` | Closes the menu. |
| `apple-items on`, `apple-items off` | Turns **App items in menus** on or off. |
| `apple-read` | Reads every app's menu from Apple's Dock now, as OldMacDoc does while the screen is off. In the dump, `appleMenuResults` shows the result of each read, and `appleMenusRemembered` shows which menus are remembered. |

### Stacks

| Command | Effect |
| --- | --- |
| `stack <folder-name> [fan\|grid\|list]` | Opens a stack, optionally in the given view. |
| `stack-open <item-name>` | Opens an item in the open stack. |
| `stack-close` | Closes the open stack. |
| `add-stack <path>` | Adds a folder to the dock. |

### Appearance and settings

| Command | Effect |
| --- | --- |
| `style clear`, `style frosted`, `style smoke` | Sets the shelf. |
| `finish off`, `finish subtle`, `finish full` | Sets the icon finish. |
| `size <points>` | Sets the icon size. |
| `add-desktop left`, `add-desktop right` | Sets the side for Mission Control's Add Desktop button (+). This moves Apple's parked Dock to the other edge. |
| `appearance light`, `appearance dark` | Sets the appearance for OldMacDoc only. With no value, OldMacDoc follows the system appearance again. |
| `panel`, `panel off` | Opens or closes the settings panel. |
| `about` | Opens the About window. |

### Diagnostics

These commands write files to your temporary folder, `$(getconf DARWIN_USER_TEMP_DIR)`.

| Command | Effect |
| --- | --- |
| `dump` | Writes the dock's menu, stack, and window state to `oldmacdoc-dump.json`. `appleMenuOpens` is the number of times Apple's menu has been opened. |
| `stats` | Appends the frame pacing since the last `stats` to `oldmacdoc-stats.txt`. |
| `clearance sweep` | Checks every window again, as turning off auto-hide does. |
| `clearance dump` | Writes the watched windows, the dock's band, and the action taken on each window to `oldmacdoc-clearance.json`. |

## Capture the dock window

To capture the dock window by itself, use `screencapture -l <window-id>` together with the commands.

## Trace window events

To log window events, set `OLDMACDOC_TRACE` in the environment of a Debug build. The build writes each window event that it receives, and what it did to keep windows clear of the dock, to standard error.

## Test window clearance with Accessibility

macOS treats each Debug build as a new binary, so a Debug build usually doesn't have Accessibility permission and doesn't resize windows. To test window clearance without allowing each build:

1. Save the frames of the windows that are open. The test shortens every maximized window on the current Space.
1. Compile these files with `-D DEBUG`, together with a small `main.swift`:
   - `Sources/Core/DockClearance.swift`
   - `Sources/App/AX.swift`
   - `Sources/App/DockClearanceController.swift`

   In `main.swift`, create an `AccessibilityAccess` with `isTrusted`, create a `DockClearanceController` with `wanted = true`, and call `NSApplication.shared.run()`.
1. Run the binary from a terminal that has Accessibility permission.
1. When you finish, restore the saved window frames.

## Results on macOS 27.0.1

### Apple's Dock

These results were verified on a real Mac:

- After a clean quit (SIGTERM) and after a crash (`kill -9`), the watchdog restored the exact original keys.
- After a real Option-Command-D press, OldMacDoc parked Apple's Dock again faster than a 10 ms sampler could detect. Apple's Dock didn't appear. Quitting still restored the original settings.
- With the pointer resting on the bottom edge for 4 seconds, and with a drag held on the edge, only one dock was visible.
- At launch, Apple's Dock is parked about 80 ms before OldMacDoc's dock appears.

A unit test runs the real watchdog script against a throwaway preferences domain.

### Pointer input without permissions

Synthetic mouse events confirmed that these features work: hover magnification, labels, the context menu, drag to reorder (including dragging back to the starting point), and the auto-hide reveal and hide. On macOS 27, monitoring global mouse-moved events doesn't need Accessibility permission.

### Rendering

- OldMacDoc draws every frame from a display link, so motion stays even regardless of how often pointer events arrive.
- All geometry for a frame is applied in one transaction with implicit animations off. This includes the icons, the floor and its outline, reflections, the separator, and the blur behind the glass. As a result, no part drifts apart from the rest or flickers.
- Magnification eases in and out over 0.145 s. Tracking inside the dock is direct.
- Reorders slide from where the icons were drawn (FLIP). Arriving apps grow and fade in. Departing apps shrink and fade out.
- The blur mask is a stretchable image. It's redrawn only when the shelf's height or slant changes.

### Motion compared with Apple's Dock

Motion follows Apple's Dock, measured frame by frame on macOS 27.0.1 at 120 Hz. The timings and curves are in `Sources/Core/DockMotion.swift`, with unit tests. These results were recorded the same way in a Debug build:

- **Reveal:** The dock appears after the pointer rests on the edge for `autohide-delay`, which is 0.2 s when it isn't set. Moving along the edge restarts the wait. The first frame came 0.23 s after the pointer stopped. On Apple's Dock, it came after 0.224 s. A drag still reveals the dock at once.
- **Slides:** Slides take 0.2 s × `autohide-time-modifier` and use Apple's two curves. Over 53 px of travel, the show curve fitted Apple's within 1.0 px and the hide curve within 0.3 px. The dock travels its visible height. It starts down about 25 ms after the pointer leaves, with no hide delay. Apple's Dock starts down after 30–40 ms. If the dock is sent back during a slide, it turns around from where it is. The label appears once the dock is up and disappears as the dock starts down.
- **Magnification:** Icons grow on a smoothstep curve over 0.145 s, with an RMS error of 0.34%, and shrink the same way. Neighbors make room for an arriving app in about 0.29 s and close up after a departing app in about 0.31 s.
- **Launch bounce:** The icon hops 0.29 × its height every 0.70 s until the app finishes launching. The current hop then lands.
- **Attention bounce:** Apps that request attention bounce as in Apple's Dock.
  - Each group has three hops of 1.07, 0.53, and 0.27 × the icon height, over 0.50, 0.33, and 0.22 s.
  - Groups repeat every 2 s while the app requests attention. A group that has started finishes.
  - On a 44 px icon, the hops were within 0.4 px of Apple's.
  - An informational request produced one group.
  - A critical request repeated until the app was activated. The group in progress then finished, and no new group started.
  - With the dock hidden, the icon rises out of the screen edge as in Apple's Dock, showing 54, 20, and 4 px. Apple's Dock, scaled to 44 px, showed 52, 19, and 3 px.
  - OldMacDoc reads attention requests from LaunchServices, as Apple's Dock does. See `AttentionMonitor`.
- **Menus and stacks:** Menus fade out over 0.22 s, within 0.6% of Apple's curve. Fans spring out with about 8% overshoot, and their labels fade in afterward. Fans close in 0.2 s. Grids zoom out of the tile in 0.2 s and back into it in 0.15 s. The Grid's starting scale of 0.1 is an estimate.
- **Not checked in the app:** Pushing into the edge while the pointer is pinned there, which is covered by a unit test, and the slide during a drag reorder.

### Performance

- At idle, CPU use is 0.0%. The display link pauses once everything settles.
- While the pointer sweeps the dock at 120 Hz, CPU use is about 4–6% in a Debug build.
- The physical memory footprint is about 85 MB with about 30 icons cached at 512 px.
- WindowServer also uses CPU while the dock animates:
  - At 120 Hz, WindowServer used about 45% of a core on a 14-inch MacBook Pro with macOS 27, and about 22% during auto-hide slides.
  - A 10 pt square animating in a small window at 120 Hz used the same amount: 46%, or 27% at 60 Hz. The cost comes from compositing at that rate, not from what the dock draws.
  - Hiding every layer group didn't change the cost, and neither did removing the per-frame shape masks.
- Frame pacing, measured with `stats`: Auto-hide slides run at a steady 120 fps. While you hover, frames follow the pointer about 4 ms after it moves, or 8 ms at the 95th percentile.
- After a finish change, a cold render of 21 icons took about 4.5 CPU-seconds in a Debug build. This happens once per finish level. Changing the shelf doesn't render any icons.

### Full screen

The dock's panel isn't marked `.fullScreenAuxiliary`, so the system keeps it off full-screen Spaces. A check of window bounds can't tell full screen from a zoomed window on displays with a notch, so OldMacDoc doesn't use one.

### Plate detection

On the test Mac, 23 of 25 third-party apps include a legacy `.icns` file, which OldMacDoc uses first. Designed light squircle icons, such as those of Slack, Chrome, VS Code, and Figma, have the same color as a light plate. For this reason, detection is deliberately conservative. Don't advertise plate removal until it has been checked against real apps with plates.

### Both docks

A real app that requests attention no longer reveals Apple's parked Dock. OldMacDoc bounces the icon instead, unless the user had turned on `no-bouncing` themselves. Without `no-bouncing`, Apple's bouncing icon was verified to appear. A slower `autohide-time-modifier` didn't prevent it, so OldMacDoc doesn't use one.

### Mission Control

In both auto-hide modes, only one dock shows. This was checked at 80, 180, and 400 ms into Mission Control and right after it closed. With the pointer on the bottom edge during Mission Control in auto-hide mode, OldMacDoc's dock stayed down.

### Window clearance with auto-hide off

These results were tested with TextEdit, Chrome, Slack, WhatsApp, Claude, and a terminal, using the controller run from a terminal:

- Window > Zoom, Fill, Left, Right, Bottom, Bottom Left, and Bottom Right end at the top of the dock. On a 982 pt display with the resting icons 61 pt up, the bottom of the window is at 921. Window > Top isn't changed.
- Choosing Zoom or Fill again puts the window back where it was.
- Filled windows that were already open were shortened as soon as the controller started.
- When the dock grew, shortened windows moved up with it, four times in a row, and no app was excluded. When the dock shrank, the windows didn't change.
- Changes made while Mission Control was open waited until it closed.
- With auto-hide on, Fill wasn't changed.
- Fill and tiling animate the frame in about 40 steps over 0.3 s. WindowManager sets the tiled frame again if the frame changes within about 0.6 s of the start:
  - A change 0.45 s after the menu command, or 0.585 s after the animation's first frame, was reverted.
  - A change 0.6 s or more after the command was kept.
  - AppKit's Zoom has no animation and no such hold.
- Pressing the green button through Accessibility (`kAXZoomButtonAttribute`) enters full screen, as a click does. On the test display, which has a notch, that window's frame is the same as a filled window's frame (0, 33, 1512 × 949), and `AXFullScreen` is true. For a filled window, `AXFullScreen` is false.

These cases weren't checked in a real app:

- Double-clicking the title bar, and dragging a window to an edge to tile it. These need the real pointer. They run the same Fill and tile commands as the menu.
- Resizing a window by hand into the dock. The rule is covered by a unit test.
- **Tiled windows have margins**. This setting was off on the test Mac. A unit test covers it with an 8 pt gap.

### Quit and reopen

Quitting and opening OldMacDoc again within a second, as an update's relaunch does, keeps Apple's Dock parked with exactly one watchdog. Before this was fixed, a leftover watchdog restored Apple's Dock while the new copy ran.

### App items in menus

These results were tested in 1.2.5 and 1.2.7, on a real Mac with a build signed to keep Accessibility. From 1.2.7, OldMacDoc also reads Apple's menu each time a menu opens.

- In 1.2.5, right-clicking apps, an app that wasn't running, the Trash, and the separator never opened Apple's menu. `appleMenuOpens` stayed 0, both with nothing remembered and after a full read.
- From 1.2.7, opening an app's menu opens Apple's menu once. `appleMenuOpens` increases by one, and `appleMenuResults` shows the read. The Trash and the separator still never open Apple's menu.
- With the display asleep (`pmset displaysleepnow`), all 19 apps were read, in about 50 ms each.
- When the display woke 2 s into the reading, every read that opened Apple's menu happened before the wake, and the next read was skipped.
- When the display woke and slept again during the reading, the reading started over and finished.
- When reading started while the screen was visible, nothing was read.
- The screen saver posted `com.apple.screenIsLocked` when it started, because the Mac locked. When the screen saver was ended by killing it, no stop or unlock notification was posted. For this reason, OldMacDoc asks macOS for the screen state before each read.
- With **App items in menus** off, menus had no app items and nothing was read while the display was asleep.
- With Apple's Dock parked on the left, reading worked the same way.
- With auto-hide off, on all three shelves, and with keyboard navigation, menus didn't change.
- Without Accessibility, menus had no app items and nothing was read.
- With a paused app (`kill -STOP`), the menu opened at once and kept the keyboard. **Application Not Responding** and **Force Quit** appeared in place about 3 s later.
- **Open at Login** pressed twice in a row took effect both times.
- Not checked: VoiceOver, and reading while the Mac is locked rather than with the display asleep.

### Known limits

- When a display is connected or disconnected, macOS can show its Dock briefly while it rearranges the displays.
- With auto-hide off, a maximized window first fills the screen and then moves up above the dock. OldMacDoc can't make room before macOS sizes the window.
- In full-screen apps, neither dock appears. Apple's Dock is parked, and OldMacDoc's dock stays off full-screen Spaces. Showing OldMacDoc's dock there needs full-screen detection that's tested on a real full-screen app.
- In Mission Control and App Exposé, macOS still shows its own Dock as a strip on the side edge where it's parked. Hiding it completely would need private SkyLight calls that take over the frontmost process, so OldMacDoc doesn't do this.

### Not yet checked by hand

- OldMacDoc's dock staying on screen and appearing in Mission Control (`.stationary`, with Apple's Dock on a side edge). Unit tests cover only the parking. Check it with F3 and App Exposé, in both auto-hide modes.
- Show Desktop on macOS 27. Its launch arguments no longer work, and the trigger needs a real key or gesture.
