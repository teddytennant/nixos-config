-- Boring theme → "vanilla vim" mode.
--
-- On the `boring` theme nvim drops the fancy motion/decoration and behaves
-- more like stock vim: no smooth-scroll animation, no indent guides, no
-- active-indent scope bar. Line numbers, treesitter syntax, and Copilot
-- inline suggestions stay on — those are wanted on every theme.
--
-- theme-switch writes ~/.current-theme and nvim.nix watches it, re-running
-- :colorscheme on change (which fires ColorScheme below). boring, overman,
-- and fight all map to the tokyonight colorscheme, so the colorscheme *name*
-- can't tell them apart — we re-read ~/.current-theme to detect boring.

local function is_boring()
  local f = io.open(vim.fn.expand("~/.current-theme"), "r")
  if not f then return false end
  local name = (f:read("*l") or ""):gsub("%s+", "")
  f:close()
  return name == "boring"
end

local function apply()
  local boring = is_boring()
  -- snacks.scroll honours vim.g.snacks_scroll live: false → instant, vim-like
  -- jumps; true (or nil) → animated smooth scroll on the other themes.
  vim.g.snacks_scroll = not boring
  -- mini.indentscope: hide the active-indent bar and its draw animation.
  vim.g.miniindentscope_disable = boring
  -- indent-blankline: vanilla vim shows no indent guides.
  pcall(vim.cmd, boring and "IBLDisable" or "IBLEnable")
end

-- Register once at spec-collection time. Apply after the UI settles, then
-- again on every colorscheme change (theme-switch → nvim.nix watcher fires it).
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = apply,
})
vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = vim.schedule_wrap(apply),
})

return {}
