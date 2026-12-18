#!/usr/bin/env python3
"""plan_to_shell.py - build the architectural shell of an interior from plan data.

Reads a JSON plan (wall rectangles, openings, rooms, read from the CAD splines) and writes ONE MAXScript
file for the folder bridge that builds:

  ARCH_Walls                 one closed Editable Poly, welded, openings cut in, Material IDs
                             1 interior / 2 facade / 3 window reveal / 4 door reveal / 5 hidden (tops, bottoms)
                             Horizontal edges at every sill and head level run across all wall faces.
                             Chamfer modifier on top (not collapsed), box UVW.
  ARCH_Slab_Floor            200 mm slab under the whole footprint (top and bottom closed)
  ARCH_Ceiling_<Room>        separate ceiling slab per room on its own layer, bottom ID 1, rest ID 5
  ARCH_FloorLine_<Room>      closed spline along the inner wall perimeter, closing across door openings at
                             the middle of the wall thickness (hidden, non-renderable)
  ARCH_Floor_<Room>          copy of the line with FloorGenerator, a plain Extrude, or the modifier of a sample floor
  ARCH_Skirting_<Room>       80 x 12 strip on the floor surface, cut at door/floor-level window openings and at
                             wardrobes (skirting_cuts), chamfered
  ARCH_WallTile_<Room>_<NN>  for tiled rooms: one spline per wall face, 1 mm in front of the wall, full height,
                             openings cut out, FloorGenerator (or a sample's modifier)
  OPEN_Window_<Name>_Frame / _Glass   simple frame ring (optional mullions) and glass, set in the reveal

Limits: walls must be axis-aligned rectangles (rotate the plan data first for another orthogonal grid; build
diagonal or curved walls separately). Units are millimetres.

Usage:
  python3 plan_to_shell.py plan.json out.ms           # writes the bridge script and prints a report
  python3 plan_to_shell.py plan.json out.ms --check   # also verifies the wall mesh is closed and manifold

Plan JSON (see example_plan.json):
{
  "scene": "MyScene.max",                 # guard; "" = no guard
  "levels": {"floor": 0, "ceiling": 3130, "slab": 200},
  "walls": [[x0, y0, x1, y1], ...],       # wall footprints, may overlap
  "openings": [{"name": "D01", "type": "door", "rect": [x0, y0, x1, y1], "sill": 0, "head": 2100},
               {"name": "W01", "type": "window", "rect": [...], "sill": 0, "head": 2700, "mullions": 1}],
  "rooms": [{"name": "Bedroom", "pt": [x, y], "floor": "floorgen" | "extrude" | "sample:<ObjName>",
             "ceiling": 3130 | null, "skirting": true, "tiles": false, "tile_height": null,
             "tile_mod": "floorgen" | "sample:<ObjName>"}],
  "skirting_cuts": [[x0, y0, x1, y1], ...],  # plan areas where skirting is removed (wardrobes, cabinets)
  "options": {"floor_thickness": 4, "skirting_h": 80, "skirting_t": 12, "tile_offset": 1,
              "wall_chamfer": 4, "window_frame": 50, "window_depth": 70, "glass": 6}
}
Opening rects span the wall thickness (short side) and the opening width (long side).
"""
import json
import sys

import numpy as np

EPS = 1e-6


