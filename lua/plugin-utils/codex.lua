local M = {}

function M.command()
	local home = vim.env.CODEX_HOME or vim.fn.expand('~/.codex')
	if vim.fn.filereadable(home .. '/antmicro.config.toml') == 1 then
		return { 'codex', '--profile', 'antmicro' }
	end
	return { 'codex' }
end

return M
