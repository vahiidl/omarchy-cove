"""Differential checks and warm-cache process benchmarks for the local Blood build."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import shlex
import signal
from statistics import median
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
DATA = "7 9 10 12 15 29 downloads desktop launchers agenda".split()
PAGES = ("hardware drivers network accounts startup hooks system region software "
         "capture security plugins spaces bindings disks outputs defaults agents idle tweaks style services").split()


def fixture(home):
    bin_dir = home / "bin"
    bin_dir.mkdir()
    for name in ("df", "uname", "getconf", "id", "ps", "date"):
        (bin_dir/name).symlink_to("/usr/bin/"+name)

    def stub(name, script):
        path = bin_dir/name
        path.write_text("#!/bin/sh\n"+script+"\n")
        path.chmod(0o700)

    def output(value):
        if not isinstance(value, str):
            value = json.dumps(value)
        return "printf '%s\\n' "+shlex.quote(value)

    calendars = home/".config/omarchy/cove/calendars"
    calendars.mkdir(parents=True)
    (calendars/"event.ics").write_text("BEGIN:VEVENT\r\nDTSTART:20990812T120000Z\r\nSUMMARY:Hello\r\n World\r\nEND:VEVENT")
    stub("omarchy-reminder", output({"reminders":[{"label":"Reminder","at":2078901234}]}))
    stub("xdg-user-dir", 'echo "$HOME"')
    stub("omarchy-cmd-default-browser", output("a.browser.desktop"))
    stub("xdg-terminal-exec", output("foot.desktop:xdg"))
    stub("omarchy-network-wifi", 'if [ "$1" = status ]; then ' +
         output({"radio":"on", "available":True, "ssid":"Guest's Network"}) +
         "; else " + output([{"ssid":"Coffee 雨"}]) + "; fi")
    stub("omarchy-network-ethernet", output({"interfaces":[{"name":"enp1s0"}]}))
    stub("omarchy-shell", output({"enabled":True}))
    stub("omarchy-brightness-display", output("64%"))
    stub("omarchy-powerprofiles-list", output("balanced\t1\nperformance\t0"))
    stub("omarchy-dns", output("DHCP"))
    stub("nmcli", 'case "$3" in DEVICE*) echo "en0:ethernet:connected";; TYPE*) echo vpn:Work;; *) echo 192.0.2.1;; esac')
    stub("pacman", output("editor\nterminal"))
    stub("omarchy-plugin-list", output([{"id":"test.plugin","enabled":True}]))
    stub("lsblk", output({"blockdevices":[{"type":"disk","name":"sda","size":"50G","children":[
        {"name":"sda1","type":"part","size":"10G","fstype":"ext4","mountpoint":"/"}]}]}))
    for key in ("browser", "agent", "editor", "terminal", "dictation"):
        stub("omarchy-default-"+key, output({"editor":"subl","browser":"zen"}.get(key,"")))
    for name in ("foot","subl","omarchy-toggle-screensaver","omarchy-toggle-crash-capture"):
        stub(name,"exit 1")
    stub("xdg-mime", output("test.desktop"))
    stub("omarchy-battery-limit", output("on"))
    stub("omarchy-theme-list", output("test-case"))
    stub("omarchy-font-current", output("Font A"))
    stub("omarchy-font-list", output("Font A\nFont B"))
    stub("systemctl", output([{"unit":"personal.service","sub":"running","active":"active"},
                              {"unit":"example.service","sub":"exited","active":"inactive"}]))
    personal = home/".config/systemd/user"
    personal.mkdir(parents=True)
    (personal/"personal.service").touch()
    (personal/"example.service").symlink_to(personal/"personal.service")
    theme = home/".config/omarchy/themes/test-case"
    theme.mkdir(parents=True)
    (theme/"colors.toml").write_text('background="#002233"\nforeground="#fefefe"\naccent="#001122"')
    for key,value in (("resolution","1920x1080"),("scaling","1"),("rotate","0")):
        stub("omarchy-hyprland-monitor-"+key, output(value))
    stub("hyprctl", 'case "$2" in\n' + "\n".join(
        name+") "+output(obj)+";;" for name, obj in {
            "monitors":[{"name":"DP-1","refreshRate":120,"availableModes":["1920x1080@119.99Hz","1920x1080@60Hz"]}],
            "binds":[{"key":"E","modmask":69,"description":"Open 雨"}]*100 + [{"key":"A"}],
            "workspaces":[{"id":i,"monitor":"Mock","windows":2} for i in (2,-1,1)],
            "devices":{"keyboards":[{"name":"KB","active_keymap":"English"}]},
        }.items()) + "\nesac")
    for folder in ("Downloads","Desktop",".config/autostart",".config/omarchy/hooks/theme.d",".config/hypr"):
        base = home/folder
        base.mkdir(parents=True)
        for name in ("a #?%.txt", "Ω.png", "sample.desktop", "example.sample", ".hidden", "autostart.lua"):
            (base/name).write_text("Hello 雨\n" * 520)
        (base/"skip").symlink_to(base/"Ω.png")
    (home/"Desktop"/"Folder").mkdir()
    os.mkfifo(home/"Desktop"/"pipe")
    for i in range(512):
        path = home/"Downloads"/f"photo {i:04d}.jpg"
        path.touch()
        os.utime(path, (2000000000+i//3,)*2)
    return dict(HOME=str(home), PATH=str(bin_dir), LANG="C.UTF-8", XDG_RUNTIME_DIR=str(home),
                DBUS_SYSTEM_BUS_ADDRESS=f"unix:path={home}/no-bus", LC_ALL="C.UTF-8")


def compare(old, new, page, env):
    def run(args):
        return json.loads(subprocess.check_output(args, env=env, timeout=12))
    left, right = run(old), run(new)
    if page == "7":
        for data in (left, right):
            assert "GiB available of" in data["computer"][5]["value"]
            data["computer"].pop()  # Free space can change between calls.
    for data in (left,right):
        if not isinstance(data,dict): continue
        for row in data.get("rows", []):
            row.setdefault("group", "Current settings")
            if "key" in row:
                row.setdefault("choices", [])
    if left != right:
        raise AssertionError(f"Different {page} data, keys {list(left)[:10]} vs {list(right)[:10]}")


def monitor(args, env):
    with subprocess.Popen(args, env=env, stdout=subprocess.PIPE) as proc:
        try:
            first, second = [json.loads(proc.stdout.readline())["rows"] for _ in range(2)]
            cpu = next(row for row in first if row["title"] == "Processor")
            assert cpu.get("level") is None
            cpu = next(row for row in second if row["title"] == "Processor")
            assert 0 <= cpu["level"] <= 1
            assert len([r for r in second if r["group"] == "Throughput" and r["value"].endswith(" MiB/s")]) == 4
            return [(row["group"],row["title"]) for row in second if row["group"] != "Largest processes"]
        finally:
            proc.terminate()
            proc.wait(timeout=3)


def measure(args, env, stream):
    start = time.perf_counter_ns()
    with subprocess.Popen(args, env=env, stdout=subprocess.PIPE) as proc:
        line = proc.stdout.readline()
        elapsed = (time.perf_counter_ns()-start)/1e6
        if stream:
            proc.terminate()
        assert proc.wait(timeout=3) == 0 or stream
    json.loads(line)
    return elapsed


def peak_at_output(args, env):
    # Separately hold the first write so even sub-millisecond programs stay
    # alive for inspection. VmHWM belongs to the exec'd helper, not its parent.
    read, write = os.pipe()
    try:
        size = fcntl.fcntl(write, fcntl.F_GETPIPE_SZ)
        assert os.write(write, bytes(size)) == size
        with subprocess.Popen(args, env=env, stdout=write) as proc:
            try:
                base = Path("/proc")/str(proc.pid)
                deadline = time.monotonic()+3
                while time.monotonic() < deadline and proc.poll() is None:
                    if "pipe_write" in (base/"wchan").read_text():
                        for line in (base/"status").read_text().splitlines():
                            if line.startswith("VmHWM:"):
                                return int(line.split()[1])/1024
                    time.sleep(.0002)
                raise RuntimeError("Cannot observe blocked helper")
            finally:
                proc.terminate()
                proc.wait(timeout=3)
    finally:
        os.close(write)
        os.close(read)


def dock(binary, env):
    home = Path(env["HOME"])
    gio = home/"bin/gio"
    gio.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$HOME/gio.log"\n')
    gio.chmod(0o700)
    log = home/"gio.log"
    def action(*args):
        return json.loads(subprocess.check_output([binary,*args],env=env,timeout=5))
    assert action("open-trash")
    assert log.read_text().splitlines() == ["open","trash:///"]
    (home/"bin/xdg-mime").write_text("#!/bin/sh\necho folio.desktop\n")
    assert action("open-trash")
    trash = home/".local/share/Trash/files"
    assert log.read_text().splitlines() == ["open",str(trash)] and trash.is_dir()
    assert trash.stat().st_mode & 0o777 == 0o700
    data = home/".local/share/applications"
    data.mkdir()
    entry = data/"test.desktop"
    entry.write_text("[Desktop Entry]\nExec=test %F\n")
    sample = home/"Desktop/a #?%.txt"
    assert action("drop","test",sample.as_uri())
    assert log.read_text().splitlines() == ["launch",str(entry),str(sample)]
    log.unlink()
    assert not action("drop","test","https://example.org")
    assert not action("drop","test",sample.as_uri(),"file://other/etc/example")
    assert not action("drop","../test",sample.as_uri())
    entry.write_text("[Desktop Entry]\nExec=test\n")
    assert not action("drop","test",sample.as_uri())
    assert not log.exists()


def changes(binary, env):
    home = Path(env["HOME"])
    command = home/"bin/omarchy-dns"
    marker = home/"dns"
    command.write_text("""#!/bin/sh
