local M = {
	'nvim-neo-tree/neo-tree.nvim',
}

M.branch = 'v3.x'
M.enabled = vim.g.file_explorer == 'neo-tree'
M.lazy = false

M.init = function()
	vim.api.nvim_create_user_command("NeotreeExtraSize", function()
		require('plugin-utils.neo-tree').resize(50)
	end, {})
	vim.api.nvim_create_user_command("NeotreeXExtraSize", function()
		require('plugin-utils.neo-tree').resize(70)
	end, {})
end

M.dependencies = {
	'nvim-lua/plenary.nvim',
	'MunifTanjim/nui.nvim',
	'nvim-tree/nvim-web-devicons',
	{
		's1n7ax/nvim-window-picker',
		version = '2.*',
		opts = {
			hint = 'floating-big-letter',
			filter_rules = {
				autoselect_one = true,
				include_current_win = false,
				bo = {
					filetype = { 'neo-tree', 'neo-tree-popup', 'notify', 'OverseerList', 'qf', 'trouble' },
					buftype = { 'terminal', 'quickfix' },
				},
			},
		},
	},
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
	default_component_configs = {
		indent = { with_expanders = false },
	},
	window = {
		width = 30,
		mappings = {
			['<space>'] = 'none',
			['<Tab>'] = 'toggle_node',
			['<CR>'] = 'open_with_window_picker',
			['w'] = 'open_with_window_picker',
			['<C-x>'] = 'split_with_window_picker',
			['<C-v>'] = 'vsplit_with_window_picker',
			['<C-t>'] = 'open_tabnew',
			['P'] = { 'toggle_preview', config = { use_float = true } },
			['<C-f>'] = function(state)
				require('plugin-utils.neo-tree').open_in_float(state)
			end,
		},
	},
	filesystem = {
		window = {
			mappings = {
				['<bs>'] = 'close_node',
				['f'] = 'fuzzy_finder',
				['/'] = 'filter_on_submit',
			},
		},
		bind_to_cwd = true,
		cwd_target = { sidebar = 'global', current = 'global' },
		group_empty_dirs = true,
		use_libuv_file_watcher = true,
		filtered_items = {
			hide_dotfiles = true,
		},
	},
}

return M
