# 模块 1 · 键鼠 Windows 化

把外接第三方机械键盘和鼠标在 macOS 上的基础操作逻辑尽量贴近 Windows，避免初用 Mac 时的误触退出与手忙脚乱。

## 包含能力

1. **自动探测外接键盘（有线 / 蓝牙 / 2.4G 增量兼容）**
   - 三模键盘在不同连接模式下往往会上报**不同的 `vendor_id` / `product_id`**，导致刚切到蓝牙时改键规则突然失效。
   - 本模块通过 `karabiner_cli --list-connected-devices` 实时扫描当前连接的非苹果键盘，并将设备 ID **增量合并**到配置中——切一次模式运行一次即可同时兼容多种连接方式，不会覆盖旧模式。

2. **两套可选键位预设（基于 Karabiner-Elements）**
   - **`standard-win`（标准 Windows 习惯，推荐多数新手）**：
     - 底层 `Ctrl ↔ Cmd` 互换：`Ctrl + C / V / X / A / Z / S / F / W / T` 全部按 Windows 习惯生效；
     - `Alt + Tab`（含 `Alt + Shift + Tab`）切换应用；
     - **`Alt + F4`** 彻底退出整个软件（等效 `Cmd + Q`）；
     - **`Ctrl + Q`** 直接屏蔽（防止误按直接关掉整个软件）；
     - `Home / End` 跳行首 / 行尾；
     - `Ctrl + ←/→` 按词跳转、`Ctrl + Backspace / Delete` 按词删除。
   - **`author-style`（作者同款预设）**：
     - 底层 `Ctrl ↔ Cmd` 互换（`Ctrl + C / V / X / A / Z / S / F / W / T` 全保留）；
     - **`Ctrl + Q`** → 最小化当前窗口到程序坞（等效 `Cmd + M`）；
     - **`Ctrl + W`** → 关闭当前标签页 / 窗口（等效 `Cmd + W`）；
     - **`Ctrl + 1`** → 彻底退出整个软件（等效 `Cmd + Q`，注意在浏览器里会覆盖“切到第 1 标签页”）；
     - `Alt + Tab` 切换应用。

3. **鼠标滚轮方向与指针加速**
   - 可选一键关闭 macOS「自然滚动」（`com.apple.swipescrolldirection = 0`），恢复 Windows 滚轮方向（需要注销重登或配合 `LinearMouse` 立即生效）。
   - 推荐安装 **`LinearMouse`**（见模块 5 清单），可独立控制鼠标滚轮方向与关闭指针加速，而不影响触控板。

## 用法示例

```bash
# 仅只读查看当前键盘设备、Karabiner 与滚轮状态
bash modules/01-input-windows/setup-input.sh --inspect

# 预览将对 Karabiner 写入哪些改动（不修改真实配置）
bash modules/01-input-windows/setup-input.sh --preset standard-win --dry-run

# 交互式选择键盘与预设并应用（写入前自动备份）
bash modules/01-input-windows/setup-input.sh
```

## 实用避坑提醒

- **为什么把 `Ctrl ↔ Cmd` 放在设备级 `simple_modifications`？**  
  Karabiner 先执行 `simple_modifications` 再执行 `complex_modifications`，把基础互换放在第一阶段可以确保第二阶段的组合键（如 `Ctrl + Q`、`Alt + F4`、`Ctrl + 1`）匹配顺序 100% 确定，不踩冲突坑。
- **玩游戏（如 Dota 2）或重度用终端怎么办？**  
  如果你在游戏里需要用到原生 `Ctrl + Q`（加点）或 `Ctrl + 1`（编队），记得在 Karabiner 对应规则里加 `frontmost_application_unless` 豁免该游戏，否则会误触发最小化或退出。
- **想恢复原样**：运行 `bash scripts/restore.sh`。
