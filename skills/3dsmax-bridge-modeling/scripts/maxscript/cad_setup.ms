-- cad_setup.ms : stage 1. Import a DWG, put its layers under 00_CAD_References, freeze them (normal display, own
-- colours, non-renderable), prefix the objects CAD_, create the scene layers, and dump the spline layers so the
-- plan coordinates can be read. Assembled from scripts run in real scenes (959, 003, 1137, 1152).
(
-- SETTINGS --------------------------------------------------------------
local EXPECTED_FILE = ""                         -- e.g. "MyScene.max"; "" = no check
local DWG = ""                                   -- full path of the DWG to import; "" = use what is already in the scene
local CAD_PARENT = "00_CAD_References"           -- or a revision layer such as "00_CAD_Rev_20261213" (a child of it)
local DWG_LAYER_PATTERN = "*"                    -- layers created by the import (check the names after a first run)
local SHIFT = [0,0,0]                            -- move the imported CAD (match a column or a corner to the scene)
local DUMP_PATTERN = "*"                         -- which CAD objects to list with their knots
-- -----------------------------------------------------------------------
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
fn getL nm par = (local Ly = LayerManager.getLayerFromName nm; if Ly == undefined do Ly = LayerManager.newLayerFromName nm; if par != undefined do Ly.setParent (LayerManager.getLayerFromName par); Ly)
local before = for i = 0 to LayerManager.count-1 collect (LayerManager.getLayer i).name
if DWG != "" do (
	if not (doesFileExist DWG) do throw ("DWG not found: " + DWG)
	importFile DWG #noPrompt          -- merges into the scene; DWG text comes in as splines
)
try (
undo "Claude Scene Build" on (
	(LayerManager.getLayer 0).current = true
	local cad = getL "00_CAD_References" undefined
	local par = if CAD_PARENT == "00_CAD_References" then cad else getL CAD_PARENT "00_CAD_References"
	for n in #("01_ARCH_Walls_Floors_Ceilings","01_ARCH_Ceilings","02_ARCH_Doors_Windows","03_FURN_Main","04_DECOR_Props","05_LGT_Lights","06_CAM_Cameras") do getL n undefined
	local newL = #()
	for i = 0 to LayerManager.count-1 do (
		local Ly = LayerManager.getLayer i
		if findItem before Ly.name == 0 and matchPattern Ly.name pattern:DWG_LAYER_PATTERN do append newL Ly
	)
	local n = 0
	for Ly in newL do (
		Ly.setParent par
		Ly.isFrozen = true; Ly.renderable = false; Ly.boxMode = false
		local nodes; Ly.nodes &nodes
		for o in nodes do (
			o.isFrozen = false
			if SHIFT != [0,0,0] do move o SHIFT
			o.showFrozenInGray = false; o.boxMode = false; o.renderable = false
			if not (matchPattern o.name pattern:"CAD_*") do (
				local nm = substituteString (substituteString o.name "Layer:" "") "Block:" ""
				o.name = "CAD_" + nm
			)
			o.isFrozen = true
			n += 1
		)
	)
	par.isFrozen = true; par.renderable = false
	format "CAD layers:% objects:%\n" newL.count n to:ClaudeOut
)
) catch (format "CAD ERR %\n" (getCurrentException()) to:ClaudeOut)
-- layer report
for i = 0 to LayerManager.count-1 do (
	local Ly = LayerManager.getLayer i
	local nodes; Ly.nodes &nodes
	local p = Ly.getParent()
	format "LAYER|%|parent:%|objs:%|frozen:%\n" Ly.name (if p != undefined then p.name else "-") nodes.count Ly.isFrozen to:ClaudeOut
)
-- spline dump (world coordinates) for reading walls, openings and rooms
for o in shapes where matchPattern o.name pattern:"CAD_*" and matchPattern o.name pattern:DUMP_PATTERN do (
	format "SHAPE|%|layer:%|splines:%\n" o.name o.layer.name (numSplines o) to:ClaudeOut
	for s = 1 to numSplines o do (
		local pts = for k = 1 to numKnots o s collect (getKnotPoint o s k)
		format "  S%|closed:%|%\n" s (isClosed o s) pts to:ClaudeOut
	)
)
"CAD_SETUP_OK"
)
