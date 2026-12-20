# Design and behavior

This page describes what OldMacDoc does and why.

## Shelf

The shelf recreates the 3D Dock from Mac OS X. There are three styles:

- **Clear Glass:** The shelf from Mac OS X 10.5 to 10.7. It has a two-band gray floor, a dark seam, a bright 3 px front line, blue-white blob indicators on the floor, and the receding striped separator before the Trash.
- **Frosted:** The shelf from OS X 10.8. It has a smooth, cool floor over a blur, a 1 px white line, a 3 px opaque lip with white bar indicators, and a thin groove separator.
- **Smoke:** A dark variant of the 10.8 shelf. Apple never shipped it: the bottom Dock in OS X 10.9 wasn't dark.

The floor is a trapezoid with a fixed front-corner overhang of `12 + ceil((h − 17) / 2)`. Its ends keep the same slant at any dock width, and the floor widens with magnification.

The floor is drawn once into a small image. The middle column of that image stretches to the dock's width (`contentsCenter`). As a result, a frame of magnification or sliding only moves layers, and nothing is redrawn.

## Icons and reflections

- Icons stand on the floor and never cover the front line.
- Reflections are 1:1 mirror images, clipped at the front line. On Clear Glass, they fade toward the front, as on Leopard.
- The fade and the shelf's reflection opacity are part of each reflection image, and the clip is a plain rectangle, so no masks are needed.
- Each icon has a soft contact shadow.
- Tiles are about 1 pt apart, as on the original.

## Apps opening and quitting

- An app that opens grows into the dock from nothing over 0.30 s.
- An app that quits shrinks away in place over 0.33 s. Its neighbors slide to close the gap.
- An app that you drag off the dock disappears at once in a puff.
- Agent apps that never appear in the Dock, such as Apps (Launchpad) and Mission Control, open without a launch bounce.

## Magnification

Magnification uses the formula from Apple's Dock patent (US 7,434,177). Tile edges move by `S·sin(π/2·d/W)`. With this formula, the icon under the pointer reaches exactly the magnified size, up to 128 pt, and stays under the pointer. The row grows evenly on both sides.

## Running apps and labels

- Running apps show indicators: Leopard's blobs or Mountain Lion's bars, depending on the shelf. Indicators keep their size while icons magnify.
- The launch bounce is a parabolic hop of 0.29 × the icon's height, repeated every 0.70 s. When the app finishes launching, the current hop lands.
- Labels use Lucida Grande 14 on a black pill at 60% opacity. They appear and switch instantly. When the pointer leaves, a label stays for 0.25 s and then fades out over 0.2 s. When the dock hides, the label disappears at once.

### Apps running in the background

On macOS 27, an app can quit while work that it started is still running, such as a helper, an updater, or a child process. In this case, its tile stays in place, as in Apple's Dock. The tile's light shows at a quarter of its usual brightness, and "Running in Background" appears under the app's name, in the Dock's own words.

- NSWorkspace forgets the app as soon as its own process exits. LaunchServices keeps the app's record, marked as exited with work remaining, until that work ends. `lsappinfo` lists these apps as `exited-with-subordinates`.
- Only foreground apps count. Agents and helpers are marked the same way, and Apple's Dock never shows them. Apple's Dock also doesn't show an app that turns itself into an agent before it quits.
- OldMacDoc reads these records with private LaunchServices calls, loaded at runtime. No permission is needed. It reads them when an app opens or quits, and then once a second until the work ends, because nothing announces the end.
- Clicking the tile opens the app again.
- If you remove the tile from the dock or drag it off, the tile stays until the work ends, as it does for a running app.

## Clicking and editing

- Click an app to open it or bring it to the front. A running app is asked to come forward at once, with all its windows. `NSWorkspace.openApplication` still sends the reopen event that brings back minimized windows.
- Drag an icon to reorder it. Drag it off the shelf to remove it.
- Drop an app on the shelf to add it.
- Drop files on an app to open them with that app.
- Option-drop an image on an app to use the image as the app's icon.
- Command-click an icon to show the app in Finder.
- Option-click an icon to switch to the app and hide the app you were in.
- Option-Command-click an icon to hide all other apps.

## Removing apps

- A pinned app that isn't running disappears in a five-frame puff when you drag it off. The puff art is original.
- A running app slides back instead, and it leaves the dock when it quits. Turning off **Keep in Dock** works the same way.

