#!/usr/bin/env bash
# 模块 1：键鼠 Windows 化（自动探测外接键盘 + Karabiner 预设 + 鼠标滚轮方向）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/common.sh
source "$SCRIPT_DIR/../../lib/common.sh"

require_macos

KARABINER_CLI="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
KARABINER_CFG="$HOME/.config/karabiner/karabiner.json"

INSPECT_ONLY=0
PRESET=""
SET_SCROLL_WIN=0
AUTO_YES=0
ALL_NON_APPLE=0

usage() {
  cat <<'EOF'
用法：bash modules/01-input-windows/setup-input.sh [选项]

选项：
  --inspect                只读体检：查看外接键盘、Karabiner、LinearMouse 与滚轮设置
  --preset <名称>          指定键位预设：standard-win | author-style
  --all-non-apple          自动选中当前探测到的全部非苹果外接键盘
  --scroll-win             将系统滚轮方向改为 Windows 方向（关闭自然滚动）
  --dry-run                仅预览改动，不写入真实文件
  --yes                    跳过写入前确认
  -h, --help               显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --inspect)       INSPECT_ONLY=1; shift ;;
    --preset)        PRESET="${2:-}"; shift 2 ;;
    --all-non-apple) ALL_NON_APPLE=1; shift ;;
    --scroll-win)    SET_SCROLL_WIN=1; shift ;;
    --dry-run)       W2M_DRY_RUN=1; shift ;;
    --yes)           AUTO_YES=1; shift ;;
    -h|--help)       usage; exit 0 ;;
    *)               log_err "未知参数：$1"; usage; exit 1 ;;
  esac
done

inspect_input() {
  log_title "模块 1 只读体检：键鼠与 Karabiner"
  if [[ -x "$KARABINER_CLI" ]]; then
    local ver
    ver="$("$KARABINER_CLI" --version 2>/dev/null || echo "unknown")"
    log_ok "已安装 Karabiner-Elements（CLI：${ver}）"
    python3 - "$KARABINER_CLI" <<'PY'
import json, subprocess, sys
raw = subprocess.check_output([sys.argv[1], "--list-connected-devices"], text=True)
devs = json.loads(raw)
seen = set()
print("当前已连接的键盘类设备：")
for d in devs:
    ident = d.get("device_identifiers", {})
    if not ident.get("is_keyboard"):
        continue
    if ident.get("is_virtual_device"):
        continue
    key = (ident.get("vendor_id"), ident.get("product_id"), d.get("product"), d.get("transport"))
    if key in seen:
        continue
    seen.add(key)
    tag = "Apple" if d.get("is_apple") else "第三方"
    print(f"  - [{tag}] {d.get('product') or d.get('manufacturer') or 'Unknown'} | "
          f"传输: {d.get('transport') or '未知'} | VID={ident.get('vendor_id')} PID={ident.get('product_id')}")
PY
  else
    log_warn "未检测到 Karabiner-Elements（可先通过模块 5 安装，或去 karabiner-elements.pqrs.org 下载）。"
  fi

  local nat_scroll
  nat_scroll="$(defaults read NSGlobalDomain com.apple.swipescrolldirection 2>/dev/null || echo "1(默认)")"
  log_info "系统自然滚动 com.apple.swipescrolldirection = ${nat_scroll}（0=Windows 方向，1=macOS 默认）"

  if [[ -d "/Applications/LinearMouse.app" ]]; then
    log_ok "已检测到 LinearMouse（可精细控制鼠标滚轮与去加速）。"
  else
    log_info "未检测到 LinearMouse（建议配合安装以单独关闭鼠标指针加速）。"
  fi
}

if [[ "$INSPECT_ONLY" == "1" ]]; then
  inspect_input
  exit 0
fi

inspect_input

if [[ -z "$PRESET" ]]; then
  if [[ ! -t 0 ]]; then
    PRESET="standard-win"
  else
    echo ""
    echo "请选择键位预设："
    echo "  1) standard-win（推荐）— Ctrl↔Cmd, Alt+Tab, Alt+F4 退出, Ctrl+Q 屏蔽, Home/End 行首行尾, Ctrl+方向/退格按词"
    echo "  2) author-style       — Ctrl↔Cmd, Alt+Tab, Ctrl+Q 最小化, Ctrl+1 彻底退出, Ctrl+W 关窗口"
    echo "  0) 跳过 Karabiner 改键，仅调整鼠标滚轮方向"
    printf "请输入编号 [1/2/0]："
    read -r pchoice
    case "$pchoice" in
      1) PRESET="standard-win" ;;
      2) PRESET="author-style" ;;
      0) PRESET="skip" ;;
      *) log_err "无效选择：$pchoice"; exit 1 ;;
    esac
  fi
