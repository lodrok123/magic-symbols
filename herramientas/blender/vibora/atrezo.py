# -*- coding: utf-8 -*-
"""Atrezo de las posturas de la lámina: la piedra plana y la tierra removida con el surco.

Todo es geometría sencilla con color de vértice. Las posiciones salen de señalar píxeles en el
recorte de la lámina y proyectarlos sobre el suelo con la cámara de la postura.
"""
import math
import os
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import poses


def _material(nombre, rugosidad=0.95):
    m = bpy.data.materials.get(nombre)
    if m:
        return m
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Specular IOR Level"].default_value = 0.0
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    nt.links.new(at.outputs["Color"], b.inputs["Base Color"])
    return m


def _objeto(nombre, verts, caras, colores, mat):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata(verts, [], caras)
    me.update()
    me.materials.append(mat)
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    datos = np.ones((len(verts), 4), np.float32)
    datos[:, :len(colores[0])] = colores
    col.data.foreach_set("color_srgb", datos.ravel())
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def borrar(obs):
    for ob in obs:
        me = ob.data
        bpy.data.objects.remove(ob)
        if me.users == 0:
            bpy.data.meshes.remove(me)


def _ruido(p, escala, semilla):
    return noise.noise(Vector(p) * escala + Vector((semilla * 3.7, semilla * 1.3, semilla * 2.1)))


def _color_piedra(p, base, veta, semilla):
    t = max(0.0, _ruido(p, 5.0, semilla + 5) - 0.2) * 1.4
    k = 1.07 + 0.13 * _ruido(p, 4.0, semilla) + 0.05 * _ruido(p, 12.0, semilla + 2)
    return [min(1.0, (b * (1 - t) + v * t) * k) for b, v in zip(base, veta)]


