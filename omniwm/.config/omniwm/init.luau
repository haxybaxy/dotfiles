-- AeroSpace-style keybinds, ported from my old aerospace.toml (in git history).
-- These take precedence over any overlapping shortcut saved in settings.luau.
-- OmniWM's require refuses a module that returns nothing, hence `return {}`.

-- Keeps the bar's window order in step with the layout
require("./lib/bar-order").watch()

-- Keybinds
require("./binds/layout")
require("./binds/focus")
require("./binds/move")
require("./binds/workspaces")
require("./binds/launchers")

-- Window rules
require("./rules")

-- New windows join their app's column
require("./lib/app-columns").watch()

-- Service mode
require("./binds/service")
