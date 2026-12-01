local M = {}

function M.find_current_file()
	local bufnr = vim.api.nvim_get_current_buf()
	local file = vim.api.nvim_buf_get_name(bufnr)

	if file == "" then
		vim.notify("Cannot find current buffer in neo-tree: it has no file path", vim.log.levels.INFO)
		return
	end

	if vim.fn.filereadable(file) == 0 then
		vim.notify("Cannot find current buffer in neo-tree: file does not exist or is not readable: " .. file,
			vim.log.levels.INFO)
		return
	end

	M.reveal(file)
end

function M.reveal(path)
	require('neo-tree.command').execute({
		action = 'focus',
		source = 'filesystem',
		reveal_file = path,
		reveal_force_cwd = true,
	})
end

function M.get_cwd()
	local state = require('neo-tree.sources.manager').get_state('filesystem')
	return state and state.path or vim.fn.getcwd()
end

function M.open_in_float(state)
	local node = state.tree:get_node()
	if node and vim.fn.filereadable(node.path) == 1 then
		require('goto-preview.lib').open_floating_win(vim.uri_from_fname(node.path), { 1, 0 })
	end
end

function M.preview_with_window_picker(state)
	local node = state.tree:get_node()
	if not node then
		return
	end
	if node.type == 'directory' then
		state.commands.toggle_node(state)
		return
	end
	local win = require('window-picker').pick_window()
	if not win then
		return
	end
	local preview = require('neo-tree.sources.common.preview')
	preview.hide()
	-- Native preview has no target option; override its resolver only during creation.
	local utils = require('neo-tree.utils')
	local resolve = utils.get_appropriate_window
	utils.get_appropriate_window = function() return win, false end
	local ok, err = pcall(preview.show, state)
	utils.get_appropriate_window = resolve
	if not ok then
		error(err)
	end
end

function M.resize(width)
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'neo-tree' then
			vim.api.nvim_win_set_width(win, width)
		end
	end
end

return M
