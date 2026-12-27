---
name: win2mac-mini-kit
description: 面向从 Windows 迁移到 Mac mini 新手的全套适配与排障技能。按需引导并安全配置键鼠 Windows 化（Karabiner 多模式外接键盘 + 滚轮方向）、高频 Dock 与窗口效率、BetterDisplay+Sunshine/USB 平板扩展屏、UU 远程与电源体检排障、外置盘装软件与装机清单。所有改动强制支持先只读检查、--dry-run 预览、自动备份与一键回滚。
---

# win2mac-mini-kit（Agent Skill 总入口）

当用户是刚从 Windows 转到 macOS / Mac mini 的新手，提出键鼠习惯不适应、窗口/Dock 难用、外接 2K 屏发糊、平板当副屏/无线串流、UU 远程看不到鼠标、关机能否远程开机、外置盘装软件等问题时，使用本 Skill。

## 核心工作原则（必须遵守）

1. **先只读体检，再征求确认，最后执行写入**
   - 修改任何系统偏好、Karabiner 规则、Dock 列表、电源设置或文件链接前，先运行对应模块的 `--inspect` 或 `--dry-run`，把检测结果和拟修改内容展示给用户。
   - 用户明确同意后再执行真实写入；每次写入都会自动备份到 `~/.win2mac-mini-kit/backups/`。
2. **绝不硬编码个人设备或隐私路径**
   - 键盘设备 ID 必须实时通过 `karabiner_cli --list-connected-devices` 探测，且采用增量合并（保留旧模式如 USB，再追加蓝牙/2.4G）。
   - 外置盘路径必须由用户指定或实时检测 `/Volumes/`，禁止写死特定卷名。
3. **严守安全红线**
   - 禁止存储明文登录密码，禁止编写自动模拟输入系统密码的脚本。
   - 涉及“减少反复输密码/确认”的需求，一律只参考 `modules/05-storage-apps/safe-auth-framework.md` 中的正规 macOS 授权机制。
4. **修改后必须做实测与回读校验**
   - Karabiner 改完后必须跑 `karabiner_cli --lint-complex-modifications` 并检查日志热重载；
   - Dock 改完后必须回读 `defaults export com.apple.dock -` 确认无无效路径或 `AppTranslocation` 临时路径；
   - 任何需要用户物理按键/肉眼确认的项，必须如实标明“未代测，请用户实测”。

## 5 大模块路由表

根据用户当前需求，按需读取对应模块的 `README.md` 并调用脚本（不要一次性把 5 个模块全改掉）：

| 用户诉求 | 加载文档 | 可执行脚本 |
| --- | --- | --- |
| 键鼠不像 Windows（`Ctrl↔Cmd`、防误触 `Cmd+Q`、切蓝牙失效、滚轮反向、指针加速） | `modules/01-input-windows/README.md` | `bash modules/01-input-windows/setup-input.sh` |
| Dock 太乱、常用软件找不到、想点图标最小化、整理菜单栏 | `modules/02-dock-window/README.md` | `bash modules/02-dock-window/setup-dock-window.sh` |
| 平板变无线/有线扩展屏、2K 屏发糊、BetterDisplay + Sunshine + Moonlight / AVNC | `modules/03-display-tablet/README.md` | `bash modules/03-display-tablet/virtual-display.sh`、`bash modules/03-display-tablet/usb-tablet-vnc.sh` |
| UU 远程看不到鼠标/鼠键失效、Mac mini 关机能否远程开、防休眠设置 | `modules/04-remote-power/README.md` | `bash modules/04-remote-power/check-remote-power.sh` |
| 256G 内置盘不够想把大软件装外置盘、新手必装软件清单、减少反复确认框架 | `modules/05-storage-apps/README.md`、`modules/05-storage-apps/safe-auth-framework.md` | `bash modules/05-storage-apps/link-external-app.sh`、`bash modules/05-storage-apps/install-apps.sh` |
| 改坏了想撤销 | — | `bash scripts/restore.sh` |

## 推荐首次对话引导流程

1. 先运行 `bash start.sh status` 做一次无侵入只读体检，摸清用户当前的硬件、系统、外接键盘、Dock 和电源状态。
2. 问清用户当下最痛的 1～2 个点（不要一次抛出十几项变更）。
3. 针对用户选定的模块，先用 `--dry-run` 展示将要改什么，确认后再应用，并告知备份路径和 `bash scripts/restore.sh` 回滚方式。
