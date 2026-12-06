return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
    keys = {
      {
        "<leader>e",
        "<cmd>Neotree float toggle reveal<CR>",
        desc = "Древо файлов (поверх)",
      },
      {
        "<C-n>",
        "<cmd>Neotree float toggle reveal<CR>",
        desc = "Древо файлов (поверх)",
      },
      {
        "<leader>be",
        "<cmd>Neotree float buffers toggle<CR>",
        desc = "Древо буферов (поверх)",
      },
      {
        "<leader>ge",
        "<cmd>Neotree float git_status toggle<CR>",
        desc = "Git-файлы (поверх)",
      },
    },
    opts = {
      close_if_last_window = true,
      popup_border_style = "rounded",
      enable_git_status = true,
      enable_diagnostics = true,
      window = {
        position = "float",
        popup = {
          size = {
            height = "80%",
            width = "55%",
          },
          position = "50%",
          border = {
            style = "rounded",
            text = {
              top = " Древо файлов ",
              top_align = "center",
            },
          },
        },
        mappings = {
          ["<space>"] = "none",
          ["<Esc>"] = "close_window",
          ["q"] = "close_window",
          ["l"] = "open",
          ["h"] = "close_node",
          ["<CR>"] = "open",
          ["s"] = "open_vsplit",
          ["S"] = "open_split",
        },
      },
      filesystem = {
        follow_current_file = {
          enabled = true,
        },
        hijack_netrw_behavior = "open_current",
        use_libuv_file_watcher = true,
        filtered_items = {
          visible = false,
          hide_dotfiles = false,
          hide_gitignored = true,
        },
      },
    },
  },

  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
    },
    cmd = "Telescope",
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Найти файл" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Поиск текста в проекте" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Список буферов" },
      { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Справка Neovim" },
      { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "Недавние файлы" },
    },
    opts = {
      defaults = {
        layout_strategy = "horizontal",
        layout_config = {
          prompt_position = "top",
          width = 0.85,
          height = 0.80,
        },
        sorting_strategy = "ascending",
        border = true,
      },
    },
  },
}
