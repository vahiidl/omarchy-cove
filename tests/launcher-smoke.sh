# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export XDG_DATA_DIRS=$HOME/entries
mkdir -p "$HOME/entries/applications" "$HOME/Downloads"
touch "$HOME/Downloads/Latest File.txt"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/xdg-user-dir"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/gio"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/omarchy-hyprland-window-minimize"
cp Apps.qml settings_data.py "$HOME/lab/"
echo '["folio","omacalc","omawrite"]' > "$HOME/pins"
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.Commons
ShellRoot {
    id: test
    property string home: Quickshell.env("HOME")
    property bool locked: false
    property alias arrangement: arrangement
    WatchedFile { id: stored; path: test.home+"/pins" }
    DockOrder { id: arrangement; home: test.home; pins: JSON.parse(stored.text) }
    property var defaults: ({})
    property var prefs: ({dockSize:0.44,dockFiles:true,magnification:0})
    property var shellConfig: ({dock:{pinned:arrangement.pins}})
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    function toggleApps() { grid.active=!grid.active }
    function adjust(changes) { console.log("RESIZE",changes.dockSize) }
    LazyLoader {
        id: grid
        active: true
        Apps { host: test; onDismiss: grid.active=false }
    }
    Dock {
        modelData: Quickshell.screens[0]
        host: test
        config: test.shellConfig.dock
        options: test.prefs
        onContextIdChanged: console.log("MENU",contextId)
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
sleep 1.5
pointer() { echo "$*" >&3; sleep .22; }
pointer set 512 218
pointer press button1
pointer set 490 277
pointer set 458 540
pointer set 440 722
pointer set 434 728
pointer release button1
sleep .35
grim "$HOME/result.png"
if ! grep -q '^zen-browser folio omacalc omawrite$' "$HOME/commands"; then
    tail -25 "$HOME/log"
    cat "$HOME/commands" || true
    exit 1
fi
[[ ! -e "$HOME/launched" ]]
pointer set 624 730
pointer press button1
pointer release button1
sleep .55
grim "$HOME/stack.png"
pointer set 624 730
pointer press button1
pointer release button1
pointer set 590 730
pointer press button1
pointer set 590 707
pointer release button1
if ! grep 'MENU cove-downloads' "$HOME/log" || ! grep 'RESIZE' "$HOME/log"; then tail -30 "$HOME/log"; exit 1; fi
if grep -E 'WARN scene:|ERROR scene:|TypeError|ReferenceError' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then cp "$HOME/stack.png" docs/captures/downloads.png; fi
echo 'Grid drag, Downloads and separator passed'
exit 0
