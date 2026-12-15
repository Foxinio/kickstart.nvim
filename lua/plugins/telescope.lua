-- Fuzzy Finder (files, lsp, etc)
local M = {
	'nvim-telescope/telescope.nvim',
}

M.version = '*'
M.event = 'VeryLazy'

M.dependencies = {
	'nvim-lua/plenary.nvim',
	-- Fuzzy Finder Algorithm which requires local dependencies to be built.
	-- Only load if `make` is available. Make sure you have the system
	-- requirements installed.
	{
		'nvim-telescope/telescope-fzf-native.nvim',
		-- NOTE: If you are having trouble with this installation,
		--       refer to the README for telescope-fzf-native for more instructions.
		build = 'make',
		cond = function()
			return vim.fn.executable 'make' == 1
		end,
	},
	'nvim-telescope/telescope-ui-select.nvim',
	"Foxinio/editable-telescope.nvim",
	"Foxinio/float-telescope-preview.nvim",
	"Foxinio/search-replace.nvim",
}

M.keys = {
	{ '<leader>sq', function() require('telescope.builtin').quickfix() end, desc = '[S]earch [Q]uickfix' },
	{ '<leader>?', function() require('telescope.builtin').oldfiles() end, desc = '[?] Find recently opened files' },
	{ '<leader><space>', function() require('telescope.builtin').buffers() end, desc = '[ ] Find existing buffers' },
	{ '<leader>/', function() require('plugin-utils.telescope').current_buffer_fuzzy_find() end, desc = '[/] Fuzzily search in current buffer' },
	{ '<leader>s/', function() require('plugin-utils.telescope').live_grep_open_files() end, desc = '[S]earch [/] in Open Files' },
	{ '<leader>ss', function() require('telescope.builtin').builtin() end, desc = '[S]earch [S]elect Telescope' },
	{ '<leader>sf', function()
		require('telescope').extensions.editable.find_files({
			prompt_title = 'Find Files',
			default_text = require('plugin-utils.telescope').visual_selection(),
		})
	end, mode = { 'n', 'x' }, desc = '[S]earch [F]iles' },
	{ '<leader>sF', function()
		require('telescope').extensions.editable.find_files({
			prompt_title = 'Find Files (All)',
			hidden = true,
			no_ignore = true,
			default_text = require('plugin-utils.telescope').visual_selection(),
		})
	end, mode = { 'n', 'x' }, desc = '[S]earch All [F]iles' },
	{ '<leader>sh', function() require('telescope.builtin').help_tags() end, desc = '[S]earch [H]elp' },
	-- TODO: Fix slow word search in large projects under GUI Neovim; initial results require cursor movement.
	{ '<leader>sw', function() require('telescope.builtin').grep_string() end, desc = '[S]earch current [W]ord' },
	{ '<leader>sa', function() require('telescope').extensions.editable.ast_grep() end, desc = '[S]earch [A]st grep with editable rg flags' },
	{ '<leader>sg', function()
		require('telescope').extensions.editable.live_grep({
			default_text = require('plugin-utils.telescope').visual_selection_regex(),
		})
	end, mode = { 'n', 'x' }, desc = '[S]earch [G]rep with editable rg flags' },
	{ '<leader>sG', function() require('telescope').extensions.editable.live_grep({ additional_args = { '--no-ignore', '--hidden' } }) end, desc = '[S]earch all with editable rg flags' },
	{ '<leader>sd', function() require('telescope.builtin').diagnostics() end, desc = '[S]earch [D]iagnostics' },
	{ '<leader>sr', function() require('telescope.builtin').resume() end, desc = '[S]earch [R]esume' },
	{ '<leader>sj', function() require('telescope.builtin').jumplist() end, desc = "[S]how [J]ump list" },
	{ '<leader>sR', function() require('search_replace').open() end, desc = "[S]earch and [R]eplace" },
}

M.opts = {
	extensions = {
		editable = {
			remember_query = true,
			ast_grep = {
				-- ast-grep has no built-in (System)Verilog; use nvim-treesitter's parser.
				sgconfig = {
					customLanguages = {
						systemverilog = {
							libraryPath = vim.fn.stdpath('data') .. '/lazy/nvim-treesitter/parser/verilog.so',
							languageSymbol = 'tree_sitter_verilog',
							extensions = { 'v', 'vh', 'sv', 'svh' },
							expandoChar = '_',
						},
					},
				},
				filetype_langs = { verilog = 'systemverilog' },
			},
		},
	},
	defaults = {
		layout_strategy = 'vertical',
		layout_config = { height = 0.95 },
		mappings = {
			i = {
				['<M-BS>'] = { '<C-w>', type = 'command' },
				['<C-u>'] = false,
				['<C-d>'] = false,
				['<C-f>'] = function(prompt_bufnr)
					require('float-command').open_telescope_selection(prompt_bufnr)
				end,
			},
			n = {
				['<C-f>'] = function(prompt_bufnr)
					require('float-command').open_telescope_selection(prompt_bufnr)
				end,
			},
		},
	},
}

M.config = function(_, opts)
	local telescope = require('telescope')

	telescope.setup(opts)

	telescope.load_extension('fzf')
	telescope.load_extension('ui-select')
	telescope.load_extension('editable')
	telescope.load_extension('float_command')
	telescope.load_extension('search_replace')
end

return M
