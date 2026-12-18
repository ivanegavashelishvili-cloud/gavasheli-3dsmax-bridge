# MAXScript traps (each one broke a real scene or a real script)

Tested on 3ds Max 2022.1 (maxVersion 24000) with Corona 13/14.

## Language

| Trap | What happens | Do this |
| --- | --- | --- |
| MAXScript is case-insensitive | `LC` and `lc` are the same variable; the second silently overwrites the first | Use distinct names (`layC`, `lc`) |
| Reserved words as variables | `local of = ...` is a syntax error. Also avoid `at`, `in`, `to`, `by`, `on`, `off`, `as`, `about`, `max`, `with`, `undo`, `where`, `collect`, `exit`. Because of case-insensitivity, `aT` or `AT` is `at` too | Rename (`oFrm`, `attObj`) |
| `undo "x" on ( ... )` around a whole build | Any error rolls back **everything** inside the block, including the parts that worked | One `undo "Claude Scene Build" on (...)` per section, each section in `try/catch` that prints its error |
| `fileIn` inside a `( ... )` block | Functions from the file are not callable in that block ("Call needs function or class, got: undefined") | Put `fileIn @"...\lib_build.ms"` on its own line **before** the opening parenthesis of the script |
| `if ... then ... else` as an expression | Works (`local z = if k == 1 then a else b`) | Keep both branches the same type |

## Geometry

| Trap | What happens | Do this |
| --- | --- | --- |
| `polyop.getVert node.baseobject i` | Returns **object-space** coordinates; they equal world coordinates only when the node transform is identity | Convert with `node.objectTransform` (`cbMoveBaseVerts` does) |
| `polyop` on a node with modifiers (Edit_Poly, Chamfer, Shell…) | `getNumVerts`/`getVert` read the **evaluated** mesh, `setVert` writes the **base object**, whose indices differ. The first write moves an unrelated vertex and later reads hit "index out of range" | Check `node.modifiers` first. Edit `node.baseobject` with indices read from `polyop.getVert node.baseobject i`. If it already went wrong, restore the object from the backup: `mergeMAXFile bk #("ObjName") #deleteOldDups #noRedraw quiet:true` |
| Boolean cuts (ProBoolean) on whole-house wall objects | The copy rendered with holes to the exterior, the HDRI showed through, black cuts appeared | Do not boolean big wall meshes. Enlarge an existing opening by moving the base-object vertices of its sill/head loop (find them by coordinate) |
| Moving a sill below an existing edge loop | Faces between the loop and the sill flip | Move that loop down first (for example from z 762 to 400), then the sill |
| `addNewSpline sp 1` | Error "wanted 1" | `addNewSpline sp` (no index) |
| `polyop.attach a b` on primitives | Error | `convertToPoly` both first |
| `ChamferBox ... widthsegs:` | Unknown parameters | Use `fillet`, `fillet_segments`, `length_segments`, `width_segments`, `height_segments` |
| `Rectangle` with a hole | — | Two `Rectangle`s → `convertToSplineShape` both → `addAndWeld outer inner -1.0` → `Extrude` |
| Procedural meshes (noise, folds) | A NaN or huge value produces a giant stretched object far off screen | Clamp every computed value; print object bounds after building |
| `Cylinder` / `Torus` orientation | Pivot is at the base; axis is local Z | Set `obj.dir = [1,0,0]` (local Z → world X), then `obj.pos` |
| Scaling a group of objects | Scaling parent and child doubles the scale on the child | Only transform nodes whose parent is not in the set: `o.transform = o.transform * (transMatrix -piv) * (scaleMatrix s) * (transMatrix piv)` |
| `intersectRay` at a corner | Misses (returns `undefined`) when the ray passes a chamfer or the wall end | Offset the ray origin a few mm into the face, and keep a fallback value |
| Coplanar surfaces (sink walls in a counter hole) | Z-fighting / flicker | Inset the inner object 0.5 mm |

## Materials

| Trap | Do this |
| --- | --- |
| `sceneMaterials` lists only top-level materials | Sub-materials of a Multimaterial: find the slot by ID with `mm.materialIDList[i] == id`, then `mm.materialList[i]` |
| `findMat` by name returns the first of several duplicates | Prefer the material of a known object (`(getNodeByName "X").material`) |
| CoronaPhysicalMtl property names differ between versions | Set optional properties (`useThinMode`, `translucencyFraction`, …) inside `try () catch ()` and read them back |

## Cameras and rendering

| Trap | Do this |
| --- | --- |
| Corona camera `fov` is horizontal | Frame math: an object at lateral offset `dx` and depth `d` is in frame when `abs(dx)/d < tan(fov/2)` (for a square image the same holds vertically) |
| Moving a camera forward changes what the near clipping cuts | Move `clippingNear` by the same amount in the opposite direction so the clip plane stays put |
| New `CoronaCam` cuts walls in close-ups | `cc.enableClipping = false`; enable clipping only for a camera that has to stand behind a wall |
| `CoronaCam` with a target | `CoronaCam targeted:true pos:[...]` then `cc.target.pos = [...]`; delete both after |
| Render settings left changed | Save `progressive_timeLimit` and `mtlOverride_enabled` before, restore after |
| Blank 5 KB renders | PC locked or display asleep |
| The user saved "the new render" but it shows the old state | Saving from the VFB can save an older history image; check the file's modification time and look at it before sending |

## Files

| Trap | Do this |
| --- | --- |
| `saveMaxFile newPath` switches the open file to the copy | `saveMaxFile path useNewFile:false quiet:true` for backups |
| Editing the wrong scene | Guard: `if maxFileName != "X.max" do throw ...` |
