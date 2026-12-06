return {
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      local ok, configs = pcall(require, "nvim-treesitter.configs")
      if ok then
        configs.setup({
          ensure_installed = { "lua", "vim", "vimdoc", "c", "cpp", "rust", "python", "bash", "json", "markdown" },
          auto_install = false,
          highlight = { enable = true },
          indent = { enable = true },
        })
      else
        -- Neovim 0.12 / nvim-treesitter main branch API fallback
        require("nvim-treesitter").setup({})
        vim.api.nvim_create_autocmd("FileType", {
          callback = function()
            pcall(vim.treesitter.start)
          end,
        })
      end
    end,
  },
}
