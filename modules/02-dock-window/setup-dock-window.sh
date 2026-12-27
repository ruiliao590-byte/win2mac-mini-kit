#!/usr/bin/env bash
# 模块 2：桌面、高频 Dock 整理与窗口效率设置

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

INSPECT_ONLY=0
DO_FIX_DOCK=0
DO_WINDOW_TWEAKS=0
DOCK_LIMIT=12
AUTO_YES=0

usage() {
  cat <<'EOF'
用法：bash modules/02-dock-window/setup-dock-window.sh [选项]

选项：
  --inspect             只读体检：查看当前 Dock、高频软件排行与效率工具状态
  --fix-dock            按 Spotlight 高频记录整理 Dock（自动修复 AppTranslocation）
  --limit <N>           高频 Dock 保留的软件数量（默认 12，含系统设置）
  --window-tweaks       开启「最小化到应用图标」等窗口习惯优化
  --dry-run             仅预览改动，不写入真实配置
  --yes                 跳过确认
  -h, --help            显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --inspect)        INSPECT_ONLY=1; shift ;;
    --fix-dock)       DO_FIX_DOCK=1; shift ;;
    --limit)          DOCK_LIMIT="${2:-12}"; shift 2 ;;
    --window-tweaks)  DO_WINDOW_TWEAKS=1; shift ;;
    --dry-run)        W2M_DRY_RUN=1; shift ;;
    --yes)            AUTO_YES=1; shift ;;
    -h|--help)        usage; exit 0 ;;
    *)                log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

inspect_dock_window() {
  log_title "模块 2 只读体检：Dock、高频软件与效率工具"
  python3 - <<'PY'
import os, plistlib, subprocess, urllib.parse

raw = subprocess.check_output(["defaults", "export", "com.apple.dock", "-"])
dock = plistlib.loads(raw)
apps = dock.get("persistent-apps", [])
print(f"当前 Dock 固定图标数：{len(apps)} | minimize-to-application={dock.get('minimize-to-application')}")

bad = []
for i, item in enumerate(apps, 1):
    td = item.get("tile-data", {})
    lbl = td.get("file-label", "?")
    url = td.get("file-data", {}).get("_CFURLString", "")
    path = urllib.parse.unquote(url.replace("file://", "")).rstrip("/")
    flag = ""
    if "AppTranslocation" in url:
        flag = "  [警告: AppTranslocation 临时路径]"
        bad.append(lbl)
    elif path and not os.path.exists(path):
        flag = "  [警告: 目标路径不存在]"
        bad.append(lbl)
    print(f"  {i:2d}. {lbl}{flag}")

# Spotlight 高频应用排行
print("\n/Applications 中 Spotlight 统计的 Top 12 高频软件：")
rows = []
for name in sorted(os.listdir("/Applications")):
    if not name.endswith(".app") or name.startswith("."):
        continue
    p = os.path.join("/Applications", name)
    out = subprocess.run(["mdls", "-name", "kMDItemUseCount", p], capture_output=True, text=True).stdout
    cnt = 0
    for line in out.splitlines():
        if "kMDItemUseCount" in line:
            val = line.split("=", 1)[1].strip()
            if val.isdigit():
                cnt = int(val)
    if cnt > 0:
        rows.append((cnt, name, p))
rows.sort(reverse=True)
if not rows:
    print("  （暂未读到使用次数，可能是新机刚建索引或全部为软链接应用）")
else:
    for idx, (cnt, name, _) in enumerate(rows[:12], 1):
        print(f"  {idx:2d}. {name:28s} 使用次数={cnt}")
PY

  echo ""
  log_info "推荐效率工具检测："
  for app in "ClickAgain.app" "Raycast.app" "Ice.app" "AltTab.app"; do
    if [[ -d "/Applications/$app" || -L "/Applications/$app" ]]; then
      log_ok "已安装：$app"
    else
      log_info "未安装：$app"
    fi
  done
}

if [[ "$INSPECT_ONLY" == "1" ]]; then
  inspect_dock_window
  exit 0
fi

inspect_dock_window

if [[ "$DO_FIX_DOCK" == "0" && "$DO_WINDOW_TWEAKS" == "0" ]]; then
  if [[ ! -t 0 ]]; then
    log_info "未指定操作参数（--fix-dock 或 --window-tweaks），已结束。"
    exit 0
  fi
  echo ""
  echo "请选择要执行的操作："
  echo "  1) 按高频使用自动精简并整理 Dock（保留前 $DOCK_LIMIT 个 + 修复临时路径，不删任何软件）"
  echo "  2) 仅开启窗口习惯优化（最小化到应用图标）"
  echo "  3) 以上两项都执行"
  echo "  0) 返回"
  printf "请输入编号 [1/2/3/0]："
  read -r pick
  case "$pick" in
    1) DO_FIX_DOCK=1 ;;
    2) DO_WINDOW_TWEAKS=1 ;;
    3) DO_FIX_DOCK=1; DO_WINDOW_TWEAKS=1 ;;
    0) exit 0 ;;
    *) log_err "无效选择：$pick"; exit 1 ;;
  esac
fi

BDIR=""
ensure_backup_dir() {
  if [[ -z "$BDIR" ]]; then
    BDIR="$(create_backup_dir "02-dock-window")"
  fi
}

NEED_RESTART_DOCK=0