if [ "$#" = 0 ]; then
    if [ -f "$HOME/dns" ]; then read -r dns < "$HOME/dns"; echo "$dns"; else echo DHCP; fi
else
    echo "$1" >> "$HOME/attempts"
    if [ "$1" != AliDNS ]; then echo "$1" > "$HOME/dns"; fi
fi
""")

    def change(previous, value, page="network", key="dns"):
        return json.loads(subprocess.check_output(
            [binary,"change",page,key,previous,value],env=env,timeout=5))

    assert "error" in change("DHCP", "anything")
    assert "error" in change("DHCP", "Google", "defaults")
    assert "error" in change("Google", "Cloudflare")
    assert not marker.exists()
    lock = home/".local/state/omarchy/cove/lock"
    with lock.open("a") as stream:
        fcntl.flock(stream,fcntl.LOCK_EX | fcntl.LOCK_NB)
        assert "error" in change("DHCP","Google")
        assert not marker.exists()
    assert change("DHCP","Google")["rows"][0]["value"] == "Google"
    assert marker.read_text().strip() == "Google"
    assert "error" in change("DHCP","Cloudflare")
    assert "error" in change("Google","AliDNS")
    assert (home/"attempts").read_text().splitlines() == ["Google","AliDNS"]
    program = home/"bin/omarchy-default-agent"
    (home/"bin/claude").symlink_to("/usr/bin/true")
    program.write_text("""#!/bin/sh
