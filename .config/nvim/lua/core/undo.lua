-- Undo history browser (roadmap feature 14): Neovim's built-in undotree, loaded on first use.
vim.keymap.set('n', '<leader>u', function()
  vim.cmd.packadd 'nvim.undotree'
  vim.cmd.Undotree()
end, { desc = '[U]ndo history' })