## Menus

### Appearance

- Pressing an icon darkens it in its own shape.
- To open an icon's menu, click and hold, right-click, or Control-click the icon.
- The menu is drawn like the original. It hangs above the icon with a 26 × 13 pt right-angled pointer aimed at the icon, and its left edge is near the icon's left edge.
- Clear Glass uses Leopard's light menu. Frosted and Smoke use Snow Leopard's charcoal menu: black at 90% opacity, a white rim, Lucida Grande 14, and a blue gradient selection.

### Using a menu

The menu works like a standard menu:

- Press, drag, and release on a row. Or click to open the menu, and then click a row.
- Use the arrow keys, Return, Esc, and typing to select a row.
- Submenus open on hover and flip at the edge of the screen.
- Long menus scroll.
- While the menu is open, holding Option changes Hide to Hide Others and Quit to Force Quit.
- When VoiceOver is on, the same menu is shown as a system menu.

While a menu is open, the dock stays visible, the icon stays darkened, and magnification doesn't change. A click elsewhere goes to its target and closes the menu.

OldMacDoc is never the active app, so its menus and stacks don't receive their own mouse-moved events. The pointer position comes from the same monitors that drive the dock's hover, and the highlight follows the pointer frame by frame.

### Menu rows

Rows match Apple's rows, in Apple's order:

1. **Application Not Responding**, when the app hangs.
1. The app's windows. A checkmark (✓) marks the main window, a diamond (◆) marks a minimized window, and a dot (•) marks a window with unsaved changes.
1. The app's own items, such as Safari's New Window or Music's playback controls.
1. **Options**, which contains these rows:
   - **Keep in Dock**, or **Remove from Dock** when the app isn't open.
   - **Open at Login**.
   - **Show in Finder**.
   - **Assign To**.
   - OldMacDoc's **Icon** submenu: **Retro Finish**, **Original**, **Choose Image…**, and **Reset**.
1. **Show All Windows**.
1. **Hide**.
1. **Quit**.

Other rows and menus:

- Finder adds its own items (New Finder Window, New Smart Folder, Find…, Go to Folder…, and Connect to Server…) and recent folders. Finder has no Quit row. With Option held, it shows Relaunch.
- Any other row in Apple's menu, in Options or after Show All Windows, appears where Apple shows it. An example is Show Recents. Choosing the row chooses the same row in Apple's menu.
- The Trash menu has Open and Empty Trash.
- The separator menu has rows for hiding and magnification, and Dock Settings….
- Row titles come from the Dock's own strings, so they match Apple's wording and language.

These rows are read each time the menu opens, with no flicker:

- The app's windows, from the app, until Apple's list is read.
- **Open at Login**, from the macOS login items list.
- **Assign To**, from `app-bindings` and the desktops in `com.apple.spaces`. This row appears only when there's more than one desktop.

### App items from Apple's Dock

An app's own items and its recent documents are available only from Apple's Dock, which keeps running while it's parked. To get them, OldMacDoc uses Accessibility to open Apple's menu for that app, read it, and close it. Apple's menu appears on screen for a frame or two, at the middle of the edge where Apple's Dock is parked.

- OldMacDoc does this each time an app's menu opens, so the rows always match Apple's. The menu opens at once with the remembered rows, and Apple's rows replace them in place as they're read. OldMacDoc waits up to 1.5 s for Apple's Dock.
- Apple's window list replaces the app's list, because it includes windows on other desktops. If the app also reports a window, OldMacDoc brings that window forward directly. Otherwise, it uses Apple's row.
- Window titles are never remembered.
- Until an app has been read, its menu opens without the app's own items and adds them a moment later.

The flicker can't be avoided, for these reasons:

- Apps don't expose their Dock menu.
- Apple's helper process answers only after its menu is drawn.
- Screen updates can't be paused for other apps.
- Asking the app directly needs entitlements that only Apple's Dock has.

This was tested on macOS 27.0.1.

### Reading menus while the screen is off

To make each menu's first frame close to correct, OldMacDoc also reads every app on the dock at these times:

- While every display is asleep.
- While the Mac is locked and the keyboard and mouse haven't been used for 5 seconds. The lock screen is drawn above Apple's menu. Apple's menu takes the keyboard, so OldMacDoc never opens it while someone might be typing a password.

