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
for _, key in ipairs {
  '<C-s>',
  '<S-l>',
  '<S-h>',
  '<M-j>',
  '<M-k>',
  '<Space>bd',
  '<Space>bo',
  '<Space>bb',
  '<Space>w|',
  '<Space><Space>',
  '<Space>/',
  '<Space>,',
  '<Space>ff',
  '<Space>fd',
  '<Space>fr',
  '<Space>fp',
} do
  local map = vim.fn.maparg(key, 'n', false, true)
  check(map.lhs ~= nil, ('missing normal-mode mapping %s'):format(key))
end
check(type(require('core.health').check) == 'function', 'core.health.check is required by :checkhealth')

-- Pickers (docs/ROADMAP.md feature 3): ignore rules behave on a real directory tree, and the pickers open.
local picker = require 'util.picker'
local tmp = vim.fn.tempname()
for _, rel in ipairs {
  'src/main/java/A.java',
  'target/classes/A.class',
  'build/out.txt',
  'node_modules/x/index.js',
  '.github/ci.yml',
  '.git/HEAD',
  'src/B.class',
} do
  vim.fn.mkdir(vim.fs.dirname(tmp .. '/' .. rel), 'p')
  vim.fn.writefile({ 'needle' }, tmp .. '/' .. rel)
end
local function rg_files(show_ignored)
  local cmd = vim.list_extend({ 'rg', '--files', '--no-require-git', '--color=never' }, picker.rg_scope(show_ignored))
  local result = vim.system(cmd, { cwd = tmp, text = true }):wait()
  local files = vim.split(vim.trim(result.stdout), '\n', { trimempty = true })
  table.sort(files)
  return files
