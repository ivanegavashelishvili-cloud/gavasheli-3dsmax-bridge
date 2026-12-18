---
name: 3dsmax-bridge-modeling
description: Model, edit and check archviz interiors in a live 3ds Max 2021/2022 + Corona session through the claude_max folder bridge. Covers the bridge protocol, scene probing, safe edits (backups, base-object edits under modifiers), detailed furniture/fixture modeling from reference images and product dimensions, clay renders and close-up checks, and the MAXScript traps that break scenes. Use for "build/model in 3ds Max", "change the scene", "clay render", "fix the window/door/vanity", "მოდელირება", "სცენაში შეცვალე", "ქლეი".
---

# 3ds Max modeling through the folder bridge

You drive a live 3ds Max session by writing MAXScript files into the bridge's `inbox\` and reading the result
from `outbox\`. Read `references/bridge-protocol.md` once per session. Read `references/maxscript-pitfalls.md`
before writing any script that edits geometry. Reuse the helpers in `scripts/maxscript/lib_build.ms` and the
patterns in `references/modeling-recipes.md` instead of reinventing them.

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
   so never use two names that differ only by letter case.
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

## Workflow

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

When the user shows a reference, match it: panel profiles, reveals, hardware, hinges, frame sightlines,
glass texture. A box with the right size is not enough. The recipes in `references/modeling-recipes.md` show
how detailed elements were built and accepted in client review: raised-panel cabinet fronts, a chunky stone counter
with an integrated sink and drawer reveals, a slim steel-framed door with rippled glass, a slim window frame, a
leaded truncated-icosahedron lantern with chains, a curved-arm wall sconce, sheer drapes on a rod with rings,
and framed art centred on a wall.

## Scripts

| File | Changes the scene | Notes |
| --- | --- | --- |
| `scripts/maxscript/lib_build.ms` | no (functions only) | `fileIn` it on a line **before** the script's `(`, or paste the functions you need; self-test: `tests/lib_selftest.ms` |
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
