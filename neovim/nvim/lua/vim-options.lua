local opt = vim.opt

opt.background = "dark"
opt.termguicolors = true

local ok, _ = pcall(vim.cmd, "colorscheme darcluar")
if not ok then
    vim.cmd("colorscheme default") -- if the above fails, then use default
end

-- Enable folder configs with `.nvim.lua`, it's good practice to set this to false in the custom file, so it stops searching for additional files
opt.exrc = true

opt.title = true
opt.titlelen = 0 -- do not shorten title
opt.titlestring = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
-- .. ' %{expand("%:.")}'

opt.number = true
opt.relativenumber = true

opt.wrap = false
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true
opt.smartindent = true
opt.cursorline = true

opt.swapfile = false
-- Make a backup before writing and leave it around after the file has been written
-- https://neovim.io/doc/user/options.html#'backup'
-- Disabled it, as it saves all files in the same folder, and they can collide
opt.backup = false
opt.backupdir = vim.fn.stdpath("state") .. "/backup"

-- persist undo history across sessions
opt.undofile = true
opt.undodir = vim.fn.stdpath("cache") .. "/undodir"

-- load built-in undotree viewer
vim.cmd.packadd("nvim.undotree")

opt.hlsearch = true
opt.incsearch = true
opt.ignorecase = true
opt.smartcase = true
-- Shows the preview of a command in a split window
opt.inccommand = "split"

-- opt.colorcolumn = "80"
opt.scrolloff = 8 -- usually I use 10, I'm trying with 8 to have more lines visible
opt.signcolumn = "yes"
-- opt.isfname:append("@-@")
opt.splitright = true
opt.splitbelow = true

opt.updatetime = 50

-- opt.scriptencoding = "utf-8"
opt.fileencoding = "utf-8"
opt.encoding = "utf-8"

opt.diffopt = "iwhite,iwhiteall,context:9999999,filler"
opt.foldenable = true
opt.foldmethod = "indent"
opt.foldlevel = 99
-- opt.fillchars = "diff: "
opt.fillchars = {
    foldopen = "",
    foldclose = "",
    -- fold = "⸱",
    fold = " ",
    foldsep = " ",
    -- diff = "╱",
    diff = " ",
    eob = " ",
}

opt.spell = false

opt.list = true
opt.listchars = {
    tab = "» ",
    trail = "·",
    -- space = ".",
    extends = "…",
    precedes = "…",
    nbsp = "␣",
    -- eol = "↲",
}

-- Allow to use grep and lgrep
opt.grepprg = "rg --vimgrep --no-heading --smart-case"

-- commented to show mode, as I removed it from the statusline
-- opt.showmode = false -- Dont show mode since we have a statusline

-- Fix markdown indentation settings
vim.g.markdown_recommended_style = 0

-- set interactive sheel for commands run with `:! ....` inside Neovim
-- DISABLED as it was extremely slow in SSH sessions, and I don't use :! that much
-- vim.opt.shellcmdflag = "-ic"

-- DISABLED: These settings conflict with EditorConfig's `insert_final_newline = true`.
-- Neovim's native EditorConfig support (since 0.9) runs AFTER init.lua and overrides these,
-- causing an oscillating fight where the final newline is added/removed intermittently on save.
-- Let EditorConfig be the single source of truth for EOF newline handling.
-- See: https://github.com/neovim/neovim/issues/21648
-- opt.fixendofline = false
-- opt.endofline = false
