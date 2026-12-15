local M = {}

-- First non-blank selected line, trimmed, since prompts are single-line.
-- Leaves visual mode. Returns nil when there is no selection.
function M.visual_selection()
	local mode = vim.fn.mode()
	if not mode:match('^[vV\22]$') then
		return nil
	end
	local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
	vim.cmd.normal({ '\27', bang = true })
	for _, line in ipairs(lines) do
		local text = vim.trim(line)
		if text ~= '' then
			return text
		end
	end
end

-- The selection escaped to match literally in ripgrep.
function M.visual_selection_regex()
	local text = M.visual_selection()
	return text and (text:gsub('[\\%.%+%*%?%(%)|%[%]{}%^%$]', '\\%0'))
end

function M.find_git_root()
	local current_file = vim.api.nvim_buf_get_name(0)
	local current_dir
	local cwd = vim.fn.getcwd()

	if current_file == '' then
		current_dir = cwd
	else
		current_dir = vim.fn.fnamemodify(current_file, ':h')
	end

	local git_root =
			vim.fn.systemlist('git -C '
				.. vim.fn.escape(current_dir, ' ')
				.. ' rev-parse --show-toplevel')[1]
	if vim.v.shell_error ~= 0 then
		print 'Not a git repository. Searching on current working directory'
		return cwd
	end

	return git_root
end

function M.live_grep_git_root(opts)
	local git_root = M.find_git_root()
	if git_root then
		require('telescope.builtin').live_grep(vim.tbl_extend('force', opts or {}, {
			search_dirs = { git_root },
		}))
	end
end

function M.current_buffer_fuzzy_find(opts)
	require('telescope.builtin').current_buffer_fuzzy_find(require('telescope.themes').get_dropdown(vim.tbl_extend('force', {
		winblend = 10,
		previewer = false,
	}, opts or {})))
end

function M.live_grep_open_files(opts)
	require('telescope.builtin').live_grep(vim.tbl_extend('force', {
		grep_open_files = true,
		prompt_title = 'Live Grep in Open Files',
	}, opts or {}))
end

local function find_file_in_tree(cwd, reveal, opts)
	opts = opts or {}

	local picker_attach_mappings = opts.attach_mappings
	local picker_opts = vim.tbl_extend('force', {
		winblend = 10,
		previewer = false,
		prompt_title = 'Select File',
		cwd = cwd,
	}, opts)
	picker_opts.attach_mappings = function(prompt_bufnr, map)
		local function select_file()
			require('telescope.actions').close(prompt_bufnr)

			local entry = require('telescope.actions.state').get_selected_entry()
			local path = entry and (entry.path or entry[1])
			if not path or path == '' then
				return
			end

			reveal(path)
		end

		map('i', '<CR>', select_file)
		map('n', '<CR>', select_file)

		if picker_attach_mappings then
			return picker_attach_mappings(prompt_bufnr, map)
		end

		return true
	end

	require('telescope.builtin').find_files(require('telescope.themes').get_dropdown(picker_opts))
end

function M.find_file_in_nvim_tree(opts)
	find_file_in_tree(require('nvim-tree.core').get_cwd(), function(path)
		require('nvim-tree.api').tree.find_file({
			open = true,
			focus = true,
			buf = path,
		})
	end, opts)
end

function M.find_file_in_neo_tree(opts)
	local neo_tree = require('plugin-utils.neo-tree')
	find_file_in_tree(neo_tree.get_cwd(), neo_tree.reveal, opts)
end

return M
