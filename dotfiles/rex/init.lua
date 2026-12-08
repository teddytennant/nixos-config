-- tmux-style bindings, mirroring ~/.tmux.conf: the prefix is ` (backtick).
-- Rex tabs play the role of tmux windows, panes are panes.
-- `muxoff` flips the line below to false to fall back to Rex's default
-- bindings; `muxon` flips it back. The flag lives in this file, not a sidecar,
-- because clients only refetch the keymap when this file's hash changes.

local mux = false
if not mux then
  return
end

local P = "`>"

local function bind(key, action, args)
  rex.bind(P .. key, action, args)
end

-- ` ` : tmux last-window. Rex has no last-used-tab action, so this flips to
-- the previous tab, which is the same thing whenever you work in two tabs.
bind("`", "client.tab.previous")
-- ` e : type a literal backtick (send-prefix)
bind("e", "pane.send_key", { key = "`" })

-- windows (tabs)
bind("c", "client.tab.new")
bind("n", "client.tab.next")
bind("p", "client.tab.previous")
bind(",", "client.tab.rename")
bind("shift+7", "client.tab.close") -- &
bind("shift+1", "pane.move_to_new_tab") -- ! (break-pane)
for i = 1, 9 do -- base-index 1
  bind(tostring(i), "client.tab.goto", { index = i })
end
bind("0", "client.tab.goto", { index = -1 }) -- select-window -t '{end}'

-- panes
bind("shift+5", "pane.split", { direction = "right" }) -- %
bind("shift+'", "pane.split", { direction = "down" }) -- "
bind("x", "pane.close")
bind("z", "pane.zoom")
bind("o", "pane.focus_next")
bind("shift+e", "pane.balance") -- E (spread panes evenly)

bind("h", "pane.focus", { direction = "left" })
bind("j", "pane.focus", { direction = "down" })
bind("k", "pane.focus", { direction = "up" })
bind("l", "pane.focus", { direction = "right" })
bind("left", "pane.focus", { direction = "left" })
bind("down", "pane.focus", { direction = "down" })
bind("up", "pane.focus", { direction = "up" })
bind("right", "pane.focus", { direction = "right" })

bind("ctrl+left", "pane.resize", { direction = "left" })
bind("ctrl+down", "pane.resize", { direction = "down" })
bind("ctrl+up", "pane.resize", { direction = "up" })
bind("ctrl+right", "pane.resize", { direction = "right" })

-- sessions
bind("s", "session.switch")
bind("w", "session.switch")
bind("shift+4", "session.rename") -- $
bind("shift+9", "session.previous") -- (
bind("shift+0", "session.next") -- )

-- misc
bind("shift+;", "client.palette.toggle") -- : (command prompt)
bind("r", "client.config.reload")
