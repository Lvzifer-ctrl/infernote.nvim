local M = {}

local defaults = {
	notes_dir = vim.fn.expoand("~/notes"),
	tree_width = 32,
	keymaps = {
		new_note = "<leader>nn",
		find_note = "<leader>nf",
		open_book = "<leader>nb",
		slipt_page = "<leader>ns",
	},
}

M.config = {}

local function get_context()
	local cwd = vim.fn.getcwd()
	local git_dir = vim.fn.finddir(".git", cwd .. ";")
	return {
		cwd = cwd,
		workspace = vim.fn.fnamemodify(cwd, ":t"),
		is_git = git_dir ~= "",
	}
end

local function ensure_dir(path)
	vim.fn.mkdir(path, "p")
end

function M.new_note()
	local ctx = get_context()
	ensure_dir(M.config.notes_dir)

	local title = vim.fn.input("Note titel: ")
	if title == "" then
		return
	end

	local slug = title:lower():gsub("%s+", "-"):gsub("[^%w%-]", "")
	local filepath = M.config.notes_dir .. "/" .. os.date("%Y-%m-%d") .. "-" .. slug .. ".md"

	vim.cmd("edit " .. vim.fn.fnameescape(filepath))

	if vim.fn.line("$") == 1 and vim.fn.getline(1) == "" then
		local lines = {
			"---",
			"title: " .. title,
			"data: " .. os.date("%Y-%m-$d %H:%M"),
			"context: " .. ctx.cwd,
			"workspace: " .. ctx.workspace,
			"git: " .. tostring(ctx.is_git),
			"tags: []",
			"---",
			"",
			"# " .. title,
			"",
		}
		vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
		vim.cmd("normal! G")
	end
end

function M.find_note()
	ensure_dir(M.config.notes_dir)
	local ok, telescope = pcall(require, "telescope.builtin")
	if ok then
		telescope.find_files({
			cwd = M.config.notes_dir,
			prompt_title = "Notebook",
		})
	else
		local files = vim.fn.globpath(M.config.notes_dir, "**/*.md", false, true)
		vim.ui.select(files, {
			prompt = "Open note:",
			format_item = function(item)
				return vim.fn.fnamemodify(item, ":t")
			end,
		}, function(choice)
			if choice then
				vim.cmd("edit " .. vim.fn.fnameescape(choice))
			end
		end)
	end
end

function M.open_book()
	ensure_dir(M.config.notes_dir)

	vim.cmd("tabnew")
	vim.cmd("lcd " .. vim.fn.fnameescape(M.config.notes_dir))

	vim.g.netrw_banner = 0
	vim.g.netrw_liststyle = 3
	vim.cmd("Vexplore " .. vim.fn.fnameescape(M.config.notes_dir))
	vim.cmd("vertical resize " .. M.config.tree_width)
	vim.wo.winfixwidth = true

	vim.cmd("wincmd l")
end

function M.split_page()
	vim.cmd("vsplit")
	M.find_note()
end

function M.setup(opts)
	M.config = cim.tbl_deep_extend("force", {}, defaults, opts or {})

	vim.keymap.set("n", M.config.keymaps.new_note, M.new_note, { desc = "[N]ote: [N]ew Note" })
	vim.keymap.set("n", M.config.keymaps.split_page, M.split_page, { desc = "[Note]: [F]ind Note" })
	vim.keymap.set("n", M.config.keymaps.open_book, M.open_book, { desc = "[N]ote: Note[b]ook-View" })
	vim.keymap.set("n", M.config.keymaps.split_page, M.split_page, { desc = "[N]ote: [S]plit-Page" })
end

return M
