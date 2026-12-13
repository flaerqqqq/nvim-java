-- Buffer-local Java keys, set when jdtls attaches (roadmap features 4, 8, 17 to 20).
local M = {}

---@param path string
---@return string|nil path of the matching test (for a source file) or source (for a test file)
function M.counterpart(path)
  local dir, name = path:match '^(.*)/([^/]+)%.java$'
  if not dir then return nil end
  if dir:find('/src/main/java', 1, true) then return dir:gsub('/src/main/java', '/src/test/java', 1) .. '/' .. name .. 'Test.java' end
  if dir:find('/src/test/java', 1, true) then
    local subject = name:gsub('Tests?$', ''):gsub('IT$', '')
    return dir:gsub('/src/test/java', '/src/main/java', 1) .. '/' .. subject .. '.java'
  end
end

---@param bufnr integer
function M.health(bufnr)
  local env = require 'lang.java_env'
  local server = require 'lang.java_server'
  local client = vim.lsp.get_clients({ name = 'jdtls', bufnr = bufnr })[1]
  local lines = { '# Java server', '' }
  if not client then
    table.insert(lines, 'jdtls is not attached to this buffer.')
    table.insert(lines, server.exe() and ('Server installed: ' .. server.dir()) or 'Server not installed yet; it installs at first launch.')
  else
    local root = client.config.root_dir or '?'
    local target = env.target_version(root)
    local runtimes = vim.tbl_map(
      function(r) return r.name .. (r.default and ' (default)' or '') .. ' ' .. r.path end,
      client.config.settings.java.configuration.runtimes
    )
    vim.list_extend(lines, {
      ('- Status: %s'):format(client.initialized and 'ready' or 'starting'),
      ('- jdtls: %s'):format(server.version),
      ('- Project root: %s'):format(root),
      ('- Project targets Java: %s'):format(target and tostring(target) or 'not detected'),
      ('- Lombok: %s'):format(require('lang.java_lombok').jar() and ('agent loaded (' .. require('lang.java_lombok').version .. ')') or 'not installed'),
      ('- Server JDK: %s'):format((client.config.cmd[2] or ''):gsub('^%-%-java%-executable=', ''):gsub('/bin/java$', '')),
      ('- Workspace data: %s'):format(client.config.cmd[#client.config.cmd]),
      '- Runtimes:',
    })
    for _, r in ipairs(runtimes) do
      table.insert(lines, '  - ' .. r)
    end
    local progress = vim.lsp.status()
    if progress ~= '' then table.insert(lines, '- Working: ' .. progress) end
  end
  vim.lsp.util.open_floating_preview(lines, 'markdown', { border = 'rounded', focus_id = 'java-health' })
end

---@param bufnr integer
function M.restart(bufnr)
  for _, client in ipairs(vim.lsp.get_clients { name = 'jdtls' }) do
    client:stop(true)
  end
  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(bufnr) then vim.api.nvim_exec_autocmds('FileType', { buffer = bufnr, modeline = false }) end
  end, 1000)
end

---@param bufnr integer
function M.attach(bufnr)
  local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = 'Java: ' .. desc }) end
  local jdtls = function() return require 'jdtls' end

  -- Imports and build
  map('n', '<leader>jr', function()
    -- jdtls names import fixes "Import 'Name' (package)"; apply directly when there is only one
    vim.lsp.buf.code_action {
      filter = function(action) return action.title:match "^Import '" ~= nil end,
      apply = true,
    }
  end, '[R]esolve missing import')
  map(
    'n',
    '<leader>jo',
    function() vim.lsp.buf.code_action { context = { only = { 'source.organizeImports' }, diagnostics = {} }, apply = true } end,
    '[O]rganize imports'
  )
  map('n', '<leader>jb', function() jdtls().compile 'full' end, '[B]uild workspace')

  -- Project and server
  map('n', '<leader>jp', function() jdtls().update_project_config() end, 'refresh [P]roject after pom or Gradle changes')
  map('n', '<leader>jR', function() M.restart(bufnr) end, '[R]estart the language server')
  map('n', '<leader>jh', function() M.health(bufnr) end, '[H]ealth of the language server')

  -- Class search: jdtls already indexes project sources, dependency jars, and the JDK, so no separate index is kept
  map(
    'n',
    '<leader>fj',
    function() require('telescope.builtin').lsp_dynamic_workspace_symbols { prompt_title = 'Java classes', symbols = { 'class', 'interface', 'enum' } } end,
    '[F]ind [J]ava class (project, dependencies, JDK)'
  )

  -- Refactoring and generation
  map('n', '<leader>cv', function() jdtls().extract_variable() end, '[C]ode: extract [V]ariable')
  map('x', '<leader>cv', function() jdtls().extract_variable { visual = true } end, '[C]ode: extract [V]ariable')
  map('n', '<leader>cV', function() jdtls().extract_variable_all() end, '[C]ode: extract variable, all occurrences')
  map({ 'n', 'x' }, '<leader>cK', function() jdtls().extract_constant { visual = vim.fn.mode():match '[vV\22]' ~= nil } end, '[C]ode: extract constant')
  map('x', '<leader>cm', function() jdtls().extract_method { visual = true } end, '[C]ode: extract [M]ethod')
  map(
    'n',
    '<leader>cg',
    function() vim.lsp.buf.code_action { context = { only = { 'source' }, diagnostics = {} } } end,
    '[C]ode: [G]enerate (constructor, getters, toString, overrides)'
  )

  -- Navigation
  map('n', '<leader>jt', function() vim.lsp.buf.typehierarchy 'supertypes' end, '[T]ype hierarchy: supertypes')
  map('n', '<leader>jT', function() vim.lsp.buf.typehierarchy 'subtypes' end, '[T]ype hierarchy: subtypes')
  map('n', '<leader>jc', function() vim.lsp.buf.incoming_calls() end, '[C]allers (incoming calls)')
  map('n', '<leader>jC', function() vim.lsp.buf.outgoing_calls() end, '[C]allees (outgoing calls)')
  map('n', '<leader>jg', function()
    local target = M.counterpart(vim.api.nvim_buf_get_name(bufnr))
    if not target then return vim.notify('Not under src/main/java or src/test/java', vim.log.levels.WARN) end
    if vim.uv.fs_stat(target) then return vim.cmd.edit(vim.fn.fnameescape(target)) end
    vim.notify(target .. ' does not exist. Create it with <leader>nj', vim.log.levels.INFO)
  end, '[G]o to the test (or back to the class)')
end

return M
