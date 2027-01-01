# -*- coding: utf-8 -*-
r"""Lo común a las dos piezas de escenario del Gatipedro (sal y jaula): piedrecitas redondeadas, UV en un atlas por material,
horneado de color y normales, exportar, medir el GLB y sacar vistas. Se apoya en comun/taller.py sin tocarlo.

Ejes al esculpir (Blender): Z arriba, el frente mira a -Y. En el GLB (Godot): Y arriba y el frente a +Z.
"""
import json
import math
import os
import struct
import sys

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(_AQUI, "..", "comun"))
import taller as T  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402

RAIZ = os.path.abspath(os.path.join(_AQUI, "..", "..", ".."))
BORRADOR = T.CALIDAD > 1.0

# Luz de la cueva, medida en en_juego/m18 y m20 (pantalla / color de la pieza): cálida, casi sin azul.
LUZ_CUEVA = (1.0, 0.62, 0.30)


def ruta(*p):
    r = os.path.join(RAIZ, *p)
    os.makedirs(os.path.dirname(r), exist_ok=True)
    return r


# ------------------------------------------------------------------ mallas
def vec_attr(ob, nombre, v):
    a = ob.data.attributes.new(nombre, "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(v, np.float32).ravel())


_ICO = {}


def icosfera(sub):
    if sub not in _ICO:
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        bm.verts.ensure_lookup_table()
        v = np.array([x.co[:] for x in bm.verts], np.float32)
        f = np.array([[x.index for x in c.verts] for c in bm.faces], np.int32)
        bm.free()
        _ICO[sub] = (v / np.linalg.norm(v, axis=1)[:, None], f)
    return _ICO[sub]


class Grumo:
    """Canto redondeado: poliedro de caras blandas (norma p sobre unos cuantos planos al azar). Cada uno es distinto."""

    def __init__(self, centro, r, rnd, caras=12, dureza=9.0, chato=1.0):
        self.c = np.array(centro, np.float32)
        self.r = float(r)
        k = np.arange(caras) + 0.5               # espiral de Fibonacci sacudida: caras repartidas pero irregulares
        z = 1 - 2 * k / caras
        a = math.pi * (1 + 5 ** 0.5) * k + rnd.rand() * 6.28
        n = np.stack([np.cos(a) * np.sqrt(1 - z * z), np.sin(a) * np.sqrt(1 - z * z), z], 1) + rnd.normal(0, 0.13, (caras, 3))
        q = np.linalg.qr(rnd.normal(size=(3, 3)))[0]
        self.n = ((n / np.linalg.norm(n, axis=1)[:, None]) @ q).astype(np.float32)
        self.h = (rnd.uniform(0.84, 1.08, caras) * np.where(np.abs(self.n[:, 2]) > 0.7, chato, 1.0)).astype(np.float32)
        self.p = dureza
        self.tono = float(rnd.rand())

    def radio(self, d):
        s = np.maximum(d @ self.n.T, 0) / self.h
        return self.r * (s ** self.p).sum(1) ** (-1.0 / self.p)

    def dentro(self, p, margen=0.0):
        q = p - self.c
        l = np.maximum(np.linalg.norm(q, axis=1), 1e-9)
        return l < self.radio(q / l[:, None]) - margen

    def malla(self, sub):
        d, f = icosfera(sub)
        return self.c + d * self.radio(d)[:, None], f


def malla_grumos(nombre, grumos, sub=2, suelo=None, dentro_de=None, sub_de=None):
    """Junta los grumos quitando las caras que quedan enterradas en otro grumo, en el suelo o en `dentro_de(p)`."""
    V, F, A, n0 = [], [], [], 0
    for i, g in enumerate(grumos):
        v, f = g.malla(sub_de(g) if sub_de else sub)
        tapado = np.zeros(len(v), bool)
        for j, o in enumerate(grumos):
            if j != i and np.linalg.norm(o.c - g.c) < (o.r + g.r) * 1.15:
                tapado |= o.dentro(v, 0.0025)
        if suelo is not None:
            tapado |= v[:, 2] < suelo - 0.004
        if dentro_de is not None:
            tapado |= dentro_de(v)
        f = f[~tapado[f].all(1)]
        usados = np.unique(f)
        idx = np.full(len(v), -1)
        idx[usados] = np.arange(len(usados))
        V.append(v[usados])
        F.append(idx[f] + n0)
        A.append(np.tile([g.tono, (i * 0.618) % 1.0, g.r], (len(usados), 1)))
        n0 += len(usados)
    ob = T._objeto(nombre, np.vstack(V), np.vstack(F))
    vec_attr(ob, "grumo", np.vstack(A))
    return ob


def seleccionar(obs):
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in obs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def triangular(ob):
    m = ob.modifiers.new("t", "TRIANGULATE")
    m.quad_method = "BEAUTY"
    seleccionar([ob])
    bpy.ops.object.modifier_apply(modifier=m.name)


def diezmar(ob, tris):
    triangular(ob)
    n = len(ob.data.polygons)
    if n > tris:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = tris / n
        seleccionar([ob])
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


# ------------------------------------------------------------------ UV y horneado
def desplegar(obs, lado, angulo=66, margen_px=4):
    """Un solo atlas para todos los objetos de la lista, con la misma densidad en todos."""
    seleccionar(obs)
    for o in obs:
        while o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angulo), island_margin=0.0, area_weight=0.0, correct_aspect=False,
                             scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margen_px / lado, shape_method="CONCAVE" if not BORRADOR else "AABB")
    bpy.ops.object.mode_set(mode="OBJECT")


