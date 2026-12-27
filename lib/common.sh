#!/usr/bin/env bash
# win2mac-mini-kit 公共函数库：日志、dry-run、备份与回滚清单

set -euo pipefail

export W2M_ROOT="${W2M_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
export W2M_STATE_DIR="${W2M_STATE_DIR:-$HOME/.win2mac-mini-kit}"
export W2M_BACKUP_ROOT="$W2M_STATE_DIR/backups"
export W2M_DRY_RUN="${W2M_DRY_RUN:-0}"

# 颜色（非 TTY 时自动关闭）
if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'
  C_BLUE=$'\033[34m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'
  C_BOLD=$'\033[1m'
else
  C_RESET="" C_BLUE="" C_GREEN="" C_YELLOW="" C_RED="" C_BOLD=""
fi

log_info()  { printf "%s[INFO]%s %s\n"  "$C_BLUE"   "$C_RESET" "$*"; }
log_ok()    { printf "%s[OK]%s %s\n"    "$C_GREEN"  "$C_RESET" "$*"; }
log_warn()  { printf "%s[WARN]%s %s\n"  "$C_YELLOW" "$C_RESET" "$*"; }
log_err()   { printf "%s[ERR]%s %s\n"   "$C_RED"    "$C_RESET" "$*" >&2; }
log_title() { printf "\n%s=== %s ===%s\n" "$C_BOLD" "$*" "$C_RESET"; }

require_macos() {
  if [[ "$(uname -s)" != "Darwin" ]]; then
    log_err "本工具仅支持 macOS（当前系统：$(uname -s)）。"
    exit 1
  fi
}

require_cmd() {
  local cmd="$1"
  local hint="${2:-请先安装 $cmd}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log_err "缺少依赖命令：${cmd}（${hint}）"
    return 1
  fi
}

# 创建本次操作的备份目录，输出目录路径
create_backup_dir() {
  local tag="${1:-manual}"
  local ts
  ts="$(date +%Y%m%d-%H%M%S)"
  local dir="$W2M_BACKUP_ROOT/${ts}_${tag}"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    echo "$dir"
    return 0
  fi
  mkdir -p "$dir"
  echo "$dir"
}

# 备份单个普通文件并写入 manifest.tsv（格式：type\tsource\tbackup_name）
backup_file() {
  local src="$1"
  local bdir="$2"
  local name="${3:-$(basename "$src")}"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] 将备份文件：$src -> $bdir/$name"
    return 0
  fi
  mkdir -p "$bdir"
  if [[ -e "$src" ]]; then
    cp -p "$src" "$bdir/$name"
    printf "file\t%s\t%s\n" "$src" "$name" >> "$bdir/manifest.tsv"
    log_ok "已备份文件：$src -> $bdir/$name"
  else
    printf "file_absent\t%s\t%s\n" "$src" "$name" >> "$bdir/manifest.tsv"
    log_info "原文件不存在（回滚时将标记移除）：$src"
  fi
}

# 备份 macOS defaults domain（如 com.apple.dock / NSGlobalDomain）
backup_defaults_domain() {
  local domain="$1"
  local bdir="$2"
  local fname="${domain}.plist"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] 将备份 defaults 域：$domain -> $bdir/$fname"
    return 0
  fi
  mkdir -p "$bdir"
  if defaults export "$domain" "$bdir/$fname" 2>/dev/null; then
    printf "defaults\t%s\t%s\n" "$domain" "$fname" >> "$bdir/manifest.tsv"
    log_ok "已备份系统偏好：$domain -> $bdir/$fname"
  else
    log_warn "无法导出 defaults 域（可能尚未初始化）：$domain"
  fi
}

# 确认提示（非交互环境默认跳过需传 --yes）
confirm_action() {
  local prompt="${1:-确认继续执行吗？}"
  local auto_yes="${2:-0}"
  if [[ "$W2M_DRY_RUN" == "1" ]]; then
    log_info "[dry-run] 预览模式：不会写入真实配置。"
    return 0
  fi
  if [[ "$auto_yes" == "1" ]]; then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    log_err "非交互终端请显式传入 --yes 或 --dry-run。"
    return 1
  fi
  printf "%s [y/N]: " "$prompt"
  local ans=""
  read -r ans
  [[ "$ans" == "y" || "$ans" == "Y" || "$ans" == "yes" || "$ans" == "YES" ]]
}
