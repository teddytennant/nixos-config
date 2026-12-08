-- Neovim config ported from nixos-config (LazyVim + theme-switch integration)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local theme_file = vim.fn.expand("~/.current-theme")
local function theme_to_colorscheme(name)
  if name == "everforest" then return "everforest" end
  if name == "boring" then return "tokyonight" end
  if name == "boring-light" then return "tokyonight-day" end
  if name == "geohot" then return "tokyonight-night" end
  if name == "overman" or name == "fight" then return "tokyonight" end
  return "catppuccin"
end
local function read_current_theme()
  local f = io.open(theme_file, "r")
  if not f then return nil end
  local name = (f:read("*l") or ""):gsub("%s+", "")
  f:close()
  return name ~= "" and name or nil
end
local startup_cs = theme_to_colorscheme(read_current_theme() or "boring")

require("lazy").setup({
  defaults = { lazy = true, version = false },
  install = { colorscheme = { startup_cs, "habamax" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip", "matchit", "matchparen", "netrwPlugin",
        "tarPlugin", "tohtml", "tutor", "zipPlugin",
      },
    },
  },
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins", opts = { colorscheme = startup_cs } },
    { import = "plugins" },

    {
      "sainnhe/everforest",
      lazy = false,
      priority = 1000,
      config = function()
        vim.g.everforest_background = "hard"
        vim.g.everforest_better_performance = 1
        vim.g.everforest_transparent_background = 1
      end,
    },

    {
      "nvim-treesitter/nvim-treesitter",
      opts = {
        ensure_installed = {
          "bash", "c", "cpp", "css", "go", "html", "javascript", "json",
          "lua", "markdown", "markdown_inline", "python", "rust", "toml",
          "tsx", "typescript", "vim", "vimdoc", "yaml",
        },
      },
    },

    -- Match nix: no cmp completion (Copilot instead)
    { "hrsh7th/nvim-cmp", enabled = false },
    { "saghen/blink.cmp", enabled = false },

    {
      "zbirenbaum/copilot.lua",
      cmd = "Copilot",
      event = "InsertEnter",
      config = function()
        require("copilot").setup({
          suggestion = {
            enabled = true,
            auto_trigger = true,
            keymap = {
              accept = "<Tab>",
              next = "<M-]>",
              prev = "<M-[>",
              dismiss = "<C-]>",
            },
          },
          panel = { enabled = false },
        })
      end,
    },

    {
      "stevearc/oil.nvim",
      lazy = false,
      keys = {
        { "-", "<cmd>Oil<cr>", desc = "Open parent directory (oil)" },
        { "<leader>o", "<cmd>Oil<cr>", desc = "Open oil file manager" },
      },
      opts = {
        default_file_explorer = true,
        columns = { "icon" },
        skip_confirm_for_simple_edits = false,
        delete_to_trash = true,
        view_options = { show_hidden = true },
        use_default_keymaps = true,
      },
    },
  },
})

-- System clipboard shortcuts
vim.keymap.set("v", "<C-c>", '"+y')
vim.keymap.set("v", "<C-x>", '"+d')
vim.keymap.set({ "n", "v" }, "<C-v>", '"+p')
vim.keymap.set("i", "<C-v>", "<C-r>+")
vim.keymap.set("c", "<C-v>", "<C-r>+")

-- Clean UI
vim.opt.laststatus = 3
vim.opt.cmdheight = 0
vim.opt.showmode = false
vim.opt.signcolumn = "yes"
vim.opt.winblend = 0
vim.opt.pumblend = 0

local set_transparency = function()
  for _, group in ipairs({
    "Normal", "NormalNC", "NormalFloat", "FloatBorder", "FloatTitle",
    "Pmenu", "SignColumn", "FoldColumn", "EndOfBuffer", "LineNr", "CursorLineNr",
    "VertSplit", "WinSeparator", "StatusLine", "StatusLineNC",
    "TabLine", "TabLineFill", "NeoTreeNormal", "NeoTreeNormalNC",
    "TelescopeNormal", "TelescopeBorder", "WhichKeyFloat",
    "NoiceCmdlinePopup", "NoiceCmdlinePopupBorder",
  }) do
    local existing = vim.api.nvim_get_hl(0, { name = group, link = false })
    existing.bg = "NONE"
    existing.ctermbg = "NONE"
    existing.default = nil
    pcall(vim.api.nvim_set_hl, 0, group, existing)
  end
end
set_transparency()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_transparency })

-- Live theme tracking
local plugin_for_cs = {
  catppuccin = "catppuccin",
  everforest = "everforest",
  tokyonight = "tokyonight.nvim",
  ["tokyonight-day"] = "tokyonight.nvim",
}
local function apply_current_theme()
  local name = read_current_theme()
  if not name then return end
  local cs = theme_to_colorscheme(name)
  local plugin = plugin_for_cs[cs]
  if plugin then pcall(function() require("lazy").load({ plugins = { plugin } }) end) end
  pcall(vim.cmd.colorscheme, cs)
end
local theme_watcher
local function arm_theme_watcher()
  if theme_watcher then theme_watcher:stop() end
  theme_watcher = vim.uv.new_fs_event()
  if not theme_watcher then return end
  if vim.fn.filereadable(theme_file) == 0 then vim.fn.writefile({ "boring" }, theme_file) end
  theme_watcher:start(theme_file, {}, vim.schedule_wrap(function(err)
    if not err then apply_current_theme(); arm_theme_watcher() end
  end))
end
arm_theme_watcher()
