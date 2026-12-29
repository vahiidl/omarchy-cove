"""Synthetic Alt+Tab chords for the disposable nested Hyprland lab only."""
import json
import os
from pathlib import Path
import socket
import struct
import subprocess
import time

runtime = Path(os.environ["XDG_RUNTIME_DIR"])
if (not str(runtime).startswith("/tmp/cove-dock.") or runtime != Path.home() / "run"
        or os.environ["WAYLAND_DISPLAY"] != "wayland-2" or Path.cwd() != Path.home()):
    raise SystemExit("Expected private switcher lab")

conn = socket.socket(socket.AF_UNIX)
conn.settimeout(3)
conn.connect(str(runtime / "wayland-2"))
stream = conn.makefile("rb")


def send(obj, op, *args, fds=()):
    data = b"".join(v if isinstance(v,bytes) else struct.pack("I",v) for v in args)
    conn.sendmsg([struct.pack("IHH",obj,op,len(data)+8),data],fds)


send(1,1,2)
send(1,0,3)
while True:
    obj,op,size = struct.unpack("IHH",stream.read(8))
    data = stream.read(size-8)
    if obj == 3:
        break
    if obj == 2 and op == 0:
        for interface,handle in ((b"wl_seat",4),(b"zwp_virtual_keyboard_manager_v1",5)):
            if data[8:].split(b"\0")[0] == interface:
                send(2,0,data[:-4],1,handle)

send(5,0,4,6)
keymap = subprocess.check_output(["xkbcli","compile-keymap","--layout","us,ir"]) + b"\0"
fd = os.memfd_create("lab-keymap")
os.write(fd,keymap)
send(6,0,1,len(keymap),fds=[(socket.SOL_SOCKET,socket.SCM_RIGHTS,struct.pack("i",fd))])
os.close(fd)
time.sleep(.12)

def key(code,down):
    send(6,1,int(time.monotonic()*1000)&0xffffffff,code,int(down))
    time.sleep(.025)



def read(name):
    return json.loads(subprocess.check_output(["/usr/bin/hyprctl","-j",name]))


def state():
    layers = {l["namespace"] for m in read("layers").values()
              for a in m["levels"].values() for l in a}
    return read("activewindow").get("class"), layers & {"cove-switcher","cove-preview"}


def wait_for(expected):
    start = time.monotonic()
    while True:
        actual = state()
        if actual == expected:
            return round((time.monotonic()-start)*1000)
        if time.monotonic()-start > .45:
            raise AssertionError((expected,actual))
        time.sleep(.01)


def chord(kind):
    current, layers = state()
    assert not layers and current in ("folio","zen-browser")
    target = "folio" if current == "zen-browser" else "zen-browser"
    alt = 100 if kind=="right" else 56
    if kind!="mask":
        key(alt,True)
    send(6,2,8,0,0,0)
    if kind=="reverse":
        key(42,True)
        send(6,2,9,0,0,0)
    key(15,True)
    if kind!="fast":
        key(15,False)
        if kind!="mask":
            wait_for((current,{"cove-switcher","cove-preview"}))
    if kind=="hold":
        time.sleep(.6)
        wait_for((current,{"cove-switcher","cove-preview"}))
        for _ in range(2):
            key(15,True)
            key(15,False)
    if kind=="cancel":
        key(1,True)
        key(1,False)
        wait_for((current,set()))
        target=current
    if kind!="mask":
        key(alt,False)
    send(6,2,0,0,0,0)
    if kind=="reverse":
        key(42,False)
    if kind=="fast":
        key(15,False)
    duration=wait_for((target,set()))
    print(kind,"focus and teardown verified",duration,"ms after input",flush=True)


for case in ("normal","right","hold","reverse","cancel","fast","normal","mask") + ("fast",)*8:
    chord(case)
