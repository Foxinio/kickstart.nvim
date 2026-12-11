-- Redmine client. Credentials come from the environment: REDMINE_URL and
-- REDMINE_API_KEY (or REDMINE_API_KEY_CMD); see :help redmine-credentials.
local M = {
	'rw1nkler/redmine.nvim',
}

M.module = false

M.cmd = {
	'Redmine', 'RedmineMyIssues', 'RedmineSearch', 'RedmineSavedSearches',
	'RedmineRecent', 'RedmineAssignedTo', 'RedmineProject', 'RedmineProjectOpen',
	'RedmineKanban', 'RedmineFromBranch', 'RedmineNewIssue', 'RedmineRefresh',
	'RedmineOpenInBrowser', 'RedmineDraft', 'RedmineSendDraft', 'RedmineWatched',
	'RedmineWatch', 'RedmineUnwatch', 'RedmineLogTime', 'RedmineSpentTime',
	'RedmineLog', 'RedmineDebug', 'RedmineCapabilities',
}

-- Upstream suggests <leader>r, which is taken by LSP rename and Cornelis.
M.keys = {
	{ '<leader>RR', '<cmd>Redmine<CR>', desc = 'Redmine: Main menu' },
	{ '<leader>Rm', '<cmd>RedmineMyIssues<CR>', desc = 'Redmine: My open issues' },
	{ '<leader>Rs', '<cmd>RedmineSearch<CR>', desc = 'Redmine: Search' },
	{ '<leader>RS', '<cmd>RedmineSavedSearches<CR>', desc = 'Redmine: Saved searches' },
	{ '<leader>Rc', '<cmd>RedmineRecent<CR>', desc = 'Redmine: Recently updated' },
	{ '<leader>Ra', '<cmd>RedmineAssignedTo<CR>', desc = 'Redmine: Issues by assignee' },
	{ '<leader>Rp', '<cmd>RedmineProject<CR>', desc = 'Redmine: Browse projects' },
	{ '<leader>Ri', '<cmd>RedmineProjectOpen<CR>', desc = 'Redmine: Open project issues' },
	{ '<leader>Rk', '<cmd>RedmineKanban<CR>', desc = 'Redmine: Project Kanban' },

	{ '<leader>Rb', '<cmd>RedmineFromBranch<CR>', desc = 'Redmine: Open issue from git branch' },
	{ '<leader>Rn', '<cmd>RedmineNewIssue<CR>', desc = 'Redmine: Create issue' },
	{ '<leader>Rf', '<cmd>RedmineRefresh<CR>', desc = 'Redmine: Refresh current issue' },
	{ '<leader>Ro', '<cmd>RedmineOpenInBrowser<CR>', desc = 'Redmine: Open issue in browser' },
	{ '<leader>Rd', '<cmd>RedmineDraft<CR>', desc = 'Redmine: Open draft' },
	{ '<leader>RD', '<cmd>RedmineSendDraft<CR>', desc = 'Redmine: Send draft' },

	{ '<leader>Rw', '<cmd>RedmineWatched<CR>', desc = 'Redmine: Watched issues' },
	{ '<leader>RW', '<cmd>RedmineWatch<CR>', desc = 'Redmine: Watch current issue' },
	{ '<leader>Ru', '<cmd>RedmineUnwatch<CR>', desc = 'Redmine: Unwatch current issue' },
	{ '<leader>RL', '<cmd>RedmineLogTime<CR>', desc = 'Redmine: Log time on current issue' },
	{ '<leader>RT', '<cmd>RedmineSpentTime<CR>', desc = 'Redmine: Spent time on current issue' },

	{ '<leader>Rl', '<cmd>RedmineLog<CR>', desc = 'Redmine: API log' },
	{ '<leader>RB', '<cmd>RedmineDebug<CR>', desc = 'Redmine: Toggle debug logging' },
	{ '<leader>RC', '<cmd>RedmineCapabilities<CR>', desc = 'Redmine: API capabilities' },
}

M.opts = {
	preview = true,
}

return M
