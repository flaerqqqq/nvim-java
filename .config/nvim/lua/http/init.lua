-- Minimal HTTP client for IntelliJ-style `.http` files (roadmap feature 16). Only needs curl.
--
-- Supported: `###` request separators, `# @name x`, `@var = value` lines, `METHOD URL [HTTP/1.1]`, headers,
-- a body after the first blank line, `{{variable}}` substitution (file variables, then the selected environment
-- from http-client.env.json merged over "$shared" and http-client.private.env.json), `$uuid`, `$timestamp`.
-- Not supported: response handlers (`> {% %}`), pre-request scripts, body includes (`< file`).
local M = {}

---@class http.Request
---@field method string
---@field url string
---@field headers table<string, string>
---@field body string|nil
---@field name string|nil
---@field first_line integer 1-based line of the request line

--- Split a buffer's lines into request blocks and file variables.
---@param lines string[]
---@return http.Request[] requests
---@return table<string, string> variables
function M.parse(lines)
  local requests, variables = {}, {}
  local block, block_start = {}, 1

  ---@param chunk string[]
  ---@param start integer
  local function finish(chunk, start)
    local name, request
    local i = 1
    -- Leading comments and file variables
    while i <= #chunk do
      local line = chunk[i]
      local var, value = line:match '^@([%w_.%-]+)%s*=%s*(.-)%s*$'
      if var then
        variables[var] = value
      elseif line:match '^%s*$' then
        -- skip blank lines before the request line
      elseif line:match '^%s*#' or line:match '^%s*//' then
        name = line:match '^%s*[#/]+%s*@name%s+(%S+)' or name
      else
        break
      end
      i = i + 1
    end
    if i > #chunk then return end

    local method, url = chunk[i]:match '^(%u+)%s+(%S.-)%s*$'
    if not method then
      method, url = 'GET', chunk[i]:match '^%s*(%S.-)%s*$'
    end
    url = url:gsub('%s+HTTP/[%d%.]+$', '')
    request = { method = method, url = url, headers = {}, name = name, first_line = start + i - 1 }

    i = i + 1
    -- Headers run until the first blank line
    while i <= #chunk and chunk[i]:match '^%s*%S' do
      if not (chunk[i]:match '^%s*#' or chunk[i]:match '^%s*//') then
        local key, value = chunk[i]:match '^([^:%s]+)%s*:%s*(.-)%s*$'
        if key then request.headers[key] = value end
      end
      i = i + 1
    end
    -- The body is everything after that, minus trailing blank lines and comments
    local body = {}
    for j = i + 1, #chunk do
      table.insert(body, chunk[j])
    end
    while #body > 0 and body[#body]:match '^%s*$' do
      table.remove(body)
    end
    if #body > 0 then request.body = table.concat(body, '\n') end
    table.insert(requests, request)
  end

  for index, line in ipairs(lines) do
    if line:match '^###' then
      finish(block, block_start)
      block, block_start = {}, index + 1
    else
      table.insert(block, line)
    end
  end
  finish(block, block_start)
  return requests, variables
end

---@param requests http.Request[]
---@param line integer 1-based cursor line
---@return http.Request|nil the request whose block contains the line
function M.request_at(requests, line)
  local found
  for _, request in ipairs(requests) do
    if request.first_line <= line then found = request end
  end
  return found
end

---@param path string
---@return table|nil
local function read_json(path)
  if vim.fn.filereadable(path) ~= 1 then return nil end
  local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(path), '\n'))
  return ok and type(data) == 'table' and data or nil
end

--- Variables of one environment: "$shared" first, then the named environment, public file then private file.
---@param dir string directory holding the env files
---@param env string|nil
---@return table<string, string>
function M.env_variables(dir, env)
  local result = {}
  for _, file in ipairs { 'http-client.env.json', 'http-client.private.env.json' } do
    local data = read_json(vim.fs.joinpath(dir, file))
    if data then
      for _, section in ipairs { '$shared', env } do
        for key, value in pairs(data[section] or {}) do
          result[key] = tostring(value)
        end
      end
    end
  end
  return result
end

---@param dir string
---@return string[] environment names (without $shared)
function M.env_names(dir)
  local names, seen = {}, {}
  for _, file in ipairs { 'http-client.env.json', 'http-client.private.env.json' } do
    for name in pairs(read_json(vim.fs.joinpath(dir, file)) or {}) do
      if name ~= '$shared' and not seen[name] then
        seen[name] = true
        table.insert(names, name)
      end
    end
  end
  table.sort(names)
  return names
end

