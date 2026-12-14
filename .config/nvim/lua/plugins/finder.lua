-- Finder keys (files, text, symbols, problems, directories). The finder is snacks.picker, configured in plugins/snacks.lua;
-- inside it `<a-p>` toggles the preview, `<a-i>` shows ignored files and build output, `<a-h>` hidden files, `<a-m>` maximises.
local picker = require 'util.picker'
local function snacks() return Snacks.picker end

-- Direct keys for the most frequent actions
vim.keymap.set('n', '<leader><Space>', picker.files, { desc = 'Find files' })
vim.keymap.set('n', '<leader>/', picker.grep, { desc = 'Grep in project' })
vim.keymap.set('n', '<leader>,', function() snacks().buffers { sort_lastused = true } end, { desc = 'Switch buffer' })

-- <leader>f: the rest of the finders
vim.keymap.set('n', '<leader>ff', picker.files, { desc = '[F]ind [F]iles' })
vim.keymap.set('n', '<leader>fg', picker.grep, { desc = '[F]ind by [G]rep' })
vim.keymap.set('n', '<leader>fb', function() snacks().buffers { sort_lastused = true } end, { desc = '[F]ind [B]uffers' })
vim.keymap.set('n', '<leader>fr', function() snacks().recent() end, { desc = '[F]ind [R]ecent files' })
vim.keymap.set('n', '<leader>fs', function() snacks().lsp_symbols() end, { desc = '[F]ind document [S]ymbols' })
vim.keymap.set('n', '<leader>fS', function() snacks().lsp_workspace_symbols() end, { desc = '[F]ind workspace [S]ymbols' })
vim.keymap.set('n', '<leader>fp', function() snacks().diagnostics() end, { desc = '[F]ind [P]roblems (diagnostics)' })
vim.keymap.set('n', '<leader>fd', picker.find_directory, { desc = '[F]ind [D]irectory (reveal in tree)' })
vim.keymap.set({ 'n', 'x' }, '<leader>fw', function() snacks().grep_word() end, { desc = '[F]ind current [W]ord' })
vim.keymap.set('n', '<leader>fR', function() snacks().resume() end, { desc = '[F]ind: [R]esume last finder' })
vim.keymap.set('n', '<leader>fh', function() snacks().help() end, { desc = '[F]ind [H]elp' })
vim.keymap.set('n', '<leader>fk', function() snacks().keymaps() end, { desc = '[F]ind [K]eymaps' })
vim.keymap.set('n', '<leader>fc', function() snacks().commands() end, { desc = '[F]ind [C]ommands' })
vim.keymap.set('n', '<leader>fn', function() picker.files { cwd = vim.fn.stdpath 'config' } end, { desc = '[F]ind [N]eovim config files' })
vim.keymap.set('n', '<leader>f/', function() snacks().lines() end, { desc = '[F]ind [/] in current buffer' })

-- Language server finders, set when a server attaches to a buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('finder-lsp-attach', { clear = true }),
  callback = function(event)
    local function map(lhs, fn, desc) vim.keymap.set('n', lhs, fn, { buffer = event.buf, desc = desc }) end
    map('grr', function() snacks().lsp_references() end, '[G]oto [R]eferences')
    map('gri', function() snacks().lsp_implementations() end, '[G]oto [I]mplementation')
    map('grd', function() snacks().lsp_definitions() end, '[G]oto [D]efinition')
    map('gO', function() snacks().lsp_symbols() end, 'Open Document Symbols')
    map('gW', function() snacks().lsp_workspace_symbols() end, 'Open Workspace Symbols')
    map('grt', function() snacks().lsp_type_definitions() end, '[G]oto [T]ype Definition')
  end,
})
