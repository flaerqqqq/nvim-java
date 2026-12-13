--  See `:help vim.diagnostic.Opts`
vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  -- The left gutter shows git changes only; problems appear as underlines and text at the end of the line
  signs = false,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },

  -- Can switch between these as you prefer
  virtual_text = true, -- Text shows up at the end of the line
  virtual_lines = false, -- Text shows up underneath the line, with virtual lines

  -- Auto open the float, so you can easily read the errors when jumping with `[d` and `]d`
  jump = {
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float {
        bufnr = bufnr,
        scope = 'cursor',
        focus = false,
      }
    end,
  },
}

-- Problems: project diagnostics go to the quickfix list, buffer diagnostics to the location list
vim.keymap.set('n', '<leader>xx', function() vim.diagnostic.setqflist { open = true } end, { desc = 'Problems: whole project (quickfix)' })
vim.keymap.set('n', '<leader>xb', function() vim.diagnostic.setloclist { open = true } end, { desc = 'Problems: current buffer (location list)' })
vim.keymap.set('n', '<leader>xq', function()
  local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
  vim.cmd(open and 'cclose' or 'copen')
end, { desc = 'Problems: toggle quickfix list' })
vim.keymap.set('n', '<leader>xl', function()
  local open = vim.fn.getloclist(0, { winid = 0 }).winid ~= 0
  vim.cmd(open and 'lclose' or 'lopen')
end, { desc = 'Problems: toggle location list' })
