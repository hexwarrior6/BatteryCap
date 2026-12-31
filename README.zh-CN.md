# BatteryCap

[English](README.md) | 简体中文

一个很小的菜单栏工具，让 Apple Silicon MacBook 充到你设定的上限就停。

![浅色和深色菜单栏下的图标：满电、64%、18%、充电中、暂停](docs/icons.png)

## 功能

- **充电上限**：50、60、70、80 或 90%。电量比上限低 5 个百分点以上时恢复充电。
- **立即充满到 100%**：只充这一次，之后回到上限。
- **每周充满一次**：自选星期和时间。关机或睡眠期间错过的，下次唤醒时补上。
- **一眼可读的图标**：电量数字在电池里面，充电显示闪电，插着电但没在充显示插头。
- **轻量**：纯 AppKit，无第三方依赖。App 占用约 10–20 MB 内存，helper 约 7 MB。
- 中英文界面，跟随系统语言。

## 系统要求

- Apple Silicon MacBook，macOS 14 或更新。
- 固件提供 SMC 键 `CHTE`。其他机器上菜单会显示“无法控制充电”。
- 只在 MacBook Air (M4)、macOS 15.7.2 上测试过。

macOS 26.4 起系统自带 80–100% 的充电上限。这个范围够用的话，不需要装本工具。

## 安装

不提供预编译版本。编译需要 Xcode 命令行工具（`xcode-select --install`）。

```sh
git clone https://github.com/hexwarrior6/BatteryCap.git
cd BatteryCap
./build.sh --install   # 编译、复制到 /Applications 并启动
```

然后：

1. 点菜单栏图标，选“安装 Helper…”，输入一次管理员密码。
2. 关闭 **系统设置 → 电池 → 电池健康 → ⓘ → 优化电池充电**。它会自行暂停充电，和本工具冲突。

开机启动在菜单的“设置”里。

## 需要知道的行为

- **睡眠**：Mac 进入睡眠时暂停充电，因为睡眠中没法在上限处停下。所以合盖后不充电，“充满”期间除外。插着电且还没到上限时，会阻止闲置自动睡眠，屏幕照常熄灭。
- **关机**：关机后照常充电。
- **高于上限时**：不会主动放电，插着电时电量停在当前水平。
- **其他限充工具**（AlDente、batt、battery 等）需要退出并移除它们的后台程序。

## 卸载

选“设置 → 移除 Helper…”（会恢复正常充电），然后退出并删除 `BatteryCap.app`。

## 原理

App 负责图标和菜单，自己读取电量。root 权限的 LaunchDaemon 保存设置，写 SMC 键 `CHTE` 来停止或恢复充电，每次写入后回读确认；停止或移除时恢复正常充电。

helper 只接受当前登录用户和 root 的连接，因此该用户运行的任何程序都能改上限。App 只做了 ad-hoc 签名，未公证，按个人使用设计；以 root 运行前请先读一遍代码。

日志在 `/Library/Logs/BatteryCap.log`。重新编译改动了 helper 后，菜单会出现“更新 Helper…”。

## 开发

`swift test` 测试充电规则。目录结构见 [English README](README.md#development)。

## 致谢与许可

功能设计参考了 [actuallymentor/battery](https://github.com/actuallymentor/battery)。

[MIT](LICENSE)。本软件会改变 Mac 的充电行为，不提供任何担保，风险自负。
