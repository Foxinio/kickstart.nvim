local M = {}

-- `:cd` changes Neovim's directory but not $PWD, so terminals and jobs
-- (e.g. Claude) inherit the directory Neovim was launched from.
function M.sync_pwd()
	vim.env.PWD = vim.uv.cwd()
end

-- `nvim <dir>`: enter <dir> on VimEnter, as nvim-tree's hijack used to do
-- synchronously. neo-tree only does it later, from a debounced callback.
-- Not done in init.lua itself: argument buffers are created after it, so a
-- relative argument would then resolve against the new directory.
function M.enter_directory_arg()
	if vim.fn.argc() == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1 then
		vim.fn.chdir(vim.fn.argv(0))
	end
	M.sync_pwd()
end

function M.setup()
	local group = vim.api.nvim_create_augroup('CwdSync', { clear = true })
	vim.api.nvim_create_autocmd('DirChanged', { group = group, callback = M.sync_pwd })
	vim.api.nvim_create_autocmd('VimEnter', { group = group, callback = M.enter_directory_arg })
end

return M