fi

if [[ "$PRESET" != "skip" && "$PRESET" != "standard-win" && "$PRESET" != "author-style" ]]; then
  log_err "不支持的预设：${PRESET}（可选：standard-win / author-style）"
  exit 1
fi

if [[ -t 0 && "$SET_SCROLL_WIN" == "0" && "$AUTO_YES" == "0" ]]; then
  printf "是否同时关闭系统「自然滚动」以匹配 Windows 滚轮方向？[y/N]: "
  read -r s_ans || true
  [[ "$s_ans" == "y" || "$s_ans" == "Y" ]] && SET_SCROLL_WIN=1
fi

BDIR=""
ensure_backup_dir() {
  if [[ -z "$BDIR" ]]; then
    BDIR="$(create_backup_dir "01-input")"
  fi
}

if [[ "$PRESET" != "skip" ]]; then
  if [[ ! -x "$KARABINER_CLI" ]]; then
    log_err "未找到 Karabiner-Elements CLI：${KARABINER_CLI}，请先安装并打开一次 Karabiner-Elements。"
    exit 1
  fi

  # 探测非苹果、非虚拟键盘
  SELECTED_JSON="$(python3 - "$KARABINER_CLI" "$ALL_NON_APPLE" <<'PY'
import json, subprocess, sys

cli = sys.argv[1]
auto_all = sys.argv[2] == "1"
raw = subprocess.check_output([cli, "--list-connected-devices"], text=True)
devs = json.loads(raw)

# 按 (vendor_id, product_id) 分组，过滤虚拟设备和苹果自带设备
groups = {}
for d in devs:
    ident = d.get("device_identifiers", {})
    if not ident.get("is_keyboard"):
        continue
    if ident.get("is_virtual_device") or d.get("is_apple"):
        continue
    vid = ident.get("vendor_id")
    pid = ident.get("product_id")
    if vid is None or pid is None:
        continue
    key = (vid, pid)
    if key not in groups:
        groups[key] = {
            "vendor_id": vid,
            "product_id": pid,
            "name": d.get("product") or d.get("manufacturer") or f"Keyboard {vid}:{pid}",
            "transport": d.get("transport") or "Unknown",
            "has_pointing": False,
        }
    if ident.get("is_pointing_device"):
        groups[key]["has_pointing"] = True

items = list(groups.values())
if not items:
    print("[]")
    sys.exit(0)

if auto_all or not sys.stdin.isatty():
    print(json.dumps(items, ensure_ascii=False))
    sys.exit(0)

# 交互选择
sys.stderr.write("\n检测到以下非苹果键盘/带键盘接口的设备：\n")
for i, it in enumerate(items, 1):
    note = "（注意：部分游戏鼠标也会上报键盘接口，如不需要请勿勾选）" if "mouse" in it["name"].lower() or "8k" in it["name"].lower() else ""
    sys.stderr.write(f"  {i}) {it['name']} [{it['transport']}] VID={it['vendor_id']} PID={it['product_id']} {note}\n")
sys.stderr.write("请输入要应用的编号（多个用空格分隔，直接回车默认选第 1 个，输入 a 全选）：")
sys.stderr.flush()
choice = sys.stdin.readline().strip()
if not choice:
    chosen = [items[0]]
elif choice.lower() == "a":
    chosen = items
else:
    chosen = []
    for tok in choice.split():
        if tok.isdigit():
            idx = int(tok) - 1
            if 0 <= idx < len(items):
                chosen.append(items[idx])
print(json.dumps(chosen, ensure_ascii=False))
PY
)"

  if [[ "$SELECTED_JSON" == "[]" ]]; then
    log_err "未探测到可用的非苹果外接键盘。请确认键盘已连接并在 Karabiner-Elements 中授权。"
    exit 1
  fi

  log_info "目标设备与预设预览（预设：${PRESET}）："
  python3 - "$SELECTED_JSON" <<'PY'
import json, sys
for it in json.loads(sys.argv[1]):
    print(f"  - {it['name']} [{it['transport']}] VID={it['vendor_id']} PID={it['product_id']}")
PY

  if confirm_action "确认将预设「${PRESET}」增量写入 Karabiner 配置吗？（会保留其他无关规则并自动备份）" "$AUTO_YES"; then
    ensure_backup_dir
    backup_file "$KARABINER_CFG" "$BDIR" "karabiner.json"

    python3 - "$KARABINER_CFG" "$KARABINER_CLI" "$PRESET" "$SELECTED_JSON" "$W2M_DRY_RUN" <<'PY'
import json, os, subprocess, sys, tempfile

cfg_path, cli_path, preset, selected_raw, dry_flag = sys.argv[1:6]
dry_run = dry_flag == "1"
selected = json.loads(selected_raw)

