# -*- coding: utf-8 -*-
"""Muestras del pelo del taller, comparadas en primer plano con recortes de la lámina.

  lanzar.ps1 herramientas/blender/loberno/prueba_pelo.py                         (todas)
  lanzar.ps1 herramientas/blender/loberno/prueba_pelo.py -Argumentos "melena"    (melena, cola, costado, mejilla,
                                                                                  vientre; varias separadas por espacio)
  añade "denso" para tallar el costado a ~1,4 M de triángulos (prueba de coste de relieve_pelo).
Salidas: output/loberno/capturas/pelo_<muestra>.png = [recorte de la lámina | muestra].
Sirve de receta: los parámetros de aquí son los recomendados (mechón blando, **T.BLANDO).
"""
import os
import sys
import math
import time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TODAS = ("melena", "cola", "costado", "mejilla", "vientre")
CUALES = [a for a in ARG if a in TODAS] or list(TODAS)
DENSO = "denso" in ARG
T.CALIDAD = 1.0

# recortes de la lámina (px x0, y0, x1, y1)
RECORTES = {"melena": (300, 150, 500, 330), "cola": (850, 370, 1112, 610), "costado": (640, 120, 880, 330),
            "mejilla": (60, 790, 300, 985), "vientre": (520, 270, 710, 370)}
CREMA, CREMA_S = "crema", "crema_sombra"


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def junto(nombre, img):
    """[recorte de la lámina | img] a la misma altura."""
    x0, y0, x1, y1 = RECORTES[nombre]
    ref = T.lamina()[y0:y1, x0:x1]
    h = img.shape[0]
    ref = T.escalar(ref, round((x1 - x0) * h / (y1 - y0)), h)
    sep = np.full((h, 8, 3), 0.25, np.float32)
    ruta = T._ruta("pelo_" + nombre)
    T.guardar(ruta, np.concatenate([ref, sep, img[:, :, :3]], axis=1).astype(np.float32))
    print("MUESTRA ->", ruta, flush=True)


