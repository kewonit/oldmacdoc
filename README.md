# OldMacDoc

[![CI](https://github.com/kewonit/oldmacdoc/actions/workflows/ci.yml/badge.svg)](https://github.com/kewonit/oldmacdoc/actions/workflows/ci.yml)

OldMacDoc is a dock for macOS that recreates the 3D glass Dock from Mac OS X 10.5 to OS X 10.9. It replaces Apple's Dock while it runs. OldMacDoc is open source under the MIT License.

Website: [oldmacdoc.edbn.me](https://oldmacdoc.edbn.me)

![OldMacDoc on the Clear Glass shelf](website/assets/shelf-clear.webp)

![OldMacDoc on the Frosted shelf](website/assets/shelf-frosted.webp)

![OldMacDoc on the Smoke shelf](website/assets/shelf-smoke.webp)

## Features

- Three shelf styles: Clear Glass, Frosted, and Smoke. Each style has reflections and lights under open apps.
- Magnification, auto-hide, and drag to rearrange.
- A glossy finish applied to every icon, at two strengths or off.
- The original Dock's menus, with the pointer. Each menu lists the app's windows and its own items, followed by Options, Show All Windows, Hide, and Quit.
- Folders shown as Leopard stacks, as a fan, a grid, or a list.
- The red badges that apps put on their icons.
- A settings panel under the menu bar icon. Each change applies to the dock as you make it.

## Requirements

- macOS 14 Sonoma or later.
- A Mac with Apple silicon or an Intel processor.

## Install

1. Download [OldMacDoc.dmg](https://github.com/kewonit/oldmacdoc/releases/latest/download/OldMacDoc.dmg).
1. Open the disk image and drag OldMacDoc to the Applications folder.
1. Open OldMacDoc.

While OldMacDoc runs, Apple's Dock is hidden. To bring back Apple's Dock, click the OldMacDoc menu bar icon and click **Quit**. Apple's Dock returns with its original settings. If OldMacDoc crashes, Apple's Dock is also restored.

## Updates

OldMacDoc checks for updates once a day. When an update is available, OldMacDoc offers to install it.

## Permissions

OldMacDoc asks for one permission, Accessibility. It uses Accessibility for these features:

- Showing each app's windows and its own items in the dock menus.
- Keeping maximized windows above the dock when auto-hide is off.

All other features work without Accessibility.

## Troubleshooting

### Apple's Dock stays hidden

Apple's Dock is hidden while OldMacDoc runs. To bring it back, click the OldMacDoc menu bar icon and click **Quit**.

If Apple's Dock is still hidden after OldMacDoc quits, run these commands in Terminal:

```sh
defaults delete com.apple.dock autohide-delay
defaults delete com.apple.dock no-bouncing
defaults delete com.apple.dock orientation
defaults delete com.apple.dock tilesize
defaults delete com.apple.dock magnification
killall Dock
```

These commands move Apple's Dock back to the bottom of the screen at the default size. To set your own size, use System Settings.

## Build from source

```sh
brew install xcodegen
make run
```

For requirements and other `make` targets, see [Contributing](CONTRIBUTING.md).

## More information

- [Contributing](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)
- [Security policy](SECURITY.md)
- [Design and behavior](docs/DESIGN.md)
- [Testing](docs/TESTING.md)
- [MIT License](LICENSE)

Mac, macOS, and Dock are trademarks of Apple Inc. OldMacDoc isn't affiliated with Apple.
