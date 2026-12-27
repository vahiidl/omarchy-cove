#!/usr/bin/env bash
# Run in a disposable home. Always take the offscreen branch in agent look.
set -euo pipefail
cd "$(dirname "$0")/.."
project=$PWD
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME=$work XDG_RUNTIME_DIR=$work/run QT_QPA_PLATFORM=offscreen
export QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=
export OMARCHY_PATH=/usr/share/omarchy
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME
mkdir -m 700 "$work/run" "$work/bin"
printf '#!/bin/sh\necho "[]"\n' > "$work/bin/hyprctl"
printf '#!/bin/sh\nexit 1\n' > "$work/bin/omarchy-shell"
chmod +x "$work/bin/hyprctl" "$work/bin/omarchy-shell"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$work/run/no-system-bus"
export PATH="$work/bin:/usr/lib/qt6/bin:$PATH"

python3 -B tests/test_system.py
python3 -B tests/test_fonts.py
python3 -B tests/test_desktop.py
python3 -B tests/test_release.py
qmllint Preview.qml ui/*.qml tests/*.qml
for scale in 1 1.25; do
    QT_SCALE_FACTOR=$scale qmltestrunner -input tests
done
omarchy plugin validate .
bash tests/settings-smoke.sh "$work"
if [[ ${1:-} == --capture ]]; then python3 -B tests/visual.py "$work"; else python3 -B tests/visual.py "$work" tests/baselines; fi
omarchy agent look plugin . --out "$work/bar.png"
omarchy agent look plugin . --set 'settings={"control":"settings","inlineTray":true,"compactStatus":true,"wifi":true,"soundIcon":true,"displayIcon":true}' --out "$work/status.png"
omarchy agent look plugin . --set opened=true --out "$work/open.png"
if [[ ${1:-} == --capture ]]; then
    mkdir -p docs/captures
    cp "$work"/{dns-light,dns-dark,general,general-dark,apps,support,network,privacy,profiles,recovery,monitor,defaults}.png docs/captures/
    cp "$work"/studio*.png "$work/diagnostics.png" "$work/bar.png" "$work/status.png" "$work/library.png" "$work/controls.png" "$work/dock-settings.png" docs/captures/
    cp "$work/compact.png" docs/captures/compact-settings.png
    cd docs/captures
    qmltestrunner -input "$project/tests/capture.qml"
fi