def informe(nombre, lista, ob, t0):
    print("%s: %d mechones, %d triángulos (%d por mechón), %.1f s"
          % (nombre, len(lista), tris(ob), tris(ob) // max(len(lista), 1), time.time() - t0), flush=True)


def rojo_por_mechon(lista, semilla, color="teja", oscuro=0.97):
    """(raíz, punta): rojo ladrillo con un punto de variación por mechón; raíz más oscura, punta algo ocre."""
    rnd = np.random.RandomState(semilla)
    base = T.hex_rgb(color)[None, :] * oscuro * (1 + rnd.uniform(-0.06, 0.06, (len(lista), 1)))
    return base * 0.90, T.mezclar(base, "p_ocre", 0.16)


# ------------------------------------------------------------------ (a) melena del cuello
def melena():
    T.nueva()
    T.coleccion("melena")
    piel = T.malla_sdf("piel", lambda p: T.elipsoide(p, (0, 0, 0), (0.70, 1.25, 0.95)), (-0.8, -1.4, -1.1), (0.8, 1.4, 1.1),
                       voxel=0.02)
    T.pintar(piel, lambda co, no: T.base_color(co, "teja") * 0.55)

    def flujo(P):       # hacia atrás y algo hacia abajo
        return np.stack([np.zeros(len(P)), np.ones(len(P)), -0.25 - 0.3 * P[:, 2]], axis=1)

    t0 = time.time()
    # arco y garfio se dan para el costado +X (negativo = la punta se descuelga); el −X cambia de signo solo
    lista = T.sembrar_plumas(piel, flujo, largo=0.95, ancho=0.25, grosor=0.14, donde=lambda co, no: (co[:, 0] > 0.05),
                             densidad=0.8, mezcla=0.35, menor=(0.5, 0.75), azar=0.18, azar_ang=11,
                             inclinacion=(10, 16), curva=(2, 10), arco=(-40, -15), garfio=(-40, -15), onda=(-3, 3),
                             torsion=(-8, 8), arco_por_lado=True, semilla=3, **T.BLANDO)
    ob = T.mechones("Melena", lista)
    raiz, punta = rojo_por_mechon(lista, 1)
    T.pintar_mechones(ob, lista, raiz=raiz, punta=punta, sombra_raiz=0.45, veta=0.20, lomo=0.14)
    informe("MELENA", lista, ob, t0)
    junto("melena", T.render_libre((0.6, 0.1, -0.05), 90, 4, 1.35, 1100, 990))


# ------------------------------------------------------------------ (b) punta de la cola
def cola():
    T.nueva()
    T.coleccion("cola")
    eje = [(0, -1.3, 1.10), (0, -0.6, 0.72), (0, 0.0, 0.48), (0, 0.5, 0.40), (0, 0.85, 0.38)]
    rad = [0.34, 0.42, 0.44, 0.34, 0.14]
    nucleo = T.malla_sdf("nucleo", lambda p: T.tubo_curva(p, eje, rad), (-0.7, -1.7, -0.2), (0.7, 1.2, 1.6), voxel=0.02)
    T.pintar(nucleo, lambda co, no: T.base_color(co, "banda_cola") * 0.6)
    E, _ = T.catmull(eje, 12)

    def flujo(P):       # la tangente del eje en el punto más próximo
        i = np.argmin(np.linalg.norm(P[:, None, :] - E[None, :, :], axis=2), axis=1)
        return E[np.minimum(i + 1, len(E) - 1)] - E[np.maximum(i - 1, 0)]

    t0 = time.time()
    # más largos y rectos que en la melena
    lista = T.sembrar_plumas(nucleo, flujo, largo=0.80, ancho=0.36, grosor=0.15, densidad=1.3, mezcla=0.35,
                             menor=(0.5, 0.75), azar=0.18, azar_ang=9, inclinacion=(9, 14), curva=(-4, 2),
                             arco=(-8, 8), garfio=(-10, 10), onda=0, torsion=(-8, 8), semilla=5, **dict(T.BLANDO, afilado=1.5, panza=0.5, raiz_ancha=0.75))
    # penacho: cinco mechones grandes que cierran la punta
    rnd = np.random.RandomState(9)
    fin, d = np.array(eje[-1]), np.array(eje[-1]) - np.array(eje[-2])
    d = d / np.linalg.norm(d)
    for th in np.arange(0, 360, 72):
        a = math.radians(th + rnd.uniform(-10, 10))
        r = np.array((math.sin(a), 0.0, math.cos(a)))
        p0 = fin - d * 0.45 + r * 0.16
        pts = [p0, p0 + d * 0.30 + r * 0.05, p0 + d * 0.62 + r * 0.00, p0 + d * 0.92 - r * 0.10]
        lista.append(T.pluma_curva(pts, 0.34, 0.17, r, rnd=rnd, **dict(T.BLANDO, afilado=1.5, panza=0.5)))
    ob = T.mechones("Cola", lista)
    # color por mechón según por dónde cae su tramo visible (dos tercios del largo): rojo -> banda -> crema
    P0, _ = T.raices(lista)
    vis = P0 + (T.puntas_de(lista) - P0) * 0.66
    y = vis[:, 1] + 0.35 * (vis[:, 2] - 0.5) + np.random.RandomState(2).uniform(-0.05, 0.05, len(lista))
    c = T.base_color(P0, "teja") * 0.9
    c = T.mezclar(c, "banda_cola", (y > -0.80))
    c = T.mezclar(c, CREMA, (y > -0.10))
    raiz = T.mezclar(c, CREMA_S, 0.45 * (y > -0.10)) * 0.9
    T.pintar_mechones(ob, lista, raiz=raiz, punta=c, sombra_raiz=0.45)
    informe("COLA", lista, ob, t0)
    junto("cola", T.render_libre((0.5, 0.25, 0.50), 90, 6, 2.3, 1200, 1100))


# ------------------------------------------------------------------ (c) costado y muslo de pelo corto
def costado():
    T.nueva()
    T.coleccion("costado")
    piel = T.malla_sdf("piel", lambda p: T.elipsoide(p, (0, 0, 0), (0.55, 1.35, 0.80)), (-0.7, -1.5, -0.95), (0.7, 1.5, 0.95),
                       voxel=0.009, suavizar=2)
    if DENSO:
        T.subdividir(piel, 1)
    manchas = T.sembrar_manchas(piel, lambda co, no: (co[:, 0] > 0.1) & (co[:, 2] > -0.3), 0.26, (0.05, 0.12), 4)

    def flujo(P):       # hacia la cola y hacia abajo, con remolino suave
        g = 0.35 * T.ruido(P, 1.3, 2, 7)
        return np.stack([np.zeros(len(P)), np.ones(len(P)), -0.55 - 0.3 * P[:, 2] + g], axis=1)

    def mullido(co):    # más mullido hacia el muslo (atrás y abajo), casi liso delante arriba
        return 0.005 + 0.012 * T.suave(co[:, 1] - 0.4 * co[:, 2], -0.8, 0.6)

    t0 = time.time()
    T.relieve_pelo(piel, flujo, tam=0.06 if DENSO else 0.10, ancho=0.017 if DENSO else 0.030, profundidad=mullido, veta=0.45, azar_ang=14,
                   oscurecer=0.26, tono=0.10, semilla=2)
    dt = time.time() - t0

    def color(co, no):
        c = T.base_color(co, "teja") * (0.97 + 0.05 * T.ruido(co, 2.5, 2, 3)[:, None])
        q = T.peinar(piel, co, flujo, 0.05)       # bordes de mancha deshilachados
        return T.mezclar(c, "mancha", 0.92 * T.mascara_manchas(q, no, manchas, irregular=0.25, borde=0.10))
    T.pintar(piel, color)
    print("COSTADO: %d triángulos, relieve_pelo %.1f s" % (tris(piel), dt), flush=True)
    junto("costado", T.render_libre((0.5, 0.15, 0.1), 90, 8, 1.56, 1150, 1000))


# ------------------------------------------------------------------ (d) mejilla y pechera crema
def mejilla():
    T.nueva()
    T.coleccion("mejilla")

    def cabeza(p):      # cara (elipsoide) sobre un cuello-pecho que baja y se echa hacia atrás
        return T.union_s(T.elipsoide(p, (0, 0, 0.25), (0.46, 0.50, 0.42)),
                         T.capsula(p, (0, 0.30, 0.10), (0, 0.45, -0.75), 0.42, 0.52), 0.15)
    piel = T.malla_sdf("piel", cabeza, (-1.1, -0.7, -1.4), (1.1, 1.1, 0.8), voxel=0.012, suavizar=2)

    def flujo_cara(P):
        return np.stack([1.2 * P[:, 0], 0.5 * np.ones(len(P)), -0.6 * np.ones(len(P))], axis=1)

    T.relieve_pelo(piel, flujo_cara, tam=0.07, profundidad=0.004, veta=0.4, oscurecer=0.18, tono=0.06)

    def color_piel(co, no):
        q = T.peinar(piel, co, flujo_cara, 0.05)
        c = T.base_color(co, "rojo_cara")
        return T.mezclar(c, CREMA, T.suave(q[:, 2] - 0.25 * np.abs(q[:, 0]), 0.16, 0.08))
    T.pintar(piel, color_piel)
    t0 = time.time()
    # mejilla: abanico de mechones anchos hacia fuera y abajo, colocados a mano de frente (y su reflejo)
    mej = T.a_mano(piel, "frente", [(0.30, 0.17, -6, 0.42, 0.13, 0.7), (0.20, 0.11, -18, 0.52, 0.15, 0.5),
                                    (0.24, 0.05, -32, 0.56, 0.16, 0.5), (0.20, -0.02, -48, 0.52, 0.15, 0.4),
                                    (0.14, -0.07, -64, 0.46, 0.14, 0.3), (0.08, -0.10, -80, 0.38, 0.12, 0.2)],
                   simetrico=True, sobre=piel, inclinacion=20, curva=4, garfio=(-28, -10), hundir=0.5, semilla=4,
                   **dict(T.BLANDO, flecos=(1, 3), raiz_ancha=0.6))
    # pechera: hileras de mechones largos y rectos que caen, pegados al cuello
    pech = T.sembrar_plumas(piel, lambda P: np.stack([0.5 * P[:, 0], 0.25 * np.ones(len(P)), -np.ones(len(P))], axis=1),
                            largo=0.42, ancho=0.12, grosor=0.07,
                            donde=lambda co, no: (co[:, 2] < -0.12) & (co[:, 2] > -0.95) & (no[:, 1] < -0.15) & (np.abs(co[:, 0]) < 0.36),
                            densidad=1.0, mezcla=0.35, azar_ang=10, inclinacion=(12, 18), curva=(-2, 4), arco=(-8, 8),
                            garfio=(-8, 8), onda=0, semilla=6, **T.BLANDO)
    # melena roja a los lados, para ver el encuentro
    roja = T.sembrar_plumas(piel, lambda P: np.stack([1.0 * np.sign(P[:, 0]), 0.5 * np.ones(len(P)), -0.8 * np.ones(len(P))], axis=1),
                            largo=0.55, ancho=0.16, grosor=0.09,
                            donde=lambda co, no: (np.abs(co[:, 0]) > 0.30) & (co[:, 2] < 0.25) & (co[:, 2] > -0.9) & (no[:, 1] < 0.3),
                            densidad=0.9, inclinacion=(12, 18), curva=(2, 10), arco=(-30, -10), garfio=(-30, -10),
                            arco_por_lado=True, semilla=8, **T.BLANDO)
    lista = roja + pech + mej
    ob = T.mechones("Mejilla", lista)
    n1, n2 = len(roja), len(roja) + len(pech)
    rr, rp = rojo_por_mechon(lista, 3, "melena")
    es_crema = (np.arange(len(lista)) >= n1)[:, None]
    crema, sombra = T.hex_rgb(CREMA)[None, :], T.hex_rgb(CREMA_S)[None, :]
    var = 1 + np.random.RandomState(5).uniform(-0.04, 0.04, (len(lista), 1))
    raiz = np.where(es_crema, (crema * 0.55 + sombra * 0.45) * var, rr)
    punta = np.where(es_crema, crema * var, rp)
    T.pintar_mechones(ob, lista, raiz=raiz.astype(np.float32), punta=punta.astype(np.float32), sombra_raiz=0.42)
    informe("MEJILLA", lista, ob, t0)
    junto("mejilla", T.render_libre((0.0, -0.5, -0.20), 0, 0, 1.05, 1110, 900))


# ------------------------------------------------------------------ (e) fleco crema del vientre
def vientre():
    T.nueva()
    T.coleccion("vientre")
    piel = T.malla_sdf("piel", lambda p: T.elipsoide(p, (0, 0, 0), (0.55, 1.35, 0.70)), (-0.7, -1.5, -0.85), (0.7, 1.5, 0.85),
                       voxel=0.012, suavizar=2)

    def flujo(P):
        return np.stack([np.zeros(len(P)), np.ones(len(P)), -0.6 * np.ones(len(P))], axis=1)

    T.relieve_pelo(piel, flujo, tam=0.10, ancho=0.03, profundidad=0.012, veta=0.45, oscurecer=0.24, tono=0.10)
    Z_CREMA = -0.38

    def color_piel(co, no):
        q = T.peinar(piel, co, flujo, 0.08)
        c = T.base_color(co, "teja") * 0.95
        return T.mezclar(c, CREMA, T.suave(q[:, 2] + 0.04 * T.ruido(q, 6.0, 2, 3), Z_CREMA + 0.03, Z_CREMA - 0.03))
    T.pintar(piel, color_piel)
    t0 = time.time()
    # dos hileras a lo largo de la línea del vientre: largos tras el codo, cortos hacia la ingle
    cam = [T.rayo(piel, (3.0, y, -0.44), (-1, 0, 0))[0] for y in np.linspace(-1.0, 0.9, 7)]
    lista = T.sembrar_plumas_curva(cam, 0.085, (0.0, 0.80, -0.60), lambda q, s: (q[0], 0.0, q[2] * 0.6),
                                   largo=(0.46, 0.26), ancho=(0.13, 0.09), filas=2, sep_filas=0.10, mezcla=0.35,
                                   azar_ang=9, inclinacion=(12, 20), curva=(0, 8), arco=(-8, 8), garfio=(-18, 4), onda=0,
                                   sobre=piel, semilla=11, **T.BLANDO)
    ob = T.mechones("Fleco", lista)
    crema, sombra = T.hex_rgb(CREMA)[None, :], T.hex_rgb(CREMA_S)[None, :]
    var = 1 + np.random.RandomState(5).uniform(-0.04, 0.04, (len(lista), 1))
    T.pintar_mechones(ob, lista, raiz=((crema * 0.6 + sombra * 0.4) * var).astype(np.float32),
                      punta=(crema * var).astype(np.float32), sombra_raiz=0.40)
    informe("VIENTRE", lista, ob, t0)
    junto("vientre", T.render_libre((0.5, 0.0, -0.50), 90, 0, 1.0, 1170, 900))


for nombre in CUALES:
    with T.cronometro(nombre):
        {"melena": melena, "cola": cola, "costado": costado, "mejilla": mejilla, "vientre": vientre}[nombre]()
