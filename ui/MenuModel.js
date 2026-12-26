// The order and modes use stable IDs. Never save tooltip text, device names,
// image URLs, D-Bus service names or the contents of another plugin's settings.
const devices=["settings","bluetooth","displayIcon","soundIcon","battery","wifi"]
function trayKey(item) {
    const id=String(item?.id || "").trim()
    if (!id || id.length>200 || /[\x00-\x1f]/.test(id)) return ""
    return "t:"+id
}
function fullOrder(config,widgets,apps) {
    const order=config.menuOrder || []
    const keys=new Set(order.filter(k=>!k.startsWith("w:") || widgets.includes(k)))
    const incoming=[]
    for (const key of widgets) keys.add(key)
    for (const item of apps) {
        const key=trayKey(item)
        if (key && !keys.has(key)) { incoming.push(key); keys.add(key) }
    }
    for (const key of Object.keys(config.menuModes || {})) if (key.startsWith("t:")) keys.add(key)
    for (const key of config.status || devices) keys.add("c:"+key)
    keys.add("c:controls")
    keys.add("c:clock")
    const all=Array.from(keys)
    if (!order.length || !incoming.length) return all
    // Keep an explicitly positioned last icon at the end on a new arrival.
    const rest=all.filter(k=>!incoming.includes(k))
    const last=rest.indexOf("c:controls")
    rest.splice(Math.max(0,Math.min(last,rest.length-1)),0,...incoming)
    return rest
}
function mode(key,config) {
    if (key==="c:controls") return "pinned"
    return config.menuModes?.[key] || (key.startsWith("t:") && config.collapseTray ? "drawer" : "pinned")
}
function move(keys,from,to) {
    const next=keys.slice()
    if (from>=0 && from<next.length && to>=0 && to<next.length) next.splice(to,0,next.splice(from,1)[0])
    return next
}
function title(key) {
    const raw=key.startsWith("w:") ? key.slice(2,key.lastIndexOf(":")) : key.slice(2)
    if (key.startsWith("t:")) {
        const name=raw.replace(/_status_icon_1$/i,"").replace(/_/g," ")
        return name.slice(0,1).toUpperCase()+name.slice(1)
    }
    if (!key.startsWith("w:")) return raw
    const name=raw.split(".").pop().replace(/[-_]/g," ").replace(/\b[a-z]/g,c=>c.toUpperCase())
    const n=key.slice(key.lastIndexOf(":")+1)
    return name+(n==="1" ? "" : " ("+n+")")
}
function entries(config,slot,owner,apps,compact,section="mixed") {
    const assigned=slot ? new Set(slot) : null
    const result=[]
    const all=fullOrder(config,[],apps)
    for (const key of all) {
        if (key.startsWith("c:") && !compact && !["c:controls","c:settings","c:clock"].includes(key)) continue
        const state=mode(key,config)
        if (state==="hidden") continue
        if (section==="pinned" && state==="drawer") continue
        if (section==="drawer" && state!=="drawer") continue
        // New arrivals use the owner of their section until explicitly placed.
        if (section==="mixed" && state==="drawer") {
            if (!owner) continue
        } else if (assigned && !assigned.has(key) &&
                   (!owner || !key.startsWith("t:") || (config.menuOrder || []).includes(key))) continue
        if (key.startsWith("t:")) {
            for (const item of apps) if (trayKey(item)===key) result.push({key,item,state})
        } else result.push({key,state})
    }
    return result
}
