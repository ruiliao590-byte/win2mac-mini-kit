# win2mac-mini-kit

> **Windows-to-Mac mini starter kit & AI Agent Skill.**  
> Modular, reversible setup scripts, troubleshooting playbooks, and a universal `SKILL.md` for Windows users migrating to macOS / Mac mini (input remapping, Dock/window ergonomics, tablet streaming via BetterDisplay + Sunshine/ADB, remote-control fixes, and external-SSD app management).

面向**从 Windows 刚转到 Mac mini 的新手**整理的实战配置套件，同时支持两种用法：
- **不用 AI 的新手**：终端一行命令启动中文交互菜单，按需勾选，先预览再改，随时一键回滚。
- **使用 AI 编程助手的用户**（Antigravity / Claude Code / Codex / Cursor 等）：直接把本仓库作为 **Agent Skill** 加载，让 AI 先体检你的电脑，再按你的习惯逐项配置。

---

## 为什么做这个项目？

很多 Windows 老用户第一次买 Mac mini（尤其是 256G 乞丐版 + 第三方机械键盘 + 2K 屏/无头搭配平板），刚开机就会连踩一串坑：
- 复制粘贴、切窗口、滚轮方向全反了；按 `Ctrl + Q` 甚至直接把整个软件/游戏关掉；
- 键盘从有线切到蓝牙/2.4G 后，之前配好的改键规则突然全部失效；
- Dock 塞满苹果自带图标，常用软件反而要每次去“应用程序”里翻；
- 无显示器 Mac mini 用 **UU 远程** 连上后，插在 Mac 上的鼠标在画面里“完全消失”；
- 想把安卓/华为平板或 iPad 当 Mac mini 的高清无线屏 / 离线有线屏，被 `BetterDisplay` + `Sunshine` + `adb` 折腾半天；
- 256G 内置盘吃紧，想把大软件放外置盘，又不知道哪些软件适合软链、哪些必须留内置盘。

这个仓库把这些真实踩坑和可复用脚本拆成了 **5 个互不绑定的模块**，你缺哪块用哪块。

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

把本仓库（或其中的 `SKILL.md`、`modules/`、`lib/`、`scripts/`）放到你的 AI 助手 Skill 目录，对 AI 说：
> “用 `win2mac-mini-kit` 帮我体检一下这台 Mac mini，然后把外接键盘改成 Windows 习惯。”

AI 会按 `SKILL.md` 的约束先只读检测、再列出改动预览、等你确认后自动备份并应用。

---

## 5 大核心模块一览

| 模块 | 解决什么问题 | 核心能力 |
| --- | --- | --- |
| **01 · 键鼠 Windows 化** | 键位别扭、误触退出、切蓝牙失效、滚轮反向 | 自动探测当前所有非苹果外接键盘（有线/蓝牙/2.4G 增量兼容）；提供「标准 Windows」与「作者同款」两套 Karabiner 预设；支持关闭自然滚动与指针加速引导 |
| **02 · 桌面与窗口效率** | Dock 杂乱、点图标不能最小化、找软件慢 | 读取 Spotlight 使用频率预览整理 Dock（自动修复 `AppTranslocation` 路径）；开启最小化到图标；搭配 `ClickAgain` / `Raycast` / `Ice` / `AltTab` 指南 |
| **03 · 屏幕与平板扩展** | 无头 Mac mini 黑屏/发糊、平板当副屏 | `BetterDisplay` HiDPI 虚拟屏一键切缩放（防误断唯一屏幕）；`Sunshine + Moonlight` 无线串流与冷启动自启清单；`adb + 屏幕共享 + AVNC` 纯离线 USB 有线连平板脚本 |
| **04 · 远程与电源排障** | UU 远程看不见鼠标、关机能否远程开机 | `pmset` 电源与远程就绪体检脚本（不休眠/来电自启/FileVault/网卡检查）；UU 远控“鼠标消失/触控冲突/观看模式”实测排障指南 |
| **05 · 外置盘与装机清单** | 256G 空间吃紧、不知道装什么软件、反复授权烦 | 自选外置盘路径的软链脚本（区分适合外置与必须内置的 App）；精选 `Brewfile`；不含密码的「减少反复确认」合规安全思路框架 |

---

## 安全与回滚承诺

1. **绝不含隐私与不安全密码脚本**：仓库内不包含任何明文密码、个人账号、设备序列号或模拟代敲密码的脚本。关于减少反复确认，仅在 [safe-auth-framework.md](modules/05-storage-apps/safe-auth-framework.md) 中介绍 macOS 正规授权方案。
2. **改前必备份**：所有写入配置的脚本都会自动备份原文件/偏好到 `~/.win2mac-mini-kit/backups/<时间戳>_<模块名>/`。
3. **随时一键回滚**：改完觉得不顺手，直接运行：
   ```bash
   bash scripts/restore.sh
   ```

---

## 目录结构

```text
win2mac-mini-kit/
├── README.md
├── SKILL.md                      # 通用 AI Agent Skill 总入口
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