def fmt(v):
    s = ("%.3f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def p3(x, y, z):
    return "[%s,%s,%s]" % (fmt(x), fmt(y), fmt(z))


class Plan:
    def __init__(self, d):
        self.d = d
        lv = d.get("levels", {})
        self.zf = float(lv.get("floor", 0))
        self.zc = float(lv.get("ceiling", 3130))
        self.slab = float(lv.get("slab", 200))
        self.ztop = self.zc + self.slab
        self.walls = [tuple(map(float, normrect(r))) for r in d["walls"]]
        self.ops = []
        for o in d.get("openings", []):
            r = normrect(o["rect"])
            sill = float(o.get("sill", 0))
            head = float(o.get("head", 2100 if o["type"] == "door" else 2700))
            self.ops.append(dict(o, rect=r, sill=sill, head=min(head, self.ztop)))
        self.rooms = d.get("rooms", [])
        self.cuts = [normrect(r) for r in d.get("skirting_cuts", [])]
        self.opt = {"floor_thickness": 4, "skirting_h": 80, "skirting_t": 12, "tile_offset": 1,
                    "wall_chamfer": 4, "window_frame": 50, "window_depth": 70, "glass": 6}
        self.opt.update(d.get("options", {}))
        self.warn = []

    # ---------- grid ----------
    def build_grid(self):
        xs, ys = set(), set()
        for x0, y0, x1, y1 in self.walls:
            xs.update((x0, x1)); ys.update((y0, y1))
        for o in self.ops:
            x0, y0, x1, y1 = o["rect"]
            xs.update((x0, x1)); ys.update((y0, y1))
            if o["type"] == "door":  # middle of the wall thickness, where floors close
                if (x1 - x0) < (y1 - y0):
                    xs.add((x0 + x1) / 2.0)
                else:
                    ys.add((y0 + y1) / 2.0)
        for x0, y0, x1, y1 in self.cuts:
            xs.update((x0, x1)); ys.update((y0, y1))
        pad = 1000.0
        xs.update((min(xs) - pad, max(xs) + pad)); ys.update((min(ys) - pad, max(ys) + pad))
        zs = {self.zf, self.zc, self.ztop}
        for o in self.ops:
            zs.update((max(o["sill"], self.zf), o["head"]))
        self.xs = np.array(sorted(snap(xs)))
        self.ys = np.array(sorted(snap(ys)))
        self.zs = np.array(sorted(z for z in snap(zs) if self.zf - EPS <= z <= self.ztop + EPS))
        nx, ny, nz = len(self.xs) - 1, len(self.ys) - 1, len(self.zs) - 1
        self.nx, self.ny, self.nz = nx, ny, nz
        # plan columns
        self.wallcol = np.zeros((nx, ny), bool)
        for r in self.walls:
            i0, i1, j0, j1 = self.rng(r)
            self.wallcol[i0:i1, j0:j1] = True
        # opening id per cell (-1 = none)
        self.opcell = -np.ones((nx, ny, nz), int)
        zc = (self.zs[:-1] + self.zs[1:]) / 2.0
        for k, o in enumerate(self.ops):
            i0, i1, j0, j1 = self.rng(o["rect"])
            if i1 <= i0 or j1 <= j0:
                self.warn.append("opening %s has no area on the grid" % o.get("name", k))
                continue
            if not self.wallcol[i0:i1, j0:j1].any():
                self.warn.append("opening %s is not inside any wall" % o.get("name", k))
            ks = np.where((zc > o["sill"]) & (zc < o["head"]))[0]
            for kk in ks:
                self.opcell[i0:i1, j0:j1, kk] = k
        self.solid = self.wallcol[:, :, None] & (self.opcell < 0)
        # exterior columns: flood fill from the padded border over non-wall columns
        self.ext = flood(~self.wallcol, [(0, 0)])

    def rng(self, r):
        x0, y0, x1, y1 = r
        i0 = int(np.searchsorted(self.xs, x0 - EPS * 10)); i1 = int(np.searchsorted(self.xs, x1 - EPS * 10))
        j0 = int(np.searchsorted(self.ys, y0 - EPS * 10)); j1 = int(np.searchsorted(self.ys, y1 - EPS * 10))
        return i0, i1, j0, j1

    def colidx(self, x, y):
        i = int(np.searchsorted(self.xs, x) - 1); j = int(np.searchsorted(self.ys, y) - 1)
        return i, j

    # ---------- walls ----------
    def wall_mesh(self):
        V, vid = [], {}

        def v(i, j, k):
            key = (i, j, k)
            if key not in vid:
                vid[key] = len(V) + 1
                V.append((self.xs[i], self.ys[j], self.zs[k]))
            return vid[key]

        F, M = [], []
        nx, ny, nz = self.nx, self.ny, self.nz
        S = self.solid
        for i, j, k in zip(*np.nonzero(S)):
            for d in range(6):
                ax, sg = d // 2, (1 if d % 2 else -1)
                n = [i, j, k]; n[ax] += sg
                inside = 0 <= n[0] < nx and 0 <= n[1] < ny and 0 <= n[2] < nz
                if inside and S[n[0], n[1], n[2]]:
                    continue
                # material
                if not inside:
                    mid = 5
                else:
                    oc = self.opcell[n[0], n[1], n[2]]
                    if oc >= 0:
                        mid = 4 if self.ops[oc]["type"] == "door" else 3
                    elif ax == 2:
                        mid = 5
                    else:
                        mid = 2 if self.ext[n[0], n[1]] else 1
                F.append(quad(v, i, j, k, ax, sg)); M.append(mid)
        return V, F, M

    # ---------- rooms ----------
    def find_rooms(self):
        free = ~self.wallcol
        self.label = -np.ones((self.nx, self.ny), int)
        for r, room in enumerate(self.rooms):
            i, j = self.colidx(*room["pt"])
            if not (0 <= i < self.nx and 0 <= j < self.ny) or not free[i, j]:
                self.warn.append("room %s: point is not in a free area" % room["name"]); continue
            if self.label[i, j] >= 0:
                self.warn.append("room %s: same area as room %s (no wall between them)"
                                 % (room["name"], self.rooms[self.label[i, j]]["name"])); continue
            m = flood(free, [(i, j)])
            if m[0, 0]:
                self.warn.append("room %s: area is open to the outside (check walls/openings)" % room["name"])
            self.label[m & (self.label < 0)] = r
        un = free & ~self.ext & (self.label < 0)
        if un.any():
            self.warn.append("%d enclosed free cells belong to no room (add room points or ignore shafts)" % un.sum())
        # door halves (for floor lines only)
        self.doorhalf = -np.ones((self.nx, self.ny), int)
        for o in self.ops:
            if o["type"] != "door" or o["sill"] > self.zf + EPS:
                continue
            i0, i1, j0, j1 = self.rng(o["rect"])
            x0, y0, x1, y1 = o["rect"]
            alongx = (x1 - x0) < (y1 - y0)  # thickness along x
            for i in range(i0, i1):
                for j in range(j0, j1):
                    if alongx:
                        cx = (self.xs[i] + self.xs[i + 1]) / 2
                        nb = (i0 - 1, j) if cx < (x0 + x1) / 2 else (i1, j)
                    else:
                        cy = (self.ys[j] + self.ys[j + 1]) / 2
                        nb = (i, j0 - 1) if cy < (y0 + y1) / 2 else (i, j1)
                    if 0 <= nb[0] < self.nx and 0 <= nb[1] < self.ny:
                        self.doorhalf[i, j] = self.label[nb]

    def room_loops(self, r, with_doors):
        m = self.label == r
        if with_doors:
            m = m | (self.doorhalf == r)
        return trace(m, self.xs, self.ys)

    # ---------- skirting ----------
    def skirting_polylines(self, r):
        """unit boundary edges of the room (no door halves), split where skirting must not run"""
        m = self.label == r
        sh = self.opt["skirting_h"]
        lowop = np.zeros((self.nx, self.ny), bool)
        for o in self.ops:
            if o["sill"] < self.zf + sh:
                i0, i1, j0, j1 = self.rng(o["rect"])
                lowop[i0:i1, j0:j1] = True
        loops = trace(m, self.xs, self.ys, keep_unit=True)
        out = []
        for loop in loops:
            keep = []
            for a, b, nb in loop:
                mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
                cut = (nb is not None and lowop[nb]) or any(inrect(mx, my, c) for c in self.cuts)
                keep.append(not cut)
            out.extend(runs(loop, keep))
        return out

    # ---------- tiles ----------
    def tile_runs(self, r, top):
        loops = self.room_loops(r, False)
        res = []
        for loop in loops:
            n = len(loop)
            for s in range(n):
                a, b = loop[s], loop[(s + 1) % n]
                res.append(self.tile_shape(a, b, top))
        return res

    def tile_shape(self, a, b, top):
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = abs(dx) + abs(dy)
        d = (dx / L, dy / L)
        nin = (-d[1], d[0])  # room is on the left of travel
        X = (-d[0], -d[1])   # local X = up x n
        org = (b[0] + nin[0] * self.opt["tile_offset"], b[1] + nin[1] * self.opt["tile_offset"])
        bottom, topn, holes = [], [], []
        for o in self.ops:
            x0, y0, x1, y1 = o["rect"]
            if abs(d[0]) > 0.5:  # wall along x at y = a[1]
                if not (y0 - EPS <= a[1] <= y1 + EPS):
                    continue
                u0, u1 = sorted(((x0 - b[0]) * X[0], (x1 - b[0]) * X[0]))
            else:
                if not (x0 - EPS <= a[0] <= x1 + EPS):
                    continue
                u0, u1 = sorted(((y0 - b[1]) * X[1], (y1 - b[1]) * X[1]))
            u0, u1 = max(u0, 0.0), min(u1, L)
            if u1 - u0 < 1:
                continue
            s, h = max(o["sill"] - self.zf, 0.0), min(o["head"] - self.zf, top)
            if h <= s:
                continue
            if s <= EPS and h >= top - EPS:
                bottom.append((u0, u1, top))  # full-height cut: handled as bottom notch to the top
            elif s <= EPS:
                bottom.append((u0, u1, h))
            elif h >= top - EPS:
                topn.append((u0, u1, s))
            else:
                holes.append([(u0, s), (u0, h), (u1, h), (u1, s)])  # CW inside CCW outer
        bottom.sort(); topn.sort(reverse=True)
        pts = [(0.0, 0.0)]
        for u0, u1, h in bottom:
            pts += [(u0, 0.0), (u0, h), (u1, h), (u1, 0.0)]
        pts += [(L, 0.0), (L, top)]
        for u0, u1, s in topn:
            pts += [(u1, top), (u1, s), (u0, s), (u0, top)]
        pts += [(0.0, top)]
        outer = dedupe(pts)
        tm = "(matrix3 [%s,%s,0] [0,0,1] [%s,%s,0] [%s,%s,%s])" % (
            fmt(X[0]), fmt(X[1]), fmt(nin[0]), fmt(nin[1]), fmt(org[0]), fmt(org[1]), fmt(self.zf))
        return [outer] + holes, tm


# ---------- helpers ----------
def normrect(r):
    x0, y0, x1, y1 = map(float, r)
    return (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))


