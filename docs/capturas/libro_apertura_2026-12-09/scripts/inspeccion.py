import bpy, bmesh, sys, math
from mathutils import Vector
glb, out = sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for o in bpy.context.scene.objects:
    print("OBJ", o.type, o.name, [round(d,3) for d in o.dimensions])
    if o.type=="MESH":
        m=o.data; print("  verts",len(m.vertices),"tris",sum(len(p.vertices)-2 for p in m.polygons),"mats",[s.name for s in m.materials])
        bm=bmesh.new(); bm.from_mesh(m); bm.verts.ensure_lookup_table()
        # islas
        seen=set(); islas=[]
        for v in bm.verts:
            if v.index in seen: continue
            st=[v]; seen.add(v.index); c=0; lo=Vector((1e9,)*3); hi=Vector((-1e9,)*3)
            while st:
                x=st.pop(); c+=1
                lo=Vector(map(min,lo,x.co)); hi=Vector(map(max,hi,x.co))
                for e in x.link_edges:
                    y=e.other_vert(x)
                    if y.index not in seen: seen.add(y.index); st.append(y)
            islas.append((c,[round(a,3) for a in lo],[round(a,3) for a in hi]))
        islas.sort(reverse=True)
        print("  islas",len(islas))
        for i in islas[:12]: print("   ",i)
# render desde 4 lados
import bpy
sc=bpy.context.scene; sc.render.engine="BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
sc.render.resolution_x=sc.render.resolution_y=600
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[1].default_value=1.5
objs=[o for o in sc.objects if o.type=="MESH"]
lo=Vector((1e9,)*3); hi=Vector((-1e9,)*3)
for o in objs:
    for c in o.bound_box:
        p=o.matrix_world@Vector(c); lo=Vector(map(min,lo,p)); hi=Vector(map(max,hi,p))
cen=(lo+hi)/2; r=(hi-lo).length
print("BBOX",[round(a,3) for a in lo],[round(a,3) for a in hi])
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type="ORTHO"; cam.data.ortho_scale=r*1.1
for nombre,d in {"frente":(0,-1,0),"lado":(1,0,0),"arriba":(0,0,1),"tres":(1,-1,0.7),"lomo":(-1,0,0),"abajo":(0,0,-1)}.items():
    dv=Vector(d).normalized(); cam.location=cen+dv*r*2
    cam.rotation_euler=(-dv).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=f"{out}/{nombre}.png"; bpy.ops.render.render(write_still=True)
