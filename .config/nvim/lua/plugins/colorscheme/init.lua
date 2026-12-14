return {
	{
		"folke/styler.nvim",
		-- dependencies = "ellisonleao/gruvbox",
		event = "VeryLazy",
		config = function()
			require("styler").setup({
				themes = {
					-- markdown = { colorscheme = "gruvbox" },
				},
			})
		end,
	},
	{
		-- "catppuccin/nvim",
		-- lazy = false,
		-- name = "catppuccin",
		-- priority = 1000,
		-- config = function()
		-- 	vim.cmd.colorscheme("catppuccin-mocha")
		-- end,
		-- require("catppuccin").setup({
		-- 	integrations = {
		-- 		aerial = true,
		-- 		blink_cmp = true,
		-- 		cmp = true,
		-- 		dap = true,
		-- 		dap_ui = true,
		-- 		diffview = true,
		-- 		flash = true,
		-- 		gitgraph = true,
		-- 		gitsigns = true,
		-- 		indent_blankline = {
		-- 			enabled = true,
		-- 			scope_color = "lavender", -- catppuccin color (eg. `lavender`) Default: text
		-- 			colored_indent_levels = false,
		-- 		},
		-- 		lsp_trouble = true,
		-- 		markdown = true,
		-- 		mason = true,
		-- 		mini = {
		-- 			enabled = true,
		-- 			indentscope_color = "",
		-- 		},
		-- 		neotest = true,
		-- 		noice = true,
		-- 		notifier = true,
		-- 		notify = true,
		-- 		nvim_surround = true,
		-- 		nvimtree = true,
		-- 		render_markdown = true,
		-- 		snacks = {
		-- 			enabled = true,
		-- 			-- indent_scope_color = "catppuccin-mocha", -- catppuccin color (eg. `lavender`) Default: text
		-- 		},
		-- 		telekasten = true,
		-- 		treesitter = true,
		-- 		treesitter_context = true,
		-- 		which_key = true,
		-- 		ufo = true,
		-- 	},
		-- }),
	},
	-- {
	-- 	"ellisonleao/gruvbox.nvim",
	-- 	lazy = false,
	-- 	priority = 1000,
	-- 	config = function()
	-- 		require("gruvbox").setup()
	-- 		vim.o.background = "dark" -- or "light" for light mode
	-- 		vim.cmd([[colorscheme gruvbox]])
	-- 	end,
	-- },
	{
		-- Installed but never activated. The lualine theme in
		-- plugins/extras/ui/statusline falls back to the "tokyonight" theme
		-- this plugin ships, so removing it would break that fallback.
		"folke/tokyonight.nvim",
	},
	{
		"alibi85/blade-runner.nvim",
		lazy = false,
		priority = 1000,
		-- No opts: every upstream default already suits this setup. Note that
		-- transparent must stay false, or the Ghostty bloom shader loses the
		-- #141A28 background it keys off.
		config = function()
			vim.cmd.colorscheme("blade-runner")
		end,
	},
}
