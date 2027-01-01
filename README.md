<div align="center">
  <img src="docs/assets/icon.png" alt="" width="104">
  <h1>BatteryCap</h1>
  <p>Stop your MacBook from charging past the level you choose.</p>
  <p>macOS 14 or later · Apple Silicon · MIT license</p>
  <p><a href="README_zh-hans.md">简体中文</a></p>
</div>

<p align="center">
  <img src="docs/assets/menu.png" alt="The BatteryCap menu: charge limit switch, limit slider, charge to 100%, weekly full charge and settings" width="300">
</p>

<p align="center">
  <img src="docs/assets/menubar-icons.png" alt="Menu bar icon on light and dark menu bars: full, 64%, 18%, charging, and paused" width="440">
</p>

## Install and set a limit

There is no prebuilt download. Building needs the Xcode command line tools (`xcode-select --install`).

```sh
git clone https://github.com/hexwarrior6/BatteryCap.git
cd BatteryCap
./build.sh --install   # builds, copies to /Applications and launches
```

1. Click the menu bar icon and choose **Install Helper…**. macOS asks for an administrator password once.
2. Turn off **System Settings → Battery → Battery Health → ⓘ → Optimized Battery Charging**, which can hold charging on its own.
3. Pick a limit with the slider. **Launch at Login** is under **Settings**.

It needs a Mac whose firmware exposes the SMC key `CHTE`; on others the menu says charge control is unavailable. It has only been tested on a MacBook Air (M4) with macOS 15.7.2. macOS 26.4 and later can limit charging to 80–100% by itself, so if that range is enough, you don't need this app.

## How it works

- Limits charging to 50, 60, 70, 80 or 90%, and resumes once the level is more than 5 points below the limit.
- Charges to 100% once, or weekly at a time you pick. A run missed while the Mac was off or asleep happens at the next wake.
- Shows the percentage inside the menu bar battery, with a bolt while charging and a plug when on the adapter but not charging.
- Pauses charging as the Mac goes to sleep, because nothing could stop it at the limit. A MacBook with the lid closed therefore does not charge, except during a full charge. While plugged in and below the limit, it holds off idle sleep; the display still turns off.
- Never discharges the battery. Above the limit, the level stays where it is while on the adapter. A Mac that is shut down charges as usual.
- Uses plain AppKit with no dependencies: about 10–20 MB of memory for the app and 7 MB for the helper.

Quit other charge limiters (AlDente, batt, battery and so on) and remove their helpers first.

## What runs as root

The app draws the icon and menu and reads the battery without privileges. A small LaunchDaemon runs as root, stores the settings and writes the SMC key `CHTE` to stop or resume charging, reading it back each time. It restores normal charging when stopped or removed.

The helper accepts connections only from the user logged in at the screen, or root, so any program running as that user can change the limit. The app is ad-hoc signed and not notarized. Read the code before running it as root. The helper logs to `/Library/Logs/BatteryCap.log`.

To uninstall, choose **Settings → Remove Helper…**, then quit and delete `BatteryCap.app`.

## Contribute

Run `swift test` for the charging rules. After a rebuild that changes the helper, the menu offers **Update Helper…**. `open -a BatteryCap --args --show-menu` opens the menu for screenshots.

- `Sources/BatteryCapCore`: charging rules, battery reading, app–helper protocol
- `Sources/BatteryCapHelper`: root daemon and the SMC charge switch
- `Sources/BatteryCapApp`: menu bar item, menu, icon, helper installer

The feature set was informed by [actuallymentor/battery](https://github.com/actuallymentor/battery). This software changes how your Mac charges and comes with no warranty.

[MIT License](LICENSE)
