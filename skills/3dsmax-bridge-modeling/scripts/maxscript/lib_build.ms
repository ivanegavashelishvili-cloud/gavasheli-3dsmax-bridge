-- lib_build.ms : helper functions for building archviz geometry through the bridge.
-- Usage inside a bridge script:   fileIn @"<toolkit>\skills\3dsmax-bridge-modeling\scripts\maxscript\lib_build.ms"
-- or paste the functions you need at the top of the script.
-- All dimensions in millimetres. World axes: X/Y plan, Z up.
-- Tested on 3ds Max 2022.1 + Corona 14.

-- layer by name, created if missing
fn cbGetLayer nm = (
	local l = LayerManager.getLayerFromName nm
	if l == undefined do l = LayerManager.newLayerFromName nm
	l
)

-- first scene material with this name (top-level only)
fn cbFindMat nm = (
	local r = undefined
	for m in sceneMaterials where m.name == nm do (r = m; exit)
	r
)

-- sub-material of a Multimaterial by material ID
fn cbSubMatById mm id = (
	local r = undefined
	if classOf mm == MultiMaterial do
		for i = 1 to mm.materialIDList.count where mm.materialIDList[i] == id do r = mm.materialList[i]
	r
)

-- axis-aligned box from two corners p0 (min) and p1 (max)
fn cbBox nm p0 p1 lay mat = (
	local b = Box length:(p1.y-p0.y) width:(p1.x-p0.x) height:(p1.z-p0.z)
	b.pos = [(p0.x+p1.x)/2.0, (p0.y+p1.y)/2.0, p0.z]
	b.name = nm
	if lay != undefined do lay.addNode b
	if mat != undefined do b.material = mat
	b
)

-- attach a list of objects into the first one (converts all to Editable Poly)
fn cbAttachAll arr nm = (
	local b = arr[1]
	convertToPoly b
	for i = 2 to arr.count do (convertToPoly arr[i]; polyop.attach b arr[i])
	b.name = nm
	b
)

-- rectangle spline centred at cx,cy on plane z
fn cbRectShape w h cx cy z = (
	local r = Rectangle length:h width:w pos:[cx, cy, z]
	convertToSplineShape r
	r
)

-- rectangular ring (outer w*h, inner wi*hi), optional inner corner radius
fn cbRingShape w h wi hi cx cy z innerRadius:0 = (
	local a = cbRectShape w h cx cy z
	local b = Rectangle length:hi width:wi cornerRadius:innerRadius pos:[cx, cy, z]
	convertToSplineShape b
	addAndWeld a b -1.0
	a
)

-- Bevel a shape: level 1 height/outline, optional level 2
fn cbBevel s h1 o1 h2 o2 = (
	local b = Bevel()
	b.Level_1_Height = h1; b.Level_1_Outline = o1
	if h2 > 0 do (b.Use_Level_2 = true; b.Level_2_Height = h2; b.Level_2_Outline = o2)
	addModifier s b
	convertToPoly s
	s
)

-- slab with a rounded rectangular hole (counter with sink cut-out)
-- x0..x1, y0..y1 slab; hx0..hx1, hy0..hy1 hole; z0..z1 thickness; r = hole corner radius
fn cbSlabWithHole nm x0 x1 y0 y1 hx0 hx1 hy0 hy1 z0 z1 r lay mat = (
	local a = Rectangle width:(x1-x0) length:(y1-y0) pos:[(x0+x1)/2.0, (y0+y1)/2.0, z0]
	local b = Rectangle width:(hx1-hx0) length:(hy1-hy0) cornerRadius:r pos:[(hx0+hx1)/2.0, (hy0+hy1)/2.0, z0]
	convertToSplineShape a; convertToSplineShape b
	addAndWeld a b -1.0
	addModifier a (Extrude amount:(z1-z0) capStart:true capEnd:true segs:1)
	convertToPoly a
	a.name = nm
	if lay != undefined do lay.addNode a
	if mat != undefined do a.material = mat
	a
)

