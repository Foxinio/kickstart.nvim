local M = { 's1n7ax/nvim-window-picker' }

M.version = '2.*'
M.lazy = true

M.opts = {
	hint = 'floating-big-letter',
	show_prompt = false,
	filter_rules = {
		autoselect_one = true,
		include_current_win = false,
		bo = {
			filetype = { 'NvimTree', 'neo-tree', 'neo-tree-popup', 'notify', 'OverseerList', 'qf', 'trouble' },
			buftype = { 'terminal', 'quickfix' },
		},
	},
}

return M
