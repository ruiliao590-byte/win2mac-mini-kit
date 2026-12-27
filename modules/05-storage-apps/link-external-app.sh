#!/usr/bin/env bash
# 模块 5：将外置盘中的 .app 安全软链到 /Applications（或将独立工具迁移到外置盘后建软链）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

EXTERNAL_APP_DIR=""
ACTION=""
APP_NAME=""
AUTO_YES=0

# 强依赖系统权限/守护进程/开机自启的软件，不建议移出内置盘
STAY_INTERNAL_REGEX="^(Karabiner|BetterDisplay|Sunshine|UURemote)"

usage() {
  cat <<'EOF'
用法：bash modules/05-storage-apps/link-external-app.sh [选项]

选项：
  --dir <外置盘Apps目录>   指定外置盘存放应用的目录（如 /Volumes/MySSD/Applications）
  --link-all               将外置盘目录中所有尚未出现在 /Applications 的 .app 创建软链
  --move <AppName.app>     将 /Applications/<AppName.app> 移到外置盘目录并在 /Applications 建软链
  --dry-run                仅预览改动，不执行移动或建软链
  --yes                    跳过确认
  -h, --help               显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)      EXTERNAL_APP_DIR="${2:-}"; shift 2 ;;
    --link-all) ACTION="link-all"; shift ;;
    --move)     ACTION="move"; APP_NAME="${2:-}"; shift 2 ;;
    --dry-run)  W2M_DRY_RUN=1; shift ;;
    --yes)      AUTO_YES=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    *)          log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

log_title "模块 5：外置盘 App 软链管理"

