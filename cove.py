"""One-shot adapter. Only explicit actions may change the user's desktop."""
from collections import Counter
import fcntl
import hashlib
import font_health
import json
import math
import studio
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime

from settings_data import WALLS, catalog, current_wall, image_info

ROOT = Path(__file__).resolve().parent
HOME = Path.home()
FONT_CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "fontconfig"
CONFIG = HOME / ".config/omarchy"
STATE = HOME / ".local/state/omarchy"
SAVE = STATE / "cove"
HYPR = HOME / ".config/hypr/hyprland.lua"
SHELL = CONFIG / "shell.json"
PLUGIN = "vahid.cove"
OPTIONS = {
    "tracking": ("input:sensitivity", -1, 1),
    "scroll": ("input:scroll_factor", .1, 3),
    "natural": ("input:natural_scroll",),
    "left": ("input:left_handed",),
    "padScroll": ("input:touchpad:scroll_factor", .1, 3),
    "padNatural": ("input:touchpad:natural_scroll",),
    "tap": ("input:touchpad:tap_to_click",),
    "twoFinger": ("input:touchpad:clickfinger_behavior",),
    "rounding": ("decoration:rounding", 0, 30),
    "border": ("general:border_size", 0, 6),
}


def run(*args, **env):
    result = subprocess.run(args, text=True, capture_output=True, timeout=120,
                            env={**os.environ, **env}, check=True)
    return result.stdout.strip()


ABSENT = object()


def atomic(path, data, expected=None):
    if path.is_symlink():
        raise ValueError(f"Refusing to overwrite symlink: {path.name}")
    target = path.resolve()
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as f:
        temp = Path(f.name)
        try:
            if target.exists():
                os.fchmod(f.fileno(), target.stat().st_mode & 0o777)
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
            if expected is ABSENT:
                # Publish a complete new file without replacing a concurrent edit.
                os.link(temp, target)
                return
            if expected is not None and target.read_bytes() != expected:
                raise ValueError(f"{path.name} changed. Reopen settings and try again.")
            os.replace(temp, target)
        finally:
            temp.unlink(missing_ok=True)


def encode(data):
    return (json.dumps(data, indent=2, ensure_ascii=False, allow_nan=False) + "\n").encode()


# Section, label, Hyprland option and slider domain. Absent domains are switches.
CONTROLS = {
    "innerGap": (6, "Space between windows", "general:gaps_in", 0, 40, 1),
    "outerGap": (6, "Screen edge inset", "general:gaps_out", 0, 60, 1),
    "workspaceGap": (6, "Space between workspaces", "general:gaps_workspaces", 0, 100, 1),
    "snap": (6, "Snap floating windows", "general:snap:enabled"),
    "edgeResize": (6, "Resize at window edges", "general:resize_on_border"),
    "curve": (6, "Corner shape", "decoration:rounding_power", 1, 6, 0.1),
    "shadowRange": (6, "Shadow range", "decoration:shadow:range", 1, 60, 1),
    "shadowFalloff": (6, "Shadow falloff", "decoration:shadow:render_power", 1, 4, 1),
    "groupHeight": (6, "Tab bar height", "group:groupbar:height", 12, 48, 1),
    "groupFont": (6, "Tab text size", "group:groupbar:font_size", 8, 24, 1),
    "animations": (8, "Window animations", "animations:enabled"),
    "dimInactive": (8, "Dim inactive windows", "decoration:dim_inactive"),
    "dim": (8, "Dimming strength", "decoration:dim_strength", 0, 1, 0.01),
    "activeAlpha": (8, "Active opacity", "decoration:active_opacity", 0.4, 1, 0.01),
    "inactiveAlpha": (8, "Inactive opacity", "decoration:inactive_opacity", 0.4, 1, 0.01),
    "fullAlpha": (8, "Full screen opacity", "decoration:fullscreen_opacity", 0.4, 1, 0.01),
    "blur": (0, "Background blur", "decoration:blur:enabled"),
    "popupBlur": (0, "Blur pop-up menus", "decoration:blur:popups"),
    "blurSize": (0, "Blur size", "decoration:blur:size", 1, 15, 1),
    "blurPasses": (0, "Blur passes", "decoration:blur:passes", 1, 5, 1),
    "vibrancy": (0, "Vibrancy", "decoration:blur:vibrancy", 0, 1, 0.01),
    "noise": (0, "Grain", "decoration:blur:noise", 0, 0.2, 0.005),
    "repeatRate": (9, "Key repeat rate", "input:repeat_rate", 1, 100, 1),
    "repeatDelay": (9, "Delay until repeat (ms)", "input:repeat_delay", 100, 1000, 10),
    "followMouse": (4, "Focus follows pointer (0–3)", "input:follow_mouse", 0, 3, 1),
    "padDisable": (5, "Ignore trackpad while typing", "input:touchpad:disable_while_typing"),
    "blurMethod": (0, "Blur effect", "decoration:blur:variant", 0, 10, 1),
    "blurContrast": (0, "Blur contrast", "decoration:blur:contrast", 0, 2, .01),
    "blurBrightness": (0, "Blur brightness", "decoration:blur:brightness", 0, 2, .01),
    "blurDark": (0, "Vibrancy in shadows", "decoration:blur:vibrancy_darkness", 0, 1, .01),
    "blurSpecial": (0, "Blur special workspaces", "decoration:blur:special"),
    "blurInput": (0, "Blur input method panels", "decoration:blur:input_methods"),
    "blurGlass": (0, "Glass refraction", "decoration:blur:glass:refraction", 0, 20, .5),
    "blurRough": (0, "Glass roughness", "decoration:blur:glass:roughness", 0, 1, .01),
    "blurAcrylic": (0, "Acrylic clarity", "decoration:blur:acrylic:clarity", 0, 1, .01),
    "pointerWake": (4, "Wake display with movement", "misc:mouse_move_enables_dpms"),
    "pointerScreen": (4, "Moving the pointer focuses a display", "misc:mouse_move_focuses_monitor"),
    "pointerAccel": (4, "Force raw pointer movement", "input:force_no_accel"),
    "middlePaste": (4, "Middle click to paste", "misc:middle_click_paste"),
    "padMiddle": (5, "Emulate middle click", "input:touchpad:middle_button_emulation"),
    "padLock": (5, "Drag lock", "input:touchpad:drag_lock", 0, 2, 1),
    "padThree": (5, "Multi-finger drag", "input:touchpad:drag_3fg", 0, 2, 1),
    "snapWindows": (6, "Window snap distance", "general:snap:window_gap", 0, 100, 1),
    "snapMonitor": (6, "Display snap distance", "general:snap:monitor_gap", 0, 100, 1),
    "snapRespect": (6, "Keep gaps when snapping", "general:snap:respect_gaps"),
    "smartSplit": (6, "Split tiles toward pointer", "dwindle:smart_split"),
    "keepSplit": (6, "Keep split direction", "dwindle:preserve_split"),
    "splitRatio": (6, "Tile split ratio", "dwindle:default_split_ratio", .1, 1.9, .05),
    "manualResize": (6, "Animate manual resizing", "misc:animate_manual_resizes"),
    "mouseDragging": (6, "Animate window dragging", "misc:animate_mouse_windowdragging"),
    "cursorZoom": (8, "Pointer magnifier", "cursor:zoom_factor", 1, 4, .1),
    "cursorDelay": (8, "Hide pointer after seconds (0 keeps visible)", "cursor:inactive_timeout", 0, 60, .5),
    "cursorKeyboard": (8, "Hide pointer while typing", "cursor:hide_on_key_press"),
    "cursorTouch": (8, "Hide pointer on touch", "cursor:hide_on_touch"),
    "numLock": (9, "Start with Num Lock", "input:numlock_by_default"),
    "keyWake": (9, "Wake display with a key", "misc:key_press_enables_dpms"),
    "padDrag": (5, "Tap and drag", "input:touchpad:tap_and_drag")
}
INTEGER = {"rounding", "border"}
for key, (_, _, option, *domain) in CONTROLS.items():
    OPTIONS[key] = (option, *domain[:2])
    if domain and domain[2] >= 1:
        INTEGER.add(key)


def system_options():
    answer = {}
    batch = " ; ".join("getoption " + spec[0] for spec in OPTIONS.values())
    raw = run("hyprctl", "-j", "--batch", batch)
    values = {}
    for line in raw.splitlines():
        if not line.strip(): continue
        try: row=json.loads(line)
        except ValueError: continue
        if isinstance(row,dict) and "option" in row: values[row["option"]]=row
    for key, (option, *bounds) in OPTIONS.items():
        row = values.get(option, {})
        if "css" in row:
            # One edge can include the Dock. Show the normal window inset.
            answer[key] = min(map(int, row["css"].split()))
        elif row:
            answer[key] = row["bool" if not bounds else "int" if key in INTEGER else "float"]
        elif key not in CONTROLS:
            raise ValueError(f"Missing desktop setting: {option}")
    return answer


def lua_block(values):
    if not values:
        return b""
    rows = ["", "-- BEGIN vahid.cove"]
    for key, value in sorted(values.items()):
        name, *bounds = OPTIONS[key]
        if bounds:
            if type(value) not in (int, float) or not math.isfinite(value) or not bounds[0] <= value <= bounds[1]:
                raise ValueError("Invalid slider value")
            if key in INTEGER and type(value) is not int:
                raise ValueError("Expected pixels")
        elif type(value) is not bool:
            raise ValueError("Expected a switch")
        field = json.dumps(value)
        for part in reversed(name.split(":")):
            field = "{ " + part + " = " + field + " }"
        rows.append("hl.config(" + field + ")")
    return ("\n".join(rows) + "\n-- END vahid.cove\n").encode()


def check_hypr():
    if any(json.loads(run("hyprctl", "-j", "configerrors"))):
        raise ValueError("Hyprland reported configuration errors")


