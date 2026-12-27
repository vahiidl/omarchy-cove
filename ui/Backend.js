.pragma library

// The local build sets this flag in its staged tree only. Portable checkouts
// keep working on other CPUs and require no compiler or daemon.
const useBlood = false
const pages = [
    "agenda", "7", "9", "10", "12", "15", "29", "launchers", "desktop", "downloads",
    "hardware", "drivers", "network", "accounts", "startup", "hooks", "system",
    "region", "software", "capture", "security", "plugins", "spaces", "bindings",
    "disks", "outputs", "defaults", "agents", "idle", "tweaks", "style", "services",
    "monitor"
]

function executable(script) {
    return script.slice(0, script.lastIndexOf("/") + 1) + "cove-native"
}

function dockAction(script, args) {
    if (useBlood && ["open-trash", "drop"].includes(args[0]))
        return [executable(script)].concat(args)
    return ["python3", "-B", script].concat(args)
}

function read(script, page, output) {
    const args = output === undefined ? [page] : [page, output]
    if (useBlood && pages.includes(page))
        return [executable(script)].concat(args)
    return ["python3", "-B", script].concat(args)
}

function change(script, page, proposal) {
    const args = [page, proposal.key, proposal.previous, proposal.value]
    if (useBlood && pages.includes(page))
        return [executable(script), "change"].concat(args)
    return ["python3", "-B", script].concat(args)
}
