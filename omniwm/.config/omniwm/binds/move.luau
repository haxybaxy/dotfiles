-- Move and resize ------------------------------------------------------------

local wm = omniwm
local dwindle = require("../lib/dwindle")
local barOrder = require("../lib/bar-order")

-- OmniWM's own "move" merges a lone window into its neighbour as a tab, so swap
-- tiles instead. Tabs reorder when they fill the workspace; otherwise the window
-- is pulled out of its group.
for key, direction in { H = "left", J = "down", K = "up", L = "right" } do
    local towardsEnd = direction == "down" or direction == "right"
    wm.keymap.set("Option+Shift+" .. key, function(ctx)
        barOrder.publishOrderSoon()
        local tabs, fillsWorkspace = dwindle.focusedTabs(ctx)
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

return {}
