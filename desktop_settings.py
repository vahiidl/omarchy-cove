"""Read the installed desktop on demand. Only explicit, checked choices write."""
import fcntl
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
import time

import font_health

HOME = Path.home()
CONFIG = HOME / ".config"
STATE = HOME / ".local/state/omarchy"
MENU = Path("/usr/share/omarchy/default/omarchy/omarchy-menu.jsonc")
SYS = Path("/sys")
PROC = Path("/proc")
DEFAULTS = {
    "browser": ("Browser", "chromium chrome brave brave-origin edge firefox zen ladybird"),
    "terminal": ("Terminal", "alacritty foot ghostty kitty"),
    "editor": ("Text editor", "plain nvim code cursor zed sublime_text helix vim emacs"),
    "dictation": ("Dictation", ""),
    "agent": ("Coding agent", "pi omp opencode ori claude codex grok openclaw agy hermes copilot crush cursor-agent muse kimi qwen dsh mcode freebuff kilo devin amp"),
}
FLAGS = {
    "screensaver": ("Screen saver", "screensaver-off", True),
    "suspend": ("Allow suspend", "suspend-off", True),
    "crash-capture": ("Capture crashes", "crash-capture-off", True),
    "theme-sync": ("Sync Herdr theme", "herdr-theme-sync", False),
}
ROUTES = {
    "defaults": ["setup.default","setup.default.dictation"], "region": ["setup.region"],
    "spaces": ["appearance.workspace-layout"], "capture": ["trigger.capture","trigger.capture.screenrecord","trigger.share"],
    "hardware": ["trigger.hardware","trigger.tests"], "drivers": ["update.hardware","update.kernel","trigger.hardware"],
    "network": ["setup.network","setup.network.dns","trigger.tests"],
    "idle": ["trigger.toggle","appearance.branding.screensaver"],
    "agents": ["install.ai","install.ai.desktop","install.ai.cli"],
    "software": ["install","remove","update"], "system": ["update","update.channel","update.kernel","update.process","system.snapshots"],
    "tweaks": ["trigger.toggle","trigger.hardware","trigger.hardware.touchpad-haptics","setup.config"],
    "security": ["setup.security"], "accounts": ["setup","setup.security"],
    "services": ["install.service"], "outputs": ["trigger.hardware"],
    "style": ["appearance","appearance.branding","install.style"], "bindings": ["setup.keyboard","setup.config"],
    "plugins": ["setup.plugin"], "disks": ["system.snapshots","trigger.tests"]
}
EDITORS = {
    "startup": ("Login applications","hypr/autostart.lua"),
    "bindings": ("Key bindings","hypr/bindings.lua"),
    "keyboard": ("Input configuration","hypr/input.lua"),
    "outputs": ("Monitor layout","hypr/monitors.lua"),
    "tweaks": ("Window rules","hypr/looknfeel.lua"),
    "environment": ("Environment","hypr/envs.lua"),
}
MIMES = {"PDF documents":"application/pdf","Pictures":"image/png","Videos":"video/mp4","Music":"audio/mpeg","Folders":"inode/directory"}


def read(path):
    try:
        return path.read_text(errors="replace").strip()
    except OSError:
        return ""


def query(*args, failure=""):
    try:
        return subprocess.run(args,capture_output=True,text=True,timeout=4,check=True).stdout.strip()
    except (OSError,ValueError,subprocess.SubprocessError):
        return failure


def parsed(*args):
    try:
        return json.loads(query(*args))
    except ValueError:
        return []


