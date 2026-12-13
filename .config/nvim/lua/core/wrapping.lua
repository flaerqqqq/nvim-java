-- Line wrapping: off for code, soft wrap at words for prose, a hard wrap at 72 for commit messages.
vim.o.wrap = false
vim.o.sidescrolloff = 8

local prose = { markdown = true, text = true, help = true, gitcommit = true }
local group = vim.api.nvim_create_augroup('wrapping', { clear = true })

--- Window options follow the buffer shown in the window, so they are set on every FileType and BufWinEnter
---@param buf integer
local function apply(buf)
  local wrap = prose[vim.bo[buf].filetype] == true
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    -- A manual toggle (<leader>tw) is kept until the window shows another buffer or the filetype changes
    local key = buf .. ':' .. vim.bo[buf].filetype
    if vim.w[win].wrap_key ~= key then
      vim.w[win].wrap_key = key
      vim.wo[win].wrap = wrap
      vim.wo[win].linebreak = wrap
    end
  end
end

vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
  group = group,
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= '' and vim.bo[ev.buf].filetype ~= 'help' then return end
    apply(ev.buf)
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = { 'markdown', 'text', 'help' },
  callback = function(ev)
    -- In wrapped text j and k move by display line, and keep their usual meaning with a count (5j)
    for _, key in ipairs { 'j', 'k' } do
      vim.keymap.set(
        { 'n', 'x' },
        key,
        function() return vim.v.count == 0 and 'g' .. key or key end,
        { buffer = ev.buf, expr = true, desc = 'Move by display line' }
      )
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = 'gitcommit',
  callback = function(ev)
    vim.bo[ev.buf].textwidth = 72
    vim.opt_local.formatoptions:append 't'
  end,
})

vim.keymap.set('n', '<leader>tw', function()
  vim.wo.wrap = not vim.wo.wrap
  vim.wo.linebreak = vim.wo.wrap
  vim.notify('Wrap ' .. (vim.wo.wrap and 'on' or 'off'))
end, { desc = '[T]oggle line [w]rap' })
