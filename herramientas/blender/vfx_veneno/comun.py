# Utilidades de las mallas de VENENO del druida (27/12/2026).
# Blender: Z arriba; al exportar, el -Y de Blender es el +Z de Godot (hacia la cámara del juego) y el +Y es «hacia delante» (-Z en Godot).
# COLOR DE VÉRTICE (atributo «Col», FLOAT_COLOR, se escribe tal cual en el GLB):
#   pintadas (seta, vaina, espina): RGB = color en sRGB, A = oclusión (1 = despejado)
#   de datos (humo, líquido): R = altura 0-1, G = oclusión, B = fase por lóbulo
import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

TAU = math.tau


def hexa(h):
    h = h.lstrip('#')
    return Vector(tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)))


def mezcla(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return a.lerp(b, t)


def suave(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def ruido(p, e=1.0):
    return noise.noise(Vector(p) * e)


def limpia():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def objeto(nombre, verts, caras, liso=True):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in verts], [], caras)
    me.update()
    if liso:
        for p in me.polygons:
            p.use_smooth = True
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def normales_fuera(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def _bola(bm, c, r, sub=3):
    res = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in res['verts']:
        v.co += Vector(c)


def bolas(nombre, lista, sub=3):
    """Unión (todavía sin fundir) de esferas [(centro, radio)]."""
    bm = bmesh.new()
    for c, r in lista:
        _bola(bm, c, r, sub)
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def junta(nombre, obs):
    bm = bmesh.new()
    for o in obs:
        bm.from_mesh(o.data)
    for o in obs:
        bpy.data.objects.remove(o)
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def aplica(ob, mod):
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.select_set(False)


def funde(ob, voxel, alisa=0, tris=0):
    """Remallado por vóxeles (la unión pasa a ser una sola piel), alisado y decimado a `tris`."""
    m = ob.modifiers.new('r', 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = voxel
    aplica(ob, m)
    if alisa > 0:
        s = ob.modifiers.new('s', 'SMOOTH')
        s.iterations = alisa
        s.factor = 0.5
        aplica(ob, s)
    if tris > 0:
        n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        if n > tris:
            d = ob.modifiers.new('d', 'DECIMATE')
            d.ratio = tris / n
            aplica(ob, d)
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.data.update()
    return ob


def tubo(nombre, puntos, radios, n=10, seccion=None):
    """Tubo por `puntos` con radio por punto; `seccion(i, ang)` deforma el radio (aristas, retorcido)."""
    pts = [Vector(p) for p in puntos]
    verts, caras = [], []
    ref = Vector((0.0, 0.0, 1.0))
    ant_x = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if ant_x is None:
            r0 = ref if abs(t.dot(ref)) < 0.9 else Vector((1.0, 0.0, 0.0))
            x = t.cross(r0).normalized()
        else:
            x = (ant_x - t * ant_x.dot(t)).normalized()
        ant_x = x
        y = t.cross(x)
        for k in range(n):
            a = k / n * TAU
            r = radios[i] * (seccion(i, a) if seccion else 1.0)
            verts.append(p + (x * math.cos(a) + y * math.sin(a)) * r)
    for i in range(len(pts) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            caras.append((a, b, b + n, a + n))
    verts.append(pts[0])
    verts.append(pts[-1])
    for k in range(n):
        caras.append((len(verts) - 2, (k + 1) % n, k))
        u = (len(pts) - 1) * n
        caras.append((len(verts) - 1, u + k, u + (k + 1) % n))
    ob = objeto(nombre, verts, caras)
    normales_fuera(ob)
    return ob


def bezier(p0, p1, p2, p3, n):
    r = []
    for i in range(n + 1):
        t = i / n
        u = 1.0 - t
        r.append(Vector(p0) * u * u * u + Vector(p1) * 3 * u * u * t + Vector(p2) * 3 * u * t * t + Vector(p3) * t * t * t)
    return r


def ao(ob, largo=0.25, rayos=28, semilla=3):
    """Oclusión por vértice lanzando rayos en el hemisferio de la normal (1 = despejado)."""
    me = ob.data
    me.update()
    bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [list(p.vertices) for p in me.polygons])
    rng = random.Random(semilla)
    dirs = []
    while len(dirs) < rayos:
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.05 < d.length <= 1.0:
            dirs.append(d.normalized())
    nn = [v.normal.copy() for v in me.vertices]
    res = []
    for i, v in enumerate(me.vertices):
        n = nn[i]
        tapa = 0.0
        for d in dirs:
            if d.dot(n) < 0.0:
                d = -d
            h = bvh.ray_cast(v.co + n * largo * 0.02, d, largo)
            if h[0] is not None:
                tapa += 1.0 - 0.5 * (h[3] / largo)
        res.append(max(1.0 - tapa / rayos * 1.25, 0.0))
    return res


def colorea(ob, fn):
    """fn(indice, co, normal) -> (r, g, b, a)."""
    me = ob.data
    me.update()
    cols = []
    nn = [v.normal.copy() for v in me.vertices]
    for i, v in enumerate(me.vertices):
        cols.extend(fn(i, v.co, nn[i]))
    at = me.color_attributes.get('Col') or me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    at.data.foreach_set('color', cols)
    me.color_attributes.active_color = at


def uvs(ob, fn):
    """fn(indice de vértice) -> (u, v)."""
    me = ob.data
    capa = me.uv_layers.get('UVMap') or me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        for li in p.loop_indices:
            capa.data[li].uv = fn(me.loops[li].vertex_index)


def tris(obs):
    return sum(len(p.vertices) - 2 for o in obs for p in o.data.polygons)


def exporta(obs, ruta):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    for o in obs:                       # al unir piezas se pierde cuál es el color activo y no se exportaría
        at = o.data.color_attributes.get('Col')
        if at is not None:
            o.data.color_attributes.active_color = at
            o.data.color_attributes.render_color_index = o.data.color_attributes.find('Col')
    bpy.ops.export_scene.gltf(filepath=ruta, export_format='GLB', use_selection=True, export_yup=True, export_materials='NONE',
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
                              export_tangents=False, export_animations=False)


# --------------------------------------------------------------------------------------------- foto de revisión
def _material_foto(datos):
    m = bpy.data.materials.new('foto_datos' if datos else 'foto_pintada')
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    sal = t.nodes.new('ShaderNodeOutputMaterial')
    bsdf = t.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.inputs['Roughness'].default_value = 0.75
    atr = t.nodes.new('ShaderNodeAttribute')
    atr.attribute_name = 'Col'
    t.links.new(bsdf.outputs[0], sal.inputs[0])
    if datos:                                    # humo y líquido: rampa ciruela -> oliva -> lima según altura y oclusión
        sep = t.nodes.new('ShaderNodeSeparateColor')
        t.links.new(atr.outputs['Color'], sep.inputs[0])
        mu = t.nodes.new('ShaderNodeMath')
        mu.operation = 'MULTIPLY'
        t.links.new(sep.outputs[0], mu.inputs[0])
        t.links.new(sep.outputs[1], mu.inputs[1])
        rampa = t.nodes.new('ShaderNodeValToRGB')
        e = rampa.color_ramp.elements
        e[0].position, e[0].color = 0.05, (0.05, 0.012, 0.06, 1)
        e[1].position, e[1].color = 0.75, (0.38, 0.72, 0.01, 1)
        med = rampa.color_ramp.elements.new(0.38)
        med.color = (0.09, 0.17, 0.01, 1)
        t.links.new(mu.outputs[0], rampa.inputs[0])
        t.links.new(rampa.outputs[0], bsdf.inputs['Base Color'])
    else:                                        # pintadas: sRGB -> lineal
        g = t.nodes.new('ShaderNodeGamma')
        g.inputs['Gamma'].default_value = 2.2
        t.links.new(atr.outputs['Color'], g.inputs['Color'])
        t.links.new(g.outputs[0], bsdf.inputs['Base Color'])
    return m


def foto(obs, ruta, datos, vistas=(('a', (0.25, -1.0, 0.55)), ('b', (-0.8, -0.7, 0.2))), res=520):
    mat = _material_foto(datos)
    for o in obs:
        o.data.materials.clear()
        o.data.materials.append(mat)
    esc = bpy.context.scene
    pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    c, r = (lo + hi) * 0.5, (hi - lo).length * 0.5
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.04, 0.045, 0.07, 1)
    esc.world = w
    for giro, fuerza, color in (((45, -25, 0), 3.2, (1.0, 0.95, 0.85)), ((60, 40, 150), 1.6, (0.6, 0.7, 1.0))):
        l = bpy.data.lights.new('sol', 'SUN')
        l.energy, l.color, l.angle = fuerza, color, 0.2
        o = bpy.data.objects.new('sol', l)
        o.rotation_euler = [math.radians(g) for g in giro]
        esc.collection.objects.link(o)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    esc.collection.objects.link(cam)
    esc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = r * 2.15
    esc.render.engine = 'BLENDER_WORKBENCH'
    esc.render.engine = 'CYCLES'
    esc.cycles.samples = 12
    esc.cycles.use_denoising = True
    esc.view_settings.view_transform = 'Standard'
    esc.render.resolution_x = esc.render.resolution_y = res
    esc.render.image_settings.file_format = 'JPEG'
    for suf, v in vistas:
        cam.location = c + Vector(v).normalized() * r * 6.0
        cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
        esc.render.filepath = "%s_%s.jpg" % (ruta, suf)
        bpy.ops.render.render(write_still=True)
