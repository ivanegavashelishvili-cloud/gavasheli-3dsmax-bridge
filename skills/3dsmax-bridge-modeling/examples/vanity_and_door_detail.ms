-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Raised-panel vanity fronts (rpFront), knobs, hinges, stone apron; slim steel door with rippled glass.
(
fn getL nm = (local l = LayerManager.getLayerFromName nm; if l == undefined do l = LayerManager.newLayerFromName nm; l)
fn findMtl nm = (local r = undefined; for m in sceneMaterials where m.name == nm do r = m; r)
fn bx nm p0 p1 lay m = (
  local b = Box length:(p1.y-p0.y) width:(p1.x-p0.x) height:(p1.z-p0.z)
  b.pos = [(p0.x+p1.x)/2.0, (p0.y+p1.y)/2.0, p0.z]
  b.name = nm; lay.addNode b; if m != undefined do b.material = m; b)
fn attachAll arr nm = (local b = arr[1]; convertToPoly b; for i = 2 to arr.count do (convertToPoly arr[i]; polyop.attach b arr[i]); b.name = nm; b)
fn rectShape w h cx cy z = (local r = Rectangle length:h width:w pos:[cx, cy, z]; convertToSplineShape r; r)
fn ringShape w h wi hi cx cy z = (local a = rectShape w h cx cy z; local b = rectShape wi hi cx cy z; addAndWeld a b -1.0; a)
fn bev s h1 o1 h2 o2 = (local b = Bevel(); b.Level_1_Height = h1; b.Level_1_Outline = o1; if h2 > 0 do (b.Use_Level_2 = true; b.Level_2_Height = h2; b.Level_2_Outline = o2); addModifier s b; convertToPoly s; s)
-- raised-panel front in local coords (x=width along world Y, y=height along world Z, z=depth along world +X)
fn rpFront nm w h fw xBack y0 z0 lay m = (
  local p = #()
  local sl = Box length:h width:w height:16 pos:[w/2.0, h/2.0, 0]; lay.addNode sl; append p sl
  append p (bev (ringShape w h (w-2*fw) (h-2*fw) (w/2.0) (h/2.0) 16) 6 0 0 0)
  local wi = w-2*fw; local hi = h-2*fw
  append p (bev (ringShape wi hi (wi-20) (hi-20) (w/2.0) (h/2.0) 16) 3 0 2.5 -3)
  local pw = wi-20; local ph = hi-20
  local ol = amin 18.0 (0.3 * (amin pw ph))
  append p (bev (rectShape pw ph (w/2.0) (h/2.0) 16) 1.5 0 4.5 (-ol))
  for o in p do (if not (isKindOf o Box) do lay.addNode o)
  local f = attachAll p nm
  f.transform = f.transform * (matrix3 [0,1,0] [0,0,1] [1,0,0] [xBack, y0, z0])
  f.material = m; f)
fn knob p lay = (
  local parts = #()
  append parts (Cylinder radius:17 height:3 sides:24 pos:[0,0,0])
  append parts (Cylinder radius:7 height:12 sides:16 pos:[0,0,3])
  append parts (Cylinder radius:5.5 height:6 sides:16 pos:[0,0,15])
  local hd = Sphere radius:15 segs:24 pos:[0,0,26]; hd.scale = [1,1,0.72]; append parts hd
  for o in parts do lay.addNode o
  local k = attachAll parts "tmp_knob"
  k.transform = k.transform * (matrix3 [0,1,0] [0,0,1] [1,0,0] p)
  k)

local LF = getL "03_FURN_Bath"; local LO = getL "02_OPEN_Doors_Interior"; local LOLD = getL "99_OLD_Bath_Hidden"
local mWood = (getNodeByName "FURN_Bath_BackCab_Carcass").material
local mStone = (getNodeByName "FURN_Bath_Vanity_W_Top").material
local mNk = findMtl "MTL_Polished_Nickel_New"
local mHinge = findMtl "MTL_Bronze_Dark"
local mFr = (getNodeByName "OPEN_Door_WC_Frame").material
local mGl = (getNodeByName "OPEN_Door_WC_Glass").material

-- (Section A of the original, a ProBoolean cut on a copy of the walls, was removed: it broke the walls in render.
--  Enlarge openings by moving base-object vertices instead; see maxscript-pitfalls.md.)

-- ===== B) WC door: steel glazing with transom, muntins, hinges, tapered pull, crinkled glass
undo "Claude door detail" on (
for n in #("OPEN_Door_WC_Frame","OPEN_Door_WC_Glass") do (local o = getNodeByName n; if o != undefined do delete o)
local odw = getNodeByName "OPEN_Door_WC"
local y0 = odw.min.y; local y1 = odw.max.y; local wx = 30906.6
local zTop = 2600.0; local zTr = 2240.0
local fr = #(); local gl = #()
-- outer frame: T-profile (face 50 + inner lip)
for yy in #(#(y0, y0+50), #(y1-50, y1)) do (
  append fr (bx "tmp" [wx+5, yy[1], 0] [wx+65, yy[2], zTop] LO mFr))