end
check(
  vim.deep_equal(rg_files(false), { '.github/ci.yml', 'src/main/java/A.java' }),
  'default scope must hide build output, .class files, and .git but show .github: ' .. vim.inspect(rg_files(false))
)
local all = rg_files(true)
check(vim.tbl_contains(all, 'target/classes/A.class') and not vim.tbl_contains(all, '.git/HEAD'), 'show-ignored scope must include build output but never .git')
vim.cmd('cd ' .. vim.fn.fnameescape(tmp))
local dirs = vim.tbl_map(function(d) return d:sub(#tmp + 2) end, picker.list_dirs(false))
check(
  vim.tbl_contains(dirs, '.github') and vim.tbl_contains(dirs, 'src/main/java') and not vim.tbl_contains(dirs, 'target'),
  'directory list must hide target but keep .github: ' .. vim.inspect(dirs)
)
picker.files()
vim.wait(300)
check(vim.bo.filetype == 'TelescopePrompt', 'files picker must open a Telescope prompt')
vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'x', false)
vim.wait(100)
check(vim.bo.filetype ~= 'TelescopePrompt', '<Esc> must close the picker in one press')
vim.cmd 'cd -'

-- Java environment (docs/ROADMAP.md feature 4): version detection and JDK selection on fake projects and JDKs.
local jenv = require 'lang.java_env'
local function project(files)
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  for name, content in pairs(files) do
    vim.fn.writefile(vim.split(content, '\n'), dir .. '/' .. name)
  end
  return dir
end
check(
  jenv.target_version(project { ['pom.xml'] = '<project><properties><maven.compiler.release>17</maven.compiler.release></properties></project>' }) == 17,
  'pom release 17'
)
check(jenv.target_version(project { ['pom.xml'] = '<project><properties><java.version>1.8</java.version></properties></project>' }) == 8, 'pom 1.8 means 8')
check(jenv.target_version(project { ['.sdkmanrc'] = 'java=21.0.2-tem' }) == 21, '.sdkmanrc 21')
check(jenv.target_version(project { ['build.gradle'] = 'java { toolchain { languageVersion = JavaLanguageVersion.of(25) } }' }) == 25, 'gradle toolchain 25')
check(jenv.target_version(project { ['README'] = 'x' }) == nil, 'no version file means nil')
local fake = {}
for _, v in ipairs { { '8', '1.8.0_392' }, { '17', '17.0.9' }, { '21', '21.0.1' }, { '25', '25' } } do
  local home = vim.fn.tempname()
  vim.fn.mkdir(home, 'p')
  vim.fn.writefile({ 'JAVA_VERSION="' .. v[2] .. '"' }, home .. '/release')
  fake[tonumber(v[1])] = home
  check(jenv.jdk_major(home) == tonumber(v[1]), 'jdk_major ' .. v[2])
end
local saved_java_home = vim.env.JAVA_HOME
vim.env.JAVA_HOME = fake[25]
local home, major = jenv.server_jdk(fake)
check(major == 25 and home == vim.uv.fs_realpath(fake[25]), 'server uses JAVA_HOME when it is 21 or newer')
vim.env.JAVA_HOME = fake[17]
home, major = jenv.server_jdk(fake)
check(major == 21 and home == fake[21], 'server falls back to the lowest JDK 21 or newer')
vim.env.JAVA_HOME = saved_java_home
local runtimes = jenv.runtimes(fake, 17, 21)
check(#runtimes == 4 and runtimes[1].name == 'JavaSE-1.8', 'runtimes list every JDK, 8 as JavaSE-1.8')
local defaults = vim.tbl_filter(function(r) return r.default end, runtimes)
check(#defaults == 1 and defaults[1].name == 'JavaSE-17', 'project target version is the default runtime')
runtimes = jenv.runtimes(fake, 11, 21)
defaults = vim.tbl_filter(function(r) return r.default end, runtimes)
check(#defaults == 1 and defaults[1].name == 'JavaSE-21', 'unavailable target falls back to the server JDK')

-- Completion behaviour (docs/ROADMAP.md feature 5)
local blink = require 'blink.cmp.config'
local preselect = blink.completion.list.selection.preselect
local preselects = preselect
if type(preselect) == 'function' then preselects = preselect() end
check(not preselects, 'completion must not preselect')
check(blink.completion.documentation.auto_show and blink.completion.documentation.auto_show_delay_ms == 150, 'docs must show after 150 ms')
check(blink.signature.enabled, 'signature help must be on')
check(blink.keymap['<Tab>'][1] == 'select_next' and blink.keymap['<CR>'][1] == 'accept', 'Tab selects and Enter accepts')
check(blink.keymap['<C-n>'][1] == 'snippet_forward', '<C-n> jumps to the next snippet placeholder')
check(vim.tbl_contains(blink.sources.default, 'buffer'), 'buffer words are a completion source')

-- Editing helpers (docs/ROADMAP.md feature 6)
vim.cmd 'enew'
vim.api.nvim_feedkeys(vim.keycode 'i(', 'x', false)
check(vim.api.nvim_get_current_line() == '()', 'mini.pairs must close brackets, got ' .. vim.api.nvim_get_current_line())
vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'x', false)
vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'fooBarBaz' })
vim.api.nvim_win_set_cursor(0, { 1, 4 })
vim.api.nvim_feedkeys(vim.keycode 'dis', 'x', false)
check(vim.api.nvim_get_current_line() == 'fooBaz', 'dis must delete a camelCase sub-word, got ' .. vim.api.nvim_get_current_line())
for _, key in ipairs { 'gs', 'gS', '<Space>sr', '<Space>sw' } do
  check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
end
check(vim.fn.maparg('<Space>sr', 'x') ~= '', 'missing visual <leader>sr')
-- Java function-body text object: `dif` clears the body of a method, `daf` removes the method.
local java_file = vim.fn.tempname() .. '.java'
vim.fn.writefile({ 'class A {', '  void f() {', '    int x = 1;', '    int y = 2;', '  }', '}' }, java_file)
vim.cmd('edit ' .. java_file)
local has_java_parser = vim.wait(20000, function() return vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil end, 200)
check(has_java_parser, 'the java treesitter parser must be installed and active')
if has_java_parser then
  vim.api.nvim_win_set_cursor(0, { 3, 6 })
  vim.api.nvim_feedkeys(vim.keycode 'dif', 'x', false)
  check(table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '|') == 'class A {|  void f() {||  }|}', 'dif must clear the method body')
  vim.cmd 'silent! undo'
  vim.api.nvim_win_set_cursor(0, { 3, 6 })
  vim.api.nvim_feedkeys(vim.keycode 'daf', 'x', false)
  check(not table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '|'):find 'void f', 'daf must remove the method')
end
vim.cmd 'bwipeout!'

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
