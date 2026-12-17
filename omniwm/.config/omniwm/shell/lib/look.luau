-- Overrides default/lib/look.luau so all shell text uses the SketchyBar font
-- (see ~/.config/sketchybar/config/fonts.lua). The font files live in ../fonts.

local FONT = "BlexMono Nerd Font"

-- SketchyBar's battery icon and color, from its items/widgets/battery.lua.
local function batteryIcon(state)
    if state.charging or state.plugged then
        return "\u{F0E7}", "green"
    elseif state.level > 80 then
        return "\u{F240}", "green"
    elseif state.level > 60 then
        return "\u{F241}", "green"
    elseif state.level > 40 then
        return "\u{F242}", "green"
    elseif state.level > 30 then
        return "\u{F242}", "yellow"
    elseif state.level > 20 then
        return "\u{F243}", "orange"
    end
    return "\u{F244}", "red"
end

local look
look = require("./skin")({
    capsules = true,
    text = function(props)
        if props.color == nil and props.role == "secondary" then
            props.color = "secondaryForeground"
        end
        props.role = nil
        props.font = props.font or FONT
        return ui.text(props)
    end,
    batteryBar = function(ctx, state)
        local icon, color = batteryIcon(state)
        local size = look.px(ctx, "text")
        return look.bar(ctx, {
            look.text{ text = icon, size = size, color = color },
            look.text{ text = state.percent, size = size, reserve = state.reserve },
        })
    end,
    -- The icon shows what a press does (pause while playing), not the current state.
    mediaBar = function(ctx, state)
        local scale = look.scale(ctx)
        -- Pressing the icon plays or pauses; the rest of the widget opens the panel.
        local toggle = ui.stack{
            w = 20 * scale,
            h = ctx.select("bar", "style", "height") - 4,
            radius = 6 * scale,
            hover = look.hover,
            onClick = state.toggle,
            look.glyph{ name = if state.playing then "pause.fill" else "play.fill", size = 13.5 * scale },
        }
        local button = { gap = 5 * scale, toggle }
        if not ctx.select("bar", "style", "vertical") then
            local size = look.px(ctx, "text")
            button[2] = look.text{ text = state.title, size = size, maxWidth = 280 * scale }
            if state.artist and state.artist ~= "" then
                button[3] = look.text{ text = "· " .. state.artist, size = size, maxWidth = 140 * scale,
                    color = "secondaryForeground" }
            end
        end
        return look.bar(ctx, button)
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})

return look
