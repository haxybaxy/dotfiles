-- Layout ---------------------------------------------------------------------

local wm = omniwm

-- "details" is what fills in a monitor's innerGap.
local SPLIT_READS = { "workspaceWindows", "columns", "frames", "monitors", "details" }

-- Switch the focused Niri column between stacked and tabbed.
wm.keymap.set("Option+Comma", wm.cmd.toggleColumnTabbed())

local function setWidth(id, width)
    wm.dispatch("window", "set-container-primary-span", id, width)
end

-- The width of a column: of whichever of its windows has a frame (in a tabbed
-- column, only the one showing).
local function columnWidth(ctx, column)
    for _, window in ctx.workspaceWindows or {} do
        if window.column == column and window.frame then
            return window.frame.width
        end
    end
    return nil
end

-- Columns are full screen. This shows the focused one beside the next (or, at
-- the end, the previous) at half width each, or makes every column full again.
wm.keymap.set("Option+Period", function(ctx)
    local focused
    local columns = {} -- column index -> a window in it, to resize the column by
    for _, window in ctx.workspaceWindows or {} do
        if window.id == ctx.windowId then
            focused = window
        end
        if window.column and not window.floating and not columns[window.column] then
            columns[window.column] = window.id
        end
    end
    if not focused or not focused.column or not focused.frame then
        return
    end
    local area, gap
    for _, monitor in ctx.monitors or {} do
        if monitor.id == focused.monitor then
            area, gap = monitor.workingFrame, monitor.innerGap or 0
        end
    end
    if not area then
        return
    end
    -- Columns are inset by a gap at each edge (niri.edgeGaps).
    local full = area.width - 2 * gap
    if focused.frame.width < full * 0.75 then
        for _, id in columns do
            setWidth(id, "100%")
        end
        return
    end
    local mine = focused.column
    local theirs = if columns[mine + 1] then mine + 1 else mine - 1
    if not columns[theirs] then
        return
    end
    -- A bare number is pixels. A percentage leaves no room for the gap between
    -- the two, so they wouldn't fit and every focus change would scroll the strip.
    local half = (full - gap) // 2
    setWidth(columns[mine], tostring(half))
    setWidth(columns[theirs], tostring(half))
    -- Some apps won't get that narrow (Outline stops at 958). The other column
    -- then gets what is left, so the pair still fits.
    wm.launch({ "/bin/sleep", "0.15" }, function(_, later)
        local a, b = columnWidth(later, mine), columnWidth(later, theirs)
        if a and b and a + gap + b > full then
            if a > b then
                setWidth(columns[theirs], tostring(full - gap - a))
            else
                setWidth(columns[mine], tostring(full - gap - b))
            end
        end
        wm.dispatch(wm.cmd.alignColumn(if theirs > mine then "left" else "right"))
    end, { reads = SPLIT_READS })
end, { reads = SPLIT_READS, label = "Split with neighbour" })

-- layout tiles horizontal vertical: flip the split the focused tile is in.
wm.keymap.set("Option+Slash", wm.cmd.toggleSplit())

return {}
