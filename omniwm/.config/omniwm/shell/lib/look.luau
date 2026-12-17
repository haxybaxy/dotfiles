-- Overrides default/lib/look.luau so the bar matches SketchyBar: its font, text
-- size, colors and spacing (~/.config/sketchybar/config). Fonts live in ../fonts.

local FONT = "BlexMono Nerd Font"
local PADDING = 8
local RECORDING_DOT = 12 -- keeps the clock clear of macOS's orange dot in the corner

local colors = {
    white = "#F8F8F2",
    hover = "#89B4FA",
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

-- SketchyBar's clock icon: a face showing the hour, from 1 o'clock at U+F143F.
local CLOCK_ICON_WIDTH = 13

local function clockIcon(hour)
    return utf8.char(0xF143F + (hour - 1) % 12)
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

-- Anything clickable turns the hover color while the pointer is over it.
local function onHover(key)
    return function(ctx, event)
        if event.phase == "began" then
            ctx.state.hovered = key
        elseif ctx.state.hovered == key then
            ctx.state.hovered = nil
        end
    end
end

local function hoverColor(ctx, key, color)
    return if ctx.state.hovered == key then colors.hover else color
end

look = require("./skin")({
    base = 36, -- the bar's height, so nothing is scaled
    size = { text = 14 },
    colors = colors,
    barText = barText,
    barIcon = barIcon,
    onHover = onHover,
    hoverColor = hoverColor,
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
        return look.bar(ctx, { pad = 0, gap = 0, space(PADDING), barIcon(clockIcon(tonumber(state.hour))),
            space(CLOCK_ICON_WIDTH + PADDING - ICON_ADVANCE), barText(state.time), space(PADDING + RECORDING_DOT) })
    end,
    -- The icon shows what a press does (pause while playing), not the current state.
    -- Pressing it plays or pauses; the rest of the widget opens the panel.
    mediaBar = function(ctx, state)
        local toggle = ui.row{ gap = 0, h = ctx.select("bar", "style", "height"), onClick = state.toggle,
            onHover = onHover("toggle"), space(PADDING),
            barIcon(if state.playing then "\u{F04C}" else "\u{F04B}", hoverColor(ctx, "toggle", colors.white)),
            space(11 + PADDING * 2 - ICON_ADVANCE) }
        local color = hoverColor(ctx, "title", colors.white)
        local title = barText(state.title, color)
        -- There is less room beside the laptop's notch; when the bar runs out, OmniWM
        -- squeezes the battery icon away.
        local onLaptop = string.find(ctx.select("bar", "monitor"), "Built-in", 1, true)
        title.maxWidth = if onLaptop then 240 else 280
        local text = { gap = 0, h = ctx.select("bar", "style", "height"), onHover = onHover("title"), title }
        if state.artist and state.artist ~= "" then
            local artist = barText(" - " .. state.artist, color)
            artist.maxWidth = 160
            table.insert(text, artist)
        end
        return look.bar(ctx, { pad = 0, gap = 0, toggle, ui.row(text), space(PADDING) })
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})

return look