LIVE = SAVE / "live.json"
PREFS = SAVE / "settings.json"
CURRENT = STATE / "current"
LAYOUT = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "omarchy/workspace-layouts"
FOLLOW_APPEARANCE = 5
POSITIONS = ["bottom", "left", "right"]
THEMES = ["cove-light", "cove-dark"]
BAR_STYLES = ("none","glassy","opaque")
FLAGS = (
    "separatePins", "wallpaperClick", "windowPreviews", "autoAppearance", "wifiActive", "bluetoothActive",
    "batteryActive", "displayIconActive", "soundIconActive", "weatherWidget", "dockBadges", "dockDownloads", "dockTrash",
    "desktopWidgets", "hotCorner", "overviewGesture", "compactStatus", "settingsIcon", "battery",
    "percentage", "dateVisible", "time24", "noticeBodies", "noticeHistory", "indicators",
    "hideDock", "barBackground", "seconds", "wifi", "bluetooth", "displayIcon",
    "soundIcon", "clock", "shadows",
)
MODES = ("dwindle", "floating", "scrolling")
MENU = "vahid.cove-menu"
LIMITS = {"dockScope": 1, "downloadsView": 1, "barStyle": 2, "windowLayout": 2, "defaultLayout": 2, "wallpaper": FOLLOW_APPEARANCE, "appearance": 1, "dockPosition": 2, "accentIndex": 9,
          "iconStyle": 3, "scrollBars": 2, "highlight": 9, "folder": 9}
DEFAULTS = dict(studio={}, separatePins=False, wallpaperClick=False, windowPreviews=True, autoAppearance=False,
                wifiActive=False, bluetoothActive=False, batteryActive=False, displayIconActive=False, soundIconActive=False,
                weatherWidget=False,
                dockBadges=True, dockDownloads=True, dockTrash=True, desktopWidgets=False, hotCorner=False, overviewGesture=False, dockScope=0, downloadsView=0,
                wallpaper=FOLLOW_APPEARANCE, appearance=1, dockPosition=0, accentIndex=0, iconStyle=0,
                scrollBars=0, highlight=0, folder=0, glass=.6, hideDock=False,
                dockSize=.44, magnification=.62, indicators=True, noticeBodies=False, noticeHistory=False,
                compactStatus=True, settingsIcon=True, battery=True, percentage=False, dateVisible=True, time24=False,
                barStyle=0, seconds=False, wifi=True, bluetooth=False, displayIcon=False, soundIcon=False,
                clock=True, shadows=True, rounding=15, border=2)


def split_dock_files(data):
    # Old snapshots, profiles and exported drafts had one switch for both.
    if isinstance(data, dict) and "dockFiles" in data:
        data = data.copy()
        both = data.pop("dockFiles")
        data.setdefault("dockDownloads", both)
        data.setdefault("dockTrash", both)
    return data


def validate(data):
    for k, v in data.items():
        if k in OPTIONS:
            lua_block({k: v})
        elif k=="studio":
            studio.validate(v)
        elif k in FLAGS:
            if type(v) is not bool:
                raise ValueError("Invalid switch")
        elif k=="wallpaper" and isinstance(v,str):
            if not v.startswith("/") or len(v)>4096 or "\0" in v:
                raise ValueError("Invalid wallpaper path")
        elif k in ("lockAfter","saverAfter"):
            if type(v) is not int or v<0 or v>86400:
                raise ValueError("Invalid idle interval")
        elif k in LIMITS:
            if type(v) is not int or not 0 <= v <= LIMITS[k]:
                raise ValueError("Invalid choice")
        elif k in ("glass", "dockSize", "magnification"):
            if type(v) not in (int, float) or not 0 <= v <= 1:
                raise ValueError("Invalid slider level")
        else:
            raise ValueError("Unsupported setting")
    return data


# Layer-shell reserves only the visible Dock edge. Never add duplicate gaps.
DOCK_RULE = """hl.config({ cursor = { no_warps = true }, general = { col = { inactive_border = "rgba(00000000)" } } })
hl.layer_rule({ match = { namespace = "^cove-(dock|apps|switcher|overview)$" }, blur = true, ignore_alpha = 0.3 })
"""
GLASS_RULE = 'hl.layer_rule({ match = { namespace = "^cove-(panel|widgets|stage|preview|quick-look)$" }, blur = true, ignore_alpha = 0.15 })\n'



# Only redirect known stock shortcuts when their native widget is absent.
# Unknown shortcuts keep their existing owner, including dictation on Alt+Space.
PANEL_KEYS = {
    "wifi": (68, "N", "Network"), "bluetooth": (68, "B", "Bluetooth"),
    "displayIcon": (68, "D", "Display"), "soundIcon": (68, "A", "Audio"),
    "battery": (68, "P", "Power"), "calendar": (76, "D", "Calendar")
}

def shortcut_plan(*, active=False):
    binds = json.loads(run("hyprctl", "-j", "binds"))
    if not isinstance(binds,list):
        raise ValueError("Cannot inspect Hyprland shortcuts")
    def matches(mask,key):
        return [b for b in binds if isinstance(b,dict) and b.get("modmask")==mask
                and str(b.get("key","")).upper()==key and not b.get("submap")]
    allowed = {"Focus on next window", "Focus on previous window", "Reveal active window on top"}
    for mask in (8,9):
        if not active and any(b.get("description") not in allowed for b in matches(mask,"TAB")):
            raise ValueError("Custom Alt+Tab detected. Resolve the shortcut conflict before enabling Cove.")
    panels = []
    for field,(mask,key,title) in PANEL_KEYS.items():
        candidates=matches(mask,key)
        if (len(candidates)==1 and candidates[0].get("description")==title and
                candidates[0].get("dispatcher")=="HL.Dispatcher(global)"):
            panels.append(field)
    return dict(panels=panels, cancel=not matches(8,"ESCAPE"))

def shortcut_config(prefs,plan):
    bindings = (ROOT / "switcher.lua").read_text().splitlines(keepends=True)
    if not plan.get("cancel",True):
        bindings = [line for line in bindings if not line.startswith('o.bind("ALT + Escape"')]
    for field,(mask,key,title) in PANEL_KEYS.items():
        native = not prefs.get("compactStatus") and (field == "battery" or prefs.get(field,False))
        if field in plan.get("panels",[]) and not native:
            combo="SUPER + CTRL + " + ("ALT + " if mask==76 else "") + key
            bindings.append(f'o.rebind("{combo}", "Cove {title}", "omarchy-shell coveSettings show {field}")\n')
    for action,key in sorted(studio.shortcuts(prefs).items()):
        bindings.append(f'o.bind("SUPER + SHIFT + {key}", "Cove {action.title()}", "omarchy-shell coveDesktop action {action}")\n')
    return "".join(bindings)

def block(prefs, plan=None):
    entries = {k: v for k, v in prefs.items() if k in OPTIONS}
    shadow = str(prefs["shadows"]).lower()
    entries.setdefault("curve", 3)
    entries.setdefault("shadowRange", 22)
    entries.setdefault("shadowFalloff", 3)
    body = lua_block(entries).decode().split("-- END vahid.cove")[0]
    bindings = shortcut_config(prefs,plan or {})
    if prefs.get("overviewGesture"):
        bindings += 'hl.gesture({ fingers = 4, direction = "up", action = function() hl.exec_cmd("omarchy-shell coveDesktop overview") end })\n'

    return (body + 'hl.config({ decoration = { shadow = { enabled = ' + shadow + ' } } })\n'
            'hl.window_rule({ match = { class = "^org[.]quickshell$", title = "^Cove System Settings$" }, '
            'float = true, center = true })\n' + DOCK_RULE + GLASS_RULE + bindings +
            'if hl.plugin and hl.plugin.hyprbars then\n'
            '    hl.window_rule({ match = { class = "^org[.]quickshell$", title = "^Cove System Settings$" }, '
            '["hyprbars:no_bar"] = true })\nend\n-- END vahid.cove\n').encode()


def frames(data, enabled):
    original=b'require("default.hypr.toggles")\n'
    styled=(ROOT/"titlebars.lua").read_bytes()
    if enabled and data.count(b"\n"+original)==1 and styled not in data:
        return data.replace(b"\n"+original,b"\n"+styled,1)
    if not enabled:
        if b"-- Cove window controls" in data and styled not in data:
            raise ValueError("Window controls changed outside Cove")
        return data.replace(styled,original,1)
    return data


# 0.24.4 and earlier only installed the release binding. Accept the exact
# previous block for upgrade, rollback and removal, including old glass rules.
ALT_HOLD = (b'    o.bind(key, "Hold Cove switcher", hl.dsp.global("cove:alt"),\n'
            b'        { transparent = true, ignore_mods = true, non_consuming = true })\n')


def matching_block(data, prefs, plan):
    expected = block(prefs, plan)
    if expected in data:
        return expected
    expected = expected.replace(ALT_HOLD, b"")
    if expected in data:
        return expected
    previous=expected.replace(GLASS_RULE.encode(),b"")
    if previous in data:
        return previous
    # Match the entire 0.7 managed block byte for byte. Never emit the old
    # shortcut in a new configuration or touch bindings outside the markers.
    legacy = expected.replace(b"dock|apps|switcher|overview", b"dock|apps|search|switcher")
    if plan.get("search", True):
        # The previous shortcut was the last line of the switcher script,
        # immediately before the first panel rebind or titlebar rule.
        end = b"end\n"
        legacy = legacy.replace(end, end + b'o.bind("ALT + SPACE", "Search apps and windows", hl.dsp.global("cove:search"))\n', 1)
    if legacy in data: return legacy
    previous=legacy.replace(GLASS_RULE.encode(),b"")
    return previous if previous in data else None


