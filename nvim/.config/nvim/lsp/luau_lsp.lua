-- No Homebrew formula: put the binary from
-- https://github.com/JohnnyMorganz/luau-lsp/releases in ~/.local/bin
local function is_definitions(name)
    return name:match('%.d%.luau$') ~= nil
end

---@type vim.lsp.Config
return {
    -- Load every *.d.luau in the project root as global type definitions.
    -- OmniWM ships one for settings.luau/init.luau and another for shell/.
    cmd = function(dispatchers, config)
        local cmd = { 'luau-lsp', 'lsp' }
        if config.root_dir then
            for name in vim.fs.dir(config.root_dir) do
                if is_definitions(name) then
                    local id = name:gsub('%.d%.luau$', ''):gsub('[^%w_-]', '_')
                    table.insert(cmd, ('--definitions:@%s=%s'):format(id, vim.fs.joinpath(config.root_dir, name)))
                end
            end
        end
        return vim.lsp.rpc.start(cmd, dispatchers, { cwd = config.root_dir })
    end,
    filetypes = { 'luau' },
    root_dir = function(bufnr, on_dir)
        on_dir(vim.fs.root(bufnr, { is_definitions, '.luaurc', '.git' }))
    end,
    settings = {
        ['luau-lsp'] = {
            platform = { type = 'standard' }, -- defaults to Roblox
            sourcemap = { enabled = false }, -- Roblox only
            inlayHints = { -- off by default; needed for <leader>ih
                parameterNames = 'all',
                parameterTypes = true,
                variableTypes = true,
                functionReturnTypes = true,
            },
        },
    },
}
