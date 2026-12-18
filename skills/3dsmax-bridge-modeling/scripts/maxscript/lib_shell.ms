-- lib_shell.ms : helpers for building the architectural shell and bathroom/opening details through the bridge.
-- Usage: fileIn @"<toolkit>\skills\3dsmax-bridge-modeling\scripts\maxscript\lib_shell.ms" on its own line BEFORE the
-- script's opening parenthesis, or paste the functions you need.
-- Millimetres. Each function below was used in real client scenes (3ds Max 2022.1, Corona 14) unless marked
-- "NOT YET RUN": those are generalised from a tested scene-specific version.
-- Prefix sh* (lib_build.ms uses cb*; MAXScript is case-insensitive, keep the prefixes apart).

-- ---------- layers, checks, modifiers ----------
fn shGetLayer nm par = (
	local Ly = LayerManager.getLayerFromName nm
	if Ly == undefined do Ly = LayerManager.newLayerFromName nm
	if par != undefined do Ly.setParent (LayerManager.getLayerFromName par)
	Ly
)

-- Editable Poly from vertex list VV, face list FF (1-based vertex indices, counter-clockwise seen from outside)
-- and material IDs MM. Identical vertices must be passed once, so the result is welded.
fn shPoly nm VV FF MM = (
	local wb = box length:10 width:10 height:10
	convertToPoly wb
	polyop.deleteFaces wb #{1..(polyop.getNumFaces wb)} delIsoVerts:true
	for v in VV do polyop.createVert wb v
	local fails = 0
	for i = 1 to FF.count do (
		local fi = polyop.createPolygon wb FF[i]
		if fi == undefined then fails += 1 else polyop.setFaceMatID wb fi MM[i]
	)
	polyop.setFaceSmoothGroup wb #all 0
	wb.name = nm
	if fails > 0 do format "FAILPOLY|%|%\n" nm fails to:ClaudeOut
	wb
)

-- integrity line: vertex/face count, open edges, isolated vertices, bounds (want open:0 iso:0 for walls)
fn shCheck o = (
	local iso = 0
	for v = 1 to polyop.getNumVerts o do if (polyop.getFacesUsingVert o v).numberSet == 0 do iso += 1
	format "OBJ|%|v:%|f:%|open:%|iso:%|bb:% %\n" o.name (polyop.getNumVerts o) (polyop.getNumFaces o) ((polyop.getOpenEdges o).numberSet) iso o.min o.max to:ClaudeOut
)

-- the user's standard Chamfer: Radial mitering, end bias 0.5, fixed amount, no chamfer material,
-- smooth chamfers only, smooth to adjacent, threshold 30; min angle 20 so flat (coplanar) edges are skipped
fn shChamfer o amt = (
	local ch = Chamfer()
	ch.amount = amt; ch.segments = 3; ch.miteringType = 1; ch.miterEndBias = 0.5; ch.amountType = 0
	ch.setmaterial = false; ch.smooth = true; ch.SmoothType = 1; ch.smoothtoadjacent = true; ch.smooththreshold = 30.0
	try (ch.useminangle = true; ch.minangle = 20.0) catch()
	addModifier o ch
	ch
)

fn shUVBox o sz = (local u = Uvwmap(); u.maptype = 4; u.length = sz; u.width = sz; u.height = sz; addModifier o u; u)

