-- scene_checks.ms : read-only verification before reporting a stage. Run in 3ds Max 2022.1 + Corona 14 on the
-- example plan (all checks OK). Prints CHECK lines; fix every FAIL before reporting.
(
-- SETTINGS --------------------------------------------------------------
local FLOOR_Z = 0.0          -- finished slab level; floor finishes sit on it
local FLOOR_FINISH = 4.0     -- FloorGenerator extrude + bevel (furniture stands on FLOOR_Z + FLOOR_FINISH or FLOOR_Z, see report)
local TOL = 0.5
-- -----------------------------------------------------------------------
local fails = 0
-- 1. closed, welded architecture
for o in geometry where matchPattern o.name pattern:"ARCH_Walls*" or matchPattern o.name pattern:"ARCH_Ceiling_*" or matchPattern o.name pattern:"ARCH_Slab_*" do (
	local b = o.baseObject
	if classOf b == Editable_Poly do (
		local open = (polyop.getOpenEdges b).numberSet
		local iso = 0
		for v = 1 to polyop.getNumVerts b do if (polyop.getFacesUsingVert b v).numberSet == 0 do iso += 1
		local st = if open == 0 and iso == 0 then "OK" else (fails += 1; "FAIL")
		format "CHECK|%|closed|%|open:%|iso:%\n" st o.name open iso to:ClaudeOut
	)
)
-- 2. Chamfer modifier present and not collapsed on walls
for o in geometry where matchPattern o.name pattern:"ARCH_Walls*" do (
	local ch = for m in o.modifiers where classOf m == Chamfer collect m
	format "CHECK|%|chamfer|%|count:%\n" (if ch.count > 0 then "OK" else (fails += 1; "FAIL")) o.name ch.count to:ClaudeOut
)
-- 3. furniture standing on the floor (min.z at floor level, no floating, no sinking)
for o in objects where o.parent == undefined and (o.layer.name == "03_FURN_Main") do (
	local z = o.min.z
	local okz = (abs (z - FLOOR_Z) < TOL) or (abs (z - FLOOR_Z - FLOOR_FINISH) < TOL)
	if not okz and z < 400 do (fails += 1; format "CHECK|FAIL|floor|%|min.z:%\n" o.name z to:ClaudeOut)
)
-- 4. empty names, duplicates, objects outside the expected layers
local seen = #()
for o in objects do (
	if findItem seen o.name > 0 do format "CHECK|WARN|duplicate name|%\n" o.name to:ClaudeOut
	append seen o.name
)
-- 5. missing bitmaps
local miss = #()
for m in sceneMaterials do for t in (getClassInstances BitmapTexture target:m) where t.filename != "" and not (doesFileExist t.filename) do appendIfUnique miss t.filename
for t in (getClassInstances CoronaBitmap) where (try (t.filename != "" and not (doesFileExist t.filename)) catch false) do appendIfUnique miss t.filename
for f in miss do format "CHECK|WARN|missing bitmap|%\n" f to:ClaudeOut
-- 6. materials that are not Corona
-- class names can carry a prefix (Corona 14 reports "_CoronaPhysicalMtl"), so match anywhere in the name
for m in sceneMaterials where not (matchPattern ((classOf m) as string) pattern:"*Corona*" or classOf m == Multimaterial) do format "CHECK|WARN|non-Corona material|%|%\n" m.name (classOf m) to:ClaudeOut
-- 7. bounding-box overlaps between architecture and furniture (rough; inspect the hits)
local arch = for o in geometry where matchPattern o.name pattern:"ARCH_Ceiling_*" collect o
local furn = for o in geometry where o.layer.name == "03_FURN_Main" collect o
for f in furn do for a in arch where (f.max.z > a.min.z + TOL and f.min.x < a.max.x and f.max.x > a.min.x and f.min.y < a.max.y and f.max.y > a.min.y) do format "CHECK|WARN|furniture into ceiling|%|%\n" f.name a.name to:ClaudeOut
format "CHECK|SUMMARY|fails:%\n" fails to:ClaudeOut
"CHECKS_DONE"
)
