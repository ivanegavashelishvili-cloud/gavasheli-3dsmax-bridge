-- closeup_render.ms : temporary targeted Corona camera for checking a detail, deleted afterwards.
(
-- SETTINGS
local EYE = [0,0,1500]
local TARGET = [1000,0,1500]
local FOV = 45
local OUT = @"C:\Temp\claude_closeup.jpg"
local W = 900; local H = 1100
local SECONDS = 25
local CLAY = true
-- END SETTINGS
local r = renderers.current
local oldTL = r.progressive_timeLimit
local oldOv = r.mtlOverride_enabled
local cc = CoronaCam targeted:true pos:EYE fov:FOV
cc.target.pos = TARGET
try (cc.enableClipping = false) catch ()   -- new Corona cameras can clip walls
try (
	r.mtlOverride_enabled = CLAY
	r.progressive_timeLimit = SECONDS * 1000
	local bmp = render camera:cc outputwidth:W outputheight:H vfb:false
	bmp.filename = OUT; save bmp; close bmp
) catch (format "render ERR %\n" (getCurrentException()) to:ClaudeOut)
local tg = cc.target
delete cc
try (if isValidNode tg do delete tg) catch ()
r.progressive_timeLimit = oldTL
r.mtlOverride_enabled = oldOv
format "closeup % exists:%\n" OUT (doesFileExist OUT) to:ClaudeOut
"CLOSEUP_OK"
)
