--
-- File: plugins/configs/lspconfig.lua
-- Description: LSP setup using native vim.lsp (Neovim 0.11+)
-- Author: Kien Nguyen-Tuan <kiennt2609@gmail.com>

local utils = require("utils")

-- Ensure nvim-lspconfig is loaded so it injects default server configurations
-- (like cmd and filetypes) into Neovim's native vim.lsp.config registry.
require("lspconfig")

-- Ensure mason/bin is on PATH without eagerly loading mason.nvim
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if vim.uv.fs_stat(mason_bin) and not vim.env.PATH:find(mason_bin, 1, true) then
    vim.env.PATH = mason_bin .. ":" .. vim.env.PATH
end

-- Load custom server configs
local exist, custom = pcall(require, "custom")
local custom_servers = exist and type(custom) == "table" and custom.formatting_servers or {}

-- Default server configurations
local server_configs = {
    jsonls = {},
    dockerls = {},
    bashls = {},
    gopls = {},
    ruff = {},
    vimls = {},
    yamlls = {},
    ty = {},
    marksman = {},
    lua_ls = {
        settings = {
            Lua = {
                diagnostics = { globals = { "vim" } },
                workspace = {
                    library = vim.api.nvim_get_runtime_file("", true),
                    checkThirdParty = false,
                },
                telemetry = { enable = false },
            },
        },
    },
}

-- Merge custom server configs
utils.merge_tables(server_configs, custom_servers)

-- Base LSP capabilities with blink.cmp completion support (avoids loading blink.cmp on BufReadPre)
local capabilities = vim.tbl_deep_extend("force", vim.lsp.protocol.make_client_capabilities(), {
    textDocument = {
        completion = {
            completionItem = {
                commitCharactersSupport = false,
                deprecatedSupport = true,
                documentationFormat = { "markdown", "plaintext" },
                insertReplaceSupport = true,
                insertTextModeSupport = { valueSet = { 1 } },
                labelDetailsSupport = true,
                preselectSupport = false,
                resolveSupport = {
                    properties = { "documentation", "detail", "additionalTextEdits", "command", "data" },
                },
                snippetSupport = true,
                tagSupport = { valueSet = { 1 } },
            },
            completionList = {
                itemDefaults = { "commitCharacters", "editRange", "insertTextFormat", "insertTextMode", "data" },
            },
            contextSupport = true,
            insertTextMode = 1,
        },
    },
})

vim.lsp.config("*", { capabilities = capabilities })

-- Register and enable each server with native vim.lsp (Neovim 0.11+)
local servers_to_enable = {}
local servers_to_ensure = {}
local has_missing_server = false

for server, config in pairs(server_configs) do
    if config then
        if type(config) == "table" and next(config) ~= nil then
            vim.lsp.config(server, config)
        end

        servers_to_enable[#servers_to_enable + 1] = server

        if config.mason ~= false then
            servers_to_ensure[#servers_to_ensure + 1] = server
            local resolved = vim.lsp.config[server]
            local cmd = resolved and resolved.cmd
            if type(cmd) == "table" and cmd[1] and vim.fn.executable(cmd[1]) == 0 then
                has_missing_server = true
            end
        end
    end
end

vim.lsp.enable(servers_to_enable)

-- Only load mason-lspconfig on BufReadPre if a configured server binary is missing
if has_missing_server then
    vim.schedule(function()
        require("mason-lspconfig").setup({
            ensure_installed = servers_to_ensure,
            automatic_enable = true,
        })
    end)
end
