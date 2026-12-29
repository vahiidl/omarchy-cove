-- Cove app switcher
o.rebind("ALT + TAB", "Cove next app", hl.dsp.global("cove:next"))
o.rebind("ALT + SHIFT + TAB", "Cove previous app", hl.dsp.global("cove:previous"))
o.bind("ALT + Escape", "Cancel Cove app switch", hl.dsp.global("cove:cancel"))
for _, key in ipairs({ "ALT + Alt_L", "ALT + Alt_R" }) do
    o.bind(key, "Select Cove app", hl.dsp.global("cove:commit"),
        { release = true, transparent = true, ignore_mods = true, non_consuming = true })
    o.bind(key, "Hold Cove switcher", hl.dsp.global("cove:alt"),
        { transparent = true, ignore_mods = true, non_consuming = true })
end
