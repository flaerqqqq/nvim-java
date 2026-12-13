-- Folding (roadmap feature 12): folds start open with no gutter; LSP folds when the server provides them,
-- treesitter otherwise. In Java, imports and comments are folded on open.
vim.o.foldcolumn = '0'
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.foldenable = true
vim.o.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.treesitter.foldexpr()'

local group = vim.api.nvim_create_augroup('folding', { clear = true })

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client or not client:supports_method('textDocument/foldingRange', ev.buf) then return end
    local win = vim.fn.bufwinid(ev.buf)
    if win == -1 then return end
    vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'

    if vim.bo[ev.buf].filetype ~= 'java' then return end
    -- The server needs a moment to answer the first folding request, so retry a few times
    local attempts = 0
    local function close_kinds()
      attempts = attempts + 1
      if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= ev.buf then return end
      vim.lsp.foldclose('imports', win)
      vim.lsp.foldclose('comment', win)
      if attempts < 4 then vim.defer_fn(close_kinds, 1500) end
    end
    vim.defer_fn(close_kinds, 800)
  end,
})
