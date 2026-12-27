# 模块 5 · 外置盘装软件、新手装机清单与安全授权框架

很多 Mac mini 入门款只有 256 GB 内置固态，但只要做好分层规划，外接一块高速 SSD（雷雳 / USB4 / USB 3.2）就可以轻松用得很舒服。

## 一、哪些软件适合放外置盘，哪些必须留内置盘？

| 分类 | 建议存放位置 | 典型例子 | 原因 |
| --- | --- | --- | --- |
| **系统权限 / 底层驱动 / 开机自启服务** | **强烈建议留内置盘 `/Applications`** | `Karabiner-Elements`、`BetterDisplay`、`Sunshine`、`UU 远程` | 涉及系统扩展、录屏/辅助功能 TCC 权限和登录前自启，放外置盘在冷启动挂载稍慢时易掉权限或启动失败 |
| **大体积媒体/游戏/独立工具软件** | **适合放外置盘 + 软链回 `/Applications`** | `IINA`、`Keka`、`Pearcleaner`、`Raycast`、`Ice`、`LinearMouse`、大型游戏库（如 Steam 库） | 省内置盘空间，软链后仍可在「访达 → 应用程序」和聚焦搜索里正常找到 |
| **大素材 / 模型 / 下载 / 工作项目** | **优先放外置盘** | AI 模型、视频素材、项目仓库、虚拟机镜像 | 真正吃空间的其实是数据而非小工具本体 |

> 小贴士：安装完 `.dmg` 里的软件后，记得在访达左侧栏点一下安装包镜像旁边的「推出（⏏）」按钮，否则它会一直挂在侧边栏。

## 二、常用脚本

```bash
# 1. 预览精选装机清单（查看哪些已装、哪些未装）
bash modules/05-storage-apps/install-apps.sh --dry-run

# 2. 通过 Homebrew 批量安装精选装机清单
bash modules/05-storage-apps/install-apps.sh

# 3. 预览将外置盘某个 App 软链到 /Applications（路径由你自选）
bash modules/05-storage-apps/link-external-app.sh --dry-run
```

## 三、关于“减少反复输密码 / 确认”的安全框架

详见同目录文档：[safe-auth-framework.md](safe-auth-framework.md)（严格不含任何明文密码或代敲密码脚本，仅提供 macOS 正规合规方案与自定义思路框架）。
