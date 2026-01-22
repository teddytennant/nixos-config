{ config, lib, pkgs, ... }:

let
  plugins = with pkgs.vimPlugins; [
    # LazyVim
    LazyVim
    bufferline-nvim
    cmp-buffer
    cmp-nvim-lsp
    cmp-path
    cmp_luasnip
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
    nvim-cmp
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
    # Copilot
    copilot-vim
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

        -- Prevent lazy.nvim from attempting to generate helptags in read-only nix store
        -- This is a workaround for the Vim:E152 error
        local orig_cmd = vim.cmd
        local function shim_cmd(command)
          if type(command) == "string" and string.match(command, "helptags") then
            return
          end
          return orig_cmd(command)
        end
        
        -- Shim vim.cmd to catch both function calls and method calls like vim.cmd.helptags
        vim.cmd = setmetatable({}, {
          __call = function(_, command) return shim_cmd(command) end,
          __index = function(_, key)
            if key == "helptags" then
              return function() end -- Return no-op function
            end
            return orig_cmd[key]
          end
        })

        -- Shim vim.api.nvim_command as well
        local orig_api_command = vim.api.nvim_command
        vim.api.nvim_command = function(command)
          if type(command) == "string" and string.match(command, "helptags") then
            return
          end
          return orig_api_command(command)
        end

        -- Final brute force shim for vim.api.nvim_cmd which lazy.nvim uses directly
        local orig_nvim_cmd = vim.api.nvim_cmd
        vim.api.nvim_cmd = function(cmd, opts)
          if cmd and cmd.cmd == "helptags" then
            return ""
          end
          return orig_nvim_cmd(cmd, opts)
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
