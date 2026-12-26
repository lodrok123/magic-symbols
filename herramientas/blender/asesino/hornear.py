# -*- coding: utf-8 -*-
"""Horneado: de la escultura de alta (materiales procedurales de Cycles) a malla de juego con texturas.

    lanzar.ps1 herramientas\\blender\\asesino\\hornear.py -Argumentos "curva"      (o "recta")
    ... -Argumentos "curva sincomparar"   sin los renders alta|baja
    ... -Argumentos "curva detalle"       no hornea: compara de cerca la alta con el GLB ya exportado

Salida: output/asesino/juego/<nombre>.glb, texturas en output/asesino/juego/tex/, capturas/horneado_<nombre>.png.

Uso genérico (por datos), para el personaje:
    H.cocinar("asesino", [ {"nombre": "cara", "altas": ["Cara", "Cejas"], "tris": 2500, "peso": 1.6}, ... ], lado=2048)
Cada grupo = una pieza de baja. Claves: nombre, altas (nombres de objetos; los que lleven ob["pelusa"] solo se hornean),
tris, peso (densidad lineal de texel, 1 = normal), voxel (None = soldar y colapsar; número = unir antes por vóxel: solo
para piezas cerradas que se solapan), jaula (None = medida sola).
"""
import os
import sys
import math
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
import taller as T  # noqa: E402

JUEGO = os.path.join(T.SALIDA, "juego")
UVN = "UVMap"


# ------------------------------------------------------------------ malla de juego
def _tris_mundo(objetos):
    """Vértices (mundo) y triángulos de varios objetos juntos."""
    V, F, base = [], [], 0
    for o in objetos:
        co, _ = T._verts(o)
        me = o.data
        me.calc_loop_triangles()
        t = np.empty(len(me.loop_triangles) * 3, np.int32)
        me.loop_triangles.foreach_get("vertices", t)
        t = t.reshape(-1, 3)
        if np.linalg.det(np.array(o.matrix_world)[:3, :3]) < 0:
            t = t[:, ::-1]
        V.append(co)
        F.append(t + base)
        base += len(co)
    return np.vstack(V), np.vstack(F)


def _aplicar(ob):
    """Aplica los modificadores."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    vieja = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(vieja)


def _quitar_islas(ob, minimo_caras=20):
    """Borra las islas interiores (cavidades: volumen negativo) y las motas."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    visto, islas = set(), []
    for f in bm.faces:
        if f in visto:
            continue
        pila, isla = [f], []
        visto.add(f)
        while pila:
            g = pila.pop()
            isla.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in visto:
                        visto.add(h)
                        pila.append(h)
        islas.append(isla)
    fuera = []
    for isla in islas:
        vol = 0.0
        for f in isla:
            v = [l.vert.co for l in f.loops]
            for k in range(1, len(v) - 1):
                vol += v[0].dot(v[k].cross(v[k + 1])) / 6.0
        # una isla abierta (p. ej. tras quitar lo tapado) no es una cavidad aunque su volumen salga negativo
        cerrada = all(len(e.link_faces) > 1 for f in isla for e in f.edges)
        if len(islas) > 1 and ((vol < 0 and cerrada) or len(isla) < minimo_caras):
            fuera += isla
    if fuera:
        bmesh.ops.delete(bm, geom=fuera, context="FACES")
        bm.to_mesh(ob.data)
    bm.free()
    return len(islas), len(fuera)


def reducir(objeto, triangulos, nombre=None, voxel=None, soldar=1e-6, coleccion=None):
    """Malla de juego (objeto nuevo, transformación identidad, triangulada, sombreado suave) de uno o varios objetos.
    voxel: une por vóxel los sólidos solapados antes de decimar (quita lo interior). Sin él, suelda y colapsa."""
    objetos = objeto if isinstance(objeto, (list, tuple)) else [objeto]
    t0 = time.time()
    V, F = _tris_mundo(objetos)
    ob = T._objeto(nombre or objetos[0].name + "_baja", V, F, coleccion)
    if voxel:
        m = ob.modifiers.new("r", "REMESH")
        m.mode, m.voxel_size, m.adaptivity = "VOXEL", voxel, 0.0
        _aplicar(ob)
        islas, quitadas = _quitar_islas(ob)
    else:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=soldar)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=soldar)
        bm.to_mesh(ob.data)
        bm.free()
        islas, quitadas = _quitar_islas(ob, 4)
    ob.data.calc_loop_triangles()
    n = len(ob.data.loop_triangles)
    if n > triangulos:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = triangulos / n
        m.use_collapse_triangulate = True
        _aplicar(ob)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    for a in [a.name for a in ob.data.attributes if not a.is_required and not a.name.startswith(".")]:
        try:
            ob.data.attributes.remove(ob.data.attributes[a])
        except (KeyError, RuntimeError):
            pass
    ob.data.shade_smooth()
    ab, inv, vol = T.revisar(ob, False)
    print("BAJA %s: %d -> %d tris (islas %d, caras ocultas quitadas %d; abiertas %d, invertidas %d, vol %.1e) %.1f s"
          % (ob.name, n, len(ob.data.polygons), islas, quitadas, ab, inv, vol, time.time() - t0), flush=True)
    return ob


