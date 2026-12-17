-- AeroSpace-style keybinds, ported from ~/.config/aerospace/aerospace.toml.
-- These take precedence over any overlapping shortcut saved in settings.luau.

local wm = omniwm

-- Dwindle tree helpers -------------------------------------------------------
-- ctx.dwindle.nodes is the tree in preorder. The first child of a "vertical"
-- split is the bottom one, so it is visited second to keep windows in reading order.

local function opposite(orientation)
    return if orientation == "horizontal" then "vertical" else "horizontal"
end

local function parse(nodes)
    local position = 0
    local function nextNode()
        position += 1
        local node = nodes[position]
        if node.kind == "leaf" then
            return { leaf = node }
        end
        local first = nextNode()
        local second = nextNode()
        return { split = node, first = first, second = second }
    end
    return nextNode()
end

local function collectWindows(tree, into)
    if tree.leaf then
        for _, id in tree.leaf.members do
            table.insert(into, id)
        end
    elseif tree.split.orientation == "vertical" then
        collectWindows(tree.second, into)
        collectWindows(tree.first, into)
    else
        collectWindows(tree.first, into)
        collectWindows(tree.second, into)
    end
    return into
end

-- Appends windows first..last as evenly split tiles, alternating orientation.
local function appendTiles(nodes, windows, first, last, orientation)
    if first == last then
        table.insert(nodes, { kind = "leaf", members = { windows[first] }, active = 1 })
        return
    end
    local middle = first + (last - first + 1) // 2 - 1
    table.insert(nodes, { kind = "split", orientation = orientation, ratio = 1 })
    if orientation == "vertical" then
        appendTiles(nodes, windows, middle + 1, last, opposite(orientation))
        appendTiles(nodes, windows, first, middle, opposite(orientation))
    else
        appendTiles(nodes, windows, first, middle, opposite(orientation))
        appendTiles(nodes, windows, middle + 1, last, opposite(orientation))
    end
end