-- integrated basin: open-top rounded box, normals facing in, top edge at zTop.
-- Make it 0.5-1 mm smaller than the hole to avoid z-fighting with the slab.
fn cbBasin nm cx cy w l depth zTop fillet lay mat = (
	local cb = ChamferBox width:w length:l height:(depth+fillet) fillet:fillet fillet_segments:4
	cb.pos = [cx, cy, zTop-depth]
	convertToPoly cb
	local del = #{}
	for fi = 1 to polyop.getNumFaces cb do
		if (polyop.getFaceCenter cb fi).z > zTop - 0.5 do del[fi] = true
	polyop.deleteFaces cb del delIsoVerts:true
	polyop.flipNormals cb #all
	cb.name = nm
	if lay != undefined do lay.addNode cb
	if mat != undefined do cb.material = mat
	cb
)

-- mushroom knob on a front face, pointing +X from point p
fn cbKnobX p lay = (
	local st = Cylinder radius:5 height:16 sides:16 heightsegs:1
	st.dir = [1,0,0]; st.pos = p
	local hd = Sphere radius:13 segs:24
	hd.pos = p + [21,0,0]; hd.scale = [0.6,1,1]
	if lay != undefined do (lay.addNode st; lay.addNode hd)
	cbAttachAll #(st, hd) "tmp_knob"
)

-- procedural pleated curtain panel (vertical, in the YZ plane at x = xc)
-- folds = number of sine waves across the width; amplitude grows towards the hem
fn cbDrapePanel nm y0 y1 xc zTop zBot folds lay mat ampTop:16.0 ampBot:30.0 thick:1.5 = (
	local cv = #(); local cf = #(); local ny = 72; local nz = 16
	for zi = 0 to nz-1 do (
		local t = zi/(nz-1.0)
		local zz = zTop - (zTop-zBot)*t
		local amp = ampTop + (ampBot-ampTop)*t
		for yi = 0 to ny-1 do (
			local u = yi/(ny-1.0)
			append cv [xc + amp * sin (u*360.0*folds), y0 + (y1-y0)*u, zz]
		)
	)
	for zi = 0 to nz-2 do for yi = 1 to ny-1 do (
		local a1 = zi*ny + yi; local a2 = a1 + 1; local b1 = a1 + ny; local b2 = b1 + 1
		append cf [a1, b1, b2]; append cf [a1, b2, a2]
	)
	local m = mesh vertices:cv faces:cf
	m.name = nm
	if lay != undefined do lay.addNode m
	if mat != undefined do m.material = mat
	meshop.autoSmooth m #all 60
	addModifier m (Shell outerAmount:thick innerAmount:0)
	m
)

-- scale a set of nodes about a world pivot (skips children whose parent is in the set)
fn cbScaleAbout nodes piv sc = (
	for o in nodes where (o.parent == undefined or findItem nodes o.parent == 0) do
		o.transform = o.transform * (transMatrix -piv) * (scaleMatrix sc) * (transMatrix piv)
)

-- union bounding box of nodes -> #(min, max)
fn cbBounds nodes = (
	local mn = [1e9,1e9,1e9]; local mx = [-1e9,-1e9,-1e9]
	for o in nodes do (
		mn = [amin mn.x o.min.x, amin mn.y o.min.y, amin mn.z o.min.z]
		mx = [amax mx.x o.max.x, amax mx.y o.max.y, amax mx.z o.max.z]
	)
	#(mn, mx)
)

-- first hit of a ray on an object, or undefined
fn cbHit obj origin dir = (
	local h = intersectRay obj (ray origin dir)
	if h == undefined then undefined else h.pos
)

-- move base-object vertices of a poly (safe under modifiers), selected by a WORLD-space test box.
-- Base-object coordinates are object space; this converts them with node.objectTransform, so it also works
-- for nodes that are moved or rotated. Modifiers above the base are not taken into account for the test.
-- Returns the number of vertices moved. Example: cbMoveBaseVerts walls [x0,y0,z0] [x1,y1,z1] [0,0,-762]
fn cbMoveBaseVerts node bmin bmax offset = (
	local b = node.baseobject
	local tm = node.objectTransform
	local itm = inverse tm
	local n = 0
	for i = 1 to polyop.getNumVerts b do (
		local pw = (polyop.getVert b i) * tm
		if pw.x > bmin.x and pw.x < bmax.x and pw.y > bmin.y and pw.y < bmax.y and pw.z > bmin.z and pw.z < bmax.z do (
			polyop.setVert b #{i} ((pw + offset) * itm)
			n += 1
		)
	)
	update node
	n
)
