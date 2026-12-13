-- Explicit load order: some modules depend on earlier ones (completion needs LuaSnip, lsp needs mason).
-- Directory scanning is unordered, so every module is listed here.
require 'plugins.guess-indent'
require 'plugins.neo-tree'
require 'plugins.gitsigns'
require 'plugins.which-key'
require 'plugins.colorscheme'
require 'plugins.todo-comments'
require 'plugins.mini'
require 'plugins.editing'
require 'plugins.telescope'
require 'plugins.lsp'
require 'lang.java'
require 'lang.tools'
require 'plugins.new'
require 'plugins.conform'
require 'plugins.completion'
require 'plugins.treesitter'

-- Optional modules, off by default. Uncomment a line to enable it (restart Neovim).
-- require 'plugins.debug'
-- require 'plugins.indent_line'
-- require 'plugins.lint'
-- require 'plugins.autopairs'
