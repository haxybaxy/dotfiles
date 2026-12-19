-- Workspaces -----------------------------------------------------------------

local wm = omniwm

wm.keymap.set("Option+N", wm.cmd.switchWorkspace("next"))
wm.keymap.set("Option+P", wm.cmd.switchWorkspace("prev"))

return {}
