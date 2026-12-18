-- lib_selftest.ms : builds test geometry with every helper in lib_build.ms, checks it, deletes it.
-- Safe to run in any scene (removes every node it created). Set the path to your copy of lib_build.ms.
fileIn @"C:\path\to\claude-3dsmax-bridge\skills\3dsmax-bridge-modeling\scripts\maxscript\lib_build.ms"
format "lib loaded: %\n" (cbGetLayer != undefined) to:ClaudeOut
(
local maxH = 0
for o in objects do maxH = amax maxH o.inode.handle
local made = #()
local L = cbGetLayer "zz_TOOLKIT_TEST"
local res = #()
fn chk nm ok = (format "% %\n" nm ok to:ClaudeOut)
try (local b = cbBox "zzT_box" [0,0,0] [100,200,300] L undefined; append made b; chk "cbBox" (abs (b.max.z - 300) < 0.01 and abs (b.max.y - 200) < 0.01)) catch (chk "cbBox ERR" (getCurrentException()))
try (local a1 = cbBox "zzT_a1" [0,0,0] [10,10,10] L undefined; local a2 = cbBox "zzT_a2" [20,0,0] [30,10,10] L undefined; local attObj = cbAttachAll #(a1,a2) "zzT_att"; append made attObj; chk "cbAttachAll" (polyop.getNumFaces attObj == 12)) catch (chk "cbAttachAll ERR" (getCurrentException()))
try (local s = cbSlabWithHole "zzT_slab" 0 500 0 1600 120 480 600 1060 0 220 40 L undefined; append made s; chk "cbSlabWithHole" (s.max.z > 219 and s.max.x > 499 and (polyop.getNumFaces s) > 10)) catch (chk "cbSlabWithHole ERR" (getCurrentException()))
try (local bs = cbBasin "zzT_basin" 300 830 359 461 170 220 40 L undefined; append made bs; chk "cbBasin" (abs (bs.max.z - 220) < 1 and abs (bs.min.z - 50) < 1)) catch (chk "cbBasin ERR" (getCurrentException()))
try (local k = cbKnobX [500,300,400] L; append made k; chk "cbKnobX" (k.max.x > 520)) catch (chk "cbKnobX ERR" (getCurrentException()))
try (local d = cbDrapePanel "zzT_drape" 0 500 1000 2500 5 6.0 L undefined; append made d; chk "cbDrapePanel" (d.max.z > 2499 and d.min.z < 6)) catch (chk "cbDrapePanel ERR" (getCurrentException()))
try (local r = cbRingShape 400 300 300 200 0 0 0 innerRadius:20; addModifier r (Extrude amount:10); convertToPoly r; append made r; chk "cbRingShape" (r.max.x > 199)) catch (chk "cbRingShape ERR" (getCurrentException()))
try (local bv = cbBevel (cbRectShape 200 100 0 0 0) 5 0 3 -4; append made bv; chk "cbBevel" (bv.max.z > 7.9)) catch (chk "cbBevel ERR" (getCurrentException()))
try (local t1 = cbBox "zzT_s1" [0,0,0] [100,100,100] L undefined; append made t1; cbScaleAbout #(t1) [0,0,0] [0.5,0.5,0.5]; chk "cbScaleAbout" (abs (t1.max.x - 50) < 0.1)) catch (chk "cbScaleAbout ERR" (getCurrentException()))
try (local bb = cbBounds made; chk "cbBounds" (bb[2].z > 2499)) catch (chk "cbBounds ERR" (getCurrentException()))
try (local hb = cbBox "zzT_hit" [1000,-50,0] [1100,50,100] L undefined; append made hb; local hp = cbHit hb [0,0,50] [1,0,0]; chk "cbHit" (hp != undefined and abs (hp.x - 1000) < 0.1)) catch (chk "cbHit ERR" (getCurrentException()))
try (local mb = cbBox "zzT_mv" [0,0,0] [100,100,100] L undefined; append made mb; convertToPoly mb; addModifier mb (Edit_Poly()); local n = cbMoveBaseVerts mb [-1,-1,90] [101,101,110] [0,0,50]; chk "cbMoveBaseVerts" (n == 4 and abs (mb.max.z - 150) < 0.1)) catch (chk "cbMoveBaseVerts ERR" (getCurrentException()))
try (chk "cbFindMat(undefined ok)" ((cbFindMat "___none___") == undefined)) catch (chk "cbFindMat ERR" (getCurrentException()))
local extra = for o in objects where o.inode.handle > maxH collect o
format "new nodes to remove: %\n" extra.count to:ClaudeOut
delete extra
for o in objects where matchPattern o.name pattern:"zzT_*" do delete o
LayerManager.deleteLayerByName "zz_TOOLKIT_TEST"
format "leftover:% layer:%\n" (for o in objects where o.layer.name == "zz_TOOLKIT_TEST" collect o.name) (LayerManager.getLayerFromName "zz_TOOLKIT_TEST") to:ClaudeOut
"LIBTEST_DONE"
)
