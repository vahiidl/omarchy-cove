"""Connect the nested test compositor to its private headless output.

Aquamarine 0.16 asks for xdg_wm_base 6 even when Sway offers 5. The lab
does not use the optional suspended state. Cap that one registry bind to
version 5. All input, focus and layer protocols go directly to Hyprland.
"""
import os
from pathlib import Path
import selectors
import socket
import struct


def connect():
    run = Path(os.environ["XDG_RUNTIME_DIR"])
    if run != Path.home()/"run" or not str(run).startswith("/tmp/cove-dock."):
        raise SystemExit("Run via tests/hyprland-smoke.sh")
    with socket.socket(socket.AF_UNIX) as server:
        server.bind(str(run/"parent"))
        server.listen(1)
        child, _ = server.accept()
    parent = socket.socket(socket.AF_UNIX)
    parent.connect(str(run/"wayland-1"))
    return child, parent


def relay(child, parent):
    with selectors.DefaultSelector() as selector:
        selector.register(child, selectors.EVENT_READ, parent)
        selector.register(parent, selectors.EVENT_READ, child)
        while True:
            for key, _ in selector.select():
                src, dest = key.fileobj, key.data
                data, fds, flags, _ = socket.recv_fds(src, 131072, 128)
                try:
                    if not data:
                        return
                    if flags & socket.MSG_CTRUNC:
                        raise RuntimeError("Truncated nested output message")
                    if src is child:
                        # wl_registry.bind(name, interface, version, id)
                        offset = 0
                        while offset + 8 <= len(data):
                            opcode, size = struct.unpack_from("HH", data, offset+4)
                            if size < 8 or offset+size > len(data):
                                break
                            if (opcode == 0 and size == 36 and
                                    data[offset+16:offset+28] == b"xdg_wm_base\0" and
                                    struct.unpack_from("I", data, offset+28)[0] == 6):
                                data = data[:offset+28]+struct.pack("I", 5)+data[offset+32:]
                            offset += size
                    sent = socket.send_fds(dest, [data], fds)
                    if sent < len(data):
                        dest.sendall(data[sent:])
                finally:
                    for fd in fds:
                        os.close(fd)


if __name__ == "__main__":
    relay(*connect())
