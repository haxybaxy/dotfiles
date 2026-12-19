-- Service mode: Option+; then one key. Escape cancels. -------------------------

local wm = omniwm
local barOrder = require("../lib/bar-order")

wm.keymap.set("Option+Semicolon", wm.keymap.mode("service", { oneShot = true }))

wm.keymap.set("F", wm.cmd.toggleFocusedWindowFloating(), { mode = "service" })

-- join-with: merge the window into its neighbour, or pull it out to that side.
for key, direction in { H = "left", J = "down", K = "up", L = "right" } do
    wm.keymap.set(key, function()
        barOrder.publishOrderSoon()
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

return {}
