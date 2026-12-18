# Verified Corona MAXScript API (user's machine)

Read from 3ds Max 2022.1 (maxVersion 24000) with Corona 14 (build Nov 11 2025) through the bridge, in
probes 900, 915, 1012, 1015, 1180, 2048 and 2049. **Status** says how far each name is proven:
- **set+read**: set by script and read back as expected
- **set**: set by script in earlier jobs, renders looked right
- **read**: property exists and was read; never set by script yet
- **enum?**: an integer enum whose meaning is not confirmed in the UI. Confirm once and write it to the
  notes file (see Memory in SKILL.md).

MAXScript is case-insensitive (`colormappingoperator_simpleexposure` = `colorMappingOperator_simpleExposure`).

## Renderer (`renderers.current`, class `Corona`)

| Property | Status | Notes |
| --- | --- | --- |
| `progressive_timeLimit` | set | milliseconds, 0 = none |
| `progressive_passLimit` | set | 0 = none |
| `adaptivity_enable`, `adaptivity_targetError` | set | noise limit in %, e.g. 3.0 |
| `denoise_filterType` | set, enum? | past jobs used 1 for "High Quality"; this scene had 2. Confirm in UI |
| `denoise_blendEnabled`, `denoise_blendAmount` | set | 0.65 default |
| `mtlOverride`, `mtlOverride_enabled`, `mtlOverride_includeMode` | set+read | clay |
| `overrideMtl_exclude` | set+read | array of nodes |
| `mtlOverride_preserveGlassMtl`, `mtlOverride_preserveLightMtl` | set | |
| `colorMap_pipeline` | set+read | first operator of the tone-mapping stack (see below) |
| `colorMap_enabled` | read | |
| `colorMap_iso`, `colorMap_fStop`, `colorMap_shutterSpeed` | read | physical exposure; the stack's exposure operator is used instead |
| `bg_source`, `bg_texmap`, `bg_color` | read | background |
| `bg_overrideDirect`, `bg_texmapDirect`, `bg_colorDirect` | read | direct-visibility override (view out of windows) |
| `bg_overrideReflect` / `Refract` + `bg_texmapReflect` / `Refract` | read | |
| `lights_samplesMult` (2.0), `shading_giToAaRatio` (16), `shading_maxSampleIntensity` (20), `shading_maxRayDepth` (25) | read | Performance tab: leave at default |
| `shading_primarySolver` (1), `shading_secondarySolver` (2) | read | GI solvers, leave |
| `lights_enviroSolver`, `lights_enviroDistance` | read | |
| `caustics_emitFromEnviro`, `caustics_maxSampleIntensity` | read | |
| `vfb_clearBetweenRenders` | read | untick to resume a stopped final |
| `colormap_lightselect_elementNames`, `colormap_lightmix_elementNames` | read | LightMix bookkeeping, read only |
| `colorMap_lightmixColors`, `colorMap_lightmixIntensities`, `colorMap_lightmixEnabledLayers` | read | arrays per LightSelect |
| `bloomGlare_bloomIntensity`, `bloomGlare_glareIntensity` | read | |

Rendering from the bridge (set, works): 
`local bm = render camera:c outputwidth:800 outputheight:600 vfb:false quiet:true progressbar:false; bm.filename = f; save bm; close bm`

### CoronaFp interface (`CoronaRenderer.CoronaFp.<fn>`)
Listed by `showInterfaces renderers.current`. Call it through the global `CoronaRenderer.CoronaFp`
(called: `getCoronaVersion()` returned "14, build timestamp: Nov 11 2025"). `renderers.current.CoronaFp`
does **not** work (returned an error in 2050). Other functions: status listed.
`getCoronaVersion()`, `getBlackbodyColor <float>` (returns color, check the range on first use),
`showVfb <bool>`, `saveAllElements <file>`, `getVfbContent <channel> <toneMapping> <renderStamp>`,
`bakeLightMix()`, `bakeIthLightMix <index>`, `showLightMixSetupDialog()`, `stopRender()`,
`resumeRender()`, `startInteractive()`, `savePostSettings <conf>`, `loadPostSettings <conf>`,
`runSceneCheck()`.

`savePostSettings` / `loadPostSettings` are the safe way to store and restore a whole tone-mapping
look (.conf), e.g. before experiments.

## Tone-mapping stack

`renderers.current.colorMap_pipeline` is the first (top) operator. Walk it with
`op.colorMappingOperator_nextOperator` (**not** `op.nextOperator`, which fails). Every operator has
`colorMappingOperator_enabled`.

| Class | Value property (set+read unless noted) |
| --- | --- |
| `SimpleExposureOperatorPlugin` | `colorMappingOperator_simpleExposure` (EV) |
| `WhiteBalanceImprovedOperatorPlugin` | `colorMappingOperator_colorTemperature` (K) |
| `GreenMagentaTintOperatorPlugin` | `colorMappingOperator_greenMagentaTint` |
| `ContrastOperatorPlugin` | `colorMappingOperator_contrast` |
| `SaturationOperatorPlugin` | `colorMappingOperator_saturation` |
| `ReinhardOperatorPlugin` | `colorMappingOperator_highlightCompression` (the "Highlight compression" operator) |
| `FilmicOperatorPlugin` | `colorMappingOperator_highlightCompression` ⚠, `colorMappingOperator_richShadows` |
| `AcesOtOperatorPlugin` | `colorMappingOperator_opacity` |
| `LinearToSrgbOperatorPlugin` | none |
| `CurvesOperatorPlugin` | `colorMappingOperator_master_nodes` (+ r/g/b nodes), read only so far |