def set_block(old, new, plan):
    if new and studio.shortcuts(old)!=studio.shortcuts(new):
        studio.conflicts(old,new,json.loads(run("hyprctl","-j","binds")))
    before = HYPR.read_bytes()
    marker = b"-- BEGIN vahid.cove"
    previous = matching_block(before,old,plan) if old else b""
    if (before.count(marker) != bool(old) or before.count(b"-- END vahid.cove") != bool(old)
            or previous is None):
        raise ValueError("Cove window settings changed externally. Check hyprland.lua.")
    replacement = block(new,plan) if new else b""
    after = before.replace(previous, replacement) if previous else before + replacement
    if bool(old)!=bool(new):
        after=frames(after,bool(new))
    if after == before:
        return
    check_hypr()
    atomic(HYPR, after, before)
    try:
        run("hyprctl", "reload", "config-only")
        check_hypr()
        live = system_options()
        if any(abs(live[k] - v) > .001 for k, v in new.items() if k in OPTIONS):
            raise ValueError("Hyprland did not apply every option")
    except Exception:
        atomic(HYPR, before, after)
        run("hyprctl", "reload", "config-only")
        raise


# Omarchy 4.6 interprets an empty indicator list as "use all defaults".
BAR_INDICATORS = ("PasswordlessSudo", "PasswordlessLogin", "ScreenRecording",
                  "RemoteSession", "Reminder", "Dnd", "StayAwake")


def layout(original, p, template=None, *, legacy_dnd=False, legacy_controls=False, legacy_strip=False):
    entries = [item for section in original.values() for item in section]
    by_id = {item["id"]: item for item in entries}
    if PLUGIN not in by_id:
        raise ValueError("Enable the Cove widget first")
    # Keep every status widget in one row. The tray section itself has no
    # host in Cove, so a widget left there would be unreachable.
    controls = {"wifi": "omarchy.network", "bluetooth": "omarchy.bluetooth",
                "displayIcon": "omarchy.monitor", "soundIcon": "omarchy.audio"}
    reserved = {"omarchy.menu", "omarchy.workspaces", PLUGIN, "omarchy.clock",
                "omarchy.tray", "omarchy.active-window", *controls.values()}
    compact = p.get("compactStatus", False)
    if compact:
        reserved.add("omarchy.power")
    left = [by_id.get(key, {"id": key}) for key in ("omarchy.menu", "omarchy.workspaces", PLUGIN)]
    if not legacy_strip:
        # Host the installed workspace widget inside a Cove slot so a rapid
        # second press stays on the widget instead of cycling the bar fill.
        options = {k:v for k,v in left[1].items() if k != "id"}
        left[1] = {"id": PLUGIN, "control": "workspaces"}
        if options:
            left[1]["workspaceSettings"] = options
    source = template or original
    ordered = [item for section in ("left", "centerBegin", "center", "centerEnd", "tray", "right")
               for item in source.get(section, [])]
    by_id.update({item["id"]: item for item in ordered})
    right = []
    for item in ordered:
        if item["id"] in reserved:
            continue
        if item["id"] == "omarchy.indicators":
            entries = item.get("items") or item.get("indicators") or BAR_INDICATORS
            hidden = {"NightLight"} if legacy_dnd else {"NightLight", "Dnd"}
            if not (legacy_controls or legacy_dnd):
                hidden.update({"ScreenRecording","Reminder"})
            visible = [entry for entry in entries
                       if (entry.get("id") if isinstance(entry, dict) else entry) not in hidden]
            if not visible:
                continue
            item = {**item, "alwaysShow": True, "items": visible}
            item.pop("indicators", None)
        right.append(item)
    if not compact and not template and "omarchy.power" not in by_id:
        right.append({"id": "omarchy.power"})
    for key, widget in controls.items():
        if not compact and p.get(key, False):
            right.append(by_id.get(widget, {"id": widget}))
    # Missing keys retain the exact layout serialized by older versions for restore.
    keys = ["clock", "seconds", "settingsIcon", "dateVisible", "time24", "compactStatus"]
    if compact:
        keys.extend(["battery", "percentage", *controls])
        keys.extend(k+"Active" for k in ("battery", *controls) if p.get(k+"Active"))
    right.append({"id": PLUGIN, "control": "settings", "inlineTray": True,
                  **{k: p[k] for k in keys if k in p}})
    return dict(left=left, center=[], centerBegin=[], centerEnd=[], right=right, tray=[])


def install_menu():
    # Render the user's installed Omarchy glyph locally. No bundled font.
    icon = SAVE / (MENU + ".png")
    entry = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "applications" / (MENU + ".desktop")
    data = ("[Desktop Entry]\nType=Application\nName=Omarchy\nComment=Open the Omarchy menu\n"
            f"Icon={icon}\nExec=omarchy-menu toggle\nTerminal=false\nStartupNotify=false\nCategories=System;\n").encode()
    if entry.is_symlink() or (entry.exists() and entry.read_bytes() != data):
        raise ValueError("A different Omarchy shortcut already exists")
    with tempfile.TemporaryDirectory(dir=SAVE) as tmp:
        target = Path(tmp) / "menu.png"
        run("magick", "-size", "128x128", "xc:none", "-fill", "#302e32", "-stroke", "#68656a",
            "-strokewidth", "2", "-draw", "roundrectangle 5,5 122,122 28,28", "(", "-background",
            "none", "-fill", "white", "-stroke", "none", "-font", "/usr/share/fonts/omarchy/omarchy.ttf",
            "-pointsize", "140", "label:\ue900", "-trim", "+repage", "-resize", "78x78", ")",
            "-gravity", "center", "-composite", str(target))
        atomic(icon, target.read_bytes())
    atomic(entry, data)


def bar_style(shell):
    bar=shell.get("bar",{})
    value=bar.get("background","none" if bar.get("transparent",True) else "opaque")
    return BAR_STYLES.index(value)


STATUS_WIDGETS = {"omarchy.weather":"weather", "omarchy.keyboard-layout":"input",
                  "harshith.system-monitor":"processor"}


def status_kind(row):
    kind=STATUS_WIDGETS.get(row.get("id"))
    if kind=="processor" and row.get("barMode","Adaptive") not in ("Adaptive","CPU","Memory"):
        return None
    return kind


def pack_status(layout, excluded=()):
    """Combine adjacent status marks without crossing another plugin's slot."""
    result=dict(layout)
    for section in ("right","tray"):
        rows,pending=[],[]
        def flush():
            if pending:
                rows.append(dict(id=PLUGIN,control="status",statusItems=list(pending)))
                pending.clear()
        for row in layout.get(section,[]):
            if status_kind(row) and row["id"] not in excluded:
                pending.append(row)
                continue
            if pending and row.get("id")==PLUGIN and row.get("control") in ("icons","overflow","settings"):
                row={**row,"statusItems":list(pending)}
                pending.clear()
            flush()
            rows.append(row)
        flush()
        if section in layout: result[section]=rows
    return result


def unpack_status(layout):
    if not isinstance(layout,dict): return layout
    result=dict(layout)
    for section in ("right","tray"):
        if not isinstance(layout.get(section),list): continue
        rows=[]
        for row in layout[section]:
            if isinstance(row,dict) and row.get("id")==PLUGIN and "statusItems" in row:
                items=row["statusItems"]
                if not isinstance(items,list) or not items or not all(isinstance(r,dict) and status_kind(r) for r in items):
                    raise ValueError("Invalid Cove status items. Review Menu Bar.")
                rows.extend(items)
                row={k:v for k,v in row.items() if k!="statusItems"}
                if row==dict(id=PLUGIN,control="status"): continue
            rows.append(row)
        result[section]=rows
    return result


def native_rows(rows, prefs):
    # Keep full widget objects (including per-instance settings) in the private
    # installation record. Only opaque keys are allowed in portable preferences.
    dynamic = {PLUGIN}
    if not prefs.get("compactStatus"):
        dynamic.update(("omarchy.network","omarchy.bluetooth","omarchy.audio","omarchy.monitor"))
    return [row for row in rows if row["id"] not in dynamic]


def widget_map(rows):
    counts=Counter()
    result={}
    for row in rows:
        name=row["id"]
        counts[name]+=1
        result[f"w:{name}:{counts[name]}"]=row
    return result


def icon_layout(base,prefs,original,*,legacy_drawer=False):
    studio=prefs.get("studio",{})
    modes=studio.get("menuModes",{})
    collapse=studio.get("collapseTray",False)
    leading=not legacy_drawer and (collapse or "drawer" in modes.values())
    config=base["right"][-1]
    normal=native_rows(base["right"],prefs)
    if "menuOrder" not in studio:
        rows=base["right"]
        if "menuWidgets" in original:
            rows=original["menuWidgets"]+[r for r in rows if r not in normal]
        if leading:
            rows=[{**config,"control":"drawer"},*rows[:-1],{**config,"leadingDrawer":True}]
        return {**base,"right":rows}

    widgets=widget_map(original.get("menuWidgets",normal))
    native=[r for r in base["right"] if r not in normal and r["id"]!=PLUGIN]
    ordered=dict.fromkeys([*studio["menuOrder"],*widgets,"c:controls","c:clock","c:settings",
                           "c:bluetooth","c:displayIcon","c:soundIcon","c:battery","c:wifi"])
    # Both lists use the same order. Only split a run of Cove icons when an
    # actual Omarchy widget intervenes in that list. Never load a widget by
    # an imported key. The private installation record supplies its object.
    groups, tray = [], []
    pinned, unpinned = [], []
    def flush(dest,keys):
        if not keys: return
        role="overflow" if dest is tray else "settings" if "c:controls" in keys else "icons"
        dest.append({**config,"control":role,"iconKeys":list(keys)})
        if leading and dest is groups:
            dest[-1]["leadingDrawer"]=True
        keys.clear()
    for key in ordered:
        mode=modes.get(key,"drawer" if collapse and key.startswith("t:") else "pinned")
        if key.startswith("w:"):
            if key not in widgets or mode=="hidden": continue
            if mode=="drawer":
                flush(tray,unpinned)
                tray.append(widgets[key])
            else:
                flush(groups,pinned)
                groups.append(widgets[key])
        elif leading and mode=="drawer":
            unpinned.append(key)
        else:
            pinned.append(key)
    flush(groups,pinned)
    main=next(i for i,row in enumerate(groups) if row.get("id")==PLUGIN and row.get("control")=="settings")
    groups[main:main]=native
    if leading:
        # The leading button hosts the native section, then its trailing
        # run of app icons. Expansion adds space only on the free edge.
        groups.insert(0,{**config,"control":"drawer","iconKeys":unpinned,"drawerWidgets":bool(tray)})
    elif tray:
        groups[main+len(native)]["drawerWidgets"]=True
    return {**base,"right":groups,"tray":tray}