---@param text string
---@param vars table<string, string>
---@return string result
---@return string[] unknown variables left in place
function M.substitute(text, vars)
  local unknown = {}
  local result = text:gsub('{{%s*([%w_.%-$]+)%s*}}', function(name)
    if name == '$uuid' then
      local template = 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'
      return (template:gsub('[xy]', function(c) return ('%x'):format(c == 'x' and math.random(0, 15) or math.random(8, 11)) end))
    elseif name == '$timestamp' then
      return tostring(os.time())
    elseif vars[name] ~= nil then
      return vars[name]
    end
    table.insert(unknown, name)
    return nil
  end)
  return result, unknown
end

---@param request http.Request
---@param vars table<string, string>
---@return string[] curl command
---@return string[] unknown variables
function M.build_command(request, vars)
  local unknown = {}
  local function sub(text)
    local out, missing = M.substitute(text, vars)
    vim.list_extend(unknown, missing)
    return out
  end
  local cmd = { 'curl', '-sS', '-i', '--max-time', '60', '-X', request.method, sub(request.url) }
  for key, value in pairs(request.headers) do
    vim.list_extend(cmd, { '-H', key .. ': ' .. sub(value) })
  end
  if request.body then vim.list_extend(cmd, { '--data-binary', sub(request.body) }) end
  return cmd, unknown
end

local state = { env = nil, response_buf = nil }

---@param raw string curl -i output
---@return string[] lines status line, headers, blank line, body
---@return string filetype for the body
function M.format_response(raw)
  raw = raw:gsub('\r\n', '\n')
  -- With redirects or `100 Continue`, curl prints several header blocks; show the last one
  local head, body = raw, ''
  while true do
    local h, rest = head:match '^(HTTP/[^\n]*\n.-)\n\n(.*)$'
    if not h then break end
    head, body = h, rest
    if not rest:match '^HTTP/' then break end
    head = rest
  end
  local ft = 'text'
  local content_type = head:lower():match 'content%-type:%s*([^;\n]+)'
  if content_type then
    if content_type:find 'json' then
      ft = 'json'
      local ok, decoded = pcall(vim.json.decode, body)
      if ok then
        local pretty = vim.fn.system({ 'jq', '.' }, vim.json.encode(decoded))
        if vim.v.shell_error == 0 then body = pretty end
      end
    elseif content_type:find 'xml' then
      ft = 'xml'
    elseif content_type:find 'html' then
      ft = 'html'
    end
  end
  local lines = vim.split(head, '\n', { plain = true })
  table.insert(lines, '')
  vim.list_extend(lines, vim.split(body, '\n', { plain = true }))
  return lines, ft
end

---@param lines string[]
---@param ft string
local function show(lines, ft)
  if not (state.response_buf and vim.api.nvim_buf_is_valid(state.response_buf)) then
    state.response_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[state.response_buf].bufhidden = 'hide'
    vim.api.nvim_buf_set_name(state.response_buf, 'http-response')
  end
  local buf = state.response_buf
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = ft
  if vim.fn.bufwinid(buf) == -1 then
    local current = vim.api.nvim_get_current_win()
    vim.cmd 'botright vsplit'
    vim.api.nvim_win_set_buf(0, buf)
    vim.api.nvim_set_current_win(current)
  end
end

--- Run the request under the cursor.
---@param bufnr? integer
function M.run(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local requests, file_vars = M.parse(lines)
  local request = M.request_at(requests, vim.api.nvim_win_get_cursor(0)[1])
  if not request then return vim.notify('No request under the cursor', vim.log.levels.WARN) end

  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
  local vars = vim.tbl_extend('force', M.env_variables(dir, state.env), file_vars)
  local cmd, unknown = M.build_command(request, vars)
  if #unknown > 0 then vim.notify('Unknown variables left as they are: ' .. table.concat(unknown, ', '), vim.log.levels.WARN) end
  if vim.fn.executable 'curl' ~= 1 then return vim.notify('curl is missing (see docs/SETUP.md)', vim.log.levels.ERROR) end

  vim.notify(('%s %s'):format(request.method, cmd[8]))
  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        return show(vim.split('curl failed (exit ' .. result.code .. '):\n' .. (result.stderr or ''), '\n', { plain = true }), 'text')
      end
      show(M.format_response(result.stdout or ''))
    end)
  end)
end

function M.select_env(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local names = M.env_names(vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
  if #names == 0 then return vim.notify('No http-client.env.json next to this file', vim.log.levels.INFO) end
  vim.ui.select(names, { prompt = 'HTTP environment' }, function(choice)
    if choice then
      state.env = choice
      vim.notify('HTTP environment: ' .. choice)
    end
  end)
end

function M.close()
  if state.response_buf and vim.api.nvim_buf_is_valid(state.response_buf) then
    local win = vim.fn.bufwinid(state.response_buf)
    if win ~= -1 then vim.api.nvim_win_close(win, true) end
  end
end

---@return string|nil
function M.current_env() return state.env end

return M
