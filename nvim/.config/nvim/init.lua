vim.g.mapleader = " " -- Set leader key to space

vim.cmd("set number") -- Show line numbers
vim.cmd("set relativenumber") -- relative numbers for the rest

vim.cmd("set ignorecase")
vim.cmd("set smartcase") -- search with / includes all cases unless explicitly capital

vim.cmd("set expandtab") -- spaces instead of tabs
vim.cmd("set tabstop=2") -- 2 spaces for a tab
vim.cmd("set softtabstop=2") -- 2 spaces for soft tab
vim.cmd("set shiftwidth=2") -- 2 spaces for autoindent

vim.o.undofile = true -- Enable persistent undo

vim.o.makeprg = "just"

vim.o.wrap = false -- Disable line wrapping

vim.o.showbreak = "↪" -- Show a special character for wrapped lines

vim.o.cursorline = true -- highlight current line
-- vim.opt.colorcolumn = "100" -- show bar at 100 chars

vim.o.scrolloff = 4 -- start scrolling 4 lines from bottom

vim.o.sidescrolloff = 4 -- start scrolling 4 lines from side

vim.opt.termguicolors = true -- Enable true color support

vim.o.showmode = false -- Don't show mode since we have a statusline

vim.o.splitright = true -- vsplit to the right

vim.opt.foldmethod = "expr" -- code folds with treesitter
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99 -- open all folds by default

-- Allow recursive globbing (**)
vim.opt.path:append("**")

-- Ignore common junk directories when searching
vim.opt.wildignore:append({
	"*/.git/*",
	"*/node_modules/*",
	"*/dist/*",
	"*/build/*",
	"*/venv/*",
	"*/.venv/*",
	"*/__pycache__/*",
	"*.egg-info/*",
	"*/.next/*",
	"*/ios/*",
	"*/android/*",
	"*/.expo/*",
})

-- nicer diagnostic indicators
vim.diagnostic.config({
	signs = {
		-- define text icons per severity
		text = {
			[vim.diagnostic.severity.ERROR] = "●",
			[vim.diagnostic.severity.WARN] = "●",
			[vim.diagnostic.severity.HINT] = "●",
			[vim.diagnostic.severity.INFO] = "●",
		},
	},
	underline = true,
	update_in_insert = false,
})

-- hide all separators
vim.opt.fillchars = {
	vert = " ", -- vertical separator
	vertleft = " ", -- for left separators
	vertright = " ", -- for right separators
	horiz = " ", -- horizontal separator
	horizup = " ", -- for top separators
	horizdown = " ", -- for bottom separators
}
--Keybinds should go under here
--Tab keybinds
vim.keymap.set("n", "<leader>tn", "<Cmd>tabnew<CR>", { silent = true, desc = "New Tab" })
vim.keymap.set("n", "<leader>tx", "<Cmd>tabclose<CR>", { silent = true, desc = "Close Tab" })

for i = 1, 9 do
	vim.keymap.set("n", "<leader>" .. i, "<Cmd>tabnext " .. i .. "<CR>", { desc = "Go to tab " .. i })
end
vim.keymap.set("n", "<leader>0", "<Cmd>tablast<CR>", { desc = "Go to last tab" })

--Copy and pasting
vim.keymap.set({ "n", "v", "x" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
vim.keymap.set(
	{ "n", "v", "x" },
	"<leader>p",
	'"+p',
	{ noremap = true, silent = true, desc = "Paste from system clipboard" }
)

-- Remove search highlights
vim.keymap.set({ "n", "v", "x" }, "<leader>j", "<Cmd>noh<CR>", { desc = "Disable highlight for last search" })

-- QOL quick save
vim.keymap.set("n", "<leader>w", "<Cmd>w<CR>", { silent = true, desc = "Save" })

-- Line navigation: H -> first non-blank, L -> end of line
vim.keymap.set({ "n", "x", "o" }, "H", "^", { desc = "Go to first non-blank character" })
vim.keymap.set({ "n", "x", "o" }, "L", "$", { desc = "Go to end of line" })

-- Multicursor (:help multicursor)
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

-- Like Cmd-D in other editors. Press n instead to skip a match.
vim.keymap.set("n", "<C-n>", function()
	local active = #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
	if not active then
		local word = vim.fn.expand("<cword>")
		if word == "" then
			return
		end
		vim.fn.setreg("/", [[\V\C\<]] .. vim.fn.escape(word, [[\/]]) .. [[\>]])
		vim.fn.search(vim.fn.getreg("/"), "bc", vim.fn.line(".")) -- start of word
	end
	vim.cmd("normal! 1Q")
	vim.fn.search(vim.fn.getreg("/"))
	vim.o.hlsearch = true
end, { desc = "Add cursor, jump to next occurrence" })

-- The default <C-l> clear is taken by rex-navigator
vim.keymap.set("n", "q<Esc>", function()
	vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end, { desc = "Clear multicursors" })

-- autocmds go under here
-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.highlight.on_yank()
	end,
})
-- ide like highlight when stopping cursor
vim.api.nvim_create_autocmd("CursorMoved", {
	group = vim.api.nvim_create_augroup("LspReferenceHighlight", { clear = true }),
	desc = "Highlight references under cursor",
	callback = function()
		-- Only run if the cursor is not in insert mode
		if vim.fn.mode() ~= "i" then
			local clients = vim.lsp.get_clients({ bufnr = 0 })
			local supports_highlight = false
			for _, client in ipairs(clients) do
				if client.server_capabilities.documentHighlightProvider then
					supports_highlight = true
					break -- Found a supporting client, no need to check others
				end
			end

			--Proceed only if an LSP is active AND supports the feature
			if supports_highlight then
				vim.lsp.buf.clear_references()
				vim.lsp.buf.document_highlight()
			end
		end
	end,
})

-- ide like highlight when stopping cursor
vim.api.nvim_create_autocmd("CursorMovedI", {
	group = "LspReferenceHighlight",
	desc = "Clear highlights when entering insert mode",
	callback = function()
		vim.lsp.buf.clear_references()
	end,
})

-- PackChanged hook for treesitter (must be before first vim.pack.add)
vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if name == "nvim-treesitter" and kind ~= "delete" then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
	end,
})
