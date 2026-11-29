local M = {
	'nvim-tree/nvim-tree.lua',
}

M.enabled = vim.g.file_explorer == 'nvim-tree'
M.lazy = false

M.init = function()
	vim.api.nvim_create_user_command("NvimTreeExtraSize", "NvimTreeResize 50", {})
	vim.api.nvim_create_user_command("NvimTreeXExtraSize", "NvimTreeResize 70", {})
end

M.dependencies = {
	'nvim-tree/nvim-web-devicons',
	{
		'b0o/nvim-tree-preview.lua',
		dependencies = {
			'nvim-lua/plenary.nvim',
			'3rd/image.nvim',
		},
	},
}

M.keys = {
	{ '<leader>tx', function()
		require('plugin-utils.nvim-tree').find_current_file()
	end,
	desc = "Find current file in nvim-tree", { silent = true } },

	{ '<leader>tt', function ()
		require("nvim-tree.api").tree.toggle({
			path = "<args>", find_file = false, update_root = false, focus = true })
	end,
	desc = "Toggle nvim-tree", { silent = true } },

	{ '<leader>tf', function ()
		require("nvim-tree.api").tree.open()
	end,
	desc = "Focus nvim-tree", { silent = true } },

	{ '<leader>tr',  function ()
		require("nvim-tree.api").tree.reload()
	end,
	desc = "Refresh nvim-tree", { silent = true } },

	{ '<leader>t/', function()
		require('plugin-utils.telescope').find_file_in_nvim_tree()
	end,
		desc = "Search for file in nvim-tree" },
}

M.opts = {
	sync_root_with_cwd = true,
	sort = {
		sorter = "name",
	},
	view = {
		width = 30,
	},
	renderer = {
		group_empty = true,
		special_files = {
			"Cargo.toml", "Makefile", "README.md", "readme.md",
			"dune", "dune-project", "LICENSE", "LICENSE.md",
			".gitignore",
		},
		hidden_display = "simple",
		indent_markers = {
			enable = true,
			inline_arrows = false
		},
		icons = {
			show = { folder_arrow = false }
		},
	},
	filters = {
		dotfiles = true,
	},
	actions = {
		change_dir = { global = true },
	},
	notify = {
		threshold = vim.log.levels.WARN,
		absolute_path = false,
	},
}

M.opts.on_attach = function(bufnr)
	local api = require('nvim-tree.api')
	require('nvim-tree').config = { view = { side = 'left', }, }
	api.map.on_attach.default(bufnr)

	local preview = require('nvim-tree-preview')

	vim.keymap.set('n', '<C-f>', function()
		local node = api.tree.get_node_under_cursor()
		if node and vim.fn.filereadable(node.absolute_path) == 1 then
			require('goto-preview.lib').open_floating_win(vim.uri_from_fname(node.absolute_path), { 1, 0 })
		end
	end, { desc = "Open file in float", buffer = bufnr })
	vim.keymap.set('n', 'P', preview.watch, { desc = "Preview file", buffer = bufnr })
	vim.keymap.set('n', '<Esc>', preview.unwatch, { desc = "Stop preview", buffer = bufnr })
end

return M
