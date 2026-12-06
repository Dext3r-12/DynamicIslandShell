local M = {}

local state_file = vim.fn.expand("~/.config/quickshell/current_theme")

-- Accent & border colors synced with ~/.config/quickshell/services/Colors.qml
local palettes = {
  catppuccin = {
    scheme = "catppuccin-mocha",
    bg = "dark",
    border = "#89b4fa",
    tree_border = "#94e2d5",
  },
  latte = {
    scheme = "catppuccin-latte",
    bg = "light",
    border = "#1e66f5",
    tree_border = "#179299",
  },
  gruvbox = {
    scheme = "gruvbox",
    bg = "dark",
    border = "#d5c4a1",
    tree_border = "#8ec07c",
  },
  rosepine = {
    scheme = "rose-pine",
    bg = "dark",
    border = "#ebbcba",
    tree_border = "#9ccfd8",
  },
  cherryblossom = {
    scheme = "rose-pine",
    bg = "dark",
    border = "#ff8cba",
    tree_border = "#98d1d0",
    custom = {
      Normal = { fg = "#fff4f8" },
      Comment = { fg = "#bdaec0", italic = true },
      String = { fg = "#a2c49b" },
      Function = { fg = "#91b4d5" },
      Keyword = { fg = "#ff8cba" },
      Statement = { fg = "#e86a84" },
      Type = { fg = "#f5c386" },
      Constant = { fg = "#d4a5d9" },
      Special = { fg = "#98d1d0" },
      Directory = { fg = "#91b4d5" },
      NeoTreeDirectoryName = { fg = "#91b4d5" },
      NeoTreeDirectoryIcon = { fg = "#ff8cba" },
      NeoTreeRootName = { fg = "#ff8cba", bold = true },
      Title = { fg = "#ff8cba", bold = true },
      DiagnosticError = { fg = "#e86a84" },
      DiagnosticWarn = { fg = "#f5c386" },
      DiagnosticInfo = { fg = "#91b4d5" },
      DiagnosticHint = { fg = "#98d1d0" },
    },
  },
  tokyonight = {
    scheme = "tokyonight-night",
    bg = "dark",
    border = "#7aa2f7",
    tree_border = "#7dcfff",
  },
  nord = {
    scheme = "nord",
    bg = "dark",
    border = "#88c0d0",
    tree_border = "#8fbcbb",
  },
}

local aliases = {
  catppuccin = "catppuccin",
  mocha = "catppuccin",
  ["catppuccin-mocha"] = "catppuccin",
  latte = "latte",
  ["catppuccin-latte"] = "latte",
  gruvbox = "gruvbox",
  rosepine = "rosepine",
  ["rose-pine"] = "rosepine",
  cherryblossom = "cherryblossom",
  ["cherry-blossom"] = "cherryblossom",
  tokyonight = "tokyonight",
  ["tokyo-night"] = "tokyonight",
  nord = "nord",
  wallpaper = "catppuccin",
}

function M.read_theme()
  local ok, lines = pcall(vim.fn.readfile, state_file)
  if ok and lines and #lines > 0 then
    local raw = vim.trim(lines[1]):lower()
    if aliases[raw] then
      return aliases[raw]
    end
  end
  return "catppuccin"
end

function M.apply_transparency(palette)
  local transparent_groups = {
    "Normal",
    "NormalNC",
    "NormalFloat",
    "FloatBorder",
    "FloatTitle",
    "SignColumn",
    "FoldColumn",
    "EndOfBuffer",
    "NeoTreeNormal",
    "NeoTreeNormalNC",
    "NeoTreeFloatNormal",
    "NeoTreeFloatBorder",
    "NeoTreeFloatTitle",
    "NeoTreeEndOfBuffer",
    "TelescopeNormal",
    "TelescopeBorder",
    "TelescopePromptNormal",
    "TelescopePromptBorder",
    "TelescopeResultsNormal",
    "TelescopeResultsBorder",
    "TelescopePreviewNormal",
    "TelescopePreviewBorder",
    "WhichKeyNormal",
    "WhichKeyBorder",
    "WhichKeyFloat",
  }

  for _, group in ipairs(transparent_groups) do
    local ok, current = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    local spec = ok and type(current) == "table" and current or {}
    spec.bg = nil
    spec.ctermbg = nil
    vim.api.nvim_set_hl(0, group, spec)
  end

  vim.api.nvim_set_hl(0, "FloatBorder", { fg = palette.border, bg = "NONE" })
  vim.api.nvim_set_hl(0, "FloatTitle", { fg = palette.border, bg = "NONE", bold = true })
  vim.api.nvim_set_hl(0, "NeoTreeFloatBorder", { fg = palette.tree_border, bg = "NONE" })
  vim.api.nvim_set_hl(0, "NeoTreeFloatTitle", { fg = palette.tree_border, bg = "NONE", bold = true })
  vim.api.nvim_set_hl(0, "TelescopeBorder", { fg = palette.border, bg = "NONE" })
  vim.api.nvim_set_hl(0, "TelescopePromptBorder", { fg = palette.tree_border, bg = "NONE" })
  vim.api.nvim_set_hl(0, "WhichKeyBorder", { fg = palette.border, bg = "NONE" })

  if palette.custom then
    for group, opts in pairs(palette.custom) do
      local spec = vim.tbl_extend("force", opts, { bg = "NONE" })
      vim.api.nvim_set_hl(0, group, spec)
    end
  end
end

local last_theme = nil

function M.apply(force)
  local key = M.read_theme()
  if not force and key == last_theme then
    return
  end
  last_theme = key

  local palette = palettes[key] or palettes.catppuccin
  vim.o.background = palette.bg

  local ok = pcall(vim.cmd.colorscheme, palette.scheme)
  if ok then
    M.apply_transparency(palette)
  end

  local ok_lualine, lualine = pcall(require, "lualine")
  if ok_lualine then
    lualine.setup({
      options = {
        theme = "auto",
        globalstatus = true,
        component_separators = { left = "|", right = "|" },
        section_separators = { left = "", right = "" },
      },
    })
  end
end

function M.setup()
  M.apply(true)

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserThemeTransparency", { clear = true }),
    callback = function()
      local key = M.read_theme()
      M.apply_transparency(palettes[key] or palettes.catppuccin)
    end,
  })

  vim.api.nvim_create_autocmd("FocusGained", {
    group = vim.api.nvim_create_augroup("UserThemeReload", { clear = true }),
    callback = function()
      M.apply(false)
    end,
  })

  -- Watch ~/.config/quickshell/current_theme for live updates from set-theme.fish
  local uv = vim.uv or vim.loop
  local state_dir = vim.fn.fnamemodify(state_file, ":h")
  if uv and vim.fn.isdirectory(state_dir) == 1 then
    local handle = uv.new_fs_event()
    if handle then
      handle:start(state_dir, {}, function(err, filename)
        if not err and (filename == "current_theme" or filename == nil) then
          vim.schedule(function()
            M.apply(false)
          end)
        end
      end)
    end
  end
end

return M
