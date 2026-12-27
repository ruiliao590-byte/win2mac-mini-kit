#!/usr/bin/env bash
# 模块 5：通过 Homebrew 检查或批量安装新手精选装机清单（Brewfile）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

BREWFILE="$SCRIPT_DIR/Brewfile"
AUTO_YES=0

usage() {
  cat <<'EOF'
用法：bash modules/05-storage-apps/install-apps.sh [选项]

选项：
  --dry-run      仅检查 Brewfile 清单中哪些已装/未装，不执行安装
  --yes          跳过确认直接执行 brew bundle
  -h, --help     显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) W2M_DRY_RUN=1; shift ;;
    --yes)     AUTO_YES=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *)         log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

log_title "模块 5：新手精选软件清单检查"

if ! command -v brew >/dev/null 2>&1; then
  log_warn "当前未检测到 Homebrew（macOS 最常用的开源包管理器）。"
  echo "你可以先到 https://brew.sh 复制官方安装命令安装 Homebrew，或者手动下载下方清单中的软件："
  echo ""
  grep -E '^cask ' "$BREWFILE" || true
  exit 0
fi

log_ok "已检测到 Homebrew：$(brew --version | head -n 1)"
echo ""
log_info "清单位置：$BREWFILE"
echo "包含软件："
grep -E '^cask ' "$BREWFILE" | sed 's/^/  /'
echo ""

if brew bundle check --file="$BREWFILE" --verbose 2>/dev/null; then
  log_ok "清单中的所有软件均已安装！"
  exit 0
fi

if [[ "$W2M_DRY_RUN" == "1" ]]; then
  log_info "[dry-run] 预览模式：未执行 brew bundle 安装。"
  log_info "注：ClickAgain 等未收录在 Homebrew Cask 的小工具可按模块 2 文档手动获取。"
  exit 0
fi

if ! confirm_action "确认使用 Homebrew 安装上述缺失的软件吗？" "$AUTO_YES"; then
  log_info "已取消安装。"
  exit 0
fi

brew bundle --file="$BREWFILE"
log_ok "Homebrew 清单安装完成。"
