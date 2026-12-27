#!/usr/bin/env bash
# 模块 3：BetterDisplay 虚拟屏 HiDPI 缩放切换与安全开关（带唯一屏幕防误断保护）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

BD="/Applications/BetterDisplay.app/Contents/MacOS/BetterDisplay"
VNAME=""
INSPECT_ONLY=0

usage() {
  cat <<'EOF'
用法：bash modules/03-display-tablet/virtual-display.sh [选项]

选项：
  --name <名称>    指定 BetterDisplay 中的虚拟屏名称（不传则交互输入或自动探测）
  --inspect        仅只读查看当前显示器与 BetterDisplay 状态
  --dry-run        预览将执行的 BetterDisplay 命令，不真正切换
  -h, --help       显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)    VNAME="${2:-}"; shift 2 ;;
    --inspect) INSPECT_ONLY=1; shift ;;
    --dry-run) W2M_DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *)         log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

inspect_display() {
  log_title "模块 3 只读体检：显示器、BetterDisplay 与 Sunshine"
  if [[ -x "$BD" ]]; then
    log_ok "已检测到 BetterDisplay：$BD"
  else
    log_warn "未在 /Applications 检测到 BetterDisplay（建议直接安装到 /Applications）。"
  fi
  if [[ -d "/Applications/Sunshine.app" ]]; then
    if pgrep -x sunshine >/dev/null 2>&1 || pgrep -f "Sunshine.app" >/dev/null 2>&1; then
      log_ok "Sunshine 已安装且正在运行（Web 控制台：https://localhost:47990）"
    else
      log_warn "Sunshine 已安装但当前未运行。"
    fi
  else
    log_info "未在 /Applications 检测到 Sunshine。"
  fi
  log_info "当前在线显示器概况："
  system_profiler SPDisplaysDataType 2>/dev/null | grep -E "Resolution|Online|Display Type|Main Display|^\s{8}[^ ]" | head -n 25 || true
}

if [[ "$INSPECT_ONLY" == "1" ]]; then
  inspect_display
  exit 0
fi

if [[ ! -x "$BD" ]]; then
  log_err "找不到 BetterDisplay：$BD"
  log_info "请先安装 BetterDisplay 到 /Applications 并创建一个虚拟屏。"
  exit 1
fi

if [[ -z "$VNAME" ]]; then
  # 尝试从 BetterDisplay 列表里自动探测第一个虚拟屏名称
  AUTO_NAME="$("$BD" get -identifiers 2>/dev/null | python3 -c '
import json, sys
txt = sys.stdin.read().strip()
try:
    arr = json.loads(txt)
    if isinstance(arr, dict):
        arr = [arr]
    for item in arr:
        if item.get("virtual") or "virtual" in str(item.get("displayType", "")).lower():
            print(item.get("name", ""))
            break
except Exception:
    pass
' || true)"
  if [[ -n "$AUTO_NAME" ]]; then
    VNAME="$AUTO_NAME"
    log_ok "已自动探测到虚拟屏：$VNAME"
  elif [[ -t 0 ]]; then
    printf "请输入你在 BetterDisplay 中创建的虚拟屏名称（例如 MyPad）："
    read -r VNAME
  fi
fi

if [[ -z "$VNAME" ]]; then
  log_err "未指定虚拟屏名称（请用 --name <名称> 传入）。"
  exit 1
fi

set_mode() {
  local res="$1"
  local label="$2"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] 将执行：\"$BD\" set -name=\"$VNAME\" -connected=on"
    log_info "[dry-run] 将执行：\"$BD\" set -name=\"$VNAME\" -resolution=\"$res\" -hiDPI=on"
    return 0
  fi
  log_info "正在确保虚拟屏「${VNAME}」已连接……"
  "$BD" set -name="$VNAME" -connected=on >/dev/null 2>&1 || true
  sleep 1
  log_info "正在切换到 ${label}（$res HiDPI）……"
  "$BD" set -name="$VNAME" -resolution="$res" -hiDPI=on
  sleep 1
  local cur
  cur="$("$BD" get -name="$VNAME" -resolution -hiDPI -refreshRate 2>/dev/null || echo "未知")"
  if [[ "$cur" != *"on"* ]]; then
    "$BD" set -name="$VNAME" -resolution="$res" -hiDPI=on >/dev/null 2>&1 || true
    sleep 1
    cur="$("$BD" get -name="$VNAME" -resolution -hiDPI -refreshRate 2>/dev/null || echo "未知")"
  fi
  log_ok "切换完成！当前状态：$cur"
  log_info "说明：以后插上实体显示器时，macOS 会单独记住实体屏分辨率，不会受这里影响。"
}

