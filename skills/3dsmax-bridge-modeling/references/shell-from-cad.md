# Interior from CAD: the full build

How a complete interior scene is built from a client plan (AutoCAD/ArchiCAD DWG, PDF drawings, elevations),
stage by stage. Every rule here came out of real projects and client rounds; where a rule says "the user", it
is how the scene owner wanted it and it is the default unless their project says otherwise.

Stages, stop after each one for review: **1** CAD and layers, **2** shell (walls, openings, slabs, ceilings,
floors, skirting, wall tiles, windows, doors), **3** furniture, **4** cameras, **5** verification report.

## 0. Before building: ask only what the drawings do not give

Defaults when the drawing and the user say nothing: ceiling 3130, window head 2700, windows floor-to-ceiling
(sill 0), interior door head 2100, slabs 200. Write every height you assume in the report.

Things that varied between projects and must be confirmed, not guessed: the real ceiling height (one bathroom
was lowered to 2800 mid-project; an office was 3000 to the slab with everything on the walls up to 2600 and
beams at 2600–3000), whether a zone is a room or a terrace, whether a zone has a ceiling, and the units of an
imperial plan (inches × 25.4). Ambiguous zones: build them as separate objects and ask at the end.

Elements the user labels on the plan or elevation (a TextPlus label such as "wall wardrobe") are modelled from
the matching elevation.

## 1. CAD and layers (`scripts/maxscript/cad_setup.ms`)

- Import the DWG (`importFile dwg #noPrompt` merges it; text comes in as splines). Put the new layers under
  `00_CAD_References`: frozen, non-renderable, normal display (not box), own colours (`showFrozenInGray off`),
  objects prefixed `CAD_`.
- A revised plan goes in as a new child layer (`00_CAD_Rev_<date>`); hide the old one, never delete it. Match the
  new drawing to the scene on columns or wall corners and print the shift you applied.
- Create the scene layers: `01_ARCH_Walls_Floors_Ceilings`, `01_ARCH_Ceilings` (ceilings always on their own
  layer), `02_ARCH_Doors_Windows`, `03_FURN_Main`, `04_DECOR_Props`, `05_LGT_Lights`, `06_CAM_Cameras`, and
  empty sublayers prepared for later content when the project is large (for example `01_ARCH_Beams`,
  `02_OPEN_Facade_Glass`, `01_ARCH_Ceiling_Services`).
- After this stage and every later one, run `scripts/maxscript/layers_sort.ms` (with the room names in `ROOMS`):
  every object lands on its layer, per-room sublayers exist for later content, unplaced objects are listed.
- Read every coordinate from the CAD splines (`getKnotPoint` returns world coordinates). Never read positions
  from a screenshot.

## 2. Plan data and the shell generator (`scripts/python/plan_to_shell.py`)

From the CAD dump, write a plan JSON (format in the script header, example in `example_plan.json`):

- **walls**: one rectangle per straight wall piece, from the wall hatch/outline. Overlaps are fine. Walls drawn
  around or behind built-in wardrobes are normal walls.
- **openings**: one rectangle across the wall thickness per door or window, with sill and head. Read door swings
  and window symbols from the CAD; a wall gap with a swing arc is a door.
- **rooms**: a name and one point inside each room, the floor type, ceiling height (or `null` for no ceiling),
  `tiles: true` for bathrooms.
- **skirting_cuts**: the footprint of every wardrobe or cabinet standing against a wall.

Run `python3 plan_to_shell.py plan.json NNNN_shell.ms --check`. The check must print `open_edges: 0`,
`isolated_verts: 0`; read the warnings (a room open to the outside means a wall or opening is missing). Then send
the `.ms` through the bridge and read the `OBJ|`/`FLOOR|`/`TILE|` lines. The generator handles axis-aligned
walls. Build diagonal or curved walls as their own closed poly (`shPoly` in `lib_shell.ms`) from the CAD
points, attach them to `ARCH_Walls`, weld, and check `open:0` again.

## 3. Walls

- **One clean closed Editable Poly** for all walls (`ARCH_Walls`), like one box modelled with Edit Poly:
  exact, fully welded vertices, no loose points, no overlapping or internal faces, openings cut in.
- **Material IDs**: 1 interior faces, 2 exterior/facade faces, 3 window reveals, 4 door reveals, 5 hidden
  faces (tops, bottoms). Extra IDs when needed: 6 for an accent wall (a different paint on one wall, selected by
  face normal and position) or a shadow-gap skirting groove.