def _imagen(nombre, lado, datos):
    if nombre in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[nombre])
    im = bpy.data.images.new(nombre, lado, lado, alpha=False, float_buffer=False, is_data=datos)
    im.generated_color = (0.5, 0.5, 1, 1) if datos else (0.5, 0.5, 0.5, 1)
    return im


def hornear(obs, mat, nombre, lado, carpeta, desplazar=None, visibles=(), alta=None, jaula=0.012, rugosidad=0.8, metalico=0.0,
            especular=0.5, lado_n=None, muestras=32, fuerza_n=1.0, relieve_por_color=0.0):
    """Hornea `mat` (color y normales) en el atlas ya desplegado de `obs` y les deja el material final `nombre`.
    desplazar: {objeto: (x, y, z)} mientras se hornea, para que lo que en el juego no se ve a la vez no se dé sombra.
    visibles: objetos que sí dan oclusión. alta: escultura fina de la que se sacan color y normales."""
    lado = lado // 2 if BORRADOR else lado
    lado_n = (lado_n // 2 if BORRADOR else lado_n) if lado_n else lado
    sc = bpy.context.scene
    T._preparar("CYCLES", muestras)
    sc.cycles.use_denoising = False
    sc.cycles.use_adaptive_sampling = False
    oculto = {o: o.hide_render for o in sc.objects}
    for o in sc.objects:
        o.hide_render = o not in visibles
    copias = []
    for o in obs:
        c = o.copy()
        c.data = o.data.copy()
        sc.collection.objects.link(c)
        d = (desplazar or {}).get(o, (0, 0, 0))
        c.data.transform(T.Matrix.Translation(d))
        T.poner(c, mat)
        c.hide_render = False
        copias.append(c)
    seleccionar(copias)
    if len(copias) > 1:
        bpy.ops.object.join()
    ob = copias[0]
    nt = mat.node_tree
    nodo = nt.nodes.new("ShaderNodeTexImage")
    ims = {}
    if alta is not None:
        alta.hide_render = False
        T.poner(alta, mat)
        prov = bpy.data.materials.new("_prov")
        prov.use_nodes = True
        T.poner(ob, prov)
        nodo_p = prov.node_tree.nodes.new("ShaderNodeTexImage")
    for tipo, L in (("color", lado), ("normal", lado_n)):
        im = _imagen("%s_%s" % (nombre, tipo), L, tipo == "normal")
        ims[tipo] = im
        for n, arbol in ((nodo, nt),) + (((nodo_p, prov.node_tree),) if alta is not None else ()):
            n.image = im
            arbol.nodes.active = n
            for x in arbol.nodes:
                x.select = x == n
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        em = None
        if tipo == "color":
            em = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(bsdf.inputs["Base Color"].links[0].from_socket, em.inputs["Color"])
            nt.links.new(em.outputs[0], sal.inputs["Surface"])
        seleccionar([ob] if alta is None else [ob, alta])
        bpy.context.view_layer.objects.active = ob
        kw = dict(margin=6 if BORRADOR else 10, margin_type="ADJACENT_FACES", use_clear=False)
        if alta is not None:
            kw.update(use_selected_to_active=True, cage_extrusion=jaula, max_ray_distance=jaula * 3)
        bpy.ops.object.bake(type="EMIT" if tipo == "color" else "NORMAL", **kw)
        if em is not None:
            nt.links.new(bsdf.outputs[0], sal.inputs["Surface"])
            nt.nodes.remove(em)
        ext, fmt = ("jpg", "JPEG") if tipo == "color" else ("png", "PNG")
        r = os.path.join(carpeta, "%s_%s.%s" % (nombre, tipo, ext))
        os.makedirs(carpeta, exist_ok=True)
        im.filepath_raw, im.file_format = r, fmt
        im.save(quality=93)
        im.source = "FILE"
        im.filepath = r
        im.reload()
    nt.nodes.remove(nodo)
    bpy.data.objects.remove(ob)
    for o, h in oculto.items():
        o.hide_render = h
    # material final
    if nombre in bpy.data.materials:
        bpy.data.materials.remove(bpy.data.materials[nombre])
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    a = nt.nodes.new("ShaderNodeTexImage")
    a.image = ims["color"]
    nt.links.new(a.outputs[0], b.inputs["Base Color"])
    a = nt.nodes.new("ShaderNodeTexImage")
    a.image = ims["normal"]
    ims["normal"].colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = fuerza_n
    nt.links.new(a.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Metallic"].default_value = metalico
    b.inputs["Specular IOR Level"].default_value = especular
    for o in obs:
        T.poner(o, m)
    return m


def nuevo_material(nombre):
    """(material, atajos de nodos, principled) listo para poner color y normal procedurales."""
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    N = T._Nodos(m.node_tree)
    sal = N.nodo("ShaderNodeOutputMaterial")
    b = N.nodo("ShaderNodeBsdfPrincipled")
    N.nt.links.new(b.outputs[0], sal.inputs["Surface"])
    return m, N, b


def nodo_ao(N, distancia, muestras=24):
    a = N.nodo("ShaderNodeAmbientOcclusion", samples=muestras)
    a.inputs["Distance"].default_value = distancia
    return a.outputs["AO"]


# ------------------------------------------------------------------ exportar y medir
def exportar(obs, destino):
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    for o in obs:
        for a in [x.name for x in o.data.attributes if x.name in ("grumo", "veta", "tubo", "uv_sup", "Col")]:
            o.data.attributes.remove(o.data.attributes[a])
    for o in obs:
        o.data.name = o.name
        o.data.validate()
    seleccionar(obs)
    bpy.ops.export_scene.gltf(filepath=destino, export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
                              export_animations=False, export_normals=True, export_tangents=False, export_materials="EXPORT",
                              export_vertex_color="NONE", export_image_format="AUTO", export_extras=False)
    print("GLB ->", destino, "%.2f MB" % (os.path.getsize(destino) / 1e6))
    return informe(destino)


def informe(glb):
    """Lee el GLB tal cual (sin Blender): cajas en ejes de Godot, triángulos, materiales y texturas."""
    d = open(glb, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + n])
    for nd in g["nodes"]:
        if "mesh" not in nd:
            continue
        lo, hi, tris, mats = np.full(3, 1e9), np.full(3, -1e9), 0, []
        for p in g["meshes"][nd["mesh"]]["primitives"]:
            a = g["accessors"][p["attributes"]["POSITION"]]
            lo, hi = np.minimum(lo, a["min"]), np.maximum(hi, a["max"])
            t = g["accessors"][p["indices"]]["count"] // 3
            tris += t
            mats.append("%s(%d)" % (g["materials"][p["material"]]["name"], t))
        extra = {k: nd[k] for k in ("translation", "rotation", "scale") if k in nd}
        print("OBJETO %-13s tris %6d | X %.3f..%.3f Y %.3f..%.3f Z %.3f..%.3f | %s | %s"
              % (nd["name"], tris, lo[0], hi[0], lo[1], hi[1], lo[2], hi[2], " ".join(mats), extra or "origen 0,0,0"))
    for im in g.get("images", []):
        print("TEXTURA", im["name"], im["mimeType"], "%.0f KB" % (g["bufferViews"][im["bufferView"]]["byteLength"] / 1000))
    return g


# ------------------------------------------------------------------ ver (siempre el GLB ya exportado)
def abrir_glb(glb):
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=glb)
    return {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}


