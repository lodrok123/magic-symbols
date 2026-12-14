"""Blender -b --factory-startup -P tools/terra_fina_meshy.py -- entrada.glb salida.glb"""
import bpy, sys, numpy as np
from pathlib import Path
src, dst = map(lambda p: str(Path(p).resolve()), sys.argv[-2:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj, = [o for o in bpy.context.scene.objects if o.type=='MESH']
obj.select_set(False)
mesh = obj.data
def coords(m):
    a = np.empty(len(m.vertices)*3, np.float32)
    m.vertices.foreach_get("co", a)
    return a.reshape(-1,3)
v = coords(mesh)
garden = 'Mossy_Garden_Paths' in Path(src).stem
if garden:
    parts = [('Risco',6500), ('Escalera',9000), ('Cauce',14000), ('Huerto',18500)]
    angles = [4, 45, 0, 23]
    split = -0.055
else:
    parts = [('Alero',5500),('Torre',8500),('Puente',14500),('Cueva',12000)]
    angles = [26, 36, -12, 5]
    split = 0
groups = (v[:,0]>0).astype(int)+2*(v[:,2]<split)
idx = np.empty(len(mesh.loops),np.int32)
mesh.loops.foreach_get("vertex_index",idx)
assert (np.ptp(groups[idx].reshape(-1,3),axis=1)==0).all()
uv = np.empty(len(idx)*2,np.float32)
mesh.uv_layers.active.data.foreach_get("uv",uv)
for i,(name,target) in enumerate(parts):
    mask = groups==i
    vs = v[mask]
    # Orientar los frentes hacia -Y de Blender (+Z en Godot).
    ang = np.deg2rad(angles[i])
    co, sn = np.cos(ang), np.sin(ang)
    vs[:, :2] = vs[:, :2] @ np.array([[co, sn], [-sn, co]])
    use = mask[idx]
    faces = (np.cumsum(mask)-1)[idx[use]].reshape(-1,3)
    print(name,len(faces),vs.min(0),vs.max(0),flush=True)
    m = bpy.data.meshes.new(name)
    m.from_pydata(vs.tolist(),[],faces.tolist())
    m.uv_layers.new().data.foreach_set("uv",uv.reshape(-1,2)[use].ravel())
    m.materials.append(mesh.materials[0])
    o = bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.00001)
    bpy.ops.object.mode_set(mode='OBJECT')
    mod=o.modifiers.new('Reducir','DECIMATE')
    mod.ratio=target/len(m.polygons)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    a=coords(m)
    lo,hi=a.min(0),a.max(0)
    center=(lo+hi)/2
    center[2]=lo[2]
    m.vertices.foreach_set('co',((a-center)/(hi[0]-lo[0])).ravel())
    m.update()
    print(name,len(m.polygons),(hi-lo)/(hi[0]-lo[0]),flush=True)
    o.select_set(False)
bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_yup=True)
