-- =====================================================================
--  hexin — environment
-- =====================================================================

local SETTINGS = ...

-- Cursor (Bibata is installed; Hyprland's default cursor is not themed).
-- Settings ▸ Input can change these; they are written into settings.lua.
local cursor_theme = "Bibata-Modern-Ice"
local cursor_size = "24"
if SETTINGS then
	if type(SETTINGS.cursor_theme) == "string" and SETTINGS.cursor_theme ~= "" then
		cursor_theme = SETTINGS.cursor_theme
	end
	if type(SETTINGS.cursor_size) == "number" then
		cursor_size = tostring(SETTINGS.cursor_size)
	end
end

hl.env("XCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", cursor_size)
hl.env("HYPRCURSOR_THEME", cursor_theme)
hl.env("HYPRCURSOR_SIZE", cursor_size)

-- Intel iGPU: dropping DMA-BUF modifiers dodges Hyprland's post-capture black
-- screen, which is exactly what a screenshot/screencopy triggers. (Never set
-- this on an nvidia-driven panel.)
hl.env("AQ_NO_MODIFIERS", "1")

-- Native Wayland first so GTK/Qt/Electron get the compositor's scaling.
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

-- GTK4 opens its display through a Mutter-only service channel and hangs on
-- wlroots compositors; pin the GL renderer so nautilus always starts.
hl.env("GSK_RENDERER", "gl")

-- qt6ct, not kde: plasma-integration is not installed, so "kde" would strip
-- plain Qt apps of their palette and icons.
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

hl.env("PATH", (os.getenv("HOME") or "") .. "/.local/bin:" .. (os.getenv("PATH") or ""))
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")
