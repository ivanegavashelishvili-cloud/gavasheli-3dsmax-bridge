-- preview_render.ms : small test renders for lighting checks. Restores every setting it touches.
-- Output: claude_max\outbox\renders\<PREFIX>_<camera>.png  -> stage and run exposure_check.py
(
local EXPECTED_FILE = ""
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
local out = ClaudeOut
local r = renderers.current
if classof r != Corona do throw "Renderer is not Corona"

-- ===== SETTINGS =====
local CAMS = #("CAM_Bedroom_01_3x2")   -- camera names
local LONG_SIDE = 800                  -- px of the longer side
local TIME_MS = 20000                  -- progressive time limit for the test
local CLAY = true                      -- use the scene's material override (clay) for light checks
local PREFIX = "L01"                   -- variant name, e.g. "L01_morning"
local HIDE_LAYER_PATTERNS = #("00_CAD*")   -- layers switched off during the render
-- ====================

makeDir (ClaudeBridgeRoot + "\\outbox\\renders")
local tl0 = r.progressive_timeLimit
local pl0 = r.progressive_passLimit
local ov0 = r.mtlOverride_enabled
local offL = #()
for i = 0 to LayerManager.count - 1 do (
  local l = LayerManager.getLayer i
  local hit = false
  for p in HIDE_LAYER_PATTERNS do if matchPattern l.name pattern:p do hit = true
  if hit and l.on do (append offL l; l.on = false)
)
try (
  r.progressive_timeLimit = TIME_MS
  r.progressive_passLimit = 0
  if CLAY and r.mtlOverride == undefined then format "WARN|no clay material set (mtlOverride undefined); rendering with materials\n" to:out
  else r.mtlOverride_enabled = CLAY
  for nm in CAMS do (
    local c = getNodeByName nm
    if c == undefined then (format "MISSING_CAMERA|%\n" nm to:out) else (
      local w = LONG_SIDE; local h = LONG_SIDE
      local rm = undefined
      for m in c.modifiers where classof m == CameraResolutionMod do rm = m
      if rm != undefined do (
        local ratio = (rm.width as float) / rm.height
        if ratio >= 1.0 then (w = LONG_SIDE; h = (LONG_SIDE / ratio) as integer) else (h = LONG_SIDE; w = (LONG_SIDE * ratio) as integer)
      )
      local t0 = timeStamp()
      local bm = render camera:c outputwidth:w outputheight:h vfb:false quiet:true progressbar:false
      local f = ClaudeBridgeRoot + "\\outbox\\renders\\" + PREFIX + "_" + nm + ".png"
      bm.filename = f; save bm; close bm
      format "RENDER|%|%x%|ms:%|%\n" nm w h (timeStamp() - t0) f to:out
    )
  )
) catch (format "RENDER_ERROR|%\n" (getCurrentException()) to:out)
r.progressive_timeLimit = tl0
r.progressive_passLimit = pl0
r.mtlOverride_enabled = ov0
for l in offL do l.on = true
"PREVIEW_OK"
)
