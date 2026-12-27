"""Portable Cove preferences. Keys describe data only, never executable commands."""
from pathlib import Path
import json
import re

FLAGS = set("presentation recentApps attention adaptive reduceMotion contrast solid stage desktopFiles stacks collapseTray globalMenu clockWidget batteryWidget resources agenda calendarWidget mediaWidget nativeMonitor plainInput nativeCrashes".split())
NUMBERS = {"hideDelay":1500, "slideMs":500, "motionMs":600, "waveMs":300, "dockGlass":100, "widgetGlass":100, "panelGlass":100}
CHOICES = {
    "corners": ("off","overview","apps","desktop","settings","control"),
    "shortcuts": ("off", *("F"+str(n) for n in range(1,13))),
    "rules": ("off","left","right","tl","tr","bl","br","zoom","full"),
    "notices": ("default","silent","private","hidden"),
}
KEYS = {"corners":{"tl","tr","bl","br"}, "shortcuts":{"overview","apps","desktop","control"}}
LISTS = {"status":set("settings bluetooth soundIcon displayIcon battery wifi".split()),
         "tools":set("record reminder clipboard energy appearance settings bluetooth display wifi sound".split())}

def check(ok):
    if not ok: raise ValueError("Invalid Cove customization")

def validate(data):
    check(type(data) is dict and len(json.dumps(data))<=48000)
    for k,v in data.items():
        if k in FLAGS:
            check(type(v) is bool)
        elif k in NUMBERS:
            check(type(v) is int and 0<=v<=NUMBERS[k])
        elif k in ("menuOrder","menuModes"):
            check(isinstance(v,list if k=="menuOrder" else dict) and len(v)<=320)
            for key in v:
                check(isinstance(key,str) and re.fullmatch(r"(?:c:(?:wifi|bluetooth|displayIcon|soundIcon|battery|clock|settings|controls)|t:[^\x00-\x1f]{1,200}|w:[^\x00-\x1f]{1,200}:[1-9][0-9]{0,3})",key))
                if k=="menuModes":
                    check(key!="c:controls" and v[key] in ("pinned","drawer","hidden"))
            if k=="menuOrder": check(len(v)==len(set(v)))
        elif k in LISTS:
            check(isinstance(v,list) and len(v)==len(set(v))==6 and set(v)<=LISTS[k])
        elif k=="favorites":
            check(isinstance(v,list) and all(type(i) is int and 0<=i<=45 and i!=21 for i in v) and len(v)==len(set(v)))
        elif k=="order":
            check(isinstance(v,list) and len(v)<=100 and all(type(i) is int and 0<i<=9999 for i in v) and len(v)==len(set(v)))
        elif k in ("accent","dockAccent","panelAccent"):
            check(v=="" or isinstance(v,str) and re.fullmatch("#[0-9a-fA-F]{6}",v))
        elif k in CHOICES or k in ("icons","walls","names","assign","groups","positions","pair"):
            check(isinstance(v,dict))
            for key,val in v.items():
                check(isinstance(key,str) and re.fullmatch(r"[^\x00-\x1f]{1,200}",key) and key not in ("__proto__","constructor","prototype"))
                if k in KEYS: check(key in KEYS[k])
                if k in ("walls","names"): check(re.fullmatch("[1-9][0-9]{0,3}",key))
                if k in CHOICES: check(val in CHOICES[k])
                elif k=="positions": check(isinstance(val,list) and len(val)==4 and all(type(n) is int and 0<=n<=65535 for n in val))
                elif k=="assign": check(type(val) is int and 1<=val<=9999)
                elif k in ("icons","walls","pair"):
                    if k=="pair": check(key in ("day","night"))
                    check(isinstance(val,str) and len(val)<4096 and "\0" not in val and Path(val).is_absolute()
                          and Path(val).suffix.lower() in (".png",".jpg",".jpeg",".webp",".svg",".bmp"))
                else: check(isinstance(val,str) and re.fullmatch(r"[^\x00-\x1f]{1,48}",val))
        else:
            raise ValueError("Unknown Cove customization")
    return data

def shortcuts(data):
    return {action:key for action,key in data.get("studio",{}).get("shortcuts",{}).items() if key!="off"}

def conflicts(old,new,binds):
    previous=shortcuts(old)
    wanted=shortcuts(new)
    if len(set(wanted.values()))!=len(wanted): raise ValueError("Two Cove actions use the same shortcut.")
    check(isinstance(binds,list))
    for b in binds:
        if not isinstance(b,dict): continue
        key=str(b.get("key","")).upper()
        if b.get("modmask")==65 and key in wanted.values() and not b.get("submap"):
            if not any(k==key and b.get("description")=="Cove "+action.title() for action,k in previous.items()):
                raise ValueError("Super + Shift + "+key+" is already assigned.")
