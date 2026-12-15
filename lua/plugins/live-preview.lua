local M = {
	"brianhuster/live-preview.nvim",
}

M.module = false
M.cmd = { "LivePreview" }

M.config = function()
	require("livepreview.config").set({
		browser = "/usr/bin/firefox",
		-- The default port is fixed, so a second Neovim instance would clash.
		port = require("plugin-utils.live-preview").free_port(),
	})
end

return M
