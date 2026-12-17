-- SketchyBar's spaces and front apps (~/.config/sketchybar/items): a dot per
-- workspace, then the focused workspace's apps on the display that shows it.
-- Added to that: a pip per window when an app has several, and a line under apps
-- that are tabbed together, brightest under the visible tab.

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
local CHARACTER = 8.4

local PIP = 4
local PIP_CELL = 8
local TAB_LINE = 2
local TAB_LINE_BOTTOM = 3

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
    return ui.stack{
        key = "dot " .. id,
        w = DOT_CELL,
        h = ctx.data.bar.style.height,
        onClick = "switch-workspace " .. id,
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

-- Window number -> its tab group and whether it is the visible tab. init.luau
-- publishes the groups; see publishTabs there.
local function tabs(ctx: Context)
    local byWindow = {}
    local index = 0
    for group in string.gmatch(ctx.data.vars.tabs or "", "[^;]+") do
        index += 1
        for number, visible in string.gmatch(group, "(%d+)(%*?)") do
            byWindow[number] = { group = index, visible = visible == "*" }
        end
    end
    return byWindow
end

-- One entry per app, or per app and tab group.
local function apps(ctx: Context)
    local focused
    for _, workspace in ctx.data.workspaces do
        if workspace.focused then
            focused = workspace.id
        end
    end
    local tabbed = tabs(ctx)
    local list, byKey = {}, {}
    for _, workspace in ctx.data.bar.workspaces do
        if workspace.id == focused then
            for _, item in workspace.windows do
                local name = string.gsub(item.name, LEFT_TO_RIGHT_MARK, "")
                for _, window in item.windows do
                    local tab = tabbed[windowNumber(window.id) or ""]
                    local key = name .. "/" .. (if tab then tab.group else 0)
                    local app = byKey[key]
                    if not app then
                        app = { key = key, name = name, windows = {}, group = tab and tab.group }
                        byKey[key] = app
                        table.insert(list, app)
                    end
                    table.insert(app.windows, window)
                    if window.focused then
                        app.focused = #app.windows
                    end
                    if tab and tab.visible then
                        app.visible = true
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

local function appItem(ctx: Context, app, joinsPrevious: boolean, joinsNext: boolean)
    -- Pressing the focused app moves on to its next window.
    local window = app.windows[(app.focused or 0) % #app.windows + 1].id
    local height = ctx.data.bar.style.height
    local color = if app.focused or ctx.state.hovered == app.key then colors.orange else colors.white
    local label = string.lower(app.name)
    local row = {
        gap = 0,
        h = height,
        space(PADDING),
        ui.text{ text = appIcons[app.name] or ":default:", font = ICON_FONT, size = APP_ICON, color = color },
        space(APP_ICON + PADDING - APP_ICON_ADVANCE),
        look.barText(label, color),
    }
    local width = PADDING + APP_ICON + PADDING + (utf8.len(label) or #label) * CHARACTER + PADDING
    if #app.windows > 1 then
        table.insert(row, space(PADDING / 2))
        for _, each in app.windows do
            table.insert(row, pip(ctx, each))
        end
        width += PADDING / 2 + #app.windows * PIP_CELL
    end
    table.insert(row, ui.box{ grow = 1, h = 1 })
    row.w = width
    local line
    if app.group then
        local left = if joinsPrevious then 0 else PADDING
        local right = if joinsNext then 0 else PADDING
        line = ui.box{
            align = "topLeading",
            dx = left,
            dy = height - TAB_LINE_BOTTOM - TAB_LINE,
            w = width - left - right,
            h = TAB_LINE,
            fill = if app.visible then color else colors.faint,
        }
    end
    return ui.stack{
        key = "app " .. app.key,
        w = width,
        h = height,
        onClick = "window focus " .. window,
        target = "window " .. window,
        menu = true,
        preview = true,
        drag = true,
        help = app.name,
        onHover = function(next, event)
            if event.phase == "began" then
                next.state.hovered = app.key
            elseif next.state.hovered == app.key then
                next.state.hovered = nil
            end
        end,
        ui.row(row),
        line,
    }
end

function render(ctx: Context)
    local row = { gap = 0, scroll = true, space(PADDING - BAR_INSET) }
    for _, workspace in ctx.data.workspaces do
        table.insert(row, dot(ctx, workspace))
    end
    local list = apps(ctx)
    for index, app in list do
        local previous, next = list[index - 1], list[index + 1]
        local function joins(other)
            return app.group ~= nil and other ~= nil and other.group == app.group
        end
        table.insert(row, appItem(ctx, app, joins(previous), joins(next)))
    end
    return ui.row(row)
end
