-- The bar lists windows in the order they opened, so tell it where they are on
-- screen: their window numbers, left to right, top to bottom, tabs in tab order.

local wm = omniwm
local dwindle = require("./dwindle")

local function publishOrder(ctx)
    if not ctx.dwindle then
        return false
    end
    local nodes = ctx.dwindle.nodes
    local numbers = {}
    for _, id in if #nodes > 0 then dwindle.collectWindows(dwindle.parse(nodes), {}) else {} do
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

-- Publishes the order at startup and whenever windows or workspaces change.
-- Call once, from init.luau.
local function watch()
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
end

return {
    publishOrder = publishOrder,
    publishOrderSoon = publishOrderSoon,
    watch = watch,
}
