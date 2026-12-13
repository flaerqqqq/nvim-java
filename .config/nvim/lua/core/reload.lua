-- Files changed on disk by something else (a coding agent, git, a formatter) are reloaded when they are not edited here.
vim.o.autoread = true

local group = vim.api.nvim_create_augroup('reload-changed-files', { clear = true })

vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'TermLeave', 'VimResume' }, {
  group = group,
  desc = 'Reload files that changed on disk',
  callback = function()
    -- checktime is not allowed in the command-line window; running it from the event loop also lets it reload
    -- the buffer when the autocommand fires inside another command
    vim.schedule(function()
      if vim.fn.getcmdwintype() == '' and vim.fn.mode() ~= 'c' then vim.cmd 'silent! checktime' end
    end)
  end,
})

vim.api.nvim_create_autocmd('FileChangedShellPost', {
  group = group,
  desc = 'Say which file was reloaded',
  callback = function(ev) vim.notify(('Reloaded %s (changed on disk)'):format(vim.fn.fnamemodify(ev.file, ':~:.')), vim.log.levels.INFO) end,
})