The reading works as follows:

- OldMacDoc asks macOS for the screen state before each read. It doesn't rely on notifications, because they can be missed.
- A notification that the screen is coming back stops the reading at once, even during a read. Two seconds later, OldMacDoc checks again and resumes if the screen is off after all. For example, the screen saver stops as the display goes dark.
- A screen saver that doesn't lock the Mac doesn't count.
- Reading starts one second after the screen goes off, one app at a time.
- An app that doesn't answer when asked for its windows is skipped, because its windows can't be told apart from its own items.
- Each app is remembered separately for when it's running and when it isn't. An app is read again at the next chance once it might have changed: after you use, open, or quit it, or after 10 minutes.
- The results are saved in `apple-menus.json` in OldMacDoc's caches folder. Only you can read this file. Entries that aren't read for 30 days are removed. Because of this file, app items appear from the first right-click after OldMacDoc starts. They're shown as saved and read again at the next chance.

### Choosing rows from Apple's menu

- When you choose one of Apple's rows, or change **Open at Login** or **Assign To**, OldMacDoc opens Apple's menu and chooses the same row. It reads the menu again during that same opening, so the remembered rows stay current.
- OldMacDoc never uses Apple's Keep in Dock row, because that row applies to Apple's own pinned apps.

### Turning off app items

The **App items in menus** setting in the settings panel turns off the reading. When it's off, menus have no app items or recent files, and Apple's menu doesn't flicker. Turning it off also deletes `apple-menus.json`.

Apple's menu then opens in only two cases:

- An app doesn't answer when its menu opens. Only Apple's Dock can report that an app isn't responding.
- You choose one of Apple's rows.

### Timing and keyboard focus

- If Apple's menu is read while the dock's menu is open, the dock's menu shows **Application Not Responding** in place when Apple's Dock reports it. The menu ignores choices for 0.3 s after its rows change.
- If the dock's menu closes first, Apple's menu isn't opened, or it's closed unread as soon as it appears.
- With VoiceOver, the menu waits for the read before it opens, because a system menu can't change while it's open. It waits up to 0.25 s, or up to 2.5 s for an app that's slow to answer.
- Apple's menu takes the keyboard while it's open and then gives the keyboard back to the frontmost app. The dock's menu takes the keyboard back instead of closing. This applies only while Apple's menu is on screen. If something else takes the keyboard while Apple's Dock is still opening its menu, such as Spotlight, the dock's menu closes as usual.
- OldMacDoc opens Apple's menu on one background queue, one request at a time, 0.4 s after the previous menu closed. Apple's Dock ignores a menu request while its previous menu is still closing. Because the work runs in the background, the dock keeps drawing.
- If Apple's Dock shows a menu too late, OldMacDoc watches for it for 8 seconds and closes it.
- **Show All Windows** doesn't depend on any of this. When the app lists no windows on the current desktop, OldMacDoc asks the window server whether the app has windows on another desktop.

## Folders (stacks)

To keep a folder in the dock, drop it on the dock.

- Folders appear after the apps, past the separator, and before the Trash.
- Folders are saved in `stacks.json`, separately from the apps in `dock.json`.
- New users get the folders from Apple's Dock, usually Downloads.
- The tile shows the folder's first three items in a pile, like Leopard's stacks. With **Display as Folder**, it shows the folder's icon. The tile updates when the folder changes.
- Click the tile to open the folder in one of these views:
  - **Fan:** Up to 15 items on a curve that rises from the tile, with names in pills to their left and **Open in Finder** at the top. By default, a folder opens as a fan when its items fit.
  - **Grid:** A charcoal panel with a pointer. It scrolls, and subfolders open in place with a Back button. By default, a folder opens as a grid when its items don't fit in a fan.
  - **List:** A menu, with subfolders as submenus.

  You can set a folder to always use one view.
- Click an item to open it, or drag it out of the stack.
- The folder's menu has these rows: **Sort by** (Name, Date Added, Date Modified, Date Created, or Kind), **Display as**, **View content as**, **Options** (Remove from Dock, Show in Finder), and **Open**. Downloads is sorted by Date Added at first. Other folders are sorted by Name.
- Files dropped on a folder are moved into it. They're copied instead if they come from another disk or if you hold Option. Files already in the folder are never replaced.
- You can reorder folders among themselves. A folder dragged off the dock disappears in a puff.
- The Downloads stack hops when a download finishes, as in Leopard.

