local gh = require('util').gh

-- [[ Formatting ]]
vim.pack.add { gh 'stevearc/conform.nvim' }
-- Format on save for every language except Java; Java formats on <leader>cf. <leader>tf toggles it.
vim.g.autoformat = true

require('conform').setup {
  notify_on_error = false,
  format_on_save = function(bufnr)
    if not vim.g.autoformat or vim.b[bufnr].autosaving or vim.bo[bufnr].filetype == 'java' then return nil end
    return { timeout_ms = 500 }
  end,
  default_format_opts = {
    lsp_format = 'fallback', -- Use external formatters if configured below, otherwise use LSP formatting
  },
  formatters_by_ft = require('lang.tools').formatters(),
}

vim.keymap.set('n', '<leader>tf', function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify('Format on save: ' .. (vim.g.autoformat and 'on' or 'off'))
end, { desc = '[T]oggle [F]ormat on save' })

vim.keymap.set({ 'n', 'v' }, '<leader>cf', function() require('conform').format { async = true } end, { desc = '[C]ode: [F]ormat buffer' })
