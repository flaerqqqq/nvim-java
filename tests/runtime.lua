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
  '<Space>wv',
  '<Space><Space>',
  '<Space>/',
  '<Space>,',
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
-- The finder's scope is a list of exclude globs; run it through rg the way snacks does
local function rg_files(show_ignored)
  local cmd = { 'rg', '--files', '--no-require-git', '--color=never', '--hidden' }
  local fake = { opts = { ignored = show_ignored, exclude = nil }, list = { set_target = function() end }, find = function() end }
  fake.opts.ignored = not show_ignored -- show_all flips it, so start from the opposite state
  picker.show_all(fake)
  if fake.opts.ignored then table.insert(cmd, '--no-ignore') end
  for _, glob in ipairs(fake.opts.exclude) do
    vim.list_extend(cmd, { '-g', '!' .. glob })
  end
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
check(#Snacks.picker.get() == 1 and vim.bo.filetype == 'snacks_picker_input', 'files picker must open a snacks prompt')
vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'x', false)
vim.wait(200)
check(#Snacks.picker.get() == 0, '<Esc> must close the picker in one press')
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

-- New Java file flow (docs/ROADMAP.md feature 7), without UI
local jnew = require 'lang.java_new'
local keys = vim.tbl_map(function(t) return t.key end, jnew.list_templates())
check(
  vim.deep_equal(vim.list_slice(keys, 1, 6), { 'class', 'interface', 'enum', 'record', 'abstract_class', 'annotation' }),
  'template order: ' .. table.concat(keys, ',')
)
check(#keys == 12 and vim.tbl_contains(keys, 'controller') and vim.tbl_contains(keys, 'junit_test'), 'all twelve templates must be present')
check(jnew.package_from_path '/p/src/main/java/com/acme/app' == 'com.acme.app', 'package from main path')
check(jnew.package_from_path '/p/src/test/java/com/acme' == 'com.acme', 'package from test path')
check(jnew.package_from_path '/p/docs' == nil, 'no package outside src/*/java')
check(jnew.parse_name 'dto.request.UserDto' == 'UserDto', 'dot notation name')
check(jnew.parse_name '1Bad' == nil and jnew.parse_name 'a-b' == nil, 'invalid names are rejected')
local proj = vim.fn.tempname()
local base = proj .. '/src/main/java/com/acme'
vim.fn.mkdir(base, 'p')
for _, tpl in ipairs(jnew.list_templates()) do
  local path, err = jnew.create(base, tpl, 'dto.Sample' .. tpl.key:gsub('_', ''))
  check(path ~= nil, 'create ' .. tpl.key .. ': ' .. tostring(err))
  if path then
    local text = table.concat(vim.fn.readfile(path), '\n')
    check(text:find('package com.acme.dto;', 1, true) ~= nil and not text:find('{{', 1, true), 'rendered ' .. tpl.key)
    check(jnew.body_line(vim.fn.readfile(path)) ~= nil or tpl.key == 'annotation', 'body line for ' .. tpl.key)
  end
end
local dup, dup_err = jnew.create(base, jnew.list_templates()[1], 'dto.Sampleclass')
check(dup == nil and dup_err:find 'already exists', 'existing files are never overwritten')
local bare, _ = jnew.create(vim.fn.tempname(), jnew.list_templates()[1], 'Plain')
check(bare ~= nil and vim.fn.readfile(bare)[1] == 'public class Plain {', 'no package line outside src/main/java')

-- Interactive flow with stubbed prompts: the new file opens with the cursor inside the type body
do
  local select_orig, input_orig = vim.ui.select, vim.ui.input
  vim.ui.select = function(items, _, on_choice) on_choice(items[1]) end
  vim.ui.input = function(_, on_confirm) on_confirm 'svc.Greeter' end
  jnew.create_interactive(base)
  vim.ui.select, vim.ui.input = select_orig, input_orig
  check(vim.api.nvim_buf_get_name(0):find 'com/acme/svc/Greeter.java', 'the new file must be opened')
  check(vim.api.nvim_win_get_cursor(0)[1] == 4, 'cursor must be inside the class body, got line ' .. vim.api.nvim_win_get_cursor(0)[1])
  vim.cmd 'bwipeout!'
end
check(vim.fn.maparg('<Space>nj', 'n') ~= '' and vim.fn.maparg('<Space>nd', 'n') ~= '' and vim.fn.maparg('<Space>nf', 'n') ~= '', 'New keys must be mapped')

-- Language tooling on demand (docs/ROADMAP.md feature 9)
local tools = require 'lang.tools'
local lua_key, lua_spec = tools.spec_for 'lua'
check(lua_key == 'lua' and lua_spec and vim.tbl_contains(lua_spec.packages, 'stylua'), 'lua spec')
for _, ft in ipairs {
  'sh',
  'dockerfile',
  'yaml',
  'json',
  'toml',
  'markdown',
  'sql',
  'xml',
  'go',
  'rust',
  'python',
  'javascript',
  'typescript',
  'kotlin',
  'html',
  'css',
  'csv',
} do
  check(tools.spec_for(ft) ~= nil, 'no language spec for filetype ' .. ft)
end
check(tools.spec_for 'java' == nil, 'Java is handled by lang/java.lua, not on-demand tools')
check(tools.formatters().lua[1] == 'stylua' and tools.formatters().java == nil, 'formatters map')
check(not tools.prompt 'never prompts when headless', 'headless sessions must not prompt')
check(vim.g.autoformat == true and vim.fn.maparg('<Space>tf', 'n') ~= '', 'format on save is on by default with a toggle')
for _, spec in pairs(tools.languages) do
  for _, name in ipairs(spec.packages or {}) do
    local ok = pcall(require('mason-registry').get_package, name)
    check(ok, 'Mason has no package ' .. name)
  end
end

-- Problems list (docs/ROADMAP.md feature 10)
do
  vim.cmd 'enew'
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'one', 'two' })
  vim.api.nvim_buf_set_name(buf, vim.fn.tempname() .. '.txt')
  local ns = vim.api.nvim_create_namespace 'runtime-test'
  vim.diagnostic.set(ns, buf, { { lnum = 1, col = 0, message = 'broken', severity = vim.diagnostic.severity.ERROR } })
  vim.api.nvim_feedkeys(vim.keycode '<Space>xx', 'x', false)
  check(#vim.fn.getqflist() == 1 and vim.fn.getqflist()[1].text:find 'broken', '<leader>xx must fill the quickfix list')
  vim.api.nvim_feedkeys(vim.keycode '<Space>xq', 'x', false)
  check(vim.fn.getqflist({ winid = 0 }).winid == 0, '<leader>xq must close an open quickfix list')
  vim.diagnostic.reset(ns, buf)
  vim.cmd 'cclose | bwipeout!'
  for _, key in ipairs { '<Space>xb', '<Space>xl', '<Space>xt', ']t', '[t' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
  end
  check(vim.fn.maparg('<Space>q', 'n') == '', '<leader>q is reserved for sessions')
end

-- Folding (docs/ROADMAP.md feature 12)
check(vim.o.foldlevel == 99 and vim.o.foldcolumn == '0' and vim.o.foldenable, 'folds must start open with no fold column')

-- Sessions and undo history (docs/ROADMAP.md features 13 and 14)
for _, key in ipairs { '<Space>qs', '<Space>ql', '<Space>u', '<Space>U' } do
  check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
end
vim.api.nvim_feedkeys(vim.keycode '<Space>U', 'x', false)
local undo_open = false
for _, win in ipairs(vim.api.nvim_list_wins()) do
  if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'nvim-undotree' then undo_open = true end
end
check(undo_open, '<leader>U must open the built-in undo tree')
vim.wait(300)
vim.cmd 'only'

-- Java tools (docs/ROADMAP.md features 17 to 20): test/source jump mapping
local jkeys = require 'lang.java_keys'
check(jkeys.counterpart '/p/src/main/java/com/acme/Foo.java' == '/p/src/test/java/com/acme/FooTest.java', 'source to test')
check(jkeys.counterpart '/p/src/test/java/com/acme/FooTest.java' == '/p/src/main/java/com/acme/Foo.java', 'test to source')
check(jkeys.counterpart '/p/src/test/java/com/acme/FooIT.java' == '/p/src/main/java/com/acme/Foo.java', 'integration test to source')
check(jkeys.counterpart '/p/docs/Foo.java' == nil, 'no counterpart outside src/*/java')

-- HTTP client (docs/ROADMAP.md feature 16)
do
  local http = require 'http'
  local requests, vars = http.parse {
    '@host = http://x.test',
    '### one',
    '# @name first',
    'POST {{host}}/a HTTP/1.1',
    'Content-Type: application/json',
    '',
    '{"k": "{{token}}"}',
    '',
    '###',
    'GET {{host}}/b',
  }
  check(#requests == 2 and vars.host == 'http://x.test', 'http.parse finds two requests and a file variable')
  check(requests[1].method == 'POST' and requests[1].name == 'first' and requests[1].body == '{"k": "{{token}}"}', 'http.parse reads method, name, body')
  check(requests[1].headers['Content-Type'] == 'application/json', 'http.parse reads headers')
  check(requests[2].method == 'GET' and requests[2].url == '{{host}}/b', 'http.parse defaults and keeps variables')
  check(http.request_at(requests, 4) == requests[1] and http.request_at(requests, 10) == requests[2], 'request_at picks the block of the cursor')
  local cmd, unknown = http.build_command(requests[1], { host = 'http://x.test' })
  check(cmd[8] == 'http://x.test/a' and vim.tbl_contains(unknown, 'token'), 'build_command substitutes and reports unknown variables')
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  vim.fn.writefile({ '{"$shared":{"a":"1"},"dev":{"b":"2"},"prod":{"b":"3"}}' }, dir .. '/http-client.env.json')
  vim.fn.writefile({ '{"dev":{"b":"secret"}}' }, dir .. '/http-client.private.env.json')
  local env = http.env_variables(dir, 'dev')
  check(env.a == '1' and env.b == 'secret', 'private env file overrides the public one')
  check(vim.deep_equal(http.env_names(dir), { 'dev', 'prod' }), 'env_names skips $shared')
  local lines, ft = http.format_response 'HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n{"a":1}'
  check(lines[1] == 'HTTP/1.1 200 OK' and ft == 'json', 'format_response splits status and picks json')
  vim.cmd 'enew'
  vim.api.nvim_exec_autocmds('FileType', { pattern = 'http' })
  for _, key in ipairs { '<Space>rr', '<Space>re', '<Space>rc' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s in http buffers'):format(key))
  end
  vim.cmd 'enew'
end

-- Spring Boot (docs/ROADMAP.md feature 15)
do
  local root = vim.fn.tempname()
  vim.fn.mkdir(root, 'p')
  vim.fn.writefile({ '<project><parent><artifactId>spring-boot-starter-parent</artifactId></parent></project>' }, root .. '/pom.xml')
  local spring = require 'lang.spring'
  check(spring.is_spring_project(root), 'a pom with spring-boot-starter-parent is a Spring project')
  local plain = vim.fn.tempname()
  vim.fn.mkdir(plain, 'p')
  vim.fn.writefile({ '<project></project>' }, plain .. '/pom.xml')
  check(not spring.is_spring_project(plain), 'a plain pom is not a Spring project')
  check(vim.fn.maparg('<Space>jS', 'n') ~= '', 'missing <leader>jS')
  local ok, registry = pcall(require, 'mason-registry')
  if ok then check(pcall(registry.get_package, 'vscode-spring-boot-tools'), 'vscode-spring-boot-tools must exist in the Mason registry') end
end

-- Markdown preview (docs/ROADMAP.md feature 21)
do
  vim.cmd 'enew'
  vim.bo.filetype = 'markdown'
  check(vim.fn.maparg('<Space>cp', 'n') ~= '', 'missing <leader>cp in markdown buffers')
  check(vim.fn.exists ':MarkdownPreviewToggle' == 2, 'markdown-preview command must exist')
  vim.cmd 'enew'
end

-- UI and Lombok (user request after the roadmap)
check(vim.g.colors_name == 'gruvbox' and vim.o.background == 'dark', 'colorscheme must be gruvbox dark')
check(vim.g.have_nerd_font == true, 'icons are on unless lua/local.lua turns them off')
do
  local lombok = require 'lang.java_lombok'
  check(lombok.path():match 'lombok%-%d+%.%d+%.%d+%.jar$' ~= nil, 'lombok jar path carries its version')
end

-- File tree polish
do
  local tree = require 'util.tree'
  check(tree.sort({ type = 'file', name = 'File2' }, { type = 'file', name = 'File10' }), 'natural sort: File2 before File10')
  check(tree.sort({ type = 'directory', name = 'z' }, { type = 'file', name = 'a' }), 'folders sort before files')
  check(tree.sort({ type = 'file', name = 'alpha' }, { type = 'file', name = 'Zeta' }), 'sort ignores case')
  check(type(tree.sort({ type = 'dir', path = 'foo' }, { type = 'dir', path = 'baz' })) == 'boolean', 'sort survives neo-tree validity probe')
  local panel = vim.api.nvim_get_hl(0, { name = 'NeoTreeNormal' }).bg
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal' }).bg
  check(panel and normal and panel ~= normal, 'the tree panel has its own background')
end

-- One global status bar
check(vim.o.laststatus == 3, 'laststatus must be 3 (a single global status bar)')

-- Left gutter: same background as the editor, git signs only
do
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal' }).bg
  local sign = vim.api.nvim_get_hl(0, { name = 'SignColumn' }).bg
  check(sign == nil or sign == normal, 'the sign column must not have its own background')
  check(vim.diagnostic.config().signs == false, 'diagnostics must not use the sign column')
  check(vim.o.signcolumn == 'yes:1', 'the sign column is one cell wide')
end

-- Indent guides are hairlines, including the scope guide
do
  local cfg = require('snacks').config.indent
  check(cfg.indent.char == '▏' and cfg.scope.char == '▏', 'indent and scope guides must both use the one-eighth block')
end

-- Hairline borders on floating windows
do
  check(vim.o.winborder:find('▏', 1, true) ~= nil, 'winborder must be the hairline set')
  check(vim.api.nvim_get_hl(0, { name = 'FloatBorder' }).fg == require('util.theme').fg 'Comment', "float borders take the theme's comment colour")
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, false, { relative = 'editor', row = 1, col = 1, width = 10, height = 2 })
  check(vim.api.nvim_win_get_config(win).border ~= nil and #vim.api.nvim_win_get_config(win).border == 8, 'a plain float picks up winborder')
  vim.api.nvim_win_close(win, true)
end

-- The command line is hidden when unused
check(vim.o.cmdheight == 0 and vim.o.laststatus == 3, 'cmdheight 0 needs the global status bar')

-- Tree style: folder colours, focus dimming
do
  local tree = require 'util.tree'
  check(tree.folder_highlight 'src/main/java/com/acme' == 'NeoTreeFolderSrc', 'merged src rows take the src colour')
  vim.api.nvim_set_hl(0, 'NeoTreeFolderMuted', {})
  local previous_ft = vim.bo.filetype
  vim.bo.filetype = 'neo-tree' -- full strength, no focus fade
  tree.highlights()
  vim.bo.filetype = previous_ft
  check(
    vim.api.nvim_get_hl(0, { name = 'NeoTreeFolderMuted' }).fg == require('util.theme').fg 'Directory',
    'plain folders use the theme directory colour, same as their names'
  )
  check(tree.folder_highlight 'test' == 'NeoTreeFolderTest', 'test folders have their own colour')
  check(tree.folder_highlight 'docs' == 'NeoTreeFolderMuted', 'other folders share one muted colour')
  local function fg(name) return vim.api.nvim_get_hl(0, { name = name, link = false }).fg end
  local full_strength = require('util.theme').fg 'Directory'
  vim.api.nvim_set_hl(0, 'NeoTreeDirectoryName', { fg = full_strength })
  tree.highlights()
  vim.cmd 'enew'
  tree.focus_changed()
  check(fg 'NeoTreeDirectoryName' ~= full_strength, 'tree names dim while the editor has focus')
  local normal_fg = vim.api.nvim_get_hl(0, { name = 'Normal' }).fg
  check(fg 'NeoTreeFileName' ~= normal_fg, 'file names fade too, not only folders')
  vim.cmd 'bwipeout!'
end

-- Wrapping: off for code, soft wrap at words for prose
do
  check(vim.o.wrap == false and vim.o.sidescrolloff > 0, 'wrapping is off by default')
  vim.cmd 'enew'
  vim.bo.filetype = 'lua'
  vim.api.nvim_exec_autocmds('BufWinEnter', { buffer = 0 })
  check(vim.wo.wrap == false, 'code does not wrap')
  vim.cmd 'enew'
  vim.bo.filetype = 'text'
  vim.api.nvim_exec_autocmds('BufWinEnter', { buffer = 0 })
  check(vim.wo.wrap and vim.wo.linebreak, 'text wraps at words')
  check(vim.fn.maparg('j', 'n', false, true).expr == 1, 'j moves by display line in prose')
  vim.cmd 'enew'
  vim.bo.filetype = 'lua'
  vim.api.nvim_exec_autocmds('BufWinEnter', { buffer = 0 })
  check(vim.wo.wrap == false and vim.fn.maparg('j', 'n') == '', 'wrapping and the j mapping do not leak into code buffers')
  vim.api.nvim_feedkeys(vim.keycode '<Space>tw', 'x', false)
  check(vim.wo.wrap == true, '<leader>tw toggles wrapping on')
  vim.api.nvim_feedkeys(vim.keycode '<Space>tw', 'x', false)
  check(vim.wo.wrap == false, '<leader>tw toggles wrapping off')
  vim.cmd 'enew'
end

-- Window keys
do
  for _, key in ipairs { '<Space>ws', '<Space>wv', '<Space>wq' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
  end
  for _, key in ipairs { '<Space>w-', '<Space>w|', '<Space>wd' } do
    check(vim.fn.maparg(key, 'n') == '', ('old mapping %s must be gone'):format(key))
  end
  vim.cmd 'only'
  vim.api.nvim_feedkeys(vim.keycode '<Space>wv', 'x', false)
  vim.api.nvim_feedkeys(vim.keycode '<Space>ws', 'x', false)
  check(#vim.api.nvim_list_wins() == 3, '<leader>wv and <leader>ws each add a window')
  vim.api.nvim_feedkeys(vim.keycode '<Space>wq', 'x', false)
  check(#vim.api.nvim_list_wins() == 2, '<leader>wq closes the window')
  vim.cmd 'only'
end

-- Splits are colour bands without line characters
do
  local fill = vim.opt.fillchars:get()
  check(fill.vert == ' ' and fill.horiz == ' ' and fill.verthoriz == ' ', 'separators have no line characters')
  local sep = vim.api.nvim_get_hl(0, { name = 'WinSeparator', link = false })
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false }).bg
  check(sep.bg and sep.bg ~= normal and sep.fg == sep.bg, 'the separator band is its own shade')
end

-- Markdown rendering follows the theme and toggles
do
  local theme = require 'util.theme'
  check(pcall(require, 'render-markdown'), 'render-markdown.nvim loads')
  check(vim.fn.maparg('<Space>tm', 'n') ~= '', '<leader>tm toggles markdown rendering')
  check(require('render-markdown.state').config.anti_conceal.enabled == false, 'the cursor line stays rendered')
  local tint = vim.api.nvim_get_hl(0, { name = 'RenderMarkdownH1Bg', link = false }).bg
  check(tint and tint ~= theme.bg 'Normal', 'markdown heading background is a tint of the theme, not a fixed colour')
end

-- Working next to a coding agent
do
  check(vim.o.autoread, 'autoread is on so files an agent edits are picked up')
  for _, key in ipairs { '<Space>gv', '<Space>gh', '<Space>gH', '<Space>yr', '<Space>yp' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
  end
  vim.cmd 'edit tests/runtime.lua'
  vim.api.nvim_win_set_cursor(0, { 3, 0 })
  vim.api.nvim_feedkeys(vim.keycode '<Space>yr', 'x', false)
  check(vim.fn.getreg '"' == '@tests/runtime.lua#L3', 'yr copies an @path#Lline reference')
  vim.cmd 'enew'
  vim.cmd 'edit tests/runtime.lua:5:2'
  vim.wait(300)
  check(
    vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':t') == 'runtime.lua' and vim.api.nvim_win_get_cursor(0)[1] == 5,
    'file:line:col opens at the position'
  )
  check(pcall(require, 'bqf') and pcall(require, 'codediff'), 'codediff and bqf load')
  vim.cmd 'enew'
end

-- Finder look: compact dropdown, wide layout with preview for text search, borderless shades of the theme
do
  local style = require 'util.finder_style'
  local opts = style.options()
  check(opts.layout == 'dropdown' and opts.layouts.dropdown.hidden[1] == 'preview', 'finders are a compact dropdown with the preview off')
  check(opts.sources.grep.layout == 'wide' and opts.sources.lsp_references.layout == 'wide', 'text search and references show a preview beside the results')
  check(opts.formatters.file.filename_first and opts.formatters.file.truncate == 'center', 'file rows show the name first and shorten long paths in the middle')
  -- snacks installs vim.ui.select on UIEnter, which a headless run never reaches, so only the setting is checked
  check(Snacks.config.picker.ui_select == true and Snacks.config.picker.enabled == true, 'vim.ui.select is set to use the finder')
  local theme = require 'util.theme'
  local prompt = vim.api.nvim_get_hl(0, { name = 'SnacksPickerInput', link = false }).bg
  local results = vim.api.nvim_get_hl(0, { name = 'SnacksPickerList', link = false }).bg
  check(prompt and results and prompt ~= results and results ~= theme.bg 'Normal', 'prompt bar and results are distinct shades of the theme')
  for _, key in ipairs { '<Space><Space>', '<Space>/', '<Space>fd', '<Space>fs' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('finder key %s must exist'):format(key))
  end
  for _, key in ipairs { '<Space>ff', '<Space>fn' } do
    check(vim.fn.maparg(key, 'n') == '', ('removed finder key %s must stay gone'):format(key))
  end
end

-- Compatibility with removed Neovim APIs: vim.F.if_nil keeps working and does not warn
do
  check(vim.F.if_nil(nil, 1) == 1 and vim.F.if_nil(false, 1) == false and vim.F.if_nil(nil, nil, 3) == 3, 'vim.F.if_nil keeps its meaning')
  if vim.nonnil then check(vim.F.if_nil == vim.nonnil, 'vim.F.if_nil points at vim.nonnil, so it survives its removal') end
end

-- Startup stays quiet when the Spring tools are not installed
check(not vim.fn.execute('messages'):find('Spring Boot LS is not installed', 1, true), 'no Spring warning at startup without the Spring tools')

-- Completion menu shares the finder's panel colours
do
  local function bg(name) return vim.api.nvim_get_hl(0, { name = name, link = false }).bg end
  check(
    bg 'BlinkCmpMenu' == bg 'SnacksPickerList' and bg 'BlinkCmpMenuSelection' == bg 'SnacksPickerListCursorLine',
    'completion menu uses the finder panel and selection colours'
  )
  check(require('blink.cmp.config').completion.menu.border == 'none', 'completion menu has no drawn border')
end

-- A step opened by the directory finder runs after the finder has closed, not inside its confirm
do
  local ran = false
  require('util.picker').pick_directory { title = 'test', on_select = function() ran = true end }
  vim.wait(800)
  local p = Snacks.picker.get()[1]
  check(p ~= nil, 'directory finder opens')
  if p then
    p:action 'confirm'
    check(not ran, 'on_select must not run inside the finder confirm')
    vim.wait(300, function() return ran end)
    check(ran, 'on_select runs once the finder has closed')
  end
end

-- Quit keys
do
  for _, key in ipairs { '<Space>qq', '<Space>qw', '<Space>qQ' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
  end
  check(vim.fn.maparg('<Space>qQ', 'n', false, true).rhs == '<cmd>qall!<CR>', 'qQ discards changes')
end

-- jdtls client commands always get an answer (Neovim 0.13 rejects a request answered with nothing)
do
  local handler = vim.lsp.handlers['workspace/executeClientCommand']
  vim.lsp.commands['config.test.nothing'] = function() end
  vim.lsp.commands['config.test.value'] = function() return 42 end
  require 'jdtls'
  check(vim.lsp.handlers['workspace/executeClientCommand'] == handler, 'nvim-jdtls does not replace the client command handler')
  check(handler(nil, { command = 'config.test.nothing', arguments = {} }, { client_id = -1 }) == vim.NIL, 'a command without a result answers null')
  check(handler(nil, { command = 'config.test.value', arguments = {} }, { client_id = -1 }) == 42, 'a command with a result answers it')
  local missing = handler(nil, { command = 'config.test.missing', arguments = {} }, { client_id = -1 })
  check(type(missing) == 'table' and missing.code ~= nil, 'an unknown command answers with an error')
end

-- Autosave
do
  local autosave = require 'core.autosave'
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  local old = vim.fn.getcwd()
  vim.cmd.cd(dir)
  local file = dir .. '/a.txt'
  vim.fn.writefile({ 'one' }, file)
  vim.cmd.edit(file)
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'two' })
  check(autosave.can_save(buf), 'autosave accepts a modified file in the project')
  vim.cmd 'doautocmd InsertLeave'
  check(vim.fn.readfile(file)[1] == 'two' and not vim.bo[buf].modified, 'autosave writes on InsertLeave')
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'three' })
  vim.fn.writefile({ 'agent' }, file)
  vim.uv.fs_utime(file, os.time() + 5, os.time() + 5)
  check(not autosave.can_save(buf), 'autosave refuses a file changed on disk')
  vim.cmd 'doautocmd FocusLost'
  check(vim.fn.readfile(file)[1] == 'agent', 'a changed file is not overwritten')
  vim.bo[buf].modified = false
  vim.cmd.cd(old)
  vim.cmd.edit(file)
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'x' })
  check(not autosave.can_save(vim.api.nvim_get_current_buf()), 'autosave skips files outside the project')
  vim.bo.modified = false
  check(vim.fn.maparg('<Space>ta', 'n') ~= '', 'missing mapping <Space>ta')
  autosave.toggle()
  check(not autosave.enabled(), 'autosave toggles off')
  autosave.toggle()