def snap(vals, q=0.01):
    return {round(v / q) * q for v in vals}


def inrect(x, y, r):
    return r[0] - EPS <= x <= r[2] + EPS and r[1] - EPS <= y <= r[3] + EPS


def flood(free, seeds):
    nx, ny = free.shape
    m = np.zeros_like(free)
    st = [s for s in seeds if free[s]]
    for s in st:
        m[s] = True
    while st:
        i, j = st.pop()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < nx and 0 <= b < ny and free[a, b] and not m[a, b]:
                m[a, b] = True; st.append((a, b))
    return m


def quad(v, i, j, k, ax, sg):
    """outward-facing quad (counter-clockwise seen from outside) of cell (i,j,k) on side (ax, sg)"""
    if ax == 0:
        a = i + (1 if sg > 0 else 0)
        q = [v(a, j, k), v(a, j + 1, k), v(a, j + 1, k + 1), v(a, j, k + 1)]
    elif ax == 1:
        b = j + (1 if sg > 0 else 0)
        q = [v(i, b, k), v(i, b, k + 1), v(i + 1, b, k + 1), v(i + 1, b, k)]
    else:
        c = k + (1 if sg > 0 else 0)
        q = [v(i, j, c), v(i + 1, j, c), v(i + 1, j + 1, c), v(i, j + 1, c)]
    return q if sg > 0 else q[::-1]