def catalog():
    # Keep labels and submenu IDs only. Never load shell expressions or invoke
    # a leaf route, which would execute the menu action immediately.
    items = {}
    for line in read(MENU).splitlines():
        try:
            row = json.loads("{"+line.strip().rstrip(",")+"}")
        except ValueError:
            continue
        for key,value in row.items():
            if isinstance(value,dict) and re.fullmatch(r"[a-z0-9.-]+",key):
                items[key] = (str(value.get("label",key)),not any(k in value for k in ("action","target")))
    result = {}
    for key,(title,group) in items.items():
        if not group or key.split(".")[0] not in {"appearance","trigger","setup","install","remove","update","system"}: continue
        children = [v[0] for k,v in items.items() if k.rpartition(".")[0]==key]
        parent = items.get(key.rpartition(".")[0],("",))[0]
        result[key] = {"title":title,"route":key,"group":parent,"value":" · ".join(children) or "Choose in Omarchy"}
    return result


def option(title,key,value,choices):
    choices=list(dict.fromkeys([value,*choices])) if value else []
    return dict(title=title,key=key,value=value or "Unavailable",choices=choices)


def mime_apps(types):
    """Scan each desktop registry once per refresh, including user handlers."""
    apps={mime:set() for mime in types}
    if not apps: return apps
    for base in (HOME/".local/share/applications",Path("/usr/local/share/applications"),Path("/usr/share/applications")):
        for line in read(base/"mimeinfo.cache").splitlines():
            mime,_,names=line.partition("=")
            if mime in apps:
                apps[mime].update(x for x in names.split(";") if re.fullmatch(r"[\w.+-]+\.desktop",x) and (base/x).is_file())
    return apps


def controls(page,requested=None,*,user_units=None):
    # Preflight reads only the target. A full, fresh read follows the write.
    rows=[]
    for key,(title,values) in DEFAULTS.items():
        if page!=("agents" if key=="agent" else "defaults"): continue
        if requested is not None and requested!=key: continue
        value=query("omarchy-default-"+key,failure=None)
        if key=="editor": value={"subl":"sublime_text","zeditor":"zed"}.get(value,value)
        # A successful empty result is a supported first-time choice. A failed
        # read stays unavailable and must never be treated as an unset value.
        if value=="": value="Not set"
        binaries={"chrome":"google-chrome-stable","edge":"microsoft-edge-stable","zen":"zen-browser",
                  "sublime_text":"subl","zed":"zeditor"}
        choices=[name for name in values.split() if shutil.which(binaries.get(name,name))]
        rows.append(option(title,key,value,choices))
    if page=="defaults":
        apps=mime_apps(m for m in MIMES.values() if requested is None or requested==m)
        for label,mime in MIMES.items():
            if mime not in apps: continue
            value=query("xdg-mime","query","default",mime,failure=None)
            rows.append(option(label,mime,"Not set" if value=="" else value,sorted(apps[mime])))
    if page=="style":
        for key,title in [("font","Monospace font"),("icons","Application icons")]:
            if requested is not None and requested!=key: continue
            choices=[s for s in query("omarchy-"+key+"-list").splitlines() if s and not s.startswith("-")]
            rows.append(option(title,key,query("omarchy-"+key+"-current"),choices))
    if page in ("tweaks","idle"):
        for key,(label,name,invert) in FLAGS.items():
            if requested is not None and requested!=key: continue
            if (page=="idle") != (key in ("screensaver","suspend")): continue
            if shutil.which("omarchy-toggle-"+key):
                state=(STATE/"toggles"/name).is_file() != invert
                rows.append(option(label,key,"On" if state else "Off",["On","Off"]))
        if page=="idle" and requested in (None,"limit"):
            state=query("omarchy-battery-limit","status")
            if state in ("on","off"): rows.append(option("Battery charge limit","limit",state,["on","off"]))
    if page=="services":
        if user_units is None: user_units=services("--user")
        for unit in user_units:
            name=unit["unit"]
            if requested is not None and requested!="service:"+name: continue
            state=unit["active"]
            if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_.@-]*\.service",name): continue
            # Only user-owned units in the personal directory get start/stop controls.
            path=CONFIG/"systemd/user"/name
            if not path.is_symlink() and path.is_file() and state in ("active","inactive"):
                rows.append({**option(name,"service:"+name,state,["active","inactive"]),"group":"Personal services"})
    if page=="network":
        rows.append(option("DNS provider","dns",query("omarchy-dns"),["DHCP","Cloudflare","Google","AliDNS"]))
    if page=="outputs":
        for item in parsed("hyprctl","-j","monitors"):
            name=item.get("name","")
            if not re.fullmatch(r"[\w.-]+",name) or name.startswith("-"): continue
            modes=[m.removesuffix("Hz") for m in item.get("availableModes",[]) if re.fullmatch(r"\d+x\d+@[\d.]+Hz",m)]
            for kind,title,choices in [("resolution","Resolution",modes),("rotate","Rotation",["0","90","180","270"]),("scaling","Scale",["1","1.25","1.5","1.6","2","3","4"])]:
                if requested is not None and requested!=kind+":"+name: continue
                value=query("omarchy-hyprland-monitor-"+kind,"--monitor",name)
                if kind=="resolution" and value and item.get("refreshRate"):
                    value=next((mode for mode in choices if mode.startswith(value+"@") and
                                abs(float(mode.split("@")[1])-item["refreshRate"])<.1),value)
                rows.append(option(name+" · "+title,kind+":"+name,value,choices))
    return rows


