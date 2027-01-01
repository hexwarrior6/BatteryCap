<div align="center">
  <img src="docs/assets/icon.png" alt="" width="104">
  <h1>BatteryCap</h1>
  <p>让 MacBook 充到你设定的电量就停。</p>
  <p>macOS 14 或更新 · Apple Silicon · MIT 许可</p>
  <p><a href="README.md">English</a> | 简体中文</p>
</div>

![三种菜单栏图标状态和 BatteryCap 菜单](docs/assets/hero_zh-hans.png)

## 安装

从源码编译（需要先 `xcode-select --install`）：

```sh
git clone https://github.com/hexwarrior6/batterycap.git
cd batterycap && ./build.sh --install
```

1. 点菜单栏图标，选“安装 Helper…”，输入一次管理员密码。
2. 关闭“优化电池充电”（系统设置 → 电池 → 电池健康 → ⓘ），它会自行暂停充电。

## 功能

- **限制充电**：上限 50–90%，电量比上限低 5 个百分点以上时恢复充电。
- **充满到 100%**：立即充一次，或每周定时。
- **直接看电量**：数字显示在菜单栏电池图标里。
- **轻量**：纯 AppKit，无第三方依赖。

## 使用须知

- 需要 Apple Silicon、macOS 14 或更新，且固件提供 SMC 键 `CHTE`。只在 MacBook Air (M4)、macOS 15.7.2 上测试过。
- macOS 26.4 起系统自带 80–100% 充电上限，够用的话不需要本工具。
- 睡眠时暂停充电，所以合盖后不充电，“充满”期间除外。
- 不会主动放电。
- 请先退出其他限充工具并移除它们的后台程序。

## 以 root 运行的部分

一个小的 helper 负责写 SMC 键来停止或恢复充电，停止或移除时恢复正常充电。当前登录用户运行的任何程序都能让它修改上限。App 未经公证，运行前请先读一遍代码。

卸载：选“设置 → 移除 Helper…”，然后删除 `BatteryCap.app`。

---

`swift test` 测试充电规则。功能设计参考了 [actuallymentor/battery](https://github.com/actuallymentor/battery)。不提供任何担保。[MIT License](LICENSE)