def trace(m, xs, ys, keep_unit=False):
    """boundary loops of a cell set; region on the left (outer loops CCW, holes CW).
    keep_unit: return lists of (a, b, neighbour_cell) unit edges instead of simplified points"""
    nx, ny = m.shape
    edges = {}
    for i, j in zip(*np.nonzero(m)):
        def out(a, b):
            return not (0 <= a < nx and 0 <= b < ny and m[a, b])
        sides = (((i, j), (i + 1, j), (i, j - 1)), ((i + 1, j), (i + 1, j + 1), (i + 1, j)),
                 ((i + 1, j + 1), (i, j + 1), (i, j + 1)), ((i, j + 1), (i, j), (i - 1, j)))
        for s, e, nb in sides:
            if out(*nb):
                nbc = nb if (0 <= nb[0] < nx and 0 <= nb[1] < ny) else None
                edges.setdefault(s, []).append((e, nbc))
    loops = []
    while edges:
        start = next(iter(edges))
        cur, loop, prevdir = start, [], None
        while True:
            lst = edges.get(cur)
            if not lst:
                break
            if len(lst) > 1 and prevdir is not None:  # pinch: turn left first
                lst.sort(key=lambda en: leftness(prevdir, (en[0][0] - cur[0], en[0][1] - cur[1])))
            e, nb = lst.pop(0)
            if not lst:
                del edges[cur]
            loop.append((cur, e, nb))
            prevdir = (e[0] - cur[0], e[1] - cur[1])
            cur = e
            if cur == start and start not in edges:
                break
        if keep_unit:
            loops.append([((xs[a[0]], ys[a[1]]), (xs[b[0]], ys[b[1]]), nb) for a, b, nb in loop])
        else:
            pts = [(xs[a[0]], ys[a[1]]) for a, b, nb in loop]
            loops.append(simplify(pts, closed=True))
    return loops


def leftness(d0, d1):
    c = d0[0] * d1[1] - d0[1] * d1[0]
    return -np.sign(c)


def simplify(pts, closed):
    pts = dedupe(pts)
    changed = True
    while changed and len(pts) > 2:
        changed = False
        n = len(pts)
        rng = range(n) if closed else range(1, n - 1)
        for idx in rng:
            a, b, c = pts[idx - 1], pts[idx], pts[(idx + 1) % n]
            if abs((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])) < 1e-6:
                del pts[idx]; changed = True; break
    return pts


