#!/usr/bin/env python3
"""Generate a MAXScript that builds two light fixtures as editable meshes:

  * a leaded-glass lantern shaped as a truncated icosahedron (12 pentagons + 20 hexagons), with lead came,
    socket, bulb, three chains of torus links and a ceiling canopy;
  * a curved-arm wall sconce with a glass storm shade (back plate, S-shaped tapered arm, cup, shade,
    candle sleeve, bulb), sized to a small real product: projection ~170 mm, height ~300 mm, width ~88 mm.

Usage:
  python3 lantern_sconce_gen.py out.ms --lantern 31446,17275,1900 --ceiling 2743 --diameter 450 \
      --sconce 28303.1,17620,1638 --sconce-rot 0 --prefix LGT_Bath

The sconce is built facing +X (out of a wall whose face is at the given X); --sconce-rot rotates it about Z
(degrees) for walls facing other directions. Units: millimetres. Needs numpy.
Run the .ms through the bridge. It deletes earlier objects with the same prefix + _Lantern / _Sconce first.
"""
import argparse
ap=argparse.ArgumentParser()
ap.add_argument('out')
ap.add_argument('--lantern',default='0,0,1900')
ap.add_argument('--ceiling',type=float,default=2700.0)
ap.add_argument('--diameter',type=float,default=450.0)
ap.add_argument('--sconce',default=None,help='x,y,z of the back-plate centre on the wall face; omit to skip')
ap.add_argument('--sconce-rot',type=float,default=0.0)
ap.add_argument('--prefix',default='LGT_Bath')
A=ap.parse_args()
LAN=[float(v) for v in A.lantern.split(',')]
import numpy as np, itertools, math
phi=(1+5**0.5)/2
base=[(0,1,3*phi),(1,2+phi,2*phi),(phi,2,2*phi+1)]
pts=set()
def cyc(v): return [v,(v[1],v[2],v[0]),(v[2],v[0],v[1])]
for b in base:
    for c in cyc(b):
        for s in itertools.product([1,-1],repeat=3):
            p=tuple(round(c[i]*s[i],9) for i in range(3)); pts.add(p)
P=np.array(sorted(pts)); assert len(P)==60, len(P)
# rotate so pentagon centre (0,1,phi) -> +z
a=np.array([0,1,phi]); a/=np.linalg.norm(a); z=np.array([0,0,1.])
v=np.cross(a,z); s=np.linalg.norm(v); c=a@z
vx=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]])
R=np.eye(3)+vx+vx@vx*((1-c)/s**2)
P=P@R.T
Rc=np.linalg.norm(P[0]); D=A.diameter; sc=(D/2)/Rc; P*=sc
# faces: find planes by hull via brute force grouping
from itertools import combinations
edge=2*sc
E=[(i,j) for i in range(60) for j in range(i+1,60) if abs(np.linalg.norm(P[i]-P[j])-edge)<1e-3]
assert len(E)==90,len(E)
adj={i:set() for i in range(60)}
for i,j in E: adj[i].add(j); adj[j].add(i)
# faces: cycles found via plane test
faces=set()
for i in range(60):
    for j in adj[i]:
        # walk face to the "left": choose next vertex k from adj[j] minimizing turning with outward normal
        cyc_=[i,j]
        while True:
            a_,b_=cyc_[-2],cyc_[-1]
            n_out=P[b_]/np.linalg.norm(P[b_])
            best=None;bang=None
            for k in adj[b_]:
                if k==a_: continue
                d1=P[b_]-P[a_]; d2=P[k]-P[b_]
                ang=math.atan2(np.dot(np.cross(d1,d2),n_out), np.dot(d1,d2))
                if bang is None or ang>bang: bang=ang;best=k
            if best==cyc_[0]: break
            cyc_.append(best)
            if len(cyc_)>7: break
        if len(cyc_) in (5,6):
            m=min(range(len(cyc_)),key=lambda t:cyc_[t]); f=tuple(cyc_[m:]+cyc_[:m]); faces.add(f)
