import bpy, bmesh, json
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb")
o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
res={}
for ax,v in [(0,-0.12),(0,0.0),(0,0.12),(2,0.0),(2,0.12),(2,-0.12)]:
    bm=bmesh.new(); bm.from_mesh(o.data)
    no=Vector((1,0,0)) if ax==0 else Vector((0,0,1))
    co=Vector((v,0,0)) if ax==0 else Vector((0,0,v))
    r=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no)
    segs=[]
    for e in r["geom_cut"]:
        if isinstance(e,bmesh.types.BMEdge):
            a,b=e.verts[0].co,e.verts[1].co
            h=(1,2) if ax==0 else (0,1)  # (y,z) or (x,y)
            segs.append([a[h[0]],a[h[1]],b[h[0]],b[h[1]]])
    res[f"{'xyz'[ax]}={v}"]=segs; bm.free()
json.dump(res,open("secs.json","w"))
