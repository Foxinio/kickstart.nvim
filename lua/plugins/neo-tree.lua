local M = {
	'nvim-neo-tree/neo-tree.nvim',
}

M.branch = 'v3.x'
M.enabled = vim.g.file_explorer == 'neo-tree'
M.lazy = false

M.init = function()
	vim.api.nvim_create_user_command("TreeExtraSize", function()
		require('plugin-utils.neo-tree').resize(50)
	end, {})
	vim.api.nvim_create_user_command("TreeXExtraSize", function()
		require('plugin-utils.neo-tree').resize(70)
	end, {})
end

M.dependencies = {
	'nvim-lua/plenary.nvim',
	'MunifTanjim/nui.nvim',
	'nvim-tree/nvim-web-devicons',
	's1n7ax/nvim-window-picker',
}

M.keys = {
	{ '<leader>tx', function()
		require('plugin-utils.neo-tree').find_current_file()
	end,
	desc = "Find current file in neo-tree", { silent = true } },

	{ '<leader>tt', '<cmd>Neotree toggle<CR>', desc = "Toggle neo-tree", { silent = true } },

	{ '<leader>tf', '<cmd>Neotree focus<CR>', desc = "Focus neo-tree", { silent = true } },

	{ '<leader>tr', function()
		require('neo-tree.sources.manager').refresh('filesystem')
	end,
	desc = "Refresh neo-tree", { silent = true } },

	{ '<leader>t/', function()
		require('plugin-utils.telescope').find_file_in_neo_tree()
	end,
		desc = "Search for file in neo-tree" },
}

M.opts = {
	event_handlers = {
		{ event = 'state_created', handler = require('plugin-utils.neo-tree').inherit_filters },
	},
	-- No width-filling "container": it truncates long names and pads lines to the
	-- window width, which blocks horizontal scrolling. Status markers go in front.
	renderers = {
		directory = {
			{ 'indent' },
			{ 'icon' },
			{ 'diagnostics', errors_only = true, hide_when_expanded = true },
			{ 'git_status', hide_when_expanded = true },
			{ 'current_filter' },
			{ 'name' },
			{ 'symlink_target', highlight = 'NeoTreeSymbolicLinkTarget' },
			{ 'clipboard' },
		},
		file = {
			{ 'indent' },
			{ 'icon' },
			{ 'modified' },
			{ 'diagnostics' },
			{ 'git_status' },
			{ 'name' },
			{ 'symlink_target', highlight = 'NeoTreeSymbolicLinkTarget' },
			{ 'clipboard' },
			{ 'bufnr' },
		},
	},
	default_component_configs = {
		indent = { with_expanders = false },
		file_size = { enabled = false },
		type = { enabled = false },
		last_modified = { enabled = false },
		created = { enabled = false },
		symlink_target = { enabled = false },
	},
	window = {
		width = 30,
		mappings = {
			['<space>'] = 'none',
			['<Tab>'] = { function(state)
				require('plugin-utils.neo-tree').preview_with_window_picker(state)
			end },
			-- Match neo-tree's lowercase default keys, otherwise both mappings survive.
			['<cr>'] = 'open_with_window_picker',
			['<2-LeftMouse>'] = 'open_with_window_picker',
			['w'] = 'open_with_window_picker',
			['<C-x>'] = 'split_with_window_picker',
			['<C-v>'] = 'vsplit_with_window_picker',
			['<C-t>'] = 'open_tabnew',
			['P'] = { 'toggle_preview', config = { use_float = true, use_snacks_image = false, use_image_nvim = false } },
			['<esc>'] = 'cancel',
			['<C-k>'] = 'show_file_details',
			['g?'] = 'show_help',
			['<C-f>'] = function(state)
				require('plugin-utils.neo-tree').open_in_float(state)
			end,
		},
	},
	filesystem = {
		window = {
			mappings = {
				['<bs>'] = 'close_node',
				['-'] = 'navigate_up',
				['.'] = 'set_root',
				['<2-RightMouse>'] = 'set_root',
				-- Git navigation reveals files recursively, rather than only visible status nodes.
				['[c'] = 'prev_git_modified',
				[']c'] = 'next_git_modified',
				-- <any>: keep native z (collapse all) and R (refresh).
				-- expand_all_nodes has no native binding; leave expansion unbound.
				-- <any>: select/bulk actions are not nvim-tree bookmarks; Tab is preview.

				['e'] = 'rename_basename',
				['c'] = 'copy_to_clipboard',
				['x'] = 'cut_to_clipboard',
				['p'] = 'paste_from_clipboard',
				['d'] = 'delete',
				['<Del>'] = 'delete',
				['D'] = 'trash',
				-- No built-in text-copy commands; do not let y queue filesystem copies.
				['y'] = 'none',
				-- ['Y']: copy relative path; <any>: copy absolute path (no built-ins).
				-- <any>: full-path rename (no built-in rename prompt with this form).
				['<C-r>'] = 'none', -- Parent-path rename is not clear_clipboard.
				-- ['gp']: paste only cut items (paste_from_clipboard handles mixed marks).

				-- Live filename regex search scans recursively.
				['f'] = { 'filter_as_you_type', config = { keep_filter_on_submit = true } },
				['F'] = 'clear_filter',
				['/'] = 'none', -- Use Neovim search/highlighting in the displayed tree.
				['<C-x>'] = 'split_with_window_picker',
				['S'] = 'none', -- Search-and-reveal has no exact built-in; S must not split.
				['s'] = 'none', -- System application opening has no built-in; s must not split.
				['H'] = 'toggle_hidden',
				-- ['I']: independent Git-ignore toggle (no built-in).
				-- ['B']: filter to listed buffers; [e]/]e: diagnostic navigation (no built-ins).
				-- <any>: Git-clean, bookmark-only and custom-rule filter toggles (no built-ins).
			},
		},
		bind_to_cwd = true,
		find_command = 'find',
		find_args = require('plugin-utils.neo-tree').regex_find_args,
		search_limit = math.huge, -- Default 50 silently drops filter results.
		cwd_target = { sidebar = 'global', current = 'global' },
		group_empty_dirs = true,
		use_libuv_file_watcher = true,
		filtered_items = {
			hide_dotfiles = true,
		},
	},
}

return M