faces=list(faces)
print('faces',len(faces), sum(1 for f in faces if len(f)==5), sum(1 for f in faces if len(f)==6))
cen=np.array([P[list(f)].mean(0) for f in faces])
top=[k for k,f in enumerate(faces) if len(f)==5 and cen[k][2]>0.9*np.linalg.norm(cen[k])]
print('top',top)
ms=[]
def arr(vs): return "#("+",".join("[%.2f,%.2f,%.2f]"%tuple(x) for x in vs)+")"
def farr(fs): return "#("+",".join("[%d,%d,%d]"%tuple(f) for f in fs)+")"
# glass panes: inset polygons (leading width 7mm -> inset 3)
gv=[];gf=[]
for k,f in enumerate(faces):
    if k in top: continue
    pts_=P[list(f)]; cc=pts_.mean(0)
    ins=[cc+(p-cc)*(1-4.0/np.linalg.norm(p-cc)) for p in pts_]
    nrm=cc/np.linalg.norm(cc)
    # ensure outward winding
    o=len(gv)
    gv+=ins; gv.append(cc)
    ci=o+len(ins)
    n=len(ins)
    for t in range(n):
        a_,b_=o+t,o+(t+1)%n
        tri=[ci,a_,b_]
        if np.dot(np.cross(gv[a_]-gv[ci],gv[b_]-gv[ci]),nrm)<0: tri=[ci,b_,a_]
        gf.append([x+1 for x in tri])
# leads: square prisms along edges, width 6 depth 6
lv=[];lf=[]
w=3.2
for i,j in E:
    p0,p1=P[i],P[j]; d=p1-p0; d/=np.linalg.norm(d)
    mid=(p0+p1)/2; nr=mid/np.linalg.norm(mid)
    b=np.cross(d,nr); b/=np.linalg.norm(b)
    q0=p0-d*1.5; q1=p1+d*1.5
    corners=[nr*w+b*w, nr*w-b*w, -nr*w-b*w, -nr*w+b*w]
    o=len(lv)
    for q in (q0,q1):
        for cn in corners: lv.append(q+cn)
    for t in range(4):
        a_,b_=t,(t+1)%4
        lf+= [[o+a_+1,o+b_+1,o+4+b_+1],[o+a_+1,o+4+b_+1,o+4+a_+1]]
    lf+=[[o+1,o+3,o+2],[o+1,o+4,o+3],[o+5,o+6,o+7],[o+5,o+7,o+8]]
# top ring vertices (around removed pentagon) for chain anchors
tp=list(faces[top[0]])
ang=lambda p: math.degrees(math.atan2(p[1],p[0]))%360
ring=sorted([i for i in range(60) if P[i][2]>P[tp[0]][2]-0.5*edge*2 and i not in tp], key=lambda i:-P[i][2])
cand=[i for i in range(60) if i not in tp and any(i in adj[t] for t in tp)]
anchors=[]
for target in (90,210,330):
    best=min(cand,key=lambda i: min(abs(ang(P[i])-target),360-abs(ang(P[i])-target)))
    anchors.append(P[best])
ztop=P[tp[0]][2]
print('ztop',ztop,'anchors',[tuple(np.round(a,1)) for a in anchors])

# revolve helper -> verts, faces (axis local z)
def revolve(prof,segs=32,cap_top=False,cap_bot=False):
    vs=[];fs=[]
    n=len(prof)
    for s_ in range(segs):
        th=2*math.pi*s_/segs
        for r,zz in prof: vs.append(np.array([r*math.cos(th),r*math.sin(th),zz]))
    for s_ in range(segs):
        s2=(s_+1)%segs
        for k in range(n-1):
            a_=s_*n+k; b_=s2*n+k; c_=s2*n+k+1; d_=s_*n+k+1
            fs+=[[a_+1,b_+1,c_+1],[a_+1,c_+1,d_+1]]
    return vs,fs
def tube(path,radii,sides=14):
    vs=[];fs=[]
    N=len(path)
    for k in range(N):
        t=path[min(k+1,N-1)]-path[max(k-1,0)]; t/=np.linalg.norm(t)
        up=np.array([0,1.,0]) if abs(t[1])<0.9 else np.array([1.,0,0])
        b=np.cross(t,up); b/=np.linalg.norm(b); n2=np.cross(b,t)
        for s_ in range(sides):
            th=2*math.pi*s_/sides
            vs.append(path[k]+radii[k]*(math.cos(th)*b+math.sin(th)*n2))
    for k in range(N-1):
        for s_ in range(sides):
            a_=k*sides+s_; b_=k*sides+(s_+1)%sides; c_=(k+1)*sides+(s_+1)%sides; d_=(k+1)*sides+s_
            fs+=[[a_+1,b_+1,c_+1],[a_+1,c_+1,d_+1]]
    # end caps
    for k,flip in ((0,True),(N-1,False)):
        cidx=len(vs); vs.append(path[k])
        for s_ in range(sides):
            a_=k*sides+s_; b_=k*sides+(s_+1)%sides
            fs.append([cidx+1,b_+1,a_+1] if flip else [cidx+1,a_+1,b_+1])
    return vs,fs
def bez(p0,p1,p2,p3,n=40):
    return [ (1-t)**3*p0+3*(1-t)**2*t*p1+3*(1-t)*t*t*p2+t**3*p3 for t in np.linspace(0,1,n)]

