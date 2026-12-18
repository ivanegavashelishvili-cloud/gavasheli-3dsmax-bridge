-- tm_stack.ms : safe tone-mapping edits for Corona's operator stack.
-- Copy into an inbox script. Fill the SETTINGS block, keep the functions as they are.
-- Every value is read back; a mismatch prints TM_TRAP (known: Filmic highlight compression).
(
local EXPECTED_FILE = ""   -- guard, e.g. "MyScene.max"
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
local out = ClaudeOut
local r = renderers.current
if classof r != Corona do throw "Renderer is not Corona"

-- canonical top-to-bottom order, used only to place a MISSING operator; existing order is never changed
local CANON = #(CurvesOperatorPlugin, LinearToSrgbOperatorPlugin, AcesOtOperatorPlugin, FilmicOperatorPlugin, \
  ReinhardOperatorPlugin, SaturationOperatorPlugin, ContrastOperatorPlugin, GreenMagentaTintOperatorPlugin, \
  WhiteBalanceImprovedOperatorPlugin, SimpleExposureOperatorPlugin)

fn tmList r = (local a = #(); local op = r.colorMap_pipeline; while op != undefined do (append a op; op = op.colorMappingOperator_nextOperator); a)
fn tmFind r cls = (local f = undefined; for o in (tmList r) where classof o == cls do f = o; f)

-- insert a new operator of class cls after the nearest existing operator that precedes it in CANON
fn tmEnsure r cls canon out = (
  local f = tmFind r cls
  if f != undefined then f else (
    local n = createInstance cls
    n.colorMappingOperator_enabled = true
    local ops = tmList r
    local ci = findItem canon cls
    local prev = undefined
    for o in ops do (local k = findItem canon (classof o); if k > 0 and k < ci do prev = o)
    if prev == undefined then (
      n.colorMappingOperator_nextOperator = r.colorMap_pipeline
      r.colorMap_pipeline = n
    ) else (
      n.colorMappingOperator_nextOperator = prev.colorMappingOperator_nextOperator
      prev.colorMappingOperator_nextOperator = n
    )
    format "TM_ADDED|%\n" cls to:out
    n
  )
)

fn tmSet op prop val out = (
  local before = getProperty op prop
  setProperty op prop val
  local back = getProperty op prop
  local ok = if classof val == Float or classof val == Integer then abs (back - val) < 0.0005 else back == val
  if ok then format "TM_SET|%|%|% -> %\n" (classof op) prop before back to:out
  else format "TM_TRAP|%|%|wanted:%|got:% (set it in the VFB by hand)\n" (classof op) prop val back to:out
  ok
)

fn tmDump r out = (
  local i = 0
  for op in (tmList r) do (
    i += 1
    format "TM|%|%" i (classof op) to:out
    for p in getPropNames op where p != #colorMappingOperator_nextOperator and p != #colorMappingOperator_id do format " %=%" p (getProperty op p) to:out
    format "\n" to:out
  )
)

undo "Claude Scene Build" on (
  -- ===== SETTINGS: delete lines you do not want to change =====
  tmSet (tmEnsure r SimpleExposureOperatorPlugin CANON out) #colorMappingOperator_simpleExposure -2.3 out
  tmSet (tmEnsure r WhiteBalanceImprovedOperatorPlugin CANON out) #colorMappingOperator_colorTemperature 6500.0 out
  tmSet (tmEnsure r ContrastOperatorPlugin CANON out) #colorMappingOperator_contrast 1.2 out
  tmSet (tmEnsure r ReinhardOperatorPlugin CANON out) #colorMappingOperator_highlightCompression 2.0 out
  tmSet (tmEnsure r FilmicOperatorPlugin CANON out) #colorMappingOperator_richShadows 0.4 out
  -- Filmic highlights: try, expect a possible TM_TRAP
  -- tmSet (tmFind r FilmicOperatorPlugin) #colorMappingOperator_highlightCompression 0.2 out
  -- ============================================================
)
for c in cameras where classof c == CoronaCam and (try c.colorMappingOverride catch false) do format "WARN|camera % overrides tone mapping; renderer stack does not apply to it\n" c.name to:out
tmDump r out
"TM_OK"
)
