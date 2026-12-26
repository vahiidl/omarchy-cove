# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
swaymsg 'output HEADLESS-1 mode 1600x900' >/dev/null
for name in omarchy-browser omarchy-terminal omarchy-agent; do
    sed "s/folio/$name/g" "$XDG_DATA_HOME/applications/folio.desktop" > "$XDG_DATA_HOME/applications/$name.desktop"
done
cp ControlCenter.qml "$HOME/lab/"
cp tools/Showcase.qml "$HOME/lab/shell.qml"
for name in omarchy-network-wifi omarchy-capture-screenrecording omarchy-reminder omarchy-menu xdg-user-dir; do
    cp "$HOME/bin/omarchy-shell" "$HOME/bin/$name"
done
printf '#!/bin/sh\necho 74\n' > "$HOME/bin/omarchy-brightness-display"
chmod +x "$HOME/bin/omarchy-brightness-display"
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -20 "$HOME/log"' ERR
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
sleep 1.6
scene() { quickshell ipc -p "$HOME/lab" call gallery scene "$@" >/dev/null; }
mkdir -p media
for mode in dark light; do
    if [[ $mode == light ]]; then scene 0 false true; sleep .6; fi
    grim "$HOME/$mode.png"
    magick "$HOME/$mode.png" -quality 94 "media/$mode.jpg"
done
if grep -E 'ERROR.*qml|ReferenceError|TypeError|Unable to assign|Cannot open' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --video ]]; then
    python3 -B tools/record.py
fi
echo 'Captured the isolated gallery.'
exit 0
