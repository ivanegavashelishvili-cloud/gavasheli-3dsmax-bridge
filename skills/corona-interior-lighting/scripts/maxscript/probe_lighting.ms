-- probe_lighting.ms : READ-ONLY lighting inspection for the Corona interior lighting skill.
-- Copy to claude_max\inbox\NNN_lighting_probe.ms. Optional: set EXPECTED_FILE to guard the scene.
(
local EXPECTED_FILE = ""   -- e.g. "MyScene.max"; empty = no check
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
local out = ClaudeOut
local r = renderers.current
format "FILE|%\n" maxFileName to:out
format "RENDERER|%\n" (classof r) to:out
if classof r != Corona then (
  format "NOT_CORONA: ask the user before switching\n" to:out
) else (
  format "CORONA_VER|%\n" (try (CoronaRenderer.CoronaFp.getCoronaVersion()) catch "?") to:out
  local keys = #(#progressive_timeLimit, #progressive_passLimit, #adaptivity_enable, #adaptivity_targetError, \
    #denoise_filterType, #denoise_blendEnabled, #denoise_blendAmount, #mtlOverride_enabled, #bg_source, \
    #bg_overrideDirect, #bg_texmapDirect, #colorMap_enabled, #lights_samplesMult, #shading_giToAaRatio, \
    #vfb_clearBetweenRenders, #colormap_lightselect_elementNames, #colormap_lightmix_elementNames)
  for k in keys do format "R|%|%\n" k (try (getProperty r k) catch "?") to:out
  -- tone-mapping stack, top to bottom
  local op = r.colorMap_pipeline
  local i = 0
  while op != undefined do (
    i += 1
    format "TM|%|%" i (classof op) to:out
    for p in getPropNames op where p != #colorMappingOperator_nextOperator and p != #colorMappingOperator_id do format " %=%" p (getProperty op p) to:out
    format "\n" to:out
    op = op.colorMappingOperator_nextOperator
  )
)
-- environment
format "ENV|%|use:%\n" environmentMap useEnvironmentMap to:out
if environmentMap != undefined do (
  if classof environmentMap == CoronaBitmap do format "HDRI|%|mapping:%|uAngle:%|wAngle:%\n" environmentMap.filename environmentMap.enviroMapping environmentMap.uAngle environmentMap.wAngle to:out
  if classof environmentMap == CoronaSky do format "SKY|model:%|intensity:%|turbidity:%\n" environmentMap.skyModel environmentMap.intensityMultiplier environmentMap.turbidity to:out
)
-- lights (light objects)
for o in lights where classof o != Targetobject do (
  local c = classof o
  local extra = ""
  if c == CoronaSun do extra = "int:" + (o.intensity as string) + " size:" + (o.sizeMultiplier as string) + " dir:" + ((normalize o.transform.row3) as string)
  if c == CoronaLight do extra = "shape:" + (o.shape as string) + " int:" + (o.intensity as string) + " cm:" + (o.colorMode as string) + " K:" + (o.blackbodyTemp as string) + " w:" + (o.width as string) + " h:" + (o.height as string) + " vis:" + (o.visibleDirectly as string)
  format "LIGHT|%|%|on:%|layer:%|pos:%|%\n" o.name c (try o.on catch "?") o.layer.name o.pos extra to:out
)
-- emissive geometry (CoronaLightMtl, top level or inside a Multimaterial)
fn lightMtlOf m = (
  if m == undefined then undefined
  else if classof m == CoronaLightMtl then m
  else if classof m == Multimaterial then (local f = undefined; for s in m.materialList where s != undefined and classof s == CoronaLightMtl do f = s; f)
  else undefined
)
for o in geometry do (
  local lm = lightMtlOf o.material
  if lm != undefined do format "EMIT|%|mtl:%|int:%|col:%|hidden:%\n" o.name lm.name lm.intensity lm.color o.isHidden to:out
)
-- cameras that override tone mapping
for c in cameras where classof c == CoronaCam do format "CAM|%|tmOverride:%|layer:%\n" c.name (try c.colorMappingOverride catch "?") c.layer.name to:out
-- render elements
local rem = maxOps.GetCurRenderElementMgr()
for i = 0 to rem.NumRenderElements() - 1 do (
  local e = rem.GetRenderElement i
  local extra = ""
  if classof e == CShading_LightSelect do extra = "nodes:" + (e.includedNodes.count as string) + " env:" + (e.addEnvironment as string)
  format "RE|%|%|%\n" (classof e) e.elementName extra to:out
)
"PROBE_OK"
)
