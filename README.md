# BatteryCap

A small, native menu bar charge limiter for Apple Silicon MacBooks.

- **Menu bar icon**: the charge percentage is drawn inside a template capsule (bolt while charging, plug while held at the limit).
- **Charge limit**: 50–90% in steps of 10, or off with the header switch; charging resumes 5 points below the limit.
- **Charge to 100%**: one-off full charge, then back to the limit.
- **Weekly full charge**: pick a weekday and time; when due, the Mac charges to 100% and returns to the limit. A run missed while the Mac was off or asleep happens at the next wake.
- **While asleep**: charging pauses as the Mac goes to sleep so it cannot run past the limit (a full charge keeps going). While plugged in and still below the limit, the helper holds off idle sleep so the battery can get there.
- A plain native macOS menu, no SwiftUI, no dependencies.

Requires Apple Silicon and macOS 14 or newer. Tested on a MacBook Air M4, macOS 15.7.2.

## Build

```sh
./build.sh            # builds build/BatteryCap.app
./build.sh --install  # copies to /Applications and launches it
swift test            # core logic tests
```

The app is ad-hoc signed for personal use. The helper is a root LaunchDaemon installed from the menu's **Install Helper…** item (one macOS admin prompt). It runs from `/Library/PrivilegedHelperTools/com.hexwarrior6.batterycap.helper` and logs to `/Library/Logs/BatteryCap.log`. **Remove Helper…** (under **Settings** in the menu) restores normal charging and deletes it. After a rebuild that changes the helper, the menu offers **Update Helper…**.

## How it controls charging

The helper writes the SMC key `CHTE` and reads it back. Macs without that key show "charge control unavailable". The helper restores normal charging when it is stopped or removed.

## Layout

- `Sources/BatteryCapCore`: charging rules (`Policy`), battery reading, app-helper protocol; tests in `Tests/BatteryCapCoreTests`
- `Sources/BatteryCapHelper`: root daemon and the SMC charge switch
- `Sources/BatteryCapApp`: menu bar item, menu, icon, helper installer

## Notes

- The helper only accepts connections from the user at the screen (or root). Built for personal use.
- Development hook: `open -a BatteryCap --args --show-menu` opens the menu for screenshots.

The feature set was informed by [actuallymentor/battery](https://github.com/actuallymentor/battery).