# 构造该批设备的双接口 identifiers（兼顾 is_pointing_device True/False）
new_ids = []
for it in selected:
    for pt in (True, False):
        new_ids.append({
            "is_keyboard": True,
            "is_pointing_device": pt,
            "vendor_id": it["vendor_id"],
            "product_id": it["product_id"],
        })

def same_id(a, b):
    return (
        a.get("vendor_id") == b.get("vendor_id")
        and a.get("product_id") == b.get("product_id")
        and a.get("is_keyboard") == b.get("is_keyboard")
        and a.get("is_pointing_device") == b.get("is_pointing_device")
    )

if os.path.exists(cfg_path):
    with open(cfg_path, "r", encoding="utf-8") as f:
        data = json.load(f)
else:
    data = {
        "global": {"show_in_menu_bar": True},
        "profiles": [{
            "name": "Default profile",
            "selected": True,
            "simple_modifications": [],
            "complex_modifications": {"rules": []},
            "devices": [],
            "virtual_hid_keyboard": {"keyboard_type_v2": "ansi"},
        }],
    }

profiles = data.setdefault("profiles", [])
profile = next((p for p in profiles if p.get("selected")), profiles[0])

ctrl_cmd_simple = [
    {"from": {"key_code": "left_control"}, "to": [{"key_code": "left_command"}]},
    {"from": {"key_code": "right_control"}, "to": [{"key_code": "right_command"}]},
    {"from": {"key_code": "left_command"}, "to": [{"key_code": "left_control"}]},
    {"from": {"key_code": "right_command"}, "to": [{"key_code": "right_control"}]},
]

# 收集已由 win2mac-mini-kit 管理的设备 ID，增量合并新设备（防止切换蓝牙/有线丢失旧模式）
devices = profile.setdefault("devices", [])
all_managed_ids = list(new_ids)
rules = profile.setdefault("complex_modifications", {}).setdefault("rules", [])
MARKER_PREFIX = "[win2mac-mini-kit]"

for r in rules:
    if r.get("description", "").startswith(MARKER_PREFIX):
        for m in r.get("manipulators", []):
            for c in m.get("conditions", []):
                if c.get("type") == "device_if":
                    for old_id in c.get("identifiers", []):
                        if not any(same_id(old_id, x) for x in all_managed_ids):
                            all_managed_ids.append(old_id)

# 更新 devices[] 中的 simple_modifications
for ident in all_managed_ids:
    matched = next((d for d in devices if same_id(d.get("identifiers", {}), ident)), None)
    if matched is None:
        devices.append({
            "identifiers": ident,
            "ignore": False,
            "simple_modifications": ctrl_cmd_simple,
        })
    else:
        matched["ignore"] = False
        matched["simple_modifications"] = ctrl_cmd_simple

dev_cond = [{"type": "device_if", "identifiers": all_managed_ids}]

def basic(fr, to):
    return {"type": "basic", "from": fr, "to": to, "conditions": dev_cond}

# 公共 Alt+Tab -> Cmd+Tab 规则
alt_tab_manips = []
for opt in ("left_option", "right_option"):
    alt_tab_manips.append(basic(
        {"key_code": "tab", "modifiers": {"mandatory": [opt], "optional": ["caps_lock"]}},
        [{"key_code": "tab", "modifiers": ["left_command"]}],
    ))
    for sh in ("left_shift", "right_shift"):
        alt_tab_manips.append(basic(
            {"key_code": "tab", "modifiers": {"mandatory": [opt, sh], "optional": ["caps_lock"]}},
            [{"key_code": "tab", "modifiers": ["left_command", "left_shift"]}],
        ))

