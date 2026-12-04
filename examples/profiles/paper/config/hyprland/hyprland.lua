-- Paper: Hyprland config (Hyprland 0.57+, Lua).
-- Part of a DotForge showcase profile: this folder lives in the profile and
-- ~/.config/hypr links to it, so edit it here. Hyprland reloads on save.
-- Everything on screen except the windows (bar, dock, launcher, panels,
-- notifications, lock screen) is Noctalia; these keys talk to it.
--
-- Keys (Super = the Windows key):
--   Super+Enter / Super+Q  terminal          Super+Space / Super+R  launcher
--   Super+W                wallpaper picker  Super+A                control center
--   Super+V                clipboard         Super+N                notifications
--   Super+Escape           power menu        Super+L                lock
--   Super+comma            Noctalia settings Alt+Tab                window switcher
--   Super+C                close window      Super+F                fullscreen
--   Super+T                float/tile        Print                  screenshot of an area
--   Super+1..0             workspaces        Super+Shift+1..0       move window there

local home = os.getenv("HOME")
local ipc  = "noctalia msg "

-- Colors that follow the wallpaper (Noctalia writes colors.lua).
local ok, c = pcall(require, "colors")
if not ok or type(c) ~= "table" then
    c = { primary = "b07a9c", tertiary = "c49a7a", outline_variant = "d8c8d2" }
end
local function rgba(hex, alpha) return "rgba(" .. hex .. (alpha or "ff") .. ")" end

-- Screen size: scale 1 suits most desktop monitors. On a small laptop screen
-- or a 1440p/4K monitor, try 1.25 or 1.5 to make everything bigger.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

local terminal    = "rice-term"
local fileManager = "nautilus"

hl.env("PATH", home .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/bin"))
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

hl.on("hyprland.start", function()
    -- Mark Noctalia's first-start welcome dialog as done, then start it.
    hl.exec_cmd("sh -c 'mkdir -p \"$HOME/.local/state/noctalia\" && touch \"$HOME/.local/state/noctalia/.setup-complete\"; exec rice-vm-safe noctalia'")
    hl.exec_cmd("rice-session-setup")        -- home folders, file manager sidebar, Qt colors
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-light")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme Papirus")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Classic")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface font-name 'Noto Sans 11'")
end)

hl.config({
    general = {
        gaps_in  = 8,
        gaps_out = 18,
        border_size = 2,
        col = {
            active_border   = { colors = { rgba(c.primary, "cc"), rgba(c.tertiary, "cc") }, angle = 135 },
            inactive_border = rgba(c.outline_variant, "66"),
        },
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        rounding       = 20,
        rounding_power = 2,
        active_opacity   = 1.0,
        inactive_opacity = 0.97,
        dim_inactive = false,
        shadow = {
            enabled      = true,
            range        = 30,
            render_power = 4,
            offset       = { 0, 8 },
            color        = rgba("5b4a5e", "30"),
        },
        blur = {
            enabled  = true,
            xray     = true,
            size     = 6,
            passes   = 3,
            vibrancy = 0.17,
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
    },
    input = {
        kb_layout  = "us,cz",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
})

-- Soft, bouncy animations.
hl.curve("soft",  { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("bounce", { type = "spring", mass = 1, stiffness = 200, damping = 20 })
hl.animation({ leaf = "global",     enabled = true, speed = 8,   bezier = "default" })
hl.animation({ leaf = "border",     enabled = true, speed = 6,   bezier = "soft" })
hl.animation({ leaf = "windows",    enabled = true, speed = 5,   spring = "bounce" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4.5, spring = "bounce", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "linear", style = "popin 85%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "soft" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3,   bezier = "soft",   style = "slidevert" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

for i = 1, 5 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end

local mainMod = "SUPER"
hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q",         hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + C",         hl.dsp.window.close())
hl.bind(mainMod .. " + T",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"))

hl.bind(mainMod .. " + Space",     hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
hl.bind(mainMod .. " + R",         hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(ipc .. "panel-toggle wallpaper"))
hl.bind(mainMod .. " + A",         hl.dsp.exec_cmd(ipc .. "panel-toggle control-center"))
hl.bind(mainMod .. " + V",         hl.dsp.exec_cmd(ipc .. "panel-toggle clipboard"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd(ipc .. "notification-dnd-toggle"))
hl.bind(mainMod .. " + Escape",    hl.dsp.exec_cmd(ipc .. "panel-toggle session"))
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd(ipc .. "session lock"))
hl.bind(mainMod .. " + comma",     hl.dsp.exec_cmd(ipc .. "settings-toggle"))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(ipc .. "dock-toggle"))
hl.bind("ALT + Tab",               hl.dsp.exec_cmd(ipc .. "window-switcher hold"))
hl.bind("ALT + SHIFT + Tab",       hl.dsp.exec_cmd(ipc .. "window-switcher hold reverse"))
hl.bind("Print",                   hl.dsp.exec_cmd(ipc .. "screenshot-region"))

hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(ipc .. "volume-up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(ipc .. "volume-down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(ipc .. "volume-mute"),     { locked = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(ipc .. "brightness-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd(ipc .. "brightness-down"), { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(ipc .. "media next"),     { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(ipc .. "media previous"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(ipc .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(ipc .. "media toggle"),   { locked = true })

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "soft-terminal", match = { class = "^kitty$" }, opacity = "0.95 override 0.9 override" })
hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})
hl.window_rule({
    name  = "float-tools",
    match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|nwg-look|imv|mpv)$" },
    float = true, center = true, size = { "monitor_w * 0.5", "monitor_h * 0.55" },
})

-- Noctalia animates and blurs its own surfaces (from Noctalia's Hyprland guide).
local noctaliaLayers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
hl.layer_rule({ name = "noctalia-no-anim", match = { namespace = noctaliaLayers }, no_anim = true })
hl.layer_rule({
    name = "noctalia-blur",
    match = { namespace = noctaliaLayers },
    ignore_alpha = 0.5, blur = true, blur_popups = true,
})
