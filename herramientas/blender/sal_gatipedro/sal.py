# -*- coding: utf-8 -*-
r"""LA SAL DEL GATIPEDRO (lámina docs/conceptos/gatipedro/laminas/02_Sal.png, recortes 02_01 y 02_06).

QUÉ LA HACE SER ESTA Y NO OTRA: un cono de CANTOS blancos gordos y redondeados, encajados como adoquines, con uno grande de cima y
la silueta a escalones; la fila de abajo son cantos sueltos, separados, apoyados en la piedra. Va sobre una losa baja, casi negra y
sin labio, cuyo canto está partido en bloques grandes con la arista de arriba gastada. No es un cuenco, ni nieve, ni cubitos.

  herramientas\blender\comun\lanzar.ps1 herramientas\blender\sal_gatipedro\sal.py                     -> output\sal_gatipedro\sal_gatipedro.glb
  ... -Argumentos "final"                                                                             -> además arte\modelos\sal_gatipedro.glb
Borrador: $env:TALLER_CALIDAD=2. Vistas: ver_sal.py. Medidas con el ancho de la losa = 1.
"""
import math
import os
import shutil
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hornear as H  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402

T = H.T
FINAL = "final" in sys.argv
CARPETA = H.ruta("output", "sal_gatipedro", "tex", "x")[:-2]
GLB = H.ruta("output", "sal_gatipedro", "sal_gatipedro.glb")

ALTO_LOSA = 0.11
LADO_RAYA = 2.3


# ------------------------------------------------------------------ losa
def contorno_losa():
    """Radio de la losa por ángulo: polígono irregular de esquinas redondas. Devuelve la función y los cortes del canto."""
    rnd = np.random.RandomState(11)
    n = 15
    cortes = (np.arange(n) + rnd.uniform(-0.28, 0.28, n)) / n * 2 * math.pi - math.pi / 2 + 0.17
    centros = (cortes + np.roll(cortes, -1) + np.where(np.arange(n) == n - 1, 2 * math.pi, 0)) / 2
    h = rnd.uniform(0.480, 0.508, n)
    abre = np.where(np.arange(n) % 3 == 1, 1.0, rnd.uniform(0.15, 0.5, n))             # una de cada tres grietas se abre en muesca
    return cortes, centros, h, rnd.uniform(-0.75, 0.75, n), rnd.uniform(0.013, 0.025, n), abre


