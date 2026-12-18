-- render_check.ms : time-limited render of a named camera, clay override optional; restores settings.
(
-- SETTINGS
local CAMERA_NAME = "Corona Camera001"
local OUT = @"C:\Temp\claude_check.jpg"   -- output file (jpg/png)
local W = 1400; local H = 1400
local SECONDS = 60
local CLAY = true
-- END SETTINGS
local c = getNodeByName CAMERA_NAME
if c == undefined do throw ("No camera " + CAMERA_NAME)
local r = renderers.current
local oldTL = r.progressive_timeLimit
local oldOv = r.mtlOverride_enabled
try (
	r.mtlOverride_enabled = CLAY
	r.progressive_timeLimit = SECONDS * 1000
	local bmp = render camera:c outputwidth:W outputheight:H vfb:false
	bmp.filename = OUT; save bmp; close bmp
) catch (format "render ERR %\n" (getCurrentException()) to:ClaudeOut)
r.progressive_timeLimit = oldTL
r.mtlOverride_enabled = oldOv
format "render % exists:% size:%\n" OUT (doesFileExist OUT) (getFileSize OUT) to:ClaudeOut
"RENDER_OK"
)
