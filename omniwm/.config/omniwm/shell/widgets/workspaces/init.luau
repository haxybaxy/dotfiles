-- SketchyBar's spaces and front apps (~/.config/sketchybar/items): a dot per
-- workspace, then the focused workspace's apps on the display that shows it.
-- Added to that: a pip per window when an app has several, and a hover color.

local look = require("../lib/look")
local appIcons = require("../lib/app-icons")

local ICON_FONT = "sketchybar-app-font"
local LEFT_TO_RIGHT_MARK = "\u{200E}" -- WhatsApp's name starts with one

-- Sizes from SketchyBar's config, positions from `sketchybar --query`, in points.
local PADDING = 8
local BAR_INSET = 4 -- OmniWM already adds this much at the ends of the bar
local DOT_CELL = 29
local DOT_LEFT = 6
local DOT = 7 -- how large its 14 pt dot glyphs are drawn
local DOT_RING = 1.5
local APP_ICON = 16
local APP_ICON_ADVANCE = 22.58 -- the icon font adds empty space after each icon

local PIP = 4
local PIP_CELL = 8

local colors = look.colors

local function space(width: number)
    return ui.box{ w = width, h = 1 }
end

-- Drawn as a shape on whole pixels; as text, it looks cut off on a 1x display.
local function dot(ctx: Context, workspace: Workspace)
    local normal = ctx.data.bar.style.keyboardMode == "normal"
    local color
    if workspace.focused then
        color = if normal then colors.orange else colors.green
    else
        color = if normal then colors.white else colors.orange
    end
    local id = workspace.id
    local key = "dot " .. id
    color = look.hoverColor(ctx, key, color)
    return ui.stack{
        key = key,
        w = DOT_CELL,
        h = ctx.data.bar.style.height,
        onClick = "switch-workspace " .. id,
        onHover = look.onHover(key),
        target = "workspace " .. id,
        menu = true,
        drop = true,
        help = "Workspace " .. workspace.name,
        ui.box{
            align = "topLeading",
            dx = DOT_LEFT,
            dy = math.ceil((ctx.data.bar.style.height - DOT) / 2),
            w = DOT,
            h = DOT,
            radius = DOT / 2,
            fill = if workspace.focused then color else nil,
            border = if workspace.focused then nil else color,
            borderWidth = DOT_RING,
        },
    }
end

-- One entry per app, as SketchyBar shows them.
local function apps(ctx: Context)
    local focused
    for _, workspace in ctx.data.workspaces do
        if workspace.focused then
            focused = workspace.id
        end
    end
    local list, byName = {}, {}
    for _, workspace in ctx.data.bar.workspaces do
        if workspace.id == focused then
            for _, item in workspace.windows do
                local name = string.gsub(item.name, LEFT_TO_RIGHT_MARK, "")
                local app = byName[name]
                if not app then
                    app = { name = name, windows = {} }
                    byName[name] = app
                    table.insert(list, app)
                end
                for _, window in item.windows do
                    table.insert(app.windows, window)
                    if window.focused then
                        app.focused = #app.windows
                    end
                end
            end
        end
    end
    return list
end

local function pip(ctx: Context, window: BarWindow)
    return ui.stack{
        key = "pip " .. window.id,
        w = PIP_CELL,
        h = ctx.data.bar.style.height,
        onClick = "window focus " .. window.id,
        help = window.title,
        ui.box{ w = PIP, h = PIP, radius = PIP / 2, fill = if window.focused then colors.orange else colors.dim },
    }
end

local function appItem(ctx: Context, app)
    -- Pressing the focused app moves on to its next window.
    local window = app.windows[(app.focused or 0) % #app.windows + 1].id
    local key = "app " .. app.name
    local color = look.hoverColor(ctx, key, if app.focused then colors.orange else colors.white)
    local row = {
        key = key,
        h = ctx.data.bar.style.height,
        gap = 0,
        onClick = "window focus " .. window,
        onHover = look.onHover(key),
        target = "window " .. window,
        menu = true,
        preview = true,
        drag = true,
        help = app.name,
        space(PADDING),
        ui.text{ text = appIcons[app.name] or ":default:", font = ICON_FONT, size = APP_ICON, color = color },
        space(APP_ICON + PADDING - APP_ICON_ADVANCE),
        look.barText(string.lower(app.name), color),
    }
    if #app.windows > 1 then
        table.insert(row, space(PADDING / 2))
        for _, each in app.windows do
            table.insert(row, pip(ctx, each))
        end
    end
    table.insert(row, space(PADDING))
    return ui.row(row)
end

function render(ctx: Context)
    local row = { gap = 0, scroll = true, space(PADDING - BAR_INSET) }
    for _, workspace in ctx.data.workspaces do
        table.insert(row, dot(ctx, workspace))
    end
    for _, app in apps(ctx) do
        table.insert(row, appItem(ctx, app))
    end
    return ui.row(row)
end
