local M = {
	"olimorris/codecompanion.nvim",
}

-- Upstream dropped Neovim 0.11 in 174862f; unpin after moving to 0.12.
M.commit = 'b94fa778e12c7852340edf7fd5fdb038e0be5b9d'

M.opts = {
	adapters = {
		acp = {
			codex = function()
				return require("codecompanion.adapters").extend("codex", {
					defaults = {
						auth_method = "chat-gpt",
					},
				})
			end,
		},
	},
	interactions = {
		chat = {
			adapter = "codex",
		},
	},
		-- acp = {
		-- 	codex = function()
		-- 		return require("codecompanion.adapters").extend("codex", {
		-- 			defaults = {
		-- 				auth_method = "openai-api-key", -- "openai-api-key"|"codex-api-key"|"chatgpt"
		-- 			},
		-- 			env = {
		-- 				OPENAI_API_KEY = "my-api-key",
		-- 			},
		-- 		})
		-- 	end,
		-- },
}

M.keys = {
	{ '<leader>sc', "<cmd>CodeCompanionActions<CR>", desc = "CC Actions Selections" },
}

return M