def adopt_menu(original,old,current):
    before=fields(old,original)["bar"]["layout"]
    if not isinstance(current,dict) or not isinstance(current.get("right"),list) or {**before,"right":[]}!={**current,"right":[]}:
        raise ValueError("Bar layout changed outside Cove. Review the saved layout.")
    remaining=list(before["right"])
    for row in current["right"]:
        if row not in remaining:
            raise ValueError("Bar layout changed outside Cove. Review the saved layout.")
        remaining.remove(row)
    if any(row["id"]==PLUGIN for row in remaining):
        raise ValueError("Cove bar controls changed outside Cove.")
    # Keep changes already made through Omarchy. Removed plugins must not
    # return when sorting icons or restoring the desktop.
    for row in remaining:
        for section in original["bar"]["layout"].values():
            if row in section:
                section.remove(row)
                break
    original["menuWidgets"]=native_rows(current["right"],old)


def fields(p, original, *, legacy_drawer=False):
    # Older installs saved a binary switch and sometimes a separate fill.
    fill=original.get("barFill","glassy") if p.get("barBackground") else "none"
    if "barStyle" in p: fill=BAR_STYLES[p["barStyle"]]
    base=layout(original["bar"]["layout"],p,original.get("statusArea"))
    target=icon_layout(base,p,original,legacy_drawer=legacy_drawer)
    return {"bar": {"layout": target, "position": "top",
                    "background": fill},
            "dock": {"position": POSITIONS[p["dockPosition"]], "background": "glassy",
                     "visibility": "hidden" if p["hideDock"] else "always"}}


def sync_widget_moves(prefs, original, current):
    """Recognize native moves only when the complete generated layout agrees."""
    current=unpack_status(current)
    config=prefs.get("studio",{})
    order=config.get("menuOrder")
    if not order or not original.get("menuWidgets") or not isinstance(current,dict):
        return prefs
    expected=fields(prefs,original)["bar"]["layout"]
    if current==expected:
        return prefs
    widgets=widget_map(original["menuWidgets"])
    modes=dict(config.get("menuModes",{}))
    visible={key:row for key,row in widgets.items() if modes.get(key)!="hidden"}
    if not visible.keys()<=set(order):
        return prefs
    placements={}
    for section,mode in (("right","pinned"),("tray","drawer")):
        rows=current.get(section)
        if not isinstance(rows,list): return prefs
        for row in rows:
            if not isinstance(row,dict): return prefs
            if row.get("id")==PLUGIN: continue
            matches=[k for k,value in visible.items() if value==row]
            # Identical duplicate objects cannot be identified across moves.
            if len(matches)!=1 or matches[0] in placements: return prefs
            placements[matches[0]]=mode
    if placements.keys()!=visible.keys(): return prefs
    for key,mode in placements.items():
        if mode!=modes.get(key,"pinned"): modes[key]=mode
    # Retain positions of hidden widgets, app IDs and system controls. Refill
    # only widget positions, independently for each visibility group.
    queues={mode:iter([k for k,v in placements.items() if v==mode]) for mode in ("drawer","pinned")}
    moved=[next(queues[placements[k]]) if k in placements else k for k in order]
    candidate={**config,"menuOrder":moved,"menuModes":modes}
    try:
        studio.validate(candidate)
    except ValueError:
        return prefs
    updated={**prefs,"studio":candidate}
    return updated if fields(updated,original)["bar"]["layout"]==current else prefs


def reconcile_bar(current, previous, wanted, restoring):
    # The right row is also editable in Omarchy. Match the complete objects
    # including duplicate widgets, ignoring only their order.
    if not isinstance(current,dict) or {**current, "right": []} != {**previous, "right": []}:
        return False
    rows = current.get("right")
    if not isinstance(rows,list):
        return False
    def key(item):
        return json.dumps(item, sort_keys=True)
    if Counter(map(key,rows)) != Counter(map(key,previous["right"])):
        return False
    if not restoring:
        remaining = list(wanted["right"])
        arranged = []
        for item in rows:
            if item["id"] == PLUGIN:
                replacement = next(r for r in remaining if r["id"] == PLUGIN)
            elif item in remaining:
                replacement = item
            elif item["id"]=="omarchy.indicators":
                # Preserve the user's position when migrating the indicator list.
                replacement = next((r for r in remaining if r["id"]==item["id"]),None)
                if replacement is None:
                    continue
            else:
                continue
            arranged.append(replacement)
            remaining.remove(replacement)
        index = next(i for i,row in enumerate(arranged) if row["id"] == PLUGIN)
        wanted["right"] = arranged[:index] + remaining + arranged[index:]
    return True


def disable_widget(data):
    disabled = data.setdefault("disabledPlugins", [])
    if PLUGIN not in disabled:
        disabled.append(PLUGIN)
    for section, rows in data["bar"]["layout"].items():
        data["bar"]["layout"][section] = [row for row in rows if row["id"] != PLUGIN]


def set_shell(original, old, new, pins_override=None, recovery=False):
    before = SHELL.read_bytes()
    data = json.loads(before)
    previous = fields(old, original) if old else original
    wanted = fields(new, original) if new else original
    if old and not new and data["bar"].get("background") in BAR_STYLES and data["bar"]["background"] != previous["bar"]["background"]:
        # Omarchy has its own live bar appearance control. Retain its later choice.
        previous["bar"]["background"] = wanted["bar"].get("background")
    current_layout = data.get("bar", {}).get("layout")
    if old and isinstance(current_layout,dict):
        current_layout=unpack_status(current_layout)
        data["bar"]["layout"]=current_layout
    if old and previous["bar"]["layout"]!=current_layout:
        # Accept the 0.20.0 arrangement only when the complete layout matches.
        legacy=fields(old,original,legacy_drawer=True)
        if legacy["bar"]["layout"]==current_layout:
            previous=legacy
    editing=old and new and "menuOrder" in new.get("studio",{})
    was_sorted=old and "menuOrder" in old.get("studio",{})
    if editing and not was_sorted and "menuWidgets" not in original:
        adopt_menu(original,old,current_layout)
        previous["bar"]["layout"]=current_layout
        wanted=fields(new,original)
    elif was_sorted and current_layout!=previous["bar"]["layout"] and (editing or not new):
        if not reconcile_bar(current_layout,previous["bar"]["layout"],{},True):
            raise ValueError("Bar layout changed outside Cove. Review the saved layout.")
        if not new or old["studio"].get("menuOrder")!=new["studio"].get("menuOrder"):
            previous["bar"]["layout"]=current_layout
        elif wanted["bar"]["layout"]!=previous["bar"]["layout"]:
            raise ValueError("Bar order changed outside Cove. Review Menu Bar before applying.")
    elif old and current_layout != previous["bar"]["layout"]:
        # Before 0.8.2 the left side had the stock workspace entry directly.
        # Only accept a match against the complete saved layout.
        legacy_strip = isinstance(current_layout,dict) and current_layout.get("left") != previous["bar"]["layout"]["left"]
        for legacy_dnd,legacy_controls in ((False,False),(False,True),(True,True)):
            expected = layout(original["bar"]["layout"],old,original.get("statusArea"),
                              legacy_dnd=legacy_dnd,legacy_controls=legacy_controls,legacy_strip=legacy_strip)
            if "searchIcon" in old:
                expected["right"][-1]["searchIcon"] = old["searchIcon"]
            if reconcile_bar(current_layout, expected, wanted["bar"]["layout"], not new):
                previous["bar"]["layout"] = current_layout
                break
        else:
            if legacy_strip:
                raise ValueError("Bar layout changed outside Cove. Review the saved layout.")
            # A user may remove plugins between versions. An exact subset
            # with all Cove-owned slots intact is safe to adopt even before
            # the editor has saved its first custom order.
            if not was_sorted and previous["bar"]["layout"]!=wanted["bar"]["layout"]:
                adopt_menu(original,old,current_layout)
                previous["bar"]["layout"]=current_layout
                wanted=fields(new,original) if new else original
    keys = fields(new or old, original)
    for section, owned in keys.items():
        current = data.setdefault(section, {})
        for key in owned:
            if previous[section].get(key) == wanted[section].get(key):
                continue
            if current.get(key) != previous[section].get(key):
                raise ValueError(f"{section}.{key} changed outside Cove. Review the saved layout.")
            if key in wanted[section]:
                current[key] = wanted[section][key]
            else:
                current.pop(key, None)
    if new and new.get("compactStatus"):
        excluded=set(data.get("disabledPlugins",[]))
        if new.get("studio",{}).get("nativeMonitor"):
            excluded.add("harshith.system-monitor")
        data["bar"]["layout"]=pack_status(data["bar"]["layout"],excluded)
    for key,field in (("lockAfter","lock"),("saverAfter","screensaver")):
        if key not in old and key not in new: continue
        idle=data.setdefault("idle",{})
        saved=original.get("idle",{}).get(field)
        expected=old.get(key,saved)
        value=new.get(key,saved)
        if expected==value: continue
        if idle.get(field)!=expected:
            raise ValueError("Idle timer changed outside Cove. Reopen Settings.")
        if value is None: idle.pop(field,None)
        else: idle[field]=value
        if not idle and "idle" not in original: data.pop("idle")
    if bool(old) != bool(new):
        disabled = data.setdefault("disabledPlugins", [])
        if new and "omarchy.dock" not in disabled:
            disabled.append("omarchy.dock")
        if old and "omarchy.dock" not in original.get("disabledPlugins", []) and "omarchy.dock" in disabled:
            disabled.remove("omarchy.dock")
            if not disabled and "disabledPlugins" not in original:
                data.pop("disabledPlugins")
        dock = data["dock"]
        pins = dock.get("pinned", [])
        if new and MENU not in pins:
            dock["pinned"] = [MENU, *pins]
        if old and MENU not in original["dock"].get("pinned", []) and MENU in pins:
            dock["pinned"] = [item for item in pins if item != MENU]
            if not dock["pinned"] and "pinned" not in original["dock"]:
                dock.pop("pinned")
    if pins_override is not None:
        if not isinstance(pins_override,list) or not all(isinstance(p,str) and p and len(p)<=512 and not any(ord(c)<32 for c in p) for p in pins_override):
            raise ValueError("Invalid profile pins")
        data["dock"]["pinned"]=pins_override
    if recovery:
        # shell.json is still usable even when the plugin will not load.
        if new:
            raise ValueError("Recovery requires a return to the saved desktop")
        disable_widget(data)
        atomic(SHELL, encode(data), before)
        return
    if data == json.loads(before):
        return
    atomic(SHELL, encode(data), before)
    try:
        run("omarchy-shell", "shell", "reloadConfig")
        if previous["bar"].get("background")!=wanted["bar"].get("background"):
            run("omarchy", "bar", "sync-glass")
        run("omarchy", "dock", "sync-glass")
    except Exception:
        atomic(SHELL, before, encode(data))
        run("omarchy-shell", "shell", "reloadConfig")
        raise


