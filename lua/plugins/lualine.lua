-- Set lualine as statusline

local function windsurf()
	local virtual_text = package.loaded["codeium.virtual_text"]
	if not virtual_text then
		return ""
	end
	local status = virtual_text.status_string()
	if status == " ON" then
		return " ✔ "
	elseif status == "OFF" then
		return " ❌"
	elseif status == " * " then
		return " ⏳"
	else
		return status
	end
end


local M = {
	'nvim-lualine/lualine.nvim',
}

M.opts = {
	options = {
		icons_enabled = true,
		theme = 'onedark',
		component_separators = '|',
		section_separators = '',
	},
	sections = {
		-- Defaults minus branch, encoding and fileformat (OS icon).
		lualine_b = { 'diff', 'diagnostics' },
		lualine_x = { 'filetype' },
		lualine_y = { windsurf },
		-- lualine_a = { "mode", { require("easy-dotnet.ui-modules.jobs").lualine } },
	},
}

return M