append fr (bx "tmp" [wx+5, y0+50, zTop-50] [wx+65, y1-50, zTop] LO mFr)
append fr (bx "tmp" [wx+5, y0+50, zTr] [wx+65, y1-50, zTr+40] LO mFr)
append fr (bx "tmp" [wx+5, y0+50, 0] [wx+65, y1-50, 12] LO mFr)
-- stops (lip) on room side
append fr (bx "tmp" [wx-3, y0+50, 12] [wx+5, y0+62, zTop-50] LO mFr)
append fr (bx "tmp" [wx-3, y1-62, 12] [wx+5, y1-50, zTop-50] LO mFr)
-- transom muntin (vertical) to echo divided lites
-- leaf
local ly0 = y0+50+3; local ly1 = y1-50-3; local lz0 = 15.0; local lz1 = zTr - 3
local st = 42.0
append fr (bx "tmp" [wx+15, ly0, lz0] [wx+55, ly0+st, lz1] LO mFr)
append fr (bx "tmp" [wx+15, ly1-st, lz0] [wx+55, ly1, lz1] LO mFr)
append fr (bx "tmp" [wx+15, ly0+st, lz0] [wx+55, ly1-st, lz0+60] LO mFr)
append fr (bx "tmp" [wx+15, ly0+st, lz1-st] [wx+55, ly1-st, lz1] LO mFr)
-- glazing beads (thin step inside the leaf)
append fr (bx "tmp" [wx+12, ly0+st, lz0+60] [wx+18, ly0+st+8, lz1-st] LO mFr)
append fr (bx "tmp" [wx+12, ly1-st-8, lz0+60] [wx+18, ly1-st, lz1-st] LO mFr)
-- muntins at ref proportions
for zz in #(450.0, 1776.0) do append fr (bx "tmp" [wx+20, ly0+st, zz-11] [wx+50, ly1-st, zz+11] LO mFr)
-- hinges (3 knuckles on hinge side = south)
for zz in #(250.0, 1100.0, 1950.0) do (local h = Cylinder radius:9 height:95 sides:12 pos:[wx+6, ly0-1, zz]; LO.addNode h; append fr h)
-- tapered vertical pull on the latch side (north), room side
local py = ly1 - 70; local pz0 = 900.0; local pz1 = 1550.0
local pv = #([wx-48, py-10, pz0], [wx-34, py-10, pz0], [wx-34, py+10, pz0], [wx-48, py+10, pz0], [wx-48, py-28, pz1], [wx-34, py-28, pz1], [wx-34, py+28, pz1], [wx-48, py+28, pz1])
local pf = #([1,3,2],[1,4,3],[5,6,7],[5,7,8],[1,2,6],[1,6,5],[2,3,7],[2,7,6],[3,4,8],[3,8,7],[4,1,5],[4,5,8])
local pull = mesh vertices:pv faces:pf; LO.addNode pull; append fr pull
for zz in #(pz0+60, pz1-60) do (local so = Cylinder radius:7 height:50 sides:12 pos:[wx+15, py, zz]; so.dir = [-1,0,0]; LO.addNode so; append fr so)
local frm = attachAll fr "OPEN_Door_WC_Frame"; frm.material = mFr
-- glass panes
local panes = #(#(ly0+st, ly1-st, lz0+60, 450-11), #(ly0+st, ly1-st, 450+11, 1776-11), #(ly0+st, ly1-st, 1776+11, lz1-st), #(y0+50, y1-50, zTr+40, zTop-50))
for p in panes do (
  local g = bx "tmp_g" [wx+31, p[1], p[3]] [wx+37, p[2], p[4]] LO mGl
  g.lengthsegs = (((p[2]-p[1])/12) as integer); g.heightsegs = (amax 4 (((p[4]-p[3])/12) as integer)); append gl g)
local gg = attachAll gl "OPEN_Door_WC_Glass"; gg.material = mGl
addModifier gg (Noisemodifier scale:90 strength:[7,0,0] fractal:true)
addModifier gg (Noisemodifier scale:22 strength:[4,0,0] fractal:true roughness:0.6)
)
format "door ok\n" to:ClaudeOut

