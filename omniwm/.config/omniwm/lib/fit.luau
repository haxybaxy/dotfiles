-- Untabbing ------------------------------------------------------------------
-- OmniWM refuses a layout whose windows can't all get their minimum size, so this
-- looks for one that fits. Minimums come from the app rules in settings.luau. An
-- option is a tree with the space it needs and a cost: the lower, the tidier.

local dwindle = require("./dwindle")

local opposite, splitTree, evenTiles = dwindle.opposite, dwindle.splitTree, dwindle.evenTiles

local TABBED_COST = 100 -- per window left in a group, so that is the last resort

local function fitter(ctx)
    local rules, byId = {}, {}
    for _, rule in ctx.rules or {} do
        rules[string.lower(rule.bundleId)] = rule
    end
    for _, window in ctx.workspaceWindows or {} do
        byId[window.id] = window
    end
    local area, gap = { width = math.huge, height = math.huge }, 0
    for _, monitor in ctx.monitors or {} do
        local window = ctx.windowId and byId[ctx.windowId]
        if (if window then monitor.id == window.monitor else monitor.current) then
            area, gap = monitor.workingFrame or area, monitor.innerGap or gap
        end
    end

    local function keep(options, option)
        if option.w > area.width or option.h > area.height then
            return
        end
        for _, other in options do
            if other.w <= option.w and other.h <= option.h and other.cost <= option.cost then
                return
            end
        end
        table.insert(options, option)
    end

    local function leafOption(leaf, cost)
        local option = { tree = { leaf = leaf }, w = 1, h = 1, cost = cost }
        for _, id in leaf.members do
            local rule = byId[id] and rules[string.lower(byId[id].bundleId or "")]
            option.w = math.max(option.w, rule and rule.minWidth or 1)
            option.h = math.max(option.h, rule and rule.minHeight or 1)
        end
        return option
    end

    local function join(tree, a, b, cost)
        local across = tree.split.orientation == "horizontal"
        return {
            tree = tree,
            w = if across then a.w + b.w + gap else math.max(a.w, b.w),
            h = if across then math.max(a.h, b.h) else a.h + b.h + gap,
            cost = a.cost + b.cost + cost,
        }
    end

    local function measure(tree)
        if tree.leaf then
            return leafOption(tree.leaf, 0)
        end
        return join(tree, measure(tree.first), measure(tree.second), 0)
    end

    -- Every way to tile a group's windows in order, minus those another one beats.
    local function tilings(group, orientation)
        local windows, known = group.members, {}
        local function range(first, last)
            local key = first * 1000 + last
            if known[key] then
                return known[key]
            end
            local options = {}
            known[key] = options
            local members = table.move(windows, first, last, 1, {})
            local active = table.find(members, ctx.windowId or "") or 1
            keep(options, leafOption({ kind = "leaf", members = members, active = active }, TABBED_COST * (last - first)))
            for middle = first, last - 1 do
                local uneven = math.abs((middle - first + 1) - (last - middle))
                for _, way in { "horizontal", "vertical" } do
                    for _, a in range(first, middle) do
                        for _, b in range(middle + 1, last) do
                            local cost = uneven
                            for _, part in { a, b } do
                                if part.tree.split and part.tree.split.orientation == way then
                                    cost += 0.5
                                end
                            end
                            keep(options, join(splitTree(way, a.tree, b.tree), a, b, cost))
                        end
                    end
                end
            end
            return options
        end
        local options = {}
        local even = measure(evenTiles(windows, 1, #windows, orientation))
        even.cost = -1 -- used whenever it fits
        keep(options, even)
        for _, option in range(1, #windows) do
            keep(options, option)
        end
        return options
    end

    -- Untabbed tiles split the opposite way to their surroundings.
    local function untabbed(tree, shouldUntab, parentOrientation)
        local options = {}
        if tree.split then
            local orientation = tree.split.orientation
            local seconds = untabbed(tree.second, shouldUntab, orientation)
            for _, a in untabbed(tree.first, shouldUntab, orientation) do
                for _, b in seconds do
                    keep(options, join({ split = tree.split, first = a.tree, second = b.tree }, a, b, 0))
                end
            end
        elseif #tree.leaf.members > 1 and shouldUntab(tree.leaf) then
            options = tilings(tree.leaf, if parentOrientation then opposite(parentOrientation) else "horizontal")
        else
            keep(options, leafOption(tree.leaf, 0))
        end
        return options
    end

    return function(tree, shouldUntab)
        local best
        for _, option in untabbed(tree, shouldUntab, nil) do
            if not best or option.cost < best.cost then
                best = option
            end
        end
        return best and best.tree
    end
end

return fitter
