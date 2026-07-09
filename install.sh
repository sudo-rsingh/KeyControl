#!/usr/bin/env bash
# Installer for the desk setup: Firefly keyboard RGB CLI, udev rule, and the
# DankMaterialShell bar widget. Idempotent -- safe to re-run after updates.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DMS_CONFIG="$HOME/.config/DankMaterialShell"

echo "== firefly-rgb CLI"
mkdir -p "$HOME/.local/bin"
ln -sfn "$DIR/firefly-rgb" "$HOME/.local/bin/firefly-rgb"
echo "   symlinked to ~/.local/bin/firefly-rgb"

echo "== udev rule (hidraw access without root)"
RULE=/etc/udev/rules.d/70-firefly-kbd.rules
if cmp -s "$DIR/firefly-udev.rules" "$RULE"; then
    echo "   already installed"
else
    sudo install -m 644 "$DIR/firefly-udev.rules" "$RULE"
    sudo udevadm control --reload-rules
    sudo udevadm trigger --subsystem-match=hidraw
    echo "   installed $RULE"
fi

echo "== DMS bar widget"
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

echo "done. try: firefly-rgb wave"
