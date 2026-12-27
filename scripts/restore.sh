#!/usr/bin/env bash
# 一键回滚脚本：还原 ~/.win2mac-mini-kit/backups/ 下的任意备份快照

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

require_macos

AUTO_YES=0
TARGET_DIR=""
LIST_ONLY=0

usage() {
  cat <<'EOF'
用法：bash scripts/restore.sh [选项]

选项：
  --list           仅列出所有可用备份快照
  --dir <路径>     指定要恢复的备份目录
  --dry-run        只预览要恢复的内容，不执行写入
  --yes            跳过二次确认
  -h, --help       显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list)    LIST_ONLY=1; shift ;;
    --dir)     TARGET_DIR="${2:-}"; shift 2 ;;
    --dry-run) W2M_DRY_RUN=1; shift ;;
    --yes)     AUTO_YES=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *)         log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

if [[ ! -d "$W2M_BACKUP_ROOT" ]]; then
  log_warn "尚未发现任何备份目录：$W2M_BACKUP_ROOT"
  exit 0
fi

BACKUPS=()
while IFS= read -r d; do
  [[ -f "$d/manifest.tsv" ]] && BACKUPS+=("$d")
done < <(find "$W2M_BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort -r)

if [[ ${#BACKUPS[@]} -eq 0 ]]; then
  log_warn "备份目录下没有包含 manifest.tsv 的可恢复快照。"
  exit 0
fi

log_title "可用备份快照（按时间倒序）"
for i in "${!BACKUPS[@]}"; do
  idx=$((i + 1))
  b="${BACKUPS[$i]}"
  printf "  %d) %s\n" "$idx" "$(basename "$b")"
  while IFS=$'\t' read -r typ src name; do
    printf "       - [%s] %s\n" "$typ" "$src"
  done < "$b/manifest.tsv"
done

if [[ "$LIST_ONLY" == "1" ]]; then
  exit 0
fi

if [[ -z "$TARGET_DIR" ]]; then
  if [[ ! -t 0 ]]; then
    log_err "非交互终端请用 --dir 指定备份目录。"
    exit 1
  fi
  printf "\n请输入要恢复的编号（0 取消）："
  read -r pick
  if [[ -z "$pick" || "$pick" == "0" ]]; then
    log_info "已取消回滚。"
    exit 0
  fi
  if ! [[ "$pick" =~ ^[0-9]+$ ]] || (( pick < 1 || pick > ${#BACKUPS[@]} )); then
    log_err "编号无效：$pick"
    exit 1
  fi
  TARGET_DIR="${BACKUPS[$((pick - 1))]}"
fi

if [[ ! -f "$TARGET_DIR/manifest.tsv" ]]; then
  log_err "找不到清单文件：$TARGET_DIR/manifest.tsv"
  exit 1
fi

log_title "准备恢复快照：$(basename "$TARGET_DIR")"
cat "$TARGET_DIR/manifest.tsv"
echo ""

if ! confirm_action "确认按上述清单恢复配置吗？" "$AUTO_YES"; then
  log_info "已取消回滚。"
  exit 0
fi

NEED_KILL_DOCK=0

while IFS=$'\t' read -r typ src name; do
  case "$typ" in
    file)
      if [[ "$W2M_DRY_RUN" == "1" ]]; then
        log_info "[dry-run] 将恢复文件：$TARGET_DIR/$name -> $src"
      else
        mkdir -p "$(dirname "$src")"
        cp -p "$TARGET_DIR/$name" "$src"
        log_ok "已恢复文件：$src"
      fi
      ;;
    file_absent)
      if [[ "$W2M_DRY_RUN" == "1" ]]; then
        log_info "[dry-run] 原文件备份前不存在，将移除：$src"
      else
        if [[ -e "$src" || -L "$src" ]]; then
          rm -f "$src"
          log_ok "已移除新增文件/软链：$src"
        fi
      fi
      ;;
    defaults)
      if [[ "$W2M_DRY_RUN" == "1" ]]; then
        log_info "[dry-run] 将还原系统偏好：$src <- $TARGET_DIR/$name"
      else
        defaults import "$src" "$TARGET_DIR/$name"
        log_ok "已还原系统偏好：$src"
        [[ "$src" == "com.apple.dock" ]] && NEED_KILL_DOCK=1
      fi
      ;;
    *)
      log_warn "忽略未知记录类型：$typ"
      ;;
  esac
done < "$TARGET_DIR/manifest.tsv"

if [[ "$NEED_KILL_DOCK" == "1" && "$W2M_DRY_RUN" != "1" ]]; then
  killall Dock 2>/dev/null || true
  log_ok "已重启 Dock 使配置生效。"
fi

log_ok "回滚流程完成。"