def dedupe(pts):
    out = []
    for p in pts:
        if not out or abs(p[0] - out[-1][0]) > EPS or abs(p[1] - out[-1][1]) > EPS:
            out.append(p)
    if len(out) > 1 and abs(out[0][0] - out[-1][0]) < EPS and abs(out[0][1] - out[-1][1]) < EPS:
        out.pop()
    return out


def runs(loop, keep):
    """split a closed loop of unit edges into kept polylines (or one closed loop if all kept)"""
    n = len(loop)
    if all(keep):
        return [("closed", simplify([a for a, b, nb in loop], closed=True))]
    if not any(keep):
        return []
    s = next(i for i in range(n) if not keep[i])
    res, cur = [], None
    for t in range(1, n + 1):
        i = (s + t) % n
        if keep[i]:
            if cur is None:
                cur = [loop[i][0]]
            cur.append(loop[i][1])
        elif cur is not None:
            res.append(("open", simplify(cur, closed=False))); cur = None
    if cur is not None:
        res.append(("open", simplify(cur, closed=False)))
    return res


def strip_outline(kind, pts, t):
    """skirting strip of thickness t on the room side (left) of a polyline/loop"""
    n = len(pts)

    def nrm(a, b):
        L = ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5
        return (-(b[1] - a[1]) / L, (b[0] - a[0]) / L)

    off = []
    for i in range(n):
        if kind == "open" and i == 0:
            nn = nrm(pts[0], pts[1]); off.append((pts[0][0] + nn[0] * t, pts[0][1] + nn[1] * t)); continue
        if kind == "open" and i == n - 1:
            nn = nrm(pts[-2], pts[-1]); off.append((pts[-1][0] + nn[0] * t, pts[-1][1] + nn[1] * t)); continue
        n1 = nrm(pts[i - 1], pts[i]); n2 = nrm(pts[i], pts[(i + 1) % n])
        off.append((pts[i][0] + (n1[0] + n2[0]) * t, pts[i][1] + (n1[1] + n2[1]) * t))
    if kind == "closed":
        return [pts, off[::-1]]
    return [pts + off[::-1]]


def ms_loops(loops, z):
    return "#(" + ",".join("#(" + ",".join(p3(x, y, z) for x, y in lp) + ")" for lp in loops) + ")"


def ms_loops2d(loops):
    return "#(" + ",".join("#(" + ",".join(p3(u, w, 0) for u, w in lp) + ")" for lp in loops) + ")"


