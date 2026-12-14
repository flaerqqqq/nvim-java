-- Java language support (roadmap feature 4): nvim-jdtls with per-project JDK selection. See ADR 0003.
local gh = require('util').gh
local env = require 'lang.java_env'
local server = require 'lang.java_server'
local lombok = require 'lang.java_lombok'

vim.pack.add { gh 'mfussenegger/nvim-jdtls' }

--- Runs a command the server asks the editor to run (`workspace/executeClientCommand`). Installed before nvim-jdtls loads,
--- which only sets its own handler when none exists: that one answers nothing for commands without a result, and
--- Neovim 0.13 rejects such a reply ("either a result or an error must be sent").
---@type lsp.Handler
vim.lsp.handlers['workspace/executeClientCommand'] = function(_, params, ctx)
  local client = vim.lsp.get_client_by_id(ctx.client_id)
  local fn = (client and client.commands or {})[params.command] or vim.lsp.commands[params.command]
  if not fn then return vim.lsp.rpc_response_error(vim.lsp.protocol.ErrorCodes.MethodNotFound, 'Command ' .. params.command .. ' not supported on client') end
  local ok, result = pcall(fn, params.arguments, ctx)
  if not ok then return vim.lsp.rpc_response_error(vim.lsp.protocol.ErrorCodes.InternalError, result) end
  return result == nil and vim.NIL or result
end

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
local function on_attach(_, bufnr) require('lang.java_keys').attach(bufnr) end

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

  require('lang.spring').offer(root)

  local workspace = vim.fs.joinpath(vim.fn.stdpath 'cache', 'jdtls', vim.fs.basename(root) .. '-' .. vim.fn.sha256(root):sub(1, 8))
  local ok, blink = pcall(require, 'blink.cmp')
  local capabilities = ok and blink.get_lsp_capabilities() or vim.lsp.protocol.make_client_capabilities()

  -- Lombok must be loaded as an agent when the server starts; without it generated members look like errors
  local cmd = { jdtls_exe, '--java-executable=' .. server_home .. '/bin/java' }
  local lombok_jar = lombok.jar()
  if lombok_jar then
    table.insert(cmd, '--jvm-arg=-javaagent:' .. lombok_jar)
  else
    lombok.ensure()
  end
  vim.list_extend(cmd, { '-data', workspace })

  require('jdtls').start_or_attach {
    name = 'jdtls',
    cmd = cmd,
    root_dir = root,
    capabilities = capabilities,
    on_attach = on_attach,
    init_options = { bundles = require('lang.spring').bundles() },
    settings = {
      java = {
        configuration = { runtimes = env.runtimes(jdks, env.target_version(root), server_major) },
        inlayHints = { parameterNames = { enabled = 'none' } },
        completion = {
          filteredTypes = { 'java.awt.*', 'com.sun.*', 'sun.*', 'jdk.*', 'org.graalvm.*', 'io.micrometer.shaded.*' },
          importOrder = { 'java', 'javax', 'com', 'org' },
          -- Static members offered without importing their class first (assertions, mocks, collectors, MockMvc)
          favoriteStaticMembers = {
            'org.junit.jupiter.api.Assertions.*',
            'org.junit.jupiter.api.Assumptions.*',
            'org.assertj.core.api.Assertions.*',
            'org.mockito.Mockito.*',
            'org.mockito.ArgumentMatchers.*',
            'java.util.stream.Collectors.*',
            'org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*',
            'org.springframework.test.web.servlet.result.MockMvcResultMatchers.*',
          },
          guessMethodArguments = true,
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

-- Build files get the Java server too, so the Java keys (refresh project, build workspace, restart) work in them:
-- the jdtls commands run against the buffer they are called from
vim.api.nvim_create_autocmd('BufReadPost', {
  group = vim.api.nvim_create_augroup('java-build-files', { clear = true }),
  pattern = { 'pom.xml', 'build.gradle', 'build.gradle.kts', 'settings.gradle', 'settings.gradle.kts' },
  desc = 'Attach the Java server to Maven and Gradle build files',
  callback = function(ev) start(ev.buf) end,
})

-- Java is the focus: install the server at first launch without waiting for a Java file
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    vim.schedule(function() server.ensure() end)
  end,
})
