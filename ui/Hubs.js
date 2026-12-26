.pragma library

// Keep 0–17 stable for IPC, history and existing shortcuts.
const pages = [
    ["home","Overview","","#288bea","dashboard machine quick settings"],
    ["monitor","Activity Monitor","","#34ac72","cpu temperature ram memory traffic sensors disk io processes usage"],
    ["health","System Health","","#ef8056","sentinel warnings fonts storage failed units alerts"],
    ["favorites","Favorites","","#eb9a23","starred pinned"],
    ["defaults","Default Apps","","#3386ef","browser editor terminal dictation open files pdf image video mime"],
    ["region","Language & Region","","#448de6","locale formats timezone edition"],
    ["spaces","Workspaces","","#7864d5","desktops names wallpaper assignments layout windows"],
    ["capture","Capture & Sharing","","#e94f58","camera webcam screenshot screen recording qr text"],
    ["hardware","Hardware","","#737985","computer cpu motherboard firmware memory bios processor"],
    ["drivers","Drivers & Firmware","","#92949c","gpu kernel graphics wifi audio bluetooth"],
    ["disks","Storage","","#26a5bb","disks drives filesystem mount free space"],
    ["network","Network","","#368bf2","ethernet wifi vpn dns hotspot hostname speed test"],
    ["idle","Lock Screen","","#3581dc","idle lock suspend battery limit saver sleep"],
    ["agents","AI & Agents","","#a453c8","agentic mcp codex claude model"],
    ["startup","Login Items","","#34ad74","autostart applications background launch startup"],
    ["software","Apps & Software","","#359ef2","packages install remove updates games development"],
    ["hooks","Hooks","","#7c62cc","automation scripts events"],
    ["system","Software Update","","#81818d","system release channel kernel environment snapshots history"],
    ["tweaks","System Behavior","","#707783","tweaks animations hardware touchscreen crash capture toggles"],
    ["export","Transfer Settings","","#3c9bcc","omafile import export backup markdown profiles"],
    ["accounts","Users & Accounts","","#848896","login user password git groups"],
    ["security","Privacy & Security","","#458ae3","fingerprint fido2 secure boot ssh firewall encryption"],
    ["services","Services","","#707d90","systemd user units server"],
    ["directory","Omarchy","","#7574dc","menu settings setup directory all options"],
    ["outputs","Display Modes","","#1a98e9","monitors resolution rotation refresh scale layout"],
    ["style","Fonts & Themes","","#ef655d","theme icons typography mono typeface branding"],
    ["bindings","Shortcuts & Input","","#80818a","keys keyboard bindings language input methods"],
    ["plugins","Plugins","","#9066df","shell extensions widgets plugin manager"]
]
function meta(i) { return pages[i-18] }
function matches(i,term) {
    const row=meta(i)
    return !!row && row[4].includes(term)
}
