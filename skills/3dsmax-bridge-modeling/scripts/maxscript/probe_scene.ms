-- probe_scene.ms : read-only overview. Edit SETTINGS, copy to inbox\NNNN_probe_scene.ms
(
-- SETTINGS
local CAMERA_NAME = ""                              -- e.g. "Corona Camera004"; "" = list all cameras
local PATTERNS = #("*Window*", "*Door*", "FURN_*") -- object name patterns to list
-- END SETTINGS
format "file: %%  units: % max: %\n" maxFilePath maxFileName units.SystemType ((maxVersion())[1]) to:ClaudeOut
format "renderer: %  override: %\n" (classOf renderers.current) (try (renderers.current.mtlOverride_enabled) catch ("n/a")) to:ClaudeOut
for c in cameras where (superClassOf c == camera) and (CAMERA_NAME == "" or c.name == CAMERA_NAME) do (
	format "CAM % | % pos:% tgt:% fov:%" c.name (classOf c) c.pos (if c.target != undefined then c.target.pos else "-") (try (c.fov) catch ("?")) to:ClaudeOut
	try (format " near:% clip:% vshift:%" c.clippingNear c.enableClipping c.verticalShift to:ClaudeOut) catch ()
	format "\n" to:ClaudeOut
)
for pat in PATTERNS do (
	format "--- %\n" pat to:ClaudeOut
	for o in objects where matchPattern o.name pattern:pat do
		format "% | % | min:% max:% hid:% layer:% mat:%\n" o.name (classOf o) o.min o.max o.isHidden o.layer.name (if o.material != undefined then o.material.name else "-") to:ClaudeOut
)
format "--- layers\n" to:ClaudeOut
for i = 0 to LayerManager.count - 1 do (local l = LayerManager.getLayer i; format "% hidden:%\n" l.name l.ishidden to:ClaudeOut)
"PROBE_SCENE_OK"
)
