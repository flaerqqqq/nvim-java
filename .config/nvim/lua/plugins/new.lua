-- New file, directory, and Java type (roadmap feature 7).
local picker = require 'util.picker'
local java_new = require 'lang.java_new'

---@param path string
local function reveal(path) require('neo-tree.command').execute { action = 'focus', source = 'filesystem', reveal_file = path, reveal_force_cwd = false } end

vim.keymap.set(
  'n',
  '<leader>nj',
  function() picker.pick_directory { title = 'New Java file in', on_select = java_new.create_interactive } end,
  { desc = '[N]ew [J]ava file' }
)

vim.keymap.set('n', '<leader>nd', function()
  picker.pick_directory {
    title = 'New directory in',
    on_select = function(dir)
      vim.ui.input({ prompt = 'Directory (dots become slashes, a leading dot is kept): ' }, function(input)
        if not input or input == '' then return end
        local hidden = input:sub(1, 1) == '.'
        local rel = (hidden and input:sub(2) or input):gsub('%.', '/')
        local path = vim.fs.joinpath(dir, (hidden and '.' or '') .. rel)
        vim.fn.mkdir(path, 'p')
        reveal(path)
      end)
    end,
  }
end, { desc = '[N]ew [D]irectory' })

vim.keymap.set('n', '<leader>nf', function()
  picker.pick_directory {
    title = 'New file in',
    on_select = function(dir)
      vim.ui.input({ prompt = 'File name: ' }, function(input)
        if not input or input == '' then return end
        local path = vim.fs.joinpath(dir, input)
        if vim.uv.fs_stat(path) then return vim.notify(path .. ' already exists', vim.log.levels.ERROR) end
        vim.fn.mkdir(vim.fs.dirname(path), 'p')
        vim.fn.writefile({}, path)
        vim.cmd.edit(vim.fn.fnameescape(path))
      end)
    end,
  }
end, { desc = '[N]ew [F]ile' })