-- Copies the tree, replacing tabbed tiles with separate ones in the same space.
-- They split the opposite way to their surroundings: the left half gets stacked.
local function appendUntabbed(nodes, tree, shouldUntab, parentOrientation)
    if tree.split then
        table.insert(nodes, tree.split)
        appendUntabbed(nodes, tree.first, shouldUntab, tree.split.orientation)
        appendUntabbed(nodes, tree.second, shouldUntab, tree.split.orientation)
    elseif #tree.leaf.members > 1 and shouldUntab(tree.leaf) then
        local windows = tree.leaf.members
        local orientation = if parentOrientation then opposite(parentOrientation) else "horizontal"
        appendTiles(nodes, windows, 1, #windows, orientation)
    else
        table.insert(nodes, tree.leaf)
    end
end

local function replaceTree(current, nodes)
    wm.dispatch("dwindle", "replace", {
        workspaceId = current.workspaceId,
        revision = current.revision,
        nodes = nodes,
    })
end

-- The focused window's tile when it is tabbed, and whether it fills the workspace.
local function focusedTabs(ctx)
    local nodes = if ctx.dwindle then ctx.dwindle.nodes else {}
    for _, node in nodes do
        if node.kind == "leaf" and #node.members > 1 and table.find(node.members, ctx.windowId) then
            return node, #nodes == 1
        end
    end
    return nil, false
end

-- The bar lists windows in the order they opened, so tell it where they are on
-- screen: their window numbers, left to right, top to bottom, tabs in tab order.
local function publishOrder(ctx)
    if not ctx.dwindle then
        return false
    end
    local nodes = ctx.dwindle.nodes
    local numbers = {}
    for _, id in if #nodes > 0 then collectWindows(parse(nodes), {}) else {} do
        table.insert(numbers, string.match(id, "%.(%d+)$"))
    end
    wm.dispatch("shell", "set", "window-order", table.concat(numbers, ","))
    return true
end

-- Reads the layout again in a moment, once a change has been applied. Timers wait
-- at least a second, so a short sleep does this, with a timer as the fallback.
-- Call it before the change: if OmniWM refuses that, the rest is skipped.
local waiting = false
local function publishOrderSoon()
    if waiting then
        return
    end
    waiting = true
    wm.launch({ "/bin/sleep", "0.15" }, function(_, ctx)
        waiting = false
        if not publishOrder(ctx) then
            wm.timer({ afterSeconds = 1 }, publishOrder, { reads = { "dwindle" } })
        end
    end, { reads = { "dwindle" } })
end

wm.timer({ afterSeconds = 1 }, publishOrder, { reads = { "dwindle" } })
for _, event in { "window.active", "workspace.active" } do
    wm.on(event, function(ctx)
        if not publishOrder(ctx) then
            publishOrderSoon()
        end
    end, { reads = { "dwindle" } })
end
for _, event in { "window.open", "window.close", "window.move_to_workspace", "window.update_state", "window.moved" } do
    wm.on(event, publishOrderSoon)
end

-- OmniWM refuses to rearrange a workspace while one of its windows is fullscreen.
local function leaveFullscreen(ctx)
    for _, window in ctx.workspaceWindows or {} do
        if window.id == ctx.windowId and window.fullscreen == "omniwm" then
            wm.dispatch(wm.cmd.toggleFullscreen())
        end
    end
end

-- Layout ---------------------------------------------------------------------

local LAYOUT_READS = { "dwindle", "workspaceWindows" }

-- layout accordion: every tiled window on the workspace becomes a tab.
wm.keymap.set("Option+Comma", function(ctx)
    local current = ctx.dwindle
    if not current or #current.nodes < 2 then
        return
    end
    leaveFullscreen(ctx)
    local windows = collectWindows(parse(current.nodes), {})
    local active = table.find(windows, ctx.windowId) or 1
    replaceTree(current, { { kind = "leaf", members = windows, active = active } })
end, { reads = LAYOUT_READS, label = "Tabbed layout" })

-- The inverse: untab the focused group, or every group when the focused window
-- isn't in one. Everything else stays where it is.
wm.keymap.set("Option+Period", function(ctx)
    local current = ctx.dwindle
    if not current or #current.nodes == 0 then
        return
    end
    local focused = focusedTabs(ctx)
    local nodes = {}
    appendUntabbed(nodes, parse(current.nodes), function(leaf)
        return focused == nil or leaf == focused
    end, nil)
    if #nodes == #current.nodes then
        return
    end
    leaveFullscreen(ctx)
    replaceTree(current, nodes)
end, { reads = LAYOUT_READS, label = "Untab" })

-- layout tiles horizontal vertical: flip the split the focused tile is in.
wm.keymap.set("Option+Slash", wm.cmd.toggleSplit())

-- Focus and move -------------------------------------------------------------
-- Option+H/J/K/L focus the tile in that direction, and J/K step through its tabs.
-- When one tabbed tile fills the workspace there is nowhere else to go, so H/L
-- cycle between apps and J/K between the windows of the focused app.

local FOCUS_READS = { "dwindle", "workspaceWindows", "details" }
local SETTLE = 0.25 -- seconds; longer than a focus change normally takes

-- A focus change takes a moment, and until then ctx.windowId is the old window.
-- These remember what was asked for, so quick presses aren't lost or repeated.
local aimed: { id: string, at: number }? -- the tab being focused
local movedAt: number? -- when focus last started moving between tiles
local queued: string? -- a direction pressed while that was still going on

-- OmniWM refuses a directional focus from a function while another is under way.
local function flushFocus()
    if queued then
        local direction = queued
        queued = nil
        movedAt = os.clock()
        wm.dispatch(wm.cmd.focus(direction))
    end
end

local function focusTile(direction)
    if not movedAt or os.clock() - movedAt > SETTLE then
        movedAt = os.clock()
        wm.dispatch(wm.cmd.focus(direction))
        return
    end
    local waiting = queued ~= nil
    queued = direction
    if not waiting then
        -- Normally window.active runs it first; this is for when focus had nowhere to go.
        wm.launch({ "/bin/sleep", "0.1" }, flushFocus)
    end
end

wm.on("workspace.active", function()
    movedAt = os.clock()
end)
wm.on("window.active", function(event)
    movedAt = nil
    if aimed and aimed.id == event.id then
        aimed = nil
    end
    flushFocus()
end)

-- The tabs grouped by app, in the order the bar shows them, and which app has focus.
local function tabsByApp(ctx, members, current)
    local rows = {}
    for _, window in ctx.workspaceWindows or {} do
        rows[window.id] = window
    end
    local apps, byKey, focused = {}, {}, nil
    for _, id in members do
        local row = rows[id]
        local key = row and (row.bundleId or row.app) or id
        local app = byKey[key]
        if not app then
            app = { index = #apps + 1, windows = {}, recent = id, rank = math.huge }
            byKey[key] = app
            table.insert(apps, app)
        end
        table.insert(app.windows, id)
        local rank = row and row.focusRank or math.huge -- 0 is the last one focused
        if rank < app.rank then
            app.recent, app.rank = id, rank
        end
        if id == current then
            focused = app.index
        end
    end
    return apps, focused
end

for key, direction in { H = "left", J = "down", K = "up", L = "right" } do
    local step = if direction == "down" or direction == "right" then 1 else -1
    wm.keymap.set("Option+" .. key, function(ctx)
        local tabs, fillsWorkspace = focusedTabs(ctx)
        if not fillsWorkspace then
            focusTile(direction)
            return
        end
        local current = ctx.windowId
        if aimed and os.clock() - aimed.at < SETTLE and table.find(tabs.members, aimed.id) then
            current = aimed.id
        end
        local apps, focused = tabsByApp(ctx, tabs.members, current)
        local target
        if direction == "left" or direction == "right" then
            if #apps == 1 then
                focusTile(direction) -- may lead to another display
                return
            end
            target = apps[(focused - 1 + step) % #apps + 1].recent
        else
            local windows = apps[focused].windows
            target = windows[(table.find(windows, current) - 1 + step) % #windows + 1]
        end
        if target ~= current then
            aimed = { id = target, at = os.clock() }
            wm.dispatch("window", "focus", target)
        end
    end, { reads = FOCUS_READS, label = "Focus " .. direction })
end

-- OmniWM's own "move" merges a lone window into its neighbour as a tab, so swap
-- tiles instead. Tabs reorder when they fill the workspace; otherwise the window
-- is pulled out of its group.
for key, direction in { H = "left", J = "down", K = "up", L = "right" } do
    local towardsEnd = direction == "down" or direction == "right"
    wm.keymap.set("Option+Shift+" .. key, function(ctx)
        publishOrderSoon()
        local tabs, fillsWorkspace = focusedTabs(ctx)
        if fillsWorkspace then
            wm.dispatch(if towardsEnd then wm.cmd.moveWindowDown() else wm.cmd.moveWindowUp())
        elseif tabs or ctx.layout ~= "dwindle" then
            wm.dispatch(wm.cmd.move(direction))
        else
            wm.dispatch(wm.cmd.moveColumn(direction))
        end
    end, { reads = { "dwindle" }, label = "Move " .. direction })
end

wm.keymap.set("Option+Shift+Minus", wm.cmd.resizeFocused("shrink"))
wm.keymap.set("Option+Shift+Equal", wm.cmd.resizeFocused("grow"))

-- Workspaces -----------------------------------------------------------------

wm.keymap.set("Option+N", wm.cmd.switchWorkspace("next"))
wm.keymap.set("Option+P", wm.cmd.switchWorkspace("prev"))

-- Apps -----------------------------------------------------------------------

local apps = {
    T = "Rex",
    Z = "Zed",
    B = "Helium",
    F = "Finder",
    O = "Obsidian",
    M = "Spotify",
    R = "Reminders",
    C = "ChatGPT",
}
for key, name in apps do
    wm.keymap.set("Option+" .. key, wm.act.launch({ "/usr/bin/open", "-a", name }), { label = "Open " .. name })
end

-- Windows --------------------------------------------------------------------

wm.rule({ bundleId = "com.apple.finder", layout = "float" })

-- Service mode: Option+; then one key. Escape cancels. -------------------------

wm.keymap.set("Option+Semicolon", wm.keymap.mode("service", { oneShot = true }))

wm.keymap.set("F", wm.cmd.toggleFocusedWindowFloating(), { mode = "service" })

-- join-with: merge the window into its neighbour, or pull it out to that side.
for key, direction in { H = "left", J = "down", K = "up", L = "right" } do
    wm.keymap.set(key, function()
        publishOrderSoon()
        wm.dispatch(wm.cmd.move(direction))
    end, { mode = "service", label = "Join " .. direction })
end

for workspace = 1, 5 do
    wm.keymap.set(tostring(workspace), wm.cmd.moveToWorkspace(workspace), { mode = "service" })
end

wm.keymap.set("Delete", function(ctx)
    if not ctx.windowId then
        return
    end
    for _, window in ctx.workspaceWindows or {} do
        if window.id ~= ctx.windowId and not window.minimized then
            wm.dispatch("window", "close", window.id)
        end
    end
end, { mode = "service", reads = { "workspaceWindows" }, label = "Close other windows" })