end

-- Outline and breadcrumb
do
  for _, key in ipairs { '<Space>co', '<Space>cb', ']f', '[f' } do
    check(vim.fn.maparg(key, 'n') ~= '', ('missing mapping %s'):format(key))
  end
  check(vim.fn.maparg(']s', 'n') == '', ']s stays the built-in spell jump')
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].filetype = 'neo-tree'
  local win = vim.api.nvim_open_win(buf, false, { split = 'right', win = 0 })
  check(not require('dropbar.configs').opts.bar.enable(buf, win), 'no breadcrumb in the file tree')
  vim.api.nvim_win_close(win, true)
  local panel = vim.api.nvim_get_hl(0, { name = 'DropBarMenuNormalFloat', link = false }).bg
  check(panel == vim.api.nvim_get_hl(0, { name = 'SnacksPickerList', link = false }).bg, 'breadcrumb menu uses the finder panel colour')
end

-- The undo history finder has a diff preview
do
  vim.cmd 'enew'
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'one' })
  vim.cmd.normal { 'xu', bang = true }
  vim.api.nvim_feedkeys(vim.keycode '<Space>u', 'x', false)
  vim.wait(800)
  local picker = Snacks.picker.get()[1]
  check(picker ~= nil and picker.opts.source == 'undo', '<leader>u opens the undo finder')
  check(picker ~= nil and picker.layout.opts.preview ~= false and picker.opts.layout.preview ~= false, 'the undo finder shows a preview')
  if picker then picker:close() end
