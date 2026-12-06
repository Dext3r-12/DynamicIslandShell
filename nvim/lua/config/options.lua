local opt = vim.opt

-- Line numbers & UI (preserving preferences from .vimrc)
opt.number = true
opt.relativenumber = false
opt.cursorline = true
opt.signcolumn = "yes"
opt.termguicolors = true
opt.wrap = false
opt.scrolloff = 6
opt.sidescrolloff = 8
opt.showmode = false -- shown in lualine

-- Indentation (preserving .vimrc: tabstop=4, shiftwidth=4, autoindent)
opt.autoindent = true
opt.smartindent = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.expandtab = true

-- System clipboard
opt.clipboard = "unnamedplus"

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true

-- Responsiveness & popup completion behavior
opt.updatetime = 250
opt.timeoutlen = 300 -- fast which-key popup
opt.completeopt = { "menu", "menuone", "noselect" }
opt.pumheight = 12

-- Splits & files
opt.splitright = true
opt.splitbelow = true
opt.undofile = true
opt.swapfile = true
opt.mouse = "a"
