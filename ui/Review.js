.pragma library
.import "MenuModel.js" as Icons

// The stored object is sparse. Returning a new flag to its implicit value
// should leave the original record alone, including any explicit defaults.
const defaults = {
    plainInput:false, nativeMonitor:false, nativeCrashes:false,
    reduceMotion:false, adaptive:true, attention:true, solid:false, contrast:false, presentation:false,
    stage:false, desktopFiles:false, stacks:false, recentApps:false, globalMenu:false, collapseTray:false,
    calendarWidget:true, mediaWidget:true, clockWidget:false, batteryWidget:false, resources:false, agenda:false,
    hideDelay:380, slideMs:170, waveMs:130, motionMs:265, panelGlass:65, widgetGlass:76
}
function cleaned(before,after) {
    if (before===after) return after
    const copy=Object.assign({},after)
    for (const key of Object.keys(copy)) {
        if (key in before) continue
        if (copy[key]===defaults[key] || (typeof copy[key]==="object" && !Object.keys(copy[key]).length))
            delete copy[key]
    }
    return copy
}
const labels={
    plainInput:"Plain language label", nativeMonitor:"Original System Monitor", nativeCrashes:"Keep crash banners",
    accentIndex:"Accent color", highlight:"Text highlight color", compactStatus:"Cove status icons",
    desktopWidgets:"Desktop widgets", hideDock:"Automatically hide the Dock", hideDelay:"Dock hide delay",
    attention:"Bounce for attention", waveMs:"Magnification duration", motionMs:"Minimize duration",
    slideMs:"Slide duration", activeAlpha:"Active window opacity", dockScope:"Open windows",
    windowLayout:"Current workspace", defaultLayout:"Default layout", barStyle:"Menu bar background",
    downloadsView:"Downloads stack", menuOrder:"Menu bar order", menuModes:"Menu bar",
    lockAfter:"Lock screen", saverAfter:"Start screen saver", tools:"Control Center shortcuts",
    shortcuts:"Cove shortcuts", corners:"Hot corners", names:"Desktop name", walls:"Desktop wallpaper",
    rules:"Window position", notices:"Notifications", groups:"Stage group", assign:"Desktop",
    pair:"Automatic wallpaper", icons:"Custom icon", positions:"Widget position", tap:"Tap to click",
    dockGlass:"Dock density", panelGlass:"Panel density", widgetGlass:"Widget density",
    left:"Left-handed mouse", padNatural:"Trackpad natural scrolling", natural:"Mouse natural scrolling",
    noticeBodies:"Notification previews", noticeHistory:"Notification history", glass:"Liquid Glass",
    autoAppearance:"Automatic appearance", time24:"24-hour clock", seconds:"Clock seconds"
}
const items={settings:"Settings",soundIcon:"Sound",displayIcon:"Display",wifi:"Wi-Fi",controls:"Control Center",
    record:"Screen recording",control:"Control Center",tl:"Top left",tr:"Top right",bl:"Bottom left",
    br:"Bottom right",overview:"Mission Control",day:"Light",night:"Dark",full:"Full screen"}
const choices={
    appearance:["Light","Dark"],dockScope:["Current workspace","All workspaces"],dockPosition:["Bottom","Left","Right"],
    barStyle:["Transparent","Frosted","Opaque"],wallpaper:["Gold","Lake","Coast","Arc Light","Arc Dark","Follow Appearance"],
    windowLayout:["Tiling","Floating","Scrolling"],defaultLayout:["Tiling","Floating","Scrolling"],
    iconStyle:["Default","Dark","Clear","Tinted"],downloadsView:["Grid","Fan"],
    scrollBars:["Automatically","While scrolling","Always"]
}
function pretty(key) {
    return items[key] || key.replace(/([a-z])([A-Z])/g,"$1 $2").replace(/^./,s=>s.toUpperCase())
}
function icon(key) {
    return key.startsWith("c:") ? pretty(key.slice(2)) : Icons.title(key)
}
function describe(key,value,colors) {
    if (value===undefined) value=defaults[key]
    if (value===undefined || value==="") return "Default"
    if (typeof value==="boolean") return value ? "On" : "Off"
    if (key==="menuOrder") return value.map(icon).join("  ·  ")
    if (key==="tools" || key==="status") return value.map(pretty).join("  ·  ")
    if (Array.isArray(value)) return value.join(", ")
    if (key==="accentIndex" || key==="highlight") return colors[value]
    if (["dockSize","glass","magnification"].includes(key)) return Math.round(value*100)+"%"
    if (["panelGlass","dockGlass","widgetGlass"].includes(key)) return value+"%"
    if (["hideDelay","slideMs","motionMs","waveMs"].includes(key)) return value+" ms"
    if (key==="saverAfter" || key==="lockAfter") return value===0 ? "Never" : value%60 ? value+" sec" : value/60+" min"
    if (["menuModes","corners","rules","notices","shortcuts"].includes(key)) return pretty(String(value))
    return choices[key]?.[value] ?? String(value)
}
function entry(key,subkey) {
    if (key==="menuModes") return icon(subkey)
    if (key==="walls" || key==="names") return "Desktop "+subkey
    return ["pair","corners","shortcuts"].includes(key) ? pretty(subkey) : subkey
}