# ---------- MAXScript ----------
HEAD = r'''-- generated by plan_to_shell.py  (GAVASHELI 3ds Max Bridge)
(
%(guard)s
fn getL nm par = (local Ly = LayerManager.getLayerFromName nm; if Ly == undefined do Ly = LayerManager.newLayerFromName nm; if par != undefined do Ly.setParent (LayerManager.getLayerFromName par); Ly)
fn mkPoly nm VV FF MM = (local wb = box length:10 width:10 height:10; convertToPoly wb; polyop.deleteFaces wb #{1..(polyop.getNumFaces wb)} delIsoVerts:true; for v in VV do polyop.createVert wb v; local fails = 0; for i = 1 to FF.count do (local fi = polyop.createPolygon wb FF[i]; if fi == undefined then fails += 1 else polyop.setFaceMatID wb fi MM[i]); polyop.setFaceSmoothGroup wb #all 0; wb.name = nm; if fails > 0 do format "FAILPOLY|%%|%%\n" nm fails to:ClaudeOut; wb)
fn chk o = (local iso = 0; for v = 1 to polyop.getNumVerts o do if (polyop.getFacesUsingVert o v).numberSet == 0 do iso += 1; format "OBJ|%%|v:%%|f:%%|open:%%|iso:%%|bb:%% %%\n" o.name (polyop.getNumVerts o) (polyop.getNumFaces o) ((polyop.getOpenEdges o).numberSet) iso o.min o.max to:ClaudeOut)
fn addCh o amt = (local ch = Chamfer(); ch.amount = amt; ch.segments = 3; ch.miteringType = 1; ch.miterEndBias = 0.5; ch.amountType = 0; ch.setmaterial = false; ch.smooth = true; ch.SmoothType = 1; ch.smoothtoadjacent = true; ch.smooththreshold = 30.0; try (ch.useminangle = true; ch.minangle = 20.0) catch(); addModifier o ch)
fn addUV o sz = (local u = Uvwmap(); u.maptype = 4; u.length = sz; u.width = sz; u.height = sz; addModifier o u)
fn mkShape nm loops = (local s = splineShape pos:[0,0,0]; for l in loops do (local si = addNewSpline s; for p in l do addKnot s si #corner #line p; close s si); updateShape s; s.name = nm; s)
fn killName nm = (local o = getNodeByName nm; if o != undefined do delete o)
fn findMtl nm = (local m = undefined; for x in sceneMaterials where x.name == nm do m = x; m)
fn floorMod kind = (
  if matchPattern kind pattern:"sample:*" then (local src = getNodeByName (substring kind 8 -1); if src == undefined then (format "WARN|sample %% missing, FloorGenerator used\n" kind to:ClaudeOut; undefined) else copy src.modifiers[1])
  else if kind == "extrude" then (Extrude amount:%(ft)s capStart:true capEnd:true)
  else (local fg = FloorGenerator(); try (fg.length = 600; fg.width = 600; fg.Length_R = 600; fg.Width_R = 600; fg.DoExtrude = true; fg.Extrude = 2; fg.DoBevel = true; fg.Bevel = 2; fg.Outline = 0; fg.MinRowOffset = 0; fg.MaxRowOffset = 0) catch(); fg)
)
fn floorMtl kind = (if matchPattern kind pattern:"sample:*" then (local src = getNodeByName (substring kind 8 -1); if src != undefined then src.material else undefined) else undefined)
for nm in #("01_ARCH_Walls_Floors_Ceilings","02_ARCH_Doors_Windows","03_FURN_Main","04_DECOR_Props","05_LGT_Lights","06_CAM_Cameras") do getL nm undefined
local LA = getL "01_ARCH_Walls_Floors_Ceilings" undefined
local LC = getL "01_ARCH_Ceilings" undefined
local LO = getL "02_ARCH_Doors_Windows" undefined
'''

TAIL = r'''
try (
  for o in objects where (matchPattern o.name pattern:"ARCH_*" or matchPattern o.name pattern:"OPEN_*") do o.wirecolor = color 128 128 128
  format "WIRE ok\n" to:ClaudeOut
) catch (format "WIRE ERR %%\n" (getCurrentException()) to:ClaudeOut)
"SHELL_DONE"
)
'''


def section(tag, body):
    return ('try (\nundo "Claude Scene Build" on (\n%s\n)\nformat "%s ok\\n" to:ClaudeOut\n) catch '
            '(format "%s ERR %%\\n" (getCurrentException()) to:ClaudeOut)\n' % (body, tag, tag))


