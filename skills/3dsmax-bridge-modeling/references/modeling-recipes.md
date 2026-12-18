# Modeling recipes (accepted in client review)

Each recipe was built through the bridge in real residential and office scenes, rendered, and accepted in
client review. Shell rules (walls, floors, skirting, tiles, windows, doors, facades) are in
`shell-from-cad.md`. Coordinates in the examples are from that scene; read them as patterns. Helper names
(`cbBox`, `cbAttachAll`, …) are in `scripts/maxscript/lib_build.ms`. Full scripts are in `examples/`.

## 1. Chunky stone counter, no overhang, integrated sink, drawer each side

Request: a thick countertop with no overhang, an integrated sink, and one drawer on each side of the sink.

1. Hide the old top, apron and sink in `99_OLD_*_Hidden`.
2. Slab: `cbSlabWithHole` from the wall face to 10 mm behind the cabinet face line, 220 mm thick, hole corner
   radius 40.
3. Basin: `cbBasin` 1 mm smaller than the hole, depth 170, fillet 40 (the ChamferBox corner radius matches the
   hole radius, so the rim closes with no gaps).
4. Front skin, 10 mm thick, built from strips so that 3 mm reveals outline each drawer: a top strip and a
   bottom strip over the full length, then vertical pieces between the drawers, then the two drawer fronts.
   Real 10 mm-deep grooves read far better in clay than drawers drawn as proud panels.
5. Front flush with the cabinet face frame (no overhang). Knobs: `cbKnobX` at drawer centres.
6. Remove the old knobs that sat on the replaced apron: delete knob-object faces above the carcass top
   (`polyop.getFaceCenter`), then attach the new ones.

## 2. Raised-panel cabinet fronts (inset, with face frame)

`examples/vanity_and_door_detail.ms`, function `rpFront`: three bevelled shapes stacked on a 16 mm slab:
an outer stile/rail ring (6 mm), an inner ogee step (3 + 2.5 mm, outline −3), and the raised field
(1.5 + 4.5 mm, outline −min(18, 0.3·size)). Built flat in local XY, then turned to face the room with one
`matrix3`. Mushroom knobs from stacked cylinders and a squashed sphere; barrel hinges as small cylinders.

## 3. Slim steel door with rippled glass

Same example file, section B. T-profile frame 50 mm face, a leaf with 42 mm stiles, muntins at the reference
proportions, glazing beads, three knuckle hinges, and a tapered vertical pull built as an 8-vertex mesh with
two standoffs. Rippled ("crinkled") glass: boxes with dense segments (every 12 mm) plus two Noise modifiers
(scale 90 / strength 7 and scale 22 / strength 4, fractal).

**Aligning heights**: when the review asks for two openings to line up, take the head height from the other
opening's outer casing (`casing.max.z`) and move the frame's top members and the wall opening's head loop by
the same delta (vertices above a threshold, base object of the wall).

## 4. Window: full height, slim frame (like a modern steel/aluminium window)

Request: a full-height window with a thinner frame, matching another window in the house.

1. Enlarge the wall opening by moving the base-object vertices of the sill loop down. If the wall has an edge
   loop between the old and new sill, move that loop below the new sill first.
2. Hide the old window. Build a single fixed pane: a 32 × 45 mm frame (four boxes) set back inside the
   reveal, an 8 mm glazing bead inside it, and a 6 mm glass box 18 mm behind the frame face, overlapping the
   frame by 6 mm so no light leaks.
3. Glass material: reuse the scene's window glass (often a sub-material of the old window's Multimaterial:
   `cbSubMatById`).

## 5. Sheer drapes on a rod with round rings

1. Rod: a 13 mm radius cylinder (`dir = [0,1,0]`) across the alcove, about 130 mm above the window head, with
   28 mm wall plates at both ends.
2. Panels: `cbDrapePanel`, top about 75 mm below the rod, bottom 4 mm above the floor, 6–7 folds per
   half-metre, amplitude growing from 16 mm at the top to 30 mm at the hem, Shell 1.5 mm.
3. Rings at the panel's zero crossings (where the cloth passes the rod centre line): Torus radius 24 / 3.5
   around the rod, plus a thin clip cylinder and a small jaw box down to the fabric.
4. Material: thin translucent CoronaPhysicalMtl (`useThinMode`, `translucencyFraction` 0.6), in `try` blocks.

## 6. Leaded glass lantern (truncated icosahedron) with chains

`scripts/python/lantern_sconce_gen.py` computes the 60 vertices, 32 faces (12 pentagons, 20 hexagons) and 90
edges, drops the top pentagon for the socket, insets each pane 4 mm for the lead came, builds square lead
prisms along the edges, a revolved socket and bulb, three chains of alternating torus links to a canopy, and
writes one `.ms` file. Diameter, position, ceiling height, sconce position/rotation and name prefix are
command-line options; the sconce is already built at the corrected real size (recipe 7).

## 7. Wall sconce at the product's real size

Review note: the sconce projected too far from the wall compared with the real product.

