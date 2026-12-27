# 模块 3 · 屏幕缩放与平板扩展 / 串流

针对两种高频 Mac mini 场景整理：
1. **外接 2K 实体显示器字体发糊**：macOS 默认只对 4K/5K 屏开启高清缩放（HiDPI），2K 屏往往需要 `BetterDisplay` 开启 HiDPI；
2. **无显示器（Headless）Mac mini + 平板当主屏 / 便携副屏**：
   - **无线高清方案（推荐日常）**：`BetterDisplay`（虚拟屏 + HiDPI）+ `Sunshine`（Mac 端推流）+ `Moonlight`（安卓/华为平板或 iPad 接收）；
   - **纯离线有线方案（高铁/无 Wi-Fi）**：macOS 自带「屏幕共享」+ `adb reverse` USB 端口转发 + 平板端 `AVNC`（或其他 VNC 客户端）。

---

## 一、无线串流实战指南（BetterDisplay + Sunshine + Moonlight）

### 1. 安装位置建议
- **`BetterDisplay.app`** 和 **`Sunshine.app`** 均建议直接安装在内置盘 **`/Applications`**，不要放外置盘软链——两者依赖开机自启和系统录屏权限，放内置盘更稳定。

### 2. 避坑清单（真实踩坑汇总）
1. **点开 `Sunshine` 没弹出窗口？**  
   正常！`Sunshine` 在 macOS 上是后台服务，没有普通桌面窗口。打开浏览器访问 **`https://localhost:47990`** 进入 Web 控制台完成初始账号设置与配对（顶部菜单栏图标也可能被 `Ice` 折叠藏起）。
2. **平板 `Moonlight` 连上后黑屏？**  
   查看 `~/.config/sunshine/sunshine.log`，90% 会看到 `No screen capture permission!`。  
   解决：打开「系统设置 → 隐私与安全性 → 录屏与系统录音」，勾选 **`Sunshine`**（若列表里没有，点左下角 `+` 添加 `/Applications/Sunshine.app`），然后彻底退出并重新打开 `Sunshine`。
3. **BetterDisplay 14 天试用与免费版边界**  
   - 14 天试用期结束后会自动退回免费版；基础默认虚拟屏仍可用，但**自定义任意比例（如平板 3:2 / 16:10）、自定义 HiDPI 清晰档位、高刷/HDR** 需要 Pro 买断版。
   - 建议先用 14 天跑通全流程，确认满意后再决定是否购买 Pro，或用十几元的硬件 HDMI 显卡欺骗器替代虚拟屏。
4. **无显示器 Mac mini 冷启动 4 项就绪检查**  
   想要按下 Mac mini 电源键 → 等 30 秒 → 平板 `Moonlight` 直接秒连，需同时满足：
   - **FileVault（文件保险箱）已关闭**（否则开机卡在加密解锁前，连不上网也进不了桌面）；
   - **自动登录已开启**（无屏幕时不必盲输开机密码）；
   - **`BetterDisplay` 和 `Sunshine` 都已加入「登录项」开机自启**；
   - *冷启动竞态提醒*：极少数情况下重启后 `Sunshine` 比 `BetterDisplay` 快启动 1～2 秒导致画面比例不对，重开一次 `Sunshine` 即可恢复。

---

## 二、一键切换虚拟屏缩放脚本（`virtual-display.sh`）

```bash
# 查看当前虚拟屏状态（不修改）
bash modules/03-display-tablet/virtual-display.sh --inspect

# 交互式切换清晰缩放档位或开关虚拟屏（可指定虚拟屏名称，默认自动探测）
bash modules/03-display-tablet/virtual-display.sh --name MyPad
```

脚本内置**防误断保护**：如果检测到当前系统只剩这一块在线屏幕，会阻止你误选“断开虚拟屏”，避免无头 Mac mini 失去唯一画面。

---

## 三、纯离线 USB 有线连平板（`usb-tablet-vnc.sh`）

适合动车、出差或没有同一 Wi-Fi 的场景（仅需一根支持数据传输的双头 Type-C 线 + `adb`）：

1. 在 Mac 上打开「系统设置 → 通用 → 共享 → **屏幕共享**」（监听 `5900` 端口）。
2. 在安卓/华为平板上打开「开发者选项 → **USB 调试**」，安装 `AVNC`（或任意 VNC 客户端）。
3. 插上数据线后运行：
   ```bash
   bash modules/03-display-tablet/usb-tablet-vnc.sh
   ```
4. 平板端 `AVNC` 地址填 **`127.0.0.1`**，账号密码填 Mac 登录账户与密码即可走纯 USB 有线直连。
