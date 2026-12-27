#!/usr/bin/env bash
# win2mac-mini-kit 总入口：中文交互式菜单 + 子命令分发

set -euo pipefail

W2M_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export W2M_ROOT
# shellcheck source=lib/common.sh
source "$W2M_ROOT/lib/common.sh"

require_macos

usage() {
  cat <<'EOF'
win2mac-mini-kit — Windows 用户上手 Mac mini 实用配置套件

用法：
  bash start.sh                    启动中文交互式菜单
  bash start.sh --dry-run          以「仅预览不修改」模式启动交互菜单
  bash start.sh status             一键只读体检（键鼠/Dock/屏幕/电源/外置盘）
  bash start.sh restore            启动一键回滚
  bash start.sh -h | --help        显示帮助
EOF
}

run_status_check() {
  log_title "Mac mini 当前环境只读体检"
  bash "$W2M_ROOT/modules/01-input-windows/setup-input.sh" --inspect || true
  bash "$W2M_ROOT/modules/02-dock-window/setup-dock-window.sh" --inspect || true
  bash "$W2M_ROOT/modules/04-remote-power/check-remote-power.sh" || true
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) W2M_DRY_RUN=1; shift ;;
    status)    run_status_check; exit 0 ;;
    restore)   shift; exec bash "$W2M_ROOT/scripts/restore.sh" "$@" ;;
    -h|--help) usage; exit 0 ;;
    *)         log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

while true; do
  echo ""
  echo "============================================================"
  echo "  win2mac-mini-kit · Windows 新手上手 Mac mini 配置菜单"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    echo "  当前模式：[DRY-RUN 预览模式 - 不会改动真实配置]"
  else
    echo "  当前模式：[正式模式 - 每次修改前自动备份到 ~/.win2mac-mini-kit]"
  fi
  echo "============================================================"
  echo "  1) [模块 1] 键鼠 Windows 化（自动探测外接键盘 + 多套预设 + 滚轮方向）"
  echo "  2) [模块 2] 桌面与效率（高频 Dock 整理 + 窗口最小化习惯 + 效率工具检查）"
  echo "  3) [模块 3] 屏幕与平板扩展（BetterDisplay 虚拟屏缩放 / USB 有线连平板）"
  echo "  4) [模块 4] 远程控制与电源体检（不休眠/开机边界检查 + UU 远控排障）"
  echo "  5) [模块 5] 外置盘装软件与装机清单（外置盘软链 / Homebrew 清单）"
  echo "  ------------------------------------------------------------"
  echo "  6) 一键只读体检（不改任何配置，快速看全机状态）"
  echo "  7) 切换预览模式（当前：$([[ "$W2M_DRY_RUN" == "1" ]] && echo "开启" || echo "关闭")）"
  echo "  8) 一键回滚历史备份"
  echo "  0) 退出"
  echo ""
  printf "请输入数字后按回车："
  read -r choice || exit 0

  DRY_FLAG=()
  [[ "$W2M_DRY_RUN" == "1" ]] && DRY_FLAG=(--dry-run)

  case "$choice" in
    1) bash "$W2M_ROOT/modules/01-input-windows/setup-input.sh" "${DRY_FLAG[@]}" ;;
    2) bash "$W2M_ROOT/modules/02-dock-window/setup-dock-window.sh" "${DRY_FLAG[@]}" ;;
    3)
      echo ""
      echo "  a) 切换/开关 BetterDisplay 虚拟屏分辨率（支持 HiDPI 与防误断）"
      echo "  b) 纯离线 USB 有线连平板（macOS 屏幕共享 + adb 端口转发）"
      echo "  c) 查看模块 3 完整实战指南路径"
      printf "请选择 [a/b/c]："
      read -r sub || true
      case "$sub" in
        a|A) bash "$W2M_ROOT/modules/03-display-tablet/virtual-display.sh" "${DRY_FLAG[@]}" ;;
        b|B) bash "$W2M_ROOT/modules/03-display-tablet/usb-tablet-vnc.sh" "${DRY_FLAG[@]}" ;;
        c|C) log_info "文档位于：$W2M_ROOT/modules/03-display-tablet/README.md" ;;
        *)   log_warn "已返回主菜单。" ;;
      esac
      ;;
    4) bash "$W2M_ROOT/modules/04-remote-power/check-remote-power.sh" "${DRY_FLAG[@]}" ;;
    5)
      echo ""
      echo "  a) 将外置盘 App 链接/迁移到 /Applications"
      echo "  b) 预览或通过 Homebrew 批量安装新手精选软件（Brewfile）"
      echo "  c) 查看外置盘策略与「安全减免反复确认」思路文档路径"
      printf "请选择 [a/b/c]："
      read -r sub || true
      case "$sub" in
        a|A) bash "$W2M_ROOT/modules/05-storage-apps/link-external-app.sh" "${DRY_FLAG[@]}" ;;
        b|B) bash "$W2M_ROOT/modules/05-storage-apps/install-apps.sh" "${DRY_FLAG[@]}" ;;
        c|C)
          log_info "模块 5 说明：$W2M_ROOT/modules/05-storage-apps/README.md"
          log_info "安全授权框架：$W2M_ROOT/modules/05-storage-apps/safe-auth-framework.md"
          ;;
        *)   log_warn "已返回主菜单。" ;;
      esac
      ;;
    6) run_status_check ;;
    7)
      if [[ "$W2M_DRY_RUN" == "1" ]]; then
        W2M_DRY_RUN=0
        log_warn "已切换为【正式模式】（写入前会自动备份）。"
      else
        W2M_DRY_RUN=1
        log_ok "已切换为【预览模式 dry-run】（只读不写入）。"
      fi
      ;;
    8) bash "$W2M_ROOT/scripts/restore.sh" "${DRY_FLAG[@]}" ;;
    0) log_info "已退出。"; exit 0 ;;
    *) log_warn "无效选项：$choice" ;;
  esac
done
