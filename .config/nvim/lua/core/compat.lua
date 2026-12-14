-- Neovim 0.13 deprecates `vim.F.if_nil` (removal in 0.15) in favour of `vim.nonnil`, which behaves the same. plenary.nvim, which
-- neo-tree needs, still calls it and has no fix upstream. Pointing the old name at the new function keeps it working on 0.15
-- and removes the warning.
if vim.nonnil then vim.F.if_nil = vim.nonnil end
