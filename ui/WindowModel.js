// Only ordinary mapped application windows. A minimized window belongs to
// its source desktop, even though its current workspace is special.
function origin(client) {
    const tag = client.lastIpcObject?.tags?.slice().reverse().find(t=>/^omarchy-minimized-from-[1-9][0-9]*$/.test(t))
    return tag ? Number(tag.split("-").pop()) : -1
}
function address(client) {
    const raw = String(client?.address || "").replace(/^0x/,"")
    return /^[0-9a-f]+$/i.test(raw) ? "0x"+raw : ""
}
function workspace(client) {
    return client.workspace?.name === "special:minimized" ? origin(client) : client.workspace?.id
}
function visible(client, current, all) {
    const w=client.wayland, ipc=client.lastIpcObject
    const minimized=client.workspace?.name==="special:minimized"
    if (!client.workspace || !address(client) || ipc?.mapped===false ||
        (!minimized && (client.workspace.id<1 || w?.parent || ipc?.hidden))) return false
    if (!(w?.appId || ipc?.class)) return false
    return all || workspace(client)===current || (minimized && origin(client)<0) || !!ipc?.pinned
}
function isSettings(client) {
    return (client.wayland?.appId || client.lastIpcObject?.class)==="org.quickshell" &&
        (client.title || client.wayland?.title || client.lastIpcObject?.title)==="Cove System Settings"
}
function settingsClient(clients,pid,screen) {
    const matches=clients.filter(t=>isSettings(t) && address(t) &&
        (!t.lastIpcObject?.pid || t.lastIpcObject.pid===pid))
    return matches.find(t=>t.activated) || matches.find(t=>t.monitor?.name===screen) ||
        (matches.length===1 ? matches[0] : null)
}
function selector(client) {
    const addr=address(client)
    return addr ? 'window = "address:'+addr+'"' : ""
}
function commands(client,action,screen) {
    const target=selector(client)
    if (!target) return []
    if (action==="zoom" || action==="full")
        return ['hl.dsp.window.fullscreen({ '+target+', mode = "'+(action==="zoom"?"maximized":"fullscreen")+'", action = "toggle" })']
    if (!screen || !["left","right","tl","tr","bl","br"].includes(action)) return []
    const r=client.monitor?.lastIpcObject?.reserved || [0,0,0,0]
    if (![screen.x,screen.y,screen.width,screen.height].every(Number.isFinite) ||
        r.length!==4 || !Array.from(r).every(v=>Number.isFinite(v) && v>=0)) return []
    const w=screen.width-r[0]-r[2], h=screen.height-r[1]-r[3]
    const half=action.length>2
    const x=screen.x+r[0]+(action==="right" || action.endsWith("r") ? Math.floor(w/2) : 0)
    const y=screen.y+r[1]+(action.startsWith("b") ? Math.floor(h/2) : 0)
    const width=Math.floor(w/2)-12, height=Math.floor(half?h:h/2)-12
    if (![x,y,width,height].every(Number.isFinite) || width<1 || height<1) return []
    const result=[]
    const full=client.lastIpcObject?.fullscreen
    if (full) result.push('hl.dsp.window.fullscreen({ '+target+', mode = "'+(full>=2?"fullscreen":"maximized")+'", action = "unset" })')
    result.push('hl.dsp.window.float({ '+target+', action = "on" })')
    for (const [command,a,b] of [["resize",width,height],["move",Math.round(x)+6,Math.round(y)+6]])
        result.push("hl.dsp.window."+command+"({ "+target+", x = "+a+", y = "+b+", relative = false })")
    return result
}
function byRecency(members,history) {
    function rank(t) {
        const index=history.indexOf(t.address)
        return t.activated ? -1 : index<0 ? history.length : index
    }
    return members.slice().sort((a,b)=>rank(a)-rank(b))
}
function nextSpace(current,ids) {
    const first = 1+10*Math.floor((Math.max(1,current)-1)/10)
    for (let id=first;id<first+10;id++) if (!ids.includes(id)) return id
    return 0
}
