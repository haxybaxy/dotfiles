-- Apps -----------------------------------------------------------------------

local wm = omniwm
local apps = require("../config/apps")

for key, name in apps.launchers do
    wm.keymap.set("Option+" .. key, wm.act.launch({ "/usr/bin/open", "-a", name }), { label = "Open " .. name })
end

return {}
