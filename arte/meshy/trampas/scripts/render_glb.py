# Blender: importa un GLB, lista sus objetos/mallas con medidas y saca un render de vista 3/4 y otro desde arriba.
# blender --background --factory-startup --python render_glb.py -- <glb> <salida_prefijo>
import sys, math, bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
glb, salida = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
mn = Vector((1e9, 1e9, 1e9)); mx = Vector((-1e9, -1e9, -1e9))
for o in objs:
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    omn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    omx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    mn = Vector((min(mn.x, omn.x), min(mn.y, omn.y), min(mn.z, omn.z)))
    mx = Vector((max(mx.x, omx.x), max(mx.y, omx.y), max(mx.z, omx.z)))
    mats = [s.material.name if s.material else "-" for s in o.material_slots]
    print("OBJ %s verts=%d caras=%d tam=%s mats=%s" % (o.name, len(o.data.vertices), len(o.data.polygons), tuple(round(v, 3) for v in (omx - omn)), mats))
# islas sueltas (piezas separadas dentro de la malla)
import bmesh
for o in objs:
    bm = bmesh.new(); bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    vistos = set(); islas = []
    for v in bm.verts:
        if v.index in vistos: continue
        pila = [v]; isla = []
        vistos.add(v.index)
        while pila:
            a = pila.pop(); isla.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in vistos:
                    vistos.add(b.index); pila.append(b)
        islas.append(isla)
    grandes = sorted(islas, key=len, reverse=True)
    print("ISLAS %s: %d (las mayores: %s)" % (o.name, len(islas), [len(i) for i in grandes[:8]]))
    for i, isla in enumerate(grandes[:6]):
        cs = [o.matrix_world @ a.co for a in isla]
        a0 = Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))
        a1 = Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
        print("   isla %d: %d vértices, centro %s, tam %s" % (i, len(isla), tuple(round(v, 2) for v in (a0 + a1) / 2), tuple(round(v, 2) for v in a1 - a0)))
    bm.free()
print("TOTAL tam", tuple(round(v, 3) for v in (mx - mn)), "min", tuple(round(v, 3) for v in mn))
centro = (mn + mx) / 2; radio = (mx - mn).length
scn = bpy.context.scene
scn.render.engine = "BLENDER_EEVEE"
scn.render.resolution_x = 1200; scn.render.resolution_y = 800
scn.world = bpy.data.worlds.new("w"); scn.world.color = (0.9, 0.9, 0.9)
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); scn.collection.objects.link(sol)
sol.rotation_euler = (math.radians(50), 0, math.radians(35)); sol.data.energy = 3.5
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z) * 1.35
for nombre, d in (("34", Vector((1.0, -1.3, 0.9))), ("frente", Vector((0, -1, 0.05))), ("arriba", Vector((0.0, -0.01, 1.0)))):
    d.normalize()
    cam.location = centro + d * radio * 3
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scn.render.filepath = "%s_%s.png" % (salida, nombre)
    bpy.ops.render.render(write_still=True)
