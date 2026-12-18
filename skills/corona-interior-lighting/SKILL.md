---
name: corona-interior-lighting
description: Light interior archviz scenes in 3ds Max 2021/2022 with Corona 13/14 through the claude_max folder bridge. Covers daylight from windows (Sun+Sky or HDRI rotated to the windows), artificial and LED lighting, tone mapping, exposure checks on test renders, and LightMix. Use for "set up lighting", "day or night light", "render is too dark or burnt", "HDRI rotation", "LightMix". Works with requests in any language.
---

# Corona interior lighting (3ds Max 2021/2022, Corona 13/14, folder bridge)

This skill builds on `3dsmax-bridge-modeling` (the bridge protocol, layers, cameras, clay render). Its
conventions still apply: reply in the user's language, wrap scene edits in `undo "Claude Scene Build" on (...)`,
no saving without permission, sequential bridge numbers (check the highest in `done` and `outbox` first), and
stopping after each stage.

With a 3ds Max MCP server instead of the folder bridge, run the same scripts as
`3dsmax-bridge-modeling`'s `references/other-bridges.md` says.

Read `references/verified-api.md` before writing any Corona MAXScript. Every name in it was read from the
user's own Corona 14 / 3ds Max 2022.1. Do not guess property names. For anything not listed there, run a
probe (`scripts/maxscript/probe_lighting.ms`) and read the real names first.

## Stance (what makes the result good)

1. **One key light, one story.** Decide where the main light enters (which window, which time of day) before
   placing anything. Everything else supports it. Name the mood in one line: "soft morning from the east
   window", "overcast north light", "warm evening, practicals on".
2. **Light on clay first.** Judge light with the scene's clay override (see the clay rule in `3dsmax-bridge-modeling`, glass and light
   materials preserved). Turn the override off only when the light is approved.
3. **Physical first, tone mapping second.** Fix brightness with light direction, size and intensity, then
   exposure. Use contrast, curves and filmic only for the final look. Never fix a lighting problem with
   saturation or curves.
4. **Measure, don't eyeball.** Every lighting change ends with a small test render analysed by
   `scripts/exposure_check.py`, against the quality gates below. Report the numbers.
5. **Respect what is there.** Read the existing tone-mapping stack, environment, lights and per-camera
   overrides before changing anything. Never switch the renderer, colour pipeline or stack order without
   asking. Never reorder an existing stack: insert missing operators only.
6. **Soft over hard.** Interiors look expensive with large, soft sources: sun `sizeMultiplier` 2–6,
   rectangle lights rather than points, IES only where a visible beam pattern on a wall is the point.
7. **Warm inside, cool outside.** Practicals and LEDs 2700–3000 K, daylight neutral (white balance ~6500 K),
   evening shots with the white balance at 4500–5500 K so the practicals read warm but not orange.
8. **Bright in LightMix is noise.** Render lights white and bright, dim them in LightMix. Brightening in
   LightMix multiplies noise.

## Workflow

### 1. Brief (ask only what is missing)
Room(s), cameras to light for, time of day / mood, reference images (if the user has them, match them),
which fixtures are on. If no mood is given, propose two (e.g. "morning sun" and "overcast") and test both.

### 2. Inspect (read-only)
Run `scripts/maxscript/probe_lighting.ms` (edit the file name check). From the output, state:
renderer and Corona version, environment (CoronaSky, HDRI file + `uAngle`), existing lights and LightMix
elements, the tone-mapping stack in order with values, the denoiser, noise and time limits, and any camera with
`colorMappingOverride = true`. If a camera overrides tone mapping, edits to the renderer stack do not reach it.

### 3. Natural light
1. Run `scripts/maxscript/window_directions.ms` with `roomPt` set to the room centre or the camera eye. It
   lists every window glass with its outward azimuth, centre, size and glass area. The largest glass facing
   the camera's view direction is the usual key window.
2. Choose the source (see `references/lighting-recipes.md`):
   - **CoronaSun + CoronaSky**: direct sun patches, exact control, works without HDRI files. Use it for
     sunny moods and for scenes where the sun must enter a specific window.
   - **HDRI (CoronaBitmap, spherical)**: realistic sky colour and reflections, soft overcast light. If the
     HDRI has a visible sun, rotate it so the sun is on the key window side.
3. HDRI rotation: stage the HDRI file and run `python3 scripts/hdri_sun.py <file>`. It returns the sun's
   position in the image (u, elevation) and how much of the light the sun carries (strong sun vs overcast).
   Compute the `uAngle` with the formula it prints. The sign and offset of Corona's `uAngle` must be
   calibrated once per machine: make one 600 px clay test, check that the sun patch falls where expected,
   and save the result in your notes file (see Memory). Tell the user the angle used.
4. Sun placement: the sun should rake into the room, not hit the window head-on. Azimuth = window outward
   azimuth ± 25–50°. Elevation: 15–30° for morning or evening, 35–50° for midday. Place it with the snippet in
   `references/verified-api.md` (direction vector, `sizeMultiplier`).
5. Keep the sky visible through windows bright but not burnt. If the view out washes out, use the renderer's
   `bg_overrideDirect` with a separate map or colour for direct visibility.

