"""Read an active app's optional DBusMenu. Never execute a menu label as a command."""
import json
import sys

def caption(props):
    return str(props.get("label","")).replace("__","\0").replace("_","").replace("\0","_").strip()[:90]

def allowed(item,expected,properties):
    return bool(expected and item>0 and len(properties)==1 and properties[0][0]==item
                and caption(properties[0][1])==expected
                and properties[0][1].get("enabled",True) and properties[0][1].get("visible",True)
                and properties[0][1].get("type")!="separator"
                and properties[0][1].get("children-display")!="submenu")

def children(layout):
    rows=[]
    for item,props,sub in layout[2]:
        if not props.get("visible",True) or props.get("type")=="separator": continue
        label=caption(props)
        shortcut=next(iter(props.get("shortcut") or []),[])
        keys="+".join("Ctrl" if part=="Control" else str(part) for part in shortcut[:5])[:36]
        mark=""
        if props.get("toggle-state")==1:
            mark="● " if props.get("toggle-type")=="radio" else "✓ "
        if label:
            rows.append(dict(id=item,label=label,mark=mark,shortcut=keys,enabled=props.get("enabled",True),
                             submenu=bool(sub or props.get("children-display")=="submenu")))
    return rows[:160]

def request(pid, command, item, expected, label):
    from gi.repository import Gio, GLib
    bus=Gio.bus_get_sync(Gio.BusType.SESSION,None)
    def call(service,path,interface,method,args=None):
        return bus.call_sync(service,path,interface,method,args,None,Gio.DBusCallFlags.NO_AUTO_START,350,None).unpack()
    reg="com.canonical.AppMenu.Registrar"
    menus=call(reg,"/com/canonical/AppMenu/Registrar",reg,"GetMenus")[0]
    matches=set()
    for _,owner,path in menus[:96]:
        if not owner.startswith(":"): continue
        try:
            actual=call("org.freedesktop.DBus","/org/freedesktop/DBus","org.freedesktop.DBus","GetConnectionUnixProcessID",GLib.Variant("(s)",(owner,)))[0]
            if actual==pid: matches.add((owner,path))
        except GLib.Error: continue
    if len(matches)!=1: return {}
    owner,path=matches.pop()
    identity=owner+path
    if expected and identity!=expected: return {}
    def menu(method,args): return call(owner,path,"com.canonical.dbusmenu",method,args)
    fields=["label","visible","enabled","type","children-display","shortcut","toggle-type","toggle-state"]
    if command=="click":
        if not expected or item<=0: return {}
        properties=menu("GetGroupProperties",GLib.Variant("(aias)",([item],fields)))[0]
        if not allowed(item,label,properties): return {}
        menu("Event",GLib.Variant("(isvu)",(item,"clicked",GLib.Variant("i",0),0)))
        return {}
    if item: menu("AboutToShow",GLib.Variant("(i)",(item,)))
    _,layout=menu("GetLayout",GLib.Variant("(iias)",(item,1,fields)))
    return dict(identity=identity,items=children(layout))

if __name__=="__main__":
    try: result=request(int(sys.argv[1]),sys.argv[2],int(sys.argv[3]),sys.argv[4],sys.argv[5])
    except Exception: result={}
    print(json.dumps(result))
