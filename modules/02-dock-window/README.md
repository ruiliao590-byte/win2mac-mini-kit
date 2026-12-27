# 模块 2 · 桌面、Dock 与窗口效率

解决 Windows 用户在 Mac mini 上最常见的三个别扭点：
1. **程序坞（Dock）塞满不用的苹果自带软件**，高频软件反倒要每次去「访达 → 应用程序」翻半天；
2. **点一下底部图标不会像 Windows 任务栏那样最小化**；
3. **误以为要在「应用程序」里建子文件夹分类软件**——其实直接移动 `/Applications` 里的 `.app` 本体容易破坏自动更新和系统权限，更稳妥的做法是 **Dock 放高频 + Raycast/Spotlight 秒开其余软件**。

## 包含能力

1. **只读体检 + Spotlight 使用频次分析**
   - 读取 `/Applications` 下软件的 Spotlight `kMDItemUseCount` 使用次数，生成你的真实高频清单；
   - 自动检测 Dock 里是否存在失效路径或临时的 `AppTranslocation` 路径（常发生在直接从下载目录拖入或未正式安装时）。
2. **高频 Dock 一键整理（先预览、后备份、再应用）**
   - 根据使用频率自动保留前 N 个高频软件 + `系统设置`，移走不常用默认图标（**绝不删除软件本身**，只取消底部固定）。
   - 自动把 `AppTranslocation` 临时路径修复为正式的 `/Applications/xxx.app`。
3. **窗口习惯小优化**
   - 开启「将窗口最小化到应用程序图标」（`com.apple.dock minimize-to-application = 1`），最小化后不额外拉长 Dock；
   - 可选配置双击窗口标题栏动作（放大 / 最小化）。

## 强烈推荐搭配的 4 个效率工具

| 工具 | 解决的 Windows 习惯痛点 | 说明 |
| --- | --- | --- |
| **`ClickAgain`** | 点击 Dock 图标弹出/最小化窗口 | 最接近 Windows 任务栏「再点一下就缩小」的手感 |
| **`Raycast`** | 替代频繁翻「访达 → 应用程序」 | 呼出后敲 2 个字母秒开任何软件，还自带 `Win+V` 同款剪贴板历史 |
| **`Ice`** | 顶部菜单栏图标太多挤在一起 | 开源免费的菜单栏图标收纳工具 |
| **`AltTab`** | `Alt + Tab` 按「每个窗口」而非「每个应用」切换 | 同一个浏览器开多个窗口时，比 macOS 自带 `Cmd + Tab` 更顺手 |

## 用法示例

```bash
# 只读体检：查看当前 Dock、高频软件排行、窗口设置和效率工具
bash modules/02-dock-window/setup-dock-window.sh --inspect

# 预览高频 Dock 整理结果（不改真实配置）
bash modules/02-dock-window/setup-dock-window.sh --fix-dock --limit 12 --dry-run

# 交互式引导整理 Dock 与窗口习惯
bash modules/02-dock-window/setup-dock-window.sh
```
