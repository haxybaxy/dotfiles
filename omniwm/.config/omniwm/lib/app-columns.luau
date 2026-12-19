-- App columns ----------------------------------------------------------------
-- A new window joins the column its app already has on the workspace, at the
-- bottom, so each app keeps to one column. Other windows get a column of their
-- own, from the placement rule in rules.luau.

local wm = omniwm

local READS = { "workspaceWindows", "columns", "details" }

local function tiled(window)
    return window.column ~= nil and not window.floating and not window.scratchpad
end

-- The ids to gather, top to bottom: the column holding the app's last focused
-- window, then the new one. Nil when the app has no other window here.
local function appColumn(windows, new)
    local last
    for _, window in windows do
        if window.id ~= new.id and window.bundleId == new.bundleId and tiled(window) then
            if not last or (window.focusRank or math.huge) < (last.focusRank or math.huge) then
                last = window
            end
        end
    end
    if not last then
        return nil
    end
    local members = {}
    for _, window in windows do
        if window.id ~= new.id and window.column == last.column and tiled(window) then
            table.insert(members, window)
        end
    end
    table.sort(members, function(a, b)
        return (a.columnPosition or 0) < (b.columnPosition or 0)
    end)
    local ids = {}
    for _, window in members do
        table.insert(ids, window.id)
    end
    table.insert(ids, new.id)
    return ids
end

-- Whether the window was found on the workspace and handled.
local function join(ctx, id)
    local windows = ctx.workspaceWindows or {}
    local new
    for _, window in windows do
        if window.id == id then
            new = window
        end
    end
    if not new or not tiled(new) then
        return false
    end
    local ids = appColumn(windows, new)
    if not ids then
        return true
    end
    wm.dispatch("window", "gather", ids)
    -- Gather can leave the new window on top. Moving down stops at the bottom,
    -- so this is harmless when it's already there.
    wm.launch({ "/bin/sleep", "0.15" }, function(_, later)
        if later.windowId == new.id then
            for _ = 2, #ids do
                wm.dispatch(wm.cmd.moveWindowDown())
            end
        end
    end, { reads = READS })
    return true
end

-- Call once, from init.luau.
local function watch()
    wm.on("window.open", function(event)
        if join(event, event.id) then
            return
        end
        -- The window may not have a column yet, so look once more shortly.
        wm.launch({ "/bin/sleep", "0.15" }, function(_, ctx)
            join(ctx, event.id)
        end, { reads = READS })
    end, { reads = READS })
end

return {
    watch = watch,
}
