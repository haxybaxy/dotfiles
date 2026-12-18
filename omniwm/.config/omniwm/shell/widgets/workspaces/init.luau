-- My old SketchyBar spaces and front apps (its items/ folder, in git history): a dot per
-- workspace, then the focused workspace's apps on the display that shows it.
-- Added to that: a hover color, apps in the order they are on screen, and which
-- of its windows you are on when an app has several.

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

local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

-- A window's ID is "ow_" and base64 text ending in its process and window number.
local function windowNumber(id: string): string?
    local bytes, bits, count = {}, 0, 0
    for character in string.gmatch(string.sub(id, 4), ".") do
        local value = string.find(BASE64, character, 1, true)
        if not value then
            return nil
        end
        bits = bits * 64 + value - 1
        count += 6
        if count >= 8 then
            count -= 8
            local unit = 2 ^ count
            table.insert(bytes, string.char(bits // unit))
            bits %= unit
        end
    end
    return string.match(table.concat(bytes), ":(%d+)$")
end

-- Window number -> its position on screen, published by init.luau.
local function screenOrder(ctx: Context)
    local order, index = {}, 0
    for number in string.gmatch(ctx.data.vars["window-order"] or "", "%d+") do
        index += 1
        order[number] = index
    end
    return order
end

-- Workspace and app name -> the window last focused there, so an app keeps its
-- number while another one is focused.
local lastFocused: { [string]: string } = {}

-- One entry per app, as SketchyBar shows them, in the order they are on screen.
local function apps(ctx: Context)
    local focused
    for _, workspace in ctx.data.workspaces do
        if workspace.focused then
            focused = workspace.id
        end
    end
    local order = screenOrder(ctx)
    local windows = {}
    for _, workspace in ctx.data.bar.workspaces do
        if workspace.id == focused then
            for _, item in workspace.windows do
                local name = string.gsub(item.name, LEFT_TO_RIGHT_MARK, "")
                for _, window in item.windows do
                    -- Floating windows have no position, so they go last, as opened.
                    local position = order[windowNumber(window.id) or ""] or 1000 + #windows
                    table.insert(windows, { name = name, window = window, position = position })
                end
            end
        end
    end
    table.sort(windows, function(a, b)
        return a.position < b.position
    end)
    local list, byName = {}, {}
    for _, entry in windows do
        local app = byName[entry.name]
        if not app then
            app = { name = entry.name, windows = {} }
            byName[entry.name] = app
            table.insert(list, app)
        end
        table.insert(app.windows, entry.window)
        if entry.window.focused then
            app.focused = #app.windows
            lastFocused[focused .. " " .. app.name] = entry.window.id
        end
    end
    for _, app in list do
        app.current = 1
        for index, window in app.windows do
            if window.id == lastFocused[focused .. " " .. app.name] then
                app.current = index
            end
        end
    end
    return list
end

local function appItem(ctx: Context, app)
    -- Pressing the focused app moves on to its next window; another app, to the
    -- window its number shows.
    local window = app.windows[if app.focused then app.focused % #app.windows + 1 else app.current].id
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
        table.insert(row, space(PADDING))
        table.insert(row, look.barText(tostring(app.current), look.hoverColor(ctx, key, colors.dim)))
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
