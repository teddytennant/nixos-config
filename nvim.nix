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
    { name = "nvim-treesitter"; path = nvim-treesitter.withPlugins (p: with p; [
      python rust c markdown markdown_inline
      lua vim vimdoc bash json toml yaml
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
    
    configure = {
      packages.myVimPackage = {
        start = [ pkgs.vimPlugins.lazy-nvim ];
      };
      
      customRC = ''
        lua << EOF
        -- Disable treesitter auto-update checks
        vim.fn.setenv("TREESITTER_AUTO_INSTALL", "false")

        -- Use system Python (has jupyter-client, pynvim, etc. for molten.nvim)
        vim.g.python3_host_prog = "${pkgs.python3.withPackages (ps: with ps; [ pynvim jupyter-client jupytext ipykernel cairosvg pnglatex ])}/bin/python3"

        -- Auto-regenerate remote plugin manifest if missing (needed for molten.nvim)
        local rplugin_manifest = vim.fn.stdpath("data") .. "/rplugin.vim"
        if vim.fn.filereadable(rplugin_manifest) == 0 or vim.fn.readfile(rplugin_manifest) == {} then
          vim.api.nvim_create_autocmd("VimEnter", {
            once = true,
            callback = function()
              vim.cmd("UpdateRemotePlugins")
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
              ft = { "python", "quarto" },
              cmd = { "MoltenInit", "MoltenEvaluateLine", "MoltenEvaluateOperator", "MoltenEvaluateVisual", "MoltenReevaluateCell", "MoltenShowOutput", "MoltenHideOutput", "MoltenDelete" },
              init = function()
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