- **Edges**: besides the vertical edges at openings, the horizontal edges at every sill and head level run
  across all wall faces and around corners (the generator does this by building on one grid).
- **Above doors** the wall keeps its full thickness up to the ceiling: no thinner strip or recess.
- **Chamfer** on top, never collapsed: amount 3–5 (4 is standard), 3 segments, mitering Radial, end bias 0.5,
  fixed amount, Set Chamfer Material off, Smooth on, smooth chamfers only, smooth to adjacent, threshold 30,
  min angle 20 so flat edges are skipped (`shChamfer`). Box UVW 2500 for paint.
- **Changing an opening later**: move the base-object vertices of its head or sill loop by coordinate (a door
  head raised from 2100 to the door frame top was 4 vertices); never ProBoolean the walls. Move intermediate
  loops first if the new sill passes them. Keep the opening head equal to the door frame top.
- **Walls must not intersect anything**: beams, columns, furniture and panels stop at the wall face.

## 4. Slabs and ceilings

- Floor and ceiling slabs are 200 mm, closed top and bottom (`ARCH_Slab_Floor` under the whole footprint).
- **A separate ceiling object per separate room** (`ARCH_Ceiling_<Room>`, layer `01_ARCH_Ceilings`) so each
  height can change on its own (a WC or bathroom often gets a lower one). Bottom face ID 1, the rest ID 5.
- A **dropped ceiling** is its own object (`ARCH_Ceiling_<Room>_Drop`, for example at 2600 in bathrooms). When a
  ceiling height changes, rename the old one `_OLD`, hide it, and check what hung from the old height (pendant
  canopies, tiles, wall heights).
- **Recesses** in one room's ceiling (downlights Ø60 × 50 deep, an 80 mm LED slot over a vanity open to the wall,
  a 100 mm wide × 80 mm curtain pocket along a window) are cut with ProBoolean on that ceiling only (`shCut`).
  Report the depths you chose.
- Industrial exposed ceilings: see section 11.

## 5. Floors

- Per room: a closed spline along the inner wall perimeter `ARCH_FloorLine_<Room>` (hidden, non-renderable),
  closing across door openings at the middle of the wall thickness; its copy `ARCH_Floor_<Room>` carries the
  floor modifier.
- **FloorGenerator** only in separate rooms: 600 × 600, extrude 2, bevel 2, outline 0, straight rows (row offset
  0), unless the user sets their own. FloorGenerator chokes on lines with many points, so **large open spaces**
  get a plain 4 mm Extrude of the perimeter (3 mm for porcelain) and a material.
- **The user's sample floors** come first: if the scene has a parquet or tile floor the user set up, rename it
  `SAMPLE_Floor_<Kind>`, copy its modifier and material to every floor of that kind, and hide the sample.
- Settings that were accepted: oak planks 1200 × 180, row offset 300–900, extrude 3, bevel 1; carpet as one
  6000 × 6000 tile, no bevel, no grout; bathroom tiles 600 × 600 (grout 1.5) or 1200 × 1200.
- Bathroom floors are built like the other rooms. A shower floor or curb follows the shower outline.

## 6. Skirting

- Per room `ARCH_Skirting_<Room>`: 80 high × 12 thick, standing on the floor finish (4 mm), along the wall
  faces, chamfered. The generator builds it as an extruded strip; the Sweep alternative is the perimeter line
  with the door segments deleted and a Bar profile 80 × 12 (`CurrentBuiltInShape = 2`).
- **Cut it** at every door opening, at floor-level windows, and **wherever wardrobes or cabinets stand against
  the wall** (always).
- No skirting in bathrooms (tiled) or on terraces, unless the drawing shows it.
- Offices or modern interiors may use a 20 × 20 shadow-gap skirting instead: a recessed groove in the wall
  poly with its own Material ID (6), dark.

## 7. Bathroom wall tiles

- A separate shape on **every tiled wall face**, 1 mm in front of the wall, full height to the ceiling unless the
  drawing shows a tile height, with door and window openings cut out (outline notches for openings from the
  floor, inner loops for windows). FloorGenerator on each → `ARCH_WallTile_<Room>_<NN>`.
- Tile layout from the spec: for large slabs, for example 1200 (along the wall) × 2800 (vertical), extrude 2,
  bevel 2, MinRowOffset 0. Use the user's tile sample's modifier when there is one.
- Mosaic or a different tile only where the drawing shows it (for example only in the shower zone).
- Wallpaper behind a wall cabinet: a plane 1 mm in front of the wall with a planar UVW at the real roll size.
- Glass and tiles stay in the clay exclude list only if the user put them there.

