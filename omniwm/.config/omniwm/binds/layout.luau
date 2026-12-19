-- Layout ---------------------------------------------------------------------

local wm = omniwm

local SPLIT_READS = { "workspaceWindows", "columns", "frames", "monitors" }

-- Switch the focused Niri column between stacked and tabbed.
wm.keymap.set("Option+Comma", wm.cmd.toggleColumnTabbed())

-- Columns are full screen. This shows the focused one beside the next (or, at
-- the end, the previous) at half width each, or makes every column full again.
wm.keymap.set("Option+Period", function(ctx)
    local windows, focused = ctx.workspaceWindows or {}, nil
    local columns = {} -- column index -> a window in it, to resize the column by
    for _, window in windows do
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
    if focused.frame.width < area.width * 0.75 then
        for _, id in columns do
            wm.dispatch("window", "set-container-primary-span", id, "100%")
        end
        return
    end
    local right = columns[focused.column + 1]
    local other = right or columns[focused.column - 1]
    if not other then
        return
    end
    -- A bare number is pixels, and a percentage doesn't leave room for the gap
    -- between them, so the pair wouldn't fit and focus would scroll the strip.
    -- Columns are inset by a gap at each edge too (niri.edgeGaps).
    local half = tostring((area.width - 3 * gap) // 2)
    wm.dispatch("window", "set-container-primary-span", columns[focused.column], half)
    wm.dispatch("window", "set-container-primary-span", other, half)
    wm.dispatch(wm.cmd.alignColumn(if right then "left" else "right"))
end, { reads = SPLIT_READS, label = "Split with neighbour" })

-- layout tiles horizontal vertical: flip the split the focused tile is in.
wm.keymap.set("Option+Slash", wm.cmd.toggleSplit())

return {}