## Badges

Badges are the red count or dot that an app puts on its icon. OldMacDoc draws them as Leopard's glossy oval at the top right of the icon. Badges magnify and bounce with the icon. OldMacDoc reads badges from LaunchServices once a second, only for running apps on the dock.

## Trash

- The Trash is at the end of the shelf.
- Click the Trash to open it. Drop files on it to move them to the Trash.
- The full or empty state works without Full Disk Access.
- **Empty Trash…** asks you to confirm, and then asks Finder to empty the Trash. The first time, macOS asks for permission to control Finder.

## Icon finish

The icon engine prepares each icon in these steps:

1. Picks the source image in this order: your own image, the app's legacy `.icns` file, or the system icon.
1. Removes the gray plate from system icons, but only when it's confident.
1. Evens out icon sizes.
1. Applies the Core Image finish: **Off**, **Subtle**, or **Full**.

The results are cached at 512 px in `~/Library/Caches/OldMacDoc` and kept in memory for the session.

Icons look the same on every shelf, so changing the shelf doesn't render them again. When you choose a new finish, the whole row changes in one crossfade once the new icons are ready.

## Auto-hide

The dock hides at the bottom edge of the main display. On first launch, auto-hide is on if Apple's Dock was hiding automatically. Otherwise, it's off, which is Apple's default.

- **Reveal:** The dock appears after the pointer rests on the edge for `autohide-delay`, which is 0.2 s when it isn't set. Moving along the edge restarts the wait. The dock appears at once when the pointer pushes into the edge, which is detected as a second mouse event with the pointer pinned there, or while you drag. The rest keeps clicks at the bottom of a window from revealing the dock. The bottom corners never reveal the dock, so they stay free for hot corners.
- **Slide:** Each slide takes 0.2 s × `autohide-time-modifier` and uses Apple's curves. The dock starts down about 25 ms after the pointer leaves. If the dock is sent back during a slide, it turns around from where it is.
- The window never moves. The dock slides inside the window on the display link, so it can reverse during a slide, and no strip shows on a display that's placed below.
- After a Space switch, the dock doesn't reveal for 0.4 s. Wake, display changes, and a check every second make sure that the dock can't stay stuck in the shown state.
- With Reduce Motion on, the dock fades instead of sliding.
- The dock shows briefly at launch so that you can find it.
- Clicks pass through the dock window everywhere except on the shelf.
- While the settings panel is open, the dock stays visible so that you can see each change. It hides 0.5 s after the panel closes.

## Keeping windows clear of the dock

When auto-hide is off, maximized and tiled windows end above the dock, as they do with Apple's Dock.

### Why windows are resized

Apple's Dock is parked in its hidden state, so macOS treats the bottom of the screen as free. Zoom, Fill, and tiling size windows to `NSScreen.visibleFrame`, which only Apple's Dock and the menu bar reduce.

No API lets another app reserve screen space. The private `SLSSetDockRectWithOrientation` call affects only apps launched afterward. Letting Apple's Dock reserve the space would put two docks on screen.

So after macOS maximizes a window, OldMacDoc shortens it through Accessibility, as uBar, ExtraDock, and Docky do. The window fills the screen first and then moves up.

### Windows that are shortened

OldMacDoc shortens a window when all of these are true:

- It's a standard, resizable window on the main display.
- Its bottom edge ends in the dock's band. The band is the full width of the display, up to the top of the resting icons. Magnification isn't counted, as with Apple's Dock.
- It also touches the top, left, or right of the visible frame. When the window reaches the bottom of the screen, it must touch with the same gap as at the bottom. When it ends higher up, the gap is measured from the top. For example, a window can end higher up if it was zoomed while a shorter dock was shown.

This covers Zoom, Fill, double-clicking the title bar, halves, and bottom quarters, whether you use the keyboard, a menu, or drag to an edge. The window's top, left edge, and width don't change. With **Tiled windows have margins** on, the window keeps the same gap above the dock. The rules are in `DockClearance`, with tests.

### Windows that are left alone

- Full-screen windows. OldMacDoc detects them with `AXFullScreen`. For apps that don't report it, it checks for a full-screen Space. On a display with a notch, a full-screen window has the same frame as a filled window.
- Top halves and top quarters.
- Windows that were moved rather than resized.
- Windows that you placed near the dock by hand.
- Windows that you resized by hand by an edge, even onto the frame that macOS gave them.

