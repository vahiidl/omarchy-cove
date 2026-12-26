"""Build a local, fixed-size launcher theme from a user-installed SVG pack.
Only icon art is read. No theme scripts or desktop entry commands are run.
"""
import base64
import configparser
import json
from pathlib import Path
import re
import subprocess
import sys
import os

HOME = Path.home()
ROOT = Path(__file__).parent
ALIASES = {
    'foot':'terminal','omarchy-terminal':'terminal',
    'omarchy-discord':'discord','omarchy-agent-claude':'claude','claude-desktop':'claude',
    'omarchy-agent-agy':'antigravity-ide','teamspeak-client':'teamspeak',
    'microsoft-excel':'ms-excel','microsoft-powerpoint':'ms-powerpoint','microsoft-word':'ms-word',
    'microsoft-teams':'teams-for-linux','microsoft-outlook':'ms-outlook','nvim':'neovim',
    'google-maps':'web-google-maps','org.gnome.DiskUtility':'gnome-disks',
    'org.gnome.Papers':'accessories-document-viewer','omasnap':'accessories-screenshot',
    'omawrite':'accessories-text-editor','omaview':'accessories-image-viewer',
    'herdr-app':'utilities-terminal_su','omamail':'internet-mail','com.obsproject.Studio':'obs'
}
def data_dirs():
    # DesktopEntries follows XDG priority. Include sandboxed exports even in
    # interactive shells whose environment lacks the normal export paths.
    user = Path(os.environ.get("XDG_DATA_HOME") or HOME/".local/share")
    roots = [user, *map(Path, (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")),
             user/"flatpak/exports/share", Path("/var/lib/flatpak/exports/share"), Path("/var/lib/snapd/desktop")]
    return list(dict.fromkeys(root for root in roots if root.is_absolute()))

def applications():
    seen=set()
    for root in data_dirs():
        base = root/'applications'
        for f in sorted(base.rglob('*.desktop')):
            app = '-'.join(f.relative_to(base).with_suffix('').parts)
            if app in seen: continue
            seen.add(app)
            doc=configparser.ConfigParser(interpolation=None,strict=False)
            try:
                doc.read(f)
                row=doc['Desktop Entry']
            except (KeyError,configparser.Error,UnicodeError): continue
            if row.get('Type')!='Application' or row.get('NoDisplay')=='true' or row.get('Hidden')=='true': continue
            yield app,row.get('Icon',''),row.get('Name','')

def match(pack,name):
    if not pack: return None
    visited=set()
    while name not in visited:
        visited.add(name)
        if not re.fullmatch(r'[a-zA-Z0-9._+-]+',name): break
        f=pack/'src/apps/scalable'/(name+'.svg')
        if f.is_file() and not f.is_symlink(): return f
        f=pack/'links/apps/scalable'/(name+'.svg')
        if not f.is_symlink(): break
        name=Path(os.readlink(f)).stem
    return None

def stock(icon):
    if icon.startswith('/'):
        f=Path(icon)
        if f.suffix.lower() in ('.png','.svg') and f.is_file(): return f
        return None
    if not re.fullmatch(r'[a-zA-Z0-9._+-]+',icon): return None
    folders = [root/sub for root in data_dirs() for sub in ('icons/hicolor','icons/Adwaita','pixmaps')]
    for folder in (ROOT/'icons', HOME/'.icons', *folders):
        for scale in ('','scalable/apps','256x256/apps','512x512/apps','128x128/apps','96x96/apps','64x64/apps','48x48/apps','32x32/apps'):
            for ext in ('.svg','.png'):
                f=folder/scale/(icon+ext)
                if f.is_file() and f.resolve().is_file() and '/current/icons/' not in str(f.resolve()): return f
    return None

def render(art,packed):
    # The same rounded-square stencil and eight-pixel safe area are applied to
    # every launcher. Native badges get an inset on an opaque plate.
    if art.suffix.lower()=='.svg':
        image=subprocess.check_output(['rsvg-convert','-w','256','-h','256','-a',str(art)],timeout=6)
    else:
        image=art.read_bytes()
    # Shadows in theme SVGs extend far beyond the face. Crop using the
    # opaque bounds before the final mask, leaving small optical overscan.
    crop=['-trim','+repage']
    if packed:
        bounds=subprocess.run(['magick','png:-','-alpha','extract','-threshold','80%','-format','%@','info:'],
                              input=image,capture_output=True,check=True,timeout=6).stdout.decode()
        if re.fullmatch(r'[1-9]\d*x[1-9]\d*[+]\d+[+]\d+',bounds):
            crop=['-crop',bounds,'+repage']
    size=244 if packed else 172
    png=subprocess.run(['magick','png:-',*crop,'-resize',f'{size}x{size}'+('!' if packed else ''),'png:-'],
                       input=image,capture_output=True,check=True,timeout=6).stdout
    data=base64.b64encode(png).decode()
    offset=(256-size)//2
    plate='<rect width="256" height="256" fill="#53545a"/>' if packed else '<rect width="256" height="256" fill="url(#plate)"/>'
    def svg(body):
        return f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="256" height="256">{body}</svg>'
    frame=svg(f'''<defs><linearGradient id="plate" x2="0" y2="1"><stop stop-color="#fff"/><stop offset="1" stop-color="#e7eaf0"/></linearGradient>
    <clipPath id="mask"><rect x="8" y="8" width="240" height="240" rx="56"/></clipPath></defs>
    <g clip-path="url(#mask)">{plate}<image x="{offset}" y="{offset}" width="{size}" height="{size}" xlink:href="data:image/png;base64,{data}"/></g>
    <rect x="9" y="9" width="238" height="238" rx="55" fill="none" stroke="#fff" stroke-opacity=".27" stroke-width="2"/>''')
    raster=subprocess.run(['rsvg-convert'],input=frame.encode(),capture_output=True,check=True,timeout=6).stdout
    return svg(f'<image width="256" height="256" xlink:href="data:image/png;base64,{base64.b64encode(raster).decode()}"/>')

def build(pack,dest):
    index=dest.parent/(dest.name+'.json')
    if index.exists() or index.is_symlink(): raise FileExistsError(index)
    if pack and not (pack/'src/apps/scalable').is_dir(): raise ValueError("Missing scalable app icons")
    dest.mkdir(exist_ok=False)
    mapping={"version":2,"apps":{},"icons":{}}
    counts={}
    for app,icon,label in applications():
        key=app
        if not re.fullmatch(r'[a-zA-Z0-9._+-]+',key): continue
        override=HOME/'.config/omarchy/cove/overrides'
        custom=next((f for f in (override/(app+'.svg'),override/(app+'.png')) if f.is_file()),None)
        art=match(pack,ALIASES.get(icon,ALIASES.get(app,icon))) or match(pack,app)
        if icon in ('folio','chatgpt','omarchy-agent-codex','claude-desktop','omarchy-agent-claude'): art=None
        if custom: art=custom
        source='custom' if custom else 'pack' if art else 'native'
        if not art:
            art=stock(icon)
            if art and (art.parent==ROOT/'icons' or key=='vahid.cove-menu'):
                source='framed'
        if not art:
            print('No image:',app)
            continue
        target=dest/(key+'.svg')
        if not target.exists():
            try:
                target.write_text(render(art,source!='native'))
            except (subprocess.CalledProcessError,subprocess.TimeoutExpired):
                print("Skipping unreadable icon:",app)
                continue
        counts[source]=counts.get(source,0)+1
        mapping["apps"][app]=key
        if icon: mapping["icons"].setdefault(icon,key)
    for key in ("preferences-system","utilities-terminal"):
        art=match(pack,key)
        if art:
            (dest/(key+'.svg')).write_text(render(art,True))
            mapping["icons"][key]=key
    print(counts)
    with index.open('x') as out: json.dump(mapping,out,sort_keys=True)

if __name__=='__main__':
    if len(sys.argv)!=3: raise SystemExit("usage: build_tiles.py PACK_OR_--native NEW_DIRECTORY")
    build(None if sys.argv[1]=='--native' else Path(sys.argv[1]),Path(sys.argv[2]))
