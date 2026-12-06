-- =====================================================================
--  hexin — input
-- =====================================================================

local SETTINGS = ...

-- Built-in defaults; Settings ▸ Input writes the same table into
-- settings.lua when "Apply input settings from Hexin" is on.
local input = {
	kb_layout = "us",
	follow_mouse = 1,
	sensitivity = 0,
	accel_profile = "flat",
	touchpad = {
		natural_scroll = true,
		tap_to_click = true,
		disable_while_typing = true,
	},
}

if SETTINGS and type(SETTINGS.input) == "table" then
	for k, v in pairs(SETTINGS.input) do
		input[k] = v
	end
end

hl.config({ input = input })

-- Three fingers left/right to switch workspaces.
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

-- Per-device tweaks belong here, e.g.
--   hl.device({ name = "elan0x1234:00-04f3:0000-touchpad", disable_while_typing = true })
