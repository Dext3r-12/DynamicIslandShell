local map = vim.keymap.set

-- Clear search highlight on Esc
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Убрать подсветку поиска" })

-- Save & Quit helpers
map("n", "<C-s>", "<cmd>w<CR>", { desc = "Сохранить файл" })
map("i", "<C-s>", "<Esc><cmd>w<CR>a", { desc = "Сохранить файл" })
map("n", "<leader>w", "<cmd>w<CR>", { desc = "Сохранить файл" })
map("n", "<leader>q", "<cmd>q<CR>", { desc = "Закрыть окно" })

-- Better window navigation
map("n", "<C-h>", "<C-w>h", { desc = "Окно влево" })
map("n", "<C-j>", "<C-w>j", { desc = "Окно вниз" })
map("n", "<C-k>", "<C-w>k", { desc = "Окно вверх" })
map("n", "<C-l>", "<C-w>l", { desc = "Окно вправо" })

-- Buffers
map("n", "<S-l>", "<cmd>bnext<CR>", { desc = "Следующий буфер" })
map("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "Предыдущий буфер" })
map("n", "<leader>bd", "<cmd>bdelete<CR>", { desc = "Закрыть буфер" })

-- Stay in visual mode when indenting
map("v", "<", "<gv", { desc = "Уменьшить отступ" })
map("v", ">", ">gv", { desc = "Увеличить отступ" })

-- Move lines up/down in visual mode
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Сдвинуть строки вниз" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Сдвинуть строки вверх" })
