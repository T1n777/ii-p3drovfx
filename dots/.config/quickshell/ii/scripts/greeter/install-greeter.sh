#!/usr/bin/env bash
set -euo pipefail

# Installs and configures quickshell-greetd (1:1 Quickshell lockscreen login)
# on Arch/CachyOS via pkexec. Preserves user session without restarting the DM.

if [[ "$EUID" -ne 0 ]]; then
    echo "install-greeter.sh must be run as root (via pkexec)." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_SRC="$(cd "$SCRIPT_DIR/../.." && pwd)"
TARGET_USER="${1:-}"
AUR_PKG="${2:-}"

if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
    TARGET_USER="$(logname 2>/dev/null || true)"
fi
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
    echo "Could not determine target user." >&2
    exit 1
fi
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
if [[ -z "$TARGET_HOME" || ! -d "$TARGET_HOME" ]]; then
    echo "Invalid user home for $TARGET_USER" >&2
    exit 1
fi

# 1. Install greetd, cage, and quickshell-greetd if missing
pacman -S --needed --noconfirm greetd cage
if [[ -n "$AUR_PKG" && -f "$AUR_PKG" ]]; then
    pacman -U --needed --noconfirm "$AUR_PKG"
elif ! pacman -Q quickshell-greetd >/dev/null 2>&1; then
    echo "quickshell-greetd package missing; build it first or pass package path." >&2
    exit 1
fi

# 2. Ensure greeter user has seat/video/input access
if id greeter >/dev/null 2>&1; then
    usermod -aG video,input greeter || true
    getent group seat >/dev/null 2>&1 && usermod -aG seat greeter || true
fi

# 3. Configure greetd
mkdir -p /etc/greetd /etc/quickshell-greetd /etc/pam.d
cat > /etc/greetd/config.toml <<'EOF'
[terminal]
vt = 1

[default_session]
command = "/usr/bin/quickshell-greetd-launcher"
user = "greeter"
EOF

# PAM stack preserving keyring + kwallet unlock parity with SDDM/Plasma Login
cat > /etc/pam.d/greetd <<'EOF'
#%PAM-1.0

auth        required    pam_securetty.so
auth        requisite   pam_nologin.so
auth        include     system-local-login
-auth       optional    pam_gnome_keyring.so
-auth       optional    pam_kwallet5.so

account     include     system-local-login

password    include     system-local-login
-password   optional    pam_gnome_keyring.so    use_authtok

session     optional    pam_keyinit.so          force revoke
session     include     system-local-login
-session    optional    pam_gnome_keyring.so    auto_start
-session    optional    pam_kwallet5.so         auto_start
EOF

# Default to Hyprland if installed
DEFAULT_SESSION=""
if [[ -f /usr/share/wayland-sessions/hyprland-uwsm.desktop ]]; then
    DEFAULT_SESSION="hyprland-uwsm"
elif [[ -f /usr/share/wayland-sessions/hyprland.desktop ]]; then
    DEFAULT_SESSION="hyprland"
fi

cat > /etc/quickshell-greetd/config.env <<EOF
QSGREET_THEME=ii
QSGREET_COMPOSITOR=cage
QSGREET_POWER_ENABLED=1
QSGREET_THEME_WATCHDOG=8
QSGREET_LAST_SESSION=${DEFAULT_SESSION}
EOF

# 4. Prepare /usr/share/quickshell-greetd/themes/ii
THEME_DIR="/usr/share/quickshell-greetd/themes/ii"
SHELL_DST="$THEME_DIR/shell"
STATE_DIR="$THEME_DIR/state"

rm -rf "$SHELL_DST"
mkdir -p "$SHELL_DST" "$STATE_DIR"

rsync -a --delete \
    --exclude ".git" \
    --exclude "__pycache__" \
    --exclude ".cache" \
    --exclude "*.pyc" \
    "$SHELL_SRC/" "$SHELL_DST/"

# Inject quickshell-greetd entry + our 1:1 GreeterMain/GreeterLockContext
install -m644 /usr/share/quickshell-greetd/core/entry.qml "$SHELL_DST/_qsgreet-entry.qml"
install -m644 "$SCRIPT_DIR/GreeterMain.qml" "$SHELL_DST/_qsgreet-main.qml"

LOCK_CTX="$SHELL_DST/modules/common/panels/lock/LockContext.qml"
if [[ -f "$LOCK_CTX" && ! -f "$LOCK_CTX.qsgreet-orig" ]]; then
    cp "$LOCK_CTX" "$LOCK_CTX.qsgreet-orig"
fi
install -m644 "$SCRIPT_DIR/GreeterLockContext.qml" "$LOCK_CTX"

cat > "$THEME_DIR/theme.env" <<'EOF'
QSGREET_SURFACE=modules/ii/lock/GreeterSurface.qml
EOF

chmod -R a+rX "$THEME_DIR"
chown -R "$TARGET_USER:$TARGET_USER" "$STATE_DIR"
chmod 755 "$STATE_DIR"

# Run initial user-space state/wallpaper/colors/config sync
su -s /bin/bash "$TARGET_USER" -c "HOME='$TARGET_HOME' bash '$SCRIPT_DIR/sync-greeter.sh'"

# 5. Switch active display manager cleanly for next reboot/logout
systemctl disable plasmalogin.service >/dev/null 2>&1 || true
systemctl disable sddm.service >/dev/null 2>&1 || true
systemctl enable greetd.service