# 列出当前已挂载的外置卷（排除内置系统卷）
VOLS=()
for v in /Volumes/*; do
  [[ -d "$v" && ! -L "$v" ]] || continue
  VOLS+=("$v")
done

if [[ -z "$EXTERNAL_APP_DIR" ]]; then
  if [[ ${#VOLS[@]} -eq 0 ]]; then
    log_warn "当前未检测到任何外置挂载卷（/Volumes/ 下无外置盘）。"
    exit 0
  fi
  echo "当前检测到的外置卷："
  for i in "${!VOLS[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${VOLS[$i]}"
  done
  if [[ ! -t 0 ]]; then
    EXTERNAL_APP_DIR="${VOLS[0]}/Applications"
    log_info "非交互模式默认预览外置路径：$EXTERNAL_APP_DIR"
  else
    printf "请选择外置卷编号（或直接输入完整目录路径）："
    read -r vpick
    if [[ "$vpick" =~ ^[0-9]+$ ]] && (( vpick >= 1 && vpick <= ${#VOLS[@]} )); then
      EXTERNAL_APP_DIR="${VOLS[$((vpick - 1))]}/Applications"
    elif [[ -n "$vpick" ]]; then
      EXTERNAL_APP_DIR="$vpick"
    else
      log_info "已取消。"
      exit 0
    fi
  fi
fi

# 安全校验：确保目标确实位于 /Volumes/ 下，避免误在内置盘另造目录
if [[ "$EXTERNAL_APP_DIR" != /Volumes/* ]]; then
  log_err "安全保护：外置盘目录必须位于 /Volumes/<卷名>/ 下（当前：${EXTERNAL_APP_DIR}）。"
  exit 1
fi

VOL_ROOT="$(echo "$EXTERNAL_APP_DIR" | awk -F/ '{print "/"$2"/"$3}')"
if [[ ! -d "$VOL_ROOT" || ! -w "$VOL_ROOT" ]]; then
  log_err "外置卷未挂载或不可写：$VOL_ROOT"
  exit 1
fi

if [[ -z "$ACTION" ]]; then
  if [[ ! -t 0 ]]; then
    ACTION="link-all"
  else
    echo ""
    echo "外置应用目录：$EXTERNAL_APP_DIR"
    echo "  1) 扫描外置目录，把缺失的 .app 软链到 /Applications"
    echo "  2) 把 /Applications 里的某个独立 .app 迁移到外置目录并建软链"
    echo "  0) 返回"
    printf "请选择 [1/2/0]："
    read -r achoice
    case "$achoice" in
      1) ACTION="link-all" ;;
      2)
        ACTION="move"
        printf "请输入要迁移的软件全名（例如 IINA.app）："
        read -r APP_NAME
        ;;
      0) exit 0 ;;
      *) log_err "无效选择：$achoice"; exit 1 ;;
    esac
  fi
fi

if [[ "$ACTION" == "link-all" ]]; then
  if [[ ! -d "$EXTERNAL_APP_DIR" ]]; then
    log_warn "外置目录尚不存在：$EXTERNAL_APP_DIR"
    exit 0
  fi
  TO_LINK=()
  for app in "$EXTERNAL_APP_DIR"/*.app; do
    [[ -d "$app" ]] || continue
    base="$(basename "$app")"
    if [[ -e "/Applications/$base" || -L "/Applications/$base" ]]; then
      log_info "已存在，跳过：/Applications/$base"
    else
      TO_LINK+=("$app")
    fi
  done

  if [[ ${#TO_LINK[@]} -eq 0 ]]; then
    log_ok "外置目录中的所有 .app 均已在 /Applications 中存在，无需新增软链。"
    exit 0
  fi

  echo "将创建以下软链接："
  for app in "${TO_LINK[@]}"; do
    printf "  - /Applications/%s -> %s\n" "$(basename "$app")" "$app"
  done

  if ! confirm_action "确认创建上述软链接吗？" "$AUTO_YES"; then
    log_info "已取消。"
    exit 0
  fi

  BDIR="$(create_backup_dir "05-link-apps")"
  for app in "${TO_LINK[@]}"; do
    base="$(basename "$app")"
    target="/Applications/$base"
    backup_file "$target" "$BDIR" "$base"
    if [[ "$W2M_DRY_RUN" == "1" ]]; then
      log_info "[dry-run] ln -s \"$app\" \"$target\""
    else
      ln -s "$app" "$target"
      log_ok "已创建软链：$target -> $app"
    fi
  done

elif [[ "$ACTION" == "move" ]]; then
  [[ "$APP_NAME" != *.app ]] && APP_NAME="${APP_NAME}.app"
  SRC="/Applications/$APP_NAME"
  DST="$EXTERNAL_APP_DIR/$APP_NAME"

  if [[ -L "$SRC" ]]; then
    log_warn "$SRC 已经是软链接（指向 $(readlink "$SRC")），无需重复迁移。"
    exit 0
  fi
  if [[ ! -d "$SRC" ]]; then
    log_err "找不到软件：$SRC"
    exit 1
  fi
  if [[ -e "$DST" ]]; then
    log_err "外置目录已存在同名软件，为防覆盖已中止：$DST"
    exit 1
  fi
  if [[ "$APP_NAME" =~ $STAY_INTERNAL_REGEX ]]; then
    log_warn "强烈不建议迁移 ${APP_NAME}：它涉及底层权限/驱动或开机自启，建议留在内置盘 /Applications！"
    if ! confirm_action "仍坚持要迁移 $APP_NAME 到外置盘吗？" "$AUTO_YES"; then
      log_info "已取消迁移。"
      exit 0
    fi
  fi

  log_info "迁移计划：$SRC -> ${DST}，并在 $SRC 创建软链接。"
  if ! confirm_action "确认执行迁移吗？（请先确保 $APP_NAME 已彻底退出）" "$AUTO_YES"; then
    log_info "已取消。"
    exit 0
  fi

  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] mkdir -p \"$EXTERNAL_APP_DIR\" && mv \"$SRC\" \"$DST\" && ln -s \"$DST\" \"$SRC\""
    exit 0
  fi

  mkdir -p "$EXTERNAL_APP_DIR"
  mv "$SRC" "$DST"
  ln -s "$DST" "$SRC"
  log_ok "迁移并软链完成：$SRC -> $DST"
fi
