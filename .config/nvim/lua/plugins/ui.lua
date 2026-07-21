-- Clean UI: minimal lualine, slim bufferline, transparent neo-tree, quieter noice.
-- All plugin specs are `dev = true` because they live in the Nix lazy-plugins
-- linkfarm — never download from GitHub.
return {
  -- ── Statusline: transparent, monochrome, theme-adaptive ───────────
  {
    "lualine.nvim",
    dev = true,
    event = "VeryLazy",
    config = function()
      -- Sample current highlights to build a transparent, near-monochrome
      -- theme that adapts as theme-switch cycles colorschemes.
      local function transparent_theme()
        local function fg_of(group, fallback)
          local h = vim.api.nvim_get_hl(0, { name = group, link = false })
          if h.fg then return string.format("#%06x", h.fg) end
          return fallback
        end
        local fg     = fg_of("Normal",   "#cdd6f4")
        local muted  = fg_of("Comment",  "#6c7086")
        local accent = fg_of("Function", "#89b4fa")
        local row = {
          a = { fg = accent, bg = "NONE", gui = "bold" },
          b = { fg = fg,     bg = "NONE" },
          c = { fg = muted,  bg = "NONE" },
        }
        local inactive = {
          a = { fg = muted, bg = "NONE" },
          b = { fg = muted, bg = "NONE" },
          c = { fg = muted, bg = "NONE" },
        }
        return {
          normal   = row,
          insert   = row,
          visual   = row,
          replace  = row,
          command  = row,
          terminal = row,
          inactive = inactive,
        }
      end

      local function build_opts()
        return {
          options = {
            theme = transparent_theme(),
            globalstatus = true,
            component_separators = "",
            section_separators = "",
            icons_enabled = true,
            disabled_filetypes = {
              statusline = { "dashboard", "alpha", "snacks_dashboard", "starter" },
              winbar     = { "dashboard", "alpha", "snacks_dashboard", "neo-tree" },
            },
            refresh = { statusline = 1000 },
          },
          sections = {
            lualine_a = {
              { "mode", fmt = function(s) return s:lower() end, padding = { left = 1, right = 1 } },
            },
            lualine_b = {
              { "branch", icon = "", padding = { left = 1, right = 1 } },
            },
            lualine_c = {
              {
                "filename",
                path = 1,
                symbols = { modified = " ●", readonly = " ", unnamed = "[no name]", newfile = " " },
              },
              {
                "diagnostics",
                symbols = { error = " ", warn = " ", info = " ", hint = " " },
                colored = false,
              },
            },
            lualine_x = {
              { "filetype", icon_only = false, padding = { left = 1, right = 1 } },
            },
            lualine_y = {},
            lualine_z = {
              { "location", padding = { left = 1, right = 1 } },
            },
          },
          inactive_sections = {
            lualine_a = {},
            lualine_b = {},
            lualine_c = { { "filename", path = 1 } },
            lualine_x = { "location" },
            lualine_y = {},
            lualine_z = {},
          },
          extensions = { "neo-tree", "lazy", "trouble", "mason", "quickfix" },
        }
      end

      require("lualine").setup(build_opts())
      -- Re-sample on theme-switch so colors track the active colorscheme.
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function() require("lualine").setup(build_opts()) end,
      })
    end,
  },

  -- ── Bufferline (top tabs) — disabled, plain `nvim file` experience ──
  { "bufferline.nvim", enabled = false },

  -- ── File tree ──────────────────────────────────────────────────────
  {
    "neo-tree.nvim",
    dev = true,
    cmd = "Neotree",
    opts = {
      window = { width = 30 },
      filesystem = {
        bind_to_cwd = false,
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = {
          visible = false,
          hide_dotfiles = false,
          hide_gitignored = true,
        },
      },
      default_component_configs = {
        indent = {
          with_markers = false,
          with_expanders = true,
          expander_collapsed = "",
          expander_expanded = "",
        },
        icon = {
          folder_closed = "",
          folder_open = "",
          folder_empty = "",
          default = "",
        },
        modified = { symbol = "●" },
        git_status = {
          symbols = {
            added     = "",
            modified  = "",
            deleted   = "",
            renamed   = "",
            untracked = "",
            ignored   = "",
            unstaged  = "",
            staged    = "",
            conflict  = "",
          },
        },
      },
    },
  },

  -- ── Cmdline / messages ─────────────────────────────────────────────
  {
    "noice.nvim",
    dev = true,
    event = "VeryLazy",
    opts = {
      cmdline = {
        view = "cmdline_popup",
        format = {
          cmdline     = { icon = " " },
          search_down = { icon = " " },
          search_up   = { icon = " " },
          filter      = { icon = " " },
          lua         = { icon = " " },
          help        = { icon = "󰋗 " },
        },
      },
      lsp = {
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = false,
        },
        progress = { enabled = true, view = "mini" },
        signature = { enabled = true },
        hover = { enabled = true, silent = true },
      },
      messages = { view_search = false },
      presets = {
        bottom_search = false,
        command_palette = true,
        long_message_to_split = true,
        lsp_doc_border = true,
        inc_rename = true,
      },
      views = {
        cmdline_popup = {
          border = { style = "rounded" },
          win_options = { winhighlight = { Normal = "NormalFloat", FloatBorder = "FloatBorder" } },
        },
        popupmenu = {
          border = { style = "rounded" },
        },
        mini = {
          win_options = { winblend = 0 },
        },
      },
    },
  },

  -- ── Telescope: clean borders, no preview clutter on small windows ──
  {
    "telescope.nvim",
    dev = true,
    opts = {
      defaults = {
        prompt_prefix = "  ",
        selection_caret = " ",
        entry_prefix = "  ",
        sorting_strategy = "ascending",
        layout_strategy = "horizontal",
        layout_config = {
          horizontal = { prompt_position = "top", preview_width = 0.55 },
          width = 0.87,
          height = 0.80,
        },
        borderchars = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
        path_display = { "truncate" },
      },
    },
  },

  -- ── Notifications: minimal, top-right ──────────────────────────────
  {
    "nvim-notify",
    dev = true,
    opts = {
      stages = "static",
      timeout = 2500,
      top_down = false,
      render = "compact",
      max_width = 60,
      background_colour = "#000000",
    },
  },

  -- ── Indent guides: subtle, no scope underline noise ────────────────
  {
    "indent-blankline.nvim",
    dev = true,
    opts = {
      indent = { char = "│", tab_char = "│" },
      scope = { show_start = false, show_end = false },
      exclude = {
        filetypes = {
          "help", "alpha", "dashboard", "snacks_dashboard",
          "neo-tree", "Trouble", "trouble", "lazy", "mason",
          "notify", "toggleterm", "lazyterm",
        },
      },
    },
  },

  -- ── Snacks: no dashboard, no indent animation ─────────────────────
  {
    "snacks.nvim",
    dev = true,
    opts = {
      dashboard = { enabled = false },
      indent = { animate = { enabled = false } },
    },
  },

  -- ── Mini.indentscope: no animation, subtle char ────────────────────
  {
    "mini.indentscope",
    dev = true,
    opts = {
      symbol = "│",
      draw = { animation = function() return 0 end },
      options = { try_as_border = true },
    },
  },
}
