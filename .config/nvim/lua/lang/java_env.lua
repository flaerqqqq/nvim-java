-- JDK discovery and per-project Java version detection. Pure functions, no Neovim UI.
local M = {}

---@param home string JDK home directory
---@return integer|nil major version read from the JDK's `release` file
function M.jdk_major(home)
  local ok, lines = pcall(vim.fn.readfile, home .. '/release')
  if not ok then return nil end
  for _, line in ipairs(lines) do
    local version = line:match '^JAVA_VERSION="([^"]+)"'
    if version then
      local major = version:match '^1%.(%d+)' or version:match '^(%d+)'
      return tonumber(major)
    end
  end
end

---@return table<integer, string> map of major version to JDK home. Later sources do not override earlier ones.
function M.discover()
  local homes = {}
  local function add(path)
    if path and path ~= '' then table.insert(homes, path) end
  end
  local local_cfg = M.local_config()
  for _, home in pairs(local_cfg.jdks or {}) do
    add(home)
  end
  add(vim.env.JAVA_HOME)
  local roots = {
    vim.fn.expand '~/.sdkman/candidates/java',
    '/usr/lib/jvm',
    '/usr/java',
    '/Library/Java/JavaVirtualMachines',
    vim.fn.expand '~/.jdks',
  }
  for _, root in ipairs(roots) do
    for name, kind in vim.fs.dir(root) do
      if kind == 'directory' or kind == 'link' then
        local home = root .. '/' .. name
        if root:find 'JavaVirtualMachines' then home = home .. '/Contents/Home' end
        add(home)
      end
    end
  end
  local found = {}
  for _, home in ipairs(homes) do
    local real = vim.uv.fs_realpath(home)
    local major = real and M.jdk_major(real)
    if major and not found[major] then found[major] = real end
  end
  return found
end

---@return { jdks?: table<string, string>, server_jdk?: string }
function M.local_config()
  local ok, cfg = pcall(require, 'local')
  return ok and type(cfg) == 'table' and cfg or {}
end

--- The JDK that runs the language server: the machine override, else JAVA_HOME if it is 21+, else the lowest installed 21+.
---@param jdks table<integer, string>
---@return string|nil home
---@return integer|nil major
function M.server_jdk(jdks)
  local override = M.local_config().server_jdk
  if override then return override, M.jdk_major(override) end
  local env_home = vim.env.JAVA_HOME and vim.uv.fs_realpath(vim.env.JAVA_HOME)
  local env_major = env_home and M.jdk_major(env_home)
  if env_home and env_major and env_major >= 21 then return env_home, env_major end
  local majors = vim.tbl_keys(jdks)
  table.sort(majors)
  for _, major in ipairs(majors) do
    if major >= 21 then return jdks[major], major end
  end
end

---@param text string
---@return integer|nil
local function major_of(text)
  local legacy = text:match '^1%.(%d+)'
  return tonumber(legacy or text:match '^(%d+)')
end

--- The Java version a project targets, read from `.sdkmanrc`, `.java-version`, `pom.xml`, or Gradle files.
---@param root string project root
---@return integer|nil
function M.target_version(root)
  local function read(name)
    local path = root .. '/' .. name
    if vim.fn.filereadable(path) == 1 then return table.concat(vim.fn.readfile(path), '\n') end
  end

  local sdkmanrc = read '.sdkmanrc'
  local from_sdkman = sdkmanrc and sdkmanrc:match 'java%s*=%s*([%d%.]+)'
  if from_sdkman then return major_of(from_sdkman) end

  local java_version = read '.java-version'
  local from_file = java_version and java_version:match '^%s*([%d%.]+)'
  if from_file then return major_of(from_file) end

  local pom = read 'pom.xml'
  if pom then
    for _, tag in ipairs { 'maven%.compiler%.release', 'maven%.compiler%.source', 'maven%.compiler%.target', 'java%.version', 'release', 'source' } do
      local value = pom:match('<' .. tag .. '>%s*([%d%.]+)%s*</')
      if value then return major_of(value) end
    end
  end

  for _, name in ipairs { 'build.gradle', 'build.gradle.kts' } do
    local gradle = read(name)
    if gradle then
      local value = gradle:match 'JavaLanguageVersion%.of%((%d+)%)'
        or gradle:match 'JavaVersion%.VERSION_(%d+)'
        or gradle:match 'sourceCompatibility%s*=?%s*[\'"]?([%d%.]+)'
      if value then return major_of(value) end
    end
  end
end

---@param major integer
---@return string jdtls execution environment name
local function env_name(major) return major <= 8 and 'JavaSE-1.8' or ('JavaSE-' .. major) end

--- Runtimes for `settings.java.configuration.runtimes`. The project's target version is the default, else the server JDK.
---@param jdks table<integer, string>
---@param target integer|nil
---@param server_major integer|nil
---@return table[]
function M.runtimes(jdks, target, server_major)
  local default = jdks[target or -1] and target or server_major
  local majors = vim.tbl_keys(jdks)
  table.sort(majors)
  local runtimes = {}
  for _, major in ipairs(majors) do
    if major >= 8 then table.insert(runtimes, { name = env_name(major), path = jdks[major], default = (major == default) or nil }) end
  end
  return runtimes
end

return M
