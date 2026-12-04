--  Enter to insert new line below with staying in normal mode
--  nmap <CR> o<ESC>
-- vim.keymap.set('n', '<CR>', "o<ESC>", { desc = "Insert line below" })
-- vim.keymap.set('n', '<S-CR>', "O<ESC>", { desc = "Insert line above" })

local whichKey = require("which-key")

-- Make <space> act as <C-w>
vim.keymap.set('n', '<space>', '<c-w>', { desc = "+window" })

-- delete text with 'x' without changing the internal register
whichKey.add({
	mode = { 'n', 'x' },
	{ 'x', '"_x', { hidden = true }},
	{ 's', '"_s', { hidden = true }}}, {})

-- tabs manipulation
vim.keymap.set('n', '<c-tab>', function() vim.cmd('tabnext') end, { desc = "Next tab" })
vim.keymap.set('n', '<c-s-tab>', function() vim.cmd('tabNext') end, { desc = "Prev tab" })

-- Terminal exit
-- Keep Escape out of which-key's blocking trigger; Neovim handles the 300 ms sequence timeout.
vim.keymap.set('t', '<Esc>', '<Esc>')
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>')
vim.keymap.set('t', '<C-\\>', '<C-\\><C-n>')
-- Terminal <C-r>: a real mapping, so <C-r> never falls through to the terminal app (opencode: rename session)
-- when which-key has not attached its trigger to the terminal buffer.
vim.keymap.set('t', '<C-r>', function()
	whichKey.show({ keys = '<C-r>', mode = 't' })
end, { desc = 'registers' })

vim.api.nvim_create_autocmd('TermOpen', {
	callback = function(event)
		vim.keymap.set('n', '<C-f>', function()
			local cursor = vim.api.nvim_win_get_cursor(0)
			require('float-command').open(function()
				vim.api.nvim_win_set_buf(0, event.buf)
				vim.api.nvim_win_set_cursor(0, cursor)
			end)
		end, { buffer = event.buf, desc = 'Open terminal in Float' })
	end,
})

-- Terminal <C-r>: which-key register list, paste selected register like insert mode
whichKey.add({ '<C-r>', mode = 't', group = 'registers', expand = function()
	return vim.tbl_map(function(item)
		return { item.key, function() vim.api.nvim_paste(vim.fn.getreg(item.key), false, -1) end, desc = item.value }
	end, require('which-key.plugins.registers').expand())
end })

--  Indent management
vim.keymap.set('n', '<TAB>', 'i<C-t><ESC>', { desc = "Indent line" })
vim.keymap.set('n', '<S-TAB>', 'i<C-d><ESC>', { desc = "Unindent line" })
vim.keymap.set('v', '<TAB>', '>gv', { desc = "Indent selection" })
vim.keymap.set('v', '<S-TAB>', '<gv', { desc = "Unindent selection" })

--  Text scrolling
vim.keymap.set('n', '<S-Up>', '3<C-y>', { desc = "Scroll up" })
vim.keymap.set('n', '<S-Down>', '3<C-e>', { desc = "Scroll down" })
vim.keymap.set('n', '<S-Right>', '3zl', { desc = "Scroll right" })
vim.keymap.set('n', '<S-Left>', '3zh', { desc = "Scroll left" })
local function scroll_mouse_window(command)
	vim.api.nvim_win_call(vim.fn.getmousepos().winid, function()
		vim.cmd.normal({ args = { command }, bang = true })
	end)
end
vim.keymap.set('n', '<S-ScrollWheelUp>', function() scroll_mouse_window('3zl') end, { desc = "Scroll right" })
vim.keymap.set('n', '<S-ScrollWheelDown>', function() scroll_mouse_window('3zh') end, { desc = "Scroll left" })
-- vim.keymap.set('', '<ScrollWheelLeft>', '<ScrollWheelRight>', { desc = "inverse side scroll" })
-- vim.keymap.set('', '<ScrollWheelRight>', '<ScrollWheelLeft>', { desc = "inverse side scroll" })

vim.keymap.set('i', '<C-Right>', '<C-o>e<Right>')
-- vim.keymap.set('i', '<C-Left>', '<C-o>e<C-o>l')

vim.keymap.set('c', '<M-BS>', '<C-W>', { desc = "Delete previous word" })

-- Disable the command-line history window (built-in q:). A plain `q:` map
-- times out after 'timeoutlen', so read q's argument without a timeout instead.
vim.keymap.set('n', 'q', function()
	if vim.fn.reg_recording() ~= '' then
		return 'q'
	end
	local char = vim.fn.getcharstr()
	return char == ':' and '' or 'q' .. char
end, { expr = true, desc = "Record macro (q: disabled)" })