end

-- Undo history window is wide enough to read
do
  vim.cmd 'enew'
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'one' })
  vim.cmd.normal { 'xu', bang = true }
  local function tree_window()
    for _, w in ipairs(vim.api.nvim_list_wins()) do
      if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'nvim-undotree' then return w end
    end
  end
  vim.api.nvim_feedkeys(vim.keycode '<Space>U', 'x', false)
  local tree = tree_window()
  check(tree ~= nil and vim.api.nvim_win_get_width(tree) >= 50, 'undo history window is at least 50 columns wide')
  check(tree ~= nil and vim.bo[vim.api.nvim_win_get_buf(tree)].buftype == 'nofile', 'undo history buffer is a scratch buffer')
  check(tree ~= nil and vim.api.nvim_get_current_win() == tree, 'undo history window is focused')
  vim.wait(300) -- the built-in window schedules a redraw that must run before its buffer is wiped
  vim.api.nvim_feedkeys(vim.keycode '<Space>U', 'x', false)
  check(tree_window() == nil, '<leader>U closes the undo tree again')
end

-- Java keys also exist in Maven and Gradle build files
do
  local found = {}
  for _, ac in ipairs(vim.api.nvim_get_autocmds { group = 'java-build-files', event = 'BufReadPost' }) do
    found[ac.pattern] = true
  end
  for _, name in ipairs { 'pom.xml', 'build.gradle', 'build.gradle.kts', 'settings.gradle', 'settings.gradle.kts' } do
    check(found[name], ('the Java server attaches to %s'):format(name))
  end
