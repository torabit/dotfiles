local tsgo = require("tsgo")
local default_root_dir = vim.lsp.config.tsgo.root_dir

-- tsgo が無いプロジェクトは plugins/typescript.lua の typescript-tools が受け持つ
vim.lsp.config("tsgo", {
	root_dir = function(bufnr, on_dir)
		if tsgo.find(vim.api.nvim_buf_get_name(bufnr)) then
			default_root_dir(bufnr, on_dir)
		end
	end,
	cmd = function(dispatchers, config)
		local bin = tsgo.find(config.root_dir .. "/package.json")
		return vim.lsp.rpc.start({ bin or "tsgo", "--lsp", "--stdio" }, dispatchers)
	end,
})
