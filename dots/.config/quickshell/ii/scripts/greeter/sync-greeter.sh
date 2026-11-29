#!/usr/bin/env bash
set -euo pipefail

# Syncs ii appearance, Matugen palette, wallpapers, and redacted config.json
# to the quickshell-greetd theme state dir cleanly without elevated privileges.

THEME_DIR="${QSGREET_THEME_ROOT:-/usr/share/quickshell-greetd/themes}/${QSGREET_THEME:-ii}"
STATE_DIR="$THEME_DIR/state"
SHELL_DST="$THEME_DIR/shell"
STAMP_FILE="$STATE_DIR/.last-sync"

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
SHELL_CFG="$XDG_CONFIG_HOME/illogical-impulse/config.json"
COLORS_JSON="$XDG_STATE_HOME/quickshell/user/generated/colors.json"
WALL_PATH_TXT="$XDG_STATE_HOME/quickshell/user/generated/wallpaper/path.txt"

if [[ "${1:-}" == "--status" ]]; then
    active_dm="unknown"
    if [[ -L /etc/systemd/system/display-manager.service ]]; then
        active_dm="$(basename "$(readlink /etc/systemd/system/display-manager.service)" .service)"
    elif systemctl is-enabled greetd.service >/dev/null 2>&1; then
        active_dm="greetd"
    elif systemctl is-enabled sddm.service >/dev/null 2>&1; then
        active_dm="sddm"
    elif systemctl is-enabled plasmalogin.service >/dev/null 2>&1; then
        active_dm="plasmalogin"
    fi

    theme_ready=0
    [[ -f "$SHELL_DST/_qsgreet-entry.qml" && -f "$SHELL_DST/_qsgreet-main.qml" ]] && theme_ready=1

    state_writable=0
    [[ -d "$STATE_DIR" && -w "$STATE_DIR" ]] && state_writable=1

    last_sync=""
    [[ -r "$STAMP_FILE" ]] && last_sync="$(cat "$STAMP_FILE" 2>/dev/null || true)"

    printf '{"activeDm":"%s","themeReady":%s,"stateWritable":%s,"lastSync":"%s"}\n' \
        "$active_dm" "$theme_ready" "$state_writable" "$last_sync"
    exit 0
fi

if [[ ! -d "$STATE_DIR" || ! -w "$STATE_DIR" ]]; then
    # Quiet mode exits 0 when auto-synced before initial pkexec installation.
    if [[ "${1:-}" == "--quiet" ]]; then
        exit 0
    fi
    echo "Greeter state directory is not initialized or writable: $STATE_DIR" >&2
    exit 2
fi

python3 - "$SHELL_CFG" "$COLORS_JSON" "$WALL_PATH_TXT" "$HOME/.face" "$STATE_DIR" <<'PYEOF'
import json, os, re, shutil, sys, time
from pathlib import Path

cfg_path = Path(sys.argv[1])
colors_path = Path(sys.argv[2])
wall_txt_path = Path(sys.argv[3])
face_path = Path(sys.argv[4])
state_dir = Path(sys.argv[5])

SECRET_KEY = re.compile(
    r"(api_?key|token|secret|password|passwd|credential|client_?id|access_?key)",
    re.IGNORECASE,
)
VIDEO_SUFFIXES = {".mp4", ".mkv", ".webm", ".mov", ".avi", ".gif", ".m4v"}

def is_secret(key: str, value) -> bool:
    if not SECRET_KEY.search(key) or not isinstance(value, str):
        return False
    s = value.strip()
    return s != "" and s.lower() not in ("true", "false")

def redact(value):
    if isinstance(value, dict):
        return {k: ("" if is_secret(k, v) else redact(v)) for k, v in value.items()}
    if isinstance(value, list):
        return [redact(v) for v in value]
    return value

def export_image(raw_path: str, thumb_path: str, name: str) -> str:
    for cand in (raw_path, thumb_path):
        if not cand:
            continue
        p = Path(os.path.expanduser(cand))
        if not p.is_file():
            continue
        if p.suffix.lower() in VIDEO_SUFFIXES:
            continue
        dst = state_dir / f"{name}{p.suffix.lower() or '.jpg'}"
        shutil.copyfile(p, dst)
        dst.chmod(0o644)
        return str(dst)
    return ""

out_cfg_dir = state_dir / "config" / "illogical-impulse"
out_gen_dir = state_dir / "state" / "quickshell" / "user" / "generated"
out_wall_dir = out_gen_dir / "wallpaper"
out_cfg_dir.mkdir(parents=True, exist_ok=True)
out_wall_dir.mkdir(parents=True, exist_ok=True)

data = {}
if cfg_path.is_file():
    data = redact(json.loads(cfg_path.read_text(encoding="utf-8")))

bg = data.get("background")
desk_exported = ""
if isinstance(bg, dict):
    thumb = bg.get("thumbnailPath") or ""
    desk_exported = export_image(bg.get("wallpaperPath") or "", thumb, "wallpaper")
    if desk_exported:
        bg["wallpaperPath"] = desk_exported
    lock_exported = export_image(bg.get("lockscreenWallpaperPath") or "", thumb, "lockscreen-wallpaper")
    if lock_exported:
        bg["lockscreenWallpaperPath"] = lock_exported
    elif desk_exported and bg.get("useSeparateLockscreenWallpaper"):
        bg["lockscreenWallpaperPath"] = desk_exported

tmp_cfg = out_cfg_dir / "config.json.tmp"
tmp_cfg.write_text(json.dumps(data, indent=2), encoding="utf-8")
tmp_cfg.chmod(0o644)
tmp_cfg.replace(out_cfg_dir / "config.json")

if colors_path.is_file():
    tmp_col = out_gen_dir / "colors.json.tmp"
    shutil.copyfile(colors_path, tmp_col)
    tmp_col.chmod(0o644)
    tmp_col.replace(out_gen_dir / "colors.json")

if desk_exported:
    tmp_wt = out_wall_dir / "path.txt.tmp"
    tmp_wt.write_text(desk_exported + "\n", encoding="utf-8")
    tmp_wt.chmod(0o644)
    tmp_wt.replace(out_wall_dir / "path.txt")
elif wall_txt_path.is_file():
    tmp_wt = out_wall_dir / "path.txt.tmp"
    shutil.copyfile(wall_txt_path, tmp_wt)
    tmp_wt.chmod(0o644)
    tmp_wt.replace(out_wall_dir / "path.txt")

if face_path.is_file():
    dst_face = state_dir / ".face"
    shutil.copyfile(face_path, dst_face)
    dst_face.chmod(0o644)

for p in state_dir.rglob("*"):
    try:
        p.chmod(0o755 if p.is_dir() else 0o644)
    except OSError:
        pass

stamp = state_dir / ".last-sync"
stamp.write_text(time.strftime("%Y-%m-%d %H:%M"), encoding="utf-8")
stamp.chmod(0o644)
PYEOF
