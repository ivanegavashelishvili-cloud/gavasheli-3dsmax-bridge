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
| A recursive `fn` defined inside the script body | "No outer local variable references" | Declare it `global` at the top of the script |
| Settings as `local` at the very top of a file, outside `( )` | Not reliable | Put the SETTINGS block inside the script's outer parenthesis |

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
| Group head `.min` / `.max` | Can be stale after children move | Measure the children (`shGroupPivot`) |
| Cloning a whole group hierarchy | Copies lose the hierarchy or the head | `maxOps.cloneNodes nodes cloneType:#instance newNodes:&nn`; the new head is the node with `parent == undefined` |
| Chamfer on a grid-built poly | Flat (coplanar) edges get chamfered too | `useminangle = true`, `minangle = 20` |
| Chamfer properties | `chamfertype 0` = Quad; `miteringType 1` = Radial | Read back with `getPropNames` once per Max version |
| FloorGenerator properties | `length`, `width`, `Length_R`, `Width_R`, `Extrude`, `Bevel`, `DoExtrude`, `DoBevel`, `Outline`, `MinRowOffset`, `MaxRowOffset`, `GroutLength`, `GroutWidth` | Set them inside `try` |
| FloorGenerator on lines with many points | Very slow or fails on big open-plan outlines | Plain 3–4 mm Extrude for large spaces |
| Sweep bar profile | `CurrentBuiltInShape = 2`, then `sw[#Bar_Section].value` length/width | Check which side of the line the bar lands (`PivotAlignment`) |
| Spline knots under FloorGenerator | `getKnotPoint` / `setKnotPoint` + `updateShape` still work | Edit the shape, not the modifier result |
| ProBoolean subtraction | — | `ProBoolean.createBooleanObjects base cutter 2 2 0`, then `convertToPoly base`; only on small objects |
| `importFile dwg #noPrompt` | Merges into the scene; DWG text arrives as splines | Import, then move the new layers under `00_CAD_References` |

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
| Black `ClaudeShot` | The screen is locked; viewport capture needs an active display | Ask the user to unlock, or use a small Corona test render |
| `viewport.setType` back to `#view_camera` after looking through a camera | Opens a modal dialog and blocks the bridge | Do not restore a camera viewport type by script; restore `viewport.setTM` only |
| Shots look dark or noisy in Nitrous | Corona lights drive the viewport; ceilings face down and read black | For shots: `hideByCategory.cameras = true`, `clearSelection()`, `viewport.SetRenderLevel #smoothhighlights`, hide ceilings for top views, restore everything after |
| `CoronaBitmap` in the viewport | Not displayed | Use a Bitmaptexture when the user needs to see the map in the viewport |
| A camera inside a wall | Renders black | Check the eye against the walls; use clipping instead |
| The user saved "the new render" but it shows the old state | Saving from the VFB can save an older history image; check the file's modification time and look at it before sending |

## Files

| Trap | Do this |
| --- | --- |
| Max crashed and the reopened file has a group moved or rotated | Compare positions with the last report and restore them before continuing |
| Models from the user's other PC | Bitmap paths point to the other machine; list them and relink (`scene_checks.ms`) |
| `saveMaxFile newPath` switches the open file to the copy | `saveMaxFile path useNewFile:false quiet:true` for backups |
| Editing the wrong scene | Guard: `if maxFileName != "X.max" do throw ...` |
