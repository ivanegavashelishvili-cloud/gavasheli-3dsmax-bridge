-- layers_sort.ms : create the scene's layer structure and put every object on its layer automatically.
-- Run after every stage (and after the user merges models). Undoable. Run in 3ds Max 2022.1 on the example plan:
-- prefixed objects and cameras moved, room sublayers created, an unprefixed object listed.
--   by prefix:  CAD_ stays under 00_CAD_References | ARCH_Ceiling_* -> 01_ARCH_Ceilings | ARCH_ -> 01_ARCH_Walls_Floors_Ceilings
--               OPEN_ -> 02_ARCH_Doors_Windows | FURN_, GRP_ -> 03_FURN_Main | DEC_ -> 04_DECOR_Props
--               LGT_ -> 05_LGT_Lights | CAM_ -> 06_CAM_Cameras
--   no prefix:  cameras -> 06, lights -> 05, everything else is listed as UNSORTED (never renamed or guessed)
--   room sublayers: with ROOMS set, 03_FURN_<Room>, 04_DECOR_<Room>, 05_LGT_<Room>, 06_CAM_<Room> are created
--               under their main layers (empty ones too, ready for later content), and objects whose name
--               contains _<Room>_ or ends in _<Room> go there
-- Objects already on a sublayer of the right main layer stay where they are. 00_CAD* and 99_OLD* are not touched.
-- A group moves with all its children.
(
-- SETTINGS --------------------------------------------------------------
local EXPECTED_FILE = ""            -- e.g. "MyScene.max"; "" = no check
local ROOMS = #()                   -- e.g. #("Living", "Bedroom", "Bath"); #() = no room sublayers
local DRY_RUN = false               -- true: only report what would move
-- -----------------------------------------------------------------------
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
fn getL nm par = (
	local Ly = LayerManager.getLayerFromName nm
	if Ly == undefined do Ly = LayerManager.newLayerFromName nm
	if par != undefined do Ly.setParent (LayerManager.getLayerFromName par)
	Ly
)
fn topOf Ly = (local t = Ly; while t.getParent() != undefined do t = t.getParent(); t)
fn addTree Ly o = (Ly.addNode o; for c in o.children do addTree Ly c)
local MAIN = #("00_CAD_References","01_ARCH_Walls_Floors_Ceilings","01_ARCH_Ceilings","02_ARCH_Doors_Windows","03_FURN_Main","04_DECOR_Props","05_LGT_Lights","06_CAM_Cameras")
local RULES = #(#("ARCH_Ceiling_*","01_ARCH_Ceilings"), #("ARCH_*","01_ARCH_Walls_Floors_Ceilings"), #("OPEN_*","02_ARCH_Doors_Windows"), \
	#("FURN_*","03_FURN_Main"), #("GRP_*","03_FURN_Main"), #("DEC_*","04_DECOR_Props"), #("LGT_*","05_LGT_Lights"), #("CAM_*","06_CAM_Cameras"))
local ROOMPARENTS = #(#("03_FURN_","03_FURN_Main"), #("04_DECOR_","04_DECOR_Props"), #("05_LGT_","05_LGT_Lights"), #("06_CAM_","06_CAM_Cameras"))
local moved = 0; local kept = 0; local unsorted = #()
try (
undo "Claude Scene Build" on (
	if not DRY_RUN do (
		for n in MAIN do getL n undefined
		for r in ROOMS do for rp in ROOMPARENTS do getL (rp[1] + r) rp[2]
	)
	(LayerManager.getLayer 0).current = true
	for o in objects where o.parent == undefined do (
		local cur = o.layer
		local top = (topOf cur).name
		if matchPattern top pattern:"00_CAD*" or matchPattern top pattern:"99_OLD*" or matchPattern cur.name pattern:"99_OLD*" or matchPattern o.name pattern:"CAD_*" then kept += 1
		else (
			local target = undefined
			for r in RULES while target == undefined do if matchPattern o.name pattern:r[1] do target = r[2]
			if target == undefined do (
				if superClassOf o == camera then target = "06_CAM_Cameras"
				else if superClassOf o == light then target = "05_LGT_Lights"
				else if classOf o == Targetobject then target = "06_CAM_Cameras"
			)
			if target == undefined then append unsorted o.name
			else (
				-- room sublayer
				local sub = undefined
				for rp in ROOMPARENTS where rp[2] == target do for r in ROOMS where sub == undefined do
					if matchPattern o.name pattern:("*_" + r + "_*") or matchPattern o.name pattern:("*_" + r) do sub = rp[1] + r
				local dest = if sub != undefined then sub else target
				if cur.name == dest or (sub == undefined and top == target) then kept += 1
				else (
					format "MOVE|%|% -> %\n" o.name cur.name dest to:ClaudeOut
					if not DRY_RUN do addTree (getL dest undefined) o
					moved += 1
				)
			)
		)
	)
)
) catch (format "LAYERS ERR %\n" (getCurrentException()) to:ClaudeOut)
for n in unsorted do format "UNSORTED|%\n" n to:ClaudeOut
format "LAYERS|moved:%|kept:%|unsorted:%|dry:%\n" moved kept unsorted.count DRY_RUN to:ClaudeOut
-- layer tree
for i = 0 to LayerManager.count-1 do (
	local Ly = LayerManager.getLayer i
	local nodes; Ly.nodes &nodes
	local p = Ly.getParent()
	format "LAYER|%|parent:%|objs:%\n" Ly.name (if p != undefined then p.name else "-") nodes.count to:ClaudeOut
)
"LAYERS_OK"
)
