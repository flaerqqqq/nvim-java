-- Installs the Eclipse JDT language server from Eclipse's milestone downloads (see ADR 0005).
-- Mason's `jdtls` package pins a snapshot build that Eclipse later deletes, so it can fail to install.
local M = {}

M.version = '1.64.0'
local base_url = 'https://download.eclipse.org/jdtls/milestones/' .. M.version .. '/'

---@return string
function M.dir() return vim.fs.joinpath(vim.fn.stdpath 'data', 'jdtls', M.version) end

---@return string|nil path of the launcher script when installed
function M.exe()
  local exe = vim.fs.joinpath(M.dir(), 'bin', 'jdtls')
  return vim.fn.executable(exe) == 1 and exe or nil
end

local installing = false
---@type fun()[]
local waiting = {}

---@param ok boolean
---@param msg? string
local function finish(ok, msg)
  installing = false
  local callbacks = waiting
  waiting = {}
  if ok then
    vim.notify('jdtls ' .. M.version .. ' installed', vim.log.levels.INFO)
    for _, cb in ipairs(callbacks) do
      cb()
    end
  else
    vim.notify(('jdtls install failed: %s\nInstall manually: see docs/SETUP.md'):format(msg or 'unknown reason'), vim.log.levels.WARN)
  end
end

---@param cmd string[]
---@param on_done fun(result: vim.SystemCompleted)
local function run(cmd, on_done)
  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function() on_done(result) end)
  end)
end

--- Calls `callback` once jdtls is installed, installing it first when needed. Safe to call repeatedly.
---@param callback? fun()
function M.ensure(callback)
  if M.exe() then
    if callback then callback() end
    return
  end
  if callback then table.insert(waiting, callback) end
  if installing then return end
  for _, tool in ipairs { 'curl', 'tar' } do
    if vim.fn.executable(tool) ~= 1 then return finish(false, tool .. ' is missing') end
  end
  installing = true
  vim.notify('Installing jdtls ' .. M.version .. ' (one time, about 60 MB)...', vim.log.levels.INFO)

  local tmp = M.dir() .. '.partial'
  vim.fn.delete(tmp, 'rf')
  vim.fn.mkdir(tmp, 'p')
  run({ 'curl', '-fsSL', base_url .. 'latest.txt' }, function(latest)
    local name = vim.trim(latest.stdout or '')
    if latest.code ~= 0 or not name:match '%.tar%.gz$' then return finish(false, 'could not read ' .. base_url .. 'latest.txt') end
    local archive = vim.fs.joinpath(tmp, name)
    run({ 'curl', '-fsSL', '-o', archive, base_url .. name }, function(download)
      if download.code ~= 0 then return finish(false, 'download failed: ' .. (download.stderr or '')) end
      run({ 'curl', '-fsSL', base_url .. name .. '.sha256' }, function(sum)
        local expected = (sum.stdout or ''):match '^(%x+)'
        local hasher = vim.fn.executable 'sha256sum' == 1 and { 'sha256sum', archive } or { 'shasum', '-a', '256', archive }
        run(hasher, function(actual)
          local got = (actual.stdout or ''):match '^(%x+)'
          if not (expected and got and expected == got) then return finish(false, 'checksum mismatch') end
          local target = M.dir()
          vim.fn.mkdir(target, 'p')
          run({ 'tar', '-xzf', archive, '-C', target }, function(extract)
            vim.fn.delete(tmp, 'rf')
            if extract.code ~= 0 or not M.exe() then
              vim.fn.delete(target, 'rf')
              return finish(false, 'extract failed: ' .. (extract.stderr or ''))
            end
            finish(true)
          end)
        end)
      end)
    end)
  end)
end

return M
