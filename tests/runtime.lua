-- Runtime checks. Executed inside a headless Neovim that has already loaded the config:
--   nvim --headless "+luafile tests/runtime.lua" +qa
-- Exits with code 1 on failure (os.exit), so it works with scripts/check.sh.

local failures = {}
local function check(ok, msg)
  if not ok then table.insert(failures, msg) end
end

check(vim.g.mapleader == ' ', ('mapleader must be <Space>, got %q'):format(vim.g.mapleader))
check(vim.g.maplocalleader == ' ', ('maplocalleader must be <Space>, got %q'):format(vim.g.maplocalleader))
for _, mod in ipairs { 'core', 'plugins', 'util' } do
  check(package.loaded[mod] ~= nil, ('module %s was not loaded by init.lua'):format(mod))
end

-- Foundation options and keys (docs/ROADMAP.md feature 1).
check(vim.o.shiftwidth == 4 and vim.o.expandtab, 'indent must be four spaces')
check(not vim.o.swapfile and vim.o.undofile, 'swap must be off and undofile on')
check(vim.o.diffopt:find 'iwhiteall' ~= nil, 'diffopt must ignore whitespace')
for _, key in ipairs { '<C-s>', '<S-l>', '<S-h>', '<M-j>', '<M-k>', '<Space>bd', '<Space>bo', '<Space>bb', '<Space>w|' } do
  local map = vim.fn.maparg(key, 'n', false, true)
  check(map.lhs ~= nil, ('missing normal-mode mapping %s'):format(key))
end
check(type(require('core.health').check) == 'function', 'core.health.check is required by :checkhealth')

-- Every user-visible mapping in normal mode must carry a description for which-key.
-- Mappings from plugins are included on purpose: if a plugin omits desc, add one in its config.
local leader = vim.keycode '<Space>'
local missing_desc = {}
for _, map in ipairs(vim.api.nvim_get_keymap 'n') do
  if map.lhs:sub(1, #leader) == leader and (map.desc == nil or map.desc == '') then table.insert(missing_desc, map.lhs) end
end
check(#missing_desc == 0, ('leader mappings without desc: %s'):format(table.concat(missing_desc, ', ')))

if #failures > 0 then
  for _, msg in ipairs(failures) do
    io.stderr:write('FAIL ' .. msg .. '\n')
  end
  io.stderr:write(('runtime: %d failure(s)\n'):format(#failures))
  os.exit(1)
end

print 'runtime: OK'
