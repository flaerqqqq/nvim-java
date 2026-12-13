-- Lombok support for jdtls: the server must run with the Lombok agent, or generated members look like errors.
-- One pinned jar is downloaded from Maven Central and verified against a pinned SHA-256.
local M = {}

M.version = '1.18.48'
local sha256 = '85477a4655ebb2c074a9099cfb749be454449fee564d4282610df1b85f7c508b'
local url = ('https://repo1.maven.org/maven2/org/projectlombok/lombok/%s/lombok-%s.jar'):format(M.version, M.version)

---@return string
function M.path() return vim.fs.joinpath(vim.fn.stdpath 'data', 'lombok', 'lombok-' .. M.version .. '.jar') end

---@return string|nil path of the jar when it is installed
function M.jar() return vim.uv.fs_stat(M.path()) and M.path() or nil end

local installing = false

---@param file string
---@param cb fun(sum: string|nil)
local function hash(file, cb)
  local cmd = vim.fn.executable 'sha256sum' == 1 and { 'sha256sum', file } or { 'shasum', '-a', '256', file }
  vim.system(cmd, { text = true }, function(r)
    vim.schedule(function() cb((r.stdout or ''):match '^(%x+)') end)
  end)
end

--- Download the jar when it is missing. `callback` runs when it is ready.
---@param callback? fun()
function M.ensure(callback)
  if M.jar() then
    if callback then callback() end
    return
  end
  if installing then return end
  if vim.fn.executable 'curl' ~= 1 then return vim.notify('Lombok needs curl to download its agent (docs/SETUP.md)', vim.log.levels.WARN) end
  installing = true
  local target = M.path()
  vim.fn.mkdir(vim.fs.dirname(target), 'p')
  local partial = target .. '.partial'
  vim.system({ 'curl', '-fsSL', '-o', partial, url }, { text = true }, function(r)
    vim.schedule(function()
      local function fail(msg)
        installing = false
        vim.fn.delete(partial)
        vim.notify('Lombok install failed: ' .. msg, vim.log.levels.WARN)
      end
      if r.code ~= 0 then return fail(r.stderr or 'download failed') end
      hash(partial, function(sum)
        if sum ~= sha256 then return fail 'checksum mismatch' end
        vim.uv.fs_rename(partial, target)
        installing = false
        vim.notify('Lombok ' .. M.version .. ' installed. Restart the Java server with <leader>jR.', vim.log.levels.INFO)
        if callback then callback() end
      end)
    end)
  end)
end

return M
