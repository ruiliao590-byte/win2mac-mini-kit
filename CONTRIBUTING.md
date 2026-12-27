# Contributing to win2mac-mini-kit

欢迎一起把 `win2mac-mini-kit` 做成 Windows 用户上手 Mac mini 最稳妥、最好用的实用工具集！

## 贡献原则

1. **只做安全、可逆、无侵入的改动**
   - 任何写入系统偏好或配置文件的脚本，必须支持 `--dry-run` 预览，并在修改前通过 `lib/common.sh` 自动备份。
   - **禁止**引入明文密码、自动模拟输入系统密码、绕过 macOS 系统安全机制的代码。
2. **兼容 macOS 自带 Bash 3.2**
   - macOS 默认 `/bin/bash` 为 3.2 版本，请勿使用 Bash 4+ 特性（如 `declare -A` 关联数组）；
   - 变量后紧跟中文字符或全角标点时，必须使用 `${var}` 花括号形式（CI 会自动拦截）。
3. **不要硬编码个人环境**
   - 外接键盘设备 ID、外置盘名称、虚拟屏名称、本地路径等均须动态探测或参数化。

## 提交前本地自检

```bash
# 1. 全脚本语法检查
find . -name '*.sh' -exec bash -n {} +

# 2. 只读体检与预览测试
bash start.sh status
bash start.sh --dry-run
```

## 提交流程

1. Fork 本仓库并创建新分支（如 `feat/module-xxx` 或 `fix/karabiner-rule`）；
2. 保持 commit message 清晰规范（推荐 Conventional Commits，如 `feat:`、`fix:`、`docs:`）；
3. 提交 Pull Request，确保 GitHub Actions CI 检查全部通过。