def services(*flags):
    return parsed("systemctl",*flags,"list-units","--type=service","--all","--output=json")


def apply(page,key,previous,value):
    folder=STATE/"cove"
    folder.mkdir(mode=0o700,parents=True,exist_ok=True)
    with (folder/"lock").open("a") as lock:
        fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        current=next((r for r in controls(page,key) if r["key"]==key),None)
        if not current or previous!=current["value"]: raise ValueError("This value has changed. Refresh and review it.")
        if value not in current["choices"] or value==previous: raise ValueError("Choose an available value.")
        if key=="agent":
            # PATH may contain account wrappers. Omarchy's --select can launch
            # an installer unless its own installation check succeeds first.
            if query("omarchy-default-agent","--installed",value,failure=None) is None:
                raise ValueError("This agent is not installed. Check the selection in Omarchy.")
            args=["omarchy-default-agent","--select",value]
        elif key in DEFAULTS: args=["omarchy-default-"+key,value]
        elif key in FLAGS: args=["omarchy-toggle-"+key]
        elif key in MIMES.values(): args=["xdg-mime","default",value,key]
        elif key.startswith("service:"): args=["systemctl","--user","start" if value=="active" else "stop",key[8:]]
        elif key=="dns": args=["omarchy-dns",value]
        elif key=="limit": args=["omarchy-battery-limit",value]
        elif key in ("font","icons"): args=["omarchy-"+key+"-set",value]
        elif page=="outputs":
            kind,name=key.split(":",1)
            args=["omarchy-hyprland-monitor-"+kind,"--monitor",name,value]
        else: raise ValueError("Unsupported choice.")
        subprocess.run(args,check=True,timeout=25,capture_output=True,stdin=subprocess.DEVNULL)
        checked=controls(page)
        actual=next((r["value"] for r in checked if r["key"]==key),None)
        if actual!=value: raise ValueError("The desktop reported a different value. Refresh to check it.")
        return checked


def metrics():
    cpu={}
    for line in read(PROC/"stat").splitlines():
        if not line.startswith("cpu"): continue
        name,*values=line.split()
        ticks=list(map(int,values[:8]))
        cpu[name]=(sum(ticks),ticks[3]+ticks[4])
    net=[list(map(int,line.split(":")[1].split())) for line in read(PROC/"net/dev").splitlines() if ":" in line and not line.strip().startswith("lo:")]
    disk=[line.split() for line in read(PROC/"diskstats").splitlines() if len(line.split())>=10]
    devices=[d for d in disk if (SYS/"block"/d[2]).exists() and not d[2].startswith(("loop","dm-","ram"))]
    return (time.monotonic(),cpu,[sum(n[i] for n in net) for i in (0,8)]+[sum(int(d[i]) for d in devices)*512 for i in (5,9)])


