"""Read-only, on-demand data sources for Cove's native settings."""
from pathlib import Path
import hashlib
import json
import os
import platform
import shutil
import subprocess
import sys
import tempfile

HOME = Path.home()
CONFIG = HOME / ".config/omarchy"
CURRENT = HOME / ".local/state/omarchy/current"
ROOT = Path(__file__).resolve().parent
WALLS = ["gold", "lake", "coast", "arc-light", "arc-dark"]
MOVIES = {'.mp4', '.webm', '.mkv', '.mov', '.avi', '.m4v'}
PICTURES = {'.png', '.webp', '.jpg', '.jpeg', '.bmp', '.gif'}

def read(*cmd, raw=False, default=None):
    try:
        data = subprocess.run(cmd, check=True, capture_output=True, timeout=9, text=True).stdout.strip()
        return data if raw else json.loads(data)
    except (ValueError, OSError, subprocess.SubprocessError):
        return default

def launchers():
    # Resolve role aliases once at shell startup. A missing helper must never
    # turn every browser or terminal into a single application.
    browser = read("omarchy-cmd-default-browser", raw=True, default="")
    terminal = read("xdg-terminal-exec", "--print-id", raw=True, default="").split(":")[0]
    return {role: entry.removesuffix(".desktop") for role, entry in
            (("omarchy-browser", browser), ("omarchy-terminal", terminal))
            if entry.endswith(".desktop") and "/" not in entry and "\n" not in entry}

def trash_target():
    # Folio 0.8.7 selects its native Trash view by local directory. Passing
    # the virtual URI instead opens Home, even when Trash is empty.
    def handler(mime):
        return read("xdg-mime", "query", "default", mime, raw=True, default="")
    if (handler("x-scheme-handler/trash") or handler("inode/directory")) != "folio.desktop":
        return "trash:///"
    data = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
    if not data.is_absolute():
        data = HOME / ".local/share"
    root = data / "Trash"
    root.mkdir(mode=0o700, parents=True, exist_ok=True)
    files = root / "files"
    files.mkdir(mode=0o700, exist_ok=True)
    return str(files)


def downloads():
    from heapq import nlargest
    folder=Path(read("xdg-user-dir","DOWNLOAD",raw=True,default=""))
    if not folder.is_absolute() or folder==HOME:
        folder=HOME/"Downloads"
    def entries():
        if not folder.is_dir(): return
        for path in folder.iterdir():
            if path.name.startswith(".") or path.is_symlink(): continue
            try:
                if path.is_file() or path.is_dir():
                    yield (path.stat().st_mtime_ns,path)
            except OSError:
                continue
    return dict(folder=str(folder) if folder.is_dir() else "",
                files=[dict(name=p.name,path=str(p),folder=p.is_dir()) for _,p in nlargest(24,entries())])


def current_wall():
    link = CURRENT / "background"
    selected = read("omarchy-shell","shell","selectedBackground",raw=True)
    if selected and selected.startswith("/") and Path(selected).is_file():
        link = Path(selected)
    return link.resolve() if link.is_file() else None

def image_info(path, color=False):
    # Read dimensions from headers. Only decode the selected still for glass.
    try:
        from PIL import Image
    except ImportError:
        return None
    try:
        with Image.open(path) as image:
            if color:
                image.draft("RGB",(32,32))
                image.thumbnail((32,32))
                return "#%02x%02x%02x" % image.convert("RGB").resize((1,1)).getpixel((0,0))
            return image.width>=3840 and image.height>=2160
    except (OSError, ValueError, SyntaxError, Image.DecompressionBombError):
        return None


def poster_path(path, stat):
    token = hashlib.sha256(f"{path}:{stat.st_mtime_ns}".encode()).hexdigest()
    return HOME / ".cache/omarchy/cove/posters" / (token+".jpg")


