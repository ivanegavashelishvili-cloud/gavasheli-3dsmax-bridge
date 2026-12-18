<img src="assets/icon-128.png" alt="GAVASHELI icon" width="96">

# GAVASHELI 3ds Max Bridge

Let Claude model, edit, light and render archviz scenes in a **live 3ds Max + Corona** session.

GAVASHELI is the toolkit's name; the files inside keep descriptive names (`claude_bridge.ms`, the `claude_max`
folder, the two skills), so existing setups keep working.

The toolkit has three parts:

| Part | What it is |
| --- | --- |
| [`bridge/`](bridge/) | A ~70-line MAXScript that runs inside 3ds Max and executes `.ms` files dropped into a folder, writing results back. No plugin, no socket, no MCP server. |
| [`skills/3dsmax-bridge-modeling/`](skills/3dsmax-bridge-modeling/) | A Claude skill: a full interior from a CAD plan (layers, welded walls with openings, slabs, ceilings, floors, skirting, bathroom tiles, windows, doors, vitrage, beams), detailed furniture and fixtures from references, asset fitting, cameras, clay and close-up checks, and the MAXScript traps that broke real scenes. |
| [`skills/corona-interior-lighting/`](skills/corona-interior-lighting/) | A Claude skill for daylight/HDRI, artificial light, tone mapping with read-back checks, exposure measurement and LightMix. |

Everything here came out of real residential interior projects: each recipe was rendered and accepted in
client review, and each trap in
[`maxscript-pitfalls.md`](skills/3dsmax-bridge-modeling/references/maxscript-pitfalls.md) caused a real failure first.

**Overview:** [presentation (PDF, 12 slides)](docs/GAVASHELI_3ds_Max_Bridge.pdf)

| Plan data in | One welded wall poly with Material IDs |
| --- | --- |
| ![Plan generated from the example data: floor lines entering doors to mid-wall, skirting cut at doors and a wardrobe, a tiled bathroom](docs/images/plan.png) | ![Generated walls coloured by Material ID: interior, facade, window reveals, door reveals, hidden tops](docs/images/walls-material-ids.png) |
| **Bathroom tiles with openings cut** | **The example plan built in 3ds Max 2022 (ceilings hidden)** |
| ![Two generated bathroom tile walls: one with a door cut from the floor, one with a window hole](docs/images/bathroom-tiles.png) | ![Viewport of the example scene built through the bridge in 3ds Max 2022: walls with openings, window with a mullion, tiled floors, skirting](docs/images/test-scene-3dsmax.png) |

## Install as a plugin

- Claude Code: `/plugin install gavasheli-3dsmax-bridge --marketplace ivanegavashelishvili-cloud/gavasheli-3dsmax-bridge`
- Claude app: download [`dist/gavasheli-3dsmax-bridge.plugin`](dist/gavasheli-3dsmax-bridge.plugin) (also attached to each
  release) and add it under Plugins › Add › Upload plugin.

The plugin holds both skills, the bridge script and the icon.

## What Claude can do with it

- **Build an interior from a plan**: import the DWG into frozen `00_CAD_*` layers, read the splines, and generate
  the shell: all walls as one closed, welded Editable Poly with openings and Material IDs (interior, facade,
  window and door reveals, hidden faces) and a non-collapsed Chamfer; a floor slab; a separate ceiling per room;
  floor lines that close across doors at mid-wall with FloorGenerator or Extrude floors; skirting cut at doors,
  floor-level windows and wardrobes; bathroom wall tiles on every wall face with openings cut out; window frames
  and glass.
- **Doors, vitrage, facades, beams**: fit the user's own door model to every opening without scaling it,
  build glass partitions with fluted glass, detailed curtain-wall bays, beams split at every support.
- **Detailed modeling** from photos and product sheets: counters with integrated sinks, raised-panel or slatted
  cabinet fronts, wardrobes, desks, shower glass with real hardware, windows, lanterns and sconces at real size,
  drapes, framed art.
- **Keep layers in order automatically**: the layer structure is created, every object is moved to its layer
  by prefix or type, per-room sublayers are prepared, and anything it cannot place is listed.
- **Fit furniture** with uniform scale only, on the floor, aligned to walls with real clearances.
- **Cameras** like an interior photographer: CoronaCam, standard aspect ratios, two-point perspective.
- **Check its own work**: closed meshes, no intersections, clay renders and close-ups, missing bitmaps.
- **Light it** with the lighting skill: sun or HDRI aimed through the windows, LEDs and practicals, measured
  exposure, LightMix.

## Works with

