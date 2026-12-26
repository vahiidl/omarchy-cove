// Take one immutable snapshot per chord. Later Tabs only advance an index.
function group(windows, active, history) {
    const rank = new Map(history.map((address, i) => [address, i]))
    const groups = new Map()
    for (const w of windows) {
        if (!w.id || !w.address || w.skip) continue
        const score = w.address === active ? -1 : (rank.get(w.address) ??
                      (history.length + (w.rank >= 0 ? w.rank : windows.length)))
        const key = w.id.toLowerCase()
        let app = groups.get(key)
        if (!app) {
            app = { id: w.id, rank: score, windows: [] }
            groups.set(key, app)
        }
        app.rank = Math.min(app.rank, score)
        app.windows.push({ address: w.address, rank: score })
    }
    const apps = Array.from(groups.values()).sort((a,b) => a.rank-b.rank)
    for (const app of apps) app.windows.sort((a,b) => a.rank-b.rank)
    return apps
}

function advance(index, step, count) {
    return count ? (index + step + count) % count : -1
}

function remember(history, address) {
    return address ? [address, ...history.filter(a => a !== address).slice(0,127)] : history
}
