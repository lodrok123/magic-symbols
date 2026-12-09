import bpy, bmesh
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb")
o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
bm=bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=0.00005)
print("verts after weld",len(bm.verts))
seen=set(); isl=[]
for f in bm.faces:
    if f.index in seen: continue
    st=[f]; seen.add(f.index); fs=[]
    while st:
        x=st.pop(); fs.append(x)
        for e in x.edges:
            for g in e.link_faces:
                if g.index not in seen: seen.add(g.index); st.append(g)
    isl.append(fs)
isl.sort(key=len,reverse=True)
print("ISLANDS",len(isl))
for fs in isl[:25]:
    vs={v for f in fs for v in f.verts}
    lo=[min(v.co[i] for v in vs) for i in range(3)]; hi=[max(v.co[i] for v in vs) for i in range(3)]
    print("ISL",len(fs),[round(a,3) for a in lo],[round(a,3) for a in hi])
