local M = {}

-- Ask the OS for an unused local port.
M.free_port = function()
	local tcp = assert(vim.uv.new_tcp())
	assert(tcp:bind("127.0.0.1", 0))
	local port = assert(tcp:getsockname()).port
	tcp:close()
	return port
end

return M