def saved_modes(folder=None):
    folder = LAYOUT if folder is None else folder
    if folder.is_symlink():
        raise ValueError("Check the workspace layout directory link")
    if not folder.exists():
        return {}
    modes = {}
    for path in folder.iterdir():
        if re.fullmatch(r"(?:default|[0-9]+)\.lua", path.name):
            if path.is_symlink() or not path.is_file():
                raise ValueError(f"Check workspace layout file {path.name}")
            modes[path.name] = path.read_bytes().decode()
    return modes


def check_layout_root(record):
    root = Path(record.get("layoutRoot", STATE / "workspace-layouts"))
    if root != LAYOUT:
        raise ValueError("Restore the original XDG_STATE_HOME before changing workspace layouts")


FLOATING_DEFAULT = 'o.workspace_mode({ default = "floating" })\n'


def plan_layout(before):
    # Let Omarchy identify occupied and minimized workspaces. The helper
    # can emit several overrides before writing the new default.
    with tempfile.TemporaryDirectory(dir=SAVE) as state:
        folder = Path(state) / "omarchy/workspace-layouts"
        folder.mkdir(parents=True)
        for name, text in before.items():
            (folder / name).write_bytes(text.encode())
        run("omarchy", "hyprland", "workspace", "layout", "default", "floating",
            XDG_STATE_HOME=state)
        plan = saved_modes(folder)
    if plan.get("default.lua") != FLOATING_DEFAULT:
        raise ValueError("Could not verify the new workspace default")
    for name, text in plan.items():
        if name != "default.lua" and text not in {
                f'o.workspace_mode({{ workspace = "{Path(name).stem}", mode = "{mode}" }})\n'
                for mode in MODES}:
            raise ValueError(f"Unexpected workspace layout in {name}")
    if saved_modes() != before:
        raise ValueError("Workspace layouts changed during setup")
    return plan


def refresh_modes(recovery):
    run("hyprctl", "reload", "config-only")
    check_hypr()
    if not recovery:
        for widget in ("workspaces", "dock"):
            run("omarchy-shell", "-q", "omarchy." + widget, "refresh")


def apply_initial_layout(record):
    before = record["modes"]
    plan = plan_layout(before)
    record["floating"] = plan
    atomic(LIVE, encode(record))
    # Preserve occupied workspaces before changing the fallback.
    for name in sorted(plan, key=lambda key: key == "default.lua"):
        if plan[name] != before.get(name):
            expected = before[name].encode() if name in before else ABSENT
            atomic(LAYOUT / name, plan[name].encode(), expected)
    refresh_modes(False)
    if saved_modes() != plan:
        raise ValueError("Workspace layouts changed during setup")


def restore_modes(record, recovery=False):
    # Only undo the files Omarchy created or changed for this activation.
    check_layout_root(record)
    original = record["modes"]
    this_run = record.get("floating", {})
    current = saved_modes()
    for name in sorted(set(original) | set(this_run), key=lambda key: key != "default.lua"):
        if not re.fullmatch(r"(?:default|[0-9]+)\.lua", name):
            raise ValueError("Invalid layout file")
        if current.get(name) != this_run.get(name) or current.get(name) == original.get(name):
            continue
        path = LAYOUT / name
        if name in original:
            expected = current[name].encode() if name in current else ABSENT
            atomic(path, original[name].encode(), expected)
            current[name] = original[name]
        else:
            if path.is_symlink() or path.read_bytes() != current[name].encode():
                raise ValueError(f"Workspace layout {name} changed during recovery")
            path.unlink()
            del current[name]
    refresh_modes(recovery)
    if saved_modes() != current:
        raise ValueError("Workspace layouts changed during recovery. Check them before retrying.")


# Only replace exact, previously shipped files. Leave custom backgrounds alone.
LEGACY_PRINTS = {
    "arc-dark.png": "455d70579437412e6b2d36439e3fbce3b4d6bce3748f243a7de5ecafe244fcde",
    "arc-light.png": "79c294a968b09ba7782262c12b49bf778f1fc8d4e9173d08d9f21aead2f3c6cc",
    "coast.png": "9157e77f873b861fdb52966c159cc920ca5b7e8c41fb6c46e632355b0611f8e8",
    "gold.png": "f33ab97380973719496a66a869de66e38d67eeaa6c486dbb8412b1b78f31b416",
    "lake.png": "3117cd028597123ac2804fbfcc98bdd5254e288314a77622e234012eacfb9a5c",
}


def print_updates(dest):
    folder = dest / "backgrounds"
    if dest.is_symlink() or folder.is_symlink():
        raise ValueError("Check Cove theme links")
    for name, digest in LEGACY_PRINTS.items():
        path = folder / name
        if not path.is_symlink() and path.is_file():
            before = path.read_bytes()
            if hashlib.sha256(before).hexdigest() == digest:
                yield path, before, (ROOT / "assets" / name).read_bytes()


# Complete and partial palettes from releases before the lock refresh.
LEGACY_PALETTES = {
    "cove-light": {
        "cfce0df3ed888a3be104e3f632eb744eccc91810a3a6526f931c771e1e416d7f",
        "2adf55afd6941870172048629bd4528b2ffbcf63ba424c1e0ea41685650391be",
        "7ca1e90d54ba86e3c60ff7c8b89c72d8f8a672f42ee3661096da1eed4def64d8",
    },
    "cove-dark": {
        "b95902d2dc0764637d17da8c8911a8a0ad0ea87deded1b6896111070d4ea74f8",
        "0111d08daf2fd559855407c65811233b3515f53743609c4400b3d3853455d90a",
        "61c9dd8c1ee8b30209cdfd308bd0a6ca8517080acb62e9fd031faa976e107c43",
    },
}


def theme_updates(dest):
    yield from print_updates(dest)
    path = dest / "shell.toml"
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"Check the {dest.name} theme before upgrading")
    source = (ROOT / "themes" / dest.name / "shell.toml").read_bytes()
    before = path.read_bytes()
    if before != source:
        if (hashlib.sha256(before).hexdigest() not in LEGACY_PALETTES[dest.name]
                and before not in (source.split(b"\n[menu]")[0],source.split(b"\n[popups]")[0])):
            raise ValueError(f"Custom {dest.name} palette detected. Merge the palette manually.")
        yield path, before, source
    folder = dest / "backgrounds/intros"
    if folder.is_symlink():
        raise ValueError("Check Cove intro links")
    for clip in (ROOT / "assets/intros").glob("arc-*.mp4"):
        path = folder / clip.name
        still = folder.parent / (clip.stem + ".png")
        if (not path.exists() and not path.is_symlink() and not still.is_symlink() and still.is_file()
                and (still.read_bytes() == (ROOT / "assets" / still.name).read_bytes()
                     or hashlib.sha256(still.read_bytes()).hexdigest() == LEGACY_PRINTS.get(still.name))):
            yield path, None, clip.read_bytes()


def write_theme_asset(path, before, after):
    if before is None:
        path.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=path.parent) as tmp:
            tmp.write(after)
            tmp.flush()
            os.link(tmp.name, path)
    elif after is None:
        if not path.is_symlink() and path.read_bytes() == before:
            path.unlink()
    else:
        atomic(path, after, before)


def put_assets():
    for source, dest in [(ROOT / "icons", CONFIG / "icons/cove")] + [
            (ROOT / "themes" / name, CONFIG / "themes" / name) for name in THEMES]:
        sources = {f.name: f for f in source.iterdir()}
        if source.parent.name == "themes":
            sources.update({"backgrounds/" + f.name: f for f in (ROOT / "assets").glob("*.png")})
            sources.update({"backgrounds/intros/" + f.name: f for f in (ROOT / "assets/intros").glob("arc-*.mp4")})
        if dest.exists() or dest.is_symlink():
            updates = list(theme_updates(dest)) if source.parent.name == "themes" else []
            known = {path for path, _, _ in updates}
            added = {str(path.relative_to(dest)) for path, before, _ in updates if before is None}
            if (dest.is_symlink() or any(f.is_symlink() for f in dest.rglob("*"))
                    or {str(f.relative_to(dest)) for f in dest.rglob("*") if f.is_file()} | added != sources.keys()
                    or any((dest / k) not in known and (dest / k).read_bytes() != f.read_bytes() for k, f in sources.items())):
                raise ValueError(f"Different content at {dest}")
            for path, before, after in updates:
                write_theme_asset(path, before, after)
            continue
        dest.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
            stage = Path(tmp) / dest.name
            for key, path in sources.items():
                (stage / key).parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(path, stage / key)
            stage.rename(dest)


