# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
cp -r Welcome.qml media "$HOME/lab/"
cat >"$HOME/lab/cove.py" <<'PY'
from pathlib import Path
import json,sys
verb=sys.argv[1]
log=Path.home()/"calls"
with log.open("a") as f:
    print(verb,sys.argv[2],file=f)
print(json.dumps(dict(ok=True,registered=True,active="activate" in log.read_text(),restored=verb=="deactivate",omarchy="4.6.1")))
PY
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
trap 'tail -20 "$HOME/log"; cat "$HOME/calls"' ERR
click() { echo "set $1 $2" >&3; sleep .1; echo "press button1" >&3; sleep .1; echo "release button1" >&3; sleep .4; }
for action in activate deactivate; do
    quickshell -p "$HOME/lab/Welcome.qml" --no-color >>"$HOME/log" 2>&1 &
    pid=$!
    sleep 1
    [[ $(tail -1 "$HOME/calls") == 'doctor {}' ]]
    if [[ $action == activate ]]; then
        [[ $(wc -l < "$HOME/calls") == 1 ]]
        if [[ ${1:-} == --capture ]]; then mkdir -p docs/captures; grim docs/captures/setup.png; fi
    fi
    click 764 694
    grep "^$action " "$HOME/calls"
    kill "$pid"; wait "$pid" || true
    pid=""
done
grep -q '"keepLayout":true' "$HOME/calls"
if grep -E 'ERROR.*qml|ReferenceError|TypeError|Unable to assign|Cannot open' "$HOME/log"; then exit 1; fi
exit 0