## 8. Windows

- Separate objects on `02_ARCH_Doors_Windows`: frames and glass apart, glass named `*Glass*` so clay setup can
  find it. The generator makes a frame ring (50 mm, optional mullions) and a 6 mm glass set in the reveal.
- Glass: `MTL_Glass_Clear` (CoronaPhysicalMtl, white, refraction 1, IOR 1.52, roughness 0, thin-walled for panes).
- Detailed window (when the camera sees it): an outer frame ring 40 mm wide × 70 deep, a sash 55 deep inset
  45 mm with its own ring, glass 5 mm between, hinges and handles as small boxes and cylinders, all attached into
  one object with Material IDs (frame, glass, hardware). For a slim modern window see recipe 4.
- Floor-to-ceiling glazing to a terrace and a stair window can have a lintel band above the head (2700–3130).

## 9. Doors

- The wall gets the opening; the leaf and frame come from **the user's sample door** (a model they gave or
  placed in the scene). Fit it to each opening with `shFitToOpening`: the frame band keeps its profile and only
  the middle stretches to the opening width and wall thickness; never scale the model. Rotate so the hinge side
  and swing match the CAD; group as `GRP_Door_<Room>` with the pivot at the base centre (`shGroupPivot`).
- The door frame top equals the opening head: if the user's frame is taller than the opening, raise the opening
  (wall vertices), do not squash the door.
- Hide the sample when all doors are placed. Door finishes from the brief (for example fluted glass in a metal
  frame, or veneered MDF in a director's office; a walnut door made as a copy of another door).

## 10. Vitrage, glass partitions, curtain walls

- **Curtain walls are separate straight glass pieces per pane**, following the drawing, never one bent line.
- Detailed facade bay (accepted): outer aluminium caps at the sill, at the spandrel line and at the top; a
  back-painted glass spandrel above the vision glass; inner transoms with EPDM gaskets; an IGU 6/16/6 with a
  spacer; mullions with an inner body to the transom and a full-height outer cap; aluminium fins with a chamfer;
  double-leaf doors with pull handles in door bays. Build each bay in its own frame (`shBayTM`) from boxes with
  Material IDs (`shPB`), attach into one frame object and one glass object per facade, materials as
  Multimaterials (`MTL_Facade_Frame_Multi`, `MTL_Facade_Glass_Multi`).
- Interior glass partitions and glass doors: slim metal frames with fluted (reeded) glass (`shFluted`), up to
  the agreed height (for example 2600 with a panel or wall above).
- **Shower glass always gets metal hardware**: wall clamps, glass-to-glass hinges, a stabiliser bar to the wall
  or a ceiling rod, a pull handle on doors (see recipe 10). Plain clear glass with clamps when the brief says
  frameless, no black frames unless asked.

## 11. Beams, columns, exposed ceilings

- Model only the beams that are in the DWG. A whole layer of beams that were not in the drawing had to be deleted
  later.
- Beams are **separate pieces between supports** (columns, walls, other beams) so unwanted ones can be deleted,
  extended to meet their supports, never intersecting walls or each other.
- Industrial exposed ceiling with services (ducts, sprinkler pipes, cable trays) from the user's kit model:
  rename the kit pieces `KIT_*` on a hidden source layer and place **instances**; nothing hangs below the beam
  soffit (the agreed limit); ducts butt into beams; pipes drop under a beam only where they cross it (four
  elbows per crossing); hangers go up to the slab; sprinkler heads upright; each system on its own layer; check
  "0 objects below the limit" in the report.

## 12. Materials and mapping

- Walls: one Multimaterial `MTL_Walls` (IDs 1–6), CoronaPhysicalMtl only.
- Box UVW sizes that worked: plaster 1600, concrete 2000, wood 1300 × 2600, microcement 2400, carpet 1000,
  paint 2500.
- Report missing bitmaps immediately with their paths (models often come with paths from another PC).

## 13. Finish of stage 2

1. `layers_sort.ms`, then one grey wire colour for every scene object (`shWireGrey`), CAD excluded.
2. Run `scripts/maxscript/scene_checks.ms`: closed architecture, Chamfer present, furniture on the floor,
   missing bitmaps, non-Corona materials, intersections with ceilings.
3. Top and perspective `ClaudeShot`s of each room (hide ceilings for the top view), then the report: what was
   built, every assumed height or depth, what did not match the CAD, ambiguous zones, and questions.
