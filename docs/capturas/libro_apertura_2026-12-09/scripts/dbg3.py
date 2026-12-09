import sys; sys.path.insert(0,"C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro")
from build import *
load_mesh_bm()
P=make_pieces("B",False)
bm=bmesh.new(); bm.from_mesh(P["pages"].data)
h={}
for e in bm.edges:
    if e.is_boundary:
        ys=[v.co.y for v in e.verts]
        k=round(sum(ys)/2*2000)/2
        h.setdefault(k,[0,0]); h[k][0]+=1
        if abs(ys[0]-ys[1])<1e-5: h[k][1]+=1
for k,v in sorted(h.items()): print("H",k,v)