if [[ ! -t 0 ]]; then
  log_info "当前为非交互模式，输出虚拟屏「${VNAME}」状态："
  "$BD" get -name="$VNAME" -resolution -hiDPI -refreshRate 2>/dev/null || log_warn "未读取到虚拟屏「${VNAME}」状态。"
  exit 0
fi

while true; do
  echo ""
  echo "=========================================="
  echo "  虚拟屏「${VNAME}」HiDPI 缩放与开关"
  echo "=========================================="
  CUR="$("$BD" get -name="$VNAME" -resolution -hiDPI -refreshRate 2>/dev/null || echo "当前未连接")"
  echo "当前状态：$CUR"
  echo ""
  echo "  [3:2 常见 2.8K 平板档位]"
  echo "  1) 超大字（1050x690 HiDPI，看字最省眼）"
  echo "  2) 舒适大字（1120x736 HiDPI，推荐）"
  echo "  3) 适中（1260x828 HiDPI）"
  echo "  4) 标准 2K（1400x920 HiDPI）"
  echo "  5) 宽敞（1750x1150 HiDPI）"
  echo "  [16:10 / 16:9 通用档位]"
  echo "  6) 16:10 舒适（1280x800 HiDPI）"
  echo "  7) 16:9 通用（1280x720 HiDPI / 1920x1080 可在 8 自填）"
  echo "  8) 自定义分辨率（手动输入 宽x高）"
  echo "  ------------------------------------------"
  echo "  9) 断开虚拟屏（插上实体显示器后用，内置唯一屏幕防误断）"
  echo " 10) 开启 / 重连虚拟屏"
  echo "  0) 退出"
  echo ""
  printf "请输入数字后按回车："
  read -r choice || exit 0

  case "$choice" in
    1) set_mode "1050x690"  "超大字" ;;
    2) set_mode "1120x736"  "舒适大字" ;;
    3) set_mode "1260x828"  "适中" ;;
    4) set_mode "1400x920"  "标准 2K" ;;
    5) set_mode "1750x1150" "宽敞" ;;
    6) set_mode "1280x800"  "16:10 舒适" ;;
    7) set_mode "1280x720"  "16:9 通用" ;;
    8)
      printf "请输入自定义分辨率（格式如 1440x900）："
      read -r custom_res
      if [[ "$custom_res" =~ ^[0-9]+x[0-9]+$ ]]; then
        set_mode "$custom_res" "自定义"
      else
        log_err "格式无效，应为 宽x高（如 1440x900）。"
      fi
      ;;
    9)
      DISPLAY_COUNT="$(system_profiler SPDisplaysDataType 2>/dev/null | grep -c "Online: Yes" || echo "1")"
      if [[ "$DISPLAY_COUNT" -le 1 ]]; then
        log_warn "安全拦截：检测到当前只有「${VNAME}」这一块在线屏幕！断开后会黑屏无法操作，请先接上实体显示器再断开。"
      elif [[ "$W2M_DRY_RUN" == "1" ]]; then
        log_info "[dry-run] 将执行：\"$BD\" set -name=\"$VNAME\" -connected=off"
      else
        "$BD" set -name="$VNAME" -connected=off
        log_ok "已断开虚拟屏「${VNAME}」。"
      fi
      ;;
    10)
      if [[ "$W2M_DRY_RUN" == "1" ]]; then
        log_info "[dry-run] 将执行：\"$BD\" set -name=\"$VNAME\" -connected=on"
      else
        "$BD" set -name="$VNAME" -connected=on
        sleep 1
        log_ok "已重新连接虚拟屏「${VNAME}」。"
      fi
      ;;
    0) exit 0 ;;
    *) log_warn "输入无效：$choice" ;;
  esac
done