This is geometry you model yourself, so scaling parts separately is allowed here; never do it to an imported
asset (uniform only). Look up the product sheet (height, width, projection, back plate). Then keep the back
plate on the wall and:
- scale the head (cup, shade, sleeve, bulb) uniformly to the real width, and move it in so the projection
  matches;
- scale the arm in X (projection) and Z (drop) about its wall end so it still meets the cup.
Uniform scaling of the whole fixture gets the projection right but makes the shade too small. Print the final
projection, height and width and compare them with the product sheet.

## 8. Framed art centred on a wall

1. Find the wall face with a ray from inside the room (`cbHit walls [x, y, z] [0,1,0]`), and the two wall
   ends with rays along the face, 5 mm in front of it. A ray that grazes a chamfered corner misses, so keep a
   fallback coordinate.
2. Centre = midpoint of the two ends. Two 381 mm (15") pieces stacked with a 90 mm gap, group centre 1500 mm
   above the floor.
3. Each piece: a 12 mm metal frame ring (four boxes, 30 mm deep) and a silk/canvas panel recessed 8 mm.
4. Check in the camera that the art does not overlap other fixtures (pendants, sconces).

## 9. Camera push-in without changing the clipping cut

Move `pos` and `target.pos` by the same vector along the view axis and reduce `clippingNear` by the same
distance. Before moving, compute what leaves the frame: with a horizontal FOV `f`, a point at lateral offset
`dx` and depth `d` is visible when `abs(dx)/d < tan(f/2)`. Tell the user what will be cropped (for example
the window on the far side) before they send the image to a client.

## 10. Frameless shower glass with hardware

Never a bare glass panel: the user always wants the metal hardware.
`lib_shell.ms`: build in a frame on the floor (`shFrameTM origin direction`), glass 10 mm (`shGlassPanel`,
2200 high, 14 mm above the floor), hardware into one array, then `shJoin` it into `FURN_Shower_<Room>_Hardware`.
- Walk-in panel: two wall clamps (z 400 and 1800) and a stabiliser bar to the side wall at about 2150
  (`shWallBar`), or a ceiling rod (`shCeilRod`).
- Corner enclosure: side panel + fixed panel with clamps, a 700 door hinged on the fixed panel with two
  glass-to-glass hinges (z 300 and 1900), a back-to-back pull handle at 1050, a header bar over the door.
- Materials: `MTL_Glass_Shower` (CoronaPhysicalMtl, IOR 1.52, not thin) and `MTL_Shower_Metal` (metal, roughness
  0.18, or brushed inox / black per brief). Group `GRP_Shower_<Room>`, pivot at the base.
- No curtain or other object inside the shower zone.

## 11. Glass door or partition in a slim metal frame, fluted glass

Frame from boxes 30–50 mm, the leaf frame inside it, fluted glass with `shFluted` (pitch about 20, depth 3–4,
thickness 8) in the frame rebate, a long pull handle. Same profile for fixed partitions, up to the agreed height.

## 12. Vanity front with slats (from a product photo)

40 mm vertical slats with three 2.5 mm grooves each, R250 rounded ends on the cabinet, module joints 25 | 90 | 25,
a 25 mm black gola profile under the top, top overhang 12 mm. Build one slat profile as a spline, extrude, then
array; attach per module. Ribbed variant: a continuous R15.5 half-round rib profile extruded over the drawer
fronts.

## 13. Wardrobe from a reference photo

Doors about 615 wide full height (floor clearance for a recessed plinth 100 high, set back 50), an open oak niche
(420 clear, 5 shelves) with LED strips at both sides (CoronaLightMtl strips, see the lighting skill), split round
oak handles Ø240 at 1050, two rows of oak shaker drawers (inset 55, recess 6). The skirting is cut behind it.
For open sections: sides, back partition, top, bottom, recessed plinth, shelves at the heights the drawing
gives.

## 14. Desk with a waterfall leg

Oak top 50 thick at 750, a 50 mm waterfall leg at the window end notched around the skirting, a hanging 2-drawer
block (430 wide, z 460–700) at the other end, a recessed rail 130 high under the top. A slat band above
(72 slats 12/12, 18 deep) in wall colour when the reference shows one. Move the chair into the knee space.

## 15. Curved wall clad in wood panels

Split the curved wall face into panels with 6 mm joints, from 24 mm above the floor to the ceiling line, each
panel a segment of the arc extruded to 18–20 mm; round primitives on the same feature get 32–64 sides.

## 16. Wall niche with a coloured lining and LED

Line the back, sides and soffit (separate objects, one colour), add a front portal frame, and LED strips on both
jambs and along the top (light-material strips, emitter hidden from the camera).

## 17. Pendant lights in a row

Model one pendant (body, cable to the ceiling, canopy) with a Corona light inside, then place **instances**
(`GRP_LGT_Pendant_NN` on `05_LGT_Lights`). Check the canopy is on the current ceiling after any height change.

## 18. Ceiling recesses for lights and curtains

On the room's own ceiling slab only: downlight holes Ø60 × 50 deep, an LED slot 80 deep over the vanity (open to
the wall), a curtain pocket 100 wide × 80 deep along the window. Cutters are boxes and cylinders, `shCut` with
ProBoolean, then convert to poly; report the depths. Lights 5–10 mm below the recess.
