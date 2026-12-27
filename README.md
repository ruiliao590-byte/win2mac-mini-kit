<div align="center">

# win2mac-mini-kit

**Windows-to-Mac mini Starter Kit & Universal AI Agent Skill**  
*Modular, reversible setup scripts, battle-tested troubleshooting playbooks, and an Agent Skill for Windows users migrating to macOS / Mac mini.*

[![Release](https://img.shields.io/github/v/release/ruiliao590-byte/win2mac-mini-kit?style=flat-square&color=0969da)](https://github.com/ruiliao590-byte/win2mac-mini-kit/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-2ea043?style=flat-square)](LICENSE)
[![Platform: macOS](https://img.shields.io/badge/Platform-macOS%20(Apple%20Silicon)-1f2328?style=flat-square&logo=apple&logoColor=white)](#3-分钟快速上手)
[![AI Agent Skill](https://img.shields.io/badge/AI%20Agent-SKILL.md-6f42c1?style=flat-square)](SKILL.md)

[快速上手](#3-分钟快速上手) · [架构设计](#架构设计) · [5 大核心模块](#5-大核心模块一览) · [安全与回滚](#安全与回滚承诺) · [参与贡献](CONTRIBUTING.md)

</div>

---

面向**从 Windows 刚转到 Mac mini 的新手**整理的实战配置套件，同时支持两种使用方式：

- **不用 AI 的新手**：终端一行命令启动中文交互菜单，按需勾选，先 `--dry-run` 预览再改动，随时一键回滚。
- **使用 AI 编程助手的用户**（Antigravity / Claude Code / Codex / Cursor 等）：直接把本仓库作为 **Agent Skill** 加载，让 AI 先只读体检你的电脑，再按你的习惯逐项配置。

## 为什么做这个项目？

很多 Windows 老用户第一次买 Mac mini（尤其是 256G 版本 + 第三方三模机械键盘 + 2K 屏或无显示器搭配平板），刚开机就会连踩一串坑：

- 复制粘贴、切窗口、滚轮方向全反了；按 `Ctrl + Q` 甚至直接把整个软件/游戏关掉；
- 键盘从有线切到蓝牙/2.4G 后，之前配好的改键规则突然全部失效；
- Dock 塞满不用的默认图标，高频软件反倒要每次去“应用程序”里翻；
- 无显示器 Mac mini 用 **UU 远程** 连上后，插在 Mac 上的鼠标在画面里“完全消失”；
- 想把安卓/华为平板或 iPad 当 Mac mini 的高清无线屏 / 离线有线屏，被 `BetterDisplay` + `Sunshine` + `adb` 折腾半天；
- 256G 内置盘吃紧，想把大软件放外置盘，又不知道哪些适合软链、哪些必须留内置盘。

本仓库把这些真实踩坑和可复用脚本拆成了 **5 个互不绑定的模块**，你缺哪块用哪块。

---

## 架构设计

```mermaid
flowchart TD
    User["Windows 转 Mac mini 新手"] --> Mode{"选择使用方式"}
    Mode -->|"AI 助手用户"| Skill["SKILL.md 通用路由入口"]
    Mode -->|"普通终端用户"| Menu["start.sh 中文交互菜单"]

    Skill --> Core["lib/common.sh 公共安全层<br/>只读体检 · --dry-run 预览 · 自动备份"]
    Menu --> Core

    Core --> M1["01 · 键鼠 Windows 化<br/>Karabiner 多模式增量探测 + 滚轮"]
    Core --> M2["02 · 桌面与窗口效率<br/>Spotlight 高频 Dock + ClickAgain/Raycast"]
    Core --> M3["03 · 屏幕与平板扩展<br/>BetterDisplay HiDPI + Sunshine / USB ADB"]
    Core --> M4["04 · 远程与电源排障<br/>pmset 体检 + UU 远控光标消失排障"]
    Core --> M5["05 · 外置盘与装机清单<br/>外置盘软链 + Brewfile + 合规授权框架"]

    Core --> Backup["~/.win2mac-mini-kit/backups/<br/>manifest.tsv 快照"]
    Backup --> Restore["scripts/restore.sh 一键回滚"]
```

---

## 3 分钟快速上手

### 方式一：终端一键菜单（推荐普通新手，无 macOS 未签名弹窗）

打开系统自带的「终端」，执行：

```bash
git clone https://github.com/ruiliao590-byte/win2mac-mini-kit.git
cd win2mac-mini-kit
bash start.sh
```

想先只看效果、**不改任何真实配置**，可以加 `--dry-run`：

```bash
bash start.sh --dry-run
```

或者先做一次纯只读体检：

```bash
bash start.sh status
```

### 方式二：作为 AI Agent Skill 使用

把本仓库（含 `SKILL.md`、`modules/`、`lib/`、`scripts/`）放到你的 AI 助手 Skill 目录，对 AI 说：

> “用 `win2mac-mini-kit` 帮我体检一下这台 Mac mini，然后把外接键盘改成 Windows 习惯。”

AI 会按 [SKILL.md](SKILL.md) 约束先只读检测、再列出改动预览、等你确认后自动备份并应用。

---

## 5 大核心模块一览

| 模块 | 解决什么问题 | 核心脚本与文档 |
| --- | --- | --- |
| **01 · 键鼠 Windows 化** | 键位别扭、误触退出、切蓝牙失效、滚轮反向 | [文档](modules/01-input-windows/README.md) · [`setup-input.sh`](modules/01-input-windows/setup-input.sh) |
| **02 · 桌面与窗口效率** | Dock 杂乱、点图标不能最小化、找软件慢 | [文档](modules/02-dock-window/README.md) · [`setup-dock-window.sh`](modules/02-dock-window/setup-dock-window.sh) |
| **03 · 屏幕与平板扩展** | 无头 Mac mini 黑屏/发糊、平板当副屏 | [文档](modules/03-display-tablet/README.md) · [`virtual-display.sh`](modules/03-display-tablet/virtual-display.sh) · [`usb-tablet-vnc.sh`](modules/03-display-tablet/usb-tablet-vnc.sh) |
| **04 · 远程与电源排障** | UU 远程看不见鼠标、关机能否远程开机 | [文档](modules/04-remote-power/README.md) · [`check-remote-power.sh`](modules/04-remote-power/check-remote-power.sh) |
| **05 · 外置盘与装机清单** | 256G 空间吃紧、装机清单、合规减免确认 | [文档](modules/05-storage-apps/README.md) · [`Brewfile`](modules/05-storage-apps/Brewfile) · [`link-external-app.sh`](modules/05-storage-apps/link-external-app.sh) · [安全框架](modules/05-storage-apps/safe-auth-framework.md) |

---

## 安全与回滚承诺

1. **绝不含隐私与不安全密码脚本**：仓库内不包含任何明文密码、个人账号、设备序列号或模拟代敲密码的脚本。关于减少反复确认，仅在 [safe-auth-framework.md](modules/05-storage-apps/safe-auth-framework.md) 中介绍 macOS 原生合规方案。
2. **改前必备份**：所有写入配置的脚本都会自动备份原文件/系统偏好到 `~/.win2mac-mini-kit/backups/<时间戳>_<模块名>/`。
3. **随时一键回滚**：改完觉得不顺手，直接运行：
   ```bash
   bash scripts/restore.sh
   ```
4. **持续集成守护**：每次代码变更均由 GitHub Actions 自动执行全脚本 `bash -n` 语法检查、`SKILL.md` 结构校验与敏感信息扫描。

---

## 目录结构

```text
win2mac-mini-kit/
├── .github/
│   ├── workflows/ci.yml          # 自动语法检查、Skill 校验与安全扫描
│   ├── ISSUE_TEMPLATE/           # Bug 与新模块建议模板
│   └── PULL_REQUEST_TEMPLATE.md
├── README.md
├── SKILL.md                      # 通用 AI Agent Skill 总入口
├── CONTRIBUTING.md
├── SECURITY.md
├── LICENSE                       # MIT
├── start.sh                      # 中文交互式总菜单
├── lib/
│   └── common.sh                 # 日志、dry-run、备份与清单记录公共库
├── modules/
│   ├── 01-input-windows/         # 键鼠 Windows 化
│   ├── 02-dock-window/           # Dock、窗口与效率工具
│   ├── 03-display-tablet/        # BetterDisplay 虚拟屏、Sunshine 与 USB 连平板
│   ├── 04-remote-power/          # 电源体检与 UU 远控排障
│   └── 05-storage-apps/          # 外置盘软链、装机清单与合规授权框架
└── scripts/
    └── restore.sh                # 一键回滚
```

## 开源协议

[MIT License](LICENSE)
