-- Undo history browser (roadmap feature 14): the finder with a diff preview of every change (snacks.picker, wide
-- layout); <CR> goes back to that state.
vim.keymap.set('n', '<leader>u', function() require('snacks').picker.undo() end, { desc = '[U]ndo history (diff preview)' })
