-- hyprland.lua — geohot theme.
--
-- Lua config (Hyprland 0.55+; 0.56.1 deprecated hyprland.conf). The look is
-- geohot's "boring" theme (github.com/geohot/omarchy-boring-theme): Tokyo
-- Night colors on a solid black desktop. No gaps, no borders, no rounding, no
-- blur, no shadows, no animations.
--
-- Machine-specific settings (monitor scale, extra binds, autostart) go in
-- ~/.config/hypr/local.lua, which is loaded last and isn't in the repo.

local home = os.getenv("HOME")
local bin  = home .. "/.local/bin"

-- ── Monitors ──────────────────────────────────────────────
-- Every output at its preferred mode. Override scale/position in local.lua,
-- e.g. hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.333333 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- ── Environment ───────────────────────────────────────────
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("REX_FONT", "Iosevka Nerd Font Mono")

-- ── geohot palette ────────────────────────────────────────
local geohot = {
    active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
    inactive_border = "rgba(414868aa)",
    shadow          = "rgb(15161e)",
    background      = "rgb(000000)",
}

hl.config({
    cursor = {
        inactive_timeout = 5,
    },

    -- Border colors are kept for groups and for anyone who turns
    -- border_size back up; with border_size = 0 they never draw.
    general = {
        gaps_in     = 0,
        gaps_out    = 0,
        border_size = 0,
        layout      = "dwindle",
        col = {
            active_border   = geohot.active_border,
            inactive_border = geohot.inactive_border,
        },
    },

    group = {
        col = {
            border_active = geohot.active_border,
        },
    },

    decoration = {
        rounding         = 0,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        dim_inactive     = false,

        blur = {
            enabled = false,
        },

        shadow = {
            enabled = false,
            color   = geohot.shadow,
        },
    },

    -- Instant windows, no fade, no workspace slide.
    animations = {
        enabled = false,
    },

    -- Caps Lock is a second Control.
    input = {
        follow_mouse   = 1,
        sensitivity    = 0,
        natural_scroll = true,
        kb_options     = "ctrl:nocaps",

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            disable_while_typing = true,
            scroll_factor        = 0.7,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        -- Solid black desktop instead of a wallpaper.
        background_color          = geohot.background,
        disable_hyprland_logo     = true,
        disable_splash_rendering  = true,
        on_focus_under_fullscreen = 2,
        enable_swallow            = false,
        -- Wake displays from DPMS-off on input.
        key_press_enables_dpms    = true,
        mouse_move_enables_dpms   = true,
    },

    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },

    -- XWayland apps render at native resolution instead of being upscaled
    -- (blurry) on fractionally scaled displays.
    xwayland = {
        force_zero_scaling = true,
    },
})

-- 3-finger horizontal swipe = change workspace.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- ── Keybinds ──────────────────────────────────────────────
local mod = "SUPER"

hl.bind(mod .. " + Return",        hl.dsp.exec_cmd("ghostty"))
hl.bind(mod .. " + Space",         hl.dsp.exec_cmd("rofi -show drun -auto-select"))
hl.bind(mod .. " + ALT + Space",   hl.dsp.exec_cmd(bin .. "/power-menu"))
hl.bind(mod .. " + R",             hl.dsp.exec_cmd("rex-gpui"))
hl.bind(mod .. " + B",             hl.dsp.exec_cmd("sh -c 'exec gtk-launch \"$(xdg-settings get default-web-browser)\"'"))
hl.bind(mod .. " + bracketright",  hl.dsp.exec_cmd(bin .. "/clipboard-menu"))
hl.bind(mod .. " + Q",             hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + E",     hl.dsp.exit())
hl.bind(mod .. " + F",             hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + SHIFT + F",     hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + bracketleft",   hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P",             hl.dsp.window.pseudo())
hl.bind(mod .. " + X",             hl.dsp.layout("togglesplit"))

-- Scratchpad (hidden workspace)
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Move focus
hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }))

-- Swap windows
hl.bind(mod .. " + SHIFT + H", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + SHIFT + L", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.swap({ direction = "up" }))
hl.bind(mod .. " + SHIFT + J", hl.dsp.window.swap({ direction = "down" }))

-- Resize active window (hold to keep resizing)
hl.bind(mod .. " + ALT + H", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + ALT + L", hl.dsp.window.resize({ x = 30,  y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + ALT + K", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })
hl.bind(mod .. " + ALT + J", hl.dsp.window.resize({ x = 0, y = 30,  relative = true }), { repeating = true })

-- Workspaces, and move-window-to-workspace. Key 0 is workspace 10.
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scroll through workspaces
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize with mouse
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshot (region select → ~/Pictures/Screenshots + clipboard)
hl.bind("CTRL + SHIFT + 4", hl.dsp.exec_cmd(bin .. "/screenshot"))

-- Lock screen
hl.bind("CTRL + ALT + Q", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

-- Immediate poweroff
hl.bind("CTRL + ALT + SHIFT + P", hl.dsp.exec_cmd("systemctl poweroff -i"))

-- Volume / brightness / media
local el = { repeating = true, locked = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(bin .. "/volume raise 5"), el)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(bin .. "/volume lower 5"), el)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set +5%"),  el)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"),  el)

local lck = { locked = true }
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(bin .. "/volume mute"),  lck)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), lck)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"),       lck)
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"),   lck)

-- ── Autostart ─────────────────────────────────────────────
-- Runs once per session; `hyprctl reload` does not relaunch any of it.
hl.on("hyprland.start", function()
    -- Hand the Wayland env to the systemd user session, or portals,
    -- screensharing and notifications come up blind.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE")

    hl.exec_cmd("waybar -c " .. home .. "/.config/waybar/config.jsonc -s " .. home .. "/.config/waybar/style.css")
    hl.exec_cmd("mako")
    -- Notifications start muted; the bell in waybar turns them on.
    hl.exec_cmd(bin .. "/dnd startup")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("nm-applet --indicator")

    -- Lock before suspend (lid close, power menu, systemctl suspend). `-w`
    -- holds logind's sleep inhibitor until hyprlock is up. hyprlock is
    -- backgrounded so a second suspend while locked isn't queued and
    -- replayed right after unlock. No idle timeout on purpose.
    hl.exec_cmd("swayidle -w before-sleep 'pidof hyprlock || { hyprlock & sleep 1; }'")
end)

-- ── Window rules ──────────────────────────────────────────
hl.window_rule({
    name   = "float-pavucontrol",
    match  = { class = "^(org\\.pulseaudio\\.)?pavucontrol$" },
    float  = true,
    size   = "800 500",
    center = true,
})

-- ── Per-machine, then local overrides ─────────────────────
-- host.lua is written by the machine's nix config; local.lua is yours.
for _, name in ipairs({ "host.lua", "local.lua" }) do
    local path = home .. "/.config/hypr/" .. name
    local fh = io.open(path, "r")
    if fh then
        fh:close()
        dofile(path)
    end
end
