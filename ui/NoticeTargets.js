.pragma library
.import "file:///usr/share/omarchy/shell/plugins/notifications/Security.js" as Security
.import "file:///usr/share/omarchy/shell/plugins/notifications/Detect.js" as Detect
.import "file:///usr/share/omarchy/shell/plugins/notifications/Markup.js" as Markup

// Only resolve the selected message. An archived command is never executable
// here, and Omarchy's invokeLast cannot address a particular row.
function destination(row) {
    const args=Security.parseExecArgv(row.execArgv) || []
    if (row.app==="Cove" && (row.summary==="Some apps may show missing text" ||
            JSON.stringify(args)===JSON.stringify(["omarchy-shell","coveSettings","show","checks"])))
        return {kind:"checks"}

    if (args.length===2 && args[0]==="xdg-open") {
        const url=Security.safeExternalUrl(args[1])
        if (url) return {kind:"url",url}
        const path=Security.localImagePath(args[1])
        if (row.app==="omasnap" && /\/screenshot-[^/]+\.(png|jpe?g|webp)$/i.test(path))
            return {kind:"screenshot",path}
    }

    const text=Markup.decodeEntities(row.body || "")
    const anchor=/<a\s+[^>]*?\bhref\s*=\s*["']([^"']+)["']/i.exec(text)
    const link=(anchor && Security.safeExternalUrl(anchor[1])) ||
               Detect.links(String(row.summary || "")+"\n"+text)[0]
    if (link) return {kind:"url",url:link}

    const origin=Markup.isBrowser(row.app) ? Security.canonicalHostname(row.source) : ""
    if (origin) return {kind:"url",url:"https://"+origin+"/"}
    return {kind:"sender",app:row.app,icon:row.appIcon,pid:row.senderPid}
}

function senderWindow(target,windows) {
    const available=windows.filter(w=>!!w.wayland)
    const pid=Number(target.pid)
    const exact=pid>0 && available.find(w=>w.lastIpcObject?.pid===pid)
    if (exact) return exact.wayland
    const names=[target.icon,target.app].map(name=>String(name || "").toLowerCase().replace(/\.desktop$/,"")).filter(Boolean)
    const match=available.find(w=>[w.wayland.appId,w.lastIpcObject?.class].some(id=>id && names.includes(String(id).toLowerCase())))
    return match?.wayland || null
}