- **The folder bridge in this repository** (no install in Max, 3ds Max 2021–2026): Claude in the desktop or web
  app with the `claude_max` folder connected, or Claude Code on the same PC.
- **A 3ds Max MCP server you already use**: Autodesk's own (3ds Max 2027.3), Max Ultra MCP, 3dsmax-mcp or
  another with a MAXScript or Python tool. The skills send the same scripts through it
  ([`other-bridges.md`](skills/3dsmax-bridge-modeling/references/other-bridges.md)).

## Requirements

- Windows, 3ds Max 2021 or 2022 (the bridge also ran on 2026), Corona 13 or 14.
- Claude with file access to the bridge folder: Claude Code on the same PC, or Claude in the desktop app with
  the folder connected.
- Python 3 with `numpy` for `plan_to_shell.py` and `lantern_sconce_gen.py`; `numpy` and `Pillow` for the lighting skill's checks.

## Quick start

1. **Bridge**: in 3ds Max run `bridge/claude_bridge.ms` (Scripting > Run Script). It creates
   `%USERPROFILE%\Documents\claude_max\{inbox,outbox,done}` and prints `Claude bridge running`.
   Details and autostart: [`bridge/README.md`](bridge/README.md).
2. **Skills**:
   - Claude Code: copy the folders in `skills/` to `~/.claude/skills/` (or `.claude/skills/` in a project).
   - Claude app: zip a skill folder (the zip must contain the folder with `SKILL.md`) and add it in your skills
     settings, or use the ready `.skill` files from the Releases page if available.
3. **Self-test**: copy `tests/lib_selftest.ms` into `claude_max\inbox\`, after setting the `fileIn` path in its
   first line. `outbox\lib_selftest.txt` should list 13 checks as `true`. It deletes everything it builds.
4. Ask Claude something like *"Probe the scene and list the cameras"* or *"Make the vanity countertop a 220 mm
   stone slab with an integrated sink"*.

## What has been tested

| Item | Tested how |
| --- | --- |
| Bridge | Daily use, 3ds Max 2021/2022/2026 |
| `lib_build.ms` (13 helpers) | `tests/lib_selftest.ms`, 3ds Max 2022.1, all pass |
| `lib_shell.ms` | Functions taken from scripts that built real scenes; `shFitToOpening` is a generalised version of a tested door-fitting function and has not been run in this form |
| `plan_to_shell.py` | `example_plan.json` built in 3ds Max 2022.1 + Corona 14 in 0.2 s: walls closed (0 open edges, 0 loose vertices), slab, 3 ceilings, floors, skirting, 4 tile walls, 3 windows |
| `layers_sort.ms`, `scene_checks.ms` | Run in 3ds Max 2022.1 on the example scene |
| `cad_setup.ms` | Assembled from calls used in real scenes; not yet run as one file |
| `lantern_sconce_gen.py` | Generated script run in 3ds Max 2022.1; sconce measured 170 × 88 × 299 mm |
| `probe_scene.ms`, `probe_geometry.ms` | Run in 3ds Max 2022.1 |
| `render_check.ms`, `closeup_render.ms`, `backup.ms` | Assembled from calls used in real renders; not yet run as standalone files |
| `examples/*.ms` | Each ran in the original scene. They contain that scene's coordinates and object names, so they will not run unchanged elsewhere |
| Lighting skill | See its own "Scripts" table |

## Help wanted

- Run `tests/lib_selftest.ms` on 3ds Max 2023–2026 and Corona 10–12 and report the result.
- Report any MAXScript or Corona property that behaves differently on your version.
- New recipes (stairs, kitchens, curtains with tiebacks, bedding…) built through the bridge, with a clay render.

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Safety

The bridge executes any `.ms` file placed in its `inbox` folder, with the full power of MAXScript. Keep the
folder local and private, and stop the bridge when you do not use it. Back up scenes before letting an agent
edit them (the skill does this itself before the first edit).

## Default working rules

The skills follow these rules unless your own project instructions say otherwise:

- one script = sections, each in `try/catch` with its own `undo "Claude Scene Build" on (...)`;
- a backup copy of the scene before the first edit of a session (`useNewFile:false`, the open file is not
  touched); the working file itself is saved only when you allow it;
- short, time-limited clay checks after a change are allowed; larger renders only when you ask;
- imported assets are scaled uniformly only (±5 %); self-built geometry may be fitted per part to a product sheet;
- replaced geometry is hidden on a `99_OLD_<Room>_Hidden` layer, never deleted.

## License

MIT © 2026 Ivane Gavashelishvili, see [LICENSE](LICENSE).