### 4. Artificial light (layered)
Build in this order and test each layer alone before combining:
1. **Ambient / ceiling**: downlights (CoronaLight disk or IES spot placed 5–10 mm below the recess), slots
   and coves (rectangle CoronaLight or a CoronaLightMtl strip). Hidden sources must not be visible to camera:
   set `visibleDirectly = false` on CoronaLight when the fixture model already shows the emitter.
2. **Task**: vanity, kitchen counter, desk. Light the face/work surface, typically from the front or sides
   at 2700–3500 K.
3. **Accent**: LED strips in shelves, wardrobes, niches, handrails. Use thin geometry with a CoronaLightMtl
   (2700–3000 K colour), set close to the back or underside so the light grazes the surface, and keep the
   emitter itself out of direct view.
4. **Practicals**: lamps, pendants, sconces. Use a light material on the bulb or shade interior, or a
   CoronaLight sphere inside the shade with `visibleDirectly = false`. Opal or fabric shades should glow,
   not burn.
Name lights `LGT_<Room>_<Type>_<NN>` on `05_LGT_Lights`. Keep real sizes (a 600 mm LED profile is a
600 mm emitter). Kelvin via `colorMode = 1` + `blackbodyTemp` on CoronaLight. CoronaLightMtl has no Kelvin
field: set its `color` from `CoronaRenderer.CoronaFp.getBlackbodyColor 3000.0` (exact Corona blackbody).

### 5. Exposure and tone mapping
1. Change exposure only through the exposure operator in the stack (see `scripts/maxscript/tm_stack.ms`).
   That file finds, creates and sets operators and **reads every value back**. A mismatch is reported as
   `TM_TRAP`: the Filmic and Highlight-compression operators share the property name
   `colorMappingOperator_highlightCompression`, and setting Filmic's can fail silently. When a trap
   fires, tell the user to set that value in the VFB by hand.
2. Test render with `scripts/maxscript/preview_render.ms` (600–900 px, 15–30 s, clay override optional),
   stage the PNG, run `python3 scripts/exposure_check.py <png>` and compare against the gates below.
3. Adjust: too dark or bright overall → exposure (±0.3–0.5 EV steps); burnt windows only → highlight
   compression or `bg_overrideDirect`; flat → contrast 1.1–1.3 or Filmic rich shadows 0.2–0.5; colour
   cast on whites → white balance. Re-test after each change.

### 6. LightMix
Run `scripts/maxscript/lightmix_setup.ms`. It creates one `CShading_LightSelect` per group (Sun, Sky,
Ceiling, Practicals, LED, Rest) and one `CShading_LightMix`. Every emitter lands in a group or in Rest. All
lights must be on before the render starts. After the user approves a mix in the VFB, bake it back with
`CoronaRenderer.CoronaFp.bakeLightMix()` only with their permission (it changes light intensities and
colours).

### 7. Report (in the user's language)
Mood and key light, sun or HDRI (file, `uAngle`, azimuth, elevation, size), the lights added (counts,
Kelvin, intensities), the tone-mapping values changed (before → after), the exposure_check numbers
for each test, any TM_TRAP, and open questions. Show the test renders. Do not start a final render unless
asked.

## Scripts

| File | Changes the scene | Tested in the user's Max |
| --- | --- | --- |
| `scripts/maxscript/probe_lighting.ms` | no | yes (2050) |
| `scripts/maxscript/window_directions.ms` | no | yes (2051) |
| `scripts/maxscript/tm_stack.ms` | yes (undo block) | built from tested calls (1012, 1180); run once and read the TM lines |
| `scripts/maxscript/preview_render.ms` | temporarily, restores | built from tested render calls (1011, 2012) |
| `scripts/maxscript/lightmix_setup.ms` | yes (undo block) | element names verified (2048); first run: check the RE lines |
| `scripts/exposure_check.py` | n/a | tested on synthetic renders |
| `scripts/hdri_sun.py` | n/a | tested on synthetic HDRIs (strong, hazy, overcast) |

Copy a template to `claude_max\inbox\NNN_<name>.ms`, set its SETTINGS block and `EXPECTED_FILE`, never
edit the shared functions inside it. Scripts that change the scene follow the stage rules in `3dsmax-bridge-modeling`:
stop after each stage for the user's review.

## Quality gates (from exposure_check.py, on display-referred PNG)

| Measure | Target |
| --- | --- |
| Clipped pixels outside the largest bright blob (window/practical) | < 1 % |
| Crushed pixels (luma ≤ 0.02) | < 2 % |
| Median luma | 0.18–0.45 (interior day 0.30–0.45, evening 0.18–0.30) |
| Neutral highlights: mean R−B on bright low-saturation pixels | within ±0.04 (warmer is OK for evening) |

## Render limits

| Purpose | Size | Limit |
| --- | --- | --- |
| Light test | 600–900 px long side | 15–30 s (`progressive_timeLimit` in ms) |
| Client preview | 1400–2000 px | 60–90 s or noise 5 % |
| Final | full CameraResolutionMod size | noise (`adaptivity_targetError`) 3 %, demanding shots 2 %; denoise blend 0.65 |

Always restore the time limit and override state after a test render (the template does).

## Memory
Corona facts learned on this machine (the HDRI `uAngle` calibration, denoiser enum confirmed in the UI, new
traps) belong in a notes file next to the project (for example `Corona_lighting_notes.md`, or a Claude Project doc if
you use Projects). Read it at the start. Do not edit this skill's files to store them; if a fact is general
and verified, open a pull request on the toolkit repo instead.
