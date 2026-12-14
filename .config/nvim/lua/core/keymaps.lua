-- [[ Basic Keymaps ]]
--  See `:help vim.keymap.set()`

-- Clear highlights on search when pressing <Esc> in normal mode
--  See `:help hlsearch`
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')

-- Diagnostic Config & Keymaps

-- Exit terminal mode in the builtin terminal with a shortcut that is a bit easier
-- for people to discover. Otherwise, you normally need to press <C-\><C-n>, which
-- is not what someone will guess without a bit more experience.
--
-- NOTE: This won't work in all terminal emulators/tmux/etc. Try your own mapping
-- or just use <C-\><C-n> to exit terminal mode
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- TIP: Disable arrow keys in normal mode
-- vim.keymap.set('n', '<left>', '<cmd>echo "Use h to move!!"<CR>')
-- vim.keymap.set('n', '<right>', '<cmd>echo "Use l to move!!"<CR>')
-- vim.keymap.set('n', '<up>', '<cmd>echo "Use k to move!!"<CR>')
-- vim.keymap.set('n', '<down>', '<cmd>echo "Use j to move!!"<CR>')

-- Keybinds to make split navigation easier.
--  Use CTRL+<hjkl> to switch between windows
--
--  See `:help wincmd` for a list of all window commands
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

-- NOTE: Some terminals have colliding keymaps or are not able to send distinct keycodes
-- vim.keymap.set("n", "<C-S-h>", "<C-w>H", { desc = "Move window to the left" })
-- vim.keymap.set("n", "<C-S-l>", "<C-w>L", { desc = "Move window to the right" })
-- vim.keymap.set("n", "<C-S-j>", "<C-w>J", { desc = "Move window to the lower" })
-- vim.keymap.set("n", "<C-S-k>", "<C-w>K", { desc = "Move window to the upper" })

-- [[ Buffers ]]
vim.keymap.set('n', '<S-h>', '<cmd>bprevious<CR>', { desc = 'Previous buffer' })
vim.keymap.set('n', '<S-l>', '<cmd>bnext<CR>', { desc = 'Next buffer' })
vim.keymap.set('n', '<leader>bb', '<cmd>buffer #<CR>', { desc = '[B]uffer: switch to the other buffer' })
vim.keymap.set('n', '<leader>bd', '<cmd>bdelete<CR>', { desc = '[B]uffer: [D]elete' })
vim.keymap.set('n', '<leader>bo', function()
  local current = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= current and vim.bo[buf].buflisted and not vim.bo[buf].modified then vim.api.nvim_buf_delete(buf, {}) end
  end
end, { desc = '[B]uffer: delete [O]thers (keeps unsaved)' })

-- [[ Quit ]]
-- `:q` only closes one window (and a modified buffer can keep Neovim open). These leave Neovim completely.
vim.keymap.set('n', '<leader>qq', '<cmd>confirm qall<CR>', { desc = '[Q]uit everything (asks about unsaved files)' })
vim.keymap.set('n', '<leader>qw', '<cmd>wqall<CR>', { desc = '[Q]uit: [W]rite all, then quit' })
vim.keymap.set('n', '<leader>qQ', '<cmd>qall!<CR>', { desc = '[Q]uit without saving (discard changes)' })

-- [[ Windows ]]
vim.keymap.set('n', '<leader>ws', '<cmd>split<CR>', { desc = '[W]indow: [S]plit below' })
vim.keymap.set('n', '<leader>wv', '<cmd>vsplit<CR>', { desc = '[W]indow: [V]ertical split (right)' })
vim.keymap.set('n', '<leader>wq', '<cmd>close<CR>', { desc = '[W]indow: [Q]uit (close)' })
vim.keymap.set('n', '<C-Up>', '<cmd>resize +2<CR>', { desc = 'Increase window height' })
vim.keymap.set('n', '<C-Down>', '<cmd>resize -2<CR>', { desc = 'Decrease window height' })
vim.keymap.set('n', '<C-Left>', '<cmd>vertical resize -2<CR>', { desc = 'Decrease window width' })
vim.keymap.set('n', '<C-Right>', '<cmd>vertical resize +2<CR>', { desc = 'Increase window width' })

-- [[ Editing ]]
vim.keymap.set({ 'n', 'i' }, '<C-s>', '<cmd>silent! update<CR><Esc>', { desc = 'Save file' })
vim.keymap.set('n', '<M-j>', '<cmd>move .+1<CR>==', { desc = 'Move line down' })
vim.keymap.set('n', '<M-k>', '<cmd>move .-2<CR>==', { desc = 'Move line up' })
vim.keymap.set('i', '<M-j>', '<Esc><cmd>move .+1<CR>==gi', { desc = 'Move line down' })
vim.keymap.set('i', '<M-k>', '<Esc><cmd>move .-2<CR>==gi', { desc = 'Move line up' })
vim.keymap.set('x', '<M-j>', ":move '>+1<CR>gv=gv", { desc = 'Move selection down', silent = true })
vim.keymap.set('x', '<M-k>', ":move '<-2<CR>gv=gv", { desc = 'Move selection up', silent = true })
-- Keep the selection after indenting
vim.keymap.set('x', '<', '<gv', { desc = 'Indent left, keep selection' })
vim.keymap.set('x', '>', '>gv', { desc = 'Indent right, keep selection' })
-- Window navigation also works while a selection is active
for _, key in ipairs { 'h', 'j', 'k', 'l' } do
  vim.keymap.set('x', '<C-' .. key .. '>', '<C-w>' .. key, { desc = 'Go to window (' .. key .. ')' })
end
