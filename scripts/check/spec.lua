-- Config checks for scripts/check/run: start the real config headless, exercise
-- the integrations between it and its plugins, force-load every plugin, and
-- write one "PASS|FAIL|WARN  name: detail" line per check to $CHECK_OUT.
local api = vim.api
local lines = {}
local function report(status, name, detail)
	lines[#lines + 1] = ("%-5s %s%s"):format(status, name, detail and detail ~= "" and (": " .. detail) or "")
end

local function check(name, fn)
	local ok, result = xpcall(fn, debug.traceback)
	if not ok then
		-- First line of the error, without the "file:line: " prefix.
		local msg = tostring(result):gsub("\n.*", ""):gsub("^[^:]*:%d+: ", "")
		report("FAIL", name, msg)
	elseif result == false then
		report("FAIL", name)
	elseif type(result) == "string" then
		report("WARN", name, result)
	else
		report("PASS", name)
	end
end

local function lazy_plugin(name)
	return require("lazy.core.config").plugins[name]
end

local function load(name)
	require("lazy").load({ plugins = { name } })
end

local function close_telescope()
	local prompt = api.nvim_get_current_buf()
	if vim.bo[prompt].filetype == "TelescopePrompt" then
		require("telescope.actions").close(prompt)
	end
end

local function finish()
	local warnings = (PluginCheck and PluginCheck.notifications) or {}
	for _, msg in ipairs(warnings) do
		-- verilator-dev searches cwd for its binary; the config dir never has one.
		if not msg:match("^No verilator_bin_dbg under ") then
			report("FAIL", "startup notification", msg:gsub("\n", " "):sub(1, 200))
		end
	end
	local messages = api.nvim_exec2("messages", { output = true }).output
	local seen = {}
	for line in vim.gsplit(messages, "\n", { plain = true }) do
		if (line:match("^E%d+:") or line:match("^Error")) and not seen[line] then
			seen[line] = true
			report("FAIL", "error message", line:sub(1, 200))
		end
	end
	local out = assert(io.open(assert(vim.env.CHECK_OUT, "CHECK_OUT not set"), "w"))
	out:write(table.concat(lines, "\n") .. "\n")
	out:close()
	local root = io.open(vim.env.CHECK_ROOT, "w")
	if root then
		root:write(require("lazy.core.config").options.root)
		root:close()
	end
	vim.cmd("qa!")
end

local ok, err = xpcall(function()
	-- Startup: lazy-loaded plugins stay unloaded until their trigger.
	check("all plugins installed", function()
		local missing = {}
		for name, plugin in pairs(require("lazy.core.config").plugins) do
			if not plugin._.installed then
				missing[#missing + 1] = name
			end
		end
		table.sort(missing)
		assert(#missing == 0, "not installed (run :Lazy install): " .. table.concat(missing, ", "))
	end)

	api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
	vim.wait(1500)

	check("Blink preserves Cash command-line fallback", function()
		load("blink.cmp")
		local mapping = vim.fn.maparg("<CR>", "c", false, true)
		assert(mapping.desc and mapping.desc:match("^blink%.cmp:"), "Cash overwrote Blink's Enter mapping")
		local fallback = require("blink.cmp.keymap.fallback").wrap("c", "<CR>")
		assert(fallback() == api.nvim_replace_termcodes("<CR>", true, true, true), "Enter fallback broken")
	end)

	check("Blink command-line completion variants", function()
		dofile(vim.fn.stdpath('config') .. '/scripts/check/blink-cmdline.lua').run()
	end)

	check("lualine hides branch, encoding and fileformat", function()
		load("lualine.nvim")
		local sections = require("lualine").get_config().sections
		for _, section in pairs(sections) do
			for _, component in ipairs(section) do
				local name = type(component) == "table" and component[1] or component
				assert(name ~= "branch" and name ~= "encoding" and name ~= "fileformat", "lualine shows " .. tostring(name))
			end
		end
	end)

	check("overseer stays lazy at startup", function()
		assert(not lazy_plugin("overseer.nvim")._.loaded, "overseer.nvim was loaded during startup")
	end)

	check("Codex selects antmicro only when available", function()
		local home = vim.env.CODEX_HOME
		local readable = vim.fn.filereadable
		local ok, err = xpcall(function()
			local command = require("plugin-utils.codex").command
			vim.env.CODEX_HOME = "/tmp/codex profile test"
			vim.fn.filereadable = function(path)
				assert(path == "/tmp/codex profile test/antmicro.config.toml", "wrong profile path")
				return 1
			end
			assert(vim.deep_equal(command(), { "codex", "--profile", "antmicro" }), "missing profile argument")
			vim.env.CODEX_HOME = nil
			vim.fn.filereadable = function(path)
				assert(path == vim.fn.expand("~/.codex/antmicro.config.toml"), "wrong default profile path")
				return 0
			end
			assert(vim.deep_equal(command(), { "codex" }), "missing profile must use plain codex")
		end, debug.traceback)
		vim.env.CODEX_HOME = home
		vim.fn.filereadable = readable
		assert(ok, err)
	end)

	check("LSP server configs", function()
		local pyright = vim.lsp.config.pyright
		assert(pyright and pyright.settings.python.analysis.typeCheckingMode == "off", "pyright settings")
		local clangd = vim.lsp.config.clangd
		assert(clangd and clangd.init_options.fallbackFlags[1] == "--std=c++23", "clangd init_options")
	end)

	check("window-picker config is independent of explorer", function()
		local plugin = assert(lazy_plugin("nvim-window-picker"), "window-picker missing")
		local opts = require("lazy.core.plugin").values(plugin, "opts", false)
		assert(opts.hint == "floating-big-letter", "picker hint not configured")
		assert(opts.show_prompt == false, "picker prompt must stay silent")
		assert(opts.filter_rules.autoselect_one == true, "picker must autoselect one editing window")
		for _, ft in ipairs({ "NvimTree", "neo-tree" }) do
			assert(vim.tbl_contains(opts.filter_rules.bo.filetype, ft), "picker must exclude " .. ft)
		end
		for _, name in ipairs({ "neo-tree", "nvim-fugitive" }) do
			assert(vim.tbl_contains(require("plugins." .. name).dependencies, "s1n7ax/nvim-window-picker"), "missing picker dependency in " .. name)
		end
	end)

	check("Fugitive summary mapping and commit signoff", function()
		assert(require("window-picker").pick_window, "window-picker has no pick_window")
		vim.cmd.normal({ (vim.g.mapleader or "\\") .. "hh", bang = false })
		assert(vim.bo.filetype == "fugitive", "<leader>hh did not open the summary")
		local args = require("nvim-fugitive.config").get().args.commit
		assert(vim.deep_equal(args, { "--signoff" }), "commit signoff not configured")
		local commands = api.nvim_get_commands({})
		for _, name in ipairs({ "Git", "Gdiffsplit", "Gwrite", "Gclog", "FugitivePick" }) do
			assert(commands[name], ":" .. name .. " missing")
		end
		vim.cmd("bwipeout!")
	end)

	-- Regression: Gitsigns diffthis silently opened nothing (a gitsigns update
	-- mid-session left an old gitsigns.util loaded under a new diffthis.lua).
	check("Gitsigns diffthis mappings open a diff split", function()
		local repo = vim.fn.tempname()
		vim.fn.mkdir(repo, "p")
		local function git(...)
			local res = vim.system({ "git", "-C", repo, "-c", "user.name=check", "-c", "user.email=check@example.com", "-c", "commit.gpgsign=false", ... }):wait()
			assert(res.code == 0, "git " .. table.concat({ ... }, " ") .. ": " .. (res.stderr or ""))
		end
		local file = repo .. "/file.txt"
		git("init", "-q")
		vim.fn.writefile({ "one" }, file)
		git("add", ".")
		git("commit", "-qm", "one")
		vim.fn.writefile({ "one", "two" }, file)
		git("commit", "-qam", "two")
		vim.fn.writefile({ "one", "two", "three" }, file)
		vim.cmd.tabnew(file)
		local buf = api.nvim_get_current_buf()
		local ok, err = xpcall(function()
			assert(vim.wait(5000, function()
				return require("gitsigns.cache").cache[buf] ~= nil
			end), "gitsigns did not attach")
			-- <leader>hd diffs against the index, <leader>hD against HEAD~.
			for keys, base in pairs({ hd = ":0", hD = "HEAD~" }) do
				vim.cmd("silent! only")
				vim.cmd("diffoff!")
				vim.fn.maparg((vim.g.mapleader or "\\") .. keys, "n", false, true).callback()
				local dbuf
				vim.wait(5000, function()
					for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
						local name = api.nvim_buf_get_name(api.nvim_win_get_buf(win))
						if name:match("^gitsigns://") and vim.wo[win].diff then
							dbuf = api.nvim_win_get_buf(win)
						end
					end
					return dbuf ~= nil and vim.wo.diff
				end)
				assert(dbuf, "<leader>" .. keys .. " opened no diff split")
				assert(api.nvim_buf_get_name(dbuf):find("//" .. base .. ":file.txt", 1, true), "<leader>" .. keys .. " diffed wrong revision")
				assert(#api.nvim_buf_get_lines(dbuf, 0, -1, false) == (base == ":0" and 2 or 1), "<leader>" .. keys .. " wrong revision text")
			end
		end, debug.traceback)
		vim.cmd("diffoff!")
		vim.cmd("tabclose!")
		assert(ok, err)
	end)

	check(":Float opens a float", function()
		assert(api.nvim_get_commands({}).Float, ":Float missing")
		vim.cmd("Float echo 'plugin check'")
		local floating = api.nvim_win_get_config(0).relative ~= ""
		vim.cmd("silent! only")
		assert(floating, "no float opened")
	end)

	check("Claude terminal has no duplicate Snacks keys", function()
		local opts = require("lazy.core.plugin").values(lazy_plugin("claudecode.nvim"), "opts", false)
		local notify, warnings = vim.notify, {}
		vim.notify = function(msg, ...)
			if tostring(msg):match("Duplicate key mapping") then
				warnings[#warnings + 1] = (tostring(msg):gsub("\n.*", ""))
			end
			return notify(msg, ...)
		end
		local ok, term = pcall(Snacks.terminal.open, { "true" }, { win = opts.terminal.snacks_win_opts })
		vim.notify = notify
		assert(ok, term)
		vim.fn.jobwait({ vim.b[term.buf].terminal_job_id }, 2000)
		term:close()
		assert(#warnings == 0, table.concat(warnings, "; "))
	end)

	check("Claude float reopens in the current tab without backdrop", function()
		load("claudecode.nvim")
		local opts = require("lazy.core.plugin").values(lazy_plugin("claudecode.nvim"), "opts", false)
		assert(opts.terminal.snacks_win_opts.backdrop == false, "Claude float must not dim the background")
		local terminal = require("claudecode.terminal")
		terminal.setup(opts.terminal, "sh")
		local first_tab = api.nvim_get_current_tabpage()
		local ok, err = xpcall(function()
			terminal.simple_toggle()
			local buf = assert(terminal.get_active_terminal_bufnr(), "Claude terminal did not open")
			terminal.simple_toggle()
			vim.cmd("tabnew")
			local second_tab = api.nvim_get_current_tabpage()
			terminal.simple_toggle()
			assert(api.nvim_get_current_tabpage() == second_tab, "toggling Claude switched tabs")
			local wins = vim.tbl_filter(function(win)
				return not api.nvim_win_get_config(win).hide
			end, vim.fn.win_findbuf(buf))
			assert(#wins == 1 and api.nvim_win_get_tabpage(wins[1]) == second_tab, "Claude float opened in another tab")
			assert(terminal.get_active_terminal_bufnr() == buf, "Claude terminal restarted")
		end, debug.traceback)
		local buf = terminal.get_active_terminal_bufnr()
		api.nvim_set_current_tabpage(first_tab)
		vim.cmd("silent! tabonly!")
		if buf then
			local notify = vim.notify
			vim.notify = function() end
			pcall(vim.fn.jobstop, vim.b[buf].terminal_job_id)
			vim.fn.jobwait({ vim.b[buf].terminal_job_id }, 2000)
			vim.wait(100)
			vim.notify = notify
			pcall(api.nvim_buf_delete, buf, { force = true })
		end
		terminal.setup(opts.terminal, opts.terminal_cmd)
		assert(ok, err)
	end)

	check("terminal <C-r> is mapped globally", function()
		-- which-key's per-buffer trigger can be missing; then <C-r> reached opencode (rename session).
		local map = vim.fn.maparg("<C-r>", "t", false, true)
		assert(map.buffer == 0 and map.callback, "terminal <C-r> must be a real global mapping")
	end)

	check("q: command-line window is disabled", function()
		-- A `q:` <Nop> map is not enough: after 'timeoutlen' plain q still opens it.
		local map = vim.fn.maparg("q", "n", false, true)
		assert(map.expr == 1 and map.callback, "q must read its argument without a mapping timeout")
		vim.api.nvim_feedkeys(":", "n", false)
		assert(map.callback() == "", "q: must do nothing")
		vim.api.nvim_feedkeys("a", "n", false)
		assert(map.callback() == "qa", "q must still record macros")
	end)

	check("Overseer colours task output", function()
		load("overseer.nvim")
		local components = require("overseer.component")
		for _, name in ipairs({ "force_color", "strip_ansi_lines", "ansi_colorize" }) do
			assert(components.get(name), "component " .. name .. " missing")
		end
		local task = require("overseer").new_task({ cmd = { "printf", "\\033[1;31mred\\033[0m\\033[K\\n" } })
		task:start()
		vim.wait(5000, function()
			return task:is_complete()
		end)
		local line = api.nvim_buf_get_lines(task:get_bufnr(), 0, 1, false)[1]
		assert(task.env and task.env.FORCE_COLOR == "1", "force_color not applied")
		assert(line == "\27[1;31mred\27[0m", "unexpected output line: " .. vim.inspect(line))
		task:dispose(true)
	end)

	check("Telescope editable pickers open", function()
		load("telescope.nvim")
		require("telescope").extensions.editable.find_files()
		vim.wait(500)
		local open = vim.bo.filetype == "TelescopePrompt"
		close_telescope()
		assert(open, "find_files prompt did not open")
	end)

	check("visual search mappings prefill the prompt", function()
		local function prompt_for(lhs, keys)
			vim.cmd("enew!")
			api.nvim_buf_set_lines(0, 0, -1, false, { "\tfoo(a[0]).bar", "second" })
			vim.cmd("normal! gg" .. keys)
			vim.fn.maparg("<leader>" .. lhs, "x", false, true).callback()
			vim.wait(500)
			local prompt = require("telescope.actions.state").get_current_line()
			close_telescope()
			return prompt
		end
		load("telescope.nvim")
		for _, lhs in ipairs({ "sf", "sF" }) do
			local got = prompt_for(lhs, "Vj")
			assert(got == "foo(a[0]).bar", lhs .. " prompt: " .. got)
		end
		local got = prompt_for("sg", "wve")
		assert(got == "foo", "sg prompt: " .. got)
		got = prompt_for("sg", "V")
		assert(got == "foo\\(a\\[0\\]\\)\\.bar", "sg must escape regex characters: " .. got)
	end)

	check("ast-grep parses .v files as systemverilog", function()
		if vim.fn.executable("ast-grep") == 0 then
			return "ast-grep not installed"
		end
		local dir = vim.fn.tempname()
		vim.fn.mkdir(dir, "p")
		vim.fn.writefile({ "module m; logic a; endmodule" }, dir .. "/t.v")
		local ast_grep = require("editable-telescope.ast_grep")
		local conf = require("plugins.telescope").opts.extensions.editable.ast_grep
		local cmd = ast_grep.with_pattern(ast_grep.build({ sgconfig = conf.sgconfig }), "logic $A;", { dir })
		local out = vim.system(cmd, { text = true }):wait()
		assert(out.stdout:find('"language":"systemverilog"', 1, true), "no match: " .. out.stderr)
	end)

	-- Regression: neo-tree's directory hijack cd's only from a debounced callback
	-- and :cd never updates $PWD, so Claude started in the launch directory.
	check("nvim <dir> enters <dir> on VimEnter and updates $PWD", function()
		local root = vim.uv.fs_realpath(vim.fs.dirname(vim.fn.tempname())) .. "/cwd-check-" .. vim.uv.getpid()
		vim.fn.mkdir(root .. "/launch/target", "p")
		local launch, target = root .. "/launch", root .. "/launch/target"
		local probe = [[lua vim.api.nvim_create_autocmd('VimEnter', { callback = function()
			local pwd = vim.fn.system({ 'sh', '-c', 'printf %s "$PWD"' })
			-- neo-tree has already swapped the directory buffer out of the window.
			io.stdout:write(vim.json.encode({ cwd = vim.fn.getcwd(), pwd = pwd, buf = vim.api.nvim_buf_get_name(1) }))
			vim.cmd('qa!')
		end })]]
		local out = vim.system({ vim.v.progpath, "--headless", "-u", vim.fn.stdpath("config") .. "/init.lua",
			"-c", probe, "target" }, { cwd = launch, env = { PWD = launch }, text = true }):wait(30000)
		local ok, got = pcall(vim.json.decode, out.stdout:match("{.*}") or "")
		assert(ok, "no probe output: " .. out.stdout .. out.stderr)
		assert(got.cwd == target, "cwd is " .. got.cwd)
		assert(got.pwd == target, "job $PWD is " .. got.pwd)
		assert(vim.fs.normalize(got.buf) == target, "argument buffer is " .. got.buf)
	end)

	check("search-replace opens", function()
		require("search_replace").open()
		vim.wait(500)
		local open = vim.bo.filetype == "TelescopePrompt"
		close_telescope()
		assert(open, "search-replace prompt did not open")
	end)

	check("debugger UI (dap-ui fork debug tab + dap-extra)", function()
		load("nvim-dap")
		local dapui = require("dapui")
		assert(dapui.debug_tab and dapui.restore_layout, "dap-ui lacks debug_tab (update the Foxinio fork)")
		assert(api.nvim_get_commands({}).DapClean, ":DapClean missing")
		assert(type(require("dap-extra").local_frame) == "function", "dap-extra lacks local_frame (update it)")
		local breakpoints = require("dap-extra").breakpoints
		assert(type(breakpoints.set_command) == "function", "dap-extra lacks command breakpoints (update it)")
		assert(type(breakpoints.chain) == "function", "dap-extra lacks breakpoint chains (update it)")
		local data_bps = require("dap-extra").data_breakpoints
		assert(type(data_bps) == "table" and type(data_bps.set) == "function"
			and type(data_bps.watch_write) == "function", "dap-extra lacks data breakpoints (update it)")
		for _, command in ipairs({ "DapWatchWrite", "DapWatchRead", "DapWatchAccess", "DapWatchList", "DapWatchClear" }) do
			assert(api.nvim_get_commands({})[command], ":" .. command .. " missing")
		end
		local buf = api.nvim_get_current_buf()
		local editing_tab = api.nvim_get_current_tabpage()
		dapui.open()
		vim.wait(300)
		local in_debug_tab = api.nvim_get_current_tabpage() == dapui.debug_tab.tabpage()
		local win = dapui.debug_tab.source_window()
		dapui.source_window.open(buf, 1, 1)
		local label = vim.wo[win].winbar
		dapui.close()
		api.nvim_set_current_tabpage(editing_tab)
		assert(in_debug_tab and editing_tab ~= dapui.debug_tab.tabpage(), "panes did not open in the debug tab")
		assert(label == "DAP Source", "source window label is " .. vim.inspect(label))
	end)

	check("treesitter textobjects mapped", function()
		vim.cmd("enew | setfiletype lua")
		vim.wait(200)
		if vim.fn.maparg("]m", "n") == "" then
			return "]m not mapped (known: textobjects 'main' ignores the master-style config)"
		end
	end)

	check("neo-tree navigation mappings", function()
		local spec = require("plugins.neo-tree")
		if not lazy_plugin("neo-tree.nvim") then
			load("nui.nvim")
			load("plenary.nvim")
			vim.opt.rtp:append(require("lazy.core.config").options.root .. "/neo-tree.nvim")
			require("neo-tree").setup(spec.opts)
		else
			load("neo-tree.nvim")
		end
		local root = vim.fn.tempname()
		vim.fn.mkdir(root .. "/parent/child", "p")
		vim.fn.writefile({}, root .. "/parent/file")
		local long_name = string.rep("long_name_", 12) .. "end"
		vim.fn.writefile({}, root .. "/" .. long_name)
		local cwd = vim.fn.getcwd()
		local ok, err = xpcall(function()
			require("neo-tree.command").execute({ source = "filesystem", dir = root })
			local state = require("neo-tree.sources.manager").get_state("filesystem")
			assert(state.search_limit == math.huge, "neo-tree filter results are limited to " .. tostring(state.search_limit))
			vim.fn.writefile({}, root .. "/parent/file.bak")
			for _, case in ipairs({
				{ "file$", 1 }, { "^file$", 1 }, { "file", 2 },
				{ "^file.*", 2 }, { "^file\\.bak$", 1 }, { "^missing$", 0 },
			}) do
				state.search_pattern = case[1]
				local args = state.find_args("find", root, "unused", { root, "-iname", "unused", "-print" })
				local result = vim.fn.systemlist(vim.list_extend({ state.find_command }, args))
				assert(vim.v.shell_error == 0 and #result == case[2], "regex filter failed: " .. case[1])
			end
			state.search_pattern = nil
			local original_width = state.window.width
			for _, width in ipairs({ 50, 70 }) do
				require("plugin-utils.neo-tree").resize(width)
				require("neo-tree.command").execute({ action = "toggle", source = "filesystem" })
				require("neo-tree.command").execute({ action = "toggle", source = "filesystem", dir = root })
				assert(vim.wait(2000, function()
					return api.nvim_win_is_valid(state.winid) and api.nvim_win_get_width(state.winid) == width
				end), "neo-tree lost preferred width after toggle: " .. width)
			end
			state.search_pattern = "^file$"
			vim.cmd("tabnew")
			require("neo-tree.command").execute({ source = "filesystem", dir = root })
			local tab_state = require("neo-tree.sources.manager").get_state("filesystem")
			state.search_pattern = nil
			local tab_width = vim.wait(2000, function()
				return tab_state.winid and api.nvim_win_is_valid(tab_state.winid) and api.nvim_win_get_width(tab_state.winid) == 70
			end)
			local tab_filter = tab_state.search_pattern
			local tab_searched = vim.wait(2000, function()
				return tab_state.tree and tab_state.tree:get_node(root .. "/parent/file") ~= nil
			end)
			vim.cmd("tabclose!")
			assert(tab_width, "neo-tree width did not carry over to a new tab")
			assert(tab_filter == "^file$", "neo-tree filter did not carry over to a new tab")
			assert(tab_searched, "inherited neo-tree filter did not search")
			require("plugin-utils.neo-tree").resize(original_width)
			assert(vim.wait(2000, function() return state.tree and state.tree:get_node(root .. "/parent") ~= nil end), "missing parent fixture")
			local long_line
			assert(vim.wait(2000, function()
				for _, line in ipairs(api.nvim_buf_get_lines(state.bufnr, 0, -1, false)) do
					if line:find("long_name_", 1, true) then
						long_line = line
						return true
					end
				end
			end), "long file name not rendered")
			assert(long_line:find(long_name, 1, true), "long file name truncated: " .. long_line)
			api.nvim_win_call(state.winid, function()
				vim.fn.search("long_name_")
				vim.cmd("normal! 0" .. "20zl")
				assert(vim.fn.winsaveview().leftcol > 0, "neo-tree cannot scroll horizontally")
			end)
			local mappings = state.window.mappings
			local keys = {}
			for lhs in pairs(mappings) do
				local key = vim.fn.keytrans(vim.keycode(lhs))
				assert(not keys[key], "case-variant neo-tree mappings for " .. key .. ": " .. lhs .. ", " .. tostring(keys[key]))
				keys[key] = lhs
			end
			assert(mappings["<cr>"] == "open_with_window_picker", "Enter must open with the window picker")
			assert(mappings["<space>"] == "none", "Space must remain unbound")
			assert(type(mappings["<Tab>"][1]) == "function" , "Tab must preview with the picker")
			assert(mappings["<bs>"] == "close_node", "Backspace must close nodes")
			assert(mappings["-"] == "navigate_up", "minus must navigate to parent directory")
			assert(mappings.f[1] == "filter_as_you_type" and mappings.f.config.keep_filter_on_submit, "f must retain live search")
			assert(mappings.F == "clear_filter", "F must clear search")
			assert(mappings["/"] == "none", "/ must use Neovim search")
			assert(mappings["."] == "set_root", ". must set cwd")
			assert(mappings["<C-x>"] == "split_with_window_picker", "filesystem defaults overrode Ctrl-X")
			assert(mappings.o[1] == "show_help" and mappings.o.config.prefix_key == "o" and mappings.o.nowait == false, "o must show the sorting menu and allow sorting shortcuts")
			for key, order in pairs({ c = "created", d = "diagnostics", g = "git_status", m = "modified", n = "name", s = "size", t = "type" }) do
				assert(mappings["o" .. key][1] == "order_by_" .. order, "missing sorting shortcut: o" .. key)
			end
			assert(mappings.D == "trash" and mappings.c == "copy_to_clipboard", "filesystem defaults overrode file actions")
			assert(mappings.y == "none" and mappings.s == "none" and mappings.S == "none", "unsupported actions must not run unrelated defaults")
			assert(mappings.H == "toggle_hidden", "H must toggle hidden files")
			assert(mappings.z == "close_all_nodes" and mappings.R == "refresh", "<any> actions must keep native keys")
			for _, map in ipairs(api.nvim_buf_get_keymap(state.bufnr, "n")) do
				assert(map.lhs ~= " ", "Space has a buffer mapping")
				assert(map.lhs ~= "/", "/ must not have a tree-local mapping")
			end
			local commands = require("neo-tree.sources.filesystem.commands")
			for key, mapping in pairs(mappings) do
				local command = type(mapping) == "table" and mapping[1] or mapping
				assert(command == "none" or type(command) == "function" or type(commands[command]) == "function", "unknown command on " .. key)
			end
			local renderer = require("neo-tree.ui.renderer")
			local parent = root .. "/parent"
			for _, target in ipairs({ parent, parent .. "/file", parent .. "/child" }) do
				renderer.focus_node(state, parent)
				if not state.tree:get_node(parent):is_expanded() then
					commands.toggle_node(state)
				end
				assert(vim.wait(2000, function() return state.tree:get_node(target) ~= nil end), "missing fixture node")
				renderer.focus_node(state, target)
				state.resolved_mappings["<bs>"].handler()
				assert(not state.tree:get_node(parent):is_expanded(), "Backspace did not fold directory for " .. target)
				assert(state.tree:get_node():get_id() == parent, "cursor did not move to folded directory")
			end
			local picker = require("window-picker")
			local pick_window = picker.pick_window
			local buffers = vim.tbl_map(api.nvim_win_get_buf, api.nvim_tabpage_list_wins(0))
			picker.pick_window = function() error("directory Tab must not open picker") end
			local expanded, expand_err = pcall(state.resolved_mappings["<Tab>"].handler)
			picker.pick_window = pick_window
			assert(expanded, expand_err)
			assert(state.tree:get_node(parent):is_expanded(), "Tab did not unfold directory")
			assert(vim.deep_equal(buffers, vim.tbl_map(api.nvim_win_get_buf, api.nvim_tabpage_list_wins(0))), "directory Tab replaced a buffer")
			commands.set_root(state)
			assert(vim.fn.getcwd() == parent, ". did not set cwd to the selected directory")
			assert(vim.wait(2000, function() return state.tree:get_node(parent .. "/file") ~= nil end), "missing file after root change")
			renderer.focus_node(state, parent .. "/file")
			commands.copy_to_clipboard(state)
			assert(state.clipboard[parent .. "/file"].action == "copy", "c did not queue a copy")
			commands.clear_clipboard(state)
			local tree_win = api.nvim_get_current_win()
			local picker = require("window-picker")
			local pick_window = picker.pick_window
			local calls = 0
			vim.cmd("wincmd p")
			vim.cmd("vsplit")
			local target = api.nvim_get_current_win()
			local original_buf = api.nvim_win_get_buf(target)
			api.nvim_set_current_win(tree_win)
			picker.pick_window = function()
				calls = calls + 1
				return target
			end
			local passed, failure = xpcall(function()
				state.resolved_mappings["<Tab>"].handler()
				assert(calls == 1, "Tab bypassed picker")
				assert(api.nvim_buf_get_name(api.nvim_win_get_buf(target)) == parent .. "/file", "preview ignored picked window")
				assert(api.nvim_get_current_win() == tree_win, "Tab preview stole focus")
				local first = api.nvim_win_get_buf(target)
				api.nvim_set_current_win(target)
				vim.cmd("split")
				local other = api.nvim_get_current_win()
				api.nvim_win_set_buf(other, original_buf)
				api.nvim_set_current_win(tree_win)
				calls = 0
				picker.pick_window = function() calls = calls + 1 return other end
				state.resolved_mappings["<Tab>"].handler()
				assert(api.nvim_win_get_buf(target) == first, "second Tab preview changed the earlier window")
				api.nvim_win_close(other, true)
				api.nvim_win_set_buf(target, original_buf)
				picker.pick_window = function() calls = calls + 1 return target end
				calls = 1
				for _, key in ipairs({ "<C-x>", "<C-v>" }) do
					state.resolved_mappings[key].handler()
					assert(api.nvim_buf_get_name(0) == parent .. "/file", "split did not open selected file")
					assert(api.nvim_get_current_win() ~= target, "split replaced picked window")
					vim.cmd("close")
					api.nvim_set_current_win(tree_win)
				end
				assert(calls == 3, "split mapping bypassed picker")
				picker.pick_window = function() return nil end
				state.resolved_mappings["<Tab>"].handler()
				assert(api.nvim_win_get_buf(target) == original_buf, "cancelled picker changed buffer")
			end, debug.traceback)
			picker.pick_window = pick_window
			commands.cancel(state)
			api.nvim_win_close(target, true)
			assert(passed, failure)
			state.resolved_mappings["-"].handler()
			assert(vim.wait(2000, function() return state.path == root end), "minus did not move tree root to parent")
		end, debug.traceback)
		require("neo-tree.command").execute({ action = "close", source = "filesystem" })
		vim.fn.chdir(cwd)
		-- Neovim removes tempname() fixtures on exit, after queued tree refreshes.
		assert(ok, err)
	end)

	if vim.g.file_explorer == "neo-tree" then
		check("neo-tree opens with window picker", function()
			assert(require("window-picker").pick_window, "window-picker has no pick_window")
			vim.cmd("Neotree show")
			vim.wait(500)
			local ok = false
			for _, win in ipairs(api.nvim_list_wins()) do
				ok = ok or vim.bo[api.nvim_win_get_buf(win)].filetype == "neo-tree"
			end
			vim.cmd("Neotree close")
			assert(ok, "no neo-tree window")
		end)
	end

	-- Every plugin loads without errors.
	local failed = {}
	for name, plugin in pairs(require("lazy.core.config").plugins) do
		if plugin._.installed and not plugin._.loaded then
			local loaded, load_err = pcall(load, name)
			if not loaded then
				failed[#failed + 1] = name .. " (" .. tostring(load_err):gsub("\n.*", "") .. ")"
			end
		end
	end
	vim.wait(1000)
	table.sort(failed)
	report(#failed == 0 and "PASS" or "FAIL", "every plugin loads", table.concat(failed, "; "))

	check("no deprecated API use", function()
		vim.cmd("silent checkhealth vim.deprecated")
		local found = {}
		for _, line in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do
			local what = line:match("WARNING (.-) is deprecated")
			if what then
				found[#found + 1] = what
			end
		end
		vim.cmd("silent! bwipeout!")
		if #found > 0 then
			return table.concat(found, "; ")
		end
	end)
end, debug.traceback)

if not ok then
	report("FAIL", "check script", tostring(err):gsub("\n.*", ""))
end
finish()
