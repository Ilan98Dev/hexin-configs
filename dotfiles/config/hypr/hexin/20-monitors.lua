-- =====================================================================
--  hexin — monitors
-- =====================================================================

local SETTINGS = ...

if SETTINGS and SETTINGS.monitors and #SETTINGS.monitors > 0 then
	for _, m in ipairs(SETTINGS.monitors) do
		hl.monitor(m)
	end
else
	-- The laptop panel, pinned, so the layout never depends on EDID timing.
	hl.monitor({ output = "eDP-1", mode = "1366x768@60.0", position = "0x0", scale = 1 })
	-- Anything else (a dock, a projector) takes its preferred mode.
	hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end
