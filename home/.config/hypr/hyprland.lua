-- 2026-11-26: the end-4 ii-ags desktop rebuilt on Quickshell (~/.config/quickshell/ii), keeping my own GPU, monitor,
-- env, autostart, input and keybinds. Look and feel follows ii-ags' hyprland/general.conf; colours come from matugen.
-- Backups: ~/config-backup-2026-11-26-1604-pre-strip/ (boxy setup), ~/config-backup-2026-11-26-1625-pre-ii-ags/

-------------
---- GPU ----
-------------

-- Hyprland runs on exactly one GPU, so only that GPU's outputs exist:
--   5070 Ti bound to nvidia (VM off) -> use it; iGPU HDMI stays dark.
--   5070 Ti taken by the win11 VM  -> use the iGPU HDMI.
-- The libvirt hook (/etc/libvirt/hooks/qemu) ends this session before the VM takes the card.
-- Symlinks point at /dev/dri/by-path/... because AQ_DRM_DEVICES splits on ':' and cardN can renumber.
local nvidia_bound = io.open("/sys/bus/pci/drivers/nvidia/0000:01:00.0/vendor")
local on_nvidia = nvidia_bound ~= nil
if nvidia_bound then
	nvidia_bound:close()
	hl.env("AQ_DRM_DEVICES", os.getenv("HOME") .. "/.config/hypr/nvidia-card")
else
	hl.env("AQ_DRM_DEVICES", os.getenv("HOME") .. "/.config/hypr/igpu-card")
	hl.env("LIBVA_DRIVER_NAME", "radeonsi")
	hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
end

------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "auto",
})

-- HDR for ASUS XG27ACDMS. SDR content keeps its normal look:
-- gamma22 matches how the monitor displays SDR (Windows uses piecewise sRGB, which lifts blacks = washed out).
-- Tune sdrbrightness (SDR white level) / sdrsaturation if SDR looks dimmer/duller than before.
hl.monitor({
	output = "desc:ASUSTek COMPUTER INC XG27ACDMS",
	mode = "2560x1440@279.96",
	position = "auto",
	scale = 1,
	-- On the 5070 Ti, 10-bit (XR30) buffers fail to allocate on resume from sleep ("format XR30 isn't supported
	-- by primary backend"), the swapchain dies and the screen freezes on the lock screen, so HDR is iGPU-only for now.
	bitdepth = on_nvidia and 8 or 10,
	cm = on_nvidia and "srgb" or "hdr",
	sdr_eotf = "gamma22",
	sdr_min_luminance = 0.0,
	sdrbrightness = 3.40,
	sdrsaturation = 1.10,
})

-- Hisense TV: its HDMI input only advertises 4K30 or 1080p60, and nvidia rejects custom modes (no 1440p).
-- Setting the TV input's HDMI format to "Enhanced" may unlock 4K60.
hl.monitor({
	output = "desc:Hisense Electric Co. Ltd. HISENSE 0x676C626C",
	mode = "1920x1080@60",
	position = "auto",
	scale = 1,
})

---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal = "kitty"
local fileManager = "nautilus"
local browser = "/opt/zen/zen"

-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function ()
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

hl.on("hyprland.start", function ()
	hl.exec_cmd("qs -c ii")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("gnome-keyring-daemon --start --components=secrets") -- AI sidebar's API keys
	hl.exec_cmd("$HOME/.config/hypr/hyprland/scripts/start_geoclue_agent.sh") -- weather location
	-- Clipboard history for the launcher (SUPER+SHIFT+V); cliphist skips entries password managers mark sensitive
	hl.exec_cmd("wl-paste --type text --watch bash -c 'cliphist store && qs -c ii ipc call cliphistService update'")
	hl.exec_cmd("wl-paste --type image --watch bash -c 'cliphist store && qs -c ii ipc call cliphistService update'")

	-- Tray apps (same as ~/.config/autostart)
	hl.exec_cmd("/opt/1Password/1password --silent")
	hl.exec_cmd("/usr/lib/localsend/localsend_app --hidden")
	hl.exec_cmd("/usr/bin/net-merge tray")

	-- Sunshine: graphical-session.target never activates under GDM + start-hyprland, so start it here
	hl.exec_cmd("systemctl --user start app-dev.lizardbyte.app.Sunshine.service")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_THEME", "MacOS-Tahoe-Cursor")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Qt apps follow ~/.config/kdeglobals ("Island" colour scheme, Darkly style, Rubik), like GTK follows gtk.css
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

-- ii shell: Python venv for colour generation (materialyoucolor, kde-material-you-colors)
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", os.getenv("HOME") .. "/.local/state/quickshell/.venv")
hl.env("qsConfig", "ii")

---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		numlock_by_default = true,
		repeat_delay = 250,
		repeat_rate = 35,

		follow_mouse = 1,
		off_window_axis_events = 2,

		sensitivity = -0.25, -- -1.0 - 1.0, 0 means no modification.
		accel_profile = "flat",
		force_no_accel = false,

		touchpad = {
			natural_scroll = true,
			disable_while_typing = true,
			clickfinger_behavior = true,
			scroll_factor = 0.7,
		},
	},
})

