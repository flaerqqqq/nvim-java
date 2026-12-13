-- Java language support (roadmap feature 4): nvim-jdtls with per-project JDK selection. See ADR 0003.
local gh = require('util').gh
local env = require 'lang.java_env'
local server = require 'lang.java_server'

vim.pack.add { gh 'mfussenegger/nvim-jdtls' }

local root_markers = { 'mvnw', 'gradlew', 'pom.xml', 'build.gradle', 'build.gradle.kts', 'settings.gradle', '.git' }
local warned = {}

---@param msg string
local function warn_once(msg)
  if warned[msg] then return end
  warned[msg] = true
  vim.notify(msg, vim.log.levels.WARN)
end

---@type fun(bufnr: integer)
local start

---@param bufnr integer
local function on_attach(_, bufnr)
  local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = bufnr, desc = 'Java: ' .. desc }) end
  map('<leader>jr', function()
    -- jdtls names import fixes "Import 'Name' (package)"; apply directly when there is only one
    vim.lsp.buf.code_action {
      filter = function(action) return action.title:match "^Import '" ~= nil end,
      apply = true,
    }
  end, '[R]esolve missing import')
  map(
    '<leader>jo',
    function() vim.lsp.buf.code_action { context = { only = { 'source.organizeImports' }, diagnostics = {} }, apply = true } end,
    '[O]rganize imports'
  )
  map('<leader>jb', function() require('jdtls').compile 'full' end, '[B]uild workspace')
  -- Class search: jdtls already indexes project sources, dependency jars, and the JDK, so no separate index is kept
  vim.keymap.set(
    'n',
    '<leader>fj',
    function()
      require('telescope.builtin').lsp_dynamic_workspace_symbols {
        prompt_title = 'Java classes',
        symbols = { 'class', 'interface', 'enum' },
      }
    end,
    { buffer = bufnr, desc = '[F]ind [J]ava class (project, dependencies, JDK)' }
  )
end

---@param bufnr integer
start = function(bufnr)
  local root = vim.fs.root(bufnr, root_markers)
  if not root then return end

  local jdtls_exe = server.exe()
  if not jdtls_exe then
    -- Starts once the installer finishes; the buffer may have closed by then
    server.ensure(function()
      if vim.api.nvim_buf_is_valid(bufnr) then start(bufnr) end
    end)
    return
  end

  local jdks = env.discover()
  local server_home, server_major = env.server_jdk(jdks)
  if not server_home then
    warn_once 'Java language server needs a JDK 21 or newer. See docs/SETUP.md.'
    return
  end

  local workspace = vim.fs.joinpath(vim.fn.stdpath 'cache', 'jdtls', vim.fs.basename(root) .. '-' .. vim.fn.sha256(root):sub(1, 8))
  local ok, blink = pcall(require, 'blink.cmp')
  local capabilities = ok and blink.get_lsp_capabilities() or vim.lsp.protocol.make_client_capabilities()

  require('jdtls').start_or_attach {
    name = 'jdtls',
    cmd = { jdtls_exe, '--java-executable=' .. server_home .. '/bin/java', '-data', workspace },
    root_dir = root,
    capabilities = capabilities,
    on_attach = on_attach,
    settings = {
      java = {
        configuration = { runtimes = env.runtimes(jdks, env.target_version(root), server_major) },
        inlayHints = { parameterNames = { enabled = 'none' } },
        completion = {
          filteredTypes = { 'java.awt.*', 'com.sun.*', 'sun.*', 'jdk.*', 'org.graalvm.*', 'io.micrometer.shaded.*' },
          importOrder = { 'java', 'javax', 'com', 'org' },
        },
        sources = { organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 } },
        signatureHelp = { enabled = true },
      },
    },
  }
end

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('java-lsp-start', { clear = true }),
  pattern = 'java',
  callback = function(ev) start(ev.buf) end,
})

-- Java is the focus: install the server at first launch without waiting for a Java file
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    vim.schedule(function() server.ensure() end)
  end,
})