case "$1" in --installed) exit 1;; --select) echo oops >> "$HOME/attempts";; *) echo pi;; esac
""")
    assert "error" in change("pi","claude","agents","agent")
    assert not (home/"attempts").read_text().endswith("oops\n")
    lock.unlink()
    lock.symlink_to(marker)
    assert "error" in change("Google","DHCP")
    assert marker.read_text().strip() == "Google"


def tabs(binary, env):
    for mode in ("bar","graphs"):
        with subprocess.Popen([binary,"status",mode],env=env,stdout=subprocess.PIPE) as proc:
            try:
                for _ in range(2):
                    sample=json.loads(proc.stdout.readline())
                    assert 0<=sample["cpu"]<=1 and 0<sample["memory"]<=1
                    assert sample["network"]>=0 and (mode=="graphs" or sample["network"]==0)
            finally:
                proc.terminate()
                proc.wait(timeout=3)
    for tab in ("resources","cores","sensors","processes"):
        with subprocess.Popen([binary,"monitor",tab],env=env,stdout=subprocess.PIPE) as proc:
            try:
                rows = json.loads(proc.stdout.readline())["rows"]
                groups = {r["group"] for r in rows}
                assert "Resources" in groups
                assert ("Throughput" in groups) == (tab == "resources")
                assert ("Cores" in groups) == (tab == "cores")
                assert ("Largest processes" in groups) == (tab == "processes")
                if tab != "sensors":
                    assert "Sensors" not in groups
            finally:
                proc.terminate()
                proc.wait(timeout=3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, default=ROOT/"dist/cove-native")
    parser.add_argument("--runs", type=int, default=0)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work:
        env = fixture(Path(work))
        for page in [*DATA,*PAGES,"monitor"]:
            script = "settings_data.py" if page in DATA else "desktop_settings.py"
            options = [page, "DP-1"] if page == "12" else [page]
            old = [sys.executable, "-B", str(ROOT/script), *options]
            new = [str(args.binary.resolve()), *options]
            if page == "monitor":
                assert monitor(old,env) == monitor(new,env)
            else:
                compare(old,new,page,env)
            if args.runs and page in ("7","hardware","monitor","9","downloads","desktop","launchers","network","plugins","agenda"):
                samples = [[],[]]
                for i in range(args.runs):
                    for j in (i%2,1-i%2):
                        samples[j].append(measure([old,new][j],env,page=="monitor"))
                a,b = [(median(group),median(peak_at_output(cmd,env) for _ in range(3)))
                       for group,cmd in zip(samples,[old,new])]
                print(f"{page:12s} {a[0]:6.2f} -> {b[0]:5.2f} ms  {a[0]/b[0]:5.1f}x    {a[1]:5.2f} -> {b[1]:5.2f} MiB", flush=True)
        dock(args.binary.resolve(),env)
        tabs(args.binary.resolve(),env)
        changes(args.binary.resolve(),env)
        print(f"Verified {len(DATA)+len(PAGES)+1} reads, four monitor tabs, two Dock actions and checked edits")


if __name__ == "__main__":
    signal.alarm(120)
    main()
