#!/bin/sh
# Installer: Firefly keyboard RGB CLI, udev rule, and (if present) the
# DankMaterialShell bar widget. POSIX sh, idempotent -- safe to re-run.
set -eu

DIR="$(cd "$(dirname "$0")" && pwd)"
DMS_CONFIG="$HOME/.config/DankMaterialShell"

command -v python3 >/dev/null || {
    echo "error: python3 is required (for firefly-rgb itself)" >&2; exit 1;
}

# Privilege escalation: sudo, doas, or already root.
if [ "$(id -u)" = 0 ]; then
    as_root() { "$@"; }
elif command -v sudo >/dev/null; then
    as_root() { sudo "$@"; }
elif command -v doas >/dev/null; then
    as_root() { doas "$@"; }
else
    echo "error: need root, sudo, or doas for the udev rule" >&2; exit 1
fi

echo "== firefly-rgb CLI"
mkdir -p "$HOME/.local/bin"
ln -sfn "$DIR/firefly-rgb" "$HOME/.local/bin/firefly-rgb"
echo "   symlinked to ~/.local/bin/firefly-rgb"
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "   NOTE: ~/.local/bin is not in your PATH -- add it to your shell rc" ;;
esac

echo "== udev rule (hidraw access without root)"
RULE=/etc/udev/rules.d/70-firefly-kbd.rules
if cmp -s "$DIR/firefly-udev.rules" "$RULE"; then
    echo "   already installed"
else
    as_root install -m 644 "$DIR/firefly-udev.rules" "$RULE"
    # The rule's plugdev fallback group; -f makes this a no-op if it exists.
    as_root groupadd -f plugdev 2>/dev/null || as_root addgroup plugdev 2>/dev/null || true
    if command -v udevadm >/dev/null; then
        as_root udevadm control --reload-rules
        as_root udevadm trigger --subsystem-match=hidraw
    else
        echo "   udevadm not found -- replug the keyboard to apply the rule"
    fi
    echo "   installed $RULE"
fi

# Without systemd-logind the uaccess tag does nothing; rely on the plugdev
# group instead.
if [ ! -d /run/systemd/system ] && [ "$(id -u)" != 0 ]; then
    if id -nG | tr ' ' '\n' | grep -qx plugdev; then
        echo "   plugdev membership OK (non-systemd fallback)"
    else
        as_root usermod -aG plugdev "$(id -un)" 2>/dev/null \
            || as_root addgroup "$(id -un)" plugdev 2>/dev/null || true
        echo "   added you to the plugdev group -- log out and back in once"
    fi
fi

echo "== DMS bar widget"
if command -v dms >/dev/null || [ -d "$DMS_CONFIG" ]; then
    PLUGIN_LINK="$DMS_CONFIG/plugins/KeyboardRGB"
    mkdir -p "$DMS_CONFIG/plugins"
    if [ -e "$PLUGIN_LINK" ] && [ ! -L "$PLUGIN_LINK" ]; then
        mv "$PLUGIN_LINK" "$PLUGIN_LINK.bak.$(date +%s)"
        echo "   moved existing plugin dir aside"
    fi
    ln -sfn "$DIR/KeyboardRGB" "$PLUGIN_LINK"
    echo "   symlinked plugin into $PLUGIN_LINK"

    python3 - "$DMS_CONFIG" <<'EOF'
import json, os, sys

cfg = sys.argv[1]

# Enable the plugin.
ps_path = os.path.join(cfg, "plugin_settings.json")
ps = {}
if os.path.exists(ps_path):
    with open(ps_path) as f:
        ps = json.load(f)
if not ps.setdefault("keyboardRgb", {}).get("enabled"):
    ps["keyboardRgb"]["enabled"] = True
    with open(ps_path, "w") as f:
        json.dump(ps, f, indent=2)
    print("   enabled plugin in plugin_settings.json")
else:
    print("   plugin already enabled")

# Add the widget to the bar's right section (before the notification button).
st_path = os.path.join(cfg, "settings.json")
if not os.path.exists(st_path):
    print("   no settings.json yet -- add 'keyboardRgb' to a bar via DMS settings")
    sys.exit(0)
with open(st_path) as f:
    settings = json.load(f)
def widget_id(w):
    return w.get("id") if isinstance(w, dict) else w
changed = False
for bar in settings.get("barConfigs") or []:
    widgets = bar.setdefault("rightWidgets", [])
    if "keyboardRgb" not in map(widget_id, widgets):
        try:
            pos = [widget_id(w) for w in widgets].index("notificationButton")
        except ValueError:
            pos = len(widgets)
        widgets.insert(pos, "keyboardRgb")
        changed = True
if changed:
    with open(st_path, "w") as f:
        json.dump(settings, f, indent=2)
    print("   added keyboardRgb to the bar")
else:
    print("   widget already on the bar")
EOF

    if command -v dms >/dev/null && [ "$(dms ipc call plugins status keyboardRgb 2>/dev/null)" != "loaded" ]; then
        echo "== restarting DMS to load the plugin"
        dms restart
    fi
else
    echo "   DankMaterialShell not found -- skipped (CLI works on its own)"
fi

echo "done. try: firefly-rgb wave"
