# Cameras (stage 4)

Shoot like an architectural/interior photographer for editorial images (magazines, Pinterest, ArchDaily).

## Setup
- Always `CoronaCam`. Check that the active renderer is Corona before rendering; tell the user if it is not.
- New CoronaCams may come with clipping on: `enableClipping = false`. Turn clipping on only when the camera has
  to stand behind a wall (`clippingNear` / `clippingFar`), instead of an unnatural position.
- Every camera gets a `CameraResolutionMod` with an exact standard ratio:

  | Ratio | Size | Use |
  | --- | --- | --- |
  | 16:9 | 3200 × 1800 | wide rooms |
  | 3:2 | 3000 × 2000 | establishing shots, living rooms, bedrooms |
  | 4:3 | 2800 × 2100 | rooms |
  | 5:4 | 2750 × 2200 | rooms, kitchens |
  | 1:1 | 2400 × 2400 | vignettes, symmetric compositions, details |
  | 4:5 | 2400 × 3000 | bathrooms, corridors, single-wall compositions |
  | 3:4 | 2400 × 3200 | tall spaces |
  | 2:3 | 2000 × 3000 | stairs, tall windows |
  | 9:16 | 1800 × 3200 | very narrow spaces |
  | 21:9 | 3360 × 1440 | rarely, wide open-plan panoramas |

- Name `CAM_<Room>_<NN>_<ratio>` (for example `CAM_Bathroom_01_4x5`) on `06_CAM_Cameras`.

## Composition
- Height 1100–1500 (about 1300); 900–1000 for intimate seating areas.
- Verticals perfectly vertical: two-point perspective. Use `verticalShift`, or `autoVerticalTilt` when the camera
  looks slightly up or down.
- Focal length 24–35 mm (sensor width 36). Never wider than 20 mm unless the room is very small (say why).
  50–85 mm for details.
- From corners, doorways or against a wall, diagonally across the room; one-point perspective only for
  symmetric compositions.
- Rule of thirds, one clear focal point, a foreground element for depth, natural light from the side or visible
  windows; no furniture cut awkwardly at the frame edge; no empty ceiling or floor without a reason.
- Per room 2–4 cameras: a wide establishing view, an angled view, a detail; each with its own ratio.

## A style that a user approved
When the user has a camera they like in the scene, read its properties and copy the style. One approved example:
30 mm, eye height about 1230, target raised above eye level, `autoVerticalTilt` on, vertical shift −0.03, camera
behind a wall with clipping, looking down the room's long axis. Cameras that ignored this style were rejected.

## Math
- Corona `fov` is horizontal. A point at lateral offset `dx` and depth `d` is in frame when
  `abs(dx)/d < tan(fov/2)`.
- Free camera looking at horizontal angle `a` from `eye`: `shCamAim eye a` in `lib_shell.ms`
  (`d = [cos a, sin a, 0]; z = -d; x = normalize (cross [0,0,1] z); y = cross z x; matrix3 x y z eye`).
- Targeted: `CoronaCam targeted:true pos:eye`, then `cam.target.pos = tgt`. Deleting the target deletes the
  camera too.
- Pushing in: move eye and target by the same vector and move `clippingNear` back by the same distance; tell the
  user what leaves the frame.

## Approval
Send a `ClaudeShot` of each view through its safe frame. Do not render without being asked; the user rejects
renders started on their own. A camera that ends up inside a wall renders black: check the eye position against
the walls.
