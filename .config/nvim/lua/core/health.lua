-- `:checkhealth core` and the startup warning share this list. Keep docs/SETUP.md in sync.
local M = {}

---@class core.Tool
---@field exe string
---@field alt? string alternative executable name (e.g. Debian's fdfind)
---@field required boolean
---@field why string

---@type core.Tool[]
M.tools = {
  { exe = 'git', required = true, why = 'plugin management (vim.pack), git signs' },
  { exe = 'rg', required = true, why = 'project grep' },
  { exe = 'fd', alt = 'fdfind', required = true, why = 'file and directory pickers' },
  { exe = 'curl', required = false, why = 'downloads the Java language server' },
  { exe = 'tar', required = false, why = 'unpacks the Java language server' },
  { exe = 'make', required = false, why = 'builds telescope-fzf-native and LuaSnip regex support' },
  { exe = 'unzip', required = false, why = 'Java dependency index (jar contents)' },
  { exe = 'java', required = false, why = 'Java language server and projects' },
  { exe = 'mvn', required = false, why = 'Maven projects' },
  { exe = 'node', required = false, why = 'JavaScript/TypeScript tooling, several language servers' },
  { exe = 'python3', required = false, why = 'Python tooling' },
  { exe = 'go', required = false, why = 'Go tooling' },
  { exe = 'cargo', required = false, why = 'Rust tooling' },
  { exe = 'kotlinc', required = false, why = 'Kotlin tooling' },
  { exe = 'docker', required = false, why = 'Docker tooling' },
}

---@param tool core.Tool
---@return boolean
local function found(tool) return vim.fn.executable(tool.exe) == 1 or (tool.alt ~= nil and vim.fn.executable(tool.alt) == 1) end

---@return string[] names of required tools that are missing
function M.missing_required()
  local missing = {}
  for _, tool in ipairs(M.tools) do
    if tool.required and not found(tool) then table.insert(missing, tool.exe) end
  end
  return missing
end

function M.check()
  vim.health.start 'core: external tools'
  for _, tool in ipairs(M.tools) do
    if found(tool) then
      vim.health.ok(('%s found'):format(tool.exe))
    elseif tool.required then
      vim.health.error(('%s is missing (%s)'):format(tool.exe, tool.why), 'See docs/SETUP.md for install steps')
    else
      vim.health.warn(('%s is missing (%s)'):format(tool.exe, tool.why), 'Only needed for the matching language; see docs/SETUP.md')
    end
  end

  vim.health.start 'core: Neovim'
  if vim.fn.has 'nvim-0.12' == 1 then
    vim.health.ok(('Neovim %s'):format(tostring(vim.version())))
  else
    vim.health.error(('Neovim 0.12 or newer is required, found %s'):format(tostring(vim.version())))
  end
end

return M
