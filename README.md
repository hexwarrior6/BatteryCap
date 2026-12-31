# BatteryCap

English | [简体中文](README.zh-CN.md)

A small menu bar app that stops your Apple Silicon MacBook from charging past a limit you choose.

![Menu bar icon on light and dark menu bars: full, 64%, 18%, charging, and paused](docs/icons.png)

## Features

- **Charge limit** of 50, 60, 70, 80 or 90%. Charging resumes once the level is more than 5 points below it.
- **Charge to 100%** once, then go back to the limit.
- **Weekly full charge** on the day and time you pick. A run missed while the Mac was off or asleep happens at the next wake.
- **One-glance icon**: the percentage inside the battery, a bolt while charging, a plug when on the adapter and not charging.
- **Small**: plain AppKit, no dependencies. The app uses about 10–20 MB of memory and its helper about 7 MB.
- English and Simplified Chinese, following the system language.

## Requirements

- A MacBook with Apple Silicon running macOS 14 or newer.
- Firmware that exposes the SMC key `CHTE`. On other Macs the menu says charge control is unavailable.
- Tested only on a MacBook Air (M4) with macOS 15.7.2.

macOS 26.4 and later can limit charging to 80–100% by itself. If that range is enough for you, you don't need this app.

## Install

There is no prebuilt download. Building needs the Xcode command line tools (`xcode-select --install`).

```sh
git clone https://github.com/hexwarrior6/BatteryCap.git
cd BatteryCap
./build.sh --install   # builds, copies to /Applications and launches
```

Then:

1. Click the menu bar icon and choose **Install Helper…**. macOS asks for an administrator password once.
2. Turn off **System Settings → Battery → Battery Health → ⓘ → Optimized Battery Charging**. It can hold charging on its own and get in the way.

**Launch at Login** is under **Settings** in the menu.

## Good to know

- **Sleep**: charging pauses as the Mac goes to sleep, because nothing could stop it at the limit. So a MacBook with the lid closed does not charge, except during a full charge. While plugged in and still below the limit, the Mac is kept from idle sleeping; the display still turns off.
- **Shutdown**: a Mac that is off charges as usual.
- **Above the limit**: the app does not discharge the battery. The level stays where it is while on the adapter.
- **Other charge limiters** (AlDente, batt, battery and so on) must be quit and their helpers removed.

## Uninstall

Choose **Settings → Remove Helper…**, which restores normal charging, then quit and delete `BatteryCap.app`.

## How it works

The app draws the icon and menu and reads the battery itself. A root LaunchDaemon owns the settings and writes the SMC key `CHTE` to stop or resume charging, reading it back each time. It restores normal charging when stopped or removed.

The helper accepts connections only from the user logged in at the screen, or root. Any program running as that user can therefore change the limit. The app is ad-hoc signed and not notarized; it is built for personal use, so read the code before you run it as root.

The helper logs to `/Library/Logs/BatteryCap.log`. After a rebuild that changes it, the menu offers **Update Helper…**.

## Development

```sh
swift test   # charging rules
```

- `Sources/BatteryCapCore`: charging rules, battery reading, app–helper protocol
- `Sources/BatteryCapHelper`: root daemon and the SMC charge switch
- `Sources/BatteryCapApp`: menu bar item, menu, icon, helper installer

`open -a BatteryCap --args --show-menu` opens the menu for screenshots.

## Credits and license

The feature set was informed by [actuallymentor/battery](https://github.com/actuallymentor/battery).

[MIT](LICENSE). This software changes how your Mac charges and comes with no warranty; use it at your own risk.
