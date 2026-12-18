-- lightmix_setup.ms : creates LightSelect groups + one LightMix element.
-- Edit GROUPS (name, name patterns, add environment). Emitters not caught by any group go to LS_Rest.
-- Re-running removes only the elements this script made (names starting with "LS_" and "LightMix").
(
local EXPECTED_FILE = ""
if EXPECTED_FILE != "" and maxFileName != EXPECTED_FILE do throw ("WRONG FILE: " + maxFileName)
local out = ClaudeOut
if classof renderers.current != Corona do throw "Renderer is not Corona"

local GROUPS = #( \
  #("LS_Sun",        #("LGT_Sun*"),                                          false), \
  #("LS_Sky",        #(),                                                    true ), \
  #("LS_Ceiling",    #("LGT_*Downlight*", "LGT_*Spot*", "LGT_*Slot*", "LGT_*Cove*"), false), \
  #("LS_Practicals", #("LGT_*Pendant*", "LGT_*Sconce*", "LGT_*Lamp*", "LGT_*Lantern*"), false), \
  #("LS_LED",        #("LGT_*LED*", "LGT_*Strip*", "LGT_*Niche*"),           false) )

fn hasLightMtl m = (
  if m == undefined then false
  else if classof m == CoronaLightMtl then true
  else if classof m == Multimaterial then (local f = false; for s in m.materialList where s != undefined and classof s == CoronaLightMtl do f = true; f)
  else false
)
fn isEmitter o = (
  if superclassof o == light then (classof o != Targetobject)
  else if superclassof o == GeometryClass then (hasLightMtl o.material)
  else false
)
fn matchAny s pats = (local h = false; for p in pats do if matchPattern s pattern:p do h = true; h)

local rem = maxOps.GetCurRenderElementMgr()
local used = #()
undo "Claude Scene Build" on (
  -- remove this script's earlier elements
  local old = #()
  for i = 0 to rem.NumRenderElements() - 1 do (
    local e = rem.GetRenderElement i
    local c = classof e
    if (c == CShading_LightSelect or c == CShading_LightMix) and (matchPattern e.elementName pattern:"LS_*" or e.elementName == "LightMix") do append old e
  )
  for e in old do rem.RemoveRenderElement e
  if old.count > 0 do format "REMOVED|% old elements\n" old.count to:out

  local emitters = for o in objects where isEmitter o collect o
  for g in GROUPS do (
    local nodes = for o in emitters where matchAny o.name g[2] and findItem used o == 0 collect o
    if nodes.count > 0 or g[3] do (
      local e = CShading_LightSelect()
      e.elementName = g[1]
      e.includedNodes = nodes
      e.addEnvironment = g[3]
      rem.AddRenderElement e
      join used nodes
      format "LS|%|nodes:%|env:%|%\n" g[1] nodes.count g[3] (for n in nodes collect n.name) to:out
    )
  )
  local rest = for o in emitters where findItem used o == 0 collect o
  if rest.count > 0 do (
    local e = CShading_LightSelect()
    e.elementName = "LS_Rest"
    e.includedNodes = rest
    rem.AddRenderElement e
    format "LS|LS_Rest|nodes:%|%\n" rest.count (for n in rest collect n.name) to:out
  )
  local lm = CShading_LightMix()
  lm.elementName = "LightMix"
  rem.AddRenderElement lm
)
local offL = for o in objects where isEmitter o and (try (not o.on) catch false) collect o.name
if offL.count > 0 do format "WARN|lights that are OFF will not reach the mix: %\n" offL to:out
for i = 0 to rem.NumRenderElements() - 1 do (local e = rem.GetRenderElement i; format "RE|%|%\n" (classof e) e.elementName to:out)
"LM_OK"
)
