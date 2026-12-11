-- Adds git related signs to the gutter, as well as utilities for managing changes
local icons = require("utils.icons")

local M = {
	'lewis6991/gitsigns.nvim',
}

-- Upstream dropped Neovim 0.11 in 18afa45; unpin after moving to 0.12.
M.commit = 'c932f605baf74156ecfd2f6de4e498cdb815e310'

M.opts = {
	-- See `:help gitsigns.txt`
	signs = {
		add = icons.git.Add,
		change = icons.git.Change,
		delete = icons.git.Delete,
		topdelete = icons.git.Topdelete,
		changedelete = icons.git.Changedelete,
	},
	on_attach = function(bufnr)
		local gs = package.loaded.gitsigns

		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end

		-- Navigation
		map({ 'n', 'v' }, ']c', function()
			if vim.wo.diff then
				return ']c'
			end
			vim.schedule(function()
				gs.next_hunk({ target = 'all' })
			end)
			return '<Ignore>'
		end, { expr = true, desc = 'Jump to next hunk' })

		map({ 'n', 'v' }, '[c', function()
			if vim.wo.diff then
				return '[c'
			end
			vim.schedule(function()
				gs.prev_hunk({ target = 'all' })
			end)
			return '<Ignore>'
		end, { expr = true, desc = 'Jump to previous hunk' })

		map({ 'n', 'v' }, ']C', function()
			if vim.wo.diff then
				return ']C'
			end
			vim.schedule(function()
				gs.nav_hunk('last', { target = 'all' })
			end)
			return '<Ignore>'
		end, { expr = true, desc = 'Jump to last hunk' })

		map({ 'n', 'v' }, '[C', function()
			if vim.wo.diff then
				return '[C'
			end
			vim.schedule(function()
				gs.prev_hunk('first', { target = 'all' })
			end)
			return '<Ignore>'
		end, { expr = true, desc = 'Jump to first hunk' })

		-- Actions
		-- visual mode
		map('v', '<leader>hs', function()
			gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
		end, { desc = 'stage git hunk' })
		map('v', '<leader>hr', function()
			gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' }
		end, { desc = 'reset git hunk' })
		-- normal mode
		map('n', '<leader>hs', gs.stage_hunk, { desc = 'git stage hunk' })
		map('n', '<leader>hr', gs.reset_hunk, { desc = 'git reset hunk' })
		map('n', '<leader>hS', gs.stage_buffer, { desc = 'git Stage buffer' })
		map('n', '<leader>hu', gs.undo_stage_hunk, { desc = 'undo stage hunk' })
		map('n', '<leader>hR', gs.reset_buffer, { desc = 'git Reset buffer' })
		map('n', '<leader>hp', gs.preview_hunk, { desc = 'preview git hunk' })
		map('n', '<leader>hb', function()
			gs.blame_line { full = false }
		end, { desc = 'git blame line' })
		map('n', '<leader>hd', gs.diffthis, { desc = 'git diff against index' })
		map('n', '<leader>hD', function()
			gs.diffthis '~'
		end, { desc = 'git diff against last commit' })

		-- Toggles
		map('n', '<leader>tb', gs.toggle_current_line_blame, { desc = 'toggle git blame line' })
		map('n', '<leader>td', gs.toggle_deleted, { desc = 'toggle git show deleted' })

		-- Text object
		map({ 'o', 'x' }, 'ih', ':<C-U>Gitsigns select_hunk<CR>', { desc = 'select git hunk' })
	end,
}

return M
