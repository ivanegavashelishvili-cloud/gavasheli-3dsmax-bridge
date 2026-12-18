---
name: 3dsmax-bridge-modeling
description: Build, edit and check archviz interiors in a live 3ds Max 2021/2022 + Corona session through the claude_max folder bridge. Covers a full interior from a CAD plan (CAD import and layers, one welded wall poly with openings and Material IDs, slabs, per-room ceilings, floors with FloorGenerator, skirting, bathroom wall tiles, windows, doors from a sample, vitrage and curtain walls, beams), detailed furniture and fixture modeling from references and product dimensions, asset fitting, cameras, clay checks, and the MAXScript traps that break scenes. Use for "build the scene from the plan/DWG", "model in 3ds Max", "change the scene", "clay render", "fix the window/door/vanity". Works with requests in any language.
---

# 3ds Max modeling through the folder bridge

You drive a live 3ds Max session by writing MAXScript files into the bridge's `inbox\` and reading the result
from `outbox\`. Read `references/bridge-protocol.md` once per session. If the user has a 3ds Max MCP server
instead of the folder bridge (Autodesk's, Max Ultra, 3dsmax-mcp or another), read `references/other-bridges.md`
and run the same scripts through it. Read `references/maxscript-pitfalls.md`
before writing any script that edits geometry. Reuse the helpers in `scripts/maxscript/lib_build.ms` and
`scripts/maxscript/lib_shell.ms` and the patterns in the references instead of reinventing them.

| Task | Read |
| --- | --- |
| New scene from a plan (walls, openings, floors, ceilings, skirting, tiles, windows, doors, vitrage, beams) | `references/shell-from-cad.md`, then run `scripts/python/plan_to_shell.py` |
| Furniture, fixtures, details from a reference or product | `references/modeling-recipes.md` |
| Cameras | `references/cameras.md` |
| Lighting, HDRI, tone mapping | the `corona-interior-lighting` skill |

## Conventions

If the user's project instructions say something different from this list, follow the project instructions.

1. **Reply in the user's language.** Scene names, layers and materials stay in English.
2. **Units are millimetres.** Check `units.SystemType` in the first probe; every number in this skill assumes mm.
3. **Layers and prefixes.**

   | Layer | Object prefix |
   | --- | --- |
   | `00_CAD_References` (imported CAD layers as children; frozen, non-renderable, colours kept) | `CAD_` |
   | `01_ARCH_Walls_Floors_Ceilings` (ceilings may get their own sublayer) | `ARCH_` |
   | `02_ARCH_Doors_Windows` | `OPEN_` |
   | `03_FURN_Main` | `FURN_` |
   | `04_DECOR_Props` | `DEC_` |
   | `05_LGT_Lights` | `LGT_` |
   | `06_CAM_Cameras` | `CAM_` |
   | `99_OLD_<Room>_Hidden` (hidden; anything you replace) | keeps its name |

   Object names: prefix + room + part, for example `FURN_Bath_Vanity_W_Counter`. MAXScript is case-insensitive,
   so never use two names that differ only by letter case. Layers are automatic: run
   `scripts/maxscript/layers_sort.ms` after every stage and after the user merges models. It creates the
   structure (with empty per-room sublayers when `ROOMS` is set), moves every object to its layer by prefix or
   class, and lists the objects it could not place.
4. **Never delete the user's geometry.** Move what you replace to a `99_OLD_<Room>_Hidden` layer and hide it.
5. **Guard the file.** Every editing script starts with
   `if maxFileName != "<Expected>.max" do throw ("WRONG FILE: " + maxFileName)`.
6. **Back up before the first edit of a session** (allowed without asking, because the open file is not
   touched): `saveMaxFile (maxFilePath + "<name>_backup_before_<task>.max") useNewFile:false quiet:true`.
   `useNewFile:false` keeps the open file name unchanged.
7. **Save the working file only with permission.** Save it when the user has asked for the change to be kept,
   or before a render the user will send out.
8. **Edit in sections, each with its own undo.** Wrap every section in `try/catch` and in its own
   `undo "Claude Scene Build" on (...)`, so the user can Ctrl+Z it and one failing section does not roll back
   the others (see Workflow 3).
9. **Clay first, short checks allowed.** After a change you may render a short clay check yourself
   (`render_check.ms` / `closeup_render.ms`: small size, time limit, settings restored) to see the result.
   Larger previews and final renders start only when the user asks. Clay uses the renderer's material override
   (`renderers.current.mtlOverride_enabled = true`) with glass and light materials excluded; never delete or
   replace scene materials for clay.
10. **Scaling.** Imported furniture and assets: uniform scale only, within ±5 %; report bigger mismatches.
    Geometry you model yourself may be rebuilt or scaled per part to match a product sheet (see recipe 7).
11. **Cameras.** Use `CoronaCam`. A new one may come with clipping on: set `enableClipping = false`, and turn it
    on only when the camera has to stand behind a wall.
12. **Stop after each stage** that changes the scene: show the render or the numbers, then wait for the user.

## Building a new scene from a plan

Five stages, stop after each one for the user's review: **1** CAD import and layers (`cad_setup.ms`),
**2** shell (`plan_to_shell.py` + doors, windows, vitrage, beams from `shell-from-cad.md`), **3** furniture,
**4** cameras (`cameras.md`), **5** verification report (`scene_checks.ms`). After each batch: a short summary of
what was placed, what did not fit the CAD, missing textures, and the open questions.

### Assets and furniture (stage 3)
- Assets come from a folder the user connects. Before merging, remove lights, cameras, helpers and hidden junk;
  group as `GRP_<Name>` with the pivot at [centre x, centre y, min z].
- Materials must be CoronaPhysicalMtl or CoronaLegacyMtl; report missing bitmaps immediately.
- Uniform scale only, within ±5 % (convention 10). Floor-standing objects: `min.z` exactly at floor level, no
  floating, no intersection with walls, skirting or other furniture.
- Align to walls and openings with realistic clearances: sofas facing the focal point, beds centred on the
  headboard wall, nothing blocking a door swing. Cut the skirting behind wardrobes and cabinets.
- When the user builds or moves a model themselves, keep their position and values; report what you would change.

### Clay render preparation (when the user asks for it)
One undo block, never touching the scene materials: renderer Corona (say so if you switch); HDRI from the user's
HDRI folder as a spherical CoronaBitmap, rotated so the main daylight enters through the room's main windows
(report the angle); every glass object gets a proper glass material (`MTL_Clay_Glass`, IOR 1.52, thin-walled for
panes) and goes into `overrideMtl_exclude`, with `mtlOverride_preserveGlassMtl` and `_preserveLightMtl` on;
override `MTL_Clay` (CoronaPhysicalMtl, grey about RGB 190, roughness about 0.6); denoiser High Quality, blend
0.65; tone mapping exposure so white walls do not clip, highlight compression 2, white balance 6500 K, contrast 1,
filmic 0.2 / 0.2, keep ACES OT if present. Report the values; do not start a final render unless asked. Details in
the lighting skill.

## Editing an existing scene

### 1. Understand the request
Collect the references (photos, product links, PDFs, client notes). For a product, look up its real
dimensions (height, width, projection, diameter) before modeling: wrong proportions are the most common client
note. Write down every requirement as a numbered list and keep it until the render is checked against it.

### 2. Probe (read-only)
Run `scripts/maxscript/probe_scene.ms` (camera, objects by pattern, layers, materials) and
`scripts/maxscript/probe_geometry.ms` for the objects you will touch (unique X/Y/Z vertex coordinates,
modifier stack, base-object vertex count). From the output, state the coordinates you will use: wall faces,
opening heads and sills, furniture bounds. Use `intersectRay` against the wall object to find a wall face
when you do not know it; offset the ray a few mm from corners, which are often chamfered.

### 3. Edit in sections
One script = one logical change set, split into sections:

```maxscript
try ( ... section A ... ; format "A ok %\n" info to:ClaudeOut )
catch (format "A ERR %\n" (getCurrentException()) to:ClaudeOut)
```

A failed section must not undo the others, and the output must say which one failed. Avoid one big
`undo on (...)` around everything: an error inside it rolls back the whole block. Give each section its own
`undo "Claude Scene Build" on (...)` inside the `try`, so the user can still Ctrl+Z it.

Before moving vertices of an object, check its modifier stack (see pitfalls: polyop on a node with modifiers
edits the base object with different indices).

### 4. Check
1. Render a clay check of the client camera with `scripts/maxscript/render_check.ms` (time-limited, restores
   settings).
2. For details that are small in the main camera (window frames, hardware, light fixtures), render a temporary
   close-up camera too (`scripts/maxscript/closeup_render.ms`). New Corona cameras can have clipping enabled:
   set `enableClipping = false`. These are short checks (convention 9); larger renders wait for the user.
3. Look at the image yourself at full resolution, cropping the areas you changed. Compare against the numbered
   requirement list. Fix before reporting.
4. If the user renders and saves the image themselves, verify the saved file (modification time and content)
   before sending it anywhere: saving from the VFB history can save an older render.

### 5. Report
What changed (with real dimensions), what you could not do or had to trade off (for example a camera push-in
that crops a window), where the render is, and one question if a decision is the user's.

## Detail level

Model from a box so chamfered edges look right, and never stop at "a box with the right size": the user wants
real detail (shower hardware, frame profiles, hinges, handles, reveals).

When the user shows a reference, match it: panel profiles, reveals, hardware, hinges, frame sightlines,
glass texture. A box with the right size is not enough. The recipes in `references/modeling-recipes.md` show
how detailed elements were built and accepted in client review: raised-panel cabinet fronts, a chunky stone counter
with an integrated sink and drawer reveals, a slim steel-framed door with rippled glass, a slim window frame, a
leaded truncated-icosahedron lantern with chains, a curved-arm wall sconce, sheer drapes on a rod with rings,
framed art centred on a wall, frameless shower glass with hardware, fluted glass doors, slatted and ribbed
vanity fronts, wardrobes with shaker drawers and lit niches, a waterfall desk, curved panel cladding, lit niches,
pendant rows and ceiling recesses.

## Quality checks before every report
- No unconnected lines or points, no broken polygons, no open edges on architecture.
- No objects pointlessly intersecting each other (beams into walls, furniture into skirting or ceilings).
- Every object on its layer with its prefix; one grey wire colour at the end of a build (CAD excluded).

## Scripts

| File | Changes the scene | Notes |
| --- | --- | --- |
| `scripts/maxscript/lib_build.ms` | no (functions only) | `fileIn` it on a line **before** the script's `(`, or paste the functions you need; self-test: `tests/lib_selftest.ms` |
| `scripts/maxscript/lib_shell.ms` | no (functions only) | shell and detail helpers (`sh*`): welded poly, the user's Chamfer, floors, wall tiles, shower glass hardware, fluted glass, facade bays, door fitting, checks |
| `scripts/python/plan_to_shell.py` | n/a | plan JSON → one bridge script: walls, slab, ceilings, floors, skirting, wall tiles, windows; `--check` verifies the wall mesh; example: `example_plan.json` |
| `scripts/maxscript/layers_sort.ms` | yes (undo) | layer structure + every object on its layer by prefix/class, per-room sublayers, report of unsorted objects; `DRY_RUN` to preview |
| `scripts/maxscript/cad_setup.ms` | yes | stage 1: DWG import, CAD layers, scene layers, spline dump |
| `scripts/maxscript/scene_checks.ms` | no | stage 5: closed architecture, Chamfer, furniture on the floor, bitmaps, materials, ceiling clashes |
| `scripts/maxscript/probe_scene.ms` | no | edit the PATTERNS list |
| `scripts/maxscript/probe_geometry.ms` | no | edit the NAMES list |
| `scripts/maxscript/backup.ms` | saves a copy | keeps the open file name |
| `scripts/maxscript/render_check.ms` | temporarily, restores | clay render of a named camera |
| `scripts/maxscript/closeup_render.ms` | temporarily, restores | temporary CoronaCam, deleted after |
| `scripts/python/lantern_sconce_gen.py` | n/a | writes a .ms that builds a leaded-glass lantern and a real-size curved-arm sconce |
| `examples/*.ms` | yes | real builds accepted in client review, with that scene's coordinates; read them as patterns, do not run them on another scene |

## Learning
When a new trap or a working recipe shows up, write it to the user's notes file during the session. If it is
general and verified in a real scene, propose adding it to `references/` in the toolkit repo.
