# GAVASHELI 3ds Max Bridge

Let Claude model, edit, light and render archviz scenes in a **live 3ds Max + Corona** session.

GAVASHELI is the toolkit's name; the files inside keep descriptive names (`claude_bridge.ms`, the `claude_max`
folder, the two skills), so existing setups keep working.

The toolkit has three parts:

| Part | What it is |
| --- | --- |
| [`bridge/`](bridge/) | A ~70-line MAXScript that runs inside 3ds Max and executes `.ms` files dropped into a folder, writing results back. No plugin, no socket, no MCP server. |
| [`skills/3dsmax-bridge-modeling/`](skills/3dsmax-bridge-modeling/) | A Claude skill: bridge protocol, scene probing, safe edits, detailed furniture/fixture modeling from references, clay and close-up checks, and a list of MAXScript traps that broke real scenes. |
| [`skills/corona-interior-lighting/`](skills/corona-interior-lighting/) | A Claude skill for daylight/HDRI, artificial light, tone mapping with read-back checks, exposure measurement and LightMix. |

Everything here came out of real residential interior projects: each recipe was rendered and accepted in
client review, and each trap in
[`maxscript-pitfalls.md`](skills/3dsmax-bridge-modeling/references/maxscript-pitfalls.md) caused a real failure first.

## Requirements

- Windows, 3ds Max 2021 or 2022 (the bridge also ran on 2026), Corona 13 or 14.
- Claude with file access to the bridge folder: Claude Code on the same PC, or Claude in the desktop app with
  the folder connected.
- Python 3 with `numpy` for `lantern_sconce_gen.py`; `numpy` and `Pillow` for the lighting skill's checks.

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