# ---------- sconce (local: x = out from wall, y = lateral, z = up; origin = backplate centre at wall)
plate_v,plate_f=revolve([(0,0),(44,0),(44,4),(40,9),(30,14),(16,17),(11,19),(10,24),(0,24.5)],40)
# rotate plate axis z -> x
rot=np.array([[0,0,1],[0,1,0],[-1,0,0]])  # maps local z to +x
plate_v=[rot@v for v in plate_v]
arm_path=bez(np.array([20,0,0]),np.array([120,0,-5]),np.array([150,0,-70]),np.array([205,0,-60]),30)+bez(np.array([205,0,-60]),np.array([245,0,-52]),np.array([245,0,0]),np.array([242,0,48]),25)[1:]
arm_path=[np.array(p,dtype=float) for p in arm_path]
nA=len(arm_path); radii=[8+ (5*k/(nA-1))**1.0 for k in range(nA)]
arm_v,arm_f=tube(arm_path,radii,16)
cup_v,cup_f=revolve([(0,0),(14,0),(16,6),(26,12),(34,22),(33,26),(18,26),(17,30),(0,30)],40)
cup_v=[v+np.array([242,0,40]) for v in cup_v]
glass_v,glass_f=revolve([(50,0),(52,30),(54,150),(57,265),(59,272),(55,272),(53,265),(50,150),(48,30),(46,4),(46,0)],48)
glass_v=[v+np.array([242,0,66]) for v in glass_v]
sleeve_v,sleeve_f=revolve([(0,0),(12,0),(12,78),(9,80),(0,80)],24)
sleeve_v=[v+np.array([242,0,66]) for v in sleeve_v]
bulb_v,bulb_f=revolve([(0,0),(6,2),(11,12),(10,24),(6,34),(0,42)],24)
bulb_v=[v+np.array([242,0,146]) for v in bulb_v]
# real-size correction (checked against a product sheet: projection 170, width ~85-90):
# head scaled 0.72 about the cup base and moved in; arm shortened in X and Z about its wall end
def head_fix(vs): return [ (v-np.array([242.,0,40]))*0.72+np.array([127.5,0,40]) for v in vs]
cup_v=head_fix(cup_v); glass_v=head_fix(glass_v); sleeve_v=head_fix(sleeve_v); bulb_v=head_fix(bulb_v)
arm_v=[np.array([19.4+(v[0]-19.4)*0.486, v[1], 40+(v[2]-40)*0.6]) for v in arm_v]

# ---------- lantern socket + bulb (local: lantern centre origin)
sock_v,sock_f=revolve([(0,0),(5,0),(14,8),(17,25),(17,70),(13,78),(4,82),(0,82)],32)
sock_v=[v*np.array([1,1,-1])+np.array([0,0,ztop-10]) for v in sock_v]
lb_v,lb_f=revolve([(0,0),(14,2),(32,18),(40,40),(38,62),(28,80),(16,92),(0,96)],32)
lb_v=[v*np.array([1,1,-1])+np.array([0,0,ztop-92]) for v in lb_v]

def msmesh(name,vs,fs,mat,layer,xf):
    return '(\nlocal o = mesh vertices:%s faces:%s\no.name = "%s"; %s.addNode o; o.material = %s\no.transform = %s\nmeshop.autoSmooth o #all 35; update o\n)\n'%(arr(vs),farr(fs),name,layer,mat,xf)

