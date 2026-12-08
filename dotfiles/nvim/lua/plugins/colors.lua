-- Colorscheme tweaks. Active scheme driven by ~/.current-theme via init.lua.
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "mocha",
      transparent_background = true,
      show_end_of_buffer = false,
      term_colors = true,
      no_italic = false,
      styles = {
        comments     = { "italic" },
        conditionals = { "italic" },
        keywords     = { "italic" },
        functions    = { "bold" },
        types        = { "bold" },
        operators    = {},
        booleans     = { "italic", "bold" },
        numbers      = {},
        strings      = {},
        properties   = {},
      },
      custom_highlights = function(c)
        return {
          ["@punctuation.bracket"]    = { fg = c.overlay2 },
          ["@punctuation.delimiter"]  = { fg = c.overlay2 },
          ["@punctuation.special"]    = { fg = c.sky },
          ["@variable.member"]        = { fg = c.lavender },
          ["@property"]               = { fg = c.lavender },
          ["@field"]                  = { fg = c.lavender },
          ["@variable.parameter"]     = { fg = c.flamingo, italic = true },
          ["@parameter"]              = { fg = c.flamingo, italic = true },
          ["@function.builtin"]       = { fg = c.sky, bold = true },
          ["@variable.builtin"]       = { fg = c.red, italic = true },
          ["@constant.builtin"]       = { fg = c.peach, bold = true },
          ["@number"]                 = { fg = c.peach },
          ["@boolean"]                = { fg = c.peach, italic = true, bold = true },
          ["@operator"]               = { fg = c.sky },
          ["@type"]                   = { fg = c.yellow, bold = true },
          ["@type.builtin"]           = { fg = c.yellow, italic = true },
          ["@keyword.import"]         = { fg = c.pink, italic = true },
          ["@keyword.return"]         = { fg = c.pink, bold = true, italic = true },
          ["@attribute"]              = { fg = c.yellow, italic = true },
          ["@tag"]                    = { fg = c.blue },
          ["@tag.attribute"]          = { fg = c.mauve, italic = true },
        }
      end,
      integrations = {
        cmp = false,
        gitsigns = true,
        treesitter = true,
        telescope = { enabled = true },
        mini = { enabled = true },
        neotree = true,
        noice = true,
        notify = true,
        which_key = true,
        mason = false,
        flash = true,
        snacks = { enabled = true },
        illuminate = { enabled = true },
        indent_blankline = { enabled = true, scope_color = "lavender" },
        native_lsp = {
          enabled = true,
          underlines = {
            errors = { "undercurl" },
            hints = { "undercurl" },
            warnings = { "undercurl" },
            information = { "undercurl" },
          },
          inlay_hints = { background = false },
        },
        semantic_tokens = true,
        render_markdown = true,
      },
    },
  },

  {
    "folke/tokyonight.nvim",
    opts = {
      style = "moon",
      transparent = true,
      terminal_colors = true,
      styles = {
        comments = { italic = true },
        keywords = { italic = false },
        sidebars = "transparent",
        floats = "transparent",
      },
      dim_inactive = false,
      lualine_bold = true,
      on_highlights = function(hl, c)
        hl.FloatBorder = { fg = c.blue1, bg = "NONE" }
        hl.NormalFloat = { bg = "NONE" }
        hl.WinSeparator = { fg = c.fg_gutter, bg = "NONE" }
        hl.LineNr = { fg = c.fg_gutter, bg = "NONE" }
        hl.CursorLineNr = { fg = c.orange, bold = true }
      end,
    },
  },
}
