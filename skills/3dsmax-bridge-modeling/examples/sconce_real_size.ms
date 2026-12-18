-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Resize a wall sconce to its product sheet: head scaled uniformly and moved in, arm scaled in X/Z about its wall end; close-up + main clay render.
(
fn xf o piv sc mv = (o.transform = o.transform * (transMatrix -piv) * (scaleMatrix sc) * (transMatrix (piv + mv)))
local sc = for o in objects where matchPattern o.name pattern:"LGT_Bath_Sconce_RU_*" collect o
-- revert previous uniform scale
local s = 0.564784; local piv0 = [28303.1, 17620.0, (1566.41+1976.0)/2.0]
for o in sc where (o.parent == undefined or findItem sc o.parent == 0) do xf o piv0 [1/s,1/s,1/s] [0,0,0]
format "reverted shade:% arm:%\n" (getNodeByName "LGT_Bath_Sconce_RU_Shade").max (getNodeByName "LGT_Bath_Sconce_RU_Arm").min to:ClaudeOut
-- head: scale 0.72 and move in
local hp = [28545.1, 17620.0, 1678.0]; local k = 0.72; local tx = 28430.6 - 28545.1
for n in #("Cup","Shade","Sleeve","Bulb") do xf (getNodeByName ("LGT_Bath_Sconce_RU_" + n)) hp [k,k,k] [tx,0,0]
-- arm: shorten projection and vertical swing
xf (getNodeByName "LGT_Bath_Sconce_RU_Arm") [28322.5, 17620.0, 1678.0] [0.486, 1.0, 0.6] [0,0,0]
local mn = [1e9,1e9,1e9]; local mx = [-1e9,-1e9,-1e9]
for o in sc do (format "% min:% max:%\n" o.name o.min o.max to:ClaudeOut; mn = [amin mn.x o.min.x, amin mn.y o.min.y, amin mn.z o.min.z]; mx = [amax mx.x o.max.x, amax mx.y o.max.y, amax mx.z o.max.z])
format "FINAL proj:% h:% w:%\n" (mx.x-28303.1) (mx.z-mn.z) (mx.y-mn.y) to:ClaudeOut
-- close-up check + main clay
saveMaxFile (maxFilePath + maxFileName) quiet:true
local r = renderers.current
local oldTL = r.progressive_timeLimit; local oldOv = r.mtlOverride_enabled
r.mtlOverride_enabled = true
local cc = CoronaCam targeted:true pos:[28950,17150,1650] fov:40
cc.target.pos = [28350,17620,1720]
try (cc.enableClipping = false) catch ()
r.progressive_timeLimit = 20000
local b1 = render camera:cc outputwidth:700 outputheight:800 vfb:false
b1.filename = @"C:\Projects\MyProject\007_Claude_Chat\Bath_sconce_closeup.jpg"; save b1; close b1
local tg = cc.target; delete cc; try (if isValidNode tg do delete tg) catch()
r.progressive_timeLimit = 60000
local c = getNodeByName "Corona Camera004"
local b2 = render camera:c outputwidth:1428 outputheight:1428 vfb:false
local out = @"C:\Projects\MyProject\004_Preview\Bathroom_Cam01\Bathroom_Clay_Cam01_v6.jpg"
b2.filename = out; save b2; close b2
r.progressive_timeLimit = oldTL; r.mtlOverride_enabled = oldOv
format "render %\n" (doesFileExist out) to:ClaudeOut
"S2"
)