-- ===== C) vanity: detailed raised-panel cabinet, stone apron with inset stone drawers, lever faucet
undo "Claude vanity detail" on (
for n in #("FURN_Bath_Vanity_W2_FaceFrame","FURN_Bath_Vanity_W2_Fronts","FURN_Bath_Vanity_W2_Knobs","FURN_Bath_Vanity_W2_Hinges","FURN_Bath_Vanity_W_Apron","FURN_Bath_Vanity_W_Faucet_Wall") do (local o = getNodeByName n; if o != undefined do delete o)
local tw = getNodeByName "FURN_Bath_Vanity_W_Top"
local x0 = 28303.1; local ya = tw.min.y; local yb = tw.max.y; local tx1 = tw.max.x; local tz0 = tw.min.z; local tz1 = tw.max.z
local zA = 694.0; local xF = 28838.0; local xC = 28818.0; local zK = 90.0; local g = 3.0
local secY = #(ya, ya+450, yb-420, yb)
-- stone apron: recessed backing + inset stone drawer fronts with shadow gaps, reveal under slab
local ap = #()
append ap (bx "tmp" [tx1-34, ya, zA] [tx1-6, yb, tz0-4] LF mStone)
append ap (bx "tmp" [x0, ya, zA] [tx1-34, ya+30, tz0-4] LF mStone)
append ap (bx "tmp" [x0, yb-30, zA] [tx1-34, yb, tz0-4] LF mStone)
append ap (bx "tmp" [x0, ya+30, zA] [tx1-34, yb-30, zA+20] LF mStone)
-- stone frame (proud) around drawer openings
local fz0 = zA; local fz1 = tz0-4
local edgesY = #(ya, secY[2], secY[3], yb)
append ap (bx "tmp" [tx1-6, ya, fz0] [tx1, yb, fz0+22] LF mStone)
append ap (bx "tmp" [tx1-6, ya, fz1-22] [tx1, yb, fz1] LF mStone)
for i = 1 to 4 do (
  local c0 = if i == 1 then ya else if i == 4 then yb-30 else edgesY[i]-15
  append ap (bx "tmp" [tx1-6, c0, fz0+22] [tx1, c0+30, fz1-22] LF mStone))
-- middle field (solid stone, no drawer)
append ap (bx "tmp" [tx1-6, secY[2]+15, fz0+22] [tx1, secY[3]-15, fz1-22] LF mStone)
-- stone drawer fronts (flush, 3mm gaps)
local dr = #()
for pr in #(#(ya+30, secY[2]-15), #(secY[3]+15, yb-30)) do
  append ap (bx "tmp" [tx1-6, pr[1]+g, fz0+22+g] [tx1-0.5, pr[2]-g, fz1-22-g] LF mStone)
local apr = attachAll ap "FURN_Bath_Vanity_W_Apron"; apr.material = mStone
local kn = #()
for yy in #((ya+30+secY[2]-15)/2.0, (secY[3]+15+yb-30)/2.0) do append kn (knob [tx1, yy, (fz0+fz1)/2.0] LF)
-- face frame
local ff = #(); local st = 45.0; local rl = 45.0
for yy in #(ya, secY[2]-st/2, secY[3]-st/2, yb-st) do append ff (bx "tmp" [xC, yy, zK] [xF, yy+st, zA] LF mWood)
append ff (bx "tmp" [xC, ya, zA-rl] [xF, yb, zA] LF mWood)
append ff (bx "tmp" [xC, ya, zK] [xF, yb, zK+rl] LF mWood)
local zt = zA - rl; local zb = zK + rl
local fronts = #(); local hinges = #()
-- south bank: 3 drawers (graduated)
local sy0 = ya + st + g; local sy1 = secY[2] - st/2 - g
local hs = #(140.0, 0.0, 0.0); local avail = zt - zb - 2*30; hs[2] = (avail - 140)/2.0; hs[3] = hs[2]
local zc = zt
for i = 1 to 3 do (
  local z1 = zc; local z0 = zc - hs[i]
  append fronts (rpFront "tmp" (sy1-sy0) (z1-z0-2*g) (if i == 1 then 38.0 else 55.0) (xF-22) sy0 (z0+g) LF mWood)
  append kn (knob [xF, (sy0+sy1)/2.0, (z0+z1)/2.0] LF)
  zc = z0 - 30
  if i < 3 do append ff (bx "tmp" [xC, ya+st, zc] [xF, secY[2]-st/2, z0] LF mWood))
-- middle: pair of doors
local m0 = secY[2] + st/2 + g; local m1 = secY[3] - st/2 - g; local mm = (m0+m1)/2.0
append fronts (rpFront "tmp" (mm-g/2-m0) (zt-zb-2*g) 65.0 (xF-22) m0 (zb+g) LF mWood)
append fronts (rpFront "tmp" (m1-mm-g/2) (zt-zb-2*g) 65.0 (xF-22) (mm+g/2) (zb+g) LF mWood)
for yy in #(mm-48, mm+48) do append kn (knob [xF, yy, zt-110] LF)
for yy in #(m0, m1-12) do for zz in #(zb+80, zt-150) do (
  local h = Cylinder radius:5 height:70 sides:10 pos:[xF+1, yy+6, zz]; LF.addNode h; append hinges h)