def catalog(current, dimensions=False):
    cache = HOME / ".cache/omarchy/cove/dimensions.json"
    old, fresh = {}, {}
    if dimensions:
        try:
            old = json.loads(cache.read_bytes())
            if not isinstance(old, dict): old = {}
        except (OSError, ValueError):
            pass
    seen = set()
    rows = []
    def add(f, group, preset=None):
        if not f or f.suffix.lower() not in PICTURES | MOVIES or not f.is_file(): return
        f = f.resolve()
        stat = f.stat()
        key = (stat.st_ino,stat.st_dev)
        if key in seen: return
        seen.add(key)
        video = f.suffix.lower() in MOVIES
        thumb = ""
        if video:
            thumb = poster_path(f,stat)
        uhd = False
        if dimensions and not video:
            token = f"{stat.st_dev}:{stat.st_ino}:{stat.st_mtime_ns}:{stat.st_size}"
            uhd = old.get(token)
            if type(uhd) is not bool:
                uhd = image_info(f)
            if uhd is not None: fresh[token] = uhd
        rows.append(dict(name=f.stem.replace('_',' ').replace('-',' ').strip(),group=group,
                         uhd=bool(uhd),preset=preset,path=str(f),url=(thumb if video else f).as_uri(),video=video,cached=video and thumb.is_file(),active=f==current))
    for index,name in enumerate(WALLS): add(ROOT/"assets"/(name+".png"), "Cove", index)
    for image in sorted((ROOT/"assets/originals").glob("*.png")):
        add(image,"Cove Originals")
    for image in sorted((ROOT/"assets/california").glob("*.jpg")):
        add(image,"California")
    backgrounds = CONFIG/"backgrounds"
    for folder in [backgrounds]:
        for f in sorted(folder.rglob("*")): add(f,"My Wallpapers")
    for base in (CONFIG/"themes",Path("/usr/share/omarchy/themes")):
        for folder in sorted(base.glob("*/backgrounds")):
            for f in sorted(folder.rglob("*")):
                if f.parent.name == "intros" and f.suffix.lower() in MOVIES: continue
                if folder.parent.name in ("cove-light","cove-dark") and f.stem in WALLS and f.suffix == ".png" and f.is_file():
                    original=ROOT/"assets"/f.name
                    if f.resolve()!=current and f.stat().st_size==original.stat().st_size: continue
                add(f,folder.parent.name.replace("-"," ").title() + ((" · "+f.parent.name.title()) if f.parent!=folder else ""))
    if current and not any(r["active"] for r in rows):
        for r in rows:
            if Path(r["path"]).samefile(current):
                r["active"]=True
                break
        else: add(current,"Current")
    if dimensions and old != fresh:
        try:
            cache.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=cache.parent, delete=False) as tmp:
                tmp.write(json.dumps(fresh).encode())
            os.replace(tmp.name, cache)
        except OSError:
            pass  # Read-only homes still get the full library.
    return rows

def posters(paths):
    if not isinstance(paths,list) or len(paths)>12: raise ValueError("Invalid page")
    # Only skip existing thumbnails. Every decode still requires catalog membership.
    pending = set()
    for raw in paths:
        path = Path(raw)
        if not path.is_absolute() or path.suffix.lower() not in MOVIES: continue
        try:
            if not poster_path(path,path.stat()).is_file(): pending.add(raw)
        except OSError:
            continue
    if not pending: return True
    for row in catalog(current_wall()):
        if not row['video'] or row['path'] not in pending: continue
        from urllib.parse import urlparse,unquote
        dest=Path(unquote(urlparse(row['url']).path))
        if dest.exists(): continue
        dest.parent.mkdir(parents=True,exist_ok=True)
        with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
            out=Path(tmp)/"poster.jpg"
            read("ffmpegthumbnailer","-i",row['path'],"-s","480","-t","10%","-o",str(out),raw=True)
            if out.is_file(): out.replace(dest)
    return True

def system():
    disk=shutil.disk_usage(HOME)
    cpu=next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),platform.machine())
    mem=int(Path('/proc/meminfo').read_text().splitlines()[0].split()[1])
    return [{"name":a,"value":b} for a,b in (
        ("Computer",platform.node()),("Operating system",platform.freedesktop_os_release().get("PRETTY_NAME","Linux")),
        ("Kernel",platform.release()),("Processor",cpu),("Memory",f"{mem/1048576:.1f} GiB"),
        ("Storage",f"{disk.free/2**30:.1f} GiB available of {disk.total/2**30:.1f} GiB"))]

def page(section,monitor=""):
    if section==7: return {"computer":system()}
    if section==9:
        shortcuts=[]
        for b in read("hyprctl","-j","binds",default=[]) or []:
            if not isinstance(b,dict) or not b.get("description") or not b.get("key"): continue
            keys=[v for n,v in [(64,"Super"),(8,"Alt"),(4,"Ctrl"),(1,"Shift")] if b.get("modmask",0)&n]
            shortcuts.append(dict(name=b["description"],value=" + ".join(keys+[b["key"]])))
        return {"shortcuts":shortcuts}
    if section==29:
        return {"wired":read("omarchy-network-ethernet","status","--json",default={}).get("interfaces",[])}
    if section==10:
        wifi=read("omarchy-network-wifi","status","--json",default={})
        return {**wifi,"networks":read("omarchy-network-wifi","list","--json",default=[]) if wifi.get("radio")=="on" else []}
    if section==12:
        return {**read("omarchy-shell","nightlight","status",default={}),
                "monitor":monitor,"brightness":read("omarchy-brightness-display","--monitor",monitor,raw=True,default="") if monitor else ""}
    if section==15:
        profiles=read("omarchy-powerprofiles-list","--active-state",raw=True,default="")
        return {"profiles":[line.split()[0] for line in profiles.splitlines() if line.strip()],
                "profile":next((line.split()[0] for line in profiles.splitlines() if line.endswith("\t1")),""),
                "stayAwake":(HOME/".local/state/omarchy/indicators/stay-awake").exists()}
    return {}