generated_rules = []
if preset == "standard-win":
    manips = []
    # 1. 屏蔽 Ctrl+Q（Stage 1 后为 command+q）
    for cmd in ("left_command", "right_command"):
        manips.append(basic(
            {"key_code": "q", "modifiers": {"mandatory": [cmd], "optional": ["caps_lock"]}},
            [{"key_code": "vk_none"}],
        ))
    # 2. Alt+F4 -> Cmd+Q 退出程序
    for opt in ("left_option", "right_option"):
        manips.append(basic(
            {"key_code": "f4", "modifiers": {"mandatory": [opt], "optional": ["caps_lock"]}},
            [{"key_code": "q", "modifiers": ["left_command"]}],
        ))
    # 3. Home / End -> 行首 / 行尾（兼容 Shift 选中）
    manips.append(basic(
        {"key_code": "home", "modifiers": {"optional": ["shift", "caps_lock"]}},
        [{"key_code": "left_arrow", "modifiers": ["left_command"]}],
    ))
    manips.append(basic(
        {"key_code": "end", "modifiers": {"optional": ["shift", "caps_lock"]}},
        [{"key_code": "right_arrow", "modifiers": ["left_command"]}],
    ))
    # 4. Ctrl + ←/→ -> Option + ←/→（按词移动，兼容 Shift 选中）
    for cmd in ("left_command", "right_command"):
        for arrow in ("left_arrow", "right_arrow"):
            manips.append(basic(
                {"key_code": arrow, "modifiers": {"mandatory": [cmd], "optional": ["shift", "caps_lock"]}},
                [{"key_code": arrow, "modifiers": ["left_option"]}],
            ))
        # 5. Ctrl + Backspace / Delete -> Option + Backspace / Delete（按词删除）
        for dk in ("delete_or_backspace", "delete_forward"):
            manips.append(basic(
                {"key_code": dk, "modifiers": {"mandatory": [cmd], "optional": ["caps_lock"]}},
                [{"key_code": dk, "modifiers": ["left_option"]}],
            ))
    generated_rules.append({
        "description": f"{MARKER_PREFIX} 标准 Windows 快捷键 (Alt+F4 退出, 屏蔽 Ctrl+Q, Home/End, Ctrl+方向/退格)",
        "manipulators": manips,
    })
    generated_rules.append({
        "description": f"{MARKER_PREFIX} Windows 切应用 (Alt+Tab -> Cmd+Tab)",
        "manipulators": alt_tab_manips,
    })
elif preset == "author-style":
    manips = []
    for cmd in ("left_command", "right_command"):
        manips.append(basic(
            {"key_code": "q", "modifiers": {"mandatory": [cmd], "optional": ["caps_lock"]}},
            [{"key_code": "m", "modifiers": ["left_command"]}],
        ))
        manips.append(basic(
            {"key_code": "1", "modifiers": {"mandatory": [cmd], "optional": ["caps_lock"]}},
            [{"key_code": "q", "modifiers": ["left_command"]}],
        ))
    generated_rules.append({
        "description": f"{MARKER_PREFIX} 作者同款 (Ctrl+Q 最小化, Ctrl+1 彻底退出)",
        "manipulators": manips,
    })
    generated_rules.append({
        "description": f"{MARKER_PREFIX} Windows 切应用 (Alt+Tab -> Cmd+Tab)",
        "manipulators": alt_tab_manips,
    })

# 校验新规则
with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as tf:
    json.dump({"title": "win2mac-mini-kit lint", "rules": generated_rules}, tf, ensure_ascii=False, indent=2)
    tmp_lint = tf.name
try:
    res = subprocess.run([cli_path, "--lint-complex-modifications", tmp_lint], capture_output=True, text=True)
    if res.returncode != 0:
        sys.stderr.write(f"karabiner_cli lint 失败：{res.stdout} {res.stderr}\n")
        sys.exit(1)
    print(f"[OK] karabiner_cli 规则语法校验通过：{res.stdout.strip()}")
finally:
    os.unlink(tmp_lint)

# 替换旧的 [win2mac-mini-kit] 规则，保留用户的其他自定义规则
kept_rules = [r for r in rules if not r.get("description", "").startswith(MARKER_PREFIX)]
profile["complex_modifications"]["rules"] = kept_rules + generated_rules

if dry_run:
    print(f"[dry-run] 将写入 {cfg_path}：共管理 {len(all_managed_ids)} 条设备接口记录，新增/更新 {len(generated_rules)} 条规则：")
    for r in generated_rules:
        print(f"  - {r['description']} ({len(r['manipulators'])} manipulators)")
    sys.exit(0)

os.makedirs(os.path.dirname(cfg_path), exist_ok=True)
tmp_cfg = cfg_path + ".tmp"
with open(tmp_cfg, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
os.chmod(tmp_cfg, 0o600)
os.replace(tmp_cfg, cfg_path)
print(f"[OK] 已更新 {cfg_path}（包含 {len(all_managed_ids)} 条设备接口记录）。")
PY
  else
    log_info "已取消写入 Karabiner 配置。"
  fi
fi

if [[ "$SET_SCROLL_WIN" == "1" ]]; then
  if confirm_action "确认关闭 macOS 自然滚动（com.apple.swipescrolldirection = 0）以匹配 Windows 滚轮方向吗？" "$AUTO_YES"; then
    ensure_backup_dir
    backup_defaults_domain "NSGlobalDomain" "$BDIR"
    if [[ "$W2M_DRY_RUN" == "1" ]]; then
      log_info "[dry-run] 将执行：defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false"
    else
      defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
      log_ok "已关闭自然滚动（部分应用可能需要注销重登或配合 LinearMouse 立即生效）。"
    fi
  fi
fi

log_info "提示：物理按键效果请实际按一下确认；如要撤销，请运行 bash scripts/restore.sh"
