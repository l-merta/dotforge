-- Frost: Hyprland config (Hyprland 0.57+, Lua).
-- Part of a DotForge showcase profile: this folder lives in the profile and
-- ~/.config/hypr links to it, so edit it here. Hyprland reloads on save.
--
-- Keys (Super = the Windows key):
--   Super+Enter / Super+Q  terminal        Super+Space / Super+R  app launcher
--   Super+W                wallpaper strip Super+Shift+W          Waypaper window
--   Super+C                close window    Super+F                fullscreen
--   Super+T                float/tile      Super+V                clipboard history
--   Super+N                notifications   Super+L                lock
--   Super+Escape           power menu      Super+D                eye-candy dashboard
--   Print                  screenshot of an area (edit it in swappy)
--   Super+1..0             workspaces      Super+Shift+1..0       move window there

local home = os.getenv("HOME")

-- Colors that follow the wallpaper. Falls back to frost-night if missing.
local ok, c = pcall(require, "colors")
if not ok or type(c) ~= "table" then
    c = { primary = "9fc4ff", tertiary = "d9bde3", surface = "11131a", outline_variant = "43474e" }
end
local function rgba(hex, alpha) return "rgba(" .. hex .. (alpha or "ff") .. ")" end

------------------
---- MONITORS ----
------------------
-- Scale 1: "auto" picks 1.5x or 2x in some VMs and everything gets huge.
-- Screen size: scale 1 suits most desktop monitors. On a small laptop screen
-- or a 1440p/4K monitor, try 1.25 or 1.5 to make everything bigger.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

---------------------
---- MY PROGRAMS ----
---------------------
-- rice-term starts kitty (with a fix when running inside VMware).
local terminal    = "rice-term"
local fileManager = "thunar"
local menu        = "rofi -show drun"

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
hl.env("PATH", home .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/bin"))
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("rice-wallpaper --restore")    -- starts the wallpaper daemon and the last wallpaper
    hl.exec_cmd("waybar")
    hl.exec_cmd("rice-vm-safe swaync")     -- notifications + quick settings (Super+N)
    hl.exec_cmd("swayosd-server")
    hl.exec_cmd("rice-session-setup")        -- home folders + file manager sidebar
    hl.exec_cmd("hypridle")
    hl.exec_cmd("nm-applet --indicator")      -- Wi-Fi icon in the tray
    hl.exec_cmd("blueman-applet")              -- Bluetooth icon in the tray
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Ice")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface font-name 'Inter 10'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 10'")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------
hl.config({
    general = {
        gaps_in  = 6,
        gaps_out = 14,
        border_size = 2,
        col = {
            active_border   = { colors = { rgba(c.primary), rgba(c.tertiary) }, angle = 45 },
            inactive_border = rgba(c.outline_variant, "88"),
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },

    decoration = {
        rounding       = 14,
        rounding_power = 2.5,
        active_opacity   = 1.0,
        inactive_opacity = 0.94,
        shadow = {
            enabled      = true,
            range        = 22,
            render_power = 3,
            color        = rgba("000000", "66"),
        },
        blur = {
            enabled   = true,
            size      = 7,
            passes    = 3,
            vibrancy  = 0.2,
            noise     = 0.02,
            popups    = true,
        },
    },

    animations = { enabled = true },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1} } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1} } })
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 2.5,  bezier = "easeOutQuint", style = "slidefade 15%" })

hl.config({
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        session_lock_xray = false,
    },
    input = {
        kb_layout  = "us,cz",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = { natural_scroll = true },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------
---- KEYBINDINGS ----
---------------------
local mainMod = "SUPER"

hl.bind(mainMod .. " + Return",       hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q",            hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C",            hl.dsp.window.close())
hl.bind(mainMod .. " + E",            hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + Space",        hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + R",            hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + T",            hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F",            hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + P",            hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",            hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + W",            hl.dsp.exec_cmd("rice-wallpicker"))
hl.bind(mainMod .. " + SHIFT + W",    hl.dsp.exec_cmd("waypaper"))
hl.bind(mainMod .. " + V",            hl.dsp.exec_cmd("cliphist list | rofi -dmenu -p 'clipboard' | cliphist decode | wl-copy"))
hl.bind(mainMod .. " + N",            hl.dsp.exec_cmd("swaync-client -t -sw"))
hl.bind(mainMod .. " + L",            hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + Escape",       hl.dsp.exec_cmd("rice-power"))
hl.bind(mainMod .. " + D",            hl.dsp.exec_cmd("rice-dashboard"))
hl.bind(mainMod .. " + SHIFT + C",    hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind("Print",                      hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | swappy -f -"))
hl.bind("SHIFT + Print",              hl.dsp.exec_cmd("grim - | swappy -f -"))

hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"),     { locked = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("swayosd-client --brightness raise"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("swayosd-client --brightness lower"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-----------------
---- RULES ------
-----------------
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
-- See-through terminals (the blur behind them makes text easy to read).
hl.window_rule({ name = "glass-terminal", match = { class = "^(kitty|rice-card)$" }, opacity = "0.86 override 0.78 override" })
-- Small tools open as centered floating windows.
hl.window_rule({
    name  = "float-tools",
    match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|waypaper|nwg-look|blueman-manager|nm-connection-editor|imv|swappy|qt6ct|xdg-desktop-portal-gtk|hyprpolkitagent)$" },
    float = true, center = true, size = { "monitor_w * 0.5", "monitor_h * 0.55" },
})
-- File pickers and other dialogs open centered and floating.
hl.window_rule({ name = "dialogs", match = { title = "^(Open File|Save File|Open Folder|Select a File|Choose Files|File Operation Progress|Confirm to replace files)(.*)$" }, float = true, center = true })
-- Spotify gets a sensible size on its own workspace look.
hl.window_rule({ name = "spotify", match = { class = "^[Ss]potify$" }, opacity = "0.97 override 0.92 override" })

-- The eye-candy dashboard cards (rice-dashboard) float where it puts them.
hl.window_rule({ name = "cards", match = { class = "^rice-card$" }, float = true })

hl.layer_rule({ match = { namespace = "waybar" },               blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "rofi" },                 blur = true, ignore_alpha = 0.3, dim_around = true })
hl.layer_rule({ match = { namespace = "swaync-control-center" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "swayosd" },              blur = true, ignore_alpha = 0.3 })
