-- Extra mini.ai text objects.
local M = {}

local java_bodies

--- Regions for the interior of every Java method, constructor, and lambda body (between the braces).
---@return table[] mini.ai regions
function M.java_function_bodies()
  java_bodies = java_bodies
    or vim.treesitter.query.parse(
      'java',
      '[(method_declaration body: (_) @body) (constructor_declaration body: (_) @body) (lambda_expression body: (block) @body)]'
    )
  local ok, parser = pcall(vim.treesitter.get_parser, 0, 'java')
  if not ok or not parser then return {} end
  local root = parser:parse()[1]:root()
  local regions = {}
  for _, node in java_bodies:iter_captures(root, 0) do
    local first, last = node:child(0), node:child(node:child_count() - 1)
    if first and last and first ~= last then
      local _, _, from_row, from_col = first:range()
      local to_row, to_col = last:range()
      -- Start on the line after `{` and end on the line before `}` when the body spans lines
      if to_row > from_row + 1 then
        from_row, from_col = from_row + 1, 0
        to_row = to_row - 1
        to_col = #(vim.api.nvim_buf_get_lines(0, to_row, to_row + 1, false)[1] or '')
      elseif to_col > 0 then
        to_col = to_col - 1
      end
      local to_line = vim.api.nvim_buf_get_lines(0, to_row, to_row + 1, false)[1] or ''
      table.insert(regions, {
        from = { line = from_row + 1, col = from_col + 1 },
        to = { line = to_row + 1, col = math.max(1, math.min(to_col, #to_line)) },
      })
    end
  end
  return regions
end

return M
