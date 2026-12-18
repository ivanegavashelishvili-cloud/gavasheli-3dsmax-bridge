-- Optional helper: viewport screenshot from an arbitrary eye/target point.
-- Needs claude_bridge.ms to be running (uses ClaudeShot).
-- ClaudeShotFrom "name" [eyeX,eyeY,eyeZ] [tgtX,tgtY,tgtZ] fovDegrees  -> outbox\name.png
global ClaudeShotFrom
fn ClaudeShotFrom nm p t fovv = (
  local tg = Targetobject pos:t
  local c = Targetcamera pos:p target:tg fov:fovv
  c.nearclip = 10
  viewport.setLayout #layout_1
  viewport.setCamera c
  displaySafeFrames = false
  redrawViews()
  local r = ClaudeShot nm
  viewport.setType #view_persp_user
  delete c; try(delete tg)catch()
  r
)
