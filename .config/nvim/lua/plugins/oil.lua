-- oil.nvim — edit the filesystem like a normal buffer.
-- dev = true: reuse the Nix lazy-plugins linkfarm (never download).
return {
  {
    "oil.nvim",
    dev = true,
    -- Load eagerly so `oil` works even when nvim opens on a directory.
    lazy = false,
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open parent directory (oil)" },
      { "<leader>o", "<cmd>Oil<cr>", desc = "Open oil file manager" },
    },
    opts = {
      -- Replace netrw as the default directory handler.
      default_file_explorer = true,
      -- Show file size / permissions columns.
      columns = { "icon" },
      -- Confirm before applying destructive changes (delete/overwrite).
      skip_confirm_for_simple_edits = false,
      delete_to_trash = true,
      view_options = {
        show_hidden = true,
      },
      -- Floating window feel; keymaps inside oil buffers.
      keymaps = {
        ["g?"] = "actions.show_help",
        ["<CR>"] = "actions.select",
        ["<C-v>"] = { "actions.select", opts = { vertical = true }, desc = "Open in vertical split" },
        ["<C-s>"] = { "actions.select", opts = { horizontal = true }, desc = "Open in horizontal split" },
        ["<C-p>"] = "actions.preview",
        ["q"] = "actions.close",
        ["<C-l>"] = "actions.refresh",
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["gh"] = { "actions.toggle_hidden", desc = "Toggle hidden files" },
      },
      use_default_keymaps = false,
    },
  },
}