def monitor(prev,now,detail):
    rows=[]
    def add(title,value,group="Resources",**kwargs): rows.append(dict(title=title,value=value,group=group,**kwargs))
    mem={line.split(":")[0]:int(line.split()[1]) for line in read(PROC/"meminfo").splitlines() if ":" in line}
    total=mem.get("MemTotal",0)
    if total:
        used=total-mem["MemAvailable"]
        add("Memory",f"{used/1048576:.1f} of {total/1048576:.1f} GiB",level=used/total)
    for name,(ticks,idle) in now[1].items():
        if name!="cpu" and not detail: continue
        older=prev[1].get(name,(ticks,idle)) if prev else (ticks,idle)
        delta=ticks-older[0]
        load=max(0,min(1,1-(idle-older[1])/delta)) if delta else None
        add("Processor" if name=="cpu" else "Core "+name[3:],f"{load:.0%}" if load is not None else "Sampling…",
            "Resources" if name=="cpu" else "Cores",level=load)
    for i,label in enumerate(["Download","Upload","Disk read","Disk write"]):
        rate=max(0,now[2][i]-prev[2][i])/max(.01,now[0]-prev[0])/1048576 if prev else None
        add(label,f"{rate:.2f} MiB/s" if rate is not None else "Sampling…","Throughput")
    for path in sorted((SYS/"class/hwmon").glob("*/temp*_input"))[:32]:
        raw=read(path)
        if raw.lstrip("-").isdigit() and -30000<int(raw)<180000:
            label=read(path.with_name(path.name.replace("_input","_label"))) or read(path.parent/"name")
            add(label,f"{int(raw)/1000:.1f} °C","Sensors")
    if detail:
        for line in query("ps","-u",str(os.getuid()),"-o","rss=,comm=","--sort=-rss").splitlines()[:10]:
            rss,name=line.strip().split(None,1)
            add(name,f"{int(rss)/1024:.1f} MiB","Largest processes")
    return rows


def recent_upgrades(path):
    # A long-lived pacman log can be many megabytes. Only inspect recent lines.
    try:
        with path.open("rb") as stream:
            end=stream.seek(0,os.SEEK_END)
            stream.seek(max(0,end-128*1024))
            lines=stream.read(128*1024).decode(errors="replace").splitlines()
    except OSError:
        return []
    return [line for line in reversed(lines[-200:]) if " upgraded omarchy (" in line]


