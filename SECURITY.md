# Security Policy

## 安全红线

`win2mac-mini-kit` 是一个面向 macOS 桌面效率与迁移辅助的开源配置套件，严格遵循以下安全底线：

- **不收集任何用户数据**：所有脚本均在用户本机离线运行，无任何遥测或后台上报。
- **不存储、不代输系统密码**：本仓库不接受任何保存明文密码、自动向安全密码框注入按键或全局禁用 SIP / Gatekeeper 的提交。
- **最小权限与可回滚**：所有配置变更支持 `--dry-run` 预览，并在写入前备份至 `~/.win2mac-mini-kit/backups/`，可通过 `bash scripts/restore.sh` 随时撤销。

## 报告安全问题

如果你在脚本中发现潜在的误删风险、命令注入或安全隐患，请通过 GitHub Security Advisories 或提交 Issue 反馈，维护者会优先核实并修复。
