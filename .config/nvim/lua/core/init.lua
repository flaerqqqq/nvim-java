-- Order matters: the PackChanged hooks must exist before any plugin is installed.
require 'core.compat'
require 'core.options'
require 'core.keymaps'
require 'core.diagnostics'
require 'core.autocmds'
require 'core.folding'
require 'core.wrapping'
require 'core.reload'
require 'core.autosave'
require 'core.file-position'
require 'core.reference'
require 'core.undo'
require 'core.pack'

-- Missing required tools are reported once, after startup, without blocking it.
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    vim.schedule(function()
      local missing = require('core.health').missing_required()
      if #missing > 0 then
        vim.notify(('Missing required tools: %s. Run :checkhealth core and see docs/SETUP.md'):format(table.concat(missing, ', ')), vim.log.levels.WARN)
      end
    end)
  end,
})