def losa():
    cortes, centros, h, sesgo, bisel, abre = contorno_losa()
    N = np.stack([np.cos(centros), np.sin(centros)], 1).astype(np.float32)

    def f(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        lados = p[:, :2] @ N.T - h[None, :].astype(np.float32)
        r = np.sqrt(x * x + y * y)
        k = lados.argmax(1)
        d_lado = T._norma(np.maximum(lados + 0.05, 0)) - 0.05                    # esquinas en planta, redondas
        panza = 0.020 * (1 - ((z - 0.045) / 0.065) ** 2)                         # el canto abomba un poco, como un canto rodado partido
        d_lado = d_lado - panza + 0.004 * T.ruido(p, 9, 2, 3)
        arriba = z - ALTO_LOSA + 0.0035 * (T.ruido(p, 7, 3, 5) + 1) * T.suave(r, 0.52, 0.3) + 0.006 * T.suave(r, 0.3, 0.5)
        d = T.inter_s(d_lado, arriba, 0.007)
        # arista gastada, distinta en cada bloque y ondulada
        d = T.inter_s(d, (d_lado + arriba + bisel[k].astype(np.float32) + 0.010 * T.ruido(p, 13, 2, 8)) * 0.707, 0.005)
        d = np.maximum(d, -z)
        # grietas entre bloques: inclinadas, finas abajo y abiertas en V al llegar a la arista
        ang = np.arctan2(y, x)
        for c, s, ab in zip(cortes, sesgo, abre):
            t = np.angle(np.exp(1j * (ang - c))).astype(np.float32) * 0.5 - s * (z - 0.05) + 0.006 * T.ruido(p, 24, 1, 2)
            ancho = 0.005 + 0.052 * ab * T.suave(z, 0.060, 0.112) ** 1.5
            fondo = 0.022 + 0.020 * ab * T.suave(z, 0.06, 0.10)
            surco = np.maximum((np.abs(t) - ancho) * 0.8, -(d_lado + fondo))
            d = T.resta_s(d, surco.astype(np.float32), 0.004)
        return d.astype(np.float32)

    alta = T.malla_sdf("LosaAlta", f, (-.56, -.56, -.01), (.56, .56, .14), voxel=0.0035, suavizar=1, margen=2.2)
    baja = alta.copy()
    baja.data = alta.data.copy()
    baja.name = "Losa"
    bpy.context.scene.collection.objects.link(baja)
    H.diezmar(baja, 4200)
    import bmesh                                                                   # la cara de abajo no se ve nunca
    bm = bmesh.new()
    bm.from_mesh(baja.data)
    bmesh.ops.delete(bm, geom=[c for c in bm.faces if c.normal.z < -0.9 and c.calc_center_median().z < 0.004], context="FACES")
    bm.to_mesh(baja.data)
    bm.free()
    return alta, baja


# ------------------------------------------------------------------ montón
def perfil(z):
    """Semiancho del cono a la altura z sobre la losa. Más estrecho que la silueta del recorte: los cantos sobresalen de él."""
    return np.interp(z, [0.0, 0.07, 0.13, 0.20, 0.26], [0.285, 0.222, 0.148, 0.072, 0.02])


def monton():
    rnd = np.random.RandomState(5)
    g = [H.Grumo((0.0, 0.0, ALTO_LOSA + 0.197), 0.051, rnd, chato=1.0)]            # la cima, el más grande y el más blanco
    g[0].tono = 1.0
    # (altura del centro, cuántos, radio medio)
    for z, n, r in ((0.156, 5, 0.043), (0.118, 9, 0.046), (0.078, 13, 0.047), (0.043, 17, 0.045)):
        a0 = rnd.rand() * 6.28
        for i in range(n):
            a = a0 + (i + rnd.uniform(-0.2, 0.2)) / n * 2 * math.pi
            zz = z + rnd.uniform(-0.014, 0.014)
            rr = r * rnd.uniform(0.86, 1.14)
            q = perfil(zz) - rr * (0.55 if z < 0.15 else 0.95)                      # los de arriba, arrimados a la cima
            g.append(H.Grumo((q * math.cos(a), q * math.sin(a), ALTO_LOSA + zz), rr, rnd))
    for i in range(4):                                                              # relleno bajo la cima, para que no quede un hueco negro
        a = i / 4 * 2 * math.pi - 1.2
        g.append(H.Grumo((0.040 * math.cos(a), 0.040 * math.sin(a), ALTO_LOSA + 0.157), 0.040, rnd))
    n = 16                                                                          # la fila de abajo: cantos sueltos con hueco entre ellos
    for i in range(n):
        a = (i + rnd.uniform(-0.22, 0.22)) / n * 2 * math.pi
        rr = 0.040 * rnd.uniform(0.78, 1.2)
        q = 0.266 + rnd.uniform(-0.010, 0.014)
        g.append(H.Grumo((q * math.cos(a), q * math.sin(a), ALTO_LOSA + rr * 0.72), rr, rnd, chato=0.9))

    def dentro_nucleo(p):                                                           # lo que queda dentro del cono no se ve
        z = p[:, 2] - ALTO_LOSA
        return np.hypot(p[:, 0], p[:, 1]) < perfil(z) - 0.085

    ob = H.malla_grumos("Monton", g, 3, ALTO_LOSA - 0.004, dentro_nucleo)
    nucleo = T.superficie("nucleo", lambda u, v: np.stack([
        np.cos(u * 2 * math.pi) * np.maximum(perfil(v * 0.18) - 0.060, 0.01), np.sin(u * 2 * math.pi) * np.maximum(perfil(v * 0.18) - 0.060, 0.01),
        ALTO_LOSA - 0.003 + v * 0.18], 1), 24, 6, cerrada_u=True)
    H.vec_attr(nucleo, "grumo", np.tile([0.3, 0.3, 0.05], (len(nucleo.data.vertices), 1)))
    H.triangular(nucleo)
    return T.juntar("Monton", [ob, nucleo])


def sueltos():
    """Los del recorte, uno a uno: (x, y) con el ancho de la losa = 1, radio y si está aplastado."""
    rnd = np.random.RandomState(21)
    lista = [(-0.585, -0.27, .040, .8), (-0.375, -0.545, .041, 1), (-0.475, -0.475, .024, .6), (-0.515, -0.50, .021, .55),
             (0.305, -0.565, .038, 1), (0.40, -0.52, .018, .5), (0.455, -0.475, .022, .55), (0.535, -0.33, .020, .7),
             (0.60, -0.245, .046, 1), (0.755, -0.20, .021, .8),
             (-0.27, 0.565, .036, 1), (0.36, 0.50, .026, .8), (0.55, 0.30, .034, 1)]     # estos tres no salen en la lámina: es la espalda
    g = [H.Grumo((x, y, r * 0.68 * c), r, rnd, chato=c) for x, y, r, c in lista]
    return H.malla_grumos("Sueltos", g, 3, 0.0)


# ------------------------------------------------------------------ raya
def eje_raya(x):
    return 0.022 * np.sin(x * 3.1 + 0.6) + 0.012 * np.sin(x * 8.3)


def raya():
    rnd = np.random.RandomState(33)
    g, m = [], LADO_RAYA / 2

    def pon(x, dy, z, r, chato=1.0):
        x = float(np.clip(x, -m + r * 1.08, m - r * 1.08))
        g.append(H.Grumo((x, eje_raya(x) + dy, z), r, rnd, chato=chato))

    x = -m
    while x < m + 0.02:                                                             # lomo
        r = rnd.uniform(0.036, 0.054)
        pon(x, rnd.uniform(-0.018, 0.018), r * rnd.uniform(0.85, 1.25), r)
        x += r * 1.45
    for lado in (-1, 1):                                                            # faldas
        x = -m + rnd.uniform(0, 0.03)
        while x < m + 0.02:
            r = rnd.uniform(0.026, 0.045)
            pon(x, lado * rnd.uniform(0.052, 0.080), r * 0.72, r, 0.92)
            x += r * rnd.uniform(1.5, 2.3)
    for i in range(46):                                                             # los que se han ido rodando
        r = 0.010 + 0.020 * rnd.rand() ** 1.7
        pon(rnd.uniform(-m, m), rnd.choice((-1, 1)) * (0.115 + abs(rnd.normal(0, 0.055))), r * 0.7, r, 0.85)
    return H.malla_grumos("Raya", g, 2, 0.0)


# ------------------------------------------------------------------ diluidas: la misma sal, deshecha en pasta
def bultos(pts):
    """Altura de los grumos a medio deshacer, fundidos entre sí. pts: [(x, y, radio, alto)]."""
    B = np.array(pts, np.float32)

    def alto(x, y):
        s = np.zeros(len(x), np.float32)
        for bx, by, br, bh in B:
            d2 = ((x - bx) ** 2 + (y - by) ** 2) / (br * br)
            s += (bh * np.clip(1 - d2, 0, None) ** 0.75) ** 4
        return s ** 0.25
    return alto


def monton_diluido():
    rnd = np.random.RandomState(8)
    pts = []
    for n, q in ((1, 0.0), (5, 0.085), (10, 0.165), (15, 0.235)):
        for i in range(n):
            a = (i + rnd.uniform(-0.3, 0.3)) / n * 6.283 + q * 9
            qq = q + rnd.uniform(-0.02, 0.02)
            pts.append((qq * math.cos(a), qq * math.sin(a), rnd.uniform(0.042, 0.062), rnd.uniform(0.008, 0.034)))
    alto = bultos(pts)
    alturas = []

    def borde(a):
        r = 0.318 + 0.012 * np.sin(5 * a + 1) + 0.009 * np.sin(9 * a + 2) + 0.005 * np.sin(17 * a)
        for c, l, w in ((-1.75, 0.075, 0.26), (-0.35, 0.035, 0.34), (0.75, 0.050, 0.22), (2.15, 0.030, 0.36), (3.35, 0.055, 0.24)):  # se escurre hacia el canto
            r = r + l * np.exp(-(np.angle(np.exp(1j * (a - c))) / w) ** 2)
        return r

    def f(u, v):
        a = -u * 2 * math.pi
        t = np.sin((1 - v) * math.pi / 2)                                             # anillos más juntos en el borde, que es donde dobla
        q = borde(a) * t
        x, y = q * np.cos(a), q * np.sin(a)
        canto = np.sqrt(np.clip(1 - t ** 10, 0, 1))                                 # el borde baja redondo hasta la piedra
        p = np.stack([x, y, 0 * x], 1).astype(np.float32)
        lomo = 0.046 * T.suave(q, 0.30, 0.02)                                         # montón vencido: bajo y ancho
        z = 0.011 + lomo + alto(x, y) * T.suave(t, 0.97, 0.80) + 0.002 * T.ruido(p, 22, 2, 4)
        alturas.append(canto * z)
        return np.stack([x, y, ALTO_LOSA - 0.007 + canto * z], 1)
    ob = T.superficie("MontonDiluido", f, 144, 44, cerrada_u=True)
    H.vec_attr(ob, "grumo", np.stack([alturas[-1]] * 3, 1))
    return ob


def raya_diluida():
    rnd = np.random.RandomState(9)
    m = LADO_RAYA / 2
    pts, x = [], -m
    while x < m:                                                                     # los mismos cantos de la raya, hundidos
        r = rnd.uniform(0.040, 0.060)
        pts.append((x, eje_raya(x) + rnd.uniform(-0.03, 0.03), r, rnd.uniform(0.012, 0.034)))
        for lado in (-1, 1):
            if rnd.rand() < 0.75:
                pts.append((x + rnd.uniform(-0.03, 0.03), eje_raya(x) + lado * rnd.uniform(0.05, 0.085), rnd.uniform(0.03, 0.045), rnd.uniform(0.006, 0.022)))
        x += r * 1.35
    alto = bultos(pts)

    def ancho(x, lado):
        p = np.stack([x, 0 * x + lado * 3, 0 * x], 1).astype(np.float32)
        return 0.112 + 0.050 * T.ruido(p, 4.5, 2, 6) + 0.010 * T.ruido(p, 14, 1, 7)

    def f(u, v):
        x = (u - 0.5) * LADO_RAYA
        s = np.sin((v * 2 - 1) * math.pi / 2)
        w = np.where(s < 0, ancho(x, -1), ancho(x, 1))
        y = eje_raya(x) + s * w
        p = np.stack([x, y, 0 * x], 1).astype(np.float32)
        z = 0.009 + 0.012 * T.suave(np.abs(s), 0.85, 0.1) + alto(x, y) * T.suave(np.abs(s), 0.97, 0.72) + 0.002 * T.ruido(p, 20, 2, 4)
        z = np.sqrt(np.clip(1 - np.abs(s) ** 8, 0, 1)) * z
        alturas.append(z)
        return np.stack([x, y, -0.004 + z], 1)
    alturas = []
    ob = T.superficie("RayaDiluida", f, 240, 28)
    H.vec_attr(ob, "grumo", np.stack([alturas[-1]] * 3, 1))
    return ob

# ------------------------------------------------------------------ materiales de partida (los que se hornean)
def mat_sal():
    m, N, b = H.nuevo_material("_sal")
    p = N.nodo("ShaderNodeNewGeometry").outputs["Position"]
    at = N.nodo("ShaderNodeAttribute", attribute_name="grumo").outputs["Vector"]
    sep = N.nodo("ShaderNodeSeparateXYZ")
    N.pon(sep.inputs[0], at)
    col = N.mezcla(T._lin4("#efe8e6"), T._lin4("#fffcfa"), N.rango(sep.outputs[0], 0.0, 0.6))      # cada canto, su blanco
    col = N.por(col, N.rango(N.ruido(p, 38, 3), 0.35, 0.65, 0.94, 1.0))
    fino, largo = H.nodo_ao(N, 0.030), H.nodo_ao(N, 0.11)
    col = N.mezcla(T._lin4("#cdc3c0"), col, N.rango(largo, 0.05, 0.70))
    col = N.mezcla(T._lin4("#94878a"), col, N.rango(fino, 0.10, 0.55))                               # la juntura
    N.pon(b.inputs["Base Color"], col)
    grano = N.ruido(p, 150, 2)
    N.pon(b.inputs["Normal"], N.relieve(N.ruido(p, 45, 2), 0.004, N.relieve(grano, 0.0012, None, 0.6), 0.5))
    return m


def mat_diluida():
    m, N, b = H.nuevo_material("_diluida")
    p = N.nodo("ShaderNodeNewGeometry").outputs["Position"]
    alt = N.nodo("ShaderNodeSeparateXYZ")
    N.pon(alt.inputs[0], N.nodo("ShaderNodeAttribute", attribute_name="grumo").outputs["Vector"])     # x = altura sobre su apoyo
    pasta = N.rango(N.math("ADD", alt.outputs[0], N.math("MULTIPLY", N.math("SUBTRACT", N.ruido(p, 26, 3), 0.5), 0.02)), 0.012, 0.034)
    col = N.mezcla(T._lin4("#4d545c"), T._lin4("#989da3"), pasta)                                     # película de agua abajo, pasta en los bultos
    col = N.por(col, N.rango(H.nodo_ao(N, 0.04), 0.4, 0.9, 0.62, 1.0))
    col = N.por(col, N.rango(N.ruido(p, 30, 4), 0.3, 0.7, 0.88, 1.08))
    motas = N.rango(N.voronoi(p, 75), 0.10, 0.24, 0.65, 0.0)                                         # granos que aún no se han deshecho
    motas = N.math("MULTIPLY", motas, N.rango(N.ruido(p, 14), 0.48, 0.62))
    col = N.mezcla(col, T._lin4("#c4c3c1"), motas)
    N.pon(b.inputs["Base Color"], col)
    N.pon(b.inputs["Normal"], N.relieve(N.ruido(p, 26, 1), 0.008, None, 0.5))
    return m


def mat_piedra():
    m, N, b = H.nuevo_material("_piedra")
    g = N.nodo("ShaderNodeNewGeometry")
    p = g.outputs["Position"]
    sep = N.nodo("ShaderNodeSeparateXYZ")
    N.pon(sep.inputs[0], g.outputs["Normal"])
    col = N.mezcla(T._lin4("#393330"), T._lin4("#4d4744"), N.rango(sep.outputs[2], 0.35, 0.9))
    col = N.por(col, N.rango(N.ruido(p, 11, 4, 0.6), 0.3, 0.7, 0.80, 1.16))
    col = N.por(col, N.rango(N.ruido(p, 90, 2), 0.3, 0.7, 0.92, 1.08))
    ao = H.nodo_ao(N, 0.035)
    # arista gastada: el bisel de arriba es piedra más clara (es desgaste, no luz: va por la inclinación de la cara, igual por los cuatro lados)
    nz = N.math("ADD", sep.outputs[2], N.math("MULTIPLY", N.math("SUBTRACT", N.ruido(p, 40, 3), 0.5), 0.25))
    pz = N.nodo("ShaderNodeSeparateXYZ")
    N.pon(pz.inputs[0], p)
    gasto = N.math("MULTIPLY", N.rango(nz, 0.42, 0.70), N.rango(nz, 0.76, 0.96, 1.0, 0.0))
    gasto = N.math("MULTIPLY", gasto, N.math("MULTIPLY", N.rango(pz.outputs[2], 0.045, 0.07), N.rango(ao, 0.45, 0.75)))
    col = N.mezcla(col, T._lin4("#857a74"), N.math("MULTIPLY", gasto, N.rango(N.ruido(p, 9, 3), 0.35, 0.65, 0.30, 0.95)))
    col = N.mezcla(T._lin4("#1b1715"), col, N.rango(ao, 0.25, 0.80))
    N.pon(b.inputs["Base Color"], col)
    N.pon(b.inputs["Normal"], N.relieve(N.ruido(p, 30, 4, 0.6), 0.006, None, 0.6))
    return m


def principal():
    T.nueva()
    alta, l = losa()
    mo, su, ra = monton(), sueltos(), raya()
    md, rd = monton_diluido(), raya_diluida()
    H.triangular(md)
    H.triangular(rd)
    todos = [l, mo, md, su, ra, rd]
    for o in todos:
        o.data.shade_smooth()
        print("TRIS", o.name, len(o.data.polygons))
    H.desplegar([l], 1024)
    H.desplegar([mo, su, ra], 2048, 75, 3)
    H.desplegar([md, rd], 1024, 80)
    suelo = H.suelo_plano("#888888")
    alta.hide_render = True
    H.hornear([l], mat_piedra(), "piedra", 1024, CARPETA, visibles=[suelo, mo], alta=alta, rugosidad=0.86)
    H.hornear([mo, su, ra], mat_sal(), "sal", 2048, CARPETA, {ra: (0, 6, 0)}, visibles=[suelo, l], rugosidad=0.62, especular=0.4, lado_n=1024)
    H.hornear([md, rd], mat_diluida(), "sal_diluida", 1024, CARPETA, {rd: (0, 6, 0)}, visibles=[suelo, l], rugosidad=0.16, especular=0.6)
    H.exportar(todos, GLB)
    if FINAL:
        shutil.copyfile(GLB, H.ruta("arte", "modelos", "sal_gatipedro.glb"))
        print("COPIADO a arte/modelos")


principal()
