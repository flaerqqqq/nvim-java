-- Spring Boot support (roadmap feature 15): spring-boot.nvim runs VMware's Spring language server and
-- extends jdtls with its bundles. The server jars come from Mason and install on demand, once, in Spring projects.
local gh = require('util').gh

vim.pack.add { gh 'JavaHello/spring-boot.nvim' }

local M = {}
local PACKAGE = 'vscode-spring-boot-tools'

---@param root string
---@return boolean
function M.is_spring_project(root)
  local ok, util = pcall(require, 'spring_boot.util')
  return ok and util.has_spring_boot_dependency(root) == true
end

---@return boolean
function M.installed()
  local ok, registry = pcall(require, 'mason-registry')
  if not ok then return false end
  local found, pkg = pcall(registry.get_package, PACKAGE)
  return found and pkg:is_installed()
end

---@return string[] jdtls bundles, empty until the Spring tools are installed
function M.bundles()
  if not M.installed() then return {} end
  local ok, bundles = pcall(function() return require('spring_boot').java_extensions() end)
  return ok and bundles or {}
end

--- The plugin warns on every start while its server is missing, so it is only set up once the Spring tools exist
local function setup()
  require('spring_boot').setup { project_filter = function(root) return M.is_spring_project(root) end }
end
if M.installed() then setup() end

local asked = false

--- Offer the Spring tools once per session when a Spring project is opened.
---@param root string
function M.offer(root)
  if asked or M.installed() or not M.is_spring_project(root) then return end
  asked = true
  local tools = require 'lang.tools'
  if not tools.prompt 'Spring Boot project: install the Spring language tools?' then return end
  local registry = require 'mason-registry'
  registry.refresh(function()
    vim.schedule(function()
      local pkg = registry.get_package(PACKAGE)
      vim.notify('Installing ' .. PACKAGE .. ' …')
      pkg:install({}, function(success)
        vim.schedule(function()
          if success then
            setup()
            vim.notify 'Spring tools installed. Restart the Java server with <leader>jR to load them.'
          else
            vim.notify('Installing ' .. PACKAGE .. ' failed; see :Mason', vim.log.levels.ERROR)
          end
        end)
      end)
    end)
  end)
end

vim.keymap.set('n', '<leader>jS', '<cmd>SpringBoot<CR>', { desc = 'Java: [S]pring beans, endpoints, annotations' })

return M