Stacks differ between scenes (seen: ACES first; or Curves → LinearToSrgb → Filmic → Reinhard → Saturation
→ Contrast → Tint → White balance → Exposure). Never reorder. To add a missing operator: create it
(`FilmicOperatorPlugin()`), relink `colorMappingOperator_nextOperator`, reassign `colorMap_pipeline` if the
head changed. `scripts/maxscript/tm_stack.ms` does this.

⚠ **TRAP (seen 907–912):** with both Filmic and Reinhard in the stack, setting Filmic's
`colorMappingOperator_highlightCompression` did not stick, and reading it returned the Reinhard value. In
2049 the two read different values set in the UI (0.8 vs 2.0). Always read back after setting; on
mismatch ask the user to set Filmic highlights in the VFB. `richShadows` sets fine.

Per camera: `CoronaCam.colorMappingOverride` (bool) + `CoronaCam.colorMappingPipeline`. If true, that
camera ignores the renderer stack.

## CoronaSun (node)
`on, intensity (1.0), sizeMultiplier (1.0), colorMode (enum?, default 2), colorDirect, blackbodyTemperature,
visibleDirectly, visibleRefl, visibleRefr, visibleCaustics, targeted, targetDistance, textured,
excludeList, excludeListIncludeMod, shadowsFromClouds, lightmixBakeOn, lightmixBakeColor`.
Set in past jobs: `intensity`, `sizeMultiplier`, `on`, `targeted`, the transform.

Place by direction (set, works; d points from scene to sun):
```
local d = normalize [0.82, 0.35, 0.45]       -- x, y = azimuth, z = elevation
sun.targeted = false
sun.transform = (matrixFromNormal d) * (transMatrix (sceneCentre + d * 30000))
```
Azimuth/elevation → d: `d = [cos el * cos az, cos el * sin az, sin el]` (degrees, az measured from +X CCW).

## CoronaSky (texmap; `environmentMap = CoronaSky(); useEnvironmentMap = true`)
`skyModel (3), intensityMultiplier, turbidity (2.5), GroundColor, HorizonBlur, affectGround, altitude,
selectedSun, sunSelectionMode, cloudsEnable, cloudsAmount, cloudsVariety, cloudsCirrusAmount,
cloudsAltitude, cloudsHeight, cloudsApplySunColorTint, nightBlueness, selectedMoon, moonSelectionMode,
cloudsApplyMoonColorTint, starsEnable, starsIntensityMultiplier, starsSizeMultiplier` (read).
Corona 14's sky supports a moon and stars: use them for night views out of windows.

## CoronaLight (node)
`on, shape (enum?, 0 default; 1 was used for a rectangular strip), width, height, intensity (50),
intensityUnits (enum?, 0 default), colorMode (1 = Kelvin, set), blackbodyTemp (set), color, directionality,
segments, iesOn, iesFile, iesSharpnessFake, texmap, visibleDirectly, visibleRefl, visibleRefr,
occludeOtherLights, twosidedEmission, targeted, targetDistance, excludeList, excludeIncludeMod,
visibleCaustics`.
Lights are created with `CoronaLight name:"LGT_..."`, then set the transform (default emits along local -Z).

## CoronaLightMtl (material)
`color, intensity (1.0), texmap, texmapOn, emitLight, visibleDirect, visibleRefl, visibleRefract,
directionality, twosidedEmission, occludeOther, affectAlpha, opacityTexmap, excludeList` (read; `color`
and `intensity` set).
Data point (residential scene, LED strip 3 mm × 12 mm, warm 3000 K colour): intensity 60 was far too bright,
12 looked right. Start strips at 5–15.

## CoronaBitmap (HDRI)
`filename, enviroMapping (0 = spherical in use), uAngle, wAngle, gamma, colorspace` (uAngle set in clay
setups; HDRI loaded as `environmentMap`).

## CoronaCam (node; exposure-related)
`ISO, fStop, shutterSpeed, colorMappingOverride, colorMappingPipeline, colorMappingEnabled,
autoVerticalTilt, verticalShift, fov, sensorWidth, enableClipping, clippingNear, clippingFar`.
⚠ Deleting a CoronaCam's target also deletes the camera (2048). Delete the target only when the camera
itself stays, or just delete the camera.

## Render elements
Classes present: `CShading_LightSelect`, `CShading_LightMix`, `CShading_Beauty`, `CShading_Albedo`,
`CShading_Components`, `CShading_RawComponent`, `CShading_Shadows`, `CShading_BloomGlare`,
`CShading_Caustics`, `CMasking_Cryptomatte`, `CMasking_ID`, `CMasking_Mask`, `CMasking_AiEnhancer`,
`CESSENTIAL_Direct`, `CESSENTIAL_Indirect`, `CESSENTIAL_Reflect`, `CESSENTIAL_Refract`, `CGeometry_ZDepth`,
`CGeometry_NormalsShading`, `CInfo_RenderStamp`.

`CShading_LightSelect`: `elementName, enabled, includedNodes (array), nodeSource (0), addEnvironment
(bool), environmentIndex, useDenoise, shadows, applyAtmosphere` (read).
`CShading_LightMix`: `elementName, enabled, enableBloom, enableGlare` (read).
Manage through `maxOps.GetCurRenderElementMgr()`: `NumRenderElements()`, `GetRenderElement i` (0-based),
`AddRenderElement e`, `RemoveRenderElement e`.
