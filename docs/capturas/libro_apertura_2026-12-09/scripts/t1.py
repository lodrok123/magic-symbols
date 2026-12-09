import sys; sys.path.insert(0,"C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro")
from build import *; import lib
load_mesh_bm()
P=make_pieces("A",False); stats(P)
cols={"front":(0.9,0.1,0.1),"back":(0.1,0.1,0.9),"pages":(0.1,0.8,0.1),"spine":(0.9,0.9,0.1),"strap":(0.9,0.1,0.9),"feather":(0.1,0.9,0.9),"ribtop":(1,0.5,0),"ribbot":(0.5,0.3,0),"frontstrap":(1,0,1),"backstrap":(0.5,0,0.5),"frontspine":(1,0.8,0),"backspine":(0.5,0.5,0)}
for k,o in P.items():
    m=bpy.data.materials.new(k); m.use_nodes=True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*cols[k],1)
    for p in o.data.polygons: p.material_index=0
    o.data.materials.clear(); o.data.materials.append(m)
cam=lib.setup()
for n,d in {"d_frente":(0,-1,0),"d_atras":(0,1,0),"d_tres":(1,-1.2,0.7),"d_lomo":(-1,0,0),"d_arriba":(0,0,1),"d_fore":(1,0,0)}.items():
    lib.shoot(cam,(0,0,0),d,1.5,D+f"t/{n}.png",ortho=0.42)
