-- `nvim path/to/File.java:42` and `file:42:7` open the file at that line and column, as printed by compilers, stack traces and agents.
vim.api.nvim_create_autocmd('BufNewFile', {
  group = vim.api.nvim_create_augroup('file-position', { clear = true }),
  desc = 'Open file:line[:col] at that position',
  nested = true,
  callback = function(ev)
    local name = ev.match
    local path, line, col = name:match '^(.-):(%d+):(%d+)$'
    if not path then
      path, line = name:match '^(.-):(%d+)$'
    end
    if not (path and vim.uv.fs_stat(path)) then return end
    local buf = ev.buf
    vim.schedule(function()
      vim.cmd.edit(vim.fn.fnameescape(path))
      pcall(vim.api.nvim_win_set_cursor, 0, { tonumber(line), math.max(0, (tonumber(col) or 1) - 1) })
      vim.cmd 'normal! zv'
      if vim.api.nvim_buf_is_valid(buf) and buf ~= vim.api.nvim_get_current_buf() then pcall(vim.api.nvim_buf_delete, buf, { force = true }) end
    end)
  end,
})
