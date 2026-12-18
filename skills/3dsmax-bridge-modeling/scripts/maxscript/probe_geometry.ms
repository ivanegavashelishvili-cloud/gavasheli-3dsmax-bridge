-- probe_geometry.ms : read-only. Unique vertex coordinates per axis, modifier stack, base vertex count.
-- Use it before moving vertices or placing new parts against existing ones.
(
-- SETTINGS
local NAMES = #("ARCH_Walls")      -- objects to inspect
local MAX_LIST = 80                -- cap per axis list
-- END SETTINGS
fn uniqSorted arr = (local r = #(); for v in arr do (local f = false; for x in r where abs (x-v) < 0.5 do f = true; if not f do append r v); sort r)
for n in NAMES do (
	local o = getNodeByName n
	if o == undefined then format "% : NOT FOUND\n" n to:ClaudeOut
	else (
		local m = snapshotAsMesh o
		local xs = #(); local ys = #(); local zs = #()
		for i = 1 to m.numverts do (local p = getVert m i; append xs p.x; append ys p.y; append zs p.z)
		local ux = uniqSorted xs; local uy = uniqSorted ys; local uz = uniqSorted zs
		format "% | class:% base:% mods:% | eval verts:% faces:%\n" n (classOf o) (classOf o.baseobject) (for md in o.modifiers collect (classOf md)) m.numverts m.numfaces to:ClaudeOut
		try (format "  base poly verts:% (indices for polyop on .baseobject)\n" (polyop.getNumVerts o.baseobject) to:ClaudeOut) catch ()
		format "  transform identity: %\n" (o.transform == (matrix3 1)) to:ClaudeOut
		format "  X(%): %\n  Y(%): %\n  Z(%): %\n" ux.count (if ux.count > MAX_LIST then "too many" else ux) uy.count (if uy.count > MAX_LIST then "too many" else uy) uz.count (if uz.count > MAX_LIST then "too many" else uz) to:ClaudeOut
		delete m
	)
)
"PROBE_GEOMETRY_OK"
)
