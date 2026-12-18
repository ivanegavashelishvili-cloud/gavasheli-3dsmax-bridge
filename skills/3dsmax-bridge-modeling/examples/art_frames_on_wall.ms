-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Two framed 15-inch pieces stacked on a wall found with intersectRay; then clay render.
(
if maxFileName != "MyScene.max" do throw ("WRONG FILE: " + maxFileName)
fn getL nm = (local l = LayerManager.getLayerFromName nm; if l == undefined do l = LayerManager.newLayerFromName nm; l)
fn findMat nm = (local r = undefined; for m in sceneMaterials where m.name == nm do (r = m; exit); r)
fn bx p0 p1 = (local b = Box length:(p1.y-p0.y) width:(p1.x-p0.x) height:(p1.z-p0.z); b.pos = [(p0.x+p1.x)/2.0,(p0.y+p1.y)/2.0,p0.z]; convertToPoly b; b)
local LD = getL "04_DECOR_Bath"
local w = getNodeByName "ARCH_Walls"
local h = intersectRay w (ray [31330,17800,1500] [0,1,0])
if h == undefined do throw "no wall hit"
local wy = h.pos.y
format "wall face y:% normal:%\n" wy h.dir to:ClaudeOut
local mF = CoronaPhysicalMtl name:"MTL_Art_Frame_Metal"; mF.basecolor = color 60 55 50; mF.baseRoughness = 0.35; mF.metalnessMode = 1
local mA = CoronaPhysicalMtl name:"MTL_Art_Immaterial"; mA.basecolor = color 200 190 175; mA.baseRoughness = 0.8
local S = 381.0; local fw = 12.0; local dep = 30.0; local xc = 31330.0; local gap = 90.0
local y1 = wy - 0.5; local y0 = y1 - dep
for k = 1 to 2 do (
  local zc = if k == 1 then 1500.0 + (S+gap)/2.0 else 1500.0 - (S+gap)/2.0
  local x0 = xc - S/2; local x1 = xc + S/2; local z0 = zc - S/2; local z1 = zc + S/2
  local fr = bx [x0,y0,z0] [x1,y1,z0+fw]
  for p in #(bx [x0,y0,z1-fw] [x1,y1,z1], bx [x0,y0,z0+fw] [x0+fw,y1,z1-fw], bx [x1-fw,y0,z0+fw] [x1,y1,z1-fw]) do polyop.attach fr p
  fr.name = "DEC_Bath_Art_Immaterial2_0" + (k as string) + "_Frame"; LD.addNode fr; fr.material = mF
  local pn = bx [x0+fw,y0+8,z0+fw] [x1-fw,y1-2,z1-fw]
  pn.name = "DEC_Bath_Art_Immaterial2_0" + (k as string) + "_Silk"; LD.addNode pn; pn.material = mA
)
saveMaxFile (maxFilePath + maxFileName) quiet:true
local r = renderers.current
local oldTL = r.progressive_timeLimit; local oldOv = r.mtlOverride_enabled
r.mtlOverride_enabled = true; r.progressive_timeLimit = 70000
local c = getNodeByName "Corona Camera004"
local bmp = render camera:c outputwidth:2000 outputheight:2000 vfb:false
local out = @"C:\Projects\MyProject\007_Claude_Chat\Bath_Cam01_clay_v9.jpg"
bmp.filename = out; save bmp; close bmp
r.progressive_timeLimit = oldTL; r.mtlOverride_enabled = oldOv
format "render %\n" (doesFileExist out) to:ClaudeOut
"ART_OK"
)
