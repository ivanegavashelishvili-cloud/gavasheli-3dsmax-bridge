-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Chunky stone counter, no overhang, integrated sink, a drawer each side with 3 mm reveals.
(
if maxFileName != "MyScene.max" do throw ("WRONG FILE: " + maxFileName)
local bk = maxFilePath + "MyScene_backup_before_review2.max"
saveMaxFile bk useNewFile:false quiet:true
format "backup: % %\n" bk (doesFileExist bk) to:ClaudeOut
fn getL nm = (local l = LayerManager.getLayerFromName nm; if l == undefined do l = LayerManager.newLayerFromName nm; l)
local LF = getL "03_FURN_Bath"; local LD = getL "04_DECOR_Bath"; local LOLD = getL "99_OLD_Bath_Hidden"
fn bx nm p0 p1 lay m = (
  local b = Box length:(p1.y-p0.y) width:(p1.x-p0.x) height:(p1.z-p0.z)
  b.pos = [(p0.x+p1.x)/2.0, (p0.y+p1.y)/2.0, p0.z]
  b.name = nm; lay.addNode b; if m != undefined do b.material = m; b)
fn attachAll arr nm = (local b = arr[1]; convertToPoly b; for i = 2 to arr.count do (convertToPoly arr[i]; polyop.attach b arr[i]); b.name = nm; b)
-- E) chunky stone countertop, no overhang, integrated sink, drawer each side
try (
  local mS = (getNodeByName "FURN_Bath_Vanity_W_Apron").material
  for nm in #("FURN_Bath_Vanity_W_Top","FURN_Bath_Vanity_W_Apron","FURN_Bath_Vanity_W_Basin") do (local o = getNodeByName nm; if o != undefined do (LOLD.addNode o; o.isHidden = true))
  local X0 = 28303.1; local XF = 28828.0; local X1 = 28838.0
  local Y0 = 16245.5; local Y1 = 17921.9; local Z0 = 694.0; local Z1 = 914.4
  local SX0 = 28418.6; local SX1 = 28778.6; local SY0 = 16852.7; local SY1 = 17314.7
  local r1 = Rectangle width:(XF-X0) length:(Y1-Y0) pos:[(X0+XF)/2.0,(Y0+Y1)/2.0,Z0]
  local r2 = Rectangle width:(SX1-SX0) length:(SY1-SY0) cornerRadius:40 pos:[(SX0+SX1)/2.0,(SY0+SY1)/2.0,Z0]
  convertToSplineShape r1; convertToSplineShape r2
  addAndWeld r1 r2 -1.0
  addModifier r1 (Extrude amount:(Z1-Z0) capStart:true capEnd:true segs:1)
  convertToPoly r1; r1.name = "FURN_Bath_Vanity_W_Counter"; LF.addNode r1; r1.material = mS
  -- integrated basin
  local bd = 170.0; local f = 40.0
  local cb = ChamferBox width:(SX1-SX0-1) length:(SY1-SY0-1) height:(bd+f) fillet:f fillet_segments:4
  cb.pos = [(SX0+SX1)/2.0, (SY0+SY1)/2.0, Z1-bd]
  convertToPoly cb
  local del = #{}
  for fi = 1 to polyop.getNumFaces cb do (if (polyop.getFaceCenter cb fi).z > Z1 - 0.5 do del[fi] = true)
  polyop.deleteFaces cb del delIsoVerts:true
  polyop.flipNormals cb #all
  cb.name = "FURN_Bath_Vanity_W_IntegratedSink"; LF.addNode cb; cb.material = mS
  -- front skin with drawer reveals (3mm)
  local g = 3.0; local dz0 = 724.0; local dz1 = 884.0
  local D1 = #(16330.0, 16790.0); local D2 = #(17377.0, 17837.0)
  local sk = #()
  append sk (bx "sk" [XF,Y0,Z0] [X1,Y1,dz0-g] LF mS)
  append sk (bx "sk" [XF,Y0,dz1+g] [X1,Y1,Z1] LF mS)
  append sk (bx "sk" [XF,Y0,dz0-g] [X1,D1[1]-g,dz1+g] LF mS)
  append sk (bx "sk" [XF,D1[2]+g,dz0-g] [X1,D2[1]-g,dz1+g] LF mS)
  append sk (bx "sk" [XF,D2[2]+g,dz0-g] [X1,Y1,dz1+g] LF mS)
  attachAll sk "FURN_Bath_Vanity_W_CounterFront"
  local dr = #((bx "d" [XF+1,D1[1],dz0] [X1,D1[2],dz1] LF mS), (bx "d" [XF+1,D2[1],dz0] [X1,D2[2],dz1] LF mS))
  attachAll dr "FURN_Bath_Vanity_W_CounterDrawers"
  -- knobs: remove old apron knobs, add two new
  local kn = getNodeByName "FURN_Bath_Vanity_W2_Knobs"
  local mK = kn.material
  local kd = #{}
  for fi = 1 to polyop.getNumFaces kn do (if (polyop.getFaceCenter kn fi).z > 694 do kd[fi] = true)
  polyop.deleteFaces kn kd delIsoVerts:true
  local zc = (dz0+dz1)/2.0
  for yc in #((D1[1]+D1[2])/2.0, (D2[1]+D2[2])/2.0) do (
    local st = Cylinder radius:5 height:16 sides:16 heightsegs:1; st.dir = [1,0,0]; st.pos = [X1, yc, zc]
    local hd = Sphere radius:13 segs:24; hd.pos = [X1+16+5, yc, zc]; hd.scale = [0.6,1,1]
    convertToPoly st; convertToPoly hd; polyop.attach kn st; polyop.attach kn hd
  )
  format "E counter:%-% sink:%-% knobs faces:%\n" r1.min r1.max cb.min cb.max (polyop.getNumFaces kn) to:ClaudeOut
) catch (format "E ERR %\n" (getCurrentException()) to:ClaudeOut)

redrawViews()
"COUNTER_OK"
)