def desktop_files():
    from mimetypes import guess_type
    folder=Path(read("xdg-user-dir","DESKTOP",raw=True,default=""))
    if not folder.is_absolute() or folder==HOME: folder=HOME/"Desktop"
    files=[]
    if folder.is_dir():
        for path in sorted(folder.iterdir(),key=lambda p:p.name.lower()):
            if path.name.startswith(".") or path.is_symlink(): continue
            try:
                if not (path.is_dir() or path.is_file()): continue
                mime=guess_type(path.name)[0] or "application/octet-stream"
                group="Folders" if path.is_dir() else {"image":"Images","video":"Videos","audio":"Audio"}.get(mime.split("/")[0],"Documents")
                image=group=="Images" and path.suffix.lower() in PICTURES
                detail=f"{group}   ·   {path.stat().st_size:,} bytes"
                if group=="Documents" and mime.startswith("text/"):
                    with path.open("rb") as f: detail+="\n\n"+f.read(2400).decode(errors="replace")
                files.append(dict(name=path.name,url=path.as_uri(),image=image,detail=detail,group=group,
                                  icon="folder" if group=="Folders" else mime.replace("/","-")))
                if len(files)>=128: break
            except OSError: continue
    return dict(folder=folder.as_uri() if folder.is_dir() else "",files=files)

def agenda():
    import datetime as dt
    now=dt.datetime.now()
    rows=[]
    reminders=read("omarchy-reminder","show","--json",default={})
    for row in reminders.get("reminders",[]) if isinstance(reminders,dict) else []:
        if isinstance(row.get("at"),int):
            rows.append((dt.datetime.fromtimestamp(row["at"]),str(row.get("label","Reminder"))))
    # Local, non-recurring VEVENTs. Never open calendar URLs or attachments.
    from zoneinfo import ZoneInfo
    import re
    for path in sorted((CONFIG/"cove"/"calendars").glob("*.ics"))[:24]:
        try:
            if not path.is_file() or path.stat().st_size>2097152: continue
            data=re.sub(r"\n[ \t]","",path.read_text(errors="replace"))
        except OSError: continue
        for event in data.split("BEGIN:VEVENT")[1:]:
            event=event.partition("END:VEVENT")[0]
            if "STATUS:CANCELLED" in event: continue
            start=re.search(r"^DTSTART([^:]*):([0-9TZ]+)$",event,re.M)
            title=re.search(r"^SUMMARY[^:]*:(.*)$",event,re.M)
            if not start or not title: continue
            try:
                when=dt.datetime.fromisoformat(start[2])
                zone=re.search("TZID=([^;]+)",start[1])
                if zone: when=when.replace(tzinfo=ZoneInfo(zone[1]))
                if when.tzinfo: when=when.astimezone().replace(tzinfo=None)
            except (ValueError, KeyError): continue
            if when>=now or (len(start[2])==8 and when.date()==now.date()):
                rows.append((when,title[1][:120]))
    return [dict(time=at.strftime("%H:%M" if at.date()==now.date() else "%a %d %H:%M"),label=label)
            for at,label in sorted(rows)[:12]]

def launch_files(app, urls):
    from urllib.parse import urlparse, unquote
    import re
    if not re.fullmatch(r"[a-zA-Z0-9._+-]{1,200}", app) or not 1<=len(urls)<=32: return False
    files=[]
    for url in urls:
        uri=urlparse(url)
        path=Path(unquote(uri.path))
        if uri.scheme!="file" or uri.netloc or not path.is_absolute() or not path.exists(): return False
        files.append(str(path))
    roots=[os.environ.get("XDG_DATA_HOME",str(HOME/".local/share"))]+os.environ.get("XDG_DATA_DIRS","/usr/local/share:/usr/share").split(":")
    for root in roots:
        entry=Path(root)/"applications"/(app+".desktop")
        if not entry.is_absolute() or not entry.is_file(): continue
        section=entry.read_text().split("[Desktop Entry]",1)[-1].split("\n[",1)[0]
        if not re.search(r"^Exec=.*%[fFuU]",section,re.M): return False
        return subprocess.run(["gio","launch",str(entry),*files]).returncode==0
    return False

if __name__=="__main__":
    if sys.argv[1]=="open-trash":
        os.execlp("gio", "gio", "open", trash_target())
    elif sys.argv[1]=="posters": result=posters(json.loads(sys.argv[2]))
    elif sys.argv[1]=="drop": result=launch_files(sys.argv[2],sys.argv[3:])
    elif sys.argv[1]=="desktop": result=desktop_files()
    elif sys.argv[1]=="agenda": result=agenda()
    elif sys.argv[1]=="downloads": result=downloads()
    elif sys.argv[1]=="launchers": result=launchers()
    elif sys.argv[1]=="wallpapers": result=catalog(current_wall(),True)
    else: result=page(int(sys.argv[1]),sys.argv[2] if len(sys.argv)>2 else "")
    print(json.dumps(result))
