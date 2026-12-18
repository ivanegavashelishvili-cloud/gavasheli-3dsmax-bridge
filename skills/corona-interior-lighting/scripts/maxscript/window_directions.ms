-- window_directions.ms : READ-ONLY. Lists window glass with outward direction, size and centre,
-- and suggests sun direction vectors for each window.
-- Set ROOM_PT to the room centre or the camera eye (world, mm) so "outward" is resolved.
(
local out = ClaudeOut
local ROOM_PT = undefined          -- e.g. [29400, 22400, 1300]; undefined = take the scene centre of all glass
local PATTERNS = #("OPEN_Window_Glass*", "OPEN_*Window*Glass*", "OPEN_*Glass*")
local NORTH = [0, 1, 0]            -- plan north; change if the drawing says otherwise

fn matchAny s pats = (local h = false; for p in pats do if matchPattern s pattern:p do h = true; h)
-- glass IDs inside a Multimaterial (windows built as one object with a glass sub-material)
fn glassIdsOf mat = (
  local ids = #()
  if mat != undefined and classof mat == Multimaterial do (
    for i = 1 to mat.materialList.count do (
      local s = mat.materialList[i]
      if s != undefined and classof s == CoronaPhysicalMtl and s.refractionAmount > 0.5 do append ids mat.materialIDList[i]
    )
  )
  ids
)
local glass = for o in geometry where not o.isHidden and matchAny o.name PATTERNS and not matchPattern o.name pattern:"*Shower*" and not matchPattern o.name pattern:"*Door*" collect o
local faceIds = for o in glass collect #()          -- empty = use all faces
if glass.count == 0 do (
  for o in geometry where not o.isHidden and matchPattern o.name pattern:"OPEN_Window*" do (
    local ids = glassIdsOf o.material
    if ids.count > 0 do (append glass o; append faceIds ids)
  )
  format "INFO: no separate glass objects; using glass sub-material faces of % window objects\n" glass.count to:out
)
if glass.count == 0 do (format "NO_GLASS: no objects match % and no OPEN_Window* object has a glass sub-material\n" PATTERNS to:out)
if ROOM_PT == undefined and glass.count > 0 do (
  local s = [0,0,0]; for o in glass do s += (o.min + o.max) / 2.0
  ROOM_PT = s / glass.count
  format "ROOM_PT not set; using the centre of all glass %. Set it for correct outward directions.\n" ROOM_PT to:out
)
fn azOf v = (local a = atan2 v.y v.x; if a < 0 do a += 360.0; a)
fn dirFrom azDeg elDeg = [cos elDeg * cos azDeg, cos elDeg * sin azDeg, sin elDeg]

for gi = 1 to glass.count do (
  local o = glass[gi]
  local ids = faceIds[gi]
  local m = snapshotAsMesh o
  local faces = for f = 1 to m.numfaces where ids.count == 0 or findItem ids (getFaceMatID m f) > 0 collect f
  local best = 0.0; local bn = [0,0,1]
  for f in faces do (local a = meshop.getFaceArea m f; if a > best do (best = a; bn = getFaceNormal m f))
  local area = 0.0
  for f in faces do (if abs (dot (getFaceNormal m f) bn) > 0.95 do area += meshop.getFaceArea m f)
  try (delete m) catch ()
  local c = (o.min + o.max) / 2.0
  local h = [bn.x, bn.y, 0.0]
  if length h < 0.3 then (
    format "WIN|%|horizontal glass (skylight)|centre:%|area_m2:%\n" o.name c (area / 2.0e6) to:out
  ) else (
    local n = normalize h
    local v = c - ROOM_PT; v.z = 0
    if (dot n v) < 0 do n = -n
    local az = azOf n
    local compassDeg = mod ((azOf NORTH) - az + 360.0) 360.0    -- 0 = north, 90 = east (clockwise)
    local wdt = sqrt ((o.max.x - o.min.x)^2 + (o.max.y - o.min.y)^2)
    format "WIN|%|centre:%|outward:%|azimuth_deg:%|compass_deg:%|width:%|height:%|sill:%|area_m2:%\n" \
      o.name c n az compassDeg wdt (o.max.z - o.min.z) o.min.z (area / 2.0e6) to:out
    -- suggested sun directions (vector from the scene toward the sun) for this window
    for side in #(-35.0, 35.0) do (
      for el in #(22.0, 40.0) do format "SUNDIR|%|side:%|elev:%|d:%\n" o.name side el (dirFrom (az + side) el) to:out
    )
  )
)
"WIN_OK"
)
