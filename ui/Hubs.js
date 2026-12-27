.pragma library

// Keep 0–17 stable for IPC, history and existing shortcuts.
const pages = [
    [],
    ["monitor","Activity Monitor","","#34ac72","cpu temperature ram memory traffic sensors disk io processes usage"],
    ["health","System Health","","#ef8056","sentinel warnings fonts storage failed units alerts"],
    [],
    ["defaults","Default Apps","","#3386ef","browser editor terminal dictation open files pdf image video mime"],
    ["region","Language & Region","","#448de6","locale formats timezone edition"],
    ["spaces","Workspaces","","#7864d5","active desktops windows monitors"],
    ["capture","Camera & Capture","","#e94f58","camera webcam screenshot screen recording pictures videos"],
    ["hardware","About","","#737985","computer cpu motherboard firmware memory bios processor"],
    ["drivers","Drivers & Firmware","","#92949c","gpu kernel graphics wifi audio bluetooth"],
    ["disks","Storage","","#26a5bb","disks drives filesystem mount free space"],
    ["network","Network","","#368bf2","ethernet vpn dns hostname"],
    ["idle","Sleep & Charging","","#3581dc","suspend battery limit screen saver sleep"],
    ["agents","AI & Agents","","#a453c8","agentic mcp codex claude model"],
    ["startup","Login Items","","#34ad74","autostart applications background launch startup"],
    ["software","Apps","","#359ef2","applications"],
    ["hooks","Hooks","","#7c62cc","automation scripts events"],
    ["system","Versions & Update History","","#81818d","software updates system release channel kernel environment history"],
    ["tweaks","System Behavior","","#707783","tweaks animations hardware touchscreen crash capture toggles"],
    ["export","Backups & Recovery","","#3c9bcc","return to omarchy restore import export backup markdown"],
    ["accounts","Users & Accounts","","#848896","login user password git groups"],
    ["security","Privacy & Security","","#458ae3","privacy presentation mode sharing"],
    ["services","Services","","#707d90","systemd user units server"],
    [],
    ["outputs","Monitor Layout","","#1a98e9","monitors resolution rotation refresh scale layout"],
    ["style","Fonts, Icons & Themes","","#ef655d","font typeface icons theme color preview"],
    ["bindings","Layouts & Input","","#80818a","keys keyboard bindings language input methods"],
    ["plugins","Plugins","","#9066df","shell extensions widgets plugin manager"],
    ["motion","Dock Animation","","#737985","delay duration bounce magnification recent apps"],
    ["glass","Glass & Contrast","","#2688ed","tint transparency increase contrast custom colors accents density"],
    ["rules","Per-App Settings","","#845eda","stage manager groups icons window position badges notifications"],
    ["corners","Desktops & Hot Corners","","#408de4","names wallpaper day night workspace"],
    ["widgets","Widgets & Files","","#2688ed","weather calendar up next stacks desktop files"],
    ["tools","Control Center","","#737985","shortcuts application menus tray drawer"],
    ["keys","Cove Shortcuts","","#737985","super shift hotkeys bindings"],
    ["profiles","Desktop Profiles","","#737985","work personal presentation undo changes history"],
    ["packages","Package Counts","","#bc8446","installed packages software pacman"],
    ["protection","Security Services","","#458ae3","firewall fingerprint ssh lockdown"],
    ["checks","Cove Checks","","#368bf2","diagnostic report repair font cache"]
]

// IDs are stable across upgrades. Only these groups are navigation destinations.
const groups = [[10,11,29,15],[7,8,0,1,12,2,6,3],[14,13],[9,4,5],[33,39,17]]
const owners = [].concat(...groups)
const details = {
    7: [[26,35,28],[23,32,38],[53,36]],
    0: [[47,43]],
    1: [[46,50,49]],
    2: [[51]],
    6: [[24]],
    9: [[52,44]],
    12: [[42]],
    15: [[30]],
    33: [[22,48,54],[45,31,34]],
    39: [[55,25]],
    17: [[56,37],[19,20,27,40]]
}
function meta(i) { return pages[i-18] }
function owner(i) {
    if (owners.includes(i)) return i
    for (const id of owners)
        if (details[id]?.some(group=>group.includes(i))) return id
    return i===16 ? 1 : 7
}
const keywords = [
    "accent colors dark light glass blur","dock size magnification autohide position windows pins trash downloads mission control",
    "clock seconds tray date 24-hour battery percentage status icons",
    "background arc dark light follow appearance","natural scrolling speed","tap drag natural scrolling",
    "tiling floating layout gaps corners borders shadows","computer","opacity reduce motion dimming",
    "keyboard shortcuts keybindings repeat","wifi wireless ssid","devices pairing","brightness night light",
    "volume microphone","focus do not disturb","power battery lock screen idle sleep screen saver stay awake"
]
function normalize(value) {
    return value.toLowerCase().replace(/wi[-‑ ]?fi/g,"wifi").replace(/[^a-z0-9]+/g," ").trim()
}
function results(term,names,controls) {
    const query=normalize(term)
    if (!term.trim()) return owners
    if (!query) return []
    const hits=[]
    function rank(id) {
        const name=normalize(names[id])
        const words=keywords[id] || meta(id)?.[4] || ""
        function word(text) { return (" "+text+" ").includes(" "+query+" ") }
        const score=name===query ? 0 : word(name) ? 1 :
            word(normalize(words)) || controls.some(c=>c.page===id && normalize(c.title)===query) ? 2 :
            name.includes(query) || normalize(words).includes(query) || controls.some(c=>c.page===id && normalize(c.title).includes(query)) ? 3 : 4
        if (score<4) hits.push({id,score})
    }
    for (const id of owners) {
        rank(id)
        for (const group of details[id] || []) group.forEach(rank)
    }
    return hits.sort((a,b)=>a.score-b.score || Number(owners.includes(b.id))-Number(owners.includes(a.id))).map(hit=>hit.id)
}
