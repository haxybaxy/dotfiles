-- Windows --------------------------------------------------------------------

local wm = omniwm
local apps = require("./config/apps")

wm.rule({ bundleId = "com.apple.finder", layout = "float" })

-- Every new window of these apps opens on its workspace, not just the first one.
for workspace, bundleIds in apps.homes do
    for _, bundleId in bundleIds do
        wm.rule({ bundleId = bundleId, assignToWorkspace = workspace, assignToWorkspaceForAllWindows = true })
    end
end

-- A new window gets a tabbed column of its own; lib/app-columns moves it into
-- its app's column when there is one.
wm.placement({ niri = { otherwise = { kind = "own-column", tabbed = true } } })

return {}
