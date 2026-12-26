function read(text) {
    try {
        const data = JSON.parse(text)
        return Array.isArray(data) ? data.slice(0,100) : []
    } catch (e) { return [] }
}

// Omarchy persists live rows oldest first. Its actions target the newest
// live card, never an arbitrary entry in Cove's grouped history.
function actionable(live,hidden,now,policies) {
    const rows=read(live)
    const row=rows[rows.length-1]
    if (!row?.key || typeof row.ts!=="number" || row.ts<now-86400) return false
    const name=String(row.app || row.source || "Omarchy").trim().slice(0,64)
    const policy=policies?.[name] || policies?.[row.appIcon]
    return !["private","hidden"].includes(policy) && !hidden.includes(Qt.md5(String(row.key)+"/"+row.ts))
}

function collect(live, history, hidden, now, policies) {
    const seen = new Set(hidden)
    const groups = new Map()
    const rows = read(live).concat(read(history)).filter(item => item && typeof item.ts === "number")
    rows.sort((a,b) => b.ts-a.ts)
    for (const row of rows) {
        if (row.ts < now-86400 || !row.key) continue
        const id = Qt.md5(String(row.key) + "/" + row.ts)
        if (seen.has(id)) continue
        seen.add(id)
        const name = String(row.app || row.source || "Omarchy").trim().slice(0,64)
        const policy=policies?.[name] || policies?.[row.appIcon]
        if (policy==="hidden") continue
        const icon = String(row.appIcon || "")
        if (!groups.has(name)) groups.set(name, {name:name, rows:[]})
        groups.get(name).rows.push({
            id: id, ts: row.ts, name:name,
            icon: /^[a-z0-9_-][a-z0-9_.-]{0,100}$/i.test(icon) ? icon : "",
            title: policy==="private" ? name : String(row.summary || name).trim().slice(0,180),
            body: policy==="private" ? "" : String(row.body || "").trim().slice(0,720)
        })
    }
    return Array.from(groups.values())
}
