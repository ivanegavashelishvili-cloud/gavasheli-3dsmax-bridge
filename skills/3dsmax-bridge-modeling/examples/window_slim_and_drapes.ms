-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Slim single-pane window frame + glass; sheer drapes on a rod with round rings.
(
if maxFileName != "MyScene.max" do throw ("WRONG FILE: " + maxFileName)
fn getL nm = (local l = LayerManager.getLayerFromName nm; if l == undefined do l = LayerManager.newLayerFromName nm; l)
fn findMat nm = (local r = undefined; for m in sceneMaterials where m.name == nm do (r = m; exit); r)
fn bx nm p0 p1 lay m = (
  local b = Box length:(p1.y-p0.y) width:(p1.x-p0.x) height:(p1.z-p0.z)
  b.pos = [(p0.x+p1.x)/2.0, (p0.y+p1.y)/2.0, p0.z]
  b.name = nm; lay.addNode b; if m != undefined do b.material = m; b)
fn attachAll arr nm = (local b = arr[1]; convertToPoly b; for i = 2 to arr.count do (convertToPoly arr[i]; polyop.attach b arr[i]); b.name = nm; b)
local LW = getL "02_OPEN_Windows"; local LD = getL "04_DECOR_Bath"; local LOLD = getL "99_OLD_Bath_Hidden"

-- 1) thin-frame window like new bedroom window
try (
  local old = getNodeByName "OPEN_Window_W_Bath_Tub"
  LOLD.addNode old; old.isHidden = true
  local mF = findMat "MTL_Window_Frame"; local mG = findMat "MTL_Clay_Glass"
  if mF == undefined do mF = findMat "MTL_Metal_DarkFrame"
  local y0 = 16490.6; local y1 = 18014.6; local z0 = 762.0; local z1 = 2438.4
  local fw = 32.0; local fx0 = 32040.0; local fx1 = 32085.0
  local fr = #()
  append fr (bx "f" [fx0,y0,z0] [fx1,y1,z0+fw] LW mF)
  append fr (bx "f" [fx0,y0,z1-fw] [fx1,y1,z1] LW mF)
  append fr (bx "f" [fx0,y0,z0+fw] [fx1,y0+fw,z1-fw] LW mF)
  append fr (bx "f" [fx0,y1-fw,z0+fw] [fx1,y1,z1-fw] LW mF)
  -- slim inner glazing bead
  append fr (bx "f" [fx0-8,y0+fw,z0+fw] [fx0,y1-fw,z0+fw+10] LW mF)
  append fr (bx "f" [fx0-8,y0+fw,z1-fw-10] [fx0,y1-fw,z1-fw] LW mF)
  append fr (bx "f" [fx0-8,y0+fw,z0+fw+10] [fx0,y0+fw+10,z1-fw-10] LW mF)
  append fr (bx "f" [fx0-8,y1-fw-10,z0+fw+10] [fx0,y1-fw,z1-fw-10] LW mF)
  local f = attachAll fr "OPEN_Window_W_Bath_Tub_Slim_Frame"; f.material = mF
  local g = bx "OPEN_Window_W_Bath_Tub_Slim_Glass" [fx0+18,y0+fw-6,z0+fw-6] [fx0+24,y1-fw+6,z1-fw+6] LW mG
  format "1 window frame:% glass mat:%\n" mF mG to:ClaudeOut
) catch (format "1 ERR %\n" (getCurrentException()) to:ClaudeOut)

-- (section 2 of the original aligned a door head with a casing; see modeling-recipes.md section 3)

-- 3) drapes lowered on rod with round rings
try (
  local mSh = findMat "MTL_Sheer_Drape"
  local mB = findMat "MTL_Bronze_Dark"
  for nm in #("DEC_Bath_Sheer_Drape_L","DEC_Bath_Sheer_Drape_R") do (local o = getNodeByName nm; if o != undefined do delete o)
  local rx = 31940.0; local rz = 2565.0; local ry0 = 16205.0; local ry1 = 18346.0
  local rod = Cylinder radius:13 height:(ry1-ry0) sides:24 heightsegs:1; rod.dir = [0,1,0]; rod.pos = [rx, ry0, rz]
  rod.name = "DEC_Bath_Drape_Rod"; LD.addNode rod; rod.material = mB
  local parts = #()
  for yy in #(ry0, ry1) do (
    local pl = Cylinder radius:28 height:10 sides:24 heightsegs:1; pl.dir = [0,1,0]
    pl.pos = if yy == ry0 then [rx, ry0-5, rz] else [rx, ry1-5, rz]
    append parts pl)
  local topZ = 2490.0
  fn panel nm y0 y1 xc folds topZ mt lay = (
    local cv = #(); local cf = #(); local ny = 72; local nz = 16
    for zi = 0 to nz-1 do (
      local t = zi/(nz-1.0); local zz = topZ - (topZ-4.0)*t; local amp = 16.0 + 14.0*t
      for yi = 0 to ny-1 do (local u = yi/(ny-1.0); append cv [xc + amp * sin (u*360.0*folds), y0 + (y1-y0)*u, zz]))
    for zi = 0 to nz-2 do for yi = 1 to ny-1 do (
      local a1 = zi*ny + yi; local a2 = a1 + 1; local b1 = a1 + ny; local b2 = b1 + 1
      append cf [a1, b1, b2]; append cf [a1, b2, a2])
    local m = mesh vertices:cv faces:cf; m.name = nm; lay.addNode m; m.material = mt
    meshop.autoSmooth m #all 60; addModifier m (Shell outerAmount:1.5 innerAmount:0); m)
  local pans = #(#("DEC_Bath_Sheer_Drape_L", 16225.0, 16705.0, 6.0), #("DEC_Bath_Sheer_Drape_R", 17815.0, 18330.0, 6.5))
  local nR = 0
  for pd in pans do (
    panel pd[1] pd[2] pd[3] rx pd[4] topZ mSh LD
    local nk = (floor (pd[4]*2)) as integer
    for k = 0 to nk do (
      local yy = pd[2] + (pd[3]-pd[2]) * (k / (pd[4]*2.0))
      local ring = Torus radius1:24 radius2:3.5 segs:24 sides:8; ring.dir = [0,1,0]; ring.pos = [rx, yy, rz]
      local clip = Cylinder radius:3 height:(rz - 24 - topZ + 6) sides:8 heightsegs:1; clip.pos = [rx, yy, topZ - 6]
      local jaw = Box length:14 width:6 height:18; jaw.pos = [rx, yy, topZ - 12]
      append parts ring; append parts clip; append parts jaw; nR += 1
    )
  )
  local hw = attachAll parts "DEC_Bath_Drape_Rings"; LD.addNode hw; hw.material = mB
  format "3 rod:%-% rings:% mats:% %\n" rod.min rod.max nR mSh mB to:ClaudeOut
) catch (format "3 ERR %\n" (getCurrentException()) to:ClaudeOut)
redrawViews()
"WD_OK"
)
