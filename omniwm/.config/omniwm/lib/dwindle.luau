-- Dwindle tree helpers -------------------------------------------------------
-- ctx.dwindle.nodes is the tree in preorder. The first child of a "vertical"
-- split is the bottom one, so it is visited second to keep windows in reading order.

local wm = omniwm

local function opposite(orientation)
    return if orientation == "horizontal" then "vertical" else "horizontal"
end

local function parse(nodes)
    local position = 0
    local function nextNode()
        position += 1
        local node = nodes[position]
        if node.kind == "leaf" then
            return { leaf = node }
        end
        local first = nextNode()
        local second = nextNode()
        return { split = node, first = first, second = second }
    end
    return nextNode()
end

local function collectWindows(tree, into)
    if tree.leaf then
        for _, id in tree.leaf.members do
            table.insert(into, id)
        end
    elseif tree.split.orientation == "vertical" then
        collectWindows(tree.second, into)
        collectWindows(tree.first, into)
    else
        collectWindows(tree.first, into)
        collectWindows(tree.second, into)
    end
    return into
end

-- The opposite of parse.
local function appendNodes(nodes, tree)
    table.insert(nodes, tree.leaf or tree.split)
    if tree.split then
        appendNodes(nodes, tree.first)
        appendNodes(nodes, tree.second)
    end
    return nodes
end

-- Puts a before b in reading order: to its left, or above it.
local function splitTree(orientation, a, b)
    local split = { kind = "split", orientation = orientation, ratio = 1 }
    if orientation == "vertical" then
        a, b = b, a
    end
    return { split = split, first = a, second = b }
end

-- Windows first..last as evenly split tiles, alternating orientation.
local function evenTiles(windows, first, last, orientation)
    if first == last then
        return { leaf = { kind = "leaf", members = { windows[first] }, active = 1 } }
    end
    local middle = first + (last - first + 1) // 2 - 1
    return splitTree(
        orientation,
        evenTiles(windows, first, middle, opposite(orientation)),
        evenTiles(windows, middle + 1, last, opposite(orientation))
    )
end

local function replaceTree(current, nodes)
    wm.dispatch("dwindle", "replace", {
        workspaceId = current.workspaceId,
        revision = current.revision,
        nodes = nodes,
    })
end

-- The focused window's tile when it is tabbed, and whether it fills the workspace.
local function focusedTabs(ctx)
    local nodes = if ctx.dwindle then ctx.dwindle.nodes else {}
    for _, node in nodes do
        if node.kind == "leaf" and #node.members > 1 and table.find(node.members, ctx.windowId) then
            return node, #nodes == 1
        end
    end
    return nil, false
end

-- OmniWM refuses to rearrange a workspace while one of its windows is fullscreen.
local function leaveFullscreen(ctx)
    for _, window in ctx.workspaceWindows or {} do
        if window.id == ctx.windowId and window.fullscreen == "omniwm" then
            wm.dispatch(wm.cmd.toggleFullscreen())
        end
    end
end

return {
    opposite = opposite,
    parse = parse,
    collectWindows = collectWindows,
    appendNodes = appendNodes,
    splitTree = splitTree,
    evenTiles = evenTiles,
    replaceTree = replaceTree,
    focusedTabs = focusedTabs,
    leaveFullscreen = leaveFullscreen,
}