-- spline from loops of points (each loop an array of point3)
fn shShape nm loops closed = (
	local s = splineShape pos:[0,0,0]
	for l in loops do (local si = addNewSpline s; for p in l do addKnot s si #corner #line p; if closed do close s si)
	updateShape s
	s.name = nm
	s
)

-- extruded profile: loops drawn in local XY, placed with transform tm, extruded along local Z, one Material ID
fn shExtrude nm loops tm depth mid = (
	local s = shShape nm loops true
	s.transform = tm
	addModifier s (Extrude amount:depth capStart:true capEnd:true)
	convertToPoly s
	polyop.setFaceMatID s #{1..(polyop.getNumFaces s)} mid
	polyop.setFaceSmoothGroup s #all 0
	s
)

-- ---------- floors and wall tiles ----------
-- floor modifier: "floorgen" = FloorGenerator 600x600, extrude 2, bevel 2, outline 0, straight rows;
-- "extrude" = plain 4 mm Extrude (large open spaces, FloorGenerator chokes on many points);
-- "sample:<ObjName>" = copy of the first modifier of the user's sample floor (keeps their settings)
fn shFloorMod kind = (
	if matchPattern kind pattern:"sample:*" then (
		local src = getNodeByName (substring kind 8 -1)
		if src == undefined then undefined else copy src.modifiers[1]
	) else if kind == "extrude" then (Extrude amount:4 capStart:true capEnd:true)
	else (
		local fg = FloorGenerator()
		try (fg.length = 600; fg.width = 600; fg.Length_R = 600; fg.Width_R = 600; fg.DoExtrude = true; fg.Extrude = 2; fg.DoBevel = true; fg.Bevel = 2; fg.Outline = 0; fg.MinRowOffset = 0; fg.MaxRowOffset = 0) catch()
		fg
	)
)

-- floor of a room: hidden non-renderable line ARCH_FloorLine_<rn> + ARCH_Floor_<rn> with the modifier
fn shFloor rn pts kind lay = (
	local ln = shShape ("ARCH_FloorLine_" + rn) #(pts) true
	ln.renderable = false; ln.wirecolor = color 255 200 0; lay.addNode ln; hide ln
	local fl = shShape ("ARCH_Floor_" + rn) #(pts) true
	lay.addNode fl
	local m = shFloorMod kind
	if m == undefined do m = shFloorMod "floorgen"
	addModifier fl m
	if matchPattern kind pattern:"sample:*" do (local src = getNodeByName (substring kind 8 -1); if src != undefined do fl.material = src.material)
	fl
)

-- wall tile spline: loops in local XY (x along the wall, y up, holes = openings), tm = matrix3 X [0,0,1] n origin
-- with n the wall normal into the room and origin 1 mm in front of the wall face
fn shTile nm loops tm kind lay = (
	local s = shShape nm loops true
	s.transform = tm
	local m = shFloorMod kind
	if m == undefined do m = shFloorMod "floorgen"
	addModifier s m
	if matchPattern kind pattern:"sample:*" do (local src = getNodeByName (substring kind 8 -1); if src != undefined do s.material = src.material)
	lay.addNode s
	s.wirecolor = color 170 200 215
	s
)

-- ---------- frames, helpers for detailed parts ----------
-- frame on the floor: origin o, X along direction d (horizontal), Z up
fn shFrameTM o d = (local X = normalize d; local Z = [0,0,1]; local Y = cross Z X; matrix3 X Y Z o)

-- ChamferBox L (along X) x W (along Y) x H, fillet f, centred at local point c, in frame TM
fn shCB L W H f c TM = (local b = ChamferBox width:L length:W height:H Fillet:f Fillet_Segments:3 smooth:true; b.transform = (transMatrix [c.x, c.y, c.z - H/2.0]) * TM; b)

-- cylinder radius r, height h, axis a (1 = local X, 2 = local Y, 3 = local Z), base at local point p, in frame TM
fn shCyl r h a p TM = (
	local c = Cylinder radius:r height:h sides:24 heightsegs:1 smooth:true
	local M = if a == 1 then matrix3 [0,1,0] [0,0,1] [1,0,0] p else if a == 2 then matrix3 [0,0,1] [1,0,0] [0,1,0] p else matrix3 [1,0,0] [0,1,0] [0,0,1] p
	c.transform = M * TM
	c
)

-- attach an array of nodes into the first one (all converted to poly)
fn shJoin parts nm = (local o = parts[1]; convertToPoly o; for i = 2 to parts.count do polyop.attach o parts[i]; o.name = nm; o)

-- group pivot at [centre x, centre y, min z], measured from the children (a group head's own min/max can be stale)
fn shGroupPivot g = (
	local mn = [1e9,1e9,1e9]; local mx = -mn
	for c in g.children do (mn = [amin mn.x c.min.x, amin mn.y c.min.y, amin mn.z c.min.z]; mx = [amax mx.x c.max.x, amax mx.y c.max.y, amax mx.z c.max.z])
	g.pivot = [(mn.x+mx.x)/2, (mn.y+mx.y)/2, mn.z]
	#(mn, mx)
)

-- ---------- frameless shower glass with metal hardware (never a glass panel without hardware) ----------
-- local frame: X along the glass line, Y across (glass centred on y = 0, 10 mm thick), Z up; build with shFrameTM
fn shGlassPanel nm L H x0 z0 TM = (local g = shCB L 10 H 1 [x0 + L/2.0, 0, z0 + H/2.0] TM; g.name = nm; convertToPoly g; g)
-- wall clamp at height zc (glass end at x = 0)
fn shWallClamp zc TM HW = (
	append HW (shCB 6 50 50 2 [3,0,zc] TM)
	append HW (shCB 45 9 50 2 [28.5,9.5,zc] TM); append HW (shCB 45 9 50 2 [28.5,-9.5,zc] TM)
	append HW (shCyl 4 2 2 [28.5,14,zc] TM); append HW (shCyl 4 2 2 [28.5,-16,zc] TM)
)
-- stabiliser bar from the glass at xb to the wall at distance D (s > 0: wall on +Y side)
fn shWallBar xb zb s D TM HW = (
	append HW (shCB 40 9 40 2 [xb,9.5,zb] TM); append HW (shCB 40 9 40 2 [xb,-9.5,zb] TM)
	if s > 0 then (append HW (shCyl 9.5 (D-22) 2 [xb,14,zb] TM); append HW (shCyl 25 8 2 [xb,D-8,zb] TM))
	else (append HW (shCyl 9.5 (D-22) 2 [xb,-(D-8),zb] TM); append HW (shCyl 25 8 2 [xb,-D,zb] TM))
)
-- ceiling rod from the glass top ztop up to the ceiling zceil
fn shCeilRod xb ztop zceil TM HW = (
	append HW (shCB 40 30 40 2 [xb,0,ztop] TM)
	append HW (shCyl 9.5 (zceil - 8 - (ztop+20)) 3 [xb,0,ztop+20] TM)
	append HW (shCyl 25 8 3 [xb,0,zceil - 8] TM)
)
-- glass-to-glass hinge at joint xj, height zc
fn shHinge xj zc TM HW = (
	append HW (shCB 110 9 60 2 [xj,9.5,zc] TM); append HW (shCB 110 9 60 2 [xj,-9.5,zc] TM)
	for dx in #(-30,30) do (append HW (shCyl 4 2 2 [xj+dx,14,zc] TM); append HW (shCyl 4 2 2 [xj+dx,-16,zc] TM))
)
-- back-to-back pull handle (300 mm) at xh, centre height zc
fn shPullHandle xh zc TM HW = (
	append HW (shCyl 9.5 300 3 [xh,50,zc-150] TM); append HW (shCyl 9.5 300 3 [xh,-50,zc-150] TM)
	append HW (shCyl 6 100 2 [xh,-50,zc+110] TM); append HW (shCyl 6 100 2 [xh,-50,zc-110] TM)
)

-- ---------- fluted (reeded) glass, for vitrage and glass doors in metal frames ----------
-- panel w x h, thickness thick, flute pitch and depth, placed at local x0 / y tc / z0 in frame tm
fn shFluted nm w h thick pitch depth x0 tc z0 tm mat = (
	local nF = (floor (w / pitch)) as integer
	if nF < 1 do nF = 1
	local p2 = w / nF
	local s = splineShape()
	local si = addNewSpline s
	local yb = -thick/2.0
	local yf = thick/2.0
	addKnot s si #corner #line [0, yb, 0]
	addKnot s si #corner #line [w, yb, 0]
	for i = nF to 1 by -1 do (
		local xr = i * p2
		for k = 0 to 5 do (
			local x = xr - p2 * k / 6.0
			local y = yf - depth + depth * (sin (180.0 * k / 6.0))
			if not (i < nF and k == 0) do addKnot s si #corner #line [x, y, 0]
		)
	)
	close s si
	updateShape s
	addModifier s (Extrude amount:h capStart:true capEnd:true)
	convertToPoly s
	s.autoSmoothThreshold = 60
	polyop.autoSmooth s
	s.transform = (transMatrix [x0, tc, z0]) * tm
	s.name = nm; s.material = mat
	s
)

-- ---------- facade / curtain wall (vitrage) pieces ----------
-- bay frame: origin [ox,oy] on the facade line, X along the facade (ux,uy), Y = outward normal
fn shBayTM ox oy ux uy = matrix3 [ux,uy,0] [-uy,ux,0] [0,0,1] [ox,oy,0]
-- poly box between local x0..x1, y0..y1, z0..z1 with one Material ID (for attaching into one frame object)
fn shPB x0 x1 y0 y1 z0 z1 tm id = (
	local b = box width:(abs(x1-x0)) length:(abs(y1-y0)) height:(abs(z1-z0))
	b.transform = (transMatrix [(x0+x1)/2.0,(y0+y1)/2.0,(amin z0 z1)]) * tm
	convertToPoly b
	polyop.setFaceMatID b #all id
	b
)

-- ---------- fit a sample door/window to an opening (NOT YET RUN in this generic form) ----------
-- Stretches the sample's vertices in zones instead of scaling: the outer band of width `band` keeps its profile
-- (frame, casing, hinge side), only the middle is stretched. sOrg = sample opening centre at floor level, sU/sV
-- = sample width/thickness directions, sW/sD/sH = sample width, wall thickness, height; tOrg/tU/tV/tW/tD/tH = the
-- same for the target opening. Height: the top band (bandH) moves, the rest stretches.
-- The tested version (one sample door fitted to 7 openings) used the same idea with fixed numbers.
fn shZone x S T band = (
	local h = S/2.0 - band
	if h <= 0 then x * T / S
	else if x > h then x + (T - S)/2.0
	else if x < -h then x - (T - S)/2.0
	else x * (T/2.0 - band) / h
)
fn shFitToOpening src nm sOrg sU sV sW sD sH tOrg tU tV tW tD tH band bandD bandH = (
	local m = snapshotAsMesh src
	for i = 1 to m.numverts do (
		local p = getVert m i
		local d = p - sOrg
		local u = shZone (dot d sU) sW tW band
		local v = shZone (dot d sV) sD tD bandD
		local z = d.z
		if z > sH - bandH then z += (tH - sH) else if sH > bandH do z = z * (tH - bandH) / (sH - bandH)
		setVert m i (tOrg + u * tU + v * tV + [0, 0, z])
	)
	if ((cross sU sV).z * (cross tU tV).z) < 0 do meshop.flipNormals m #{1..m.numfaces}
	local o = mesh mesh:m
	o.name = nm; o.material = src.material; o.wirecolor = src.wirecolor
	convertToPoly o
	o
)

-- instance a hierarchy (e.g. curtain group) and return the new head
fn shInstanceTree nodes = (
	local nn = #()
	maxOps.cloneNodes nodes cloneType:#instance newNodes:&nn
	local hd = undefined
	for n in nn where n.parent == undefined do hd = n
	hd
)

-- ---------- small boolean cuts (downlight holes, LED slots, curtain pockets in a ceiling slab) ----------
-- ProBoolean is fine on small objects such as one room's ceiling; never on whole-house walls.
fn shCut base cutter = (ProBoolean.createBooleanObjects base cutter 2 2 0; convertToPoly base; base)

-- ---------- finish ----------
-- one grey wire colour for the whole scene (CAD layers excluded)
fn shWireGrey = (
	local k = 0
	for o in objects where not (matchPattern o.layer.name pattern:"00_CAD*" or (o.layer.getParent() != undefined and matchPattern (o.layer.getParent()).name pattern:"00_CAD*")) do (o.wirecolor = color 128 128 128; k += 1)
	k
)

-- free CoronaCam (or viewport) transform looking at horizontal angle a (degrees) from eye
fn shCamAim eye a = (local d = [cos a, sin a, 0]; local z = -d; local x = normalize (cross [0,0,1] z); local y = cross z x; matrix3 x y z eye)