# ------------------------------------------------------------------ atlas
def _editar(objetos):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objetos:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")


def _uvs(ob):
    d = np.empty(len(ob.data.loops) * 2, np.float32)
    ob.data.uv_layers[UVN].uv.foreach_get("vector", d)
    return d.reshape(-1, 2)


def _raster(objetos, lado):
    """Cuántos triángulos cubren cada texel (fila 0 = v=0)."""
    n = np.zeros((lado, lado), np.int16)
    for o in objetos:
        t = _uvs(o).astype(np.float64).reshape(-1, 3, 2) * lado - 0.5
        for a, b, c in t:
            x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
            x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
            x0, y0 = max(x0, 0), max(y0, 0)
            x1, y1 = min(x1, lado - 1), min(y1, lado - 1)
            det = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if x1 < x0 or y1 < y0 or abs(det) < 1e-12:
                continue
            X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            u = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / det
            v = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / det
            n[y0:y1 + 1, x0:x1 + 1] += ((u > 1e-6) & (v > 1e-6) & (u + v < 1 - 1e-6))
    return n


def _solapan(a, b):
    """¿Se pisan dos triángulos 2D? (ejes separadores; tocarse por una arista no cuenta)."""
    for t in (a, b):
        for i in range(3):
            ex, ey = t[i - 2][0] - t[i][0], t[i - 2][1] - t[i][1]
            pa = [p[1] * ex - p[0] * ey for p in a]
            pb = [p[1] * ex - p[0] * ey for p in b]
            eps = 1e-4 * math.hypot(ex, ey) * 1e-2
            if max(pa) <= min(pb) + eps or max(pb) <= min(pa) + eps:
                return False
    return True


