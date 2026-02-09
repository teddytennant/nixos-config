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
    neoconf-nvim
    neodev-nvim
    noice-nvim
    nui-nvim
    nvim-lint
    nvim-lspconfig
    nvim-notify
    nvim-spectre
    nvim-treesitter
    nvim-treesitter-context
    nvim-treesitter-textobjects
    nvim-ts-autotag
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
    { name = "mini.ai"; path = mini-nvim; }
    { name = "mini.bufremove"; path = mini-nvim; }
    { name = "mini.comment"; path = mini-nvim; }
    { name = "mini.indentscope"; path = mini-nvim; }
    { name = "mini.pairs"; path = mini-nvim; }
    { name = "mini.surround"; path = mini-nvim; }
    # Copilot (Lua version)
    copilot-lua
    # LazyVim core dependencies
    snacks-nvim
    ts-comments-nvim
    # Obsidian integration
    obsidian-nvim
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
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    
    configure = {
      packages.myVimPackage = {
        start = [ pkgs.vimPlugins.lazy-nvim ];
      };
      
      customRC = ''
        lua << EOF
        -- Disable treesitter auto-update checks
        vim.fn.setenv("TREESITTER_AUTO_INSTALL", "false")

        -- Fix Vim:E152 by disabling lazy.nvim's doc generation directly
        -- This prevents it from trying to write tags to the read-only nix store
        local ok, plugin_task = pcall(require, "lazy.manage.task.plugin")
        if ok then
          plugin_task.docs.run = function() end
          plugin_task.build.run = function() end
        end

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
            -- Disable treesitter auto-install and update checks
            {
              "nvim-treesitter/nvim-treesitter",
              opts = {
                auto_install = false,
                ensure_installed = {},
              },
            },
            -- The following configs are needed for fixing lazyvim on nix
            -- force enable telescope-fzf-native.nvim
            { "nvim-telescope/telescope-fzf-native.nvim", enabled = true },
            -- Disable mason (NixOS manages LSP servers via Nix)
            { "mason-org/mason.nvim", enabled = false },
            { "mason-org/mason-lspconfig.nvim", enabled = false },
            -- Disable nvim-cmp (using Copilot inline suggestions instead)
            { "hrsh7th/nvim-cmp", enabled = false },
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
                    markdown = false,
                    help = false,
                    gitcommit = false,
                    gitrebase = false,
                    ["."] = false,
                  },
                })
              end,
            },
            -- Obsidian.nvim
            {
              "obsidian-nvim",
              dev = true,
              ft = "markdown",
              dependencies = { "nvim-lua/plenary.nvim" },
              config = function()
                require("obsidian").setup({
                  workspaces = {
                    {
                      name = "vault",
                      path = "~/ObsidianVault",
                    },
                  },
                  completion = {
                    nvim_cmp = false,
                  },
                  new_notes_location = "current_dir",
                  wiki_link_func = function(opts)
                    return string.format("[[%s]]", opts.path)
                  end,
                })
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

        -- Clipboard: use OSC 52 via shell command (works over SSH + Zellij + Ghostty)
        -- Uses /dev/tty to write directly to the terminal, same path as printf
        vim.g.clipboard = {
          name = "OSC 52",
          copy = {
            ["+"] = {"sh", "-c", "encoded=$(base64 | tr -d '\\n') && printf '\\033]52;c;%s\\033\\\\' \"$encoded\" > /dev/tty"},
            ["*"] = {"sh", "-c", "encoded=$(base64 | tr -d '\\n') && printf '\\033]52;c;%s\\033\\\\' \"$encoded\" > /dev/tty"},
          },
          paste = {
            ["+"] = {"sh", "-c", "printf '''"},
            ["*"] = {"sh", "-c", "printf '''"},
          },
        }
        vim.opt.clipboard = "unnamedplus"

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

        -- Enable transparency for floating windows and main window
        local set_transparency = function()
          local groups = {
            "Normal", "NormalNC", "NormalFloat", "FloatBorder", "Pmenu",
            "NeoTreeNormal", "NeoTreeNormalNC", "NeoTreeWinSeparator",
            "TelescopeNormal", "TelescopeBorder", "TelescopePromptNormal", "TelescopePromptBorder",
            "WhichKeyFloat", "SignColumn", "FoldColumn", "EndOfBuffer",
          }
          for _, group in ipairs(groups) do
             vim.api.nvim_set_hl(0, group, { bg = "none", ctermbg = "none" })
          end
        end

        -- Apply immediately
        set_transparency()

        -- Re-apply on colorscheme change (fixes theme overrides)
        vim.api.nvim_create_autocmd("ColorScheme", {
          pattern = "*",
          callback = set_transparency,
        })
        EOF
      '';
    };
  };
}