end

-- The cell beside the tree is not the tree's colour
do
  local function bg(name) return vim.api.nvim_get_hl(0, { name = name, link = false }).bg end
  check(bg 'NeoTreeWinSeparator' == bg 'Normal' and bg 'NeoTreeWinSeparator' ~= bg 'NeoTreeNormal', 'the band beside the tree uses the editor colour')
end

-- The tree has a thin cursor on the left, and it is restored outside the tree
do
  local before = vim.o.guicursor
  vim.cmd 'Neotree show'
  vim.wait(1500, function() return vim.bo.filetype == 'neo-tree' end)
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'neo-tree' then vim.api.nvim_set_current_win(w) end
  end
  check(vim.o.guicursor:find('n-v-c-sm:ver12-NeoTreeCursor', 1, true) ~= nil, 'the tree uses a thin cursor')
  check(
    vim.api.nvim_get_hl(0, { name = 'NeoTreeCursor', link = false }).bg == vim.api.nvim_get_hl(0, { name = 'NeoTreeAccent', link = false }).fg,
    'the tree cursor has the accent colour'
  )
  vim.api.nvim_win_set_cursor(0, { 1, 3 })
  vim.cmd 'doautocmd CursorMoved'
  check(vim.api.nvim_win_get_cursor(0)[2] == 0, 'the tree cursor stays on the left edge')
  vim.cmd 'wincmd p'
  check(vim.o.guicursor == before, 'the cursor shape is restored outside the tree')
  vim.cmd 'Neotree close'
end

-- focus_editor leaves the tree for the main window
do
  vim.cmd 'Neotree show'
  vim.wait(1500, function() return vim.bo.filetype == 'neo-tree' end)
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'neo-tree' then vim.api.nvim_set_current_win(w) end
  end
  check(vim.bo.filetype == 'neo-tree', 'test setup: cursor in the tree')
  check(require('util.tree').focus_editor() and vim.bo.filetype ~= 'neo-tree', 'focus_editor moves the cursor out of the tree')
  vim.cmd 'Neotree close'
end

-- The key hint popup shares the finder's panel
do
  local function bg(name) return vim.api.nvim_get_hl(0, { name = name, link = false }).bg end
  check(bg 'WhichKeyNormal' == bg 'SnacksPickerList', 'the key hint popup uses the finder panel colour')
  check(require('which-key.config').win.border == 'none', 'the key hint popup has no drawn border')
end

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