class _Carta:
    """Carta plana: eje fijo y rejilla para saber si una cara nueva pisaría a otra."""

    def __init__(self, eje, celda):
        self.eje = eje.normalized()
        self.x = self.eje.orthogonal().normalized()
        self.y = self.eje.cross(self.x)
        self.celda = celda
        self.rejilla = {}
        self.caras = []

    def proyectar(self, f):
        return [(v.co.dot(self.x), v.co.dot(self.y)) for v in f.verts]

    def _celdas(self, t):
        c = self.celda
        xs, ys = [p[0] for p in t], [p[1] for p in t]
        for i in range(int(min(xs) // c), int(max(xs) // c) + 1):
            for j in range(int(min(ys) // c), int(max(ys) // c) + 1):
                yield i, j

    def cabe(self, f, coseno):
        if f.normal.dot(self.eje) <= coseno:
            return False
        t = self.proyectar(f)
        vistos = set()
        for k in self._celdas(t):
            for i, u in self.rejilla.get(k, ()):
                if i not in vistos:
                    vistos.add(i)
                    if _solapan(t, u):
                        return False
        return True

    def meter(self, f):
        t = self.proyectar(f)
        self.caras.append(f.index)
        for k in self._celdas(t):
            self.rejilla.setdefault(k, []).append((f.index, t))


def _cartas(ob, angulo, peso_cara=None):
    """Trocea en cartas casi planas que no se pisan a sí mismas y proyecta cada una: UV en unidades de mundo, sin
    caras volteadas. Las motas se funden con una vecina si caben. Devuelve cuántas cartas."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    F = list(bm.faces)
    A = [f.calc_area() for f in F]
    vec = [[h.index for e in f.edges for h in e.link_faces if h is not f] for f in F]
    lim = math.cos(math.radians(angulo))
    celda = 2.0 * math.sqrt(sum(A) / max(len(F), 1))
    carta = [-1] * len(F)
    cartas = []
    for s0 in sorted(range(len(F)), key=lambda i: -A[i]):
        if carta[s0] >= 0:
            continue
        anillo = {s0, *vec[s0]}
        anillo |= {j for i in anillo for j in vec[i]}
        eje = Vector((0, 0, 0))
        for i in anillo:
            if carta[i] < 0 and F[i].normal.dot(F[s0].normal) > 0.5:
                eje += F[i].normal * A[i]
        if eje.length < 1e-9 or F[s0].normal.dot(eje.normalized()) <= lim:
            eje = F[s0].normal.copy()
        c = _Carta(eje, celda)
        k = len(cartas)
        cartas.append(c)
        c.meter(F[s0])
        carta[s0] = k
        pila, i0 = list(vec[s0]), 0
        while i0 < len(pila):  # en anchura: cartas compactas
            j = pila[i0]
            i0 += 1
            if carta[j] < 0 and c.cabe(F[j], lim):
                c.meter(F[j])
                carta[j] = k
                pila += vec[j]
    for _ in range(3):  # fundir cartas pequeñas
        for k in sorted(range(len(cartas)), key=lambda i: len(cartas[i].caras)):
            c = cartas[k]
            if not c.caras or len(c.caras) >= 12:
                continue
            pend = list(c.caras)
            avanzado = True
            while pend and avanzado:
                avanzado = False
                for i in list(pend):
                    for d in {carta[j] for j in vec[i]} - {k}:
                        if len(cartas[d].caras) >= len(pend) and cartas[d].cabe(F[i], 0.2):
                            cartas[d].meter(F[i])
                            carta[i] = d
                            pend.remove(i)
                            avanzado = True
                            break
            if len(pend) < len(c.caras):
                viejo = _Carta(c.eje, celda)
                for i in pend:
                    viejo.meter(F[i])
                cartas[k] = viejo
    uv = bm.loops.layers.uv[UVN]
    for c in cartas:
        k = 1.0
        if peso_cara is not None and c.caras:
            k = sum(peso_cara[i] * A[i] for i in c.caras) / max(sum(A[i] for i in c.caras), 1e-12)
        for i in c.caras:
            for lo in F[i].loops:
                lo[uv].uv = (lo.vert.co.dot(c.x) * k, lo.vert.co.dot(c.y) * k)
    bm.to_mesh(ob.data)
    bm.free()
    return sum(1 for c in cartas if c.caras)


def desplegar(objetos, lado=1024, margen=4, pesos=None, angulo=70):
    """Un atlas UV compartido. pesos: {nombre_objeto: densidad lineal} o lista. margen en píxeles."""
    t0 = time.time()
    if pesos is None:
        pesos = {}
    if isinstance(pesos, (list, tuple)):
        pesos = {o.name: p for o, p in zip(objetos, pesos)}
    islas = 0
    for o in objetos:
        while o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name=UVN)
        islas += _cartas(o, angulo)
        o.data.uv_layers[UVN].uv.foreach_set("vector", (_uvs(o) * pesos.get(o.name, 1.0)).astype(np.float32).ravel())
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    _editar(objetos)
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margen / lado, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    n = _raster(objetos, lado)
    st = {"islas": islas, "ocupacion": float((n > 0).mean()), "solapados": int((n > 1).sum())}
    print("ATLAS %d: %d islas, ocupado %.0f %%, texels solapados %d, %.1f s" %
          (lado, islas, st["ocupacion"] * 100, st["solapados"], time.time() - t0), flush=True)
    return st


# ------------------------------------------------------------------ horneado
def _jaula(baja, altas):
    """Cuánto hay que hinchar la baja para envolver la alta: percentil de lo que asoma por fuera (lo enterrado no
    cuenta)."""
    V, _ = _tris_mundo(altas)
    B, G = _tris_mundo([baja])
    bvh = BVHTree.FromPolygons(B.tolist(), G.tolist())
    d = []
    for p in V[::max(len(V) // 20000, 1)].tolist():
        loc, nor, _, dist = bvh.find_nearest(p)
        if dist < 0.01 and nor.dot(Vector(p) - loc) > 0:
            d.append(dist)
    d = np.percentile(d, 99.5) if d else 0.0
    return float(np.clip(d * 1.3 + 0.0004, 0.0008, 0.008))


def _socket(mat, nombre):
    """(fuente o valor) de una entrada del Principled del material."""
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    s = b.inputs[nombre]
    if s.is_linked:
        return s.links[0].from_socket
    v = s.default_value
    return float(v) if isinstance(v, (int, float)) else tuple(v)


def _cablear(materiales, canal, ganancia=None):
    """Conecta un Emission temporal a la salida de cada material con el canal pedido. Devuelve cómo deshacerlo."""
    hecho = []
    for m in materiales:
        nt = m.node_tree
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
        antes = sal.inputs["Surface"].links[0].from_socket if sal.inputs["Surface"].is_linked else None
        em = nt.nodes.new("ShaderNodeEmission")
        tmp = [em]

        def pon(sock, v):
            if isinstance(v, bpy.types.NodeSocket):
                nt.links.new(v, sock)
            else:
                sock.default_value = v

        em.inputs["Strength"].default_value = 1.0
        if canal == "color":
            k = ganancia(m) if ganancia else None
            if k is None:
                pon(em.inputs["Color"], _socket(m, "Base Color"))
            else:  # compensa lo que glTF pierde (sheen, subsurface)
                x = nt.nodes.new("ShaderNodeVectorMath")
                x.operation = "MULTIPLY"
                tmp.append(x)
                v = _socket(m, "Base Color")
                pon(x.inputs[0], v if isinstance(v, bpy.types.NodeSocket) else v[:3])
                x.inputs[1].default_value = tuple(k)
                nt.links.new(x.outputs[0], em.inputs["Color"])
        elif canal == "emision":
            pon(em.inputs["Color"], _socket(m, "Emission Color"))
            pon(em.inputs["Strength"], _socket(m, "Emission Strength"))
        elif canal == "rm":  # G = rugosidad, B = metal
            c = nt.nodes.new("ShaderNodeCombineColor")
            tmp.append(c)
            pon(c.inputs[1], _socket(m, "Roughness"))
            pon(c.inputs[2], _socket(m, "Metallic"))
            nt.links.new(c.outputs[0], em.inputs["Color"])
        else:  # cobertura
            em.inputs["Color"].default_value = (1, 1, 1, 1)
        nt.links.new(em.outputs[0], sal.inputs["Surface"])
        hecho.append((nt, sal, antes, tmp))
    return hecho


def _descablear(hecho):
    for nt, sal, antes, tmp in hecho:
        for n in tmp:
            nt.nodes.remove(n)
        if antes is not None:
            nt.links.new(antes, sal.inputs["Surface"])


def _rellenar(a, valido):
    """Rellena lo no válido desde los vecinos (pirámide): margen de sobra para los mipmaps."""
    lado = a.shape[0]
    pot = 1 << (lado - 1).bit_length()
    if pot != lado:  # la pirámide pide potencia de dos
        a = np.pad(a, ((0, pot - lado), (0, pot - lado), (0, 0)))
        valido = np.pad(valido, ((0, pot - lado), (0, pot - lado)))
    w = valido.astype(np.float32)[:, :, None]
    niveles = [(a * w, w)]
    while niveles[-1][0].shape[0] > 1:
        c, p = niveles[-1]
        h = c.shape[0] // 2
        c = c.reshape(h, 2, h, 2, -1).sum((1, 3))
        p = p.reshape(h, 2, h, 2, 1).sum((1, 3))
        k = np.minimum(p, 1) / np.maximum(p, 1e-8)
        niveles.append((c * k, np.minimum(p, 1)))
    out = niveles[-1][0] / np.maximum(niveles[-1][1], 1e-8)
    for c, p in niveles[-2::-1]:
        arriba = out.repeat(2, 0).repeat(2, 1)
        out = c + arriba * (1 - p)
    return out[:lado, :lado].astype(np.float32)


def _srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - 0.055).astype(np.float32)


def _guardar_img(ruta, rgb, calidad=93):
    """rgb (lado,lado,3) ya codificado, fila 0 = v=0. PNG o JPEG según la extensión."""
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_t", w, h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.dstack([rgb, np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.file_format = "JPEG" if ruta.lower().endswith(".jpg") else "PNG"
    im.filepath_raw = ruta
    im.save(quality=calidad)
    bpy.data.images.remove(im)


def hornear(altas, bajas, lado, salida, nombre="atlas", jaulas=None, muestras=48, ao_dist=0.02, ao_fuerza=0.5,
            doble_cara=False):
    """altas: lista paralela a bajas; cada elemento, los objetos (alta y pelusas) de los que recibe esa baja.
    Las bajas ya desplegadas. Escribe salida/<nombre>_{color.jpg,normal.png,orm.png,emision.jpg}, pone a todas las bajas
    el mismo material con esas texturas y devuelve {"color":ruta,..., "emision_fuerza":k}."""
    os.makedirs(salida, exist_ok=True)
    T._preparar(muestras)
    sc = bpy.context.scene
    sc.cycles.use_adaptive_sampling = False
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.use_clear = False
    bk.margin = 0
    bk.use_cage = False
    bk.normal_space = "TANGENT"
    sc.world.light_settings.distance = ao_dist
    rayos = ("visible_camera", "visible_diffuse", "visible_glossy", "visible_transmission", "visible_volume_scatter",
             "visible_shadow")
    for o in bajas:  # que la baja no tape a la alta (AO y Bevel de los materiales)
        for r in rayos:
            setattr(o, r, False)
    if jaulas is None:
        jaulas = [None] * len(bajas)
    jaulas = [j or _jaula(b, [a for a in al if not a.get("pelusa")]) for j, b, al in zip(jaulas, bajas, altas)]
    for i, al in enumerate(altas):
        if any(a.get("pelusa") for a in al):
            jaulas[i] = max(jaulas[i], 0.006)
    print("JAULAS " + " ".join("%s=%.4f" % (b.name, j) for b, j in zip(bajas, jaulas)), flush=True)

    mat = bpy.data.materials.new("_horneo")
    mat.use_nodes = True
    nodo = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = nodo
    for o in bajas:
        o.data.materials.clear()
        o.data.materials.append(mat)
    mats = list({s.material for al in altas for a in al for s in a.material_slots if s.material})

    buf = {}
    for canal in ("cobertura", "color", "emision", "rm", "ao", "normal"):
        t0 = time.time()
        img = bpy.data.images.new("_h_" + canal, lado, lado, alpha=True, float_buffer=True)
        img.colorspace_settings.name = "Non-Color"
        img.pixels.foreach_set(np.zeros(lado * lado * 4, np.float32))
        nodo.image = img
        deshacer = _cablear(mats, canal) if canal in ("cobertura", "color", "emision", "rm") else []
        sc.cycles.samples = {"cobertura": 1, "rm": 16, "ao": 96, "normal": 16}.get(canal, muestras)
        tipo = {"ao": "AO", "normal": "NORMAL"}.get(canal, "EMIT")
        for al, b, j in zip(altas, bajas, jaulas):
            bpy.ops.object.select_all(action="DESELECT")
            for a in al:
                a.select_set(True)
            b.select_set(True)
            bpy.context.view_layer.objects.active = b
            bpy.ops.object.bake(type=tipo, use_selected_to_active=True, use_clear=False, margin=0,
                                cage_extrusion=j, max_ray_distance=j * 3.0)
        _descablear(deshacer)
        d = np.empty(lado * lado * 4, np.float32)
        img.pixels.foreach_get(d)
        buf[canal] = d.reshape(lado, lado, 4)[:, :, :3].copy()
        bpy.data.images.remove(img)
        print("HORNEADO %s %.1f s" % (canal, time.time() - t0), flush=True)

    isla = _raster(bajas, lado) > 0
    acierto = buf["cobertura"][:, :, 0] > 0.5
    fallos = int((isla & ~acierto).sum())
    print("RAYOS sin acierto: %d de %d texels (%.2f %%)" % (fallos, isla.sum(), 100.0 * fallos / max(isla.sum(), 1)),
          flush=True)
    for k in ("color", "emision", "rm", "ao", "normal"):
        buf[k] = _rellenar(buf[k], acierto)

    fuerza = float(np.percentile(buf["emision"], 99.99))
    hay_emision = fuerza > 0.005
    fuerza = max(fuerza, 1.0)
    orm = buf["rm"].copy()
    orm[:, :, 0] = 1 - ao_fuerza * (1 - np.clip(buf["ao"][:, :, 0], 0, 1))
    n = buf["normal"] * 2 - 1
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    rutas = {k: os.path.join(salida, "%s_%s" % (nombre, v)) for k, v in
             (("color", "color.jpg"), ("normal", "normal.png"), ("orm", "orm.png"), ("emision", "emision.jpg"))}
    _guardar_img(rutas["color"], _srgb(buf["color"]))
    _guardar_img(rutas["normal"], (n * 0.5 + 0.5).astype(np.float32))
    _guardar_img(rutas["orm"], np.clip(orm, 0, 1))
    if hay_emision:
        _guardar_img(rutas["emision"], _srgb(buf["emision"] / fuerza), 95)
    else:
        del rutas["emision"]
    rutas["emision_fuerza"] = fuerza if hay_emision else 0.0

    final = material_atlas(nombre, rutas, doble_cara)
    for o in bajas:
        o.data.materials.clear()
        o.data.materials.append(final)
        for r in rayos:
            setattr(o, r, True)
    bpy.data.materials.remove(mat)
    return rutas


def material_atlas(nombre, rutas, doble_cara=False):
    """Material Principled con las texturas, en la forma que entiende el exportador glTF."""
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def tex(clave, color=False):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(rutas[clave])
        n.image.colorspace_settings.name = "sRGB" if color else "Non-Color"
        n.image.pack()
        return n.outputs["Color"]

    nt.links.new(tex("color", True), b.inputs["Base Color"])
    if "orm" in rutas:
        orm = tex("orm")
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(orm, sep.inputs[0])
        nt.links.new(sep.outputs[1], b.inputs["Roughness"])
        nt.links.new(sep.outputs[2], b.inputs["Metallic"])
        g = bpy.data.node_groups.get("glTF Material Output")
        if g is None:
            g = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
            g.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
        gn = nt.nodes.new("ShaderNodeGroup")
        gn.node_tree = g
        nt.links.new(sep.outputs[0], gn.inputs["Occlusion"])
    else:
        b.inputs["Roughness"].default_value = 0.85
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.uv_map = UVN
    nt.links.new(tex("normal"), nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    if "emision" in rutas:
        nt.links.new(tex("emision", True), b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = rutas["emision_fuerza"]
    b.inputs["Specular IOR Level"].default_value = 0.5
    m.use_backface_culling = not doble_cara  # piezas cerradas: en el glTF, una sola cara
    return m


# ------------------------------------------------------------------ salida y comprobación
def exportar(objetos, ruta, nombre=None):
    """Une las bajas (mismo material) en una malla y escribe el GLB con las texturas dentro. Devuelve el objeto."""
    nombre = nombre or os.path.splitext(os.path.basename(ruta))[0]
    bpy.ops.object.select_all(action="DESELECT")
    ob = T.juntar(nombre, list(objetos))
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_yup=True,
                              export_image_format="AUTO", export_tangents=True, export_normals=True,
                              export_materials="EXPORT", export_animations=False, export_apply=False)
    ob.data.calc_loop_triangles()
    print("GLB %s: %d tris, %d vertices, %.0f KB" % (ruta, len(ob.data.loop_triangles), len(ob.data.vertices),
                                                    os.path.getsize(ruta) / 1024), flush=True)
    return ob


def comparar_baja(altas, bajas, salida, vistas=((0, 0), (40, 12), (90, 0), (180, 0)), ancho=None, objetivo=None,
                  h=1100, muestras=24, alto=None):
    """PNG con alta | baja por cada vista (azimut, elevación), misma cámara y luz. altas y bajas: listas de objetos."""
    V, _ = _tris_mundo(bajas)
    lo, hi = V.min(0), V.max(0)
    if objetivo is None:
        objetivo = (lo + hi) / 2
    if ancho is None:
        ancho = float(max(hi[0] - lo[0], hi[1] - lo[1])) * 1.3
    w = max(int(h * ancho / (alto or (hi[2] - lo[2]) * 1.08)), 200)
    todos = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    previo = {o.name: o.hide_render for o in todos}
    imgs = []
    for az, el in vistas:
        for grupo in (altas, bajas):
            for o in todos:
                o.hide_render = o not in grupo
            imgs.append(T.render_libre(tuple(objetivo), az, el, ancho, w, h, muestras=muestras))
            imgs.append(np.full((h, 4, 3), 0.75, np.float32))
        imgs[-1] = np.full((h, 14, 3), 0.15, np.float32)
    for o in todos:
        o.hide_render = previo[o.name]
    ruta = T._ruta(salida)
    T.guardar(ruta, np.concatenate(imgs[:-1], axis=1))
    print("COMPARA ->", ruta, flush=True)
    return ruta


def reimportar(ruta):
    """Escena nueva con el GLB: imprime medidas (en ejes de Godot), triángulos, materiales y texturas."""
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=ruta)
    mallas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    V, F = _tris_mundo(mallas)
    G = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1)  # Blender -> glTF/Godot
    print("REIMPORTADO %d malla(s), %d tris, %d materiales; Godot min %s max %s"
          % (len(mallas), len(F), len(bpy.data.materials), np.round(G.min(0), 4).tolist(), np.round(G.max(0), 4).tolist()))
    print("REIMPORTADO texturas: " + ", ".join("%s %dx%d %s" % (i.name, i.size[0], i.size[1], i.file_format)
                                              for i in bpy.data.images if i.size[0]), flush=True)
    return mallas


def cocinar(nombre, grupos, lado=1024, margen=4, muestras=48, comparar=True, vistas=((0, 0), (40, 12), (90, 0), (180, 0)),
            salida=JUEGO, doble_cara=False):
    """Proceso completo por datos sobre los objetos ya cargados en la escena. Devuelve la ruta del GLB."""
    t0 = time.time()
    altas, bajas, pesos, jaulas = [], [], [], []
    for g in grupos:
        al = [bpy.data.objects[n] for n in g["altas"]]
        solidas = [a for a in al if not a.get("pelusa")]
        b = reducir(solidas, g["tris"], "baja_" + g["nombre"], voxel=g.get("voxel"))
        altas.append(al)
        bajas.append(b)
        pesos.append(g.get("peso", 1.0))
        jaulas.append(g.get("jaula"))
    desplegar(bajas, lado, margen, pesos)
    hornear(altas, bajas, lado, os.path.join(salida, "tex"), nombre, jaulas, muestras, doble_cara=doble_cara)
    ruta = os.path.join(salida, nombre + ".glb")
    baja = exportar(bajas, ruta, nombre)
    if comparar:
        comparar_baja([a for al in altas for a in al], [baja], "horneado_" + nombre, vistas)
    reimportar(ruta)
    print("TIEMPO total %s: %.1f s" % (nombre, time.time() - t0), flush=True)
    return ruta


# ------------------------------------------------------------------ dagas
def detalle_daga(cual):
    """De cerca: alta | GLB reimportado, en el mango y en la hoja."""
    cargar_daga(cual)
    altas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.import_scene.gltf(filepath=os.path.join(JUEGO, "daga_asesino_%s.glb" % cual))
    baja = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    for zona, z, ancho, alto in (("mango", 0.02, 0.19, 0.24), ("hoja", 0.23, 0.19, 0.24), ("punta", 0.39, 0.12, 0.16)):
        comparar_baja(altas, baja, "horneado_daga_asesino_%s_%s" % (cual, zona),
                      vistas=((0, 0), (40, 12), (90, 0), (215, -10)), ancho=ancho, alto=alto, objetivo=(0, 0, z), h=800)



def _grupos_daga(n):
    g = lambda nombre, altas, tris, voxel, peso=1.0: {"nombre": nombre, "altas": [a + "_" + n for a in altas],  # noqa: E731
                                                      "tris": tris, "voxel": voxel, "peso": peso}
    return [g("hoja", ["Hoja", "Veneno", "Runa"], 2600, 0.0006, 1.25),
            g("empunadura", ["Empunadura"], 1900, 0.0008),
            g("guarda", ["Guarda"], 800, 0.0008),
            g("tira", ["Tira"], 250, 0.0006),
            g("pomo", ["Pomo"], 500, 0.0008),
            g("cola", ["Cola"], 1200, 0.0006)]


def cargar_daga(cual):
    """Escena nueva con la daga de alta, ya en la orientación de juego."""
    T.nueva()
    T.cargar_partes(["daga_" + cual])
    # del .blend (hoja +Y, cara +Z) a Blender Z-arriba: en el glTF/Godot queda como en el .blend (hoja +Y, plano XY)
    R = Matrix.Rotation(math.radians(90), 4, "X")
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.matrix_world = R @ o.matrix_world
    bpy.context.view_layer.update()


def daga(cual, comparar=True):
    cargar_daga(cual)
    return cocinar("daga_asesino_" + cual, _grupos_daga(cual), lado=1024, comparar=comparar)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for c in ("curva", "recta"):
        if c in args:
            if "detalle" in args:
                detalle_daga(c)
            else:
                daga(c, "sincomparar" not in args)
