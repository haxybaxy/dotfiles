local amber = dofile(os.getenv("HOME") .. "/.local/share/rex/amber/amber.lua")
amber.setup({
	plugins = {
		{ "haxybaxy/rex-sessionizer", version = "^0.3.0", opts = { work_dir = "~/work" } },
		{ "haxybaxy/rex-worktrunk", version = "^0.6.0", opts = { base = "@", group = "tab" } },
		{ "baggiponte/rex-navigator.nvim", opts = { wrap = false } },
	},
})
rex.bind("ctrl+space>f", "sessionizer")
rex.bind("ctrl+space>g", "worktree")
rex.bind("ctrl+space>d", "worktree_remove")

-- Ctrl+Space starts a key sequence, so press it twice to send one to the
-- terminal, the same trick tmux users use for the prefix key.
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })
