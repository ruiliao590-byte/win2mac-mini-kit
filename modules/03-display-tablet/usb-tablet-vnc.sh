#!/usr/bin/env bash
# 模块 3：纯离线 USB 有线连平板（macOS 屏幕共享 5900 + adb reverse 端口转发 -> 平板 AVNC 连 127.0.0.1）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

PORT=5900
ADB_BIN=""

usage() {
  cat <<'EOF'
用法：bash modules/03-display-tablet/usb-tablet-vnc.sh [选项]

选项：
  --adb <路径>     手动指定 adb 可执行文件路径（默认自动搜索）
  --port <端口>    指定转发端口（默认 5900，对应 macOS 屏幕共享）
  --dry-run        仅检查环境与设备，不执行端口转发
  -h, --help       显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --adb)     ADB_BIN="${2:-}"; shift 2 ;;
    --port)    PORT="${2:-5900}"; shift 2 ;;
    --dry-run) W2M_DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *)         log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

find_adb() {
  if [[ -n "$ADB_BIN" && -x "$ADB_BIN" ]]; then
    echo "$ADB_BIN"
    return 0
  fi
  if command -v adb >/dev/null 2>&1; then
    command -v adb
    return 0
  fi
  local candidates=(
    "$HOME/.local/bin/adb"
    "$HOME/.local/platform-tools/adb"
    "/opt/homebrew/bin/adb"
    "/usr/local/bin/adb"
    "$HOME/Library/Android/sdk/platform-tools/adb"
  )
  for c in "${candidates[@]}"; do
    if [[ -x "$c" ]]; then
      echo "$c"
      return 0
    fi
  done
  return 1
}

log_title "纯离线 USB 有线连平板（adb reverse tcp:${PORT}）"

if ! ADB_BIN="$(find_adb)"; then
  log_err "未找到 adb 工具。"
  log_info "可用 Homebrew 一键安装：brew install --cask android-platform-tools"
  exit 1
fi
log_ok "已定位 adb：$ADB_BIN"

if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  log_ok "macOS 端口 $PORT 已处于监听状态（屏幕共享已开启）。"
else
  log_warn "未检测到端口 $PORT 监听！请先打开：系统设置 → 通用 → 共享 → 开启「屏幕共享」。"
fi

log_info "正在检测通过数据线连接的平板……"
ADB_OUT="$("$ADB_BIN" devices 2>&1 || true)"
DEVICES="$(echo "$ADB_OUT" | awk 'NR>1 && $2=="device" {print $1}')"
UNAUTH="$(echo "$ADB_OUT" | awk 'NR>1 && $2=="unauthorized" {print $1}')"

if [[ -n "$UNAUTH" ]]; then
  log_warn "检测到平板，但尚未授权 USB 调试！"
  log_info "请解锁平板屏幕，在弹窗中勾选「始终允许」并点「确定」，然后重跑本脚本。"
  exit 1
fi

if [[ -z "$DEVICES" ]]; then
  log_warn "暂未检测到通过 USB 调试在线的平板。请检查："
  echo "  1. 双头 Type-C 线是否支持数据传输并插紧（建议插 Mac 背面雷雳口）；"
  echo "  2. 平板是否开启「开发者选项 → USB 调试」；"
  echo "  3. 平板下拉通知栏确认 USB 连接方式并允许调试。"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] 检查结束（无在线设备，未执行转发）。"
    exit 0
  fi
  exit 1
fi

log_ok "检测到在线 USB 设备（数量：$(echo "$DEVICES" | wc -l | tr -d ' ')）。"

if [[ "$W2M_DRY_RUN" == "1" ]]; then
  log_info "[dry-run] 将执行：\"$ADB_BIN\" reverse tcp:$PORT tcp:$PORT"
  exit 0
fi

"$ADB_BIN" reverse "tcp:$PORT" "tcp:$PORT"
log_ok "有线通道已打通！（tcp:$PORT -> tcp:${PORT}）"
echo ""
echo "下一步（平板端）："
echo "  1. 打开 AVNC（或其他 VNC 客户端）；"
echo "  2. 主机地址填：127.0.0.1（端口 ${PORT}）；"
echo "  3. 用户名和密码填你这台 Mac 的登录账号与密码。"
echo "  （使用期间不要拔线；想断开直接拔线或退出 AVNC 即可。）"