out=[]
out.append('''(
fn getL nm = (local l = LayerManager.getLayerFromName nm; if l == undefined do l = LayerManager.newLayerFromName nm; l)
fn findMtl nm = (local r = undefined; for m in sceneMaterials where m.name == nm do r = m; r)
local LL = getL "05_LGT_Decorative"
local mBr = findMtl "MTL_Bronze_Dark"
if mBr == undefined do (mBr = CoronaPhysicalMtl name:"MTL_Bronze_Dark"; mBr.basecolor = color 45 36 28; try (mBr.metalnessMode = 1) catch (); mBr.baseRoughness = 0.35)
local mGl = CoronaPhysicalMtl name:"MTL_Glass_Seeded"; mGl.basecolor = white; mGl.refractionAmount = 1.0; mGl.baseIor = 1.52; mGl.baseRoughness = 0.02; mGl.useThinMode = true
local mClr = findMtl "MTL_Glass_Clear"
if mClr == undefined do (mClr = CoronaPhysicalMtl name:"MTL_Glass_Clear"; mClr.basecolor = white; mClr.refractionAmount = 1.0; mClr.baseIor = 1.52)
local mBulb = CoronaPhysicalMtl name:"MTL_Bulb_Glass"; mBulb.basecolor = white; mBulb.refractionAmount = 1.0; mBulb.baseIor = 1.5; mBulb.useThinMode = true
undo "Claude lights" on (
for o in (for o in objects where matchPattern o.name pattern:"PFX_Lantern*" or matchPattern o.name pattern:"PFX_Sconce*" collect o) do delete o
local LC0 = [LANX, LANY, LANZ]
local lanTM = transMatrix LC0
''')
out.append(msmesh("LGT_Bath_Lantern_Glass",gv,gf,"mGl","LL","lanTM"))
out.append(msmesh("LGT_Bath_Lantern_Leads",lv,lf,"mBr","LL","lanTM"))
out.append(msmesh("LGT_Bath_Lantern_Socket",sock_v,sock_f,"mBr","LL","lanTM"))
out.append(msmesh("LGT_Bath_Lantern_Bulb",lb_v,lb_f,"mBulb","LL","lanTM"))
# chains
anc="#("+",".join("[%.2f,%.2f,%.2f]"%tuple(a) for a in anchors)+")"
out.append('''
local zc = CEILZ
local can = Cylinder radius:65 height:18 sides:40 pos:[LC0.x, LC0.y, zc-18]; can.name = "LGT_Bath_Lantern_Canopy"; LL.addNode can; can.material = mBr
local can2 = Cylinder radius:20 height:12 sides:24 pos:[LC0.x, LC0.y, zc-30]; LL.addNode can2
local cp = #(can, can2)
local links = #()
fn chainLinks p0 p1 lay = (
  local res = #(); local d = p1 - p0; local L = length d; d = normalize d
  local up = if abs d.z > 0.9 then [1,0,0] else [0,0,1]
  local a = normalize (cross d up); local b = cross a d
  local pitch = 21.0; local n = (L / pitch) as integer
  for i = 0 to n do (
    local c = p0 + d * (i * pitch)
    local t = Torus radius1:7.5 radius2:2.0 segs:16 sides:8
    t.scale = [1, 1.75, 1]
    local ax = if (mod i 2) == 0 then a else b
    local az = cross ax d
    t.transform = (scaleMatrix [1,1.75,1]) * (matrix3 ax d az c)
    lay.addNode t; append res t)
  res)
local anc = %s
for a in anc do (
  local pA = LC0 + a
  local ang = atan2 a.y a.x
  local pC = [LC0.x + 22*cos ang, LC0.y + 22*sin ang, zc - 24]
  join links (chainLinks pC pA LL))
join links (chainLinks [LC0.x, LC0.y, zc - 30] (LC0 + [0,0,%.2f]) LL)
local ch = links[1]; convertToPoly ch
for i = 2 to links.count do polyop.attach ch links[i]
ch.name = "LGT_Bath_Lantern_Chains"; ch.material = mBr
convertToPoly can; convertToPoly can2; polyop.attach can can2
''' % (anc, ztop-8))
if A.sconce:
    sx,sy,sz=[float(v) for v in A.sconce.split(',')]
    out.append('''
local scTM = (rotateZMatrix %.4f) * (transMatrix [%.3f, %.3f, %.3f])
''' % (A.sconce_rot, sx, sy, sz))
    out.append(msmesh("PFX_Sconce_Plate",plate_v,plate_f,"mBr","LL","scTM"))
    out.append(msmesh("PFX_Sconce_Arm",arm_v,arm_f,"mBr","LL","scTM"))
    out.append(msmesh("PFX_Sconce_Cup",cup_v,cup_f,"mBr","LL","scTM"))
    out.append(msmesh("PFX_Sconce_Shade",glass_v,glass_f,"mClr","LL","scTM"))
    out.append(msmesh("PFX_Sconce_Sleeve",sleeve_v,sleeve_f,"mBr","LL","scTM"))
    out.append(msmesh("PFX_Sconce_Bulb",bulb_v,bulb_f,"mBulb","LL","scTM"))
out.append('''
for o in objects where matchPattern o.name pattern:"PFX_Lantern*" or matchPattern o.name pattern:"PFX_Sconce*" do format "% min:% max:%\\n" o.name o.min o.max to:ClaudeOut
)
"LIGHTS_OK"
)
''')
txt="".join(out)
txt=txt.replace("PFX_",A.prefix+"_").replace("LANX","%.3f"%LAN[0]).replace("LANY","%.3f"%LAN[1]).replace("LANZ","%.3f"%LAN[2]).replace("CEILZ","%.3f"%A.ceiling)
txt=txt.replace('"LGT_Bath_Lantern_','"'+A.prefix+'_Lantern_')
open(A.out,'w').write(txt)
print('bytes',sum(len(x) for x in out))
