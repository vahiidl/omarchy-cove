// Use the same scalable assets as the installed Dock. Outside Cove's set,
// keep each app's own desktop entry artwork.
function lookup(map,icon,id) {
    if (map.version===2) return map.apps?.[id] || map.icons?.[icon]
    return map[icon] || map[String(icon).split("/").pop()]
}
function resolve(name) {
    const icon = String(name || "")
    if (["foot","zen-browser","folio","omacalc","omawrite","omarchy-agent",
         "omarchy-agent-codex","omarchy-terminal","omarchy-browser"].includes(icon))
        return Qt.resolvedUrl("../icons/" + icon + ".svg").toString()
    return icon.startsWith("/") ? "file://" + icon.split("/").map(encodeURIComponent).join("/") : ""
}
