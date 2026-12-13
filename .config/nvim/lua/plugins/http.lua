-- HTTP client keys for IntelliJ-style .http files; the client itself is in lua/http (no plugin, only curl).
-- Environments: http-client.env.json next to the file; secrets go in http-client.private.env.json (keep it out of git).
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('http-keys', { clear = true }),
  pattern = 'http',
  callback = function(ev)
    local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { buffer = ev.buf, desc = 'HTTP: ' .. desc }) end
    map('<leader>rr', function() require('http').run(ev.buf) end, '[R]un the request under the cursor')
    map('<leader>re', function() require('http').select_env(ev.buf) end, 'select [E]nvironment')
    map('<leader>rc', function() require('http').close() end, '[C]lose the response')
  end,
})