def upgrade_palette(name):
    # Install only over the exact previous Cove palette. User overrides in
    # ~/.config/omarchy/shell.toml always win and are never edited.
    changes = [change for mode in THEMES for change in theme_updates(CONFIG / "themes" / mode)]
    updated = []
    def revert():
        for path,before,source in reversed(updated):
            write_theme_asset(path,source,before)
        if updated:
            select_theme(name)
    try:
        for path,before,source in changes:
            write_theme_asset(path,before,source)
            updated.append((path,before,source))
        if updated:
            select_theme(name)
    except Exception:
        revert()
        raise
    return revert


def select_theme(name):
    if not re.fullmatch(r"[a-z0-9][a-z0-9._-]*", name):
        raise ValueError("Invalid theme")
    run("omarchy", "theme", "set", name, OMARCHY_THEME_SKIP_BACKGROUND="1", OMARCHY_THEME_SYNC_FROM="cove")
    if (CURRENT / "theme.name").read_text().strip() != name:
        raise ValueError("Theme change failed")


def wall(p, record):
    if p:
        if isinstance(p["wallpaper"],str):
            return Path(p["wallpaper"])
        index = 3 + p["appearance"] if p["wallpaper"] == FOLLOW_APPEARANCE else p["wallpaper"]
        return ROOT / "assets" / (WALLS[index] + ".png")
    path = Path(record["wall"])
    return path if path.is_file() else Path(record["copy"])


def layouts():
    return {key: MODES.index(run("omarchy", "hyprland", "workspace", "layout", action))
            for key, action in (("windowLayout", "current"), ("defaultLayout", "default"))}


def update_layouts(record, choices):
    check_layout_root(record)
    before = saved_modes()
    try:
        # Omarchy retains occupied workspaces when setting the default.
        for key, action in (("defaultLayout", "default"), ("windowLayout", "toggle")):
            if key in choices:
                run("omarchy", "hyprland", "workspace", "layout", action, MODES[choices[key]])
        if any(layouts()[key] != value for key, value in choices.items()):
            raise ValueError("Workspace layout change did not take effect")
    except Exception:
        restore_modes({"modes": before, "floating": saved_modes(), "layoutRoot": str(LAYOUT)})
        raise
    after = saved_modes()
    tracked = record.setdefault("floating", dict(before))
    for name in set(before) | set(after):
        if before.get(name) == after.get(name):
            continue
        if before.get(name) != tracked.get(name):
            if name in before:
                record["modes"][name] = before[name]
            else:
                record["modes"].pop(name, None)
        if name in after:
            tracked[name] = after[name]
        else:
            tracked.pop(name, None)
    return {"modes": before, "floating": after, "layoutRoot": str(LAYOUT)}


def change(record, old, new, choices=None, profile=None, upgrade=False, recovery=False):
    original = record["original"]
    previous_prefs = None
    undo = []
    def step(forward, backward):
        forward()
        undo.append(backward)
    def theme(p):
        return THEMES[p["appearance"]] if p else record["theme"]
    def icons(p):
        return record.get("coveIcons","cove") if p else record["icons"]
    def wallpaper(p):
        run("omarchy", "theme", "bg", "set", str(wall(p, record)))
    try:
        if old and new and (upgrade or "search" in record.get("shortcuts",{})):
            if (CURRENT / "theme.name").read_text().strip() != theme(old):
                raise ValueError("Theme changed outside Cove")
            undo.append(upgrade_palette(theme(old)))
        if theme(old) != theme(new):
            if (CURRENT / "theme.name").read_text().strip() != theme(old):
                raise ValueError("Theme changed outside Cove")
            step(lambda: select_theme(theme(new)), lambda: select_theme(theme(old)))
        if icons(old) != icons(new):
            if run("omarchy", "icons", "current", "--id") != icons(old):
                raise ValueError("Icon set changed outside Cove")
            step(lambda: run("omarchy", "icons", "set", icons(new)),
                 lambda: run("omarchy", "icons", "set", icons(old)))
        if old.get("wallpaper") != new.get("wallpaper") or (
                new.get("wallpaper") == FOLLOW_APPEARANCE and theme(old) != theme(new)):
            prior = (CURRENT / "background").resolve()
            step(lambda: wallpaper(new), lambda: run("omarchy","theme","bg","set",str(prior)) if prior.is_file() else wallpaper(old))
        plan = record.get("shortcuts",{})
        before_lua = HYPR.read_bytes()
        set_block(old, new, plan)
        after_lua = HYPR.read_bytes()
        if before_lua != after_lua:
            def revert_lua():
                atomic(HYPR, before_lua, after_lua)
                run("hyprctl", "reload", "config-only")
            undo.append(revert_lua)
        # Publish preferences before shell.json so newly loaded widgets see them.
        previous_prefs=PREFS.read_bytes() if PREFS.exists() else encode(old)
        previous_color=json.loads(previous_prefs).get("wallColor")
        # A bundled print can change in place without changing its saved index.
        refresh_print = upgrade and isinstance(new.get("wallpaper"), int)
        if new and (refresh_print or not previous_color or not old or wall(old,record)!=wall(new,record)):
            previous_color=image_info(wall(new,record),True)
        preferences = encode({**new,"wallColor":previous_color} if new and previous_color else new)
        if "activation" in record:
            # Include the computed wallpaper color. Only undo this exact write.
            record["activation"]["preferences"] = {
                "before": previous_prefs.decode() if PREFS.exists() else None,
                "digest": hashlib.sha256(preferences).hexdigest(),
            }
            atomic(LIVE, encode(record))
        atomic(PREFS, preferences)
        before_shell = SHELL.read_bytes()
        set_shell(original, old, new, profile.get("pins") if profile else None, recovery=recovery)
        after_shell = SHELL.read_bytes()
        if before_shell != after_shell:
            def revert_shell():
                atomic(SHELL, before_shell, after_shell)
                if recovery:
                    return
                run("omarchy-shell", "shell", "reloadConfig")
                for surface in ("bar", "dock"):
                    run("omarchy", surface, "sync-glass")
            undo.append(revert_shell)
        if choices:
            previous = update_layouts(record, choices)
            undo.append(lambda: restore_modes(previous))
        if profile and profile.get("focus") in ("on","off"):
            prior_focus=run("omarchy-shell","notifications","isDnd")
            if prior_focus in ("on","off") and prior_focus!=profile["focus"]:
                step(lambda:run("omarchy-shell","notifications","setDnd",profile["focus"]),
                     lambda:run("omarchy-shell","notifications","setDnd",prior_focus))
        plan.pop("search",None)
        if old and new and old != new:
            snapshot = {"at":datetime.now().isoformat(timespec="microseconds"),
                        "values":{k:old.get(k,DEFAULTS.get(k)) for k in new
                                  if k in DEFAULTS and old.get(k,DEFAULTS.get(k)) != new[k]}}
            if snapshot["values"]:
                record["history"] = ([snapshot] + record.get("history",[]))[:10]
        committed = {**record, "applied": new}
        committed.pop("activation", None)
        if old and not new and "floating" in record:
            committed["restoreLayouts"] = True
        atomic(LIVE, encode(committed))
        return committed
    except Exception as error:
        errors = []
        for back in reversed(undo):
            try:
                back()
            except Exception as failure:
                errors.append(str(failure))
        if previous_prefs is not None:
            atomic(PREFS, previous_prefs)
        if errors:
            raise ValueError(f"{error}. Recovery needed: {errors}") from error
        raise


INTERRUPTED = "Cove setup or restore was interrupted. Run python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py recover before retrying."


def interrupted(record):
    return "activation" in record or "restoreLayouts" in record


def finish_restore(record, action):
    recovery = action == "recover"
    if "restoreLayouts" in record:
        restore_modes(record, recovery)
        if recovery:
            before = SHELL.read_bytes()
            data = json.loads(before)
            disable_widget(data)
            if data != json.loads(before):
                atomic(SHELL, encode(data), before)
        record.pop("restoreLayouts")
        atomic(LIVE, encode(record))
    if action == "deactivate":
        run("omarchy", "plugin", "disable", PLUGIN)
    return {"restored": True, "restartShell": recovery}


def recover_activation(record):
    # A process can die on either side of any write. Compare actual state
    # with the intended state on every retry, including after a second exit.
    pending = record["activation"]
    target = validate(pending["target"])
    if record["applied"] or any(p.is_symlink() for p in (SHELL, HYPR, PREFS)):
        raise ValueError("Check the activation record and configuration links before recovery")
    lua = HYPR.read_bytes()
    if b"vahid.cove" in lua:
        set_block(target, {}, record["shortcuts"])

    before = SHELL.read_bytes()
    data = json.loads(before)
    rows = data["bar"]["layout"]
    if "preferences" in pending and rows != record["original"]["bar"]["layout"] and any(
            item.get("id") == PLUGIN and item.get("control") for group in rows.values() for item in group):
        # Use the normal ownership checks and preserve unrelated edits.
        set_shell(record["original"], target, {}, recovery=True)
    else:
        # Setup never reached shell.json, or recovery already restored it.
        disable_widget(data)
        if data != json.loads(before):
            atomic(SHELL, encode(data), before)

    saved = pending.get("preferences")
    if saved and PREFS.is_file():
        current = PREFS.read_bytes()
        if hashlib.sha256(current).hexdigest() == saved["digest"]:
            if saved["before"] is None:
                PREFS.unlink()
            else:
                atomic(PREFS, saved["before"].encode(), current)

    mode = THEMES[target["appearance"]]
    if mode != record["theme"] and (CURRENT / "theme.name").read_text().strip() == mode:
        select_theme(record["theme"])
    background = (CURRENT / "background").resolve()
    if background == wall(target, record).resolve() and background != wall({}, record).resolve():
        run("omarchy", "theme", "bg", "set", str(wall({}, record)))
    # First activation preserves system icons. Workspace layouts are opt-in.
    if pending["layout"]:
        if "floating" not in record:
            # 0.24.3 has no ownership information for these overrides.
            if set(saved_modes()) - {"default.lua"}:
                raise ValueError("Compare numbered workspace layouts with the setup backup. "
                                 "Move unrecorded overrides aside before retrying recovery.")
            record["floating"] = {"default.lua": FLOATING_DEFAULT}
        restore_modes(record, recovery=True)
    record.pop("activation")
    atomic(LIVE, encode(record))
    return {"restored": True, "restartShell": True}


