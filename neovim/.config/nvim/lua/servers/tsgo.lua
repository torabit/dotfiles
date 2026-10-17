-- TypeScript 7 は tsgo を node_modules/.bin/tsc という名前で入れる
vim.lsp.config("tsgo", {
	cmd = function(dispatchers, config)
		local root = (config or {}).root_dir
		local cmd = "tsgo"
		for _, name in ipairs({ "tsgo", "tsc" }) do
			local bin = root and (root .. "/node_modules/.bin/" .. name)
			if bin and vim.fn.executable(bin) == 1 then
				cmd = bin
				break
			end
		end
		return vim.lsp.rpc.start({ cmd, "--lsp", "--stdio" }, dispatchers)
	end,
})
