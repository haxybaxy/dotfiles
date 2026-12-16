-- ~/.config/rex/init.lua
-- Reload with `rex config reload`; check with `rex config check`.
-- Ctrl+Space is the prefix, as in tmux. The pickers need Remote Control on in
-- Rex → Settings → Rex Server, so their floating terminals can ask the app to
-- switch sessions.

-- Project picker: https://github.com/haxybaxy/rex-sessionizer
-- Testing the native picker from the working copy (feature/native-picker).
-- Go back to require("rex-sessionizer") once it's merged and the submodule is bumped.
dofile(os.getenv("HOME") .. "/work/rex-sessionizer/init.lua").setup({ work_dir = "~/work", picker = "native" })
rex.bind("ctrl+space>f", "sessionizer")

-- Plugins managed by Amber: https://github.com/rawnly/amber
-- After adding one, run `rex config reload` and `amber install`.
local amber = dofile(os.getenv("HOME") .. "/.local/share/rex/amber/amber.lua")
amber.setup({
	plugins = {
		-- Worktree pickers via worktrunk: https://github.com/haxybaxy/rex-worktrunk
		{ "haxybaxy/rex-worktrunk", version = "^0.6.0", opts = { base = "@", group = "tab" } },
		-- Ctrl+h/j/k/l across Neovim windows and Rex panes. Neovim has its own copy
		-- (vim.pack); update both together.
		{ "baggiponte/rex-navigator.nvim", opts = { wrap = false } },
	},
})
rex.bind("ctrl+space>g", "worktree")
rex.bind("ctrl+space>d", "worktree_remove")

-- Ctrl+Space starts a key sequence, so press it twice to send one to the
-- terminal, the same trick tmux users use for the prefix key.
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })
