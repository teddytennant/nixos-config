{ config, lib, pkgs, ... }:

let
  plugins = with pkgs.vimPlugins; [
    # LazyVim
    LazyVim
    bufferline-nvim
    conform-nvim
    dashboard-nvim
    dressing-nvim
    flash-nvim
    friendly-snippets
    gitsigns-nvim
    indent-blankline-nvim
    lualine-nvim
    neo-tree-nvim
    oil-nvim
    neoconf-nvim
    neodev-nvim
    noice-nvim
    nui-nvim
    nvim-lint
    nvim-lspconfig
    nvim-notify
    nvim-spectre
    { name = "nvim-treesitter"; path = nvim-treesitter.withPlugins (p: with p; [
      nix python rust c cpp go
      javascript typescript tsx css html
      markdown markdown_inline
      lua vim vimdoc bash fish
      json toml yaml xml
      dockerfile sql diff regex query
    ]); }
    nvim-treesitter-context
    nvim-treesitter-textobjects
    nvim-ts-autotag
    render-markdown-nvim
    nvim-ts-context-commentstring
    nvim-web-devicons
    persistence-nvim
    plenary-nvim
    telescope-fzf-native-nvim
    telescope-nvim
    todo-comments-nvim
    tokyonight-nvim
    trouble-nvim
    vim-illuminate
    vim-startuptime
    which-key-nvim
    { name = "LuaSnip"; path = luasnip; }
    { name = "catppuccin"; path = catppuccin-nvim; }
    { name = "everforest"; path = everforest; }
    { name = "mini.ai"; path = mini-nvim; }
    { name = "mini.bufremove"; path = mini-nvim; }
    { name = "mini.comment"; path = mini-nvim; }
    { name = "mini.indentscope"; path = mini-nvim; }
    { name = "mini.pairs"; path = mini-nvim; }
    { name = "mini.surround"; path = mini-nvim; }
    # Jupyter notebook support
    molten-nvim
    image-nvim
    jupytext-nvim
    # Copilot (Lua version)
    copilot-lua
    # LazyVim core dependencies
    snacks-nvim
    ts-comments-nvim
    # Claude Code integration (coder/claudecode.nvim)
    claudecode-nvim

  ];
  mkEntryFromDrv = drv:
    if lib.isDerivation drv then
      { name = "${lib.getName drv}"; path = drv; }
    else
      drv;
  lazyPath = pkgs.linkFarm "lazy-plugins" (builtins.map mkEntryFromDrv plugins);
in
{
  # Install dependencies
  environment.systemPackages = with pkgs; [
    # LazyVim
    lua-language-server
    stylua
    # Telescope
    ripgrep
    fd
    # Treesitter
    tree-sitter
    # LSP servers (Mason disabled on NixOS, install via Nix instead)
    pyright
    rust-analyzer
    clang-tools
    marksman
    ruff
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    # Enable the python3 provider so molten.nvim's remote host can start.
    # Without this the nixpkgs wrapper emits `--cmd "...loaded_python3_provider=0"`,
    # which hard-disables python3 before customRC runs — setting
    # g:python3_host_prog below can't undo it. The host_prog override still
    # points at a fuller env (jupyter-client/jupytext/ipykernel) for molten.
    withPython3 = true;

    configure = {
      packages.myVimPackage = {
        start = [ pkgs.vimPlugins.lazy-nvim ];
      };
      
      customRC = ''
        lua << EOF
        -- Disable treesitter auto-update checks
        vim.fn.setenv("TREESITTER_AUTO_INSTALL", "false")

        -- The nix nvim-treesitter package ships highlight/indent queries under
        -- <plugin>/runtime/queries instead of <plugin>/queries, so vim never
        -- finds them via the standard rtp lookup → every @capture returns
        -- empty and code renders monochrome. Lazy.nvim rebuilds rtp at setup
        -- which silently drops any custom prepend, so we register the queries
        -- directly via vim.treesitter.query.set instead of fighting rtp.
        local _ts_queries_dir = "${lazyPath}/nvim-treesitter/runtime/queries"
        local function _load_ts_queries()
          local langs = vim.fn.readdir(_ts_queries_dir)
          for _, lang in ipairs(langs or {}) do
            local lang_dir = _ts_queries_dir .. "/" .. lang
            local files = vim.fn.readdir(lang_dir)
            for _, f in ipairs(files or {}) do
              local name = f:match("^(.+)%.scm$")
              if name then
                local lines = vim.fn.readfile(lang_dir .. "/" .. f)
                if lines and #lines > 0 then
                  pcall(vim.treesitter.query.set, lang, name, table.concat(lines, "\n"))
                end
              end
            end
          end
        end
        _load_ts_queries()

        -- Use system Python (has jupyter-client, pynvim, etc. for molten.nvim)
        vim.g.python3_host_prog = "${pkgs.python3.withPackages (ps: with ps; [ pynvim jupyter-client jupytext ipykernel cairosvg pnglatex ])}/bin/python3"

        -- Keep molten's remote-plugin manifest in sync with the nix store.
        -- molten's commands (MoltenInit, …) come from this manifest, generated
        -- by :UpdateRemotePlugins. After a rebuild bumps molten, the persisted
        -- manifest pins a now-dead /nix/store path and MoltenInit fails with
        -- "no request handler registered". Detect a missing/stale manifest,
        -- load molten into the rtp first (it's lazy, so absent at startup),
        -- regenerate, and ask for a restart (a new manifest only binds on the
        -- next launch). The old "if missing" check also never re-registered
        -- molten because it ran UpdateRemotePlugins without molten loaded.
        local rplugin_manifest = vim.fn.stdpath("data") .. "/rplugin.vim"
        local function molten_manifest_ok()
          if vim.fn.filereadable(rplugin_manifest) == 0 then return false end
          for _, l in ipairs(vim.fn.readfile(rplugin_manifest)) do
            local p = l:match("(/nix/store/[^']*)/rplugin/python3/molten'")
            if p then return vim.fn.isdirectory(p) == 1 end
          end
          return false -- molten not registered at all
        end
        if not molten_manifest_ok() then
          vim.api.nvim_create_autocmd("VimEnter", {
            once = true,
            callback = function()
              pcall(function() require("lazy").load({ plugins = { "molten-nvim" } }) end)
              vim.cmd("UpdateRemotePlugins")
              vim.schedule(function()
                vim.notify(
                  "Molten: regenerated rplugin manifest for the new build — restart nvim to use Jupyter cells",
                  vim.log.levels.WARN
                )
              end)
            end,
          })
        end

        -- Fix Vim:E152 by disabling lazy.nvim's doc generation directly
        -- This prevents it from trying to write tags to the read-only nix store
        local ok, plugin_task = pcall(require, "lazy.manage.task.plugin")
        if ok then
          plugin_task.docs.run = function() end
          plugin_task.build.run = function() end
        end

        -- Determine startup colorscheme from ~/.current-theme so nvim opens
        -- on the active system theme (theme-switch writes this file).
        local theme_file = vim.fn.expand("~/.current-theme")
        local function theme_to_colorscheme(name)
          if name == "everforest" then return "everforest" end
          if name == "boring" then return "tokyonight" end
          if name == "boring-light" then return "tokyonight-day" end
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
        local startup_cs = theme_to_colorscheme(read_current_theme() or "catppuccin")

        require("lazy").setup({
          defaults = {
            lazy = true,
            version = false, -- always use installed version
            build = false, -- disable build steps (nix handles this)
          },
          install = {
            missing = false, -- disable installing missing plugins
          },
          readme = {
            enabled = false, -- disable readme generation
          },
          dev = {
            -- reuse files from pkgs.vimPlugins.*
            path = "${lazyPath}",
            patterns = { "." },
            -- fallback to download
            fallback = false,
          },
          -- Disable all git operations
          git = {
            log = false, -- show log of changes
            timeout = 120, -- kill processes that take more than 2 minutes
            url_format = "https://github.com/%s.git",
            filter = true,
          },
          -- Disable locking
          lockfile = "/tmp/lazy-lock.json", -- use a temporary lockfile
          spec = {
            { "LazyVim/LazyVim", import = "lazyvim.plugins" },
            -- Pin LazyVim's default colorscheme to the active system theme
            -- so it's eager-loaded on startup (otherwise lazy keeps it
            -- unloaded and our later :colorscheme call fails silently).
            { "LazyVim/LazyVim", opts = { colorscheme = startup_cs } },
            -- User overrides in ~/.config/nvim/lua/plugins/*.lua
            { import = "plugins" },
            -- Everforest colorscheme
            {
              "sainnhe/everforest",
              name = "everforest",
              lazy = false,
              priority = 1000,
              config = function()
                vim.g.everforest_background = "hard"
                vim.g.everforest_better_performance = 1
                vim.g.everforest_transparent_background = 1
              end,
            },
            -- Disable treesitter auto-install and update checks
            {
              "nvim-treesitter/nvim-treesitter",
              opts = {
                auto_install = false,
                ensure_installed = {
                  "nix", "rust", "cpp", "go", "css",
                  "fish", "dockerfile", "sql",
                },
              },
            },
            -- The following configs are needed for fixing lazyvim on nix
            -- force enable telescope-fzf-native.nvim
            { "nvim-telescope/telescope-fzf-native.nvim", enabled = true },
            -- Markdown rendering (replaces plain text editing experience)
            {
              "render-markdown.nvim",
              dev = true,
              ft = { "markdown" },
              opts = { enabled = true },
            },
            -- Disable mason (NixOS manages LSP servers via Nix)
            { "mason-org/mason.nvim", enabled = false },
            { "mason-org/mason-lspconfig.nvim", enabled = false },
            -- Disable completion plugins (using Copilot inline suggestions instead)
            { "hrsh7th/nvim-cmp", enabled = false },
            { "saghen/blink.cmp", enabled = false },
            -- GitHub Copilot (Lua version)
            {
              "copilot.lua",
              dev = true,
              cmd = "Copilot",
              event = "InsertEnter",
              config = function()
                require("copilot").setup({
                  suggestion = {
                    enabled = true,
                    auto_trigger = true,
                    keymap = {
                      accept = "<Tab>",
                      accept_word = false,
                      accept_line = false,
                      next = "<M-]>",
                      prev = "<M-[>",
                      dismiss = "<C-]>",
                    },
                  },
                  panel = { enabled = false },
                  filetypes = {
                    yaml = false,
                    help = false,
                    gitcommit = false,
                    gitrebase = false,
                    ["."] = false,
                  },
                })
              end,
            },
            -- Molten.nvim: run Jupyter cells inline in Neovim
            {
              "molten-nvim",
              dev = true,
              -- ft-only (no `cmd`): molten's commands come from the remote-plugin
              -- manifest (rplugin.vim), sourced at startup. Declaring `cmd` made
              -- lazy.nvim create stub commands and DELETE them when the plugin
              -- loaded via ft — clobbering the manifest's real MoltenInit/etc.
              ft = { "python", "quarto" },
              init = function()
                -- jupyter_client writes kernel connection files into this dir
                -- but won't create it; without it kernel launch dies with
                -- ENOENT on the kernel-*.json connection file.
                vim.fn.mkdir(vim.fn.expand("~/.local/share/jupyter/runtime"), "p")
                vim.g.molten_output_win_max_height = 20
                vim.g.molten_auto_open_output = false
                vim.g.molten_virt_text_output = true
                -- Only use image.nvim if it loads successfully
                vim.g.molten_image_provider = ""
                vim.api.nvim_create_autocmd("User", {
                  pattern = "MoltenInitPost",
                  once = true,
                  callback = function()
                    local ok = pcall(require, "image")
                    if ok then
                      vim.g.molten_image_provider = "image.nvim"
                    end
                  end,
                })
              end,
              config = function()
                vim.keymap.set("n", "<leader>mi", ":MoltenInit<CR>", { desc = "Molten init kernel" })
                vim.keymap.set("n", "<leader>me", ":MoltenEvaluateOperator<CR>", { desc = "Molten eval operator" })
                vim.keymap.set("n", "<leader>ml", ":MoltenEvaluateLine<CR>", { desc = "Molten eval line" })
                vim.keymap.set("v", "<leader>me", ":<C-u>MoltenEvaluateVisual<CR>gv", { desc = "Molten eval visual" })
                vim.keymap.set("n", "<leader>mr", ":MoltenReevaluateCell<CR>", { desc = "Molten re-eval cell" })
                vim.keymap.set("n", "<leader>mo", ":MoltenShowOutput<CR>", { desc = "Molten show output" })
                vim.keymap.set("n", "<leader>mh", ":MoltenHideOutput<CR>", { desc = "Molten hide output" })
                vim.keymap.set("n", "<leader>md", ":MoltenDelete<CR>", { desc = "Molten delete cell" })
              end,
            },
            -- Image.nvim: render images in terminal (Ghostty supports Kitty protocol)
            {
              "image.nvim",
              dev = true,
              lazy = true,
              config = function()
                local ok, image = pcall(require, "image")
                if ok then
                  pcall(image.setup, {
                    backend = "kitty",
                    max_width = 100,
                    max_height = 20,
                    integrations = {
                      markdown = { enabled = false },
                    },
                  })
                end
              end,
            },
            -- Jupytext: auto-convert .ipynb to editable .py on open
            {
              "jupytext.nvim",
              dev = true,
              lazy = false,
              config = function()
                require("jupytext").setup({
                  style = "percent",
                  output_extension = "auto",
                })
                -- Monkey-patch get_ipynb_metadata to handle empty/invalid files
                local utils = require("jupytext.utils")
                local orig = utils.get_ipynb_metadata
                utils.get_ipynb_metadata = function(filename)
                  local ok, result = pcall(orig, filename)
                  if ok then return result end
                  return { language = "python", extension = "py" }
                end
              end,
            },
          },
          performance = {
            rtp = {
              -- disable some rtp plugins
              disabled_plugins = {
                "gzip",
                "matchit",
                "matchparen",
                "netrwPlugin",
                "tarPlugin",
                "tohtml",
                "tutor",
                "zipPlugin",
              },
            },
          },
          checker = {
            enabled = false,
          },
          change_detection = {
            enabled = false,
            notify = false,
          },
        })

        -- Setup LSP servers (installed as Nix packages, Mason disabled)
        vim.api.nvim_create_autocmd("User", {
          pattern = "LazyDone",
          once = true,
          callback = function()
            local ok, lspconfig = pcall(require, "lspconfig")
            if not ok then return end
            lspconfig.pyright.setup({})
            lspconfig.rust_analyzer.setup({})
            lspconfig.clangd.setup({})
            lspconfig.marksman.setup({})
          end,
        })

        -- Start treesitter on buffers that opened before nvim-treesitter
        -- finished lazy-loading. LazyVim only registers its FileType
        -- autocmd after the plugin loads, so the very first file you
        -- opened never gets a highlighter (you'd see plain white text).
        vim.api.nvim_create_autocmd("User", {
          pattern = "VeryLazy",
          once = true,
          callback = function()
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
              if vim.api.nvim_buf_is_loaded(buf) then
                local ft = vim.bo[buf].filetype
                if ft and ft ~= "" then
                  pcall(vim.treesitter.start, buf)
                end
              end
            end
          end,
        })

        -- Clipboard: send yanks to Mac clipboard via OSC 52, paste uses internal register
        -- Don't use clipboard=unnamedplus (breaks p/P), just sync on yank
        vim.api.nvim_create_autocmd("TextYankPost", {
          callback = function()
            local text = vim.fn.getreg('"')
            if text ~= "" then
              vim.fn.system("osc52-copy", text)
            end
          end,
        })

        -- Enhanced command-line completion
        vim.opt.wildmenu = true
        vim.opt.wildmode = "longest:full,full"
        vim.opt.wildoptions = "pum"

        -- System copy/paste shortcuts (Ctrl+C, Ctrl+V, Ctrl+X)
        vim.keymap.set("v", "<C-c>", '"+y', { desc = "Copy to system clipboard" })
        vim.keymap.set("v", "<C-x>", '"+d', { desc = "Cut to system clipboard" })
        vim.keymap.set("n", "<C-v>", '"+p', { desc = "Paste from system clipboard" })
        vim.keymap.set("i", "<C-v>", '<C-r>+', { desc = "Paste from system clipboard" })
        vim.keymap.set("c", "<C-v>", '<C-r>+', { desc = "Paste from system clipboard" })
        vim.keymap.set("v", "<C-v>", '"+p', { desc = "Paste from system clipboard" })

        -- Set window opacity to fully transparent
        vim.opt.winblend = 0
        vim.opt.pumblend = 0
        vim.g.neovide_transparency = 0.0

        -- ── Clean UI options ─────────────────────────────────────────
        vim.opt.laststatus = 3              -- single global statusline
        vim.opt.cmdheight = 0               -- noice owns the cmdline
        vim.opt.showmode = false            -- mode shown in lualine
        vim.opt.signcolumn = "yes"
        -- Slim window separators + hide ~ at end of buffer.
        -- LazyVim already sets fold/diff fillchars; only override what we want.
        vim.opt.fillchars:append({
          eob = " ",
          horiz = "─",
          horizup = "┴",
          horizdown = "┬",
          vert = "│",
          vertleft = "┤",
          vertright = "├",
          verthoriz = "┼",
        })

        -- Rounded borders everywhere (LSP popups, diagnostics floats)
        local _border = "rounded"
        vim.lsp.handlers["textDocument/hover"] =
          vim.lsp.with(vim.lsp.handlers.hover, { border = _border })
        vim.lsp.handlers["textDocument/signatureHelp"] =
          vim.lsp.with(vim.lsp.handlers.signature_help, { border = _border })

        -- Diagnostic icons + virtual-text formatting
        local diag_icons = { Error = " ", Warn = " ", Info = " ", Hint = " " }
        for type, icon in pairs(diag_icons) do
          local hl = "DiagnosticSign" .. type
          vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = "" })
        end
        vim.diagnostic.config({
          virtual_text = { prefix = "●", spacing = 2, source = "if_many" },
          signs = {
            text = {
              [vim.diagnostic.severity.ERROR] = diag_icons.Error,
              [vim.diagnostic.severity.WARN]  = diag_icons.Warn,
              [vim.diagnostic.severity.INFO]  = diag_icons.Info,
              [vim.diagnostic.severity.HINT]  = diag_icons.Hint,
            },
          },
          float = { border = _border, source = "if_many", header = "", prefix = "" },
          severity_sort = true,
          underline = true,
          update_in_insert = false,
        })

        -- Enable transparency for floating windows and main window.
        -- Many of these groups carry a solid bg by default (StatusLine,
        -- TabLine, FloatTitle, PmenuSbar/Thumb, etc.) which breaks the
        -- terminal-transparency illusion if not cleared.
        -- Merge bg=none into the existing highlight so we don't wipe
        -- the colorscheme's fg/bold/etc. (which would leave StatusLine
        -- unstyled and the buffer text unreadably default-white).
        local set_transparency = function()
          local groups = {
            "Normal", "NormalNC", "NormalFloat", "FloatBorder", "FloatTitle",
            "Pmenu", "PmenuSbar", "PmenuThumb",
            "SignColumn", "FoldColumn", "EndOfBuffer",
            "LineNr", "CursorLineNr",
            "VertSplit", "WinSeparator",
            "StatusLine", "StatusLineNC",
            "TabLine", "TabLineFill",
            "NeoTreeNormal", "NeoTreeNormalNC", "NeoTreeWinSeparator", "NeoTreeEndOfBuffer",
            "TelescopeNormal", "TelescopeBorder",
            "TelescopePromptNormal", "TelescopePromptBorder",
            "TelescopeResultsNormal", "TelescopeResultsBorder",
            "TelescopePreviewNormal", "TelescopePreviewBorder",
            "WhichKeyFloat", "WhichKeyBorder",
            "NoiceCmdlinePopup", "NoiceCmdlinePopupBorder", "NoicePopup", "NoicePopupmenu",
            "MasonNormal", "LazyNormal",
            "BlinkCmpMenu", "BlinkCmpMenuBorder", "BlinkCmpDoc", "BlinkCmpDocBorder",
            "DiagnosticVirtualTextError", "DiagnosticVirtualTextWarn",
            "DiagnosticVirtualTextInfo", "DiagnosticVirtualTextHint",
            "SnacksDashboard", "SnacksNormal", "SnacksNormalNC",
          }
          for _, group in ipairs(groups) do
            local existing = vim.api.nvim_get_hl(0, { name = group, link = false })
            existing.bg = "NONE"
            existing.ctermbg = "NONE"
            existing.default = nil
            vim.api.nvim_set_hl(0, group, existing)
          end
        end

        -- Remove squiggly underlines for spell checking
        local clear_spell_underlines = function()
          vim.api.nvim_set_hl(0, "SpellBad", { undercurl = false, underline = false })
          vim.api.nvim_set_hl(0, "SpellCap", { undercurl = false, underline = false })
          vim.api.nvim_set_hl(0, "SpellRare", { undercurl = false, underline = false })
          vim.api.nvim_set_hl(0, "SpellLocal", { undercurl = false, underline = false })
        end

        -- Apply immediately
        set_transparency()
        clear_spell_underlines()

        -- Re-apply on colorscheme change (fixes theme overrides)
        vim.api.nvim_create_autocmd("ColorScheme", {
          pattern = "*",
          callback = function()
            set_transparency()
            clear_spell_underlines()
          end,
        })

        -- Dynamic theme tracking — follow ~/.current-theme written by theme-switch.
        -- theme_file / theme_to_colorscheme / read_current_theme are defined
        -- above lazy.setup so the startup colorscheme can be pinned via opts.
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
          if plugin then
            pcall(function() require("lazy").load({ plugins = { plugin } }) end)
          end
          pcall(vim.cmd.colorscheme, cs)
        end
        local theme_watcher
        local function arm_theme_watcher()
          if theme_watcher then theme_watcher:stop() end
          theme_watcher = vim.uv.new_fs_event()
          if not theme_watcher then return end
          theme_watcher:start(theme_file, {}, vim.schedule_wrap(function(err)
            if not err then
              apply_current_theme()
              arm_theme_watcher()
            end
          end))
        end
        arm_theme_watcher()
        EOF
      '';
    };
  };
}
