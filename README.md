<div align="center">
  <img src="docs/assets/icon.png" alt="" width="104">
  <h1>BatteryCap</h1>
  <p>Stop your MacBook from charging past the level you choose.</p>
  <p>macOS 14 or later · Apple Silicon · MIT license</p>
  <p>English | <a href="README_zh-hans.md">简体中文</a></p>
</div>

![The three menu bar icon states next to the BatteryCap menu](docs/assets/hero.png)

## Install

Build it from source (needs `xcode-select --install`):

```sh
git clone https://github.com/hexwarrior6/batterycap.git
cd batterycap && ./build.sh --install
```

1. Click the menu bar icon, choose **Install Helper…** and enter your administrator password once.
2. Turn off **Optimized Battery Charging** (System Settings → Battery → Battery Health → ⓘ), which can hold charging on its own.

## What it does

- **Limit charging** to 50–90%. Charging resumes once the level is more than 5 points below the limit.
- **Charge to 100%** once, or every week at a time you pick.
- **Show the percentage** inside the menu bar battery.
- **Stay small**: plain AppKit, no dependencies.

## Good to know

- Needs Apple Silicon, macOS 14 or later, and firmware with the SMC key `CHTE`. Tested only on a MacBook Air (M4) with macOS 15.7.2.
- macOS 26.4 and later can limit charging to 80–100% by itself. If that is enough, you don't need this app.
- Charging pauses while the Mac sleeps, so a closed MacBook does not charge, except during a full charge.
- It never discharges the battery.
- Quit other charge limiters and remove their helpers first.

## What runs as root

A small helper writes the SMC key that stops or resumes charging, and restores normal charging when stopped or removed. Any program running as the logged-in user can ask it to change the limit. The app is not notarized, so read the code before running it.

To uninstall, choose **Settings → Remove Helper…**, then delete `BatteryCap.app`.

---

Run `swift test` to check the charging rules. Features informed by [actuallymentor/battery](https://github.com/actuallymentor/battery). No warranty. [MIT License](LICENSE)
