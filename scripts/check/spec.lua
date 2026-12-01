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
		report("FAIL", "startup notification", msg:gsub("\n", " "):sub(1, 200))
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

	check("overseer stays lazy at startup", function()
		assert(not lazy_plugin("overseer.nvim")._.loaded, "overseer.nvim was loaded during startup")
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

	check(":Float opens a float", function()
		assert(api.nvim_get_commands({}).Float, ":Float missing")
		vim.cmd("Float echo 'plugin check'")
		local floating = api.nvim_win_get_config(0).relative ~= ""
		vim.cmd("silent! only")
		assert(floating, "no float opened")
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
		local cwd = vim.fn.getcwd()
		local ok, err = xpcall(function()
			require("neo-tree.command").execute({ source = "filesystem", dir = root })
			local state = require("neo-tree.sources.manager").get_state("filesystem")
			assert(vim.wait(2000, function() return state.tree and state.tree:get_node(root .. "/parent") ~= nil end), "missing parent fixture")
			local mappings = state.window.mappings
			assert(mappings["<space>"] == "none", "Space must remain unbound")
			assert(type(mappings["<Tab>"][1]) == "function" and mappings["<Tab>"].config.use_float == false, "Tab must preview with the picker")
			assert(mappings["<bs>"] == "close_node", "Backspace must close nodes")
			assert(mappings["-"] == "navigate_up", "minus must navigate to parent directory")
			assert(mappings.f[1] == "filter_as_you_type" and mappings.f.config.keep_filter_on_submit, "f must retain live search")
			assert(mappings.F == "clear_filter", "F must clear search")
			assert(mappings["/"] == "none", "/ must use Neovim search")
			assert(mappings["."] == "set_root", ". must set cwd")
			assert(mappings["<C-x>"] == "split_with_window_picker", "filesystem defaults overrode Ctrl-X")
			assert(mappings.o == "open_with_window_picker" and mappings.oc == "none", "o must open without order-key conflicts")
			assert(mappings.D == "trash" and mappings.c == "copy_to_clipboard", "filesystem defaults overrode file actions")
			assert(mappings.y == "none" and mappings.s == "none" and mappings.S == "none" and mappings.H == "none", "unsupported actions must not run unrelated defaults")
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
				commands.cancel(state)
				assert(api.nvim_win_get_buf(target) == original_buf, "cancel did not restore preview")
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
