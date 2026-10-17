local M = {}

--- path から上へ辿り、最も近い TypeScript が tsgo なら実行ファイルを返す。
--- TypeScript 7 は tsgo を node_modules/.bin/tsc という名前で入れる。
---@param path string
---@return string?
function M.find(path)
	for dir in vim.fs.parents(path) do
		local tsgo = dir .. "/node_modules/.bin/tsgo"
		if vim.fn.executable(tsgo) == 1 then
			return tsgo
		end
		local pkg = dir .. "/node_modules/typescript/package.json"
		if vim.fn.filereadable(pkg) == 1 then
			local version = vim.json.decode(table.concat(vim.fn.readfile(pkg), "\n")).version
			if tonumber(version:match("^(%d+)")) >= 7 then
				return dir .. "/node_modules/.bin/tsc"
			end
			return nil
		end
	end
	return nil
end

return M
