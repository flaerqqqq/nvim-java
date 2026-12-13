-- Markdown preview in the browser (roadmap feature 21). Needs node and npm for the one-time build (core/pack.lua).
local gh = require('util').gh

vim.pack.add { gh 'iamcco/markdown-preview.nvim' }

vim.g.mkdp_auto_close = 0
vim.g.mkdp_filetypes = { 'markdown' }

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('markdown-keys', { clear = true }),
  pattern = 'markdown',
  callback = function(ev)
    vim.keymap.set('n', '<leader>cp', '<cmd>MarkdownPreviewToggle<CR>', { buffer = ev.buf, desc = '[C]ode: markdown [P]review in the browser' })
  end,
})
