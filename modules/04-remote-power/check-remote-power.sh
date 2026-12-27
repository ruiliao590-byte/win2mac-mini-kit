#!/usr/bin/env bash
# 模块 4：Mac mini 远程控制与电源就绪体检脚本（只读优先；调整 pmset 需显式授权）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

APPLY_NO_SLEEP=0
DISPLAY_SLEEP_MIN=10
AUTO_YES=0

usage() {
  cat <<'EOF'
用法：bash modules/04-remote-power/check-remote-power.sh [选项]

选项：
  --apply-no-sleep        应用推荐远程电源配置（需管理员 sudo 授权：系统不休眠、屏幕 10 分钟息屏、来电自启、网络唤醒）
  --display-sleep <分钟>  指定屏幕息屏分钟数（默认 10）
  --dry-run               仅预览命令，不执行 sudo pmset
  --yes                   跳过确认
  -h, --help              显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply-no-sleep) APPLY_NO_SLEEP=1; shift ;;
    --display-sleep)  DISPLAY_SLEEP_MIN="${2:-10}"; shift 2 ;;
    --dry-run)        W2M_DRY_RUN=1; shift ;;
    --yes)            AUTO_YES=1; shift ;;
    -h|--help)        usage; exit 0 ;;
    *)                log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

log_title "模块 4 只读体检：远程控制与电源状态"

PM_OUT="$(pmset -g 2>/dev/null || true)"
get_pm() {
  echo "$PM_OUT" | awk -v k="$1" '$1==k {print $2; exit}'
}

SLEEP_VAL="$(get_pm sleep)"
DISP_VAL="$(get_pm displaysleep)"
AUTO_VAL="$(get_pm autorestart)"
WOMP_VAL="$(get_pm womp)"

echo "电源核心参数："
printf "  - 系统休眠 (sleep)           : %s  %s\n" "${SLEEP_VAL:-?}" "$([[ "$SLEEP_VAL" == "0" ]] && echo "[推荐: 永不休眠]" || echo "[提示: 远程主机建议设为 0]")"
printf "  - 屏幕息屏 (displaysleep)    : %s 分钟\n" "${DISP_VAL:-?}"
printf "  - 来电自启 (autorestart)     : %s  %s\n" "${AUTO_VAL:-?}" "$([[ "$AUTO_VAL" == "1" ]] && echo "[已开]" || echo "[未开]")"
printf "  - 网络唤醒 (womp)            : %s  (仅唤醒睡眠，无法唤醒彻底关机)\n" "${WOMP_VAL:-?}"

FV_OUT="$(fdesetup status 2>&1 || echo "未知")"
echo ""
echo "冷启动与远程连通检查："
if [[ "$FV_OUT" == *"Off"* ]]; then
  log_ok "FileVault 磁盘加密：${FV_OUT}（重启后不会卡在解锁前断网）"
else
  log_warn "FileVault 磁盘加密：${FV_OUT}（注意：开启状态下重启需先本地输密码才能连网）"
fi

# 检查网卡状态（脱敏，不打印具体 IP 或 MAC 地址）
ETH_STATUS="$(ifconfig en0 2>/dev/null | awk '/status:/ {print $2}' || echo "unknown")"
WIFI_STATUS="$(ifconfig en1 2>/dev/null | awk '/status:/ {print $2}' || echo "unknown")"
printf "  - 有线网口 (en0) 状态        : %s %s\n" "${ETH_STATUS:-unknown}" "$([[ "$ETH_STATUS" == "active" ]] && echo "[推荐: 稳定]" || echo "[未插线，长期远程建议插网线]")"
printf "  - Wi-Fi (en1) 状态           : %s\n" "${WIFI_STATUS:-unknown}"

# 检查屏幕共享 5900、UU 远程、Sunshine
if lsof -nP -iTCP:5900 -sTCP:LISTEN >/dev/null 2>&1; then
  log_ok "macOS 屏幕共享（5900 端口）：已开启"
else
  log_info "macOS 屏幕共享（5900 端口）：未开启"
fi

if pgrep -fi "UURemote" >/dev/null 2>&1; then
  log_ok "UU 远程：进程运行中"
elif [[ -d "/Applications/UURemote.app" ]]; then
  log_warn "UU 远程：已安装但当前未运行"
else
  log_info "UU 远程：未安装"
fi

if pgrep -fi "Sunshine" >/dev/null 2>&1; then
  log_ok "Sunshine 串流服务：运行中"
elif [[ -d "/Applications/Sunshine.app" ]]; then
  log_warn "Sunshine：已安装但当前未运行"
fi

if [[ "$APPLY_NO_SLEEP" == "0" ]]; then
  echo ""
  log_info "如需配置「系统不休眠 + 10 分钟息屏 + 来电自启 + 网络唤醒」，可运行："
  echo "  bash modules/04-remote-power/check-remote-power.sh --apply-no-sleep"
  log_info "UU 远程如遇鼠标看不见/点不动，请查看：modules/04-remote-power/README.md"
  exit 0
fi

echo ""
log_title "准备应用推荐远程电源配置（pmset）"
echo "将执行（需要管理员权限 sudo）："
echo "  sudo pmset -a sleep 0 displaysleep $DISPLAY_SLEEP_MIN disksleep 0 autorestart 1 womp 1"
echo ""

if [[ "$W2M_DRY_RUN" == "1" ]]; then
  log_info "[dry-run] 预览模式：未执行 sudo pmset。"
  exit 0
fi

if ! confirm_action "确认应用上述电源设置吗？" "$AUTO_YES"; then
  log_info "已取消。"
  exit 0
fi

sudo pmset -a sleep 0 displaysleep "$DISPLAY_SLEEP_MIN" disksleep 0 autorestart 1 womp 1
log_ok "电源设置已更新。当前 pmset 核心值："
pmset -g | grep -E "sleep|displaysleep|disksleep|autorestart|womp"
