<div align="center">
  <img src="docs/assets/icon.png" alt="" width="104">
  <h1>BatteryCap</h1>
  <p>让 MacBook 充到你设定的电量就停。</p>
  <p>macOS 14 或更新 · Apple Silicon · MIT 许可</p>
  <p><a href="README.md">English</a></p>
</div>

<p align="center">
  <img src="docs/assets/menu_zh-hans.png" alt="BatteryCap 菜单：充电上限开关、上限滑块、立即充满、每周充满和设置" width="300">
</p>

<p align="center">
  <img src="docs/assets/menubar-icons.png" alt="浅色和深色菜单栏下的图标：满电、64%、18%、充电中、暂停" width="440">
</p>

## 安装并设定上限

不提供预编译版本。编译需要 Xcode 命令行工具（`xcode-select --install`）。

```sh
git clone https://github.com/hexwarrior6/BatteryCap.git
cd BatteryCap
./build.sh --install   # 编译、复制到 /Applications 并启动
```

1. 点菜单栏图标，选“安装 Helper…”，输入一次管理员密码。
2. 关闭 **系统设置 → 电池 → 电池健康 → ⓘ → 优化电池充电**，它会自行暂停充电。
3. 用滑块选一个上限。开机启动在“设置”里。

需要固件提供 SMC 键 `CHTE`，其他机器上菜单会显示“无法控制充电”。只在 MacBook Air (M4)、macOS 15.7.2 上测试过。macOS 26.4 起系统自带 80–100% 的充电上限，这个范围够用的话不需要本工具。

## 工作方式

- 上限可选 50、60、70、80 或 90%，电量比上限低 5 个百分点以上时恢复充电。
- 可以立即充满到 100%，或每周定时充满。关机或睡眠期间错过的，下次唤醒时补上。
- 菜单栏电池图标里直接显示电量，充电时显示闪电，插着电但没在充时显示插头。
- Mac 进入睡眠时暂停充电，因为睡眠中没法在上限处停下。所以合盖后不充电，“充满”期间除外。插着电且低于上限时会阻止闲置自动睡眠，屏幕照常熄灭。
- 不会主动放电。高于上限时，插着电电量停在当前水平。关机后照常充电。
- 纯 AppKit，无第三方依赖：App 占用约 10–20 MB 内存，helper 约 7 MB。

使用前请退出其他限充工具（AlDente、batt、battery 等）并移除它们的后台程序。

## 以 root 运行的部分

App 负责图标和菜单，读取电量不需要权限。一个小的 LaunchDaemon 以 root 运行，保存设置，写 SMC 键 `CHTE` 来停止或恢复充电，每次写入后回读确认；停止或移除时恢复正常充电。

helper 只接受当前登录用户和 root 的连接，因此该用户运行的任何程序都能改上限。App 只做了 ad-hoc 签名，未公证；以 root 运行前请先读一遍代码。日志在 `/Library/Logs/BatteryCap.log`。

卸载：选“设置 → 移除 Helper…”，然后退出并删除 `BatteryCap.app`。

## 参与开发

`swift test` 测试充电规则，目录结构见 [English README](README.md#contribute)。重新编译改动了 helper 后，菜单会出现“更新 Helper…”。

功能设计参考了 [actuallymentor/battery](https://github.com/actuallymentor/battery)。本软件会改变 Mac 的充电行为，不提供任何担保。

[MIT License](LICENSE)
