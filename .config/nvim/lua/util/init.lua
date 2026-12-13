local M = {}

--- Because most plugins are hosted on GitHub, this helper avoids repeating the URL prefix.
---@param repo string
---@return string
function M.gh(repo) return 'https://github.com/' .. repo end

return M
