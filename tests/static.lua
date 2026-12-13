-- Static checks for the config. No plugins or user config are loaded.
-- Run from anywhere: nvim -l tests/static.lua   (exit code 1 on failure)

local root = vim.fs.dirname(vim.fs.dirname(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p')))
local cfg = root .. '/.config/nvim'
local failures = {}

local function fail(msg) table.insert(failures, msg) end

local function read(path)
  local f = assert(io.open(path, 'r'))
  local s = f:read '*a'
  f:close()
  return s
end

local function strip_comments(src)
  local out = {}
  for line in (src .. '\n'):gmatch '(.-)\n' do
    table.insert(out, (line:gsub('^%s*%-%-.*$', '')))
  end
  return table.concat(out, '\n')
end

local lua_files = vim.fs.find(function(name) return name:match '%.lua$' ~= nil end, {
  path = cfg,
  type = 'file',
  limit = math.huge,
})

-- 1. Every Lua file parses.
for _, path in ipairs(lua_files) do
  local ok, err = loadfile(path)
  if not ok then fail(('syntax: %s'):format(err)) end
end

-- 2. No machine-specific absolute paths in code.
local forbidden_paths = { '/home/', '/Users/' }
-- 3. Out-of-scope integrations (see CLAUDE.md "What this is").
local excluded_integrations = { 'aws', 'microsoft%-teams', 'jira', 'kubectl', 'kubernetes', 'notmuch', 'mbsync', 'mapfre' }
-- 4. The lazy.nvim plugin manager must not come back.
local forbidden_code = { 'require%s*%(?%s*[\'"]lazy[\'"]', 'lazy%.nvim' }

for _, path in ipairs(lua_files) do
  local rel = path:sub(#root + 2)
  local code = strip_comments(read(path))
  local lower = code:lower()
  for _, p in ipairs(forbidden_paths) do
    if code:find(p, 1, true) then fail(('%s: hardcoded path %s'):format(rel, p)) end
  end
  for _, p in ipairs(excluded_integrations) do
    if lower:find(p) then fail(('%s: out-of-scope integration matches %q'):format(rel, p)) end
  end
  for _, p in ipairs(forbidden_code) do
    if code:find(p) then fail(('%s: forbidden plugin manager usage %q'):format(rel, p)) end
  end
end

-- 5. Plugin declarations and the lock file agree (commented-out declarations are ignored).
local declared = {}
local decl_files = { cfg .. '/init.lua' }
-- Modules under lua/plugins that plugins/init.lua does not require (commented out) are off: their plugins need no lock entry.
local enabled = {}
for mod in strip_comments(read(cfg .. '/lua/plugins/init.lua')):gmatch 'require%s*%(?%s*[\'"]plugins%.([%w%._%-]+)[\'"]' do
  enabled[mod .. '.lua'] = true
end
for _, path in ipairs(vim.fs.find(function(name) return name:match '%.lua$' ~= nil end, { path = cfg .. '/lua', type = 'file', limit = math.huge })) do
  local in_plugins = path:find('/lua/plugins/', 1, true) ~= nil
  if not in_plugins or enabled[vim.fs.basename(path)] or vim.fs.basename(path) == 'init.lua' then table.insert(decl_files, path) end
end
for _, path in ipairs(decl_files) do
  local code = strip_comments(read(path))
  for repo in code:gmatch 'gh%s*%(?%s*[\'"]([%w%._%-]+/[%w%._%-]+)[\'"]' do
    declared['https://github.com/' .. repo] = true
  end
  for url in code:gmatch '[\'"](https://github%.com/[%w%._%-]+/[%w%._%-]+)[\'"]' do
    declared[url] = true
  end
end

local lock_path = cfg .. '/nvim-pack-lock.json'
local ok_json, lock = pcall(vim.json.decode, read(lock_path))
if not ok_json then
  fail 'nvim-pack-lock.json is not valid JSON'
else
  local locked = {}
  for _, entry in pairs(lock.plugins or {}) do
    locked[entry.src] = true
  end
  for url in pairs(declared) do
    if not locked[url] then fail(('declared but not in lock file: %s'):format(url)) end
  end
  for url in pairs(locked) do
    if not declared[url] then fail(('in lock file but not declared: %s (run vim.pack.update or remove it)'):format(url)) end
  end
end

-- 5b. No hard-coded colours: everything comes from the active colorscheme (docs/CONVENTIONS.md, "Colours").
-- Six-digit hex numbers (0x1d2021) and #rrggbb strings are rejected; glyph code points have fewer digits.
for _, path in ipairs(lua_files) do
  local code = strip_comments(read(path))
  for _, pattern in ipairs { '0x%x%x%x%x%x%x%f[%X]', '[\'"]#%x%x%x%x%x%x[\'"]' } do
    local hit = code:match(pattern)
    if hit then fail(('hard-coded colour %s in %s: read it from a highlight group via util/theme.lua'):format(hit, path:sub(#root + 2))) end
  end
end

-- 6. Required project files exist.
for _, rel in ipairs {
  '.config/nvim/init.lua',
  '.config/nvim/.stylua.toml',
  'CLAUDE.md',
  'CHANGELOG.md',
  'docs/CONVENTIONS.md',
  'docs/SETUP.md',
  'docs/ROADMAP.md',
  'scripts/smoke.sh',
  'scripts/check.sh',
} do
  if vim.uv.fs_stat(root .. '/' .. rel) == nil then fail(('missing required file: %s'):format(rel)) end
end

if #failures > 0 then
  for _, msg in ipairs(failures) do
    io.stderr:write('FAIL ' .. msg .. '\n')
  end
  io.stderr:write(('static: %d failure(s)\n'):format(#failures))
  os.exit(1)
end

print(('static: OK (%d Lua files, %d declared plugins)'):format(#lua_files, vim.tbl_count(declared)))
