-- Undo history browser (roadmap feature 14).
-- <leader>u: the finder with a diff preview of every change (snacks.picker, wide layout); <CR> goes back to that state.
-- <leader>U: Neovim's built-in undotree, loaded on first use, as a side window.
vim.keymap.set('n', '<leader>u', function() require('snacks').picker.undo() end, { desc = '[U]ndo history (diff preview)' })

-- Two changes to how the built-in window is opened:
-- * it is a third of the screen wide (at least 50 columns) instead of 30, which is too narrow for the entries;
-- * its buffer is a scratch buffer from the start. The built-in code names an ordinary buffer "Undo tree for <file>"
--   a moment before it marks it as a scratch one, and neo-tree can take that name for a file and try to reveal it.
vim.keymap.set('n', '<leader>U', function()
  vim.cmd.packadd 'nvim.undotree'
  local current = vim.api.nvim_get_current_buf()
  -- With an undo tree window open (or inside it) the built-in call closes it
  if vim.b[current].nvim_undotree or vim.b[current].nvim_is_undotree then return require('undotree').open() end
  local buf = vim.api.nvim_create_buf(false, true)
  local width = math.max(50, math.floor(vim.o.columns / 3))
  local win = vim.api.nvim_open_win(buf, false, { split = 'left', win = 0, width = width })
  require('undotree').open { bufnr = buf, winid = win }
  vim.api.nvim_set_current_win(win)
end, { desc = '[U]ndo tree (side window)' })
