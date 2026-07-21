-- Colorscheme tweaks. The active scheme is driven by ~/.current-theme via
-- nvim.nix; here we just polish the three schemes nvim ever loads:
-- catppuccin (catppuccin/retro/grayscale/mono), tokyonight (overman/fight),
-- everforest (everforest — its core opts already live in nvim.nix).
return {
  {
    "catppuccin",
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
          -- Punctuation softer so structure recedes
          ["@punctuation.bracket"]    = { fg = c.overlay2 },
          ["@punctuation.delimiter"]  = { fg = c.overlay2 },
          ["@punctuation.special"]    = { fg = c.sky },
          -- Members/properties — lavender so they're visually distinct from vars
          ["@variable.member"]        = { fg = c.lavender },
          ["@property"]               = { fg = c.lavender },
          ["@field"]                  = { fg = c.lavender },
          -- Parameters — italic flamingo so they stand apart from locals
          ["@variable.parameter"]     = { fg = c.flamingo, italic = true },
          ["@parameter"]              = { fg = c.flamingo, italic = true },
          -- Built-in identifiers — sky, slightly bolder
          ["@function.builtin"]       = { fg = c.sky, bold = true },
          ["@variable.builtin"]       = { fg = c.red, italic = true },
          ["@constant.builtin"]       = { fg = c.peach, bold = true },
          -- Numbers + operators — peach for clean separation from strings
          ["@number"]                 = { fg = c.peach },
          ["@boolean"]                = { fg = c.peach, italic = true, bold = true },
          ["@operator"]               = { fg = c.sky },
          -- Types pop a bit more
          ["@type"]                   = { fg = c.yellow, bold = true },
          ["@type.builtin"]           = { fg = c.yellow, italic = true },
          -- Imports stand out
          ["@keyword.import"]         = { fg = c.pink, italic = true },
          ["@keyword.return"]         = { fg = c.pink, bold = true, italic = true },
          -- Tags / decorators / annotations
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
    "tokyonight.nvim",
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
        -- Soften pop-ups and float borders to blend with the transparent bg.
        hl.FloatBorder = { fg = c.blue1, bg = "NONE" }
        hl.NormalFloat = { bg = "NONE" }
        hl.WinSeparator = { fg = c.fg_gutter, bg = "NONE" }
        hl.LineNr = { fg = c.fg_gutter, bg = "NONE" }
        hl.CursorLineNr = { fg = c.orange, bold = true }
      end,
    },
  },
}