def _losa(nombre, contorno, z0, z1, base, veta, semilla, bisel=0.035):
    """Prisma irregular con canto redondeado, facetado y moteado."""
    bm = bmesh.new()
    abajo = [bm.verts.new((x, y, z0)) for x, y in contorno]
    arriba = [bm.verts.new((x, y, z1)) for x, y in contorno]
    n = len(contorno)
    bm.faces.new(abajo[::-1])
    bm.faces.new(arriba)
    for i in range(n):
        bm.faces.new((abajo[i], abajo[(i + 1) % n], arriba[(i + 1) % n], arriba[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bisel, segments=2, profile=0.6, affect="EDGES")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for _ in range(3):
        largas = [e for e in bm.edges if e.calc_length() > 0.05]
        if not largas:
            break
        bmesh.ops.subdivide_edges(bm, edges=largas, cuts=1)
        bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (0.009 * _ruido(v.co, 9.0, semilla) + 0.003 * _ruido(v.co, 23.0, semilla))
    bm.verts.ensure_lookup_table()
    verts = [v.co.copy() for v in bm.verts]
    caras = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return _objeto(nombre, verts, caras, [_color_piedra(v, base, veta, semilla) for v in verts], _material("Piedra"))


# ---------------------------------------------------------------- proyección
def _al_suelo(cam, px, py, z=0.0):
    d, r, u, C = poses.camara(cam)
    f = cam["esc"] * cam["dist"]
    rayo = -d + r * (px - cam["cx"]) / f - u * (py - cam["cy"]) / f
    t = (z - C[2]) / rayo[2]
    p = C + rayo * t
    return p, f / (-(p - C).dot(d))                   # punto y píxeles por unidad allí


def _material_piedra():
    """Color de vértice (tono de cada losa) con manchas amplias y un relieve suave."""
    m = bpy.data.materials.get("PiedraGrano")
    if m:
        return m
    m = bpy.data.materials.new("PiedraGrano")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.92
    b.inputs["Specular IOR Level"].default_value = 0.1
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    geo = nt.nodes.new("ShaderNodeNewGeometry")

    def ruido(escala, detalle=4.0):
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = escala
        n.inputs["Detail"].default_value = detalle
        n.inputs["Roughness"].default_value = 0.65
        nt.links.new(geo.outputs["Position"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def rango(entrada, a, b_, c, d):
        r = nt.nodes.new("ShaderNodeMapRange")
        r.clamp = True
        for k, v in zip(("From Min", "From Max", "To Min", "To Max"), (a, b_, c, d)):
            r.inputs[k].default_value = v
        nt.links.new(entrada, r.inputs["Value"])
        return r.outputs["Result"]

    def mezcla(tipo, a, b_, f=None):
        x = nt.nodes.new("ShaderNodeMix")
        x.data_type = "RGBA"
        x.blend_type = tipo
        x.inputs[0].default_value = 1.0
        if f is not None:
            nt.links.new(f, x.inputs[0])
        nt.links.new(a, x.inputs[6])
        if isinstance(b_, tuple):
            x.inputs[7].default_value = b_
        else:
            nt.links.new(b_, x.inputs[7])
        return x.outputs[2]

    col = mezcla("MULTIPLY", at.outputs["Color"], rango(ruido(7.0, 3.0), 0.40, 0.60, 0.92, 1.14))
    col = mezcla("MIX", col, (0.64, 0.45, 0.22, 1.0), rango(ruido(11.0, 3.0), 0.55, 0.66, 0.0, 0.38))   # manchas ocres
    nt.links.new(col, b.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.30
    bump.inputs["Distance"].default_value = 0.035
    nt.links.new(ruido(10.0, 1.0), bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def _recortar(poli, n, d):
    """Parte de un polígono 2D con p·n <= d."""
    res = []
    for i in range(len(poli)):
        a, b = poli[i], poli[(i + 1) % len(poli)]
        fa, fb = a.dot(n) - d, b.dot(n) - d
        if fa <= 0:
            res.append(a)
        if fa * fb < 0:
            res.append(a + (b - a) * (fa / (fa - fb)))
    return res


def _quebrar(poli, semilla, paso=0.09, fuerza=0.022):
    """Borde irregular: parte cada lado y lo desplaza con ruido (el mismo a ambos lados de una grieta)."""
    res = []
    for i in range(len(poli)):
        a, b = poli[i], poli[(i + 1) % len(poli)]
        n = max(int(np.linalg.norm(b - a) / paso), 1)
        for k in range(n):
            p = a + (b - a) * (k / n)
            q = (p[0], p[1], 0.0)
            res.append(p + np.array([_ruido(q, 5.5, 1), _ruido(q, 5.5, 2)]) * fuerza * 2)
    return res


def _sombrear(obs, T):
    """Sombra de contacto pintada en el color de las losas, alrededor de lo que apoya la víbora."""
    import esqueleto as esq
    pts, rad = [], []
    for i, n in enumerate(esq.NOMBRES_COL):
        j = np.array(esq.junta(n))
        g = np.linalg.norm(T[n][:3, 0])
        for t in (0.0, 0.33, 0.66, 1.0):
            pts.append((T[n] @ np.append(j + (0, t * esq.LARGOS[i], 0), 1))[:2])
            rad.append(poses.radio_en(min(esq.D_COL[i] + t * esq.LARGOS[i], 3.44)) * g)
    pts, rad = np.array(pts), np.array(rad)
    for ob in obs:
        co = np.array([v.co[:2] for v in ob.data.vertices])
        d = (np.linalg.norm(co[:, None] - pts[None], axis=2) - rad[None]).min(axis=1)
        k = np.clip(1 - d / 0.12, 0, 1)
        k = 1 - 0.36 * k * k * (3 - 2 * k)
        col = ob.data.color_attributes["Col"].data
        datos = np.empty(len(col) * 4, np.float32)
        col.foreach_get("color_srgb", datos)
        datos = datos.reshape(-1, 4)
        datos[:, :3] *= k[:, None].astype(np.float32)
        col.foreach_set("color_srgb", datos.ravel())


def piedra(datos, T=None):
    """Losa bajo la víbora enroscada: pocas piedras grandes e irregulares en tres alturas."""
    cam = datos["camara"]
    z_alto = -0.012
    # contorno exterior (px del recorte a 1600)
    fuera = [(40, 700), (60, 610), (170, 545), (260, 505), (420, 420), (900, 370), (1270, 415), (1420, 505),
             (1550, 545), (1580, 660), (1490, 760), (1370, 790), (1290, 860), (1060, 885), (960, 945),
             (720, 945), (640, 905), (500, 915), (380, 865), (220, 870), (40, 800)]
    pts = []
    for px, py in fuera:
        p, _ = _al_suelo(cam, px, py, z_alto - 0.09)
        pts.append(np.array([p[0], p[1]]))
    minimo, maximo = np.min(pts, axis=0), np.max(pts, axis=0)
    centro = (minimo + maximo) / 2
    medio = (maximo - minimo) / 2
    # semillas (fracción del semiancho y semifondo) y altura de la cara de arriba de cada piedra
    semillas = [(0.0, 0.05, 0.0), (-0.85, 0.05, -0.035), (-0.62, -0.62, -0.075), (-0.12, -0.86, -0.03),
                (0.42, -0.80, -0.085), (0.82, -0.38, -0.04), (0.86, 0.30, -0.07), (0.45, 0.82, -0.03),
                (-0.20, 0.84, -0.06), (-0.70, 0.55, -0.02)]
    S = [centro + medio * np.array(q[:2]) for q in semillas]
    base, veta = np.array((0.66, 0.575, 0.485)), np.array((0.71, 0.585, 0.43))
    obs = []
    for i, (p, q) in enumerate(zip(S, semillas)):
        poli = [np.array(v) for v in pts]
        for j, o in enumerate(S):
            if j != i and poli:
                n = (o - p) / np.linalg.norm(o - p)
                poli = _recortar(poli, n, float((p + o).dot(n)) / 2 - 0.003)     # rendija = grieta
        if len(poli) < 3:
            continue
        cont = [tuple(v) for v in _quebrar(poli, i)]
        tono = 0.9 + 0.2 * ((i * 0.618) % 1.0)
        ob = _losa("Laja_%d" % i, cont, -0.19, z_alto + q[2], tuple(base * tono), tuple(veta * tono), i, 0.03)
        ob.data.materials[0] = _material_piedra()
        obs.append(ob)
    obs.append(_losa("Laja_fondo", [tuple(centro + (v - centro) * 0.95) for v in pts], -0.2, -0.11,
                     (0.56, 0.47, 0.37), (0.60, 0.47, 0.33), 40, 0.02))
    if T is not None:
        _sombrear(obs, T)
    return obs


def _terron(centro, radio, aplaste, semilla):
    """Roca de tierra: icosfera recortada por planos al azar (facetas)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3 if radio < 0.075 else 4, radius=1.0)
    rng = np.random.default_rng(semilla)
    planos = [(Vector(v / np.linalg.norm(v)), 0.56 + 0.2 * rng.random()) for v in rng.normal(size=(16, 3))]
    for v in bm.verts:
        p = v.co.copy()
        for n, d in planos:
            e = p.dot(n) - d
            if e > 0:
                p -= n * e
        p *= 1 + 0.08 * _ruido(p, 1.4, semilla)                # poco ruido: las caras quedan planas
        v.co = p
    giro = Matrix.Rotation(rng.random() * 6.28, 3, "Z")
    estira = Vector((1.0 + 0.2 * rng.random(), 0.85 + 0.2 * rng.random(), aplaste))
    verts, colores = [], []
    tono = 0.9 + 0.2 * rng.random()
    for v in bm.verts:
        p = giro @ Vector((v.co.x * estira.x, v.co.y * estira.y, v.co.z * estira.z))
        q = Vector(centro) + p * radio
        k = tono * (1 + 0.24 * _ruido(q, 14.0, 7) + 0.16 * _ruido(q, 40.0, 8))
        k *= 0.70 + 0.44 * min(max((q.z - centro[2]) / radio + 0.45, 0.0), 1.0)      # sombra al pie, luz arriba
        verts.append(q)
        colores.append([min(1, c * k) for c in (0.585, 0.385, 0.275)])
    caras = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return _objeto("Terron", verts, caras, colores, _material("Tierra"))


# rocas señaladas en el dibujo: (x, y de la base en el recorte a 1600, ancho en px)
ROCAS = [
    (225, 478, 110), (178, 535, 105), (90, 672, 135), (232, 668, 165), (140, 725, 80), (262, 772, 135),
    (365, 668, 165), (385, 790, 135), (525, 752, 165), (610, 690, 150), (712, 620, 165), (690, 540, 110),
    (738, 585, 245), (805, 735, 215), (940, 640, 220), (1078, 590, 185), (665, 735, 105), (585, 610, 90),
    (470, 480, 95), (1180, 430, 110), (1262, 385, 100), (1095, 700, 80), (985, 782, 80), (650, 842, 105),
    (540, 800, 75), (828, 265, 90), (1372, 462, 70), (1482, 285, 55), (1240, 615, 60), (125, 815, 55),
    (1030, 160, 60), (942, 160, 50), (300, 520, 75), (430, 700, 90), (850, 665, 95), (1000, 520, 100),
]
# orillas del surco (px)
ORILLA_IZQ = [(300, 470), (500, 455), (660, 400), (780, 345), (880, 300), (960, 245), (1000, 175), (1080, 120),
              (1200, 110), (1330, 62), (1500, 28)]
ORILLA_DER = [(760, 700), (870, 560), (990, 500), (1150, 440), (1270, 355), (1390, 270), (1400, 200),
              (1420, 130), (1500, 80), (1560, 35)]
SURCO = [(420, 640, 210), (600, 545, 280), (850, 455, 280), (1040, 340, 250), (1170, 235, 210),
         (1230, 150, 150), (1360, 95, 110), (1540, 30, 30)]


# sección del surco: (posición a lo ancho en semianchos, altura en semianchos, tono, opacidad)
PERFIL = [(-1.02, -0.03, 0.95, 1.0), (-0.90, 0.26, 1.00, 1.0), (-0.66, 0.22, 0.88, 1.0),
          (-0.52, -0.02, 0.68, 1.0), (-0.36, -0.30, 0.52, 1.0), (-0.12, -0.42, 0.45, 1.0), (0.18, -0.40, 0.50, 1.0),
          (0.40, -0.26, 0.64, 1.0), (0.54, 0.00, 0.82, 1.0), (0.68, 0.22, 0.95, 1.0), (0.92, 0.26, 1.00, 1.0),
          (1.04, -0.03, 0.95, 1.0)]


def _traza(cam, t):
    """Punto y semiancho del surco en t (0 junto al cuerno, 1 al final)."""
    n = len(SURCO) - 1
    k = min(int(t * n), n - 1)
    f = t * n - k
    a, ka = _al_suelo(cam, SURCO[k][0], SURCO[k][1])
    b, kb = _al_suelo(cam, SURCO[k + 1][0], SURCO[k + 1][1])
    w = SURCO[k][2] / ka / 2 * (1 - f) + SURCO[k + 1][2] / kb / 2 * f
    tg = np.array(b - a)
    lado = np.array([tg[1], -tg[0], 0.0])
    return np.array(a) * (1 - f) + np.array(b) * f, w, lado / np.linalg.norm(lado)


def _surco(cam):
    """Canal de tierra: dos lomos levantados, paredes en sombra y fondo hundido."""
    n = 140
    xs = np.array([p[0] for p in PERFIL])
    finos = np.concatenate([np.linspace(a, b, 3, endpoint=False) for a, b in zip(xs, xs[1:])] + [xs[-1:]])
    m = len(finos) - 1
    verts, caras, cols = [], [], []
    for i in range(n + 1):
        t = i / n
        p, w, lado = _traza(cam, t)
        entra = min(1.0, 0.25 + t / 0.12)
        sale = min(1.0, (1 - t) / 0.22 + 0.06)
        for x in finos:
            h, tono, alfa = (float(np.interp(x, xs, [q[k] for q in PERFIL])) for k in (1, 2, 3))
            q = p + lado * x * w * (1 + 0.16 * _ruido(p + lado * x, 7.0, 3))
            q[2] = h * w * entra * sale + 0.22 * w * sale * _ruido(q, 13.0, 9) * min(alfa, 1) * (abs(x) < 1.2)
            k = tono * (1 + 0.28 * _ruido(q, 15.0, 4) + 0.2 * _ruido(q, 42.0, 5))
            k *= 1 + 0.7 * max(0.0, (t - 0.75) / 0.25)                # el final se aclara hacia la tierra suelta
            verts.append(Vector(q))
            cols.append([0.55 * k, 0.355 * k, 0.245 * k, alfa])        # opaco: translúcido se ve gris
    for i in range(n):
        for j in range(m):
            a = i * (m + 1) + j
            caras.append([a, a + 1, a + m + 2, a + m + 1])
    return _objeto("Surco", verts, caras, cols, _material("SurcoTierra"))


def _cuerno_suelto(cam, px, py, alto_px):
    """El cuerno de la malla, solo, plantado entre los terrones."""
    ob = bpy.data.objects["Vibora"]
    nuevo = ob.copy()
    nuevo.data = ob.data.copy()
    nuevo.parent = None
    nuevo.modifiers.clear()
    nuevo.hide_render = False
    bm = bmesh.new()
    bm.from_mesh(nuevo.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != 3], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(nuevo.data)
    bm.free()
    co = [v.co.copy() for v in nuevo.data.vertices]
    zmin = min(v.z for v in co)
    base = [v for v in co if v.z < zmin + 0.05]
    ancla = Vector((0, sum(v.y for v in base) / len(base), zmin))
    p, k = _al_suelo(cam, px, py)
    escala = (alto_px / k) / (max(v.z for v in co) - zmin)
    # la punta se curva hacia la derecha de la imagen, como en el dibujo (cabeza avanzando a la izquierda)
    M = Matrix.Translation(Vector(p) + Vector((0, 0, -0.22 * alto_px / k))) @ Matrix.Rotation(math.radians(-68), 4, "Z") \
        @ Matrix.Scale(escala, 4) @ Matrix.Translation(-ancla)
    nuevo.data.transform(M)
    nuevo.matrix_world = Matrix.Identity(4)
    bpy.context.scene.collection.objects.link(nuevo)
    return nuevo


def excavacion(datos):
    cam = datos["camara"]
    obs = [_surco(cam), _cuerno_suelto(cam, 405, 645, 430)]
    rng = np.random.default_rng(11)

    def pon(px, py, ancho, z, semilla, aplaste=0.78):
        p, k = _al_suelo(cam, px, py)
        r = ancho / k / 2.1
        obs.append(_terron((p[0], p[1], r * z), r, aplaste, semilla))

    # los grandes del montón, señalados en el dibujo, cada uno arropado por otros pequeños
    for i, (px, py, ancho) in enumerate(ROCAS):
        pon(px, py, ancho * 0.92, 0.45, 100 + i)
        for j in range(5 if i < 24 else 2):
            qx, qy = px + rng.normal() * ancho * 0.45, py + ancho * (0.1 + 0.16 * rng.random())
            if 300 < qx < 520 and qy < 610:            # que no tapen el cuerno
                continue
            pon(qx, qy, ancho * (0.22 + 0.2 * rng.random()), 0.45, 3000 + i * 8 + j, 0.75)
    # relleno menudo del montón de delante, para que no se vea el fondo entre piedras
    for i in range(170):
        px, py = 430 + rng.normal() * 190, 690 + rng.normal() * 52
        if 300 < px < 520 and py < 625:
            continue
        p, k = _al_suelo(cam, px, py)
        r = (14 + 22 * rng.random() ** 2) / k
        obs.append(_terron((p[0], p[1], r * 0.25), r, 0.72, 9000 + i))
    # collar de terrones que entierra la base del cuerno
    for i, (px, py, ancho) in enumerate([(300, 655, 105), (370, 690, 130), (450, 682, 115), (515, 650, 105),
                                         (545, 605, 95), (270, 610, 85), (420, 720, 100), (330, 720, 90),
                                         (490, 715, 90), (265, 665, 80)]):
        pon(px, py, ancho, 0.5, 4000 + i)
    # los dos bordes del surco: terrones amontonados sobre los lomos, sin huecos
    for lado_x in (-0.92, 0.92):
        t = 0.04
        while t < 0.99:
            p, w, lado = _traza(cam, t)
            tam = w * (0.46 - 0.14 * t)
            for capa in range(4):
                r = tam * (0.62 if capa == 0 else 0.22 + 0.22 * rng.random())
                x = lado_x + rng.normal() * (0.06 if capa == 0 else 0.2)
                q = p + lado * x * w + np.array([rng.normal(), rng.normal(), 0]) * tam * 0.25
                sx, sy = q[0], q[1]
                z = w * 0.22 + r * (0.35 if capa == 0 else 0.1)
                cerca = np.linalg.norm(q[:2] - np.array(_al_suelo(cam, 405, 560)[0][:2]))
                if cerca > 0.22:
                    obs.append(_terron((sx, sy, z), r, 0.75, int(rng.integers(1e6))))
            t += max(tam / np.linalg.norm(np.array(_traza(cam, 1.0)[0]) - np.array(_traza(cam, 0.0)[0])), 0.012) * 0.75
        # migas al pie de cada lomo
        for i in range(70):
            t = rng.random() * 0.96
            p, w, lado = _traza(cam, t)
            q = p + lado * (lado_x + np.sign(lado_x) * abs(rng.normal()) * 0.35) * w
            r = w * (0.04 + 0.09 * rng.random() ** 2)
            obs.append(_terron((q[0], q[1], r * 0.4), r, 0.7, 6000 + i + (lado_x > 0) * 100))
    # cascotes en el fondo del canal
    for i in range(45):
        t = 0.06 + rng.random() * 0.86
        p, w, lado = _traza(cam, t)
        q = p + lado * rng.normal() * 0.22 * w
        r = w * (0.05 + 0.1 * rng.random())
        obs.append(_terron((q[0], q[1], -0.36 * w + r * 0.4), r, 0.7, 8000 + i))
    # unas pocas piedrecillas sueltas
    for i in range(28):
        px, py = (420 + rng.normal() * 270, 735 + rng.normal() * 55) if i < 18 else \
                 (ORILLA_DER[i % 8][0] + 60 + rng.normal() * 40, ORILLA_DER[i % 8][1] + 45 + rng.normal() * 30)
        p, k = _al_suelo(cam, px, py)
        r = (7 + 15 * rng.random() ** 2) / k
        obs.append(_terron((p[0], p[1], r * 0.35), r, 0.7, 5000 + i))
    return obs
