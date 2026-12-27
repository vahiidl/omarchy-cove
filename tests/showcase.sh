# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
swaymsg 'output HEADLESS-1 mode 1600x900' >/dev/null
for name in omarchy-browser omarchy-terminal omarchy-agent; do
    sed "s/folio/$name/g" "$XDG_DATA_HOME/applications/folio.desktop" > "$XDG_DATA_HOME/applications/$name.desktop"
done
# Quickshell's native window root cannot be grabbed directly. Give the
# unchanged shelf a transparent QML parent of the same size for export.
python3 - "$HOME/lab/Dock.qml" <<'PYTHON'
import sys
from pathlib import Path
path=Path(sys.argv[1])
s=path.read_text()
a=s.index("    Item {\n        id: shelf")
b=s.index("    FileStack {",a)
path.write_text(s[:a]+"    property alias galleryLayer: layerItem\n    Item { id: layerItem; anchors.fill: parent\n"+s[a:b]+"    }\n"+s[b:])
PYTHON
cp Devices.qml DeviceControls.qml SystemHub.qml Studio.qml "$HOME/lab/"
# Bind sample devices in the disposable gallery only. No live service or microphone.
sed -e 's/var adapter: Bluetooth.defaultAdapter/var adapter: ({enabled:true})/' \
    -e 's/var sink: Pipewire.defaultAudioSink/var sink: ({audio:{volume:.48}})/' \
    -e 's/var mic: Pipewire.defaultAudioSource/var mic: ({audio:{muted:false}})/' \
    -e '/PwObjectTracker { objects: \[center.sink/d' \
    -e '/readonly property var wifi: /,+1c\    readonly property var wifi: ({radio:"on",connected:true,ssid:"Studio"})' \
    ControlCenter.qml > "$HOME/lab/ControlCenter.qml"
# A layer in a headless compositor has no active application window.
sed -i "s/!settings.Window.active/false/" "$HOME/lab/ui/Settings.qml"
cp tools/Showcase.qml "$HOME/lab/shell.qml"
for name in omarchy-network-wifi omarchy-capture-screenrecording omarchy-reminder omarchy-menu xdg-user-dir; do
    cp "$HOME/bin/omarchy-shell" "$HOME/bin/$name"
done
printf '#!/bin/sh\necho 74\n' > "$HOME/bin/omarchy-brightness-display"
chmod +x "$HOME/bin/omarchy-brightness-display"
cat > "$HOME/lab/settings_data.py" <<'PY'
import json,sys
print(json.dumps([{"time":"10:00","label":"Design review"},{"time":"11:30","label":"Team sync"}]
    if sys.argv[1]=="agenda" else {"computer":[{"value":v} for v in ("Desktop","Omarchy","Linux","8-core processor","16 GiB")]}))
PY
cat > "$HOME/lab/desktop_settings.py" <<'PY'
import json
print(json.dumps({"page":"hardware","rows":[{"title":k,"value":v} for k,v in (
    ("Manufacturer","Framework"),("Model","Laptop 13"),("CPU","AMD Ryzen 7 7840U"),
    ("Logical processors","16"),("Architecture","x86_64"))]}))
PY
mkdir "$HOME/layers"
timeout 70 quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 || { tail -20 "$HOME/log"; exit 1; }
if grep -E 'ERROR.*qml|WARN scene:|ReferenceError|TypeError|Unable to assign|Cannot open' "$HOME/log" || ! grep -q 'Gallery complete' "$HOME/log"; then
    tail -20 "$HOME/log"
    exit 1
fi
python3 -B tools/record.py "$@"
exit 0