-- north: drawer over door
local n0 = secY[3] + st/2 + g; local n1 = yb - st - g; local zd = zt - 150
append ff (bx "tmp" [xC, secY[3]+st/2, zd-30] [xF, yb-st, zd] LF mWood)
append fronts (rpFront "tmp" (n1-n0) (zt-zd-2*g) 38.0 (xF-22) n0 (zd+g) LF mWood)
append fronts (rpFront "tmp" (n1-n0) (zd-30-zb-2*g) 60.0 (xF-22) n0 (zb+g) LF mWood)
append kn (knob [xF, (n0+n1)/2.0, (zd+zt)/2.0] LF)
append kn (knob [xF, n0+50, zd-130] LF)
for zz in #(zb+80, zd-180) do (local h = Cylinder radius:5 height:70 sides:10 pos:[xF+1, n1-6, zz]; LF.addNode h; append hinges h)
local o1 = attachAll ff "FURN_Bath_Vanity_W2_FaceFrame"; o1.material = mWood
local o2 = attachAll fronts "FURN_Bath_Vanity_W2_Fronts"; o2.material = mWood
local o3 = attachAll kn "FURN_Bath_Vanity_W2_Knobs"; o3.material = mNk
local o4 = attachAll hinges "FURN_Bath_Vanity_W2_Hinges"; o4.material = mHinge
-- wall-mounted faucet with lever handles
local bas = getNodeByName "FURN_Bath_Vanity_W_Basin"
local yc = (bas.min.y + bas.max.y)/2.0
local xw = x0 + 22; local zf = tz1 + 130
local fp = #()
fn tubeX p r l lay = (local c = Cylinder radius:r height:l sides:20 pos:p; c.dir = [1,0,0]; lay.addNode c; c)
for dy in #(-160, 0, 160) do (append fp (tubeX [xw, yc+dy, zf] 30 6 LF); append fp (tubeX [xw+6, yc+dy, zf] 22 10 LF))
-- spout: horizontal then curving down
local sp = SplineShape(); addNewSpline sp
for p in #([xw+16, yc, zf], [xw+120, yc, zf], [xw+175, yc, zf-5], [xw+195, yc, zf-40], [xw+197, yc, zf-62]) do addKnot sp 1 #smooth #curve p
updateShape sp; sp.render_renderable = true; sp.render_displayRenderMesh = true; sp.render_thickness = 24; sp.render_sides = 16
convertToMesh sp; LF.addNode sp; append fp sp
-- levers pointing outward
for sgn in #(-1, 1) do (
  local yy = yc + sgn*160
  append fp (tubeX [xw+16, yy, zf] 9 38 LF)
  local lv = Cylinder radius:6.5 height:120 sides:16 pos:[xw+52, yy, zf]; lv.dir = [0, sgn, 0]; LF.addNode lv; append fp lv
  local cap = Sphere radius:7 segs:12 pos:[xw+52, yy + sgn*120, zf]; LF.addNode cap; append fp cap)
local fau = attachAll fp "FURN_Bath_Vanity_W_Faucet_Wall"; fau.material = mNk
)
for o in objects where matchPattern o.name pattern:"tmp*" do format "LEFTOVER %\n" o.name to:ClaudeOut
saveMaxFile (maxFilePath + maxFileName) quiet:true
local r = renderers.current
r.progressive_timeLimit = 30000; r.mtlOverride_enabled = true
local cc = CoronaCam targeted:true pos:[29900,16450,1300] fov:55
cc.target.pos = [28600,17250,750]
local b1 = render camera:cc outputwidth:900 outputheight:900 vfb:false
b1.filename = ClaudeBridgeRoot + "\\outbox\\renders\\2023_vanity_close.jpg"; save b1; close b1
cc.pos = [29700,17900,1500]; cc.target.pos = [30906,18900,1350]
local b2 = render camera:cc outputwidth:800 outputheight:1000 vfb:false
b2.filename = ClaudeBridgeRoot + "\\outbox\\renders\\2023_door_close.jpg"; save b2; close b2
local tg = cc.target; delete cc; try (if isValidNode tg do delete tg) catch()
r.progressive_timeLimit = 25000
"DETAIL_OK"
)
