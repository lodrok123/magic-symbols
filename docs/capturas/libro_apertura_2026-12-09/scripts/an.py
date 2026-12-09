import bpy, bmesh, sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb")
o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
print("MATRIX",o.matrix_world, o.parent)
m=o.data
img=None
for n in m.materials[0].node_tree.nodes:
    if n.type=="TEX_IMAGE": print("TEX",n.image.name,n.image.size[:]); 
mw=o.matrix_world
# sample colour per face
import numpy as np
nodes=[n for n in m.materials[0].node_tree.nodes if n.type=="TEX_IMAGE"]
img=nodes[0].image
W,H=img.size; px=np.array(img.pixels[:]).reshape(H,W,4)
uv=m.uv_layers.active.data
rows=[]
for p in m.polygons:
    c=mw@p.center
    u=sum((uv[l].uv for l in p.loop_indices),Vector((0,0)))/len(p.loop_indices)
    col=px[min(H-1,max(0,int(u.y*H))),min(W-1,max(0,int(u.x*W)))][:3]
    rows.append((c.x,c.y,c.z,*col,p.normal.x,p.normal.y,p.normal.z))
np.save("faces.npy",np.array(rows))
print(len(rows))