def generate(P):
    P.build_grid()
    V, F, M = P.wall_mesh()
    P.find_rooms()
    o = P.opt
    out = [HEAD % {"guard": ('if maxFileName != "%s" do throw ("WRONG FILE: " + maxFileName)' % P.d["scene"])
                    if P.d.get("scene") else "-- no scene guard", "ft": fmt(o["floor_thickness"])}]
    # walls
    vv = "#(" + ",".join(p3(*v) for v in V) + ")"
    ff = "#(" + ",".join("#(" + ",".join(map(str, f)) + ")" for f in F) + ")"
    mm = "#(" + ",".join(map(str, M)) + ")"
    out.append(section("WALLS", 'killName "ARCH_Walls"\nlocal W = mkPoly "ARCH_Walls" %s %s %s\n'
                       'W.wirecolor = color 128 128 128; LA.addNode W; chk W; addCh W %s; addUV W 2500'
                       % (vv, ff, mm, fmt(o["wall_chamfer"]))))
    # slab under the footprint (everything that is not exterior)
    foot = ~P.ext
    sl = trace(foot, P.xs, P.ys)
    out.append(section("SLAB", 'killName "ARCH_Slab_Floor"\nlocal s = mkShape "ARCH_Slab_Floor" %s\n'
                       'addModifier s (Extrude amount:%s capStart:true capEnd:true); convertToPoly s\n'
                       'for f = 1 to polyop.getNumFaces s do polyop.setFaceMatID s f (if (polyop.getFaceNormal s f).z > 0.5 then 1 else 5)\n'
                       'LA.addNode s; chk s' % (ms_loops(sl, P.zf - P.slab), fmt(P.slab))))
    rep = []
    for r, room in enumerate(P.rooms):
        if not (P.label == r).any():
            continue
        rn = room["name"]
        body = []
        # floor
        fl = P.room_loops(r, True)
        kind = room.get("floor", "floorgen")
        body.append('killName "ARCH_FloorLine_%s"; killName "ARCH_Floor_%s"\n'
                    'local ln = mkShape "ARCH_FloorLine_%s" %s; ln.renderable = false; ln.wirecolor = color 255 200 0; LA.addNode ln; hide ln\n'
                    'local fo = mkShape "ARCH_Floor_%s" %s; LA.addNode fo\n'
                    'local fm = floorMod "%s"; if fm == undefined do fm = floorMod "floorgen"; addModifier fo fm\n'
                    'local fmt0 = floorMtl "%s"; if fmt0 != undefined do fo.material = fmt0\n'
                    'format "FLOOR|%%|bb:%% %%\\n" fo.name fo.min fo.max to:ClaudeOut'
                    % (rn, rn, rn, ms_loops(fl, P.zf), rn, ms_loops(fl, P.zf), kind, kind))
        # ceiling
        zc = room.get("ceiling", P.zc)
        if zc is not None:
            cl = P.room_loops(r, False)
            body.append('killName "ARCH_Ceiling_%s"\nlocal ce = mkShape "ARCH_Ceiling_%s" %s\n'
                        'addModifier ce (Extrude amount:%s capStart:true capEnd:true); convertToPoly ce\n'
                        'for f = 1 to polyop.getNumFaces ce do polyop.setFaceMatID ce f (if (polyop.getFaceNormal ce f).z < -0.5 then 1 else 5)\n'
                        'polyop.setFaceSmoothGroup ce #all 0; ce.wirecolor = color 230 230 220; LC.addNode ce; chk ce; addCh ce %s; addUV ce 2500'
                        % (rn, rn, ms_loops(cl, float(zc)), fmt(P.ztop - float(zc)), fmt(o["wall_chamfer"])))
        # skirting
        if room.get("skirting", not room.get("tiles", False)):
            pls = P.skirting_polylines(r)
            if pls:
                loops = []
                for kind2, pts in pls:
                    loops += strip_outline(kind2, pts, o["skirting_t"])
                body.append('killName "ARCH_Skirting_%s"\nlocal sk = mkShape "ARCH_Skirting_%s" %s\n'
                            'addModifier sk (Extrude amount:%s capStart:true capEnd:true); convertToPoly sk\n'
                            'polyop.setFaceSmoothGroup sk #all 0; sk.wirecolor = color 240 240 230; LA.addNode sk; addCh sk 2'
                            % (rn, rn, ms_loops(loops, P.zf + o["floor_thickness"]), fmt(o["skirting_h"])))
        # wall tiles
        ntiles = 0
        if room.get("tiles", False):
            top = room.get("tile_height") or ((zc if zc is not None else P.zc) - P.zf)
            tmod = room.get("tile_mod", "floorgen")
            body.append('for o in (for o in objects where matchPattern o.name pattern:"ARCH_WallTile_%s_*" collect o) do delete o' % rn)
            for t, (loops2d, tm) in enumerate(P.tile_runs(r, float(top))):
                body.append('(local s = splineShape pos:[0,0,0]; for l in %s do (local si = addNewSpline s; for p in l do addKnot s si #corner #line p; close s si); updateShape s\n'
                            ' s.name = "ARCH_WallTile_%s_%02d"; s.transform = %s; LA.addNode s; s.wirecolor = color 170 200 215\n'
                            ' local tmd = floorMod "%s"; if tmd == undefined do tmd = floorMod "floorgen"; addModifier s tmd\n'
                            ' local tmt = floorMtl "%s"; if tmt != undefined do s.material = tmt\n'
                            ' format "TILE|%%|bb:%% %%\\n" s.name s.min s.max to:ClaudeOut)'
                            % (ms_loops2d(loops2d), rn, t + 1, tm, tmod, tmod))
                ntiles += 1
        out.append(section("ROOM_" + rn, "\n".join(body)))
        area = float(((P.xs[1:] - P.xs[:-1])[:, None] * (P.ys[1:] - P.ys[:-1])[None, :] * (P.label == r)).sum()) / 1e6
        rep.append("room %-20s %7.2f m2  tiles:%d" % (rn, area, ntiles))
    # windows
    wbody = []
    f, dep, gl = o["window_frame"], o["window_depth"], o["glass"]
    for k, op in enumerate(P.ops):
        if op["type"] != "window":
            continue
        x0, y0, x1, y1 = op["rect"]
        thick_x = (x1 - x0) < (y1 - y0)
        W = (y1 - y0) if thick_x else (x1 - x0)
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        X = (0, 1) if thick_x else (1, 0)
        Z = (X[1] * 1 - 0, 0 - X[0] * 1)  # X cross up
        s, h = op["sill"], op["head"]
        nm = op.get("name", "W%02d" % (k + 1))
        nmul = int(op.get("mullions", 0))
        pane = (W - 2 * f - nmul * f) / (nmul + 1)
        holes = []
        u = -W / 2 + f
        for p in range(nmul + 1):
            holes.append([(u, s + f), (u, h - f), (u + pane, h - f), (u + pane, s + f)])
            u += pane + f
        frame = [[(-W / 2, s), (W / 2, s), (W / 2, h), (-W / 2, h)]] + holes
        glass = [[(-W / 2 + f - 6, s + f - 6), (W / 2 - f + 6, s + f - 6), (W / 2 - f + 6, h - f + 6), (-W / 2 + f - 6, h - f + 6)]]
        tmF = "(matrix3 [%s,%s,0] [0,0,1] [%s,%s,0] [%s,%s,0])" % (
            fmt(X[0]), fmt(X[1]), fmt(Z[0]), fmt(Z[1]), fmt(cx - Z[0] * dep / 2), fmt(cy - Z[1] * dep / 2))
        tmG = "(matrix3 [%s,%s,0] [0,0,1] [%s,%s,0] [%s,%s,0])" % (
            fmt(X[0]), fmt(X[1]), fmt(Z[0]), fmt(Z[1]), fmt(cx - Z[0] * gl / 2), fmt(cy - Z[1] * gl / 2))
        wbody.append('(killName "OPEN_Window_%s_Frame"; killName "OPEN_Window_%s_Glass"\n'
                     ' local fr = mkShape "OPEN_Window_%s_Frame" %s; fr.transform = %s; addModifier fr (Extrude amount:%s capStart:true capEnd:true); convertToPoly fr; polyop.setFaceSmoothGroup fr #all 0; fr.material = mFr; LO.addNode fr; addCh fr 2\n'
                     ' local g = mkShape "OPEN_Window_%s_Glass" %s; g.transform = %s; addModifier g (Extrude amount:%s capStart:true capEnd:true); convertToPoly g; g.material = mGl; LO.addNode g\n'
                     ' format "WIN|%%|bb:%% %%\\n" fr.name fr.min fr.max to:ClaudeOut)'
                     % (nm, nm, nm, ms_loops2d(frame), tmF, fmt(dep), nm, ms_loops2d(glass), tmG, fmt(gl)))
    if wbody:
        out.append(section("WINDOWS",
                           'local mFr = findMtl "MTL_Window_Frame"; if mFr == undefined do (mFr = CoronaPhysicalMtl name:"MTL_Window_Frame"; mFr.baseColor = color 45 45 47; mFr.baseRoughness = 0.35)\n'
                           'local mGl = findMtl "MTL_Glass_Clear"; if mGl == undefined do (mGl = CoronaPhysicalMtl name:"MTL_Glass_Clear"; mGl.baseColor = white; mGl.refractionAmount = 1.0; mGl.baseIor = 1.52; mGl.baseRoughness = 0.0; mGl.useThinMode = true)\n'
                           + "\n".join(wbody)))
    out.append(TAIL)
    rep.insert(0, "walls: %d verts, %d faces (ids: %s)" % (len(V), len(F), {i: M.count(i) for i in sorted(set(M))}))
    rep.append("doors (openings only, fit leaves with fitToOpening): " +
               ", ".join(op.get("name", "?") for op in P.ops if op["type"] == "door"))
    return "\n".join(out), rep, (V, F)


def check_mesh(V, F):
    from collections import Counter
    e = Counter()
    for f in F:
        for a, b in zip(f, f[1:] + f[:1]):
            e[(a, b)] += 1
    bad_open = sum(1 for (a, b) in e if (b, a) not in e)
    bad_dup = sum(1 for k, c in e.items() if c > 1)
    used = {v for f in F for v in f}
    return {"open_edges": bad_open, "duplicate_directed_edges": bad_dup, "isolated_verts": len(V) - len(used)}


def main():
    if len(sys.argv) < 3:
        print(__doc__); sys.exit(1)
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    P = Plan(d)
    ms, rep, (V, F) = generate(P)
    open(sys.argv[2], "w", encoding="utf-8").write(ms)
    for line in rep:
        print(line)
    for w in P.warn:
        print("WARN:", w)
    if "--check" in sys.argv:
        print("mesh check:", check_mesh(V, F))
    print("written:", sys.argv[2], "(%d KB)" % (len(ms) // 1024))


if __name__ == "__main__":
    main()
