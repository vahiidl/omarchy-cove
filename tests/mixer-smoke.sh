# shellcheck shell=bash
# Used exclusively by dock-smoke.sh. No session manager, devices or live bus.
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export PIPEWIRE_RUNTIME_DIR="$XDG_RUNTIME_DIR" PIPEWIRE_REMOTE=pipewire-0
unset PIPEWIRE_CONFIG_DIR PIPEWIRE_CONFIG_NAME PIPEWIRE_CONFIG_PREFIX PIPEWIRE_MODULE_DIR PULSE_SERVER
pipewire -c /usr/share/pipewire/pipewire.conf > "$HOME/server" 2>&1 & audioServer=$!
trap 'for child in "${player1:-}" "${player2:-}" "${input:-}" "$audioServer"; do if [[ -n $child ]]; then kill "$child" 2>/dev/null || true; fi; done; cleanup' EXIT
for i in {1..50}; do [[ -S "$HOME/run/pipewire-0" ]] && break; sleep .05; done
test -S "$HOME/run/pipewire-0"
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=test node.description="Desk Speakers" media.class=Audio/Sink object.linger=true audio.position=[ FL FR ] }'
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=wireless node.description="Headphones" media.class=Audio/Sink object.linger=true audio.position=[ FL FR ] }'
pw-play -P '{application.name="Music"}' --raw --rate=48000 --channels=2 --format=s16 /dev/zero & player1=$!
pw-play -P '{application.name="Browser"}' --raw --rate=48000 --channels=2 --format=s16 /dev/zero & player2=$!
pw-record -P '{application.name="Capture"}' --raw --rate=48000 --channels=2 --format=s16 /dev/null & input=$!
# No session manager runs here. Initialize two stereo channel maps explicitly.
sleep .45
for app in Music Browser; do
    id=$(pw-dump | jq -r --arg app "$app" '.[]|select(.type=="PipeWire:Interface:Node" and .info.props."application.name"==$app)|.id')
    [[ $id =~ ^[0-9]+$ ]]
    gain=.18
    if [[ $app == Music ]]; then gain=.42; fi
    for attempt in 1 2 3 4; do
        pw-cli set-param "$id" Props "{ channelVolumes: [0$gain,0$gain] }" >/dev/null
        sleep .1
        if pw-dump | jq -e --argjson id "$id" '.[]|select(.id==$id)|.info.params.Props[0].channelVolumes|length==2' >/dev/null; then break; fi
    done
done
mkdir -p "$HOME/native"
ln -s /usr/share/omarchy/shell/Commons "$HOME/native/"
cp -r ui ControlCenter.qml "$HOME/native/"
for name in omarchy-reminder omarchy-capture-screenrecording; do cp "$HOME/bin/omarchy-shell" "$HOME/bin/$name"; done
printf '#!/bin/sh\necho 72\n' >"$HOME/bin/omarchy-brightness-display"
printf '#!/bin/sh\necho "$2" >> "$HOME/devices"\n' >"$HOME/bin/omarchy-audio-output-set-default"
chmod +x "$HOME/bin/"*
cat >"$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
ShellRoot {
    PanelWindow {
        anchors { top: true; left: true }
        implicitHeight: 540; implicitWidth: 368; color: "#222431"
        ControlCenter {
            id: cc
            width: parent.width; quiet: true; ink: "white"
            onAudioPickerChanged: console.log("DETAIL",audioPicker)
        }
    }
    IpcHandler {
        target: "lab"
        function report(): void {
            console.log("STATE",cc.audioPicker,cc.audioNodes.length,cc.detail)
            for (const n of cc.audioNodes) if (n.isStream && n.ready)
                console.log("STREAM",n.properties["application.name"],n.audio.muted,Math.round(n.audio.volume*100))
        }
        function shield(): void { cc.protectedView=true }
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py & mousepid=$!
quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 & pid=$!
trap 'tail -25 "$HOME/log"' ERR
ipc() { quickshell ipc -p "$HOME/native" call lab "$1" >/dev/null; sleep .24; }
click() {
    echo "set $1 $2" >&3; sleep .11
    echo "press button1" >&3; sleep .1; echo "release button1" >&3; sleep .36
}
sleep 1.4
ipc report
click 319 308
ipc report
grim "$HOME/mixer.png"
if [[ ${1:-} == --capture ]]; then cp "$HOME/mixer.png" docs/captures/mixer.png; fi
grep -q 'STATE true 4 1' "$HOME/log"
grep -Eq 'STREAM Music false 7[45]' "$HOME/log"
grep -Eq 'STREAM Browser false 5[56]' "$HOME/log"
click 28 105
ipc report
click 151 115
ipc report
click 76 255
# Removing a stream must retire only its own row.
kill "$player2"
wait "$player2" || true
player2=""
sleep .35
ipc report
grep -q 'STATE true 3 1' "$HOME/log"
ipc shield
grim "$HOME/private.png"
if [[ ${1:-} == --capture ]]; then cp "$HOME/private.png" docs/captures/mixer-private.png; fi
click 46 15
ipc report
grep -q 'STATE false 0 0' "$HOME/log"
grep -Eq 'STREAM (Music|Browser) true' "$HOME/log"
grep -Eq 'STREAM (Music|Browser) false (2[6-9]|3[0-5])' "$HOME/log"
grep -Eq '^(test|wireless)$' "$HOME/devices"
! grep -Eq 'WARN scene:|ERROR scene:|TypeError|ReferenceError|Unable to assign|Binding loop' "$HOME/log" || exit 1
grep -E 'STATE|STREAM' "$HOME/log"
echo 'Two private playback streams, capture exclusion, mute, volume, device handoff and Back passed.'
exit 0
