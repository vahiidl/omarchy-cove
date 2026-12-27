function crashPid(row) {
    if (row?.app!=="omarchy-action" || row.urgency!==2 || typeof row.execArgv!=="string") return ""
    try {
        const args=JSON.parse(row.execArgv)
        if (Array.isArray(args) && args[0]==="omarchy-agent-crash" && /^[1-9][0-9]{0,7}$/.test(String(args[1])))
            return String(args[1])
    } catch (e) {}
    return ""
}

function archiveTargets(text) {
    let rows
    try { rows=JSON.parse(text) } catch (e) { return [] }
    if (!Array.isArray(rows) || rows.length>100 || rows.some(r=>!r || typeof r.summary!=="string")) return []
    const targets=[]
    for (const row of rows) {
        const title=row.summary
        if (!crashPid(row) || !row.key || !/^Process crashed: [^\x00-\x1f]{1,128}$/.test(title)) continue
        if (rows.some(other=>other.summary.includes(title) && !crashPid(other))) continue
        targets.push({id:String(row.key)+"/"+row.ts,title})
    }
    return targets.reverse()
}

function read(text) {
    try {
        const data = JSON.parse(text)
        return Array.isArray(data) ? data.slice(0,100) : []
    } catch (e) { return [] }
}

function identity(row) {
    return Qt.md5(String(row.key)+"/"+row.ts)
}

function selected(id,live,history,hidden,now,policies) {
    if (!id || hidden.includes(id)) return null
    const row=read(live).concat(read(history)).find(r=>r?.key && typeof r.ts==="number" &&
        r.ts>=now-86400 && identity(r)===id)
    if (!row || crashPid(row)) return null
    const app=String(row.app || row.source || "Omarchy").trim().slice(0,64)
    if (["private","hidden"].includes(policies?.[app] || policies?.[row.appIcon])) return null
    return row
}

// Omarchy persists live rows oldest first. Its actions target the newest
// live card, never an arbitrary entry in Cove's grouped history.
function actionable(live,hidden,now,policies) {
    const rows=read(live)
    const row=rows[rows.length-1]
    if (!row?.key || typeof row.ts!=="number" || row.ts<now-86400) return false
    const name=String(row.app || row.source || "Omarchy").trim().slice(0,64)
    const policy=policies?.[name] || policies?.[row.appIcon]
    return !["private","hidden"].includes(policy) && !hidden.includes(identity(row))
}

function collect(live, history, hidden, now, policies) {
    const seen = new Set(hidden)
    const groups = new Map()
    const rows = read(live).concat(read(history)).filter(item => item && typeof item.ts === "number")
    rows.sort((a,b) => b.ts-a.ts)
    for (const row of rows) {
        if (row.ts < now-86400 || !row.key) continue
        const id = identity(row)
        if (seen.has(id)) continue
        seen.add(id)
        const app = String(row.app || row.source || "Omarchy").trim().slice(0,64)
        const policy=policies?.[app] || policies?.[row.appIcon]
        if (policy==="hidden") continue
        const pid=policy==="private" ? "" : crashPid(row)
        const name=pid ? qsTr("Crash Reports") : app
        const icon = String(row.appIcon || "")
        if (!groups.has(name)) groups.set(name, {name:name, rows:[]})
        groups.get(name).rows.push({
            id: id, ts: row.ts, name:name, pid, canOpen: policy!=="private" && !pid,
            icon: /^[a-z0-9_-][a-z0-9_.-]{0,100}$/i.test(icon) ? icon : "",
            title: policy==="private" ? name : String(row.summary || name).trim().slice(0,180),
            body: policy==="private" || pid ? "" : String(row.body || "").trim().slice(0,720)
        })
    }
    return Array.from(groups.values())
}