When the menu bar is hidden, Fill covers the whole display, so only `AXFullScreen` and the Space can tell it apart from full screen.

### Restoring a window

To put a shortened window back where it was, zoom it again or double-click its title bar again. A shortened window no longer looks maximized to macOS, which would otherwise fill it again. For the same reason, a window manager's Maximize command, such as Rectangle's or Magnet's, unmaximizes a shortened window once.

### When windows are checked

These events shorten windows that are already open:

- Turning off auto-hide.
- Launching OldMacDoc.
- Allowing Accessibility.
- A display change.
- A Space switch.
- The dock growing.

These events leave windows as they are, as Apple's Dock does: turning on auto-hide, quitting, and the dock shrinking. One zoom fills the screen again.

### Timing

- Fill and tiling animate for about 0.3 s. macOS restores a tiled window's frame if the frame changes within about 0.6 s of the start. So after an animation, OldMacDoc waits until 0.8 s after the animation began.
- If macOS puts a window straight back anyway, for example after a tile that didn't animate, OldMacDoc shortens it again once that wait ends. The window still unzooms to where it was.
- If this happens three times in a row, or a window keeps changing back and forth, OldMacDoc leaves that app alone until it quits. This usually means that a tiling window manager is running.
- An app that was too busy to answer when it launched, or that became a regular app later, is picked up when it comes to the front.
- Nothing is done while Mission Control is open, or for 0.4 s after a Space switch.
- All Accessibility calls for this feature run on a separate thread, so an app that stopped responding can't hold up the dock's animation.
- OldMacDoc watches apps only while auto-hide is off and Accessibility is allowed.

## Mission Control and App Exposé

macOS always draws its own Dock in Mission Control and App Exposé, even while it's parked. No setting changes this.