-- Touchpad gestures from the old config: 3 fingers drag a window or pinch to fullscreen, 4 fingers switch workspace
-- (sideways) or toggle the Quickshell overview (up/down)
hl.gesture({ fingers = 3, direction = "swipe", action = "move" })
hl.gesture({ fingers = 3, direction = "pinch", action = "fullscreen" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "up", action = function() hl.dispatch(hl.dsp.global("quickshell:overviewWorkspacesToggle")) end })
hl.gesture({ fingers = 4, direction = "down", action = function() hl.dispatch(hl.dsp.global("quickshell:overviewWorkspacesToggle")) end })
hl.config({
	gestures = {
		workspace_swipe_distance = 700,
		workspace_swipe_cancel_ratio = 0.2,
		workspace_swipe_min_speed_to_force = 5,
		workspace_swipe_direction_lock = true,
		workspace_swipe_direction_lock_threshold = 10,
		workspace_swipe_create_new = true,
	},
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
	name = "epic-mouse-v1",
	sensitivity = -0.5,
})

---------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal), { description = "Apps: Terminal" })
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal), { description = "Apps: Terminal" })
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(browser), { description = "Apps: Browser" })
local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Window: Close" })
-- closeWindowBind:set_enabled(false)
hl.bind(
	mainMod .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"), { description = "Session: Exit Hyprland" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "Apps: File manager" })
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("zeditor"), { description = "Apps: Code editor (Zed)" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float/tile" })
hl.bind(mainMod .. " + Space", hl.dsp.global("quickshell:searchToggle"), { description = "Shell: Search / launcher" })
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.global("quickshell:overviewClipboardToggle"), { description = "Shell: Clipboard history" })
hl.bind(mainMod .. " + Tab", hl.dsp.global("quickshell:overviewWorkspacesToggle"), { description = "Shell: Overview" })
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Window: Pseudotile" })
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Window: Fullscreen" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Window: Toggle split" }) -- dwindle only

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Window: Focus left" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Window: Focus right" })
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Window: Focus up" })
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Window: Focus down" })

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Workspace: Go to " .. i })
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Window: Move to workspace " .. i })
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"), { description = "Workspace: Toggle scratchpad" })

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspace: Next" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Workspace: Previous" })

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { description = "Window: Move (drag)", mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { description = "Window: Resize (drag)", mouse = true })

-- Screenshots (scripts/screenshot.sh): always copied to the clipboard; add CTRL to also save to ~/Pictures/Screenshots
-- (SUPER+SHIFT+S replaces the default "move window to scratchpad")
local screenshot = os.getenv("HOME") .. "/.config/hypr/scripts/screenshot.sh"
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " region"), { description = "Screenshot: Region to clipboard" })
hl.bind(mainMod .. " + CTRL + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " region save"), { description = "Screenshot: Region, also saved" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(screenshot .. " screen"), { description = "Screenshot: Screen to clipboard" })
hl.bind("ALT + Print", hl.dsp.exec_cmd(screenshot .. " window"), { description = "Screenshot: Window to clipboard" })
hl.bind("CTRL + SHIFT + Print", hl.dsp.exec_cmd(screenshot .. " screen save"), { description = "Screenshot: Screen, also saved" })
hl.bind("CTRL + ALT + Print", hl.dsp.exec_cmd(screenshot .. " window save"), { description = "Screenshot: Window, also saved" })

-- SUPER+SHIFT+T: pick a new wallpaper (ii's selector; switchwall.sh regenerates the Material You colours)
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.global("quickshell:wallpaperSelectorToggle"), { description = "Shell: Wallpaper picker" })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+"),
	{ description = "Media: Volume up", locked = true, repeating = true })
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),
	{ description = "Media: Volume down", locked = true, repeating = true })
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ description = "Media: Mute", locked = true, repeating = true })
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ description = "Media: Mute mic", locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("qs -c ii ipc call brightness increment"), { description = "Media: Brightness up", locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs -c ii ipc call brightness decrement"), { description = "Media: Brightness down", locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { description = "Media: Next track", locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Media: Play/pause", locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { description = "Media: Previous track", locked = true })


