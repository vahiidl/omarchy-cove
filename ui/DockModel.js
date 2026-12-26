function appKey(id,defaults,pins) {
    if (pins.includes(id)) return id
    for (const role of ["omarchy-browser","omarchy-terminal"])
        if (defaults[role] === id && pins.includes(role)) return role
    return id
}
function action(windows,workspace) {
    if (!windows.length) return { action:"launch" }
    const active = windows.find(w => w.active && !w.minimized)
    if (active) return { action:"minimize", address:active.address }
    const w = windows.find(w=>w.minimized && w.origin===workspace) ||
              windows.find(w=>w.workspace===workspace) || windows[0]
    return {action:w.minimized ? "restore" : "focus", address:w.address}
}
function mode(visibility,full,occupied) {
    if (full >= 2 || visibility==="off") return "off"
    return visibility==="hidden" || (visibility==="first-app" && occupied) ? "auto" : "reserve"
}

// Qt may wrap a delegate's JS object or rebuild it when focus changes.
function iconIndex(items,id) {
    return id ? items.findIndex(item=>item.id===id) : -1
}
function slotAt(position,slot,count) {
    return Math.max(0,Math.min(count-1,Math.floor((position-10)/slot)))
}
function overlayPoint(edge,sw,sh,width,height,reserved,x,y) {
    const vertical=edge==="left" || edge==="right"
    const left=vertical ? (edge==="right" ? sw-width : 0) : Math.min(reserved[0],Math.max(0,sw-width))
    const top=vertical ? Math.min(reserved[1],Math.max(0,sh-height)) : (edge==="bottom" ? sh-height : 0)
    return {x:left+x,y:top+y}
}
function wave(distance) {
    return Math.abs(distance)>=1.9 ? 0 : (1+Math.cos(Math.PI*distance/1.9))/2
}
function push(distance) {
    return Math.abs(distance)>=1.65 ? Math.sign(distance) : Math.sin(distance*Math.PI/3.3)
}

// AppTile's visible face spans 240 of its 256 canvas pixels. Center the dot
// in the remaining space between that face and the inside of the 1px rim.
function indicatorInset(thickness,iconSize,shift) {
    const gap=(thickness-iconSize*240/256)/2+shift
    return Math.round((gap+1)/2)
}

// Keep the visual order across window focus changes. Apps is a synthetic
// launcher, so its slot lives in Cove and never goes into Omarchy's pins.
function ordered(items, order) {
    if (!order.length) return items
    const available = new Map(items.map(item=>[item.id,item]))
    const result = []
    for (const id of order) {
        if (available.has(id)) result.push(available.get(id))
        available.delete(id)
    }
    return result.concat(Array.from(available.values()))
}

function move(ids, from, to) {
    const next = ids.slice()
    next.splice(to,0,next.splice(from,1)[0])
    return next
}

function drop(ids, pins, from, to, launchable) {
    if (from===to || from<0 || to<0 || from>=ids.length || to>=ids.length) return null
    const order = move(ids,from,to)
    const shown = new Set(ids)
    const keep = new Set(pins)
    const id = ids[from]
    // Dragging a running launcher into the pinned row keeps it there.
    if (launchable && id!=="cove-launchpad" && order.slice(to+1).some(key=>keep.has(key)))
        keep.add(id)
    const visible = order.filter(key=>keep.has(key))
    const appsIndex = order.slice(0,order.indexOf("cove-launchpad")).filter(key=>keep.has(key)).length
    // Preserve unavailable desktop entries and their relative positions.
    let cursor = 0
    const next = pins.map(key=>shown.has(key) ? visible[cursor++] : key)
    return { order, appsIndex, pins:next.concat(visible.slice(cursor)) }
}

// A launcher owns the first top-level window. Additional windows get
// independent targets. Their addresses are never saved as desktop IDs.
function expand(groups) {
    const extra=[]
    for (const app of groups) {
        for (const w of app.windows.slice(1))
            extra.push({id:"window:"+w.address,appKey:app.id,icon:app.icon,name:w.title || app.name,windows:[w],entry:null})
    }
    return groups.concat(extra)
}
function removal(ids,pins,index) {
    const id=ids[index]
    if (!pins.includes(id)) return null
    const order=ids.filter(key=>key!==id)
    const next=pins.filter(key=>key!==id)
    const appsIndex=order.slice(0,order.indexOf("cove-launchpad")).filter(key=>next.includes(key)).length
    return {order,pins:next,appsIndex,removed:id,undo:{pins:pins.slice(),order:ids.slice(),appsIndex:ids.slice(0,ids.indexOf("cove-launchpad")).filter(key=>pins.includes(key)).length}}
}
