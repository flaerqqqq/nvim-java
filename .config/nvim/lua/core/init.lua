-- Order matters: the PackChanged hooks must exist before any plugin is installed.
require 'core.options'
require 'core.keymaps'
require 'core.diagnostics'
require 'core.autocmds'
require 'core.pack'