-- Shell binds from ii-ags that don't clash with mine
hl.bind(mainMod .. " + A", hl.dsp.global("quickshell:sidebarLeftToggle"), { description = "Shell: Left sidebar (AI, translator)" }) -- AI chat, translator
hl.bind(mainMod .. " + N", hl.dsp.global("quickshell:sidebarRightToggle"), { description = "Shell: Right sidebar" }) -- quick settings, notifications, calendar
hl.bind(mainMod .. " + Slash", hl.dsp.global("quickshell:cheatsheetToggle"), { description = "Shell: Cheatsheet" })
hl.bind(mainMod .. " + Period", hl.dsp.global("quickshell:overviewEmojiToggle"), { description = "Shell: Emoji picker" })
hl.bind("CTRL + ALT + Delete", hl.dsp.global("quickshell:sessionToggle"), { description = "Session: Session menu" })
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"), { description = "Session: Lock" })
hl.bind("CTRL + " .. mainMod .. " + R", hl.dsp.exec_cmd("killall qs quickshell; qs -c ii &"), { description = "Shell: Restart" }) -- restart the shell

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- From ii-ags' general.conf. Border and background colours are in hyprland/colors.lua, which matugen
-- rewrites from the wallpaper (~/.config/matugen/config.toml)
hl.config({
	general = {
		gaps_in = 4,
		gaps_out = 5,
		gaps_workspaces = 50,
		border_size = 1,
		resize_on_border = true,
		no_focus_fallback = true,
		layout = "dwindle",
		allow_tearing = false,
	},
	dwindle = {
		preserve_split = true,
		smart_split = false,
		smart_resizing = false,
	},
	decoration = {
		rounding = 20,
		blur = {
			enabled = true,
			xray = true,
			special = false,
			new_optimizations = true,
			size = 14,
			passes = 4,
			brightness = 1,
			noise = 0.01,
			contrast = 1,
			popups = true,
			popups_ignorealpha = 0.6,
		},
		shadow = {
			enabled = true,
			range = 20,
			offset = { 0, 2 },
			render_power = 4,
			color = "rgba(0000002A)",
		},
		dim_inactive = false,
	},
	animations = { enabled = true },
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		allow_session_lock_restore = true, -- a restarted qs can lock again instead of a dead lock screen
	},
})

-- ii-ags animation curves
hl.curve("md3_standard", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.curve("md3_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("md3_accel", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("menu_decel", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
hl.curve("menu_accel", { type = "bezier", points = { { 0.38, 0.04 }, { 1, 0.07 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "md3_decel", style = "popin 60%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "md3_decel", style = "popin 60%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "md3_accel", style = "popin 60%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "md3_decel" })
-- popin like ii; "slide" made every layer without its own rule (bar popups, slurp) drop in from the top edge
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.7, bezier = "md3_decel", style = "popin 93%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.4, bezier = "menu_accel", style = "popin 94%" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2, bezier = "menu_decel" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 0.5, bezier = "menu_accel" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 7, bezier = "menu_decel", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "md3_decel", style = "slidevert" })

-- Material You colours (generated)
if io.open(os.getenv("HOME") .. "/.config/hypr/hyprland/colors.lua") then
	require("hyprland.colors")
end

----------------------
---- WINDOW RULES ----
----------------------

hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
	name = "fix-xwayland-drags",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})

-- Quickshell ii layers (from ii's rules.lua, minus the panels not loaded here)
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur_popups = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, ignore_alpha = 0.79 })
hl.layer_rule({ match = { namespace = "quickshell:bar" }, animation = "slide" })
hl.layer_rule({ match = { namespace = "quickshell:actionCenter" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:cheatsheet" }, animation = "slide bottom" })
hl.layer_rule({ match = { namespace = "quickshell:screenCorners" }, animation = "popin 120%" })
hl.layer_rule({ match = { namespace = "quickshell:lockWindowPusher" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:notificationPopup" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "quickshell:overview" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:polkit" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:popup" }, xray = false })
hl.layer_rule({ match = { namespace = "quickshell:popup" }, ignore_alpha = 1 })
hl.layer_rule({ match = { namespace = "quickshell:mediaControls" }, ignore_alpha = 1 })
hl.layer_rule({ match = { namespace = "quickshell:reloadPopup" }, animation = "slide" })
hl.layer_rule({ match = { namespace = "quickshell:screenshot" }, no_anim = true })
-- slurp: no fade-in, and gone at once on exit so grim does not capture the dimming/outline
hl.layer_rule({ match = { namespace = "selection" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:session" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:session" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:session" }, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "quickshell:sidebarRight" }, animation = "slide right" })
hl.layer_rule({ match = { namespace = "quickshell:sidebarLeft" }, animation = "slide left" })
hl.layer_rule({ match = { namespace = "quickshell:wallpaperSelector" }, animation = "slide top" })
hl.layer_rule({ match = { namespace = "gtk4-layer-shell" }, no_anim = true }) -- fuzzel etc. stay instant