def suelo_plano(color, rug=0.95):
    ob = T._objeto("_suelo", np.array([(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], np.float32) - (0, 0, 0.001), np.array([[0, 1, 2, 3]]))
    m = bpy.data.materials.get("_suelo") or bpy.data.materials.new("_suelo")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = tuple(float(x) for x in T.lineal(T.hex_rgb(color))) + (1,)
    b.inputs["Roughness"].default_value = rug
    T.poner(ob, m)
    return ob


def ver(objetivo, az, el, ancho, w, h, luz="papel", perspectiva=None, centro=(0.5, 0.5), muestras=32):
    """Render (h, w, 3). ancho = unidades visibles a lo ancho en el objetivo; centro = dónde cae el objetivo en la imagen (0-1, y hacia
    abajo). luz: 'papel' (clara, para comparar con la lámina) o 'cueva' (la del juego: cálida y con poco relleno)."""
    sc = bpy.context.scene
    T._preparar("BLENDER_EEVEE", muestras)
    sc.render.film_transparent = False
    sc.eevee.use_raytracing = True
    bg = sc.world.node_tree.nodes["Background"]
    if luz == "papel":
        col, fza = T.lineal(T.hex_rgb("#fff4e6")), 0.70
        soles = (("_a", -30, 60, 2.1, (1.0, 0.96, 0.9), 6), ("_b", 60, 25, 0.5, (0.9, 0.93, 1.0), 30))
    else:
        col, fza = np.array([0.30, 0.22, 0.14]), 0.30
        soles = (("_a", -50, 52, 4.2, LUZ_CUEVA, 3), ("_b", 100, 35, 0.35, (1.0, 0.75, 0.5), 30))
    bg.inputs["Color"].default_value = tuple(float(x) for x in col) + (1,)
    bg.inputs["Strength"].default_value = fza
    for n in ("_a", "_b", "_sol_principal", "_sol_relleno", "_sol_contra"):
        if n in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[n])
    for n, a, e, f, c, ang in soles:
        o = bpy.data.objects.new(n, bpy.data.lights.new(n, "SUN"))
        sc.collection.objects.link(o)
        o.data.energy, o.data.color, o.data.angle = f, c, math.radians(ang)
        o.rotation_euler = (math.radians(90 - e), 0, math.radians(a))
    cam = bpy.data.objects.get("_cam")
    if cam is None:
        cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
        sc.collection.objects.link(cam)
    d, _, _ = T._base(az, el)
    cd = cam.data
    cd.sensor_fit, cd.sensor_width, cd.clip_start, cd.clip_end = "HORIZONTAL", 36, 0.01, 200
    dist = perspectiva or 12.0
    if perspectiva:
        cd.type, cd.lens = "PERSP", 36 * dist / ancho
    else:
        cd.type, cd.ortho_scale = "ORTHO", ancho
    cd.shift_x, cd.shift_y = 0.5 - centro[0], (centro[1] - 0.5) * h / w
    cam.location = tuple(np.array(objetivo, float) + d * dist)
    cam.rotation_euler = (math.radians(90 - el), 0, math.radians(az))
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    tmp = os.path.join(bpy.app.tempdir, "_ver_%d.png" % os.getpid())
    sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    a = T.cargar(tmp)[:, :, :3].copy()
    os.remove(tmp)
    return a


def con_rotulo(im, t, escala=2):
    b = np.ones((10 * escala + 6, im.shape[1], 3), np.float32)
    T.texto(b, 6, 4, t, (0, 0, 0), escala, None)
    return np.concatenate([b, im.astype(np.float32)], 0)


def fila(ims, sep=8):
    h = max(i.shape[0] for i in ims)
    out = []
    for i in ims:
        q = np.ones((h, i.shape[1], 3), np.float32)
        q[:i.shape[0]] = i
        out += [q, np.full((h, sep, 3), 0.2, np.float32)]
    return np.concatenate(out[:-1], 1)
