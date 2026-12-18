-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Find wall ends with rays and centre two framed pieces on the wall; then clay render.
(
local w = getNodeByName "ARCH_Walls"
local hl = intersectRay w (ray [31330,18257,1500] [-1,0,0])
local hr = intersectRay w (ray [31330,18240,1500] [1,0,0])
format "left:% right:%\n" (if hl!=undefined then hl.pos else "none") (if hr!=undefined then hr.pos else "none") to:ClaudeOut
local lx = if hl != undefined then hl.pos.x else 30906.6
local cx = (lx + hr.pos.x) / 2.0
local arts = for o in objects where matchPattern o.name pattern:"DEC_Bath_Art_Immaterial2*" collect o
local cur = 0.0; for o in arts do cur += (o.min.x + o.max.x)/2.0; cur /= arts.count
for o in arts do o.pos.x += (cx - cur)
format "moved % by % -> center %\n" arts.count (cx-cur) cx to:ClaudeOut
saveMaxFile (maxFilePath + maxFileName) quiet:true
local r = renderers.current
local oldTL = r.progressive_timeLimit; local oldOv = r.mtlOverride_enabled
r.mtlOverride_enabled = true; r.progressive_timeLimit = 60000
local c = getNodeByName "Corona Camera004"
local bmp = render camera:c outputwidth:1428 outputheight:1428 vfb:false
local out = @"C:\Projects\MyProject\004_Preview\Bathroom_Cam01\Bathroom_Clay_Cam01_v5.jpg"
bmp.filename = out; save bmp; close bmp
r.progressive_timeLimit = oldTL; r.mtlOverride_enabled = oldOv
format "render %\n" (doesFileExist out) to:ClaudeOut
"AC_OK"
)