def snapshot(page,checked=None,*,include_routes=True):
    user_units=services("--user") if page=="services" else None
    rows=controls(page,user_units=user_units) if checked is None else list(checked)
    def add(title,value,group="Current settings",**attrs):
        rows.append(dict(title=title,value=str(value or "Unavailable")[:400],group=group,**attrs))
    if page in ("home","system"):
        add("Omarchy",query("omarchy","version"))
        add("Kernel",platform.release())
        add("Release channel",query("omarchy-channel-current"))
        add("Theme",query("omarchy-theme-current"))
        if page=="system":
            for key in ("XDG_SESSION_TYPE","XDG_CURRENT_DESKTOP","LANG","SHELL"):
                add(key,os.environ.get(key),"Environment")
            for line in recent_upgrades(Path("/var/log/pacman.log")):
                add(line[1:11],line.split(" upgraded ")[-1],"Omarchy update history")
    if page=="health":
        add("User font index",font_health.inspect(Path(os.environ.get("XDG_CACHE_HOME") or HOME/".cache")/"fontconfig")["status"])
        errors=query("hyprctl","-j","configerrors")
        add("Hyprland",("Review errors" if any(json.loads(errors)) else "No errors") if errors else "")
        add("Home storage",f"{shutil.disk_usage(HOME).free/2**30:.1f} GiB free")
        for title,flags in (("System",[]),("User",["--user"])):
            failed=parsed("systemctl",*flags,"list-units","--failed","--output=json")
            add(title+" units",", ".join(x["unit"] for x in failed) or ("No failures" if query("systemctl",*flags,"is-system-running")=="running" else "Unavailable"))
    if page=="region":
        add("Language",query("omarchy-language"))
        add("Locale",os.environ.get("LANG"))
        add("Time zone",query("timedatectl","show","-p","Timezone","--value"))
        add("Region",query("omarchy-region"))
        add("Date format",time.strftime("%x"))
    if page=="spaces":
        for w in sorted(parsed("hyprctl","-j","workspaces"),key=lambda w:w["id"]):
            if w["id"]>0: add("Desktop "+str(w["id"]),f"{w['monitor']} · {w['windows']} windows")
    if page=="capture":
        for path in sorted((SYS/"class/video4linux").glob("video*/name")): add(path.parent.name,read(path),"Video devices")
        for path in ("Pictures","Videos"):
            add(path,query("xdg-user-dir",path.upper()).replace(str(HOME),"~"))
    if page=="hardware":
        for key,label in (("sys_vendor","Manufacturer"),("product_name","Model"),("board_name","Motherboard"),("bios_vendor","Firmware vendor"),("bios_version","Firmware")):
            value=read(SYS/"class/dmi/id"/key)
            if value: add(label,value)
        add("CPU",next((s.partition(":")[2].strip() for s in read(PROC/"cpuinfo").splitlines() if s.startswith("model name")),platform.machine()))
        add("Logical processors",str(os.cpu_count()))
        add("Architecture",platform.machine())
    if page=="drivers":
        add("Kernel",platform.release())
        for dev in sorted((SYS/"bus/pci/devices").glob("*")):
            driver=dev/"driver"
            label={"0x03":"Graphics","0x02":"Network","0x04":"Audio","0x01":"Storage","0x0c":"Bus"}.get(read(dev/"class")[:4])
            if label and driver.is_symlink(): add(label+" · "+dev.name,driver.resolve().name,"Loaded drivers")
    if page=="disks":
        data=parsed("lsblk","-J","-o","NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,FSUSE%")
        def device(item):
            add(item["name"]," · ".join(str(item[k]) for k in ("size","fstype","mountpoint","fsuse%") if item.get(k)),item["type"].title())
            for child in item.get("children",[]): device(child)
        for disk in data.get("blockdevices",[]) if data else []:
            if disk["type"]!="loop": device(disk)
    if page=="network":
        add("Host name",platform.node())
        for line in query("nmcli","-t","-f","DEVICE,TYPE,STATE","device").splitlines():
            name,_,rest=line.partition(":")
            if name!="lo": add(name,rest.replace(":"," · "),"Interfaces")
        for line in query("nmcli","-g","IP4.DNS","device","show").splitlines():
            if line: add("DNS",line,"Name servers")
        for line in query("nmcli","-t","-f","TYPE,NAME","connection","show").splitlines():
            kind,_,name=line.partition(":")
            if kind in ("vpn","wireguard"): add(kind,name,"VPN profiles")
    if page=="agents":
        for client,config in (("Claude",".claude.json"),("Codex",".codex/config.toml"),("OpenCode",".config/opencode/opencode.json"),("Cursor",".cursor/mcp.json")):
            add(client,"Configuration present" if (HOME/config).is_file() else "No configuration found","Agent configuration")
    if page in ("startup","hooks"):
        folder=CONFIG/("autostart" if page=="startup" else "omarchy/hooks")
        for f in sorted(folder.glob("*")):
            if f.is_file() and not f.is_symlink(): add(f.name,"Desktop entry" if page=="startup" else "Configured","Files",edit=str(f))
            elif page=="hooks" and f.is_dir() and f.name.endswith(".d") and not f.is_symlink():
                for hook in sorted(f.glob("*")):
                    if hook.is_file() and not hook.is_symlink(): add(hook.name,"Sample" if hook.name.endswith(".sample") else "Configured",f.name,edit=str(hook))
        if folder.is_dir(): add("Show in Files","~/.config/"+str(folder.relative_to(CONFIG)),target=str(folder))
    if page=="software":
        for name,args in [("Installed",["-Qq"]),("Explicit installs",["-Qeq"]),("Foreign packages",["-Qmq"])]:
            packages=query("pacman",*args)
            add(name,str(len(packages.splitlines())) if packages else "")
    if page=="accounts":
        add("Current account",query("id","-un"))
        add("Groups",query("id","-Gn"))
        for row in read(Path("/etc/passwd")).splitlines():
            name,_,uid,*fields=row.split(":")
            if uid.isdigit() and 1000<=int(uid)<60000: add(name,fields[-1],"Local accounts")
    if page=="security":
        for service in ("sshd","firewalld","ufw","fprintd"):
            add(service,query("systemctl","show",service,"--property=ActiveState","--value"),"Services")
        add("Kernel lockdown",read(SYS/"kernel/security/lockdown"))
        add("Session",os.environ.get("XDG_SESSION_TYPE"))
    if page=="services":
        editable={r["key"] for r in rows}
        for label,units in (("User",user_units),("System",services())):
            for s in units:
                if label=="User" and "service:"+s["unit"] in editable: continue
                add(s["unit"].removesuffix(".service"),s["sub"],label+" services")
    if page=="plugins":
        for item in parsed("omarchy-plugin-list","--json"):
            add(item["id"],"Enabled" if item.get("enabled") else "Disabled","Installed plugins")
    if page=="style":
        add("Theme",query("omarchy-theme-current"))
        for name in query("omarchy-theme-list","--folders").splitlines():
            if not re.fullmatch(r"[a-z0-9._-]+",name) or name in (".",".."): continue
            for base in (CONFIG/"omarchy/themes",Path("/usr/share/omarchy/themes")):
                palette=read(base/name/"colors.toml")
                if palette:
                    colors=dict(re.findall(r'^(background|foreground|accent)\s*=\s*"?(#[\da-fA-F]{6})',palette,re.M))
                    if len(colors)==3: add(name.replace("-"," ").title(),"Preview","Theme palettes",colors=colors)
                    break
    if page=="bindings":
        devices=parsed("hyprctl","-j","devices")
        for d in devices.get("keyboards",[]) if devices else []: add(d["name"],d.get("active_keymap"),"Keyboard layouts")
    for key in {"bindings":["bindings","keyboard"],"system":["environment"]}.get(page,[page]):
        if key in EDITORS:
            label,path=EDITORS[key]
            if (CONFIG/path).is_file(): add(label,"~/.config/"+path,"Open in editor",edit=str(CONFIG/path))
    if page=="directory" or (include_routes and page in ROUTES):
        index=catalog()
        for key in ROUTES.get(page,index):
            if key in index:
                row=index[key]
                row["group"]="Omarchy"+("  ·  "+row["group"] if row["group"] else "")
                rows.append(row)
    return rows


def main(args):
    page,*change=args
    checked=apply(page,*change) if change else None
    static=snapshot(page,checked,include_routes=False)
    prev=None
    warmup=True
    while True:
        rows=static
        if page in ("monitor","home"):
            now=metrics()
            rows=static+monitor(prev,now,page=="monitor")
            prev=now
        print(json.dumps({"page":page,"rows":rows}),flush=True)
        if not prev: break
        time.sleep(.28 if warmup else 2)
        warmup=False


if __name__=="__main__":
    try:
        main(sys.argv[1:])
    except Exception as exc:
        msg=str(exc) if type(exc) is ValueError else "Could not finish. Check availability and refresh before retrying."
        print(json.dumps({"error":msg[:200]}))
        sys.exit(1)
