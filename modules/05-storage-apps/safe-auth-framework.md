# 减少 macOS 反复输密码与授权确认的合规安全框架

从 Windows 转到 macOS 的新手，常觉得“装软件、改系统设置、跑命令动不动就弹密码框太烦了”。

> **安全红线声明**  
> 本开源仓库**不提供、也不建议**任何“明文保存登录密码”或“后台模拟敲密码”的脚本。这类做法存在极高的凭证泄露风险，也容易触发 macOS 安全机制或被误报为恶意程序。

本文整理 4 套 **macOS 原生且安全** 的减负思路框架，供你按自己的设备条件合规定制。

---

## 思路 1：批量任务用“单次原生授权”替代逐条输密码

不要每装一个软件就敲一次密码，把需要管理员权限的操作收拢到同一次授权会话里：

- **Homebrew 批量安装（最省心）**：把常用工具写进 `Brewfile`，执行一次 `brew bundle`；大多 Cask 甚至不需要管理员密码，仅少数带 `.pkg` 的会在同一会话内复用 sudo 缓存。
- **macOS 原生图形授权框（如果你自己写本机 GUI 封装）**：
  - 使用 macOS 官方的 `osascript` 原生管理员弹窗，由系统安全框直接鉴权、脚本本身**不接触也不保存任何密码**：
    ```bash
    osascript -e 'do shell script "echo authorized" with administrator privileges'
    ```

## 思路 2：用 Touch ID / Apple Watch 替代手敲 `sudo` 密码（支持硬件时）

如果你配了带 **Touch ID 的妙控键盘**，或者日常戴着 **Apple Watch**，可以启用 macOS 官方支持的 PAM 模块，终端执行 `sudo` 时只需按一下指纹（或双击手表侧键），无需手输密码：

1. 查看系统自带模板：`/etc/pam.d/sudo_local.template`
2. 复制并启用 `pam_tid.so`（因为用的是 `sudo_local`，系统大版本升级后也不会被覆盖）：
   ```bash
   sudo cp /etc/pam.d/sudo_local.template /etc/pam.d/sudo_local
   # 用编辑器取消 auth sufficient pam_tid.so 前面的注释即可
   ```

## 思路 3：把“频繁装机期”和“日常使用期”分开

- **第 1 天集中装机**：集中跑完 `Brewfile`、开好隐私权限（辅助功能、录屏与系统录音、输入监控），之后几周几乎不会再频繁弹管理员密码。
- **避免把需要系统权限的软件装在外置盘**：外置盘挂载延迟或路径变化容易让 macOS 重新要求授权（详见本模块 `README.md`）。

## 思路 4：理解 Gatekeeper 拦截弹窗（不要盲目关闭全局安全）

第一次打开从 GitHub 下载的开源小工具时，macOS 常提示“无法验证开发者”：
- **不推荐**全局关闭 Gatekeeper（`spctl --master-disable`），会降低整机安全性；
- **推荐做法（仅针对你明确信任的单个开源软件）**：
  1. 图形界面：在「系统设置 → 隐私与安全性」底部点一次 **「仍要打开」**；
  2. 或只对这一个已核验来源的 `.app` 清除隔离属性：
     ```bash
     xattr -dr com.apple.quarantine "/Applications/某个信任的软件.app"
     ```
