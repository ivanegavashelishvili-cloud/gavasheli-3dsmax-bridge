# Changelog

## 0.2.0 — 2026-12
- Full interior from a CAD plan: `references/shell-from-cad.md` (every rule refined in real projects: walls,
  openings, slabs, ceilings, floors, skirting, bathroom tiles, windows, doors, vitrage and facades, beams,
  exposed ceilings, materials), `scripts/python/plan_to_shell.py` + `example_plan.json`,
  `scripts/maxscript/lib_shell.ms`, `cad_setup.ms`, `scene_checks.ms`.
- `references/cameras.md`; recipes 10–18 (shower glass hardware, fluted glass doors, slatted vanities,
  wardrobes, desk, curved cladding, niches, pendants, ceiling recesses); more MAXScript traps.
- Skill covers asset fitting and clay render preparation.
- `layers_sort.ms`: automatic layer structure and sorting by prefix or type, per-room sublayers.
- Icon (`assets/icon.svg`, PNG 64–512). No Georgian text in the skills.
- The repository is a Claude plugin (`.claude-plugin/plugin.json` with the icon, `marketplace.json`).
- Overview presentation: `docs/GAVASHELI_3ds_Max_Bridge.pdf`.
- Skills run through other 3ds Max MCP servers too (`references/other-bridges.md`).

## 0.1.0 — 2026-12
- Folder bridge with configurable root, `shotlib.ms`.
- Skill `3dsmax-bridge-modeling`: conventions, bridge protocol, MAXScript traps, 9 recipes, `lib_build.ms`
  (13 helpers, self-test passes on 3ds Max 2022.1), probes, backup, clay and close-up check scripts, examples.
- Skill `corona-interior-lighting`: daylight/HDRI, artificial light, tone mapping with read-back, exposure
  checks, LightMix.
- Default rules: undo per section, automatic backup copy, short clay checks allowed, uniform scale for
  imported assets only.
