-- Layout ---------------------------------------------------------------------

local wm = omniwm
local dwindle = require("../lib/dwindle")
local fitter = require("../lib/fit")

local LAYOUT_READS = { "dwindle", "workspaceWindows" }
local UNTAB_READS = { "dwindle", "workspaceWindows", "rules", "monitors", "frames", "details" }

-- layout accordion: every tiled window on the workspace becomes a tab.
wm.keymap.set("Option+Comma", function(ctx)
    local current = ctx.dwindle
    if not current or #current.nodes < 2 then
        return
    end
    dwindle.leaveFullscreen(ctx)
    local windows = dwindle.collectWindows(dwindle.parse(current.nodes), {})
    local active = table.find(windows, ctx.windowId) or 1
    dwindle.replaceTree(current, { { kind = "leaf", members = windows, active = active } })
end, { reads = LAYOUT_READS, label = "Tabbed layout" })

-- The inverse: untab the focused group, or every group when the focused window
-- isn't in one. Everything else stays where it is, and so do tabs that don't fit.
wm.keymap.set("Option+Period", function(ctx)
    local current = ctx.dwindle
    if not current or #current.nodes == 0 then
        return
    end
    local focused, grouped = dwindle.focusedTabs(ctx), false
    local function shouldUntab(leaf)
        return focused == nil or leaf == focused
    end
    for _, node in current.nodes do
        grouped = grouped or (node.kind == "leaf" and #node.members > 1 and shouldUntab(node))
    end
    if not grouped then
        return
    end
    local tree = fitter(ctx)(dwindle.parse(current.nodes), shouldUntab)
    local nodes = if tree then dwindle.appendNodes({}, tree) else current.nodes
    if #nodes == #current.nodes then
        wm.notify("These windows are too big to untab on this display.")
        return
    end
    dwindle.leaveFullscreen(ctx)
    dwindle.replaceTree(current, nodes)
end, { reads = UNTAB_READS, label = "Untab" })

-- layout tiles horizontal vertical: flip the split the focused tile is in.
wm.keymap.set("Option+Slash", wm.cmd.toggleSplit())

return {}
