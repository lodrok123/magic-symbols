# Prueba: pintar la pieza generada con el RECORTE de la referencia, proyectado de frente (lo de detrás recibe el frente en espejo).
# Uso: blender -b -P reproyectar.py -- <pieza.glb> <recorte.png> <salida sin extensión>
import sys, math, bpy
from mathutils import Vector
glb, recorte, sal = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
o = next(x for x in bpy.data.objects if x.type == 'MESH')
me = o.data
img = bpy.data.images.load(recorte)
# caja del dibujo dentro del recorte (lo que no es fondo crema)
w, h = img.size
px = list(img.pixels)
x0, x1, y0, y1 = w, 0, h, 0
for y in range(0, h, 2):
    for x in range(0, w, 2):
        i = (y * w + x) * 4
        if abs(px[i] - 0.996) + abs(px[i + 1] - 0.96) + abs(px[i + 2] - 0.925) > 0.16:
            x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
pts = [o.matrix_world @ v.co for v in me.vertices]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
def render(nombre, mat):
    me.materials.clear(); me.materials.append(mat)
    esc = bpy.context.scene
    esc.render.engine = "BLENDER_WORKBENCH"; esc.display.shading.light = "FLAT"; esc.display.shading.color_type = "TEXTURE"
    esc.render.resolution_x = 700; esc.render.resolution_y = 700; esc.view_settings.view_transform = 'Standard'
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if cam.name not in esc.collection.objects: esc.collection.objects.link(cam)
    esc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = max(mx.x - mn.x, mx.z - mn.z) * 1.1
    c = (mn + mx) * 0.5
    for k, ang in enumerate((0, 40, 180)):
        a = math.radians(ang)
        cam.location = c + Vector((math.sin(a) * 5, -math.cos(a) * 5, 0.0))
        cam.rotation_euler = (math.radians(90), 0, a)
        esc.render.filepath = "%s_%s_%d.png" % (sal, nombre, k)
        bpy.ops.render.render(write_still=True)
viejo = me.materials[0]
render("antes", viejo)
uv = me.uv_layers.new(name="frente"); me.uv_layers.active = uv
for l in me.loops:
    p = o.matrix_world @ me.vertices[l.vertex_index].co
    u = (p.x - mn.x) / (mx.x - mn.x); v = (p.z - mn.z) / (mx.z - mn.z)
    uv.data[l.index].uv = ((x0 + u * (x1 - x0)) / w, (y0 + v * (y1 - y0)) / h)
m = bpy.data.materials.new("recorte"); m.use_nodes = True
t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img
m.node_tree.links.new(t.outputs['Color'], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
render("despues", m)
