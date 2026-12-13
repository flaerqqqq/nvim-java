-- Language tooling installed on demand (roadmap feature 9, ADR 0004).
-- The first time a file of a configured type is opened, ask once, install the Mason packages, then enable the servers.
-- Java is separate: lang/java.lua and lang/java_server.lua install at first launch.
local M = {}

---@class lang.Spec
---@field filetypes string[]
---@field lsp? string[] nvim-lspconfig server names to enable
---@field packages? string[] Mason package names
---@field formatters? table<string, string[]> conform formatters by filetype

---@type table<string, lang.Spec>
M.languages = {
  lua = { filetypes = { 'lua' }, lsp = { 'lua_ls' }, packages = { 'lua-language-server', 'stylua' }, formatters = { lua = { 'stylua' } } },
  shell = {
    filetypes = { 'sh', 'bash', 'zsh' },
    lsp = { 'bashls' },
    packages = { 'bash-language-server', 'shellcheck', 'shfmt' },
    formatters = { sh = { 'shfmt' }, bash = { 'shfmt' } },
  },
  docker = { filetypes = { 'dockerfile' }, lsp = { 'dockerls' }, packages = { 'dockerfile-language-server', 'hadolint' } },
  yaml = { filetypes = { 'yaml' }, lsp = { 'yamlls' }, packages = { 'yaml-language-server' } },
  json = {
    filetypes = { 'json', 'jsonc' },
    lsp = { 'jsonls' },
    packages = { 'json-lsp', 'prettier' },
    formatters = { json = { 'prettier' }, jsonc = { 'prettier' } },
  },
  toml = { filetypes = { 'toml' }, lsp = { 'taplo' }, packages = { 'taplo' } },
  markdown = { filetypes = { 'markdown' }, lsp = { 'marksman' }, packages = { 'marksman' } },
  sql = { filetypes = { 'sql' }, packages = { 'sqlfluff' } },
  xml = { filetypes = { 'xml', 'xsd', 'xslt' }, lsp = { 'lemminx' }, packages = { 'lemminx' } },
  go = { filetypes = { 'go', 'gomod' }, lsp = { 'gopls' }, packages = { 'gopls', 'goimports' }, formatters = { go = { 'goimports' } } },
  rust = { filetypes = { 'rust' }, lsp = { 'rust_analyzer' }, packages = { 'rust-analyzer' }, formatters = { rust = { 'rustfmt' } } },
  python = { filetypes = { 'python' }, lsp = { 'pyright', 'ruff' }, packages = { 'pyright', 'ruff' }, formatters = { python = { 'ruff_format' } } },
  web = {
    filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
    lsp = { 'ts_ls' },
    packages = { 'typescript-language-server', 'prettier' },
    formatters = { javascript = { 'prettier' }, javascriptreact = { 'prettier' }, typescript = { 'prettier' }, typescriptreact = { 'prettier' } },
  },
  html = { filetypes = { 'html' }, lsp = { 'html' }, packages = { 'html-lsp', 'prettier' }, formatters = { html = { 'prettier' } } },
  css = {
    filetypes = { 'css', 'scss', 'less' },
    lsp = { 'cssls' },
    packages = { 'css-lsp', 'prettier' },
    formatters = { css = { 'prettier' }, scss = { 'prettier' }, less = { 'prettier' } },
  },
  kotlin = { filetypes = { 'kotlin' }, lsp = { 'kotlin_language_server' }, packages = { 'kotlin-language-server', 'ktlint' } },
  -- Formats without a server get syntax highlighting only
  csv = { filetypes = { 'csv', 'tsv' } },
}

---@param filetype string
---@return string|nil key
---@return lang.Spec|nil
function M.spec_for(filetype)
  for key, spec in pairs(M.languages) do
    if vim.tbl_contains(spec.filetypes, filetype) then return key, spec end
  end
end

---@return table<string, string[]> conform formatters_by_ft for every language
function M.formatters()
  local result = {}
  for _, spec in pairs(M.languages) do
    for ft, formatters in pairs(spec.formatters or {}) do
      result[ft] = formatters
    end
  end
  return result
end

---@param spec lang.Spec
---@return string[] Mason packages that are not installed yet
function M.missing(spec)
  local registry = require 'mason-registry'
  local missing = {}
  for _, name in ipairs(spec.packages or {}) do
    local ok, pkg = pcall(registry.get_package, name)
    if ok and not pkg:is_installed() then table.insert(missing, name) end
  end
  return missing
end

--- Asks whether to install. Replaced in tests; headless sessions never prompt.
---@param message string
---@return boolean
function M.prompt(message)
  if #vim.api.nvim_list_uis() == 0 then return false end
  return vim.fn.confirm(message, '&Yes\n&No', 2) == 1
end

---@param spec lang.Spec
local function enable(spec)
  for _, server in ipairs(spec.lsp or {}) do
    vim.lsp.enable(server)
  end
  -- Buffers that were opened before the install finished do not get the server on their own
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.tbl_contains(spec.filetypes, vim.bo[buf].filetype) then
      vim.api.nvim_exec_autocmds('FileType', { buffer = buf, modeline = false })
    end
  end
end

local handled = {}

---@param key string
---@param spec lang.Spec
function M.ensure(key, spec)
  if handled[key] then return end
  handled[key] = true
  local missing = M.missing(spec)
  if #missing == 0 then return enable(spec) end
  if not M.prompt(('Install %s tools for %s?\n%s'):format(key, key, table.concat(missing, ', '))) then return end

  local registry = require 'mason-registry'
  registry.refresh(function()
    local pending = #missing
    for _, name in ipairs(missing) do
      local ok, pkg = pcall(registry.get_package, name)
      if not ok then
        pending = pending - 1
        vim.notify(('Mason has no package %s'):format(name), vim.log.levels.WARN)
      else
        pkg:install({}, function(success, err)
          vim.schedule(function()
            if not success then vim.notify(('Installing %s failed: %s'):format(name, tostring(err)), vim.log.levels.WARN) end
            pending = pending - 1
            if pending == 0 then enable(spec) end
          end)
        end)
      end
    end
    if pending == 0 then enable(spec) end
  end)
end

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('lang-tools', { clear = true }),
  callback = function(ev)
    local key, spec = M.spec_for(ev.match)
    if key and spec then M.ensure(key, spec) end
  end,
})

return M
