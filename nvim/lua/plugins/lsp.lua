return {
  {
    "williamboman/mason.nvim",
    cmd = "Mason",
    keys = {
      { "<leader>cm", "<cmd>Mason<CR>", desc = "Менеджер LSP (Mason)" },
    },
    opts = {
      ui = {
        border = "rounded",
      },
    },
  },

  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      local capabilities = require("cmp_nvim_lsp").default_capabilities()

      -- Diagnostic display & rounded borders
      vim.diagnostic.config({
        virtual_text = {
          spacing = 2,
          prefix = "●",
        },
        float = {
          border = "rounded",
          source = "if_many",
        },
        severity_sort = true,
      })

      -- Global LSP capabilities for Neovim 0.11+ native vim.lsp.config
      vim.lsp.config("*", {
        capabilities = capabilities,
      })

      -- Keymaps attached when an LSP connects to a buffer
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
        callback = function(ev)
          local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = desc })
          end

          map("n", "K", function()
            vim.lsp.buf.hover({ border = "rounded" })
          end, "Документация / подсказка (Hover)")
          map("n", "gd", vim.lsp.buf.definition, "Перейти к определению")
          map("n", "gD", vim.lsp.buf.declaration, "Перейти к объявлению")
          map("n", "gr", vim.lsp.buf.references, "Все использования (references)")
          map("n", "gi", vim.lsp.buf.implementation, "Перейти к реализации")
          map("n", "<leader>ca", vim.lsp.buf.code_action, "Действия с кодом (Code Action)")
          map("n", "<leader>cr", vim.lsp.buf.rename, "Переименовать символ")
          map("n", "<leader>cd", vim.diagnostic.open_float, "Показать ошибку строки")
          map("n", "[d", function()
            vim.diagnostic.jump({ count = -1, float = true })
          end, "Предыдущая ошибка")
          map("n", "]d", function()
            vim.diagnostic.jump({ count = 1, float = true })
          end, "Следующая ошибка")
        end,
      })

      -- Enable LSP servers already installed in the system if present
      local system_servers = {
        clangd = "clangd",
        rust_analyzer = "rust-analyzer",
        pyright = "pyright",
        lua_ls = "lua-language-server",
        gopls = "gopls",
      }
      for server, bin in pairs(system_servers) do
        if vim.fn.executable(bin) == 1 then
          local ready = true
          if bin == "rust-analyzer" then
            vim.fn.system({ bin, "--version" })
            ready = (vim.v.shell_error == 0)
          end
          if ready then
            vim.lsp.enable(server)
          end
        end
      end

      -- Also integrate mason-lspconfig for any servers installed via :Mason
      require("mason-lspconfig").setup({
        automatic_enable = true,
      })
    end,
  },
}