- When Apple's Dock is parked on a free side edge (see [Apple's Dock](#apples-dock)), it appears there only as a thin strip. OldMacDoc's dock stays at the bottom. Its panel is `.stationary`, so it stays on screen. It appears for as long as Mission Control is open, even in auto-hide mode, as the real Dock does.
- When neither side of the main display is free, OldMacDoc's dock hides instead. It hides within about 20 ms of the trigger, before the system's Dock appears, and returns only after the system's Dock is gone.
- To detect this, OldMacDoc uses WindowServer window events, through private SkyLight calls loaded at runtime with no permission. It also reads the window list at most once per frame.
- If those private calls stop working, the window's `.transient` behavior and a check before every reveal still keep the two docks apart.

## Settings panel

The menu bar icon opens a panel like Control Center's. The panel stays open while you try settings, and each setting applies as soon as you choose it.

The panel contains these controls:

- **Shelf:** Three pictures drawn with the real shelf art (`ShelfPreview`).
- **Icon finish:** A segmented control.
- **Size** and **Magnification:** Sliders with readouts. The far left of the Magnification slider turns magnification off. The Size slider ends at the largest size that fits the screen.
- **Hide automatically**, **Lights for open apps**, and **Open at login:** Switches. **Open at login** says when macOS needs approval, and shows errors in the panel instead of in an alert.
- **App items in menus:** Turns reading app items from Apple's Dock on or off.
- **Add Desktop:** Under Mission Control, a choice of **Left** or **Right**. See [Apple's Dock](#apples-dock).
- **About**, **Check for Updates**, and **Quit:** Buttons along the bottom.

The panel works as follows:

- It's a non-activating panel. It takes the keyboard without making OldMacDoc the active app, so the frontmost app keeps its menus.
- Esc or Command-W closes it. A click anywhere else, including on the dock, also closes it, as do a Space change, a display change, and sleep. Command-Q quits OldMacDoc.
- On macOS 27, it opens through the status item's expanded-interface session, so it takes part in menu bar tracking like a menu. On earlier versions, the icon toggles it.
- It opens under the menu bar icon, or at the top right of the screen when the menu bar is too full to show the icon.
- It uses Liquid Glass on macOS 26 and later, and the menu material on earlier versions.
- While you drag the Magnification slider, the dock magnifies at the middle of the shelf so that you can see the size.
- Opening OldMacDoc again from Finder or Spotlight opens the panel.
- Only one copy of OldMacDoc runs at a time. A copy that's still quitting during an update doesn't count.

## About window

The About window shows the app icon, the version (which you can select), links to the website, GitHub, and the release notes, the bundled licenses (Acknowledgements), and **Check for Updates**.

## App icon and disk image

- `make icon` draws the app icon from the dock's shelf art, using `scripts/icon/render.swift`. The icon is a close-up of the Clear Glass shelf with its striped separator, on a graphite background. It contains no Apple artwork.
- The disk image window shows the app and the Applications folder on the Clear Glass shelf, with the striped separator between them as in the Dock. It also shows an arrow from the app to the folder and a line of text: "and on his Mac he had a Dock, E-I-E-I-O". `make dmg-background` draws the background from the same shelf art, using `scripts/dmg/background.swift`. `scripts/dmg/settings.py` places the icons to match.

## Apple's Dock

### Parking

OldMacDoc parks Apple's Dock while it runs. Parking sets these values in `com.apple.dock`:

- Auto-hide on.
- A reveal delay of about 28 hours, so that resting the pointer on the edge never reveals Apple's Dock.
- `no-bouncing`. Without it, an app that requests attention, such as a terminal when you switch away from it, makes the hidden Dock show its bouncing icon next to OldMacDoc's dock.
- When a side of the main display has no other display next to it: that edge, the smallest size, and no magnification. In Mission Control, Apple's Dock then appears as a strip on that side. OldMacDoc chooses the edge again when displays change.

### Restoring

- OldMacDoc restores Apple's Dock when it quits, when it receives SIGTERM, and through a detached watchdog if it crashes or is force-quit.
- The watchdog starts with default signal handling, so quitting stops it. OldMacDoc itself ignores SIGTERM and handles it on a dispatch source.
- The backup records which process owns it. A watchdog restores only its own process's backup, so a watchdog left from an earlier run can't affect a copy that opens right after.
- Quitting always restores the settings from before launch, regardless of what changed in between.
- Your own value for every key is restored on quit. Older backups are upgraded with the live values, which are still yours.

Only one dock is ever on screen. Apple's Dock is parked before OldMacDoc's dock appears, and OldMacDoc's dock is gone before Apple's Dock returns. No setting or mode shows both.

### Auto-hide shortcut and setting

Option-Command-D and the **Automatically hide and show the Dock** setting in System Settings toggle OldMacDoc's auto-hide. The Dock announces the change (`com.apple.dock.prefchanged`), and OldMacDoc parks Apple's Dock again before it can slide in. A check every 2 seconds catches silent `defaults` writes.

### Add Desktop position

Mission Control puts its Add Desktop button (+) on the side away from Apple's Dock. The **Add Desktop** choice in the settings panel therefore sets the edge where Apple's Dock is parked:

- **Left**, the default, parks Apple's Dock on the right. This also keeps it clear of Stage Manager on the left.
- **Right** parks Apple's Dock on the left.
- If another display is next to the edge that the choice needs, OldMacDoc uses the other free side, and the panel explains why.
- Changing the choice moves Apple's Dock. This needs one Dock restart once the choice settles, or none if the Dock ends up where it started.

## Accessibility

- VoiceOver sees the dock as a list of buttons. Each button has its menu (VO-Shift-M).
- Reduce Motion turns off the launch bounce and hover animations, and makes stacks fade in.
- Reduce Transparency makes menus opaque.

## Updates

OldMacDoc uses Sparkle 2.10.1, pinned to that version. It checks the appcast on GitHub Releases once a day without asking first (`SUEnableAutomaticChecks`).

- OldMacDoc is never the active app, so an update alert found in the background would appear behind other windows. With Sparkle's gentle reminders, the alert appears only when it can take focus, right after launch. Otherwise, the menu bar icon shows a dot and the settings panel offers the update.
- Installing an update quits OldMacDoc normally. Apple's Dock appears briefly, and the new version parks it again.
- Debug builds don't update themselves unless `OldMacDocDebugUpdates` is set.

## Permissions

OldMacDoc asks for one permission, Accessibility, once on first launch. It uses Accessibility for these features:

- Each app's windows and own items in the menus.
- Keeping maximized windows clear of the dock when auto-hide is off.

Without Accessibility, all other features work, and the menus show everything except those items. OldMacDoc never asks for Screen Recording or Full Disk Access.