def doctor():
    # Keep this path read-only, including on an unconfigured desktop.
    record=json.loads(LIVE.read_bytes()) if LIVE.is_file() else {}
    if interrupted(record):
        raise ValueError(INTERRUPTED)
    missing = [exe for exe in ("omarchy", "omarchy-shell", "hyprctl", "magick", "omarchy-dock", "quickshell", "gio", "xdg-mime",
                                "omarchy-hyprland-window-minimize") if not shutil.which(exe)]
    if missing:
        raise ValueError("Missing commands: " + ", ".join(missing))
    version=run("omarchy","version")
    if not re.match(r"^4\.6(?:[.-]|$)",version):
        raise ValueError("Cove beta supports Omarchy 4.6. Detected " + version[:35])
    if any(p.is_symlink() or not p.is_file() for p in (SHELL,HYPR)):
        raise ValueError("Cove requires regular shell.json and hyprland.lua files")
    if not Path("/usr/share/omarchy/shell/plugins/bar/widgets/Tray.qml").is_file():
        raise ValueError("Missing the Omarchy tray component used by the status row")
    if not Path("/usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml").is_file():
        raise ValueError("Missing the native Omarchy workspace widget")
    if not Path("/usr/share/fonts/omarchy/omarchy.ttf").is_file():
        raise ValueError("Missing Omarchy symbol font for the menu")
    if not (CURRENT / "background").is_file() or not (CURRENT / "theme.name").is_file():
        raise ValueError("Choose an Omarchy theme and local background first")
    if (CONFIG / "plugins" / PLUGIN).is_symlink():
        raise ValueError("The Cove plugin folder must not be a symlink")
    config=json.loads(SHELL.read_bytes())
    bar=config.get("bar",{})
    if bar.get("id","omarchy.bar")!="omarchy.bar":
        raise ValueError("Cove requires the stock Omarchy bar")
    layout_data=bar.get("layout",{})
    if not layout_data or not all(isinstance(rows,list) and all(
            isinstance(item,dict) and isinstance(item.get("id"),str) for item in rows)
            for rows in layout_data.values()):
        raise ValueError("Unsupported shell layout. Expected Omarchy 4.6 widget objects.")
    if not all(isinstance(pin,str) for pin in config.get("dock",{}).get("pinned",[])):
        raise ValueError("Unsupported Dock pin format")
    check_hypr()
    system_options()
    layouts()
    active=bool(record.get("applied"))
    plan=record.get("shortcuts",{}) if active else shortcut_plan()
    if active and not matching_block(HYPR.read_bytes(),record["applied"],plan):
        raise ValueError("Hyprland settings differ from this version. Restore with the installed version first.")
    if not active and b"vahid.cove" in HYPR.read_bytes():
        raise ValueError("Cove configuration already present in hyprland.lua")
    return {"ok":True, "active":active, "omarchy":version, "registered":any(row["id"]==PLUGIN for rows in layout_data.values() for row in rows),
            "fontCache":font_health.inspect(FONT_CACHE), "shortcuts":plan, "optionalMissing":[name for name in
            ("rsvg-convert","ffmpegthumbnailer","omarchy-cmd-default-browser","xdg-terminal-exec")
            if not shutil.which(name)]}


def enable(options=None):
    if options is None:
        options = {}
    if not isinstance(options,dict) or set(options)-{"appearance","keepLayout","keepWallpaper"}:
        raise ValueError("Unknown desktop setup option")
    if any(type(options[k]) is not bool for k in ("keepLayout","keepWallpaper") if k in options):
        raise ValueError("Invalid setup switch")
    prefs = {**DEFAULTS, "appearance": options.get("appearance",DEFAULTS["appearance"])}
    validate(prefs)
    if LIVE.exists():
        prior = json.loads(LIVE.read_bytes())
        if interrupted(prior):
            raise ValueError(INTERRUPTED)
        if prior["applied"]:
            raise ValueError("Cove already configured. See live.json.")
    before = json.loads(SHELL.read_bytes())
    original = {"bar": before["bar"], "dock": before.get("dock", {})}
    if "disabledPlugins" in before:
        original["disabledPlugins"] = before["disabledPlugins"]
    fields(prefs, original)
    check_hypr()
    if SHELL.is_symlink() or HYPR.is_symlink() or b"vahid.cove" in HYPR.read_bytes():
        raise ValueError("Existing Cove configuration")
    plan = shortcut_plan()
    path = (CURRENT / "background").resolve(strict=True)
    if options.get("keepWallpaper"):
        prefs["wallpaper"]=str(path)
        validate(prefs)
    backup = Path(tempfile.mkdtemp(prefix="desktop.", dir=SAVE))
    copy = backup / ("original" + path.suffix)
    shutil.copyfile(path, copy)
    shutil.copyfile(SHELL, backup / "shell.json")
    shutil.copyfile(HYPR, backup / "hyprland.lua")
    modes = saved_modes()
    if LAYOUT.is_dir():
        shutil.copytree(LAYOUT, backup / "layouts", symlinks=True)
    record = dict(original=original, shortcuts=plan, theme=(CURRENT / "theme.name").read_text().strip(),
                  wall=str(path), copy=str(copy), icons=run("omarchy", "icons", "current", "--id"),
                  backup=str(backup), modes=modes, layoutRoot=str(LAYOUT), applied={})
    # The shell draws Cove tiles itself. Preserve the system-wide icon set
    # on new installs. Earlier activation records retain their original choice.
    record["coveIcons"] = record["icons"]
    put_assets()
    install_menu()
    change_layout = not options.get("keepLayout") and set(record["modes"]) <= {"default.lua"}
    record["activation"] = {"target": prefs, "layout": change_layout}
    if change_layout:
        record["floating"] = dict(modes)
    atomic(LIVE, encode(record))
    # Omarchy keeps occupied desktops in their previous layout. Preserve explicit
    # per-desktop overrides too, even on a currently empty desktop.
    if change_layout:
        try:
            apply_initial_layout(record)
            change(record, {}, prefs)
        except Exception:
            if record["floating"] != modes:
                restore_modes(record, recovery=True)
            raise
    else:
        change(record, {}, prefs)
    return {"backup": str(backup)}


PROFILE_KEYS = ("studio","autoAppearance","appearance","wallpaper","glass","accentIndex","iconStyle",
                "dockPosition","dockSize","dockScope","hideDock","dockDownloads","dockTrash","dockBadges","indicators",
                "magnification","desktopWidgets","barStyle","windowLayout","downloadsView")


def profile_snapshot():
    values = main("status",{})
    pins = json.loads(SHELL.read_bytes()).get("dock",{}).get("pinned",[])
    return {"values":{k:values.get(k,DEFAULTS.get(k)) for k in PROFILE_KEYS},
            "pins":pins, "focus":run("omarchy-shell","notifications","isDnd")}


def profile_action(record, action, options):
    slot = options.get("slot")
    if slot not in ("Work","Personal","Presentation"):
        raise ValueError("Invalid desktop profile")
    profiles = record.setdefault("profiles",{})
    if action=="profile-save":
        profiles[slot]=profile_snapshot()
        atomic(LIVE,encode(record))
        return {"ok":True}
    if slot not in profiles:
        raise ValueError("Save this profile first")
    return profiles[slot]


