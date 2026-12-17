-- Overrides default/lib/look.luau so the bar matches SketchyBar: its font, text
-- size, colors and spacing (~/.config/sketchybar/config). Fonts live in ../fonts.

local FONT = "BlexMono Nerd Font"
local PADDING = 8
local RECORDING_DOT = 12 -- keeps the clock clear of macOS's orange dot in the corner

local colors = {
    white = "#F8F8F2",
    dim = "#F8F8F280",
    faint = "#F8F8F24D",
    green = "#A6E3A1",
    yellow = "#F9E2AF",
    orange = "#FAB387",
    red = "#F38BA8",
}

-- Nerd Font icons are drawn wider than the one character they take up, and OmniWM
-- clips text to that width. The trailing space makes room for the whole icon.
local ICON_ADVANCE = 2 * 8.4

-- SketchyBar's battery icon, its drawn width and its color.
local function batteryIcon(state)
    if state.charging or state.plugged then
        return "\u{F0E7}", 11, colors.green
    elseif state.level > 80 then
        return "\u{F240}", 16, colors.green
    elseif state.level > 60 then
        return "\u{F241}", 16, colors.green
    elseif state.level > 40 then
        return "\u{F242}", 16, colors.green
    elseif state.level > 30 then
        return "\u{F242}", 16, colors.yellow
    elseif state.level > 20 then
        return "\u{F243}", 16, colors.orange
    end
    return "\u{F244}", 16, colors.red
end

local function space(width)
    return ui.box{ w = width, h = 1 }
end

local look

local function barText(text, color)
    return look.text{ text = text, size = look.size.text, weight = "regular", color = color or colors.white }
end

local function barIcon(icon, color)
    return barText(icon .. " ", color)
end

look = require("./skin")({
    base = 36, -- the bar's height, so nothing is scaled
    size = { text = 14 },
    colors = colors,
    barText = barText,
    barIcon = barIcon,
    text = function(props)
        if props.color == nil and props.role == "secondary" then
            props.color = "secondaryForeground"
        end
        props.role = nil
        props.font = props.font or FONT
        return ui.text(props)
    end,
    batteryBar = function(ctx, state)
        local icon, width, color = batteryIcon(state)
        return look.bar(ctx, { pad = 0, gap = 0, space(PADDING), barIcon(icon, color),
            space(width + PADDING - ICON_ADVANCE), barText(state.percent), space(PADDING) })
    end,
    clockBar = function(ctx, state)
        return look.bar(ctx, { pad = 0, gap = 0, space(PADDING), barText(state.time), space(PADDING + RECORDING_DOT) })
    end,
    -- The icon shows what a press does (pause while playing), not the current state.
    -- Pressing it plays or pauses; the rest of the widget opens the panel.
    mediaBar = function(ctx, state)
        local toggle = ui.row{ gap = 0, h = ctx.select("bar", "style", "height"), onClick = state.toggle,
            space(PADDING), barIcon(if state.playing then "\u{F04C}" else "\u{F04B}"),
            space(11 + PADDING * 2 - ICON_ADVANCE) }
        local title = barText(state.title)
        title.maxWidth = 280
        local row = { pad = 0, gap = 0, toggle, title }
        if state.artist and state.artist ~= "" then
            local artist = barText(" - " .. state.artist)
            artist.maxWidth = 160
            table.insert(row, artist)
        end
        table.insert(row, space(PADDING))
        return look.bar(ctx, row)
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})

return look
