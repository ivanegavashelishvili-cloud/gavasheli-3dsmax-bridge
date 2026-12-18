# Interior lighting recipes (Corona 13/14)

These are starting points. Every recipe ends with a test render and `exposure_check.py`. Exposure values
are for the stack's SimpleExposure operator (EV) with a CoronaSun at intensity 1.0, from the user's own tests.
They move with the scene: a dark-walled room needs ~+0.5–1 EV more than a white one.

## Choosing the source

| Situation | Source | Why |
| --- | --- | --- |
| Sunny, sun patches on floor/walls wanted | CoronaSun + CoronaSky | exact direction, crisp but soft-edged patches |
| Overcast, calm, Scandinavian/minimal | HDRI without a strong sun, or CoronaSky with sun off | even, soft wrap |
| Realistic view out + reflections matter (glossy floors, kitchens) | HDRI | real sky colour in reflections |
| Night | CoronaSky night (moon, `nightBlueness`) or dark-blue HDRI + warm practicals | |
| Bathroom without windows | artificial only, 1 key + fill | |

## 1. Morning sun (soft, fresh)
- Sun azimuth: key window outward azimuth ± 30–45°. Elevation 18–28°.
- Sun `sizeMultiplier` 3–4 (soft edges), intensity 1.0.
- Exposure start −2.3 EV; contrast 1.2–1.3; Filmic rich shadows 0.4–0.6; white balance 6500–7000 K.
- Tested on a residential bedroom scene: dir [0.75, 0.45, 0.40], intensity 1.0, size 3.0, exposure −2.3,
  contrast 1.25, rich shadows 0.5, highlight compression 2.0, WB 7000 K.

## 2. Afternoon / golden hour
- Elevation 10–20°, azimuth from the west-facing window ± 30°.
- Sun `sizeMultiplier` 2–3. Let the low sun read warm; keep WB 6000–6500 K so it is not corrected away.
- Exposure start −2.3 to −2.6 EV, contrast 1.3, highlight compression 2.0–2.5.
- Tested (variant G "morning low"): dir [0.80, 0.50, 0.25], size 2.0, exposure −2.6, contrast 1.3, rich
  shadows 0.6, HC 2.5, WB 7200 K.

## 3. Overcast / soft daylight
- Sun off (or HDRI with low sun share from `hdri_sun.py`).
- Exposure start −0.6 EV (tested bedroom scene). Contrast 1.1–1.2, rich shadows 0.2–0.3, WB 6500 K.
- If the room looks grey: raise exposure and add a little contrast. Never add saturation.

## 4. Sun behind the building (project's "soft daylight" look)
- Sun outside the windows' field (e.g. east when the windows face west), size 4, so no direct patches
  enter; the sky does the work. Used on a residential bedroom scene.

## 5. Evening (dusk) with practicals
- Sky: low or below-horizon sun, CoronaSky (blue hour) or dusk HDRI; outside 1–2 EV darker than inside.
- Practicals 2700 K, ceiling at 3000 K, dimmed to 30–60 % in LightMix.
- WB 4500–5500 K so the inside is warm and the outside blue.
- Median luma target 0.18–0.30.

## 6. Night
- CoronaSky with `nightBlueness` and a moon, or a very dark blue HDRI. Alternatively a dim, large (size 8–10),
  bluish CoronaSun as moonlight.
- All warm practicals on; downlights subtle. Expect noise: use the 2 % noise limit for the final.

## Artificial light starting values

| Fixture | Corona setup | Start |
| --- | --- | --- |
| Downlight (recessed) | CoronaLight disk Ø 60–80 mm or IES, 5–10 mm below the recess, `visibleDirectly` false if the fixture shows its own lens | 3000 K; set by test |
| Cove / slot | rectangle CoronaLight along the slot, or CoronaLightMtl strip | 3000 K |
| LED strip in a shelf or wardrobe | 3 × 12 mm box with CoronaLightMtl, near the front edge pointing back or down, `castShadows` off | light-mtl intensity 5–15 |
| Vanity / mirror | rectangle lights left and right of the mirror or a strip above, front-facing | 3000–3500 K |
| Pendant / table lamp with shade | sphere CoronaLight inside the shade, `visibleDirectly` false; shade material translucent | 2700 K |
| Fill for a dark corner (cheat) | large rectangle CoronaLight, `visibleDirectly/Refl/Refr` false, low intensity | use only if the client wants it |

Kelvin on CoronaLight: `colorMode = 1`, `blackbodyTemp = 3000.0`.

## Fixing common problems

| Symptom | Cause | Fix |
| --- | --- | --- |
| Windows white, room OK | dynamic range | highlight compression 2–3; or `bg_overrideDirect` with a darker sky for direct view |
| Room dark, sun patch burnt | hard high sun | lower elevation, larger `sizeMultiplier`, exposure up, HC up |
| Flat, grey | soft light with no key | give the sun a raking angle, contrast 1.2, rich shadows 0.4 |
| Orange image | WB too low for warm lights | WB up toward 6500 K, or lights to 3000 K |
| Blotchy dark corners | GI noise | longer render or lower noise limit; do not raise the light sample multiplier first |
| Fireflies on chrome | caustics or bright small lights | keep `shading_maxSampleIntensity` at 20; enlarge the light sources |
| LED strip looks like a white bar | emitter visible / too bright | lower intensity, hide the emitter behind the profile lip |
