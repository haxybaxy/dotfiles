-- Focus ----------------------------------------------------------------------
-- Option+H/J/K/L focus the tile in that direction, and J/K step through its tabs.
-- When one tabbed tile fills the workspace there is nowhere else to go, so H/L
-- cycle between apps and J/K between the windows of the focused app.

local wm = omniwm
local dwindle = require("../lib/dwindle")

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
        local tabs, fillsWorkspace = dwindle.focusedTabs(ctx)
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

return {}