vim.api.nvim_create_autocmd("CmdwinEnter", {
	callback = function()
		vim.keymap.set('i', '<M-BS>', '<C-W>', { buffer = true, desc = "Delete previous word" })
	end,
})

-- Go back and forward in jump history
vim.keymap.set('n', '<M-Left>', '<C-o>', { desc = "Go back in history", silent = true })
vim.keymap.set('n', '<M-Right>', '<C-i>', { desc = "Go forward in history", silent = true })
--  Make S-Y act same as S-D and S-C
vim.keymap.set('n', '<S-Y>', 'v$hy', { desc = "Yank to end of line" })

--  Searching
vim.keymap.set('v', '/', 'y/\\<<C-R>"\\><CR>', { silent = true, remap = true })
-- vim.keymap.set('n', '<ESC>', ':let @/=""<cr>', { desc = "Clear search", silent = true })
vim.keymap.set('n', '<C-l>', "<Cmd>nohlsearch|diffupdate|normal! <C-L><CR>", { desc = "Clear search", silent = true })

--  Remap help key.
vim.keymap.set('i', '<F1>', '<ESC>:set invfullscreen<CR>a')
vim.keymap.set({ 'n', 'v' }, '<F1>', ':set invfullscreen<CR>')

vim.api.nvim_create_user_command("Sdiff", "w !diff % -", {})
vim.api.nvim_create_user_command("Vterm", function(opts)
	vim.cmd("vert term " .. opts.args)
end, { nargs = 1 })
vim.api.nvim_create_user_command("Source", "source " .. vim.fn.stdpath("config") .. "/init.lua", {})
vim.api.nvim_create_user_command("CheckPlugins", function(opts)
	local cmd = { vim.fn.stdpath("config") .. "/scripts/check/run" }
	if opts.bang then cmd[#cmd + 1] = "--quick" end
	local task = require("overseer").new_task({
		name = "Plugin check",
		cmd = cmd,
		cwd = vim.fn.stdpath("config"),
		env = { NVIM = vim.v.progpath },
	})
	task:start()
	require("overseer").open({ enter = false })
end, { bang = true, desc = "Check installed plugins before committing lazy-lock.json (! = config checks only)" })


-- [[ Basic Keymaps ]]

-- Remap for dealing with word wrap
vim.keymap.set('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Diagnostic keymaps
vim.keymap.set('n', '[g', function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = 'Go to previous diagnostic message' })
vim.keymap.set('n', ']g', function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = 'Go to next diagnostic message' })
vim.keymap.set('n', '[G', function() vim.diagnostic.jump({ count = -1, float = true, severity = vim.diagnostic.severity.ERROR }) end, { desc = 'Go to previous diagnostic error' })
vim.keymap.set('n', ']G', function() vim.diagnostic.jump({ count = 1, float = true, severity = vim.diagnostic.severity.ERROR }) end, { desc = 'Go to next diagnostic error' })
vim.keymap.set('n', '<leader>e', vim.diagnostic.open_float, { desc = 'Open floating diagnostic message' })
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })

vim.keymap.set('n', '<leader>xn', function()
		vim.api.nvim_echo({ { "Current buffer: " }, { vim.fn.bufname() } }, true, {})
	end,
	{ desc = 'Print current buffer name' })

vim.api.nvim_create_autocmd("BufEnter", {
	pattern = "*",
	callback = function()
		local filetype = vim.bo.filetype
		if filetype ~= "coq" then
			vim.keymap.set('n', '<M-Down>', '<CMD>move +1<CR>',
				{ buffer = true, desc = 'Swap line with one below', silent = true })
			vim.keymap.set('n', '<M-Up>', '<CMD>move -2<CR>',
				{ buffer = true, desc = 'Swap line with one above', silent = true })
		end
	end
})

-- vim.keymap.set('n', '<M-Down>', '<CMD>move +1<CR>', { desc = 'Swap line with one below', silent = true })
-- vim.keymap.set('n', '<M-Up>',   '<CMD>move -2<CR>', { desc = 'Swap line with one above', silent = true })

-- vim.keymap.set('n', '<leader>rm', function()
-- 	local pos = vim.api.nvim_win_get_cursor(0)
-- 	vim.api.nvim_feedkeys("%x", 'n', true)
-- 	vim.api.nvim_win_set_cursor(0, pos)
-- 	vim.api.nvim_feedkeys("x", 'n', true)
-- end, { desc = 'remove matching (bracket, parenteses, etc.)' })