if [[ "$DO_FIX_DOCK" == "1" ]]; then
  log_title "拟整理后的 Dock 列表预览（上限：${DOCK_LIMIT}）"
  PLAN_JSON="$(python3 - "$DOCK_LIMIT" <<'PY'
import json, os, plistlib, subprocess, sys, urllib.parse

limit = max(3, int(sys.argv[1]))
raw = subprocess.check_output(["defaults", "export", "com.apple.dock", "-"])
dock = plistlib.loads(raw)

# 读取 /Applications 频次
freq = []
for name in sorted(os.listdir("/Applications")):
    if not name.endswith(".app") or name.startswith("."):
        continue
    p = os.path.join("/Applications", name)
    real_p = p
    out = subprocess.run(["mdls", "-name", "kMDItemUseCount", p], capture_output=True, text=True).stdout
    cnt = 0
    for line in out.splitlines():
        if "kMDItemUseCount" in line:
            val = line.split("=", 1)[1].strip()
            if val.isdigit():
                cnt = int(val)
    if cnt > 0:
        freq.append((cnt, name[:-4], real_p))
freq.sort(reverse=True)

# 同时保留用户当前 Dock 里非系统自带但频次未统计的第三方应用（如软链接应用）
existing_third_party = []
for item in dock.get("persistent-apps", []):
    td = item.get("tile-data", {})
    lbl = td.get("file-label", "")
    url = td.get("file-data", {}).get("_CFURLString", "")
    path = urllib.parse.unquote(url.replace("file://", "")).rstrip("/")
    if "AppTranslocation" in path:
        cand = os.path.join("/Applications", os.path.basename(path))
        if os.path.exists(cand):
            path = cand
    if path.startswith("/Applications/") and os.path.exists(path):
        existing_third_party.append((lbl or os.path.basename(path)[:-4], path))

chosen = []
seen_paths = set()

for cnt, lbl, p in freq:
    if len(chosen) >= limit - 1:
        break
    if p not in seen_paths:
        chosen.append({"label": lbl, "path": p, "reason": f"高频({cnt}次)"})
        seen_paths.add(p)

for lbl, p in existing_third_party:
    if len(chosen) >= limit - 1:
        break
    if p not in seen_paths:
        chosen.append({"label": lbl, "path": p, "reason": "原Dock已固定"})
        seen_paths.add(p)

sys_settings = "/System/Applications/System Settings.app"
if os.path.exists(sys_settings) and sys_settings not in seen_paths:
    chosen.append({"label": "系统设置", "path": sys_settings, "reason": "系统常用入口"})

for i, c in enumerate(chosen, 1):
    sys.stderr.write(f"  {i:2d}. {c['label']:24s} -> {c['path']}  [{c['reason']}]\n")
print(json.dumps(chosen, ensure_ascii=False))
PY
)"

  if confirm_action "确认按上述预览整理 Dock 吗？（仅调整底栏快捷图标，不删除任何 App，改前自动备份）" "$AUTO_YES"; then
    ensure_backup_dir
    backup_defaults_domain "com.apple.dock" "$BDIR"

    if [[ "$W2M_DRY_RUN" == "1" ]]; then
      log_info "[dry-run] 将写入 com.apple.dock 并重启 Dock。"
    else
      python3 - "$PLAN_JSON" <<'PY'
import json, os, plistlib, subprocess, sys, tempfile, urllib.parse, uuid

plan = json.loads(sys.argv[1])
raw = subprocess.check_output(["defaults", "export", "com.apple.dock", "-"])
dock = plistlib.loads(raw)

def make_url(path):
    return "file://" + urllib.parse.quote(path, safe="/") + ("/" if not path.endswith("/") else "")

tiles = []
for item in plan:
    p = item["path"]
    if not os.path.exists(p):
        continue
    tiles.append({
        "GUID": int(uuid.uuid4().int & 0xFFFFFFFF),
        "tile-type": "file-tile",
        "tile-data": {
            "file-data": {
                "_CFURLString": make_url(p),
                "_CFURLStringType": 15,
            },
            "file-label": item["label"],
            "file-type": 41,
        },
    })

dock["persistent-apps"] = tiles
with tempfile.NamedTemporaryFile("wb", suffix=".plist", delete=False) as tf:
    plistlib.dump(dock, tf)
    tmp = tf.name
try:
    subprocess.check_call(["defaults", "import", "com.apple.dock", tmp])
finally:
    os.unlink(tmp)
PY
      NEED_RESTART_DOCK=1
      log_ok "已写入新 Dock 列表。"
    fi
  fi
fi

if [[ "$DO_WINDOW_TWEAKS" == "1" ]]; then
  if confirm_action "确认开启「将窗口最小化到应用程序图标」（minimize-to-application = 1）吗？" "$AUTO_YES"; then
    ensure_backup_dir
    backup_defaults_domain "com.apple.dock" "$BDIR"
    if [[ "$W2M_DRY_RUN" == "1" ]]; then
      log_info "[dry-run] 将执行：defaults write com.apple.dock minimize-to-application -bool true"
    else
      defaults write com.apple.dock minimize-to-application -bool true
      NEED_RESTART_DOCK=1
      log_ok "已开启「最小化到应用图标」。"
    fi
  fi
fi

if [[ "$NEED_RESTART_DOCK" == "1" && "$W2M_DRY_RUN" != "1" ]]; then
  killall Dock 2>/dev/null || true
  log_ok "已重启 Dock 使改动生效；请目视检查底栏图标是否正常。"
fi
