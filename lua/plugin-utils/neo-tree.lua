local M = {}

function M.regex_find_args(_, _, _, args)
	local state = require('neo-tree.sources.manager').get_state('filesystem')
	local pattern = state.search_pattern
	local prefix = pattern:sub(1, 1) == '^' and '' or '[^/]*'
	local escapes = pattern:match('(\\*)%$$')
	local anchored_end = escapes and #escapes % 2 == 0
	local suffix = anchored_end and '' or '[^/]*'
	pattern = pattern:gsub('^%^', '')
	if anchored_end then
		pattern = pattern:sub(1, -2)
	end
	for i, arg in ipairs(args) do
		if arg == '-iname' then
			args[i] = '-iregex'
			args[i + 1] = '.*/' .. prefix .. '(' .. pattern .. ')' .. suffix
			break
		end
	end
	table.insert(args, 2, '-regextype')
	table.insert(args, 3, 'posix-extended')
	return args
end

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
	-- Open for real (no revertible preview), keeping focus in the tree.
	local win = require('window-picker').pick_window()
	if win then
		vim.api.nvim_win_call(win, function() vim.cmd.edit(vim.fn.fnameescape(node.path)) end)
	end
end

-- Width is per-tab state in neo-tree; apply it to the defaults (new tabs),
-- every existing tab state, and every open neo-tree window.
function M.resize(width)
	require('neo-tree.setup').config.filesystem.window.width = width
	require('neo-tree.sources.manager')._for_each_state('filesystem', function(state)
		state.window.width = width
	end)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'neo-tree' then
			vim.api.nvim_win_set_width(win, width)
		end
	end
end

-- state_created handler: a new tab's tree starts with the filter of the tab we came from.
function M.inherit_filters(state)
	if state.name ~= 'filesystem' or state.id ~= state.tabid then
		return
	end
	local from = vim.api.nvim_list_tabpages()[vim.fn.tabpagenr('#')]
	for _, other in ipairs(require('neo-tree.sources.manager')._get_all_states()) do
		if other.name == 'filesystem' and other.tabid == from and other.id == from then
			state.search_pattern = other.search_pattern
			state.fuzzy_finder_mode = other.fuzzy_finder_mode
			state.use_fzy = other.use_fzy
			state.open_folders_before_search = vim.deepcopy(other.open_folders_before_search)
			state.filtered_items.visible = other.filtered_items.visible
			-- fs_scan adds the search root here before initialising it on a first render.
			state.default_expanded_nodes = {}
			return
		end
	end
end

return M
