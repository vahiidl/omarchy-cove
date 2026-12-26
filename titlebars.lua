-- Cove window controls
do
    -- Limit customization to Omarchy's own button registration. Preserve
    -- the per-window commands, native hit testing and decoration exclusions.
    local load = hl.plugin and hl.plugin.load
    local provider, add
    local controls = {}
    local function prepare()
        if not hl.plugin.hyprbars or add then return end
        provider = hl.plugin.hyprbars
        add = provider.add_button
        if not add then return end
        provider.add_button = function(button)
            local shape = button.shape
            if shape == "close" or shape == "minimize" or shape == "maximize" or shape == "tile" then
                controls[shape] = button
            else
                add(button)
            end
        end
    end
    if load then
        hl.plugin.load = function(path, ...)
            local result = load(path, ...)
            if path == "/usr/lib/omarchy-hyprland-titlebars/titlebars.so" then prepare() end
            return result
        end
    end
    local ok, err = pcall(require, "default.hypr.toggles")
    if load then hl.plugin.load = load end
    if add then provider.add_button = add end
    if not ok then error(err) end
    if controls.close and controls.minimize and controls.maximize then
        for _, spec in ipairs({{"close","ff6059"},{"minimize","ffbd2e"},{"maximize","29c841"}}) do
            local button = controls[spec[1]]
            button.bg_color = "rgb(" .. spec[2] .. ")"
            button.fg_color = "rgba(241713b0)"
            button.size = 13
            add(button)
        end
        hl.config({ plugin = { hyprbars = {
            bar_buttons_alignment = "left", bar_padding = 14, bar_button_padding = 8,
            button_rounding = -1, icon_on_hover = true, bar_title_enabled = true,
            bar_app_icon = false, bar_text_align = "center", bar_text_font = "Adwaita Sans",
            bar_text_size = 13, bar_text_weight = "medium",
        } } })
    elseif add then
        for _, shape in ipairs({"close","tile","maximize","minimize"}) do
            if controls[shape] then add(controls[shape]) end
        end
    end
end
-- End Cove window controls
