-- Layout ---------------------------------------------------------------------

local wm = omniwm
local dwindle = require("../lib/dwindle")
local fitter = require("../lib/fit")

local UNTAB_READS = { "dwindle", "workspaceWindows", "rules", "monitors", "frames", "details" }

-- Switch the focused Niri column between stacked and tabbed.
wm.keymap.set("Option+Comma", wm.cmd.toggleColumnTabbed())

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
