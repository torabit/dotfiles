require("copilot").setup({
	copilot_node_command = { "mise", "x", "node@lts", "--", "node" },
	suggestion = {
		enabled = false, -- 一時的に無効化
		auto_trigger = true,
		keymap = {
			accept = "<Tab>",
			accept_word = "<C-Right>",
			accept_line = "<C-End>",
			next = "<M-]>",
			prev = "<M-[>",
			dismiss = "<C-]>",
		},
	},
	panel = { enabled = false },
	filetypes = {
		markdown = true,
		yaml = true,
	},
})
