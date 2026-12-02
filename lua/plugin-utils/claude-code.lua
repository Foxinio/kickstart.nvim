local M = {}

-- Close the hidden float on tab leave; the terminal buffer (and Claude)
-- survives and the next toggle recreates it in this tab.
function M.close_hidden_float()
	local buf = require('claudecode.terminal').get_active_terminal_bufnr()
	if not buf then
		return
	end
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		if vim.api.nvim_win_get_config(win).hide then
			pcall(vim.api.nvim_win_close, win, true)
		end
	end
end

return M
