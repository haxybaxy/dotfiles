-- SketchyBar's spaces and front apps (~/.config/sketchybar/items): a dot per
-- workspace, then the focused workspace's apps on the display that shows it.

local look = require("../lib/look")
local appIcons = require("../lib/app-icons")

local ICON_FONT = "sketchybar-app-font"
local LEFT_TO_RIGHT_MARK = "\u{200E}" -- WhatsApp's name starts with one
local ACTIVE_DOT, INACTIVE_DOT = "\u{F444}", "\u{F4C3}"

-- Sizes from SketchyBar's config, positions from `sketchybar --query`, in points.
local PADDING = 8
local BAR_INSET = 4 -- OmniWM already adds this much at the ends of the bar
local DOT_CELL = 29
local DOT_PADDING = 2
local APP_ICON = 16
local APP_ICON_ADVANCE = 22.58 -- the icon font adds empty space after each icon

local colors = look.colors

local function space(width: number)
    return ui.box{ w = width, h = 1 }
end

local function dot(ctx: Context, workspace: Workspace)
    local normal = ctx.data.bar.style.keyboardMode == "normal"
    local color
    if workspace.focused then
        color = if normal then colors.orange else colors.green
    else
        color = if normal then colors.white else colors.orange
    end
    local id = workspace.id
    return ui.row{
        key = "dot " .. id,
        gap = 0,
        w = DOT_CELL,
        h = ctx.data.bar.style.height,
        onClick = "switch-workspace " .. id,
        target = "workspace " .. id,
        menu = true,
        drop = true,
        help = "Workspace " .. workspace.name,
        space(DOT_PADDING),
        look.barIcon(if workspace.focused then ACTIVE_DOT else INACTIVE_DOT, color),
        ui.box{ grow = 1, h = 1 },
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
                    app = { name = name, windows = {}, focused = nil }
                    byName[name] = app
                    table.insert(list, app)
                end
                table.insert(app.windows, item.id)
                if item.focused then
                    app.focused = #app.windows
                end
            end
        end
    end
    return list
end

local function appItem(ctx: Context, app)
    -- Pressing the focused app moves on to its next window.
    local window = app.windows[(app.focused or 0) % #app.windows + 1]
    local color = if app.focused or ctx.state.hovered == app.name then colors.orange else colors.white
    return ui.row{
        key = "app " .. app.name,
        h = ctx.data.bar.style.height,
        gap = 0,
        onClick = "window focus " .. window,
        target = "window " .. window,
        menu = true,
        preview = true,
        drag = true,
        help = app.name,
        onHover = function(next, event)
            if event.phase == "began" then
                next.state.hovered = app.name
            elseif next.state.hovered == app.name then
                next.state.hovered = nil
            end
        end,
        space(PADDING),
        ui.text{ text = appIcons[app.name] or ":default:", font = ICON_FONT, size = APP_ICON, color = color },
        space(APP_ICON + PADDING - APP_ICON_ADVANCE),
        look.barText(string.lower(app.name), color),
        space(PADDING),
    }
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
