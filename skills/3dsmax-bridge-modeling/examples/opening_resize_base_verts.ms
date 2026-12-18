-- EXAMPLE (a build accepted in client review, from a real scene). Coordinates are that scene's; read as a pattern.
-- Enlarge a window opening and raise a door head by moving BASE-object vertices of a wall that has Chamfer/Edit_Poly modifiers on top. Vertex indices come from a probe of node.baseobject.
(
local w = getNodeByName "ARCH_Walls"; local b = w.baseobject
fn mv i z = (local p = polyop.getVert b i; polyop.setVert b #{i} [p.x,p.y,z])
for i in #(525,529,543,544) do mv i 400.0
for i in #(175,176,177,178) do mv i 762.0
local fr = getNodeByName "OPEN_Door_WC_Frame"
local head = fr.max.z - 6.0
for i in #(293,294,295,296) do mv i head
update w
local win = getNodeByName "OPEN_Window_W_Bath_Tub"
format "win min:% max:%  frame max:% head:%\n" win.min win.max fr.max head to:ClaudeOut
local m = snapshotAsMesh w
local cnt = 0
for i = 1 to m.numverts do (local p = getVert m i; if p.x>31980 and p.x<32130 and p.y>16480 and p.y<18025 and p.z>700 and p.z<800 do cnt += 1)
format "eval verts:% sill-region verts:%\n" m.numverts cnt to:ClaudeOut
delete m
"W"
)