def transfer(action, opts, applied):
    path=Path(opts.get("path",""))
    if not path.is_absolute() or path.suffix.lower()!=".json" or path.is_symlink():
        raise ValueError("Choose a local JSON file.")
    if action=="export":
        # Never overwrite an existing file or include shell commands, credentials or bindings.
        values={k:v for k,v in applied.items() if k in DEFAULTS}
        payload=encode({"format":"vahid.cove/1","values":values})
        try:
            fd=os.open(path,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
        except FileExistsError as error:
            raise ValueError("Choose a new file name for the export.") from error
        with os.fdopen(fd,"wb") as file: file.write(payload)
        return {"ok":True}
    if not path.is_file() or path.stat().st_size>131072:
        raise ValueError("Choose a Cove settings export smaller than 128 KiB.")
    data=json.loads(path.read_bytes())
    if not isinstance(data,dict) or data.get("format")!="vahid.cove/1":
        raise ValueError("Unrecognized settings file.")
    changes=split_dock_files(data.get("values"))
    if type(changes) is not dict or set(changes)-DEFAULTS.keys():
        raise ValueError("Unsupported settings in export.")
    return validate(changes)

def recovery_hint(error):
    # Local setup guidance only. The copyable report never includes exception text.
    detail = str(error).lower()
    for tokens, tip in [
        (("alt+tab","shortcut","binding"), "Review bindings in hyprland.lua and its includes. Keep custom shortcuts and resolve the conflict before retrying."),
        (("hyprland","window controls","window settings"), "Compare hyprland.lua with the backup and check hyprctl configerrors."),
        (("bar layout","shell.json","idle timer","dock.","bar."), "Compare the affected shell.json entries with the saved layout. Keep later edits and reopen Settings."),
        (("theme","palette","background","different content"), "Check the selected theme and the two Cove theme folders. Move personal artwork to your backgrounds folder before retrying."),
        (("icon set",),"Check the active icon theme against the saved choice in live.json."),
        (("live.json","desktop mode"),"Keep live.json and its backup together. Use the installed version to restore before reactivating."),
    ]:
        if any(t in detail for t in tokens):
            return tip
    return ""


def support_report():
    # Build from an allowlist, never by filtering logs, arbitrary error text or settings.
    def numeric(value):
        return value if isinstance(value,str) and re.fullmatch(r"[0-9]{1,4}(?:[.\-][0-9]{1,8}){1,4}",value) else "unknown"
    def probe(*args):
        try:
            return run(*args)
        except Exception:
            return ""
    def version():
        try:
            return numeric(json.loads((ROOT/"manifest.json").read_bytes()).get("version"))
        except (ValueError,OSError,AttributeError):
            return "unknown"
    compatibility = "needs review"
    cache = "unknown"
    active = "unknown"
    try:
        info=doctor()
        compatibility = "passed" if info.get("ok") else "needs review"
        cache = info.get("fontCache",{}).get("status")
        if cache not in ("clear","conflict","unavailable"): cache="unknown"
        active = "active" if info.get("active") else "inactive"
    except Exception:
        pass
    hypr=probe("hyprctl","version")
    match=re.match(r"Hyprland (\d+\.\d+\.\d+)\b",hypr)
    rows = ["Cove "+version(), "Omarchy "+numeric(probe("omarchy","version")),
            "Hyprland "+(match[1] if match else "unknown"), "Desktop "+active,
            "Compatibility "+compatibility, "Font cache "+cache]
    return {"report":"\n".join(rows)}


def lock_status():
    import tomllib
    def lock(path):
        return tomllib.loads(path.read_text()).get("lock", {})
    try:
        if (CONFIG / "shell.toml").exists() and lock(CONFIG / "shell.toml"):
            return "User overrides"
        mode = (CURRENT / "theme.name").read_text().strip()
        if mode not in THEMES:
            return "Omarchy theme"
        if lock(CURRENT / "theme/shell.toml") != lock(ROOT / "themes" / mode / "shell.toml"):
            return "Active palette differs from Cove"
        return "Cove Dark" if mode == "cove-dark" else "Cove Light"
    except (OSError, ValueError):
        return "Palette unavailable"


def diagnostics():
    import time
    issues=[]
    start=time.monotonic()
    try:
        info=doctor()
        fonts=info["fontCache"]["status"]
        issues=info["optionalMissing"]
        version=info["omarchy"]
        health="Compatible" if info["active"] else "Desktop mode off"
    except Exception as error:
        version="Unavailable"
        fonts=font_health.inspect(FONT_CACHE)["status"]
        health=str(error)[:150]
    runtime=round(1000*(time.monotonic()-start))
    rows=[["Omarchy",version],["Desktop",health],["Compatibility check",f"{runtime} ms"],
          ["Optional tools",", ".join(issues) or "No missing tools"]]
    rows.append(["Lock screen", lock_status()])
    rows.append(["Font cache", {"clear":"No conflicting index found", "conflict":"Conflicting user index",
                                "unavailable":"Check unavailable"}[fonts], fonts])
    try:
        # The direct parent of a Quickshell Process may be a launcher.
        proc=Path("/proc")/str(os.getppid())
        if "quickshell" in (proc/"comm").read_text() or (proc/"comm").read_text().strip()=="qs":
            status=(proc/"status").read_text()
            rows.append(["Shell memory",re.search(r"VmRSS:\s+([^\n]+)",status)[1]])
    except (OSError,TypeError): pass
    return rows

def main(action, options):
    if action=="font-check": return font_health.inspect(FONT_CACHE)
    if action=="support": return support_report()
    if action=="diagnostics": return diagnostics()
    if action == "doctor":
        return doctor()
    if action == "read":
        return system_options()
    if action == "status":
        # live.json is replaced atomically. Reading it never needs a writable home.
        record=json.loads(LIVE.read_bytes())
        if interrupted(record):
            raise ValueError(INTERRUPTED)
        applied = split_dock_files(record["applied"])
        applied.pop("searchIcon",None)
        validate(applied)
        if not applied:
            raise ValueError("Desktop mode is off")
        options = system_options()
        schema = [{"key": k, "page": v[0], "title": v[1], "range": v[3:]}
                  for k,v in CONTROLS.items() if k in options]
        current=current_wall()
        if current and current != wall(applied, {}):
            applied["wallpaper"] = str(current)
        shell=json.loads(SHELL.read_bytes())
        idle=shell.get("idle",{})
        applied=sync_widget_moves(applied,record["original"],shell["bar"]["layout"])
        applied["barStyle"]=bar_style(shell)
        rows=record["original"].get("menuWidgets",native_rows(unpack_status(shell["bar"]["layout"])["right"],applied))
        return {"studio":{}, **applied, **options, **layouts(), "controls": schema,
                "menuWidgets":list(widget_map(rows)),
                "savedProfiles":list(record.get("profiles",{})),
                "recent":[{"at":row["at"],"keys":list(row["values"])} for row in record.get("history",[])],
                "lockAfter":idle.get("lock",300),"saverAfter":idle.get("screensaver",150)}
    SAVE.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (SAVE / "lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        if action == "repair-fonts":
            return font_health.inspect(FONT_CACHE, repair=True)
        if action == "activate":
            report=doctor()
            if not report["registered"]:
                raise ValueError("Enable the Cove widget on your bar first")
            if report["active"]:
                raise ValueError("Cove is already active")
            return {**enable(options), "active": True}
        if action == "enable":
            return {**enable(), "fontCache":font_health.inspect(FONT_CACHE)}
        record = json.loads(LIVE.read_bytes())
        if "restoreLayouts" in record:
            if action in ("restore", "deactivate", "recover"):
                return finish_restore(record, action)
            raise ValueError(INTERRUPTED)
        if "activation" in record:
            if action == "recover":
                return recover_activation(record)
            raise ValueError(INTERRUPTED)
        old = split_dock_files(record["applied"])
        validate({k:v for k,v in old.items() if k != "searchIcon"})
        if not old:
            raise ValueError("Desktop mode is off")
        if old.get("studio",{}).get("menuOrder"):
            old=sync_widget_moves(old,record["original"],json.loads(SHELL.read_bytes())["bar"]["layout"])
        upgrade = action=="upgrade"
        if action in ("export","import"):
            return transfer(action,options,old)
        profile=None
        if action in ("profile-save","profile-load"):
            result=profile_action(record,action,options)
            if action=="profile-save":
                return result
            profile=result
            action,options="apply",result["values"]
        if action=="history-load":
            row=next((r for r in record.get("history",[]) if r["at"]==options.get("at")),None)
            if not row:
                raise ValueError("History changed. Reopen Settings.")
            values=row["values"]
            if options.get("key"):
                key=options["key"]
                if key not in values: raise ValueError("No matching change")
                values={key:values[key]}
            action,options="apply",values
        if action=="apply-reviewed":
            changes=options["changes"]
            observed=options["observed"]
            # The desktop can change while a settings window is open.
            # Compare only the fields the user touched while holding the write lock.
            current=main("status",{})
            for key,prior in observed.items():
                if key not in changes or key not in current: continue
                actual=current[key]
                if key=="studio":
                    revision=dict(actual)
                    desired=changes[key]
                    for name in set(prior)|set(desired):
                        if prior.get(name)==desired.get(name): continue
                        if prior.get(name)!=actual.get(name):
                            raise ValueError("Customization changed in another window. Reopen Settings.")
                        if name in desired: revision[name]=desired[name]
                        else: revision.pop(name,None)
                    changes[key]=revision
                elif actual!=prior and not (type(actual) in (float,int) and type(prior) in (float,int)
                                            and abs(actual-prior)<.00051):
                    raise ValueError("A setting changed in another window. Reopen Settings before applying.")
            action,options="apply",changes
        if action=="customize":
            action,options="apply",{"studio":{**old.get("studio",{}),**options}}
        if action == "upgrade":
            action,options = "apply",{}
        if action == "apply":
            changes = validate(split_dock_files(options)).copy()
            if changes.get("autoAppearance"):
                changes["appearance"]=int(not 7<=datetime.now().hour<19)
            # 0.6 kept the native power panel, so its shortcut was never recorded.
            if "compactStatus" not in old and changes.get("compactStatus"):
                panels = record.setdefault("shortcuts", {}).setdefault("panels", [])
                if "battery" not in panels and "battery" in shortcut_plan(active=True)["panels"]:
                    panels.append("battery")
            if "barBackground" in changes:
                changes.setdefault("barStyle",1 if changes.pop("barBackground") else 0)
            if "barStyle" in changes:
                old={**old,"barStyle":bar_style(json.loads(SHELL.read_bytes()))}
                old.pop("barBackground",None)
            if "wallpaper" in changes or (old["wallpaper"] == FOLLOW_APPEARANCE and "appearance" in changes):
                current = current_wall()
                if isinstance(changes.get("wallpaper"), str):
                    if changes["wallpaper"] not in {r["path"] for r in catalog(current)}:
                        raise ValueError("Wallpaper unavailable. Refresh Wallpaper.")
                # An external selection suspends the pair until explicitly selected again.
                if current and current != wall(old, {}):
                    old = {**old, "wallpaper": str(current)}
            if "lockAfter" in changes or "saverAfter" in changes:
                idle=json.loads(SHELL.read_bytes()).get("idle",{})
                saved=record["original"].setdefault("idle",{})
                for key,field in (("lockAfter","lock"),("saverAfter","screensaver")):
                    if key in changes:
                        if key in old: old={**old,key:idle.get(field,old[key])}
                        elif field in idle: saved[field]=idle[field]
            choices = {k: changes.pop(k) for k in ("windowLayout", "defaultLayout") if k in changes}
            new = {**old, **changes}
            new.pop("searchIcon",None)
            change(record, old, new, choices, profile, upgrade)
            if upgrade:
                return {"ok": True, "fontCache":font_health.inspect(FONT_CACHE)}
            return {"ok": True}
        if action in ("restore","deactivate","recover"):
            committed = change(record, old, {}, recovery=action=="recover")
            return finish_restore(committed, action)
        raise ValueError("Unknown command")


if __name__ == "__main__":
    try:
        print(json.dumps(main(sys.argv[1], json.loads(sys.argv[2]) if len(sys.argv) > 2 else {})))
    except Exception as error:
        print(json.dumps({"error": str(error)[:250], "hint": recovery_hint(error)}))
        sys.exit(1)
