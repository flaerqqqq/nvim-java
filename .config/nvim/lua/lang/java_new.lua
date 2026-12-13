-- Create files from templates (roadmap feature 7). Templates are plain files in templates/java/.
-- Placeholders: {{PACKAGE}} (the whole `package x.y;` line) and {{NAME}}.
local M = {}

M.templates_dir = vim.fs.joinpath(vim.fn.stdpath 'config', 'templates', 'java')
-- Shown first, in this order; other templates follow alphabetically
M.priority = { 'class', 'interface', 'enum', 'record', 'abstract_class', 'annotation' }

---@return { key: string, label: string, path: string }[]
function M.list_templates()
  local found = {}
  for name, kind in vim.fs.dir(M.templates_dir) do
    local key = name:match '^(.+)%.java$'
    if key and (kind == 'file' or kind == 'link') then
      local label = key:gsub('_', ' '):gsub('^%l', string.upper):gsub('[Jj]unit', 'JUnit')
      found[key] = { key = key, label = label, path = vim.fs.joinpath(M.templates_dir, name) }
    end
  end
  local result = {}
  for _, key in ipairs(M.priority) do
    if found[key] then
      table.insert(result, found[key])
      found[key] = nil
    end
  end
  local rest = vim.tbl_values(found)
  table.sort(rest, function(a, b) return a.key < b.key end)
  return vim.list_extend(result, rest)
end

---@param dir string
---@return string|nil package name when the directory is under src/main/java or src/test/java
function M.package_from_path(dir)
  local pkg = dir:match 'src/main/java/(.+)$' or dir:match 'src/test/java/(.+)$'
  if not pkg then return nil end
  return (pkg:gsub('/+$', ''):gsub('/', '.'))
end

--- Parse "dto.request.UserDto" into sub-packages and a class name.
---@param input string
---@return string|nil name nil when the input is not a valid Java type name
---@return string[] subpackages
function M.parse_name(input)
  input = vim.trim(input):gsub('%.java$', '')
  local parts = vim.split(input, '.', { plain = true, trimempty = true })
  local name = table.remove(parts)
  if not name or not name:match '^[%a_$][%w_$]*$' then return nil, {} end
  for _, part in ipairs(parts) do
    if not part:match '^[%a_][%w_]*$' then return nil, {} end
  end
  return name, parts
end

---@param lines string[]
---@param name string
---@param pkg string|nil
---@return string[]
function M.render(lines, name, pkg)
  local out = {}
  for _, line in ipairs(lines) do
    line = line:gsub('{{PACKAGE}}', pkg and ('package ' .. pkg .. ';') or ''):gsub('{{NAME}}', name)
    table.insert(out, line)
  end
  -- Without a package the template starts with blank lines; drop them
  while out[1] == '' do
    table.remove(out, 1)
  end
  return out
end

---@param lines string[]
---@return integer|nil 1-based line to put the cursor on: inside the type body, below its opening brace
function M.body_line(lines)
  for i, line in ipairs(lines) do
    local declares_type = line:match '%f[%w]class%f[%W]'
      or line:match '%f[%w]interface%f[%W]'
      or line:match '%f[%w]enum%f[%W]'
      or line:match '%f[%w]record%f[%W]'
    if declares_type and line:match '{%s*$' then return i + 1 end
  end
end

--- Create a file from a template without any UI.
---@param dir string target directory
---@param template { path: string }
---@param input string name, with optional sub-packages
---@return string|nil path of the new file
---@return string|nil error message
function M.create(dir, template, input)
  local name, subpackages = M.parse_name(input)
  if not name then return nil, ('"%s" is not a valid Java name'):format(input) end
  local target = dir
  if #subpackages > 0 then target = vim.fs.joinpath(dir, unpack(subpackages)) end
  local path = vim.fs.joinpath(target, name .. '.java')
  if vim.uv.fs_stat(path) then return nil, path .. ' already exists' end

  local base = M.package_from_path(dir)
  local pkg = base
  if #subpackages > 0 then pkg = (base and (base .. '.') or '') .. table.concat(subpackages, '.') end

  vim.fn.mkdir(target, 'p')
  vim.fn.writefile(M.render(vim.fn.readfile(template.path), name, pkg), path)
  return path
end

---@param dir string
function M.create_interactive(dir)
  local templates = M.list_templates()
  vim.ui.select(templates, {
    prompt = 'New Java file',
    format_item = function(item) return item.label end,
  }, function(choice)
    if not choice then return end
    vim.ui.input({ prompt = choice.label .. ' name (dots create packages): ' }, function(input)
      if not input or input == '' then return end
      local path, err = M.create(dir, choice, input)
      if not path then return vim.notify(err or 'could not create the file', vim.log.levels.ERROR) end
      vim.cmd.edit(vim.fn.fnameescape(path))
      local line = M.body_line(vim.api.nvim_buf_get_lines(0, 0, -1, false))
      if line then vim.api.nvim_win_set_cursor(0, { line, 0 }) end
    end)
  end)
end

return M
