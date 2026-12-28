# -*- coding: utf-8 -*-
r"""TALLER COMÚN para esculpir desde una lámina (Blender 5.2). Lee solo esta cabecera y las firmas.

RECETA
  1. python herramientas\blender\comun\nuevo.py <tema> <lámina>     (crea ficha, PLAN.md y un parte.py de ejemplo)
  2. Mide en output/<tema>/ref/*_rejilla.png (recortes.py <tema>) y rellena las vistas en docs/conceptos/<tema>/ficha.json
     (primer plano: "detalle": true · rótulos y paletas dentro de una caja: "tapar"; formato en ficha.py)
  3. En tu parte (herramientas/blender/<tema>/<parte>.py):
       import os, sys; sys.dont_write_bytecode = True
       sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
       import taller as T
       T.abrir("<tema>"); T.nueva(); T.coleccion("cabeza")
       o = T.malla_sdf("craneo", lambda p: T.esfera(p, (0, 0, 0.8), 0.1), (-.2, -.2, .6), (.2, .2, 1.0), voxel=0.004)
       T.pintar(o, "piel"); T.poner(o, T.material())
       T.guardar_parte("cabeza"); T.comparar("frente", "cabeza_frente")
  4. Lanzar:  herramientas\blender\comun\lanzar.ps1 herramientas\blender\<tema>\cabeza.py
  5. Hoja:    herramientas\blender\comun\lanzar.ps1 herramientas\blender\comun\hoja.py -Argumentos "<tema> <.blend o .glb>"
  O las dos cosas (4 y 5) de una vez:  herramientas\blender\comun\ronda.ps1 <parte.py> <tema> -Salida r1 [-Vistas a,b] [-Borrador]
Borrador rápido: variable de entorno TALLER_CALIDAD=2 (vóxel doble) o T.CALIDAD = 2.0 antes de esculpir.
  OJO: la calidad SOLO afecta a malla_sdf (y a tira/venda de tela.py). superficie() y tubo() salen con los nu, nv, lados y
  seg que les pidas, porque tu f_uv suele contar con ese nu x nv. Para aligerarlos: nu = int(200 / T.CALIDAD).
Firmas y descripciones sin abrir los archivos:  python herramientas\blender\comun\firmas.py [texto]
Trozo de lámina ampliado:  lanzar.ps1 recortes.py -Argumentos "<tema> --caja x0,y0,x1,y1 --zoom 9"
hoja.py --libre añade cuatro ángulos sin lámina (lo que el dibujo no enseña) y compara el color de cada zona de «colores».

Ejes: Z arriba, pies en z=0, mira a -Y, su izquierda es +X. azimut 0 = de frente, 90 = desde +X, 180 = espalda.
OJO CON LA ESCALA: los valores por defecto de voxel (0.012), de material() y de relieve_pelo() salen de una bestia de
~2,7 unidades de alto; en una figura de ~1 unidad usa voxel 0.0015-0.004.

ÍNDICE
  Ficha y medidas   abrir(tema) · vista(n) · punto(vista,px,py,x|y|z) · pixel(vista,p) · artic(nombre,der) ·
                    COLORES · hex_rgb rgb_hex lineal · lamina(vista) · cronometro(texto)
  Distancias (SDF)  esfera elipsoide capsula caja toro plano tubo_curva · union union_s inter_s resta_s cascara espejo ·
                    catmull matriz_euler
  Ruido             ruido surcos celdas
  Mallas            coleccion malla_sdf tubo superficie · revisar juntar reflejar · adherir rayo remuestrear · puntadas
  Color             pintar(obj, color|fn) · base_color degradado mezclar suave · sembrar_manchas manchas_en
                    mascara_manchas · atributo
  Materiales        material(nombre) (vista previa por color de vértice) · material_tipo(nombre, tipo, color) (piel lana
                    lino cuero metal madera hilo pelo liso) · material_ojos · poner
  Pelo (pelo.py)    mechon mechon_curva crear_mechon mechones fundir limites reflejar_mechones circulo sembrar_curva
                    muestrear_superficie sembrar_superficie · pluma_curva crear_pluma sembrar_plumas
                    sembrar_plumas_curva a_mano BLANDO · pintar_mechones por_mechon raices · relieve_pelo peinar
                    subdividir · pelusa
  Tela (tela.py)    tira (tira de trapo por un camino) · Mango sobre_mango venda (vueltas enrolladas en un mango)
  Ver y comparar    render_vista(n) · comparar(n, salida) · render_libre(objetivo,az,el,ancho) · hoja(salida) ·
                    render_juego(azimut, factor) · medir(n) · caja_escena()
  Escenas           nueva · guardar_parte(n) · cargar_partes([n, ...])
"""
import os
import sys
import math
import time
import contextlib

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import openvdb as vdb  # noqa: E402
from mathutils import Vector, Matrix  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
import ficha as F  # noqa: E402
import recortes as R  # noqa: E402
from recortes import cargar, guardar, escalar, reducir, texto, ancho_texto  # noqa: E402,F401
from ficha import ErrorFicha  # noqa: E402,F401

# Multiplica el vóxel de malla_sdf: 1.0 = final, 2.0 = borrador.
CALIDAD = float(os.environ.get("TALLER_CALIDAD", "1.0"))
DETALLE = 1.0   # multiplica la densidad de malla de las plumas (0.6 = borrador ligero, 1.5 = primerísimo plano)

# ------------------------------------------------------------------ lo que pone abrir()
TEMA = None
FICHA = None
SALIDA = PARTES = CAPTURAS = None
VISTAS = {}                 # nombre -> caja (x0, y0, x1, y1) en px de su lámina
ARTICULACIONES = {}         # nombre -> (x, y, z)
COLORES = {"base": "#9a8a78", "iris": "#e6c81e", "pupila": "#14100c"}
FONDO = "#fdf1e0"
_LAMINAS = {}


def abrir(tema):
    """Lee la ficha del tema y prepara salidas, colores, vistas y articulaciones. Devuelve la ficha."""
    global TEMA, FICHA, SALIDA, PARTES, CAPTURAS, FONDO
    FICHA = F.leer(tema)
    TEMA = tema
    SALIDA = F.dir_salida(tema)
    PARTES = os.path.join(SALIDA, "partes")
    CAPTURAS = os.path.join(SALIDA, "capturas")
    _LAMINAS.clear()
    _AJUSTES.clear()
    FONDO = rgb_hex(R.color_fondo(lamina_entera(FICHA["_lamina"]), FICHA["fondo"]))
    VISTAS.clear()
    for n, v in FICHA["vistas"].items():
        VISTAS[n] = tuple(int(c) for c in v["caja"])
    for n, v in FICHA.get("colores", {}).items():
        if isinstance(v, str):
            COLORES[n] = v
        else:
            x0, y0, x1, y1 = [int(c) for c in v]
            COLORES[n] = rgb_hex(np.median(lamina_entera(FICHA["_lamina"])[y0:y1, x0:x1].reshape(-1, 3), axis=0))
    ARTICULACIONES.clear()
    for n, v in FICHA.get("articulaciones", {}).items():
        if isinstance(v, dict):
            v = punto(v["vista"], v["px"][0], v["px"][1], **{k: v[k] for k in "xyz" if k in v})
        ARTICULACIONES[n] = tuple(float(c) for c in v)
    return FICHA


def _exige_ficha():
    if FICHA is None:
        raise ErrorFicha("Antes hay que llamar a T.abrir(\"<tema>\")")


def lamina_entera(ruta):
    """Una lámina completa, RGB 0-1, fila 0 arriba (con caché)."""
    if ruta not in _LAMINAS:
        _LAMINAS[ruta] = cargar(ruta)[:, :, :3].copy()
    return _LAMINAS[ruta]


def vista(nombre):
    """El dict de la vista en la ficha."""
    _exige_ficha()
    if nombre not in FICHA["vistas"]:
        raise ErrorFicha("La ficha no tiene la vista «%s». Hay: %s" % (nombre, ", ".join(FICHA["vistas"])))
    return FICHA["vistas"][nombre]


def lamina(nombre=None):
    """Recorte de la lámina de una vista (RGB 0-1); sin nombre, la lámina por defecto entera."""
    _exige_ficha()
    if nombre is None:
        return lamina_entera(FICHA["_lamina"])
    x0, y0, x1, y1 = VISTAS[nombre] if nombre in VISTAS else vista(nombre)["caja"]
    return lamina_entera(vista(nombre)["_lamina"])[y0:y1, x0:x1]


def punto(nombre_vista, px, py, x=None, y=None, z=None):
    """Píxel de la lámina en una vista orto -> punto 3D (np.float32), dando la coordenada que la vista no ve.
    px, py y esa coordenada pueden ser números (devuelve (3,)) o arrays (devuelve (..., 3))."""
    v = vista(nombre_vista)
    if v["tipo"] != "orto":
        raise ErrorFicha("«%s» no es una vista orto" % nombre_vista)
    px, py = np.asarray(px, np.float64), np.asarray(py, np.float64)
    x, y, z = [None if c is None else np.asarray(c, np.float64) for c in (x, y, z)]
    return np.stack(np.broadcast_arrays(*F.a_3d(v, px, py, x, y, z)), axis=-1).astype(np.float32)


def pixel(nombre_vista, p):
    """Punto 3D -> (px, py) de la lámina en una vista (orto o por puntos)."""
    v = vista(nombre_vista)
    if v["tipo"] == "orto":
        return F.a_px(v, p)
    par = ajustar_camara(nombre_vista)
    q = _proyecta(par["p"], (np.asarray(p, np.float64)[None, :] - par["obj"]) / par["R"])[0]
    return (float(q[0] + v["caja"][0]), float(q[1] + v["caja"][1]))


def artic(nombre, der=False):
    """Articulación de la ficha en 3D (np.float32). der=True: su reflejo en X."""
    p = np.array(ARTICULACIONES[nombre], np.float32)
    if der:
        p[0] = -p[0]
    return p


# ------------------------------------------------------------------ colores
def hex_rgb(h):
    """'#rrggbb', nombre de COLORES (los de la ficha) o tupla 0-1 -> np sRGB 0-1."""
    if isinstance(h, str):
        h = COLORES.get(h, h).lstrip("#")
        return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    return np.array(h[:3], np.float32)


def rgb_hex(c):
    """Color RGB 0-1 -> '#rrggbb'."""
    return "#%02x%02x%02x" % tuple(int(round(float(v) * 255)) for v in np.clip(c[:3], 0, 1))


def lineal(c):
    """Color sRGB 0-1 -> lineal (lo que piden los nodos de material y los colores de vértice)."""
    c = np.asarray(c, np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((np.maximum(c, 0) + 0.055) / 1.055) ** 2.4).astype(np.float32)


@contextlib.contextmanager
def cronometro(texto):
    """with T.cronometro("formas"): ... imprime cuánto ha tardado el bloque."""
    t = time.time()
    yield
    print("TIEMPO %s: %.2f s" % (texto, time.time() - t), flush=True)


# ------------------------------------------------------------------ distancias (SDF)
def _v(x):
    return np.asarray(x, np.float32)


def _norma(q):
    return np.sqrt(np.einsum("ij,ij->i", q, q))


def matriz_euler(rot):
    """Euler XYZ en grados (como en Blender) -> matriz 3x3."""
    rx, ry, rz = [math.radians(a) for a in rot]
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Z @ Y @ X).astype(np.float32)


def _local(p, c, rot):
    q = p - _v(c)
    return q if rot is None else q @ matriz_euler(rot)


def esfera(p, c, r):
    """SDF de una esfera. p: puntos (N,3); c: centro; r: radio. Devuelve (N,), negativo dentro."""
    return _norma(p - _v(c)) - r


def elipsoide(p, c, radios, rot=None):
    """SDF aproximada de un elipsoide. c: centro; radios: (x, y, z); rot: matriz 3x3 (matriz_euler) o None."""
    q = _local(p, c, rot)
    r = _v(radios)
    k0 = _norma(q / r)
    k1 = _norma(q / (r * r))
    return np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -r.min()).astype(np.float32)


def capsula(p, a, b, ra, rb):
    """Cono redondeado exacto entre a (radio ra) y b (radio rb)."""
    a, b = _v(a), _v(b)
    ba = b - a
    l2 = float(ba @ ba)
    rr = float(ra - rb)
    a2 = l2 - rr * rr
    if a2 <= 1e-12:  # una esfera contiene a la otra
        return np.minimum(esfera(p, a, ra), esfera(p, b, rb))
    il2 = 1.0 / l2
    pa = p - a
    y = pa @ ba
    z = y - l2
    w = pa * l2 - ba[None, :] * y[:, None]
    x2 = np.einsum("ij,ij->i", w, w)
    y2 = y * y * l2
    z2 = z * z * l2
    k = np.sign(rr) * rr * rr * x2
    medio = (np.sqrt(np.maximum(x2 * a2 * il2, 0)) + y * rr) * il2 - ra
    d = np.where(np.sign(y) * a2 * y2 < k, np.sqrt(x2 + y2) * il2 - ra, medio)
    return np.where(np.sign(z) * a2 * z2 > k, np.sqrt(x2 + z2) * il2 - rb, d).astype(np.float32)


def caja(p, c, medios, r=0.0, rot=None):
    """SDF de una caja. c: centro; medios: semilados (x, y, z); r: radio de las aristas; rot: matriz 3x3 o None."""
    q = np.abs(_local(p, c, rot)) - (_v(medios) - r)
    return (_norma(np.maximum(q, 0)) + np.minimum(q.max(axis=1), 0) - r).astype(np.float32)


def toro(p, c, R, r, rot=None):
    """Eje del toro = Z local."""
    q = _local(p, c, rot)
    a = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2) - R
    return (np.sqrt(a * a + q[:, 2] ** 2) - r).astype(np.float32)


def plano(p, punto, normal):
    """SDF de un semiespacio: punto del plano y normal hacia FUERA (negativo del otro lado)."""
    n = _v(normal)
    n = n / np.linalg.norm(n)
    return (p - _v(punto)) @ n


def catmull(puntos, seg=8, valores=None):
    """Catmull-Rom centrípeta. Devuelve (pts, valores interpolados o None)."""
    P = np.asarray(puntos, np.float64)
    n = len(P)
    if valores is None:
        V = None
    else:
        V = np.atleast_1d(np.asarray(valores, np.float64))
        if len(V) != n:  # un solo radio o lista corta: repartir a lo largo
            V = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(V)), V)
    if seg <= 1 or n < 3:
        t = np.linspace(0, n - 1, (n - 1) * max(seg, 1) + 1)
        i = np.minimum(t.astype(int), n - 2)
        f = (t - i)[:, None]
        return (P[i] * (1 - f) + P[i + 1] * f), (None if V is None else np.interp(t, np.arange(n), V))
    E = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out, par = [], []
    for i in range(n - 1):
        p0, p1, p2, p3 = E[i], E[i + 1], E[i + 2], E[i + 3]
        t0 = 0.0
        t1 = t0 + max(np.linalg.norm(p1 - p0), 1e-9) ** 0.5
        t2 = t1 + max(np.linalg.norm(p2 - p1), 1e-9) ** 0.5
        t3 = t2 + max(np.linalg.norm(p3 - p2), 1e-9) ** 0.5
        for s in range(seg):
            t = t1 + (t2 - t1) * s / seg
            a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
            a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
            a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
            b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
            b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
            out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
            par.append(i + s / seg)
    out.append(P[-1])
    par.append(n - 1)
    return np.array(out), (None if V is None else np.interp(par, np.arange(n), V))


def tubo_curva(p, puntos, radios, aplastado=None, arriba=None, seg=6):
    """SDF de una curva suavizada con radio variable. p: puntos (N,3) donde se evalúa; puntos: los de control; radios:
    uno por punto de control; aplastado: grosor/ancho de la sección según `arriba` (None = redonda).
    seg: tramos rectos por cada par de puntos de control. Con 6, en piezas finas o muy curvas se ven codos y anillos:
    súbelo a 16-32 (cuesta en proporción)."""
    P, R = catmull(puntos, seg, radios)
    P, R = P.astype(np.float32), R.astype(np.float32)
    d = np.full(len(p), 1e9, np.float32)
    up0 = _v(arriba if arriba is not None else (0, 0, 1))
    for i in range(len(P) - 1):
        a, ba = P[i], P[i + 1] - P[i]
        l2 = float(ba @ ba)
        if l2 < 1e-14:
            continue
        pa = p - a
        h = np.clip((pa @ ba) / l2, 0, 1)
        q = pa - ba[None, :] * h[:, None]
        r = R[i] + (R[i + 1] - R[i]) * h
        if aplastado is None or aplastado == 1.0:
            di = _norma(q) - r
        else:
            t = ba / math.sqrt(l2)
            up = up0 - t * float(up0 @ t)
            if np.linalg.norm(up) < 1e-4:
                up = np.cross(t, (1, 0, 0))
            up = (up / np.linalg.norm(up)).astype(np.float32)
            lat = np.cross(t, up).astype(np.float32)
            qu, qs, qt = q @ up, q @ lat, q @ t
            rr = np.maximum(r, 1e-6)
            ru = rr * aplastado
            k0 = np.sqrt((qs / rr) ** 2 + (qt / rr) ** 2 + (qu / ru) ** 2)
            k1 = np.sqrt((qs / rr ** 2) ** 2 + (qt / rr ** 2) ** 2 + (qu / ru ** 2) ** 2)
            di = np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -rr * min(1.0, aplastado))
        np.minimum(d, di, out=d)
    return d


def union(*ds):
    """Unión de varias SDF, sin redondear la juntura."""
    d = ds[0]
    for o in ds[1:]:
        d = np.minimum(d, o)
    return d


def union_s(a, b, k):
    """Unión suave de dos SDF; k = ancho de la juntura redondeada, en unidades (0 = dura)."""
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def inter_s(a, b, k):
    """Intersección suave de dos SDF; k = ancho del redondeo."""
    return -union_s(-a, -b, k)


def resta_s(a, b, k):
    """a menos b."""
    return -union_s(-a, b, k)


def cascara(d, grosor):
    """Lámina de grosor total `grosor` centrada en la superficie d=0."""
    return np.abs(d) - grosor * 0.5


def espejo(p):
    """Puntos con x = |x|: modela un lado y salen los dos."""
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


# ------------------------------------------------------------------ ruido
_PERM = np.random.RandomState(1234).permutation(256).astype(np.int64)
_PERM = np.concatenate([_PERM, _PERM])
_GRAD = np.array([(1, 1, 0), (-1, 1, 0), (1, -1, 0), (-1, -1, 0), (1, 0, 1), (-1, 0, 1), (1, 0, -1), (-1, 0, -1),
                  (0, 1, 1), (0, -1, 1), (0, 1, -1), (0, -1, -1), (1, 1, 0), (-1, 1, 0), (0, -1, 1), (0, -1, -1)],
                 np.float32)


def _perlin(q):
    fl = np.floor(q)
    i = fl.astype(np.int64) & 255
    f = (q - fl).astype(np.float32)
    u = f * f * f * (f * (f * 6 - 15) + 10)
    x, y, z = i[:, 0], i[:, 1], i[:, 2]
    res = []
    for dx in (0, 1):
        a = _PERM[x + dx]
        for dy in (0, 1):
            b = _PERM[a + y + dy]
            for dz in (0, 1):
                g = _GRAD[_PERM[b + z + dz] & 15]
                res.append(g[:, 0] * (f[:, 0] - dx) + g[:, 1] * (f[:, 1] - dy) + g[:, 2] * (f[:, 2] - dz))
    ux, uy, uz = u[:, 0], u[:, 1], u[:, 2]
    v = [res[j] + (res[j + 1] - res[j]) * uz for j in (0, 2, 4, 6)]
    w = [v[j] + (v[j + 1] - v[j]) * uy for j in (0, 2)]
    return w[0] + (w[1] - w[0]) * ux


def ruido(p, escala, octavas=3, semilla=0):
    """Ruido de gradiente fractal ~[-1,1]. escala = frecuencia (celdas por unidad)."""
    q = p * np.float32(escala) + np.float32(semilla * 17.317 + 0.137)
    s = np.zeros(len(p), np.float32)
    amp, tot = 1.0, 0.0
    for _ in range(octavas):
        s += amp * _perlin(q)
        tot += amp
        q = q * np.float32(2.03) + np.float32(11.7)
        amp *= 0.5
    return np.clip(s / tot * 1.3, -1, 1)


def surcos(p, escala, semilla=0):
    """[0,1]: 1 en la línea de la arruga, 0 lejos. d += surcos(...)*prof talla surcos; d -= ... hace crestas."""
    n = ruido(p, escala, 2, semilla)
    return np.clip(1.0 - np.abs(n) * 3.0, 0, 1) ** 2


def celdas(p, escala, semilla=0):
    """Voronoi: (F1, F2-F1), en unidades de celda."""
    q = p * np.float32(escala)
    fl = np.floor(q)
    i = fl.astype(np.int64)
    f = (q - fl).astype(np.float32)
    f1 = np.full(len(p), 9.0, np.float32)
    f2 = np.full(len(p), 9.0, np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                h = _PERM[_PERM[_PERM[(i[:, 0] + dx + semilla * 31) & 255] + ((i[:, 1] + dy) & 255)] + ((i[:, 2] + dz) & 255)]
                ox = dx + _PERM[h + 1] / 255.0 - f[:, 0]
                oy = dy + _PERM[h + 71] / 255.0 - f[:, 1]
                oz = dz + _PERM[h + 133] / 255.0 - f[:, 2]
                d = (ox * ox + oy * oy + oz * oz).astype(np.float32)
                m = d < f1
                f2 = np.where(m, f1, np.minimum(f2, d))
                f1 = np.where(m, d, f1)
    f1, f2 = np.sqrt(f1), np.sqrt(f2)
    return f1, f2 - f1


# ------------------------------------------------------------------ mallado
_COL_ACTUAL = None
_BVH = {}


class ErrorMalla(ErrorFicha):
    """Una pieza con NaN o infinitos: Blender la guarda sin quejarse y se cierra al renderizarla."""


def _exige_finitos(nombre, V, que="vértices"):
    V = np.asarray(V)
    mal = ~np.isfinite(V).all(axis=-1) if V.ndim > 1 else ~np.isfinite(V)
    if mal.any():
        raise ErrorMalla("«%s»: %d de %d %s con NaN o infinito. Busca una división por cero, sqrt o acos fuera de "
                         "rango, o la normalización de un vector nulo." % (nombre, int(mal.sum()), mal.size, que))


def _coords(me):
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def coleccion(nombre):
    """Crea (o recupera) la colección y la deja como destino de los objetos nuevos."""
    global _COL_ACTUAL
    c = bpy.data.collections.get(nombre)
    if c is None:
        c = bpy.data.collections.new(nombre)
    raiz = bpy.context.scene.collection
    if c.name not in raiz.children:
        raiz.children.link(c)
    _COL_ACTUAL = c.name
    return c


def _destino(col):
    if col is None:
        col = bpy.data.collections.get(_COL_ACTUAL) if _COL_ACTUAL else None
    if isinstance(col, str):
        col = coleccion(col)
    return col or bpy.context.scene.collection


def _objeto(nombre, verts, caras, col=None, suave=True):
    """caras: array (M,k) o lista de arrays [(M3,3),(M4,4)]."""
    bloques = caras if isinstance(caras, list) else [caras]
    bloques = [np.asarray(b, np.int32) for b in bloques if len(b)]
    verts = np.ascontiguousarray(verts, np.float32)
    me = bpy.data.meshes.new(nombre)
    if bloques:
        me.vertices.add(len(verts))
        me.vertices.foreach_set("co", verts.ravel())
        loops = np.concatenate([b.ravel() for b in bloques]).astype(np.int32)
        tam = np.concatenate([np.full(len(b), b.shape[1], np.int32) for b in bloques])
        inicio = np.concatenate([[0], np.cumsum(tam)[:-1]]).astype(np.int32)
        me.loops.add(len(loops))
        me.loops.foreach_set("vertex_index", loops)
        me.polygons.add(len(tam))
        me.polygons.foreach_set("loop_start", inicio)
        me.update(calc_edges=True)
        if suave:
            me.shade_smooth()
        else:
            me.shade_flat()
    ob = bpy.data.objects.new(nombre, me)
    _destino(col).objects.link(ob)
    return ob


def _volumen(v, caras):
    s = 0.0
    v = v.astype(np.float64)
    for f in (caras if isinstance(caras, list) else [caras]):
        for k in range(1, f.shape[1] - 1 if len(f) else 0):
            s += np.einsum("ij,ij->", v[f[:, 0]], np.cross(v[f[:, k]], v[f[:, k + 1]])) / 6.0
    return s


def _suavizar(v, q, pasos):
    """Taubin: alisa el escalonado sin encoger."""
    a = q.ravel()
    b = np.roll(q, -1, axis=1).ravel()
    n = len(v)
    grado = np.maximum(np.bincount(a, minlength=n) + np.bincount(b, minlength=n), 1)[:, None]
    for _ in range(pasos):
        for lam in (0.55, -0.57):
            suma = np.stack([np.bincount(a, v[b, c], n) + np.bincount(b, v[a, c], n) for c in range(3)], axis=1)
            v = v + lam * (suma / grado - v)
    return v.astype(np.float32)


def malla_sdf(nombre, f, minimo, maximo, voxel=0.012, suavizar=1, coleccion=None, margen=1.6):
    """Malla la superficie f=0 dentro de la caja. Disperso: bloques de 8³ cerca de la superficie, con seguimiento
    a los vecinos para no dejar agujeros. El vóxel real es voxel*CALIDAD.
    margen: súbelo si f tiene ruido fuerte y faltan islas sueltas."""
    t0 = time.time()
    voxel = voxel * CALIDAD
    B = 8
    minimo, maximo = _v(minimo), _v(maximo)
    nb = np.maximum(np.ceil((maximo - minimo) / (voxel * B)).astype(int), 1)
    fondo = float(voxel * 4)
    idx = np.stack(np.meshgrid(*[np.arange(n) for n in nb], indexing="ij"), axis=-1).reshape(-1, 3)
    centros = (minimo + (idx * B + (B - 1) * 0.5) * voxel).astype(np.float32)
    dc = np.concatenate([f(centros[i:i + 200000]) for i in range(0, len(centros), 200000)]).reshape(tuple(nb))
    n_nan, n_ev = int(np.isnan(dc).sum()), dc.size
    radio = voxel * B * 0.5 * math.sqrt(3) * margen
    pendientes = [tuple(int(c) for c in x) for x in np.argwhere(np.abs(dc) <= radio)]
    visto = set(pendientes)
    loc = (np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), axis=-1).reshape(-1, 3) * voxel).astype(np.float32)
    grid = vdb.FloatGrid(fondo)
    tocado = False
    n_bloques = 0
    LOTE = 384  # ~200k puntos
    while pendientes:
        lote, pendientes = pendientes[:LOTE], pendientes[LOTE:]
        orig = (minimo + np.array(lote, np.float32) * (B * voxel)).astype(np.float32)
        pts = (orig[:, None, :] + loc[None, :, :]).reshape(-1, 3)
        d = np.asarray(f(pts), np.float32).reshape(len(lote), B, B, B)
        n_nan, n_ev = n_nan + int(np.isnan(d).sum()), n_ev + d.size
        for k, bl in enumerate(lote):
            a = np.clip(d[k], -fondo, fondo)
            for eje in range(3):  # cerrar en los bordes de la caja
                for extremo, cara in ((0, 0), (nb[eje] - 1, B - 1)):
                    if bl[eje] == extremo:
                        s = [slice(None)] * 3
                        s[eje] = cara
                        if (a[tuple(s)] < 0).any():
                            tocado = True
                            a[tuple(s)] = np.maximum(a[tuple(s)], voxel * 0.5)
            grid.copyFromArray(np.ascontiguousarray(a), ijk=(bl[0] * B, bl[1] * B, bl[2] * B))
            n_bloques += 1
            # seguimiento: si una cara del bloque toca la superficie, evaluar el vecino
            for eje in range(3):
                for paso, cara in ((-1, 0), (1, B - 1)):
                    vec = list(bl)
                    vec[eje] += paso
                    vec = tuple(vec)
                    if vec in visto or not (0 <= vec[eje] < nb[eje]):
                        continue
                    c = np.take(d[k], cara, axis=eje)
                    if c.min() <= voxel * 1.5 and c.max() >= -voxel * 1.5:
                        visto.add(vec)
                        pendientes.append(vec)
    for bl in np.argwhere(dc < 0):  # bloques interiores sin evaluar: macizos
        if tuple(int(c) for c in bl) not in visto:
            o = [int(c) * B for c in bl]
            grid.fill(tuple(o), tuple(x + B - 1 for x in o), -fondo, True)
    if n_nan:
        raise ErrorMalla("«%s»: la distancia f(p) da NaN en %d de %d puntos evaluados. Busca una división por cero, sqrt "
                         "o acos fuera de rango, o la normalización de un vector nulo." % (nombre, n_nan, n_ev))
    if tocado:
        print("AVISO %s: la superficie toca el borde de la caja (queda cortada)" % nombre)
    pts, quads = grid.convertToQuads(0.0)
    del grid
    if len(quads) == 0:
        print("AVISO %s: malla vacía" % nombre)
        return _objeto(nombre, np.zeros((0, 3)), [], coleccion)
    v = pts.astype(np.float32) * np.float32(voxel) + minimo
    q = quads.astype(np.int64)
    if _volumen(v, q) < 0:
        q = q[:, ::-1]
    if suavizar:
        v = _suavizar(v, q, int(suavizar))
    _exige_finitos(nombre, v)
    ob = _objeto(nombre, v, q, coleccion)
    print("MALLA %s: %d caras, %d bloques, voxel %.4f, %.2f s" % (nombre, len(q), n_bloques, voxel, time.time() - t0),
          flush=True)
    return ob


# ------------------------------------------------------------------ mallas directas
def _marcos(P, arriba):
    """Tangentes y marcos de transporte paralelo (up, lat)."""
    T = np.gradient(P, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-12)[:, None]
    u = np.asarray(arriba, np.float64)
    u = u - T[0] * (u @ T[0])
    if np.linalg.norm(u) < 1e-4:
        u = np.cross(T[0], (1, 0, 0)) if abs(T[0][0]) < 0.9 else np.cross(T[0], (0, 1, 0))
    u /= np.linalg.norm(u)
    U = [u]
    for i in range(1, len(P)):
        a, b = T[i - 1], T[i]
        eje = np.cross(a, b)
        s = np.linalg.norm(eje)
        if s > 1e-9:
            u = np.array(Matrix.Rotation(math.atan2(s, a @ b), 3, Vector(eje / s)) @ Vector(u))
        u = u - b * (u @ b)
        u /= np.linalg.norm(u)
        U.append(u)
    U = np.array(U)
    return T, U, np.cross(T, U)


def _barrido(nombre, P, ancho, alto, U, L, lados, tapas, suave, col=None, ondas=None, radio_ref=None):
    """Sección elíptica barrida. ancho/alto: semiejes por anillo. Guarda el atributo 'tubo' (cos, sin, largo/radio)."""
    n = len(P)
    th = np.linspace(0, 2 * math.pi, lados, endpoint=False)
    largo = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    ref = radio_ref or max(float(np.mean(ancho)), 1e-5)
    mod = np.ones((n, lados)) if ondas is None else ondas(th, largo / ref)
    c, s = np.cos(th), np.sin(th)
    V = P[:, None, :] + L[:, None, :] * (c[None, :] * ancho[:, None] * mod)[:, :, None] \
        + U[:, None, :] * (s[None, :] * alto[:, None] * mod)[:, :, None]
    V = V.reshape(-1, 3)
    _exige_finitos(nombre, V)
    atr = np.stack([np.tile(c, n), np.tile(s, n), np.repeat(largo / ref, lados)], axis=1)
    i = np.arange(n - 1)[:, None] * lados
    j = np.arange(lados)[None, :]
    j2 = (j + 1) % lados
    quads = np.stack([i + j, i + j2, i + lados + j2, i + lados + j], axis=-1).reshape(-1, 4)
    tris = []
    if tapas:
        extra_v, extra_a = [], []
        for anillo, centro, sentido in ((0, P[0], -1), (n - 1, P[-1], 1)):
            d = P[1] - P[0] if anillo == 0 else P[-1] - P[-2]
            d = d / max(np.linalg.norm(d), 1e-12) * sentido
            k = len(V) + len(extra_v)
            extra_v.append(centro + d * min(ancho[anillo], alto[anillo]) * 0.55)
            extra_a.append((0, 0, largo[anillo] / ref))
            base = anillo * lados + np.arange(lados)
            sig = anillo * lados + (np.arange(lados) + 1) % lados
            a, b = (sig, base) if sentido < 0 else (base, sig)
            tris.append(np.stack([a, b, np.full(lados, k)], axis=1))
        V = np.vstack([V, extra_v])
        atr = np.vstack([atr, extra_a])
    caras = [quads] + tris
    if _volumen(V, caras) < 0:
        caras = [f[:, ::-1] for f in caras]
    ob = _objeto(nombre, V, caras, col, suave)
    a = ob.data.attributes.new("tubo", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(atr, np.float32).ravel())
    return ob


def tubo(nombre, puntos, radios, lados=10, tapas=True, aplastado=1.0, arriba=(0, 0, 1), suave=True, seg=8,
         coleccion=None, torcido=0.0):
    """Malla de tubo por los puntos (curva Catmull-Rom). Devuelve el objeto, con el atributo 'tubo' (cos, sin, largo).
    nombre: el del objeto · puntos: lista (N,3) de control · radios: un número o uno por punto · lados: caras alrededor
    tapas: True = extremos redondeados y cerrados; False = abiertos (revisar() no lo cuenta como fallo)
    aplastado: semieje según `arriba` = radio*aplastado (1 = redondo) · arriba: hacia dónde mira ese semieje al empezar
    suave: sombreado y curva redondeada; False = polilínea recta entre puntos · seg: anillos entre dos puntos de control
    coleccion: nombre o colección de destino (por defecto, la última de coleccion())
    torcido (0-0.4): surco helicoidal en la geometría, a juego con el material 'hilo' (usar lados>=14)."""
    P, R = catmull(puntos, seg if suave else 1, radios)
    ref = max(float(np.mean(R)), 1e-5)
    if torcido > 0:  # muestreo fino para que la hélice salga limpia
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        t = np.linspace(0, s[-1], max(int(s[-1] / (ref * 0.17)) + 1, len(P)))
        P = np.stack([np.interp(t, s, P[:, c]) for c in range(3)], axis=1)
        R = np.interp(t, s, R)
    if tapas:  # casquetes
        a = np.radians([80, 58, 30])
        d0, d1 = P[0] - P[1], P[-1] - P[-2]
        d0, d1 = d0 / max(np.linalg.norm(d0), 1e-12), d1 / max(np.linalg.norm(d1), 1e-12)
        P = np.vstack([P[0] + d0 * (R[0] * np.sin(a))[:, None], P, P[-1] + d1 * (R[-1] * np.sin(a[::-1]))[:, None]])
        R = np.concatenate([R[0] * np.cos(a), R, R[-1] * np.cos(a[::-1])])
    _, U, L = _marcos(P, arriba)
    ondas = None
    if torcido > 0:
        def ondas(th, sn):
            return 1 - torcido + torcido * 1.5 * np.abs(np.sin((th[None, :] + 8.0 * sn[:, None]) * 0.5)) ** 0.6
    ob = _barrido(nombre, P, R, R * aplastado, U, L, lados, tapas, True, coleccion, ondas, ref)
    if not tapas:
        ob["abiertas_ok"] = 2 * lados
    return ob


def superficie(nombre, f_uv, nu, nv, cerrada_u=False, grosor=0.0, coleccion=None, tapas=False, fuera=None):
    """Malla paramétrica: rejilla de nu x nv puntos que da f_uv. Guarda el atributo 'uv_sup' (u, v, 0).
    nombre: el del objeto
    f_uv(U, V): recibe arrays planos (nu*nv,) en [0,1] (u cambia deprisa: p.reshape(nv, nu, 3)) y devuelve (nu*nv, 3)
    nu, nv: puntos a lo ancho (u) y a lo largo (v). TALLER_CALIDAD no los toca
    cerrada_u: la columna u = 1 es la u = 0 (un tubo); entonces u no llega a 1
    grosor: > 0 la convierte en una pieza maciza engordando hacia -normal; queda cerrada y mirando hacia fuera
    coleccion: nombre o colección de destino
    tapas: con cerrada_u y sin grosor, cierra los anillos v = 0 y v = 1 (si un anillo está recogido en un punto, lo
        suelda; si no, pone un abanico plano al centro) y deja las normales hacia fuera
    fuera: orientar las normales hacia fuera. None = solo si tapas o grosor. True también vale para un tubo o una
        lámina abiertos. False deja el sentido de f_uv: normal = dP/du x dP/dv
    OJO con grosor: dP/du x dP/dv debe mirar hacia FUERA; si mira hacia dentro, la cara visible queda a `grosor` de f y
    lo que se cosa (adherir/puntadas) sobre los puntos de f acaba en la cara de dentro. Arreglo: invertir u.
    Sin grosor ni tapas, los bordes abiertos son a propósito y revisar() no avisa de ellos."""
    if tapas and not cerrada_u:
        raise ErrorFicha("superficie «%s»: tapas=True solo vale con cerrada_u=True" % nombre)
    u = np.linspace(0, 1, nu, endpoint=not cerrada_u)
    v = np.linspace(0, 1, nv)
    Um, Vm = np.meshgrid(u, v, indexing="xy")  # (nv,nu)
    P = np.asarray(f_uv(Um.ravel(), Vm.ravel()), np.float64)
    _exige_finitos(nombre, P)
    cu = nu if cerrada_u else nu - 1
    i = np.arange(cu)[None, :]
    i2 = (i + 1) % nu
    j = np.arange(nv - 1)[:, None] * nu
    Q = np.stack([j + i, j + i2, j + nu + i2, j + nu + i], axis=-1).reshape(-1, 4)
    atr_uv = np.stack([Um.ravel(), Vm.ravel(), np.zeros(Um.size)], axis=1)
    caras, abiertas_ok = Q, 0
    if grosor > 0:
        n = np.zeros_like(P)
        fn = np.cross(P[Q[:, 2]] - P[Q[:, 0]], P[Q[:, 3]] - P[Q[:, 1]])
        for k in range(4):
            np.add.at(n, Q[:, k], fn)
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        N = len(P)
        P = np.vstack([P, P - n * grosor])
        atr_uv = np.vstack([atr_uv, atr_uv])
        # bordes abiertos: aristas usadas una sola vez
        e = np.stack([Q, np.roll(Q, -1, axis=1)], axis=-1).reshape(-1, 2)
        clave = np.minimum(e[:, 0], e[:, 1]) * (N + 1) + np.maximum(e[:, 0], e[:, 1])
        _, inv, cnt = np.unique(clave, return_inverse=True, return_counts=True)
        b = e[cnt[inv.ravel()] == 1]
        lados_q = np.stack([b[:, 1], b[:, 0], b[:, 0] + N, b[:, 1] + N], axis=1)
        Q = np.vstack([Q, Q[:, ::-1] + N, lados_q])
        if _volumen(P, Q) < 0 and fuera is not False:
            Q = Q[:, ::-1]
        caras = Q
    else:
        if tapas:
            P, atr_uv, caras = _tapar(P, atr_uv, Q, nu, nv)
        else:
            abiertas_ok = 2 * nu if cerrada_u else 2 * (nu - 1) + 2 * (nv - 1)
        if fuera or (fuera is None and tapas):
            if tapas:
                al_reves = _volumen(P, caras) < 0
            elif cerrada_u:     # volumen como si estuviera tapada
                al_reves = _volumen(*_tapar(P, atr_uv, Q, nu, nv)[::2]) < 0
            else:               # lámina: que las normales miren, en conjunto, lejos de su centro
                fn = np.cross(P[Q[:, 2]] - P[Q[:, 0]], P[Q[:, 3]] - P[Q[:, 1]])
                al_reves = np.einsum("ij,ij->", fn, P[Q].mean(axis=1) - P.mean(axis=0)) < 0
            if al_reves:
                caras = [f[:, ::-1] for f in caras] if isinstance(caras, list) else caras[:, ::-1]
    ob = _objeto(nombre, P, caras, coleccion)
    a = ob.data.attributes.new("uv_sup", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(atr_uv, np.float32).ravel())
    if abiertas_ok:
        ob["abiertas_ok"] = abiertas_ok
    return ob


def _tapar(P, atr, Q, nu, nv):
    """Cierra los dos anillos de un tubo en rejilla. Devuelve (vértices, atributo uv, [cuadros, triángulos])."""
    escala = max(float(np.ptp(P, axis=0).max()), 1e-9)
    Q = Q.copy()
    tris, extra_p, extra_a, soldado = [], [], [], [False, False]
    for extremo, fila in enumerate((0, nv - 1)):
        anillo = fila * nu + np.arange(nu)
        sig = fila * nu + (np.arange(nu) + 1) % nu
        centro = P[anillo].mean(axis=0)
        if np.abs(P[anillo] - centro).max() <= escala * 1e-6:    # recogido en un punto: soldar
            Q[np.isin(Q, anillo)] = anillo[0]
            soldado[extremo] = True
            continue
        k = len(P) + len(extra_p)
        extra_p.append(centro)
        extra_a.append((0.5, float(extremo), 0.0))
        a, b = (sig, anillo) if extremo == 0 else (anillo, sig)
        tris.append(np.stack([a, b, np.full(nu, k)], axis=1))
    primera = Q[:nu] if soldado[0] else Q[:0]
    ultima = Q[-nu:] if soldado[1] else Q[:0]
    cuadros = Q[nu if soldado[0] else 0: len(Q) - (nu if soldado[1] else 0)]
    tris += [primera[:, [0, 2, 3]], ultima[:, [0, 1, 2]]]
    tris = np.vstack(tris)
    if extra_p:
        P, atr = np.vstack([P, extra_p]), np.vstack([atr, extra_a])
    usados = np.unique(np.concatenate([cuadros.ravel(), tris.ravel()]))
    nuevo = np.zeros(len(P), np.int64)
    nuevo[usados] = np.arange(len(usados))
    return P[usados], atr[usados], [nuevo[cuadros], nuevo[tris]]


def _verts(ob):
    """Vértices y normales en mundo."""
    me = ob.data
    n = len(me.vertices)
    co = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", co)
    no = np.empty(n * 3, np.float32)
    me.vertex_normals.foreach_get("vector", no)
    co, no = co.reshape(-1, 3), no.reshape(-1, 3)
    bpy.context.view_layer.update()
    M = np.array(ob.matrix_world, np.float32)
    co = co @ M[:3, :3].T + M[:3, 3]
    no = no @ np.linalg.inv(M[:3, :3])
    no /= np.maximum(np.linalg.norm(no, axis=1), 1e-12)[:, None]
    return co, no.astype(np.float32)


def revisar(objeto, avisar=True):
    """Devuelve (aristas abiertas o no-manifold, aristas con caras de sentido opuesto, volumen con signo).
    Una pieza cerrada y bien orientada da (0, 0, >0). Las piezas unidas con juntar() cuentan igual.
    No cuentan las aristas de largo cero (un anillo recogido en un punto) y no avisa de los bordes abiertos a
    propósito (superficie sin grosor ni tapas, tubo con tapas=False). Con NaN o infinitos, para con ErrorMalla."""
    me = objeto.data
    _exige_finitos(objeto.name, _coords(me))
    co, _ = _verts(objeto)
    loops = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", loops)
    ini = np.empty(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_start", ini)
    tam = np.diff(np.append(ini, len(loops)))
    sig = np.arange(len(loops)) + 1
    sig[ini + tam - 1] = ini
    a, b = loops, loops[sig]
    n = len(co) + 1
    clave = np.minimum(a, b) * n + np.maximum(a, b)
    orden = np.argsort(clave)
    _, primero, cuenta = np.unique(clave[orden], return_index=True, return_counts=True)
    malas = orden[primero[cuenta != 2]]
    tol = 1e-7 + 1e-6 * float(np.linalg.norm(np.ptp(co, axis=0))) if len(co) else 0.0
    abiertas = int((np.linalg.norm(co[a[malas]] - co[b[malas]], axis=1) > tol).sum())
    dos = primero[cuenta == 2]
    vueltas = int((a[orden][dos] == a[orden][dos + 1]).sum())
    vol = 0.0
    c = co.astype(np.float64)
    for k in np.unique(tam):
        f = loops[ini[tam == k][:, None] + np.arange(k)]
        vol += _volumen(c, f)
    ok = int(objeto.get("abiertas_ok", 0))
    if avisar and (abiertas > ok or vueltas or (vol <= 0 and not ok)):
        print("AVISO revisar %s: %d abiertas, %d invertidas, volumen %.2e" % (objeto.name, abiertas, vueltas, vol))
    return abiertas, vueltas, vol


def juntar(nombre, objetos):
    """Une objetos en uno (conserva materiales y atributos). Los originales desaparecen."""
    objetos = [o for o in objetos if o is not None]
    ok = sum(int(o.get("abiertas_ok", 0)) for o in objetos)
    if any("Col" in o.data.attributes for o in objetos):
        for o in objetos:
            if "Col" not in o.data.attributes:
                a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
                a.data.foreach_set("color", np.ones(len(o.data.vertices) * 4, np.float32))
    base = objetos[0]
    if len(objetos) > 1:
        bpy.context.view_layer.update()
        with bpy.context.temp_override(active_object=base, object=base, selected_objects=objetos,
                                       selected_editable_objects=objetos):
            bpy.ops.object.join()
    base.name = nombre
    base.data.name = nombre
    if ok:
        base["abiertas_ok"] = ok
    return base


def _arbol(ob):
    clave = (ob.as_pointer(), len(ob.data.vertices), len(ob.data.polygons))
    if clave not in _BVH:
        co, _ = _verts(ob)
        caras = [tuple(p.vertices) for p in ob.data.polygons]
        _BVH[clave] = BVHTree.FromPolygons(co.tolist(), caras)
    return _BVH[clave]


def adherir(puntos, objeto, separacion=0.0):
    """Proyecta puntos a la superficie más próxima. Devuelve (puntos + normal*separacion, normales)."""
    bvh = _arbol(objeto)
    P = np.empty((len(puntos), 3))
    N = np.empty((len(puntos), 3))
    for i, p in enumerate(puntos):
        loc, nor, _, _ = bvh.find_nearest(Vector((float(p[0]), float(p[1]), float(p[2]))))
        P[i] = loc + nor * separacion
        N[i] = nor
    return P, N


def rayo(objeto, origen, direccion, distancia=1e9):
    """Lanza un rayo contra la malla (mundo). Devuelve (punto, normal) como np.array, o (None, None) si no da."""
    d = Vector([float(x) for x in direccion])
    if d.length < 1e-12:
        return None, None
    loc, nor, _, _ = _arbol(objeto).ray_cast(Vector([float(x) for x in origen]), d.normalized(), float(distancia))
    if loc is None:
        return None, None
    return np.array(loc), np.array(nor)


def remuestrear(camino, paso):
    """Puntos cada `paso` de longitud a lo largo del camino suavizado."""
    P, _ = catmull(camino, 12)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    t = np.arange(paso * 0.5, s[-1], paso)
    return np.stack([np.interp(t, s, P[:, c]) for c in range(3)], axis=1)


def reflejar(objeto, nombre, coleccion=None):
    """Copia espejada en X, con normales hacia fuera."""
    bpy.context.view_layer.update()
    me = objeto.data.copy()
    me.name = nombre
    me.transform(Matrix.Scale(-1, 4, (1, 0, 0)) @ objeto.matrix_world)
    me.flip_normals()
    ob = bpy.data.objects.new(nombre, me)
    if objeto.get("abiertas_ok"):
        ob["abiertas_ok"] = objeto["abiertas_ok"]
    col = _destino(coleccion) if coleccion else (objeto.users_collection[0] if objeto.users_collection else _destino(None))
    col.objects.link(ob)
    return ob


def puntadas(nombre, camino, objeto, paso, largo, radio, estilo="cruz", giro=0.0, azar=0.25, semilla=0,
             lados=7, material=None, coleccion=None, separacion=0.0):
    """Puntadas de hilo a lo largo de `camino` pegadas a `objeto`.
    estilo: 'cruz' (X), 'barra' (travesaño perpendicular, como en la tela), 'punto' (pespunte a lo largo).
    largo = longitud de cada hebra; radio = radio del hilo; giro en grados.
    separacion: cuánto levantarlas; sobre una tela con pelusa(), ~0.0015."""
    rnd = np.random.RandomState(semilla)
    C = remuestrear(camino, paso)
    if len(C) == 0:
        return None
    C2 = remuestrear(camino, paso * 0.1)
    C, N = adherir(C, objeto)
    angs = {"cruz": (45, -45), "barra": (90,), "punto": (0,)}[estilo]
    hebras = []
    for c, n in zip(C, N):
        k = int(np.argmin(((C2 - c) ** 2).sum(axis=1)))
        t = C2[min(k + 1, len(C2) - 1)] - C2[max(k - 1, 0)]
        t = t - n * (t @ n)
        t /= max(np.linalg.norm(t), 1e-12)
        b = np.cross(n, t)
        j = rnd.uniform(-azar, azar, 3)
        for m, a in enumerate(angs):
            a = math.radians(a + giro + j[0] * 40)
            d = t * math.cos(a) + b * math.sin(a)
            h = largo * (1 + j[1] * 0.6) * 0.5
            base = [c - d * h, c - d * h * 0.55, c, c + d * h * 0.55, c + d * h]
            alt = [-0.6, 0.9, 1.15 + m * 0.7, 0.9, -0.6]
            S, Ns = adherir(base, objeto)
            pts = S + Ns * (np.array(alt)[:, None] * radio + separacion)
            hebras.append(tubo("%s_h" % nombre, pts, [radio * 0.8, radio, radio, radio, radio * 0.8], lados=lados,
                               seg=4, arriba=tuple(n), coleccion=coleccion))
    ob = juntar(nombre, hebras)
    if material:
        poner(ob, material)
    return ob


# ------------------------------------------------------------------ reglas de color
def suave(x, a, b):
    """0 en a, 1 en b, suave (vale a>b)."""
    t = np.clip((np.asarray(x, np.float32) - a) / (b - a + 1e-12), 0, 1)
    return t * t * (3 - 2 * t)


def mezclar(c, color, f):
    """c (N,3) hacia `color` con peso f (N,)."""
    f = np.clip(np.asarray(f, np.float32), 0, 1).reshape(-1, 1)
    return c * (1 - f) + hex_rgb(color)[None, :] * f


def base_color(co, color):
    """(N,3) con `color` repetido para los N puntos de co."""
    return np.tile(hex_rgb(color), (len(co), 1))


def degradado(x, paradas):
    """x (N,), paradas [(valor, color), ...] en orden creciente -> (N,3)."""
    xs = np.array([p for p, _ in paradas], np.float32)
    cs = np.array([hex_rgb(c) for _, c in paradas], np.float32)
    return np.stack([np.interp(x, xs, cs[:, i]) for i in range(3)], axis=1).astype(np.float32)


def sembrar_manchas(objeto, donde, separacion, radio=(0.05, 0.12), semilla=0):
    """Manchas sobre la superficie: [(centro, radio, normal, semilla), ...]."""
    P, N = muestrear_superficie(objeto, separacion, donde, semilla)
    rnd = np.random.RandomState(semilla + 7)
    return [(P[i].astype(np.float32), float(radio[0] + (radio[1] - radio[0]) * rnd.rand() ** 1.6),
             N[i].astype(np.float32), int(rnd.randint(1, 9999))) for i in range(len(P))]


def manchas_en(puntos, eje_z=0.0):
    """Manchas puestas a mano: [(punto3D, radio), ...] -> lista compatible (normal = hacia fuera en X/Z desde la altura eje_z)."""
    out = []
    for i, (c, r) in enumerate(puntos):
        c = np.asarray(c, np.float32)
        n = np.array((c[0], 0, max(c[2] - eje_z, 0)), np.float32)
        out.append((c, float(r), n / max(float(np.linalg.norm(n)), 1e-6), 100 + i))
    return out


def mascara_manchas(co, no, lista, irregular=0.35, borde=0.12, proyectadas=True):
    """(N,) 0-1. Manchas redondeadas e irregulares. proyectadas=True: la mancha se estampa a lo largo de su
    normal (sirve para mechones por encima de la piel) y no atraviesa al otro lado del cuerpo."""
    m = np.zeros(len(co), np.float32)
    for c, r, n, s in lista:
        cerca = np.all(np.abs(co - c) < r * 1.9, axis=1)
        if not cerca.any():
            continue
        q = co[cerca] - c
        if proyectadas:
            h = q @ n
            q = q - n[None, :] * h[:, None]
            prof = (np.abs(h) < r * 1.2) & (no[cerca] @ n > 0.0)
        else:
            prof = True
        d = np.sqrt(np.einsum("ij,ij->i", q, q)) / r
        d = d * (1 + irregular * ruido(co[cerca], 0.9 / max(r, 1e-3), 2, s))
        v = suave(d, 1 + borde, 1 - borde) * prof
        m[cerca] = np.maximum(m[cerca], v)
    return m


def atributo(objeto, nombre):
    """Atributo vectorial por vértice (p. ej. 'mechon' = t, u, id) o None."""
    a = objeto.data.attributes.get(nombre)
    if a is None:
        return None
    v = np.empty(len(a.data) * 3, np.float32)
    a.data.foreach_get("vector", v)
    return v.reshape(-1, 3)


# ------------------------------------------------------------------ materiales
def material(nombre="pelaje", color=None, rugosidad=0.82, especular=0.15, vetas=0.10, ao=0.55, emision=0.0,
             pelo_fino=0.15, relieve_fino=0.25, ao_distancia=0.22, grano=16.0, metal=0.0):
    """Material de vista previa (color por vértice). Devuelve el material.
    nombre: se reutiliza por nombre (si ya existe, lo demás NO se aplica y avisa si era distinto)
    color: '#rrggbb'; None = el color por vértice 'Col' que deja pintar()
    rugosidad: 0 espejo, 1 mate · especular: fuerza del brillo · metal: 0 nada, 1 metal (tiñe el reflejo)
    vetas: variación de tono con ruido, ±vetas (0 = liso) · grano: frecuencia de ese ruido, en manchas por unidad
        (16 va bien a una figura de ~2,7; en una pieza de 0,3, unas 150)
    ao: cuánto oscurece los huecos (0-1) · ao_distancia: hasta dónde busca el hueco, en unidades (0,22 va bien a ~2,7
        de alto; en una daga de ~1, 0,035)
    emision: brilla con su propio color
    pelo_fino: solo en mallas de mechones (atributo 'mechon'): dibuja hebras claras y oscuras a lo largo (±pelo_fino)
    relieve_fino: marca además esas hebras como relieve."""
    args = (color, rugosidad, especular, vetas, ao, emision, pelo_fino, relieve_fino, ao_distancia, grano, metal)
    m = bpy.data.materials.get(nombre)
    if m is not None:
        if repr(args) != _POR_DEFECTO_MAT and m.get("taller_args") not in (None, repr(args)):
            print("AVISO material «%s»: ya existe con otros valores y se queda como estaba; usa otro nombre" % nombre)
        return m
    m = bpy.data.materials.new(nombre)
    m["taller_args"] = repr(args)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")

    def nodo(tipo, **kw):
        n = nt.nodes.new(tipo)
        for k, v in kw.items():
            setattr(n, k, v)
        return n

    if color is None:
        at = nodo("ShaderNodeAttribute", attribute_name="Col")
        salida = at.outputs["Color"]
    else:
        rgb = nodo("ShaderNodeRGB")
        rgb.outputs[0].default_value = tuple(float(x) for x in lineal(hex_rgb(color))) + (1.0,)
        salida = rgb.outputs[0]

    def escalar_color(col, f):
        n = nodo("ShaderNodeVectorMath", operation="SCALE")
        nt.links.new(col, n.inputs[0])
        nt.links.new(f, n.inputs[3])
        return n.outputs[0]

    def rango(x, a, b, c, d):
        n = nodo("ShaderNodeMapRange", clamp=True)
        nt.links.new(x, n.inputs[0])
        for i, v in zip((1, 2, 3, 4), (a, b, c, d)):
            n.inputs[i].default_value = v
        return n.outputs[0]

    if vetas > 0:
        co = nodo("ShaderNodeTexCoord")
        ru = nodo("ShaderNodeTexNoise")
        ru.inputs["Scale"].default_value = grano
        ru.inputs["Detail"].default_value = 3.0
        nt.links.new(co.outputs["Object"], ru.inputs["Vector"])
        salida = escalar_color(salida, rango(ru.outputs[0], 0.3, 0.7, 1 - vetas, 1 + vetas))
    if color is None and pelo_fino > 0:
        am = nodo("ShaderNodeAttribute", attribute_name="mechon")
        sep = nodo("ShaderNodeSeparateXYZ")
        nt.links.new(am.outputs["Vector"], sep.inputs[0])
        suma = nodo("ShaderNodeMath", operation="ADD")          # t + id > 0 solo en mechones
        nt.links.new(sep.outputs[0], suma.inputs[0])
        nt.links.new(sep.outputs[2], suma.inputs[1])
        es = nodo("ShaderNodeMath", operation="GREATER_THAN")
        nt.links.new(suma.outputs[0], es.inputs[0])
        es.inputs[1].default_value = 1e-4
        hebras = None
        for fu, ft, peso in ((17.0, 1.6, 0.6), (41.0, 2.6, 0.4)):
            mp = nodo("ShaderNodeVectorMath", operation="MULTIPLY")
            nt.links.new(am.outputs["Vector"], mp.inputs[0])
            mp.inputs[1].default_value = (ft, fu, 53.0)
            rh = nodo("ShaderNodeTexNoise")
            rh.inputs["Scale"].default_value = 1.0
            rh.inputs["Detail"].default_value = 1.0
            rh.inputs["Distortion"].default_value = 0.35
            nt.links.new(mp.outputs[0], rh.inputs["Vector"])
            k = nodo("ShaderNodeMath", operation="MULTIPLY")
            nt.links.new(rh.outputs[0], k.inputs[0])
            k.inputs[1].default_value = peso
            if hebras is None:
                hebras = k.outputs[0]
            else:
                sm = nodo("ShaderNodeMath", operation="ADD")
                nt.links.new(hebras, sm.inputs[0])
                nt.links.new(k.outputs[0], sm.inputs[1])
                hebras = sm.outputs[0]
        fino = rango(hebras, 0.32, 0.68, -1.0, 1.0)
        gf = nodo("ShaderNodeMath", operation="MULTIPLY")
        nt.links.new(fino, gf.inputs[0])
        nt.links.new(es.outputs[0], gf.inputs[1])
        salida = escalar_color(salida, rango(gf.outputs[0], -1.0, 1.0, 1 - pelo_fino, 1 + pelo_fino))
        if relieve_fino > 0:
            bp = nodo("ShaderNodeBump")
            bp.inputs["Strength"].default_value = relieve_fino
            bp.inputs["Distance"].default_value = 0.01
            nt.links.new(gf.outputs[0], bp.inputs["Height"])
            nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])
    if ao > 0:
        a_o = nodo("ShaderNodeAmbientOcclusion", samples=8)
        a_o.inputs["Distance"].default_value = ao_distancia
        salida = escalar_color(salida, rango(a_o.outputs["AO"], 0.2, 0.95, 1 - ao, 1.0))
    nt.links.new(salida, bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rugosidad
    bsdf.inputs["Specular IOR Level"].default_value = especular
    bsdf.inputs["Metallic"].default_value = metal
    if emision:
        nt.links.new(salida, bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emision
    return m


_POR_DEFECTO_MAT = repr((None, 0.82, 0.15, 0.10, 0.55, 0.0, 0.15, 0.25, 0.22, 16.0, 0.0))


def material_ojos(encendidos=False):
    """Material 'Ojos' (aparte, para que el juego lo encienda). Píntalos con pintar() (iris y pupila)."""
    return material("Ojos", None, rugosidad=0.2, especular=0.4, vetas=0.0, ao=0.0,
                    emision=1.5 if encendidos else 0.15)


def poner(objeto, mat):
    """Deja `mat` como único material del objeto. Devuelve el objeto."""
    objeto.data.materials.clear()
    objeto.data.materials.append(mat)
    return objeto


# ------------------------------------------------------------------ materiales procedurales por tipo (pensados para Cycles)
class _Nodos:
    """Atajos para montar un árbol de nodos."""

    def __init__(self, nt):
        self.nt = nt
        nt.nodes.clear()
        self.n_x = 0

    def nodo(self, tipo, **props):
        n = self.nt.nodes.new(tipo)
        for k, v in props.items():
            setattr(n, k, v)
        self.n_x += 1
        n.location = (self.n_x * 60, -(self.n_x % 7) * 160)
        return n

    def pon(self, sock, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.nt.links.new(v, sock)
        else:
            sock.default_value = v

    def math(self, op, a, b=0.0, c=None, clamp=False):
        n = self.nodo("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.pon(n.inputs[0], a)
        self.pon(n.inputs[1], b)
        if c is not None:
            self.pon(n.inputs[2], c)
        return n.outputs[0]

    def rango(self, x, a, b, c=0.0, d=1.0, suave=True):
        n = self.nodo("ShaderNodeMapRange", clamp=True, interpolation_type="SMOOTHSTEP" if suave else "LINEAR")
        for i, v in enumerate((x, a, b, c, d)):
            self.pon(n.inputs[i], v)
        return n.outputs[0]

    def mezcla(self, a, b, f, modo="MIX"):
        n = self.nodo("ShaderNodeMix", data_type="RGBA", blend_type=modo)
        self.pon(n.inputs[0], f)
        self.pon(n.inputs[6], a)
        self.pon(n.inputs[7], b)
        return n.outputs[2]

    def por(self, color, escalar_):
        """color * factor escalar."""
        n = self.nodo("ShaderNodeVectorMath", operation="SCALE")
        self.pon(n.inputs[0], color)
        self.pon(n.inputs[3], escalar_)
        return n.outputs[0]

    def vec(self, v, escala=(1, 1, 1), mas=(0, 0, 0)):
        n = self.nodo("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
        self.pon(n.inputs[0], v)
        self.pon(n.inputs[1], escala)
        self.pon(n.inputs[2], mas)
        return n.outputs[0]

    def ruido(self, v, escala, detalle=2.0, rugos=0.5, distorsion=0.0):
        n = self.nodo("ShaderNodeTexNoise")
        self.pon(n.inputs["Vector"], v)
        self.pon(n.inputs["Scale"], escala)
        self.pon(n.inputs["Detail"], detalle)
        self.pon(n.inputs["Roughness"], rugos)
        self.pon(n.inputs["Distortion"], distorsion)
        return n.outputs[0]

    def voronoi(self, v, escala, rasgo="F1"):
        n = self.nodo("ShaderNodeTexVoronoi", feature=rasgo)
        self.pon(n.inputs["Vector"], v)
        self.pon(n.inputs["Scale"], escala)
        return n.outputs["Distance"]

    def relieve(self, altura, distancia, normal=None, fuerza=1.0):
        n = self.nodo("ShaderNodeBump")
        self.pon(n.inputs["Height"], altura)
        self.pon(n.inputs["Distance"], distancia)
        self.pon(n.inputs["Strength"], fuerza)
        if normal is not None:
            self.pon(n.inputs["Normal"], normal)
        return n.outputs[0]


def _lin4(h):
    return tuple(float(x) for x in lineal(hex_rgb(h))) + (1.0,)


def material_tipo(nombre, tipo, color, color2=None, atributo=None, escala=1.0, relieve=1.0, rugosidad=None, emision=None):
    """Material procedural pintado por tipo (pensado para Cycles: usa AO y Bevel). Devuelve el material.
    nombre: si ya existe, lo REHACE (al revés que material())
    tipo: piel lana lino cuero metal madera hilo pelo liso (hilo y pelo necesitan el atributo 'tubo' de tubo())
    color: '#rrggbb' sRGB, el tono base
    color2: segundo tono de las manchas del grano; None = una variante de color
    atributo: nombre de un color por vértice (p. ej. "Col") que hace de base en lugar de color
    escala: multiplica la frecuencia del grano (2 = grano la mitad de grande) · relieve: multiplica el bulto
    rugosidad: 0-1, None = la propia del tipo · emision: fuerza del brillo propio, None = no brilla
    Usa coordenadas de objeto: los objetos, sin escalar."""
    m = bpy.data.materials.get(nombre) or bpy.data.materials.new(nombre)
    m.use_nodes = True
    N = _Nodos(m.node_tree)
    sal = N.nodo("ShaderNodeOutputMaterial")
    bsdf = N.nodo("ShaderNodeBsdfPrincipled")
    N.nt.links.new(bsdf.outputs[0], sal.inputs["Surface"])
    co = N.nodo("ShaderNodeTexCoord").outputs["Object"]
    p = N.vec(co, (escala,) * 3)
    geo = N.nodo("ShaderNodeNewGeometry")

    c_srgb = hex_rgb(color)
    if atributo:
        base = N.nodo("ShaderNodeAttribute", attribute_name=atributo).outputs["Color"]
    else:
        base = _lin4(color)

    def tono(mult, calido=0.0):
        t = np.clip(c_srgb * mult + np.array((calido, calido * 0.4, -calido * 0.5), np.float32), 0, 1)
        return rgb_hex(t)

    def con_color2(b, mascara, defecto):
        """Mezcla hacia color2 (o hacia una variante de la base)."""
        if color2:
            return N.mezcla(b, _lin4(color2), mascara)
        if atributo:
            return N.mezcla(b, N.por(b, float(defecto[0]) ** 2.2), mascara)
        return N.mezcla(b, _lin4(tono(*defecto)), mascara)

    rug, espec, sheen = 0.8, 0.25, 0.0
    rug_tex = None
    normal = None
    R = relieve
    aoi_dist, ao_min, arista_k, arista_col = 0.025 / escala, 0.42, 0.35, 1.45

    if tipo == "piel":
        rug, espec = 0.52, 0.35
        col = con_color2(base, N.rango(N.ruido(p, 28, 3, 0.6), 0.44, 0.72, 0.0, 0.4), (0.78, 0.0))
        rojo = N.rango(N.ruido(N.vec(p, mas=(7, 3, 1)), 22, 2), 0.52, 0.72, 0.0, 0.28)
        col = N.mezcla(col, N.mezcla(col, (1.0, 0.45, 0.28, 1), 0.55, "MULTIPLY"), rojo)
        col = N.por(col, N.rango(N.ruido(p, 120, 3, 0.65), 0.32, 0.68, 0.86, 1.12))
        pecas = N.rango(N.voronoi(p, 190), 0.12, 0.3, 1.0, 0.0)
        pecas = N.math("MULTIPLY", pecas, N.rango(N.ruido(p, 45), 0.5, 0.62))
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", pecas, 0.38)))
        poros = N.voronoi(p, 420)
        arrugas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", N.ruido(N.vec(p, (1, 1, 2.6)), 38, 2, 0.5, 0.4), 0.5)),
                          0.0, 0.05, 0.0, 1.0)
        col = N.por(col, N.rango(arrugas, 0.0, 1.0, 0.92, 1.0))
        normal = N.relieve(arrugas, 0.0009 * R, None, 0.35)
        normal = N.relieve(poros, 0.0008 * R, normal, 0.6)
        arista_k, ao_min = 0.18, 0.48
    elif tipo == "lana":
        rug, espec, sheen = 0.95, 0.06, 0.12
        col = con_color2(base, N.rango(N.ruido(p, 14, 3, 0.6), 0.45, 0.66), (0.74, 0.012))
        grumo = N.ruido(p, 120, 2, 0.55)
        col = N.por(col, N.rango(grumo, 0.32, 0.68, 0.62, 1.02))
        # hebras rizadas: líneas de nivel de ruido distorsionado, cortadas en trazos cortos
        hebras = None
        for esc, des in ((105, 0), (135, 5.3), (170, 11.9)):
            n = N.ruido(N.vec(p, mas=(des, des * 1.7, des * 0.6)), esc, 0.0, 0.4, 1.6)
            linea = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", n, 0.5)), 0.012, 0.042, 1.0, 0.0)
            corte = N.rango(N.ruido(N.vec(p, mas=(des, 0, 0)), esc * 0.6), 0.46, 0.56)
            linea = N.math("MULTIPLY", linea, corte)
            hebras = linea if hebras is None else N.math("MAXIMUM", hebras, linea)
        claro = N.mezcla(N.por(col, 2.4), (0.16, 0.16, 0.07, 1), 0.2)
        col = N.mezcla(col, claro, N.math("MULTIPLY", hebras, 0.85))
        motas = N.rango(N.voronoi(p, 130), 0.07, 0.18, 1.0, 0.0)
        motas = N.math("MULTIPLY", motas, N.rango(N.ruido(p, 30), 0.55, 0.65))
        col = N.mezcla(col, N.por(col, 3.0), N.math("MULTIPLY", motas, 0.6))
        normal = N.relieve(grumo, 0.0022 * R, None, 0.6)
        normal = N.relieve(hebras, 0.0018 * R, normal, 0.8)
        arista_k, ao_min, arista_col = 0.3, 0.38, 1.7
    elif tipo == "lino":
        rug, espec, sheen = 0.9, 0.12, 0.1
        col = con_color2(base, N.rango(N.ruido(p, 22, 4, 0.65), 0.46, 0.7), (0.78, 0.02))
        h1 = N.ruido(N.vec(p, (1, 1, 7)), 62, 1.5)
        h2 = N.ruido(N.vec(p, (6, 6, 1)), 70, 1.5)
        trama = N.math("ADD", h1, h2)
        col = N.por(col, N.rango(trama, 0.75, 1.25, 0.76, 1.18))
        col = N.por(col, N.rango(N.ruido(p, 300, 1), 0.35, 0.65, 0.88, 1.1))
        normal = N.relieve(trama, 0.0012 * R, None, 0.8)
        normal = N.relieve(N.ruido(p, 40, 2), 0.004 * R, normal, 0.45)
    elif tipo == "cuero":
        rug, espec = 0.5, 0.35
        col = con_color2(base, N.rango(N.ruido(p, 26, 4, 0.65), 0.42, 0.66), (0.62, 0.0))
        gast = N.rango(N.ruido(N.vec(p, mas=(3, 9, 2)), 34, 5, 0.72), 0.55, 0.72)
        claro = N.mezcla(N.por(col, 2.0), (0.32, 0.19, 0.08, 1), 0.3)
        col = N.mezcla(col, claro, N.math("MULTIPLY", gast, 0.7))
        col = N.por(col, N.rango(N.ruido(p, 170, 3, 0.7), 0.3, 0.7, 0.78, 1.2))
        # arrugas sueltas (líneas cortas, no celdas)
        grietas = N.ruido(N.vec(p, (1, 1, 2.2)), 60, 2, 0.5, 0.9)
        grietas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", grietas, 0.5)), 0.0, 0.03, 1.0, 0.0)
        grietas = N.math("MULTIPLY", grietas, N.rango(N.ruido(p, 45), 0.48, 0.62))
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", grietas, 0.35)))
        normal = N.relieve(N.ruido(p, 55, 3), 0.0035 * R, None, 0.5)
        normal = N.relieve(N.math("SUBTRACT", N.ruido(p, 260, 2), grietas), 0.0009 * R, normal, 0.8)
        rug_tex = N.rango(N.ruido(p, 40, 3), 0.35, 0.65, 0.38, 0.68)
        arista_k, arista_col = 0.85, 2.6
    elif tipo == "metal":
        rug, espec = 0.42, 0.5
        col = con_color2(base, N.rango(N.ruido(p, 40, 4, 0.7), 0.44, 0.66), (0.6, 0.0))
        oxido = N.rango(N.ruido(N.vec(p, mas=(5, 1, 8)), 32, 5, 0.7), 0.54, 0.68)
        col = N.mezcla(col, _lin4("#54331d"), N.math("MULTIPLY", oxido, 0.85))
        ray = N.ruido(N.vec(p, (1, 6, 1)), 90, 1, 0.4, 1.5)
        ray = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", ray, 0.5)), 0.0, 0.015, 1.0, 0.0)
        ray = N.math("MULTIPLY", ray, N.rango(N.ruido(p, 55), 0.48, 0.6))
        col = N.mezcla(col, N.por(col, 3.2), N.math("MULTIPLY", ray, 0.8))
        col = N.por(col, N.rango(N.ruido(p, 260, 2), 0.3, 0.7, 0.8, 1.2))
        N.pon(bsdf.inputs["Metallic"], N.rango(oxido, 0, 1, 0.75, 0.1))
        rug_tex = N.rango(N.ruido(p, 70, 3), 0.35, 0.65, 0.3, 0.6)
        normal = N.relieve(N.ruido(p, 130, 3), 0.0012 * R, None, 0.6)
        normal = N.relieve(N.math("SUBTRACT", 0.0, ray), 0.0005 * R, normal, 0.6)
        arista_k, arista_col = 0.9, 3.5
    elif tipo == "madera":
        rug, espec = 0.6, 0.25
        ancha = N.ruido(N.vec(p, (1, 1, 0.06)), 60, 1, 0.4)
        col = con_color2(base, N.rango(ancha, 0.42, 0.6), (0.72, 0.0))
        fina = N.ruido(N.vec(p, (1, 1, 0.035), (3, 1, 2)), 260, 1, 0.4)
        lineas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", fina, 0.5)), 0.0, 0.07, 1.0, 0.0)
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", lineas, 0.45)))
        col = N.por(col, N.rango(N.ruido(p, 30, 4), 0.3, 0.7, 0.86, 1.14))
        normal = N.relieve(N.math("SUBTRACT", ancha, lineas), 0.0012 * R, None, 0.6)
        arista_k, arista_col = 0.6, 2.0
    elif tipo in ("hilo", "pelo"):
        at = N.nodo("ShaderNodeAttribute", attribute_name="tubo").outputs["Vector"]
        sep = N.nodo("ShaderNodeSeparateXYZ")
        N.pon(sep.inputs[0], at)
        cx, sy, s = sep.outputs
        if tipo == "hilo":
            rug, espec, sheen = 0.62, 0.3, 0.15
            th = N.math("ARCTAN2", sy, cx)
            # cordón torcido: dos cabos en hélice
            fase = N.math("ADD", th, N.math("MULTIPLY", s, 8.0))
            cabo = N.math("ABSOLUTE", N.math("SINE", N.math("MULTIPLY", fase, 0.5)))
            col = con_color2(base, N.rango(N.ruido(p, 90, 2), 0.45, 0.65), (0.75, 0.0))
            col = N.por(col, N.rango(cabo, 0.0, 0.75, 0.42, 1.2))
            col = N.por(col, N.rango(N.ruido(p, 600, 1), 0.35, 0.65, 0.85, 1.18))
            normal = N.relieve(N.math("POWER", cabo, 0.5), 0.0012 * R, None, 1.0)
            ao_min, arista_k = 0.55, 0.0
        else:
            rug, espec = 0.38, 0.3
            comb = N.nodo("ShaderNodeCombineXYZ")
            N.pon(comb.inputs[0], N.math("MULTIPLY", cx, 3.0))
            N.pon(comb.inputs[1], N.math("MULTIPLY", sy, 3.0))
            N.pon(comb.inputs[2], N.math("MULTIPLY", s, 0.12))
            vetas = N.ruido(N.vec(comb.outputs[0], (escala,) * 3), 3.0, 2.0, 0.65)
            finas = N.ruido(N.vec(comb.outputs[0], (escala,) * 3, (4, 4, 4)), 8.0, 1.0)
            col = con_color2(base, N.rango(finas, 0.5, 0.7), (0.6, 0.0))
            brillo = N.rango(vetas, 0.53, 0.7)
            azul = N.mezcla(N.por(col, 4.0), (0.09, 0.11, 0.16, 1), 0.5)
            col = N.mezcla(col, azul, N.math("MULTIPLY", brillo, 0.8))
            normal = N.relieve(N.math("ADD", vetas, finas), 0.0025 * R, None, 0.7)
            ao_min, arista_k = 0.35, 0.0
    else:  # liso
        rug, espec = 0.55, 0.3
        col = con_color2(base, N.rango(N.ruido(p, 24, 3), 0.45, 0.68), (0.86, 0.0))
        col = N.por(col, N.rango(N.ruido(p, 140, 2), 0.3, 0.7, 0.93, 1.07))
        normal = N.relieve(N.ruido(p, 90, 2), 0.0008 * R, None, 0.5)
        arista_k, ao_min = 0.2, 0.5

    # huecos oscuros (AO con tinte cálido) y aristas aclaradas (Bevel)
    ao = N.nodo("ShaderNodeAmbientOcclusion", samples=6)
    N.pon(ao.inputs["Distance"], aoi_dist)
    f_ao = N.rango(ao.outputs["AO"], 0.15, 0.95, 0.0, 1.0, False)
    sombra = N.mezcla(col, (ao_min * 0.85, ao_min * 0.62, ao_min * 0.55, 1), 1.0, "MULTIPLY")
    col = N.mezcla(sombra, col, f_ao)
    if arista_k > 0:
        bev = N.nodo("ShaderNodeBevel", samples=4)
        N.pon(bev.inputs["Radius"], 0.0035 / escala)
        dot = N.nodo("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        N.pon(dot.inputs[0], bev.outputs[0])
        N.pon(dot.inputs[1], geo.outputs["Normal"])
        borde = N.rango(N.math("SUBTRACT", 1.0, dot.outputs["Value"]), 0.008, 0.09, 0.0, arista_k)
        borde = N.math("MULTIPLY", borde, N.rango(f_ao, 0.5, 0.95))
        borde = N.math("MULTIPLY", borde, N.rango(N.ruido(p, 110, 3, 0.7), 0.36, 0.62, 0.25, 1.0))
        col = N.mezcla(col, N.mezcla(N.por(col, arista_col), (0.35, 0.24, 0.13, 1), 0.12), borde)

    N.pon(bsdf.inputs["Base Color"], col)
    if rugosidad is not None:
        N.pon(bsdf.inputs["Roughness"], rugosidad)
    else:
        N.pon(bsdf.inputs["Roughness"], rug_tex if rug_tex is not None else rug)
    N.pon(bsdf.inputs["Specular IOR Level"], espec)
    if sheen:
        N.pon(bsdf.inputs["Sheen Weight"], sheen)
        N.pon(bsdf.inputs["Sheen Roughness"], 0.5)
        N.pon(bsdf.inputs["Sheen Tint"], _lin4(tono(1.8, 0.05)))
    if tipo == "piel":
        N.pon(bsdf.inputs["Subsurface Weight"], 0.15)
        N.pon(bsdf.inputs["Subsurface Scale"], 0.008)
        N.pon(bsdf.inputs["Subsurface Radius"], (1.0, 0.6, 0.35))
    if normal is not None:
        N.pon(bsdf.inputs["Normal"], normal)
    if emision:
        N.pon(bsdf.inputs["Emission Color"], col)
        N.pon(bsdf.inputs["Emission Strength"], float(emision))
    m.diffuse_color = _lin4(color)
    return m


def pintar(objeto, color, capa="Col", sombreado=True, tono=None):
    """Color por vértice. color: '#rrggbb' / nombre de COLORES, o fn(co, no) -> (N,3) sRGB 0-1.
    Se guarda lineal. co y no en mundo. sombreado: en mallas de mechones multiplica el tono (raíz y surco
    oscuros, lomos y punta claros) para que cada mechón se lea como en la lámina.
    tono: dict de parámetros de tono_pluma() para mallas de plumas (sombra_raiz, sombra_estria, punta_clara, tono,
    veta)."""
    co, no = _verts(objeto)
    c = color(co, no) if callable(color) else np.tile(hex_rgb(color), (len(co), 1))
    c = np.asarray(c, np.float32)
    atr = atributo(objeto, "mechon") if sombreado else None
    if atr is not None:
        pelo = _atr_float(objeto, "pelo")
        if pelo is None:
            c = c * tono_mechon(atr)[:, None]
        else:       # plumas: raíz y fondo de estría oscuros, punta clara, tono por mechón
            c = c * tono_pluma(atr, pelo, **(tono or {}))[:, None]
    rel = atributo(objeto, "relieve") if sombreado else None
    if rel is not None:   # pelo corto de relieve_pelo(): fondos oscuros y tono por mechoncito
        osc, ton = float(objeto.get("pelo_oscurecer", 0.2)), float(objeto.get("pelo_tono", 0.05))
        c = c * ((1.0 - osc * rel[:, 2] * (1.0 - rel[:, 0]) ** 1.5) * (1.0 + ton * rel[:, 2] * (rel[:, 1] * 2 - 1)))[:, None]
    c = lineal(np.clip(c, 0, 1))
    me = objeto.data
    if capa in me.attributes:
        me.attributes.remove(me.attributes[capa])
    a = me.color_attributes.new(capa, "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", np.hstack([c, np.ones((len(c), 1), np.float32)]).astype(np.float32).ravel())
    return objeto


# ------------------------------------------------------------------ pelo, mechones y plumas (pelo.py)
sys.modules.setdefault("taller", sys.modules[__name__])
from pelo import *  # noqa: E402,F401,F403
from pelo import _unit, _atr_float  # noqa: E402,F401
from tela import *  # noqa: E402,F401,F403


# ------------------------------------------------------------------ cámaras
MOTOR = "BLENDER_EEVEE"   # "CYCLES" (GPU) o "BLENDER_WORKBENCH" (más rápido, sin luces)
MUESTRAS = 16
_AJUSTES = {}


def _base(az, el):
    d, r, u = F.ejes(az, el)
    return np.array(d), np.array(r), np.array(u)


def _proyecta(par, q):
    """par = (azimut, elevacion en radianes, inv = 1/distancia, s = px por unidad en el objetivo, cx, cy); q (N,3)
    relativos al objetivo. Devuelve px (N,2) dentro del recorte."""
    az, el, inv, s, cx, cy = par
    d, r, u = _base(math.degrees(az), math.degrees(el))
    w = 1.0 - (q @ d) * float(np.clip(inv, 0.001, 0.6))
    return np.stack([cx + s * (q @ r) / w, cy - s * (q @ u) / w], 1)


def ajustar_camara(nombre):
    """Cámara en perspectiva de una vista «puntos», por mínimos cuadrados (Levenberg-Marquardt, varios arranques).
    Devuelve {"p": parámetros de _proyecta, "obj": objetivo, "R": escala, "error": px medio, "errores": {punto: px}}."""
    if nombre in _AJUSTES:
        return _AJUSTES[nombre]
    v = vista(nombre)
    nombres = list(v["puntos"])
    datos = np.array([v["puntos"][n] for n in nombres], np.float64)
    meta = datos[:, :2] - np.array(v["caja"][:2], np.float64)
    pts = datos[:, 2:]
    obj = pts.mean(axis=0)
    Rr = max(float(np.linalg.norm(pts - obj, axis=1).max()), 1e-6)
    q = (pts - obj) / Rr
    w, h = v["caja"][2] - v["caja"][0], v["caja"][3] - v["caja"][1]
    s0 = float(np.linalg.norm(meta - meta.mean(0), axis=1).mean() / max(np.linalg.norm(q, axis=1).mean(), 1e-6))

    def res(p):
        e = (_proyecta(p, q) - meta).ravel()
        e = np.where(np.abs(e) > 8, np.sign(e) * np.sqrt(np.maximum(16 * np.abs(e) - 64, 0)), e)  # un punto mal no manda
        extra = [(p[2] - 0.12) * 2.0, max(abs(p[1]) - 1.5, 0) * 500, max(0.001 - p[2], 0) * 5000, max(p[2] - 0.6, 0) * 5000]
        return np.concatenate([e, extra])

    mejor, coste = None, 1e30
    for az in range(-180, 180, 45):
        for el in (0, 30, 65):
            p = np.array((math.radians(az), math.radians(el), 0.12, s0, meta[:, 0].mean(), meta[:, 1].mean()))
            lam = 1.0
            e = res(p)
            for _ in range(60):
                J = np.empty((len(e), 6))
                for i in range(6):
                    d = 1e-6 * max(1.0, abs(p[i]))
                    pp = p.copy()
                    pp[i] += d
                    J[:, i] = (res(pp) - e) / d
                A = J.T @ J
                try:
                    paso = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-9), -J.T @ e)
                except np.linalg.LinAlgError:
                    break
                e2 = res(p + paso)
                if e2 @ e2 < e @ e:
                    mejora = e @ e - e2 @ e2
                    p, e, lam = p + paso, e2, lam * 0.4
                    if mejora < 1e-6:
                        break
                else:
                    lam *= 5.0
                    if lam > 1e9:
                        break
            if e @ e < coste and p[3] > 0:
                mejor, coste = p, float(e @ e)
    err = np.linalg.norm(_proyecta(mejor, q) - meta, axis=1)
    par = {"p": mejor, "obj": obj, "R": Rr, "error": float(err.mean()), "errores": dict(zip(nombres, err.tolist()))}
    peor = int(err.argmax())
    print("AJUSTE %s: azimut %.1f elevación %.1f distancia %.2f u | error medio %.1f px, peor %s %.1f px"
          % (nombre, math.degrees(mejor[0]), math.degrees(mejor[1]), Rr / mejor[2], err.mean(), nombres[peor], err[peor]),
          flush=True)
    if err.mean() > 4:
        print("AVISO %s: la cámara no encaja bien con los puntos; revisa: %s"
              % (nombre, ", ".join("%s %.0f" % (n, e) for n, e in sorted(par["errores"].items(), key=lambda t: -t[1])[:4])))
    _AJUSTES[nombre] = par
    return par


def _preparar(motor=None, muestras=None):
    sc = bpy.context.scene
    sc.render.engine = motor or MOTOR
    n = int(muestras or MUESTRAS)
    if sc.render.engine == "BLENDER_EEVEE":
        sc.eevee.taa_render_samples = n
        sc.eevee.use_shadows = True
    elif sc.render.engine == "CYCLES":
        try:
            pref = bpy.context.preferences.addons["cycles"].preferences
            for tipo in ("OPTIX", "CUDA"):
                try:
                    pref.compute_device_type = tipo
                    pref.get_devices()
                    for d in pref.devices:
                        d.use = d.type == tipo
                    sc.cycles.device = "GPU"
                    break
                except TypeError:
                    continue
        except Exception as e:
            print("AVISO Cycles sin GPU:", e)
        c = sc.cycles
        c.samples = n
        c.use_adaptive_sampling = True
        c.adaptive_threshold = 0.02
        c.use_denoising = True
        sc.render.use_persistent_data = True
    else:
        sh = sc.display.shading
        sh.light, sh.color_type = "STUDIO", "VERTEX"
        sh.show_cavity, sh.cavity_type = True, "BOTH"
        sc.display.render_aa = "8"
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    w = sc.world or bpy.data.worlds.new("mundo")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = tuple(float(x) for x in lineal(hex_rgb("#f1e6da"))) + (1.0,)
    bg.inputs["Strength"].default_value = 0.55
    # objetos sin material (los que traen el suyo no se tocan)
    for ob in sc.objects:
        if ob.type == "MESH" and not ob.name.startswith("_") and len(ob.data.vertices):
            if not ob.data.materials or ob.data.materials[0] is None:
                if "Col" not in ob.data.attributes:
                    pintar(ob, "base")
                poner(ob, material())


def _luces(azimut):
    """Soles que giran con la cámara: principal cálida arriba-izquierda, relleno y contra."""
    defs = (("_sol_principal", -35, 48, 2.4, (1.0, 0.95, 0.88), 20, True),
            ("_sol_relleno", 50, 15, 0.7, (0.88, 0.9, 1.0), 40, False),
            ("_sol_contra", 160, 40, 1.4, (1.0, 0.93, 0.84), 20, False))
    for n, az, el, fuerza, color, ang, sombra in defs:
        ob = bpy.data.objects.get(n)
        if ob is None:
            ob = bpy.data.objects.new(n, bpy.data.lights.new(n, "SUN"))
        if ob.name not in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.link(ob)
        ob.data.energy, ob.data.color, ob.data.angle = fuerza, color, math.radians(ang)
        ob.data.use_shadow = sombra
        ob.rotation_euler = (math.radians(90 - el), 0, math.radians(azimut + az))


def _render(pos, azimut, elevacion, w, h, ortho=None, lente=None, shift=(0.0, 0.0), motor=None, muestras=None):
    """RGBA (h,w,4) con fondo transparente. shift en fracciones del ANCHO (sensor horizontal)."""
    _preparar(motor, muestras)
    _luces(azimut)
    sc = bpy.context.scene
    cam = bpy.data.objects.get("_camara")
    if cam is None:
        cam = bpy.data.objects.new("_camara", bpy.data.cameras.new("_camara"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cd = cam.data
    cd.sensor_fit = "HORIZONTAL"
    cd.sensor_width = 36
    cd.clip_start, cd.clip_end = 0.01, 1000
    if ortho:
        cd.type, cd.ortho_scale = "ORTHO", ortho
    else:
        cd.type, cd.lens = "PERSP", lente
    cd.shift_x, cd.shift_y = shift
    cam.location = tuple(float(x) for x in pos)
    cam.rotation_euler = (math.radians(90 - elevacion), 0, math.radians(azimut))
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = int(w), int(h), 100
    os.makedirs(CAPTURAS or bpy.app.tempdir, exist_ok=True)
    tmp = os.path.join(CAPTURAS or bpy.app.tempdir, "_render_%d.png" % os.getpid())
    sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    a = cargar(tmp).copy()
    os.remove(tmp)
    return a


# ------------------------------------------------------------------ poses
_OCULTOS = None        # estado hide_render antes de elegir colección
_CON_ACCION = []       # objetos a los que aplicar_pose puso una acción


def limpiar_animacion():
    """Quita acciones y pistas y deja los huesos en reposo (como queda el modelo sin animar)."""
    for ob in bpy.context.scene.objects:
        ad = ob.animation_data
        if ad:
            ad.action = None
            ad.use_nla = False
        if ob.type == "ARMATURE":
            for pb in ob.pose.bones:
                pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()


def aplicar_pose(pose):
    """None = como estaba. "accion" o "accion@12" = esa animación en ese fotograma (por defecto el primero).
    Si no hay acción con ese nombre, la colección que se llame así pasa a ser lo único visible."""
    global _OCULTOS
    sc = bpy.context.scene
    if _OCULTOS is not None:
        for ob, h in _OCULTOS:
            ob.hide_render = h
        _OCULTOS = None
    if _CON_ACCION:
        limpiar_animacion()
        _CON_ACCION.clear()
    if not pose:
        return
    nombre, _, foto = pose.partition("@")
    puestas = []
    for ob in sc.objects:
        ad = ob.animation_data
        if not ad:
            continue
        for t in ad.nla_tracks:
            if t.name == nombre and t.strips:
                s = t.strips[0]
                puestas.append((ob, s.action, getattr(s, "action_slot", None)))
                break
    if not puestas:
        acciones = [a for a in bpy.data.actions if a.name == nombre or a.name.startswith(nombre + "_")]
        esqueletos = [o for o in sc.objects if o.type == "ARMATURE"]
        for a in acciones:
            resto = a.name[len(nombre) + 1:]
            ob = sc.objects.get(resto) or (esqueletos[0] if esqueletos else None)
            if ob:
                puestas.append((ob, a, None))
    if puestas:
        for ob, accion, hueco in puestas:
            ad = ob.animation_data or ob.animation_data_create()
            ad.use_nla = False
            ad.action = accion
            if hasattr(ad, "action_slot"):
                if hueco is None and len(accion.slots):
                    hueco = accion.slots[0]
                if hueco is not None:
                    ad.action_slot = hueco
            _CON_ACCION.append(ob)
        sc.frame_set(int(foto) if foto else int(puestas[0][1].frame_range[0]))
        bpy.context.view_layer.update()
        return
    col = bpy.data.collections.get(nombre)
    if col is not None:
        dentro = set(col.all_objects)
        _OCULTOS = [(o, o.hide_render) for o in sc.objects]
        for o in sc.objects:
            if not o.name.startswith("_") and o.type not in ("ARMATURE", "LIGHT", "CAMERA"):
                o.hide_render = o not in dentro
        return
    raise ErrorFicha("No hay ni acción ni colección «%s». Acciones: %s. Colecciones: %s"
                     % (nombre, ", ".join(a.name for a in bpy.data.actions) or "ninguna",
                        ", ".join(c.name for c in bpy.data.collections) or "ninguna"))


# ------------------------------------------------------------------ render y comparación
def render_vista(nombre, escala=1.0, margen=0, motor=None, muestras=None):
    """RGBA del modelo con el MISMO encuadre que la vista de la lámina, a `escala`; margen = px de lámina añadidos
    alrededor (para ver lo que el modelo sobresale de la caja). Aplica la pose de la vista."""
    v = vista(nombre)
    aplicar_pose(v.get("pose"))
    x0, y0, x1, y1 = v["caja"]
    w0, h0 = x1 - x0 + 2 * margen, y1 - y0 + 2 * margen
    w, h = round(w0 * escala), round(h0 * escala)
    if v["tipo"] == "orto":
        az, el, s = v["azimut"], v["elevacion"], v["px_por_unidad"]
        d, _, _ = _base(az, el)
        ax, ay = v["ancla_px"][0] - x0 + margen, v["ancla_px"][1] - y0 + margen
        lo, hi = caja_escena()
        D = float(np.linalg.norm(hi - lo)) + float(np.linalg.norm(np.array(v["ancla_3d"]) - (lo + hi) * 0.5)) + 5
        pos = np.array(v["ancla_3d"], np.float64) + d * D
        orto = (w / escala) / s
    else:
        p = ajustar_camara(nombre)
        az_r, el_r, inv, s, cx, cy = p["p"]
        az, el = math.degrees(az_r), math.degrees(el_r)
        d, _, _ = _base(az, el)
        dist = p["R"] / float(np.clip(inv, 0.001, 0.6))
        s = s / p["R"]
        pos = p["obj"] + d * dist
        ax, ay = cx + margen, cy + margen
        lente = s * dist * 36 / (w / escala)
    shift = ((w / 2 - ax * escala) / w, (ay * escala - h / 2) / w)
    # orto con ancho > alto o al revés: con sensor horizontal, ortho_scale es siempre el ancho visible
    if v["tipo"] == "orto":
        return _render(pos, az, el, w, h, ortho=orto, shift=shift, motor=motor, muestras=muestras)
    return _render(pos, az, el, w, h, lente=lente, shift=shift, motor=motor, muestras=muestras)


def _sobre(a, color):
    al = a[:, :, 3:4]
    c = hex_rgb(color) if isinstance(color, str) else np.asarray(color, np.float32)
    return (a[:, :, :3] * al + c * (1 - al)).astype(np.float32)


def caja_escena():
    """(minimo, maximo) de las mallas visibles en render, ya deformadas."""
    dg = bpy.context.evaluated_depsgraph_get()
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.hide_render or ob.name.startswith("_"):
            continue
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        n = len(me.vertices)
        if n:
            co = np.empty(n * 3, np.float32)
            me.vertices.foreach_get("co", co)
            M = np.array(ev.matrix_world)
            co = co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
            lo, hi = np.minimum(lo, co.min(0)), np.maximum(hi, co.max(0))
        ev.to_mesh_clear()
    if lo[0] > hi[0]:
        lo, hi = np.zeros(3), np.ones(3)
    return lo, hi


def mascara_lamina(nombre):
    """Silueta de la lámina en una vista, a tamaño 1x."""
    v = vista(nombre)
    return R.silueta_vista(lamina_entera(v["_lamina"]), v, FICHA["fondo"])


def _caja_de(m):
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return None
    return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1


def medir(nombre, escala=None, motor=None, muestras=None):
    """Renderiza la vista y la mide contra la lámina. Devuelve dict con:
    ancho, alto (modelo − lámina, px de lámina) y ancho_pc, alto_pc (%); izquierda, derecha, arriba, abajo (+ = el
    modelo sobresale por ese lado, − = le falta) y *_pc (% del ancho o alto del dibujo); iou; color (diferencia media
    0-255 donde coinciden las dos siluetas); y las imágenes ref, modelo, contorno, rgba (con el recorte de la vista)."""
    v = vista(nombre)
    x0, y0, x1, y1 = [int(c) for c in v["caja"]]
    w0, h0 = x1 - x0, y1 - y0
    if escala is None:
        escala = float(np.clip(900.0 / max(w0, h0), 1.0, 3.0))
    m = int(round(max(w0, h0) * 0.2))
    rgba = render_vista(nombre, escala, m, motor, muestras)
    H, W = rgba.shape[:2]
    ml1 = np.pad(mascara_lamina(nombre), m)
    ml = escalar(ml1.astype(np.float32)[:, :, None], W, H)[:, :, 0] > 0.5
    mm = rgba[:, :, 3] > 0.5
    mc = int(round(m * escala))
    wr, hr = round(w0 * escala), round(h0 * escala)
    dentro = (slice(mc, mc + hr), slice(mc, mc + wr))
    r = {"vista": nombre, "escala": escala}
    if v.get("detalle"):     # primer plano: todo se compara solo dentro de la caja
        solo = np.zeros_like(mm)
        solo[dentro] = True
        mm &= solo
    cl, cm = _caja_de(ml), _caja_de(mm)
    if cl is None:
        print("AVISO %s: no se ve ningún dibujo en la caja (revisa caja, fondo y tolerancia)" % nombre)
    if cm is None:
        print("AVISO %s: el modelo no sale en el encuadre" % nombre)
    r["iou"] = float((ml & mm).sum()) / max(float((ml | mm).sum()), 1.0)
    if cl and cm:
        li, ld, lar, lab = [c / escala for c in cl]
        mi, md, mar, mab = [c / escala for c in cm]
        an, al = ld - li, lab - lar
        for k, val, base in (("ancho", (md - mi) - an, an), ("alto", (mab - mar) - al, al), ("izquierda", li - mi, an),
                             ("derecha", md - ld, an), ("arriba", lar - mar, al), ("abajo", mab - lab, al)):
            r[k], r[k + "_pc"] = float(val), float(100.0 * val / max(base, 1e-6))
        if cm[0] == 0 or cm[1] == W or cm[2] == 0 or cm[3] == H:
            print("AVISO %s: el modelo se sale hasta del margen; las diferencias de caja se quedan cortas" % nombre)
        if not v.get("detalle") and (cl[0] <= mc or cl[2] <= mc or cl[1] >= mc + wr - 1 or cl[3] >= mc + hr - 1):
            print("AVISO %s: el dibujo toca el borde de la caja: agranda «caja», quita con «tapar» lo que no sea el objeto "
                  "o, si es un primer plano, pon «detalle»: true" % nombre)
    r["fuera"] = bool(mm.sum() > mm[dentro].sum())
    if r["fuera"]:
        print("AVISO %s: el modelo sobresale de la caja; en las imágenes sale cortado (las medidas sí lo cuentan)" % nombre)
    ref = escalar(lamina(nombre), wr, hr)
    modelo = _sobre(rgba[dentro], FONDO)
    comun = (ml & mm)[dentro]
    r["color"] = float(np.abs(ref - modelo)[comun].mean() * 255.0) if comun.any() else float("nan")
    borde = ml.copy()
    for k in range(1, 3):
        borde &= np.roll(ml, k, 0) & np.roll(ml, -k, 0) & np.roll(ml, k, 1) & np.roll(ml, -k, 1)
    contorno = modelo.copy()
    contorno[(ml & ~borde)[dentro]] = (1.0, 0.02, 0.02)
    r.update(ref=ref, modelo=modelo, contorno=contorno, rgba=rgba[dentro], comun=comun)
    return r


def resumen(r):
    """Una línea con las medidas de medir()."""
    if "ancho" not in r:
        return "%s: sin medidas (IoU %.3f)" % (r["vista"], r["iou"])
    return ("%s: IoU %.3f | ancho %+.1f px (%+.1f%%) | alto %+.1f px (%+.1f%%) | izq %+.1f (%+.1f%%) | der %+.1f (%+.1f%%) | "
            "arriba %+.1f (%+.1f%%) | abajo %+.1f (%+.1f%%) | color %.1f"
            % (r["vista"], r["iou"], r["ancho"], r["ancho_pc"], r["alto"], r["alto_pc"], r["izquierda"],
               r["izquierda_pc"], r["derecha"], r["derecha_pc"], r["arriba"], r["arriba_pc"], r["abajo"], r["abajo_pc"],
               r["color"]))


def _rotulo(lineas, ancho, escala=2):
    """Franja blanca con texto; parte las líneas largas por « | »."""
    filas = []
    for t in lineas:
        act = ""
        for trozo in t.split(" | "):
            cand = (act + " | " + trozo) if act else trozo
            if act and ancho_texto(cand, escala) > ancho:
                filas.append(act)
                act = trozo
            else:
                act = cand
        filas.append(act)
    while escala > 1 and max(ancho_texto(f, escala) for f in filas) > ancho:
        escala -= 1
    a = np.ones((len(filas) * 10 * escala + 6, ancho, 3), np.float32)
    for i, f in enumerate(filas):
        texto(a, 4, 3 + i * 10 * escala, f, escala=escala, fondo=None)
    return a


def fila_de(r, alto=None, ancho=None, ampliar=1.0, extra=()):
    """Imagen [lámina | modelo | contorno] de lo que devuelve medir(), con su rótulo. alto, ancho = tope de cada imagen;
    ampliar > 1 deja agrandarla hasta ese tope; extra = líneas de más para el rótulo."""
    ims = [r["ref"], r["modelo"], r["contorno"]]
    h, w = ims[0].shape[:2]
    k = min(ampliar, alto / h if alto else ampliar, ancho / w if ancho else ampliar)
    if k != 1.0:
        w, h = max(1, round(w * k)), max(1, round(h * k))
        ims = [(reducir if k < 1.0 else escalar)(i, w, h) for i in ims]
    w_col = max(w, ancho_texto("CONTORNO", 2) + 8)
    piezas = []
    for t, im in zip(("LÁMINA", "MODELO", "CONTORNO"), ims):
        col = np.ones((h + 22, w_col, 3), np.float32)
        texto(col, 4, 2, t, escala=2, fondo=None)
        col[22:, (w_col - w) // 2:(w_col - w) // 2 + w] = im
        piezas += [col, np.full((h + 22, 8, 3), 0.25, np.float32)]
    cuerpo = np.concatenate(piezas[:-1], axis=1)
    lineas = [resumen(r)]
    if r.get("fuera"):
        lineas.append("EL MODELO SOBRESALE DE LA CAJA: aquí sale cortado")
    if vista(r["vista"]).get("manda"):
        lineas.append("MANDA: " + vista(r["vista"])["manda"])
    lineas += list(extra)
    if cuerpo.shape[1] < 900:
        cuerpo = np.concatenate([cuerpo, np.ones((cuerpo.shape[0], 900 - cuerpo.shape[1], 3), np.float32)], axis=1)
    return np.concatenate([_rotulo(lineas, cuerpo.shape[1]), cuerpo], axis=0).astype(np.float32)


def apilar(filas, sep=10):
    """Apila imágenes RGB en vertical con una raya de `sep` px entre ellas."""
    W = max(f.shape[1] for f in filas)
    out = []
    for f in filas:
        q = np.ones((f.shape[0], W, 3), np.float32)
        q[:, :f.shape[1]] = f
        out += [q, np.full((sep, W, 3), 0.25, np.float32)]
    return np.concatenate(out[:-1], 0).astype(np.float32)


def _ruta(salida):
    r = salida if os.path.isabs(salida) else os.path.join(CAPTURAS, salida)
    if not r.lower().endswith(".png"):
        r += ".png"
    os.makedirs(os.path.dirname(r), exist_ok=True)
    return r


def comparar(nombre, salida=None, escala=None, motor=None, muestras=None):
    """PNG [lámina | modelo | contorno de la lámina en rojo sobre el modelo] en CAPTURAS. Devuelve el IoU de
    siluetas. Ojo: con una parte suelta las medidas no valen nada; mira la imagen."""
    r = medir(nombre, escala, motor, muestras)
    ruta = _ruta(salida or "cmp_%s" % nombre)
    guardar(ruta, fila_de(r))
    print("COMPARAR %s -> %s" % (resumen(r), ruta), flush=True)
    return r["iou"]


def render_libre(objetivo=None, azimut=0, elevacion=10, ancho=None, w=900, h=700, salida=None, motor=None,
                 muestras=None):
    """Vista ortográfica libre hacia `objetivo` (por defecto el centro de la escena); ancho = ancho visible en
    unidades (por defecto, que quepa todo). Devuelve RGB sobre el color del papel."""
    lo, hi = caja_escena()
    if objetivo is None:
        objetivo = (lo + hi) * 0.5
    if ancho is None:
        ancho = float(np.linalg.norm(hi - lo)) * 1.05 * max(1.0, w / h)
    d, _, _ = _base(azimut, elevacion)
    pos = np.array(objetivo, np.float64) + d * (float(np.linalg.norm(hi - lo)) + 5)
    img = _sobre(_render(pos, azimut, elevacion, w, h, ortho=ancho, motor=motor, muestras=muestras), FONDO)
    if salida:
        guardar(_ruta(salida), img)
    return img


def hoja(salida, objetivo=None, ancho=None, vistas=((90, 0), (40, 12), (140, 14), (0, 5)), w=700, h=520,
         motor=None, muestras=None):
    """Varias vistas libres (azimut, elevación) en una rejilla de dos columnas."""
    imgs = [render_libre(objetivo, az, el, ancho, w, h, motor=motor, muestras=muestras) for az, el in vistas]
    if len(imgs) % 2:
        imgs.append(np.full_like(imgs[0], 0.25))
    filas = [np.concatenate([imgs[i], np.full((h, 6, 3), 0.25, np.float32), imgs[i + 1]], axis=1)
             for i in range(0, len(imgs), 2)]
    ruta = _ruta(salida)
    guardar(ruta, np.concatenate(filas, axis=0).astype(np.float32))
    print("HOJA ->", ruta, flush=True)
    return ruta


# cámara A4 de escenas (camara_perspectiva_3d.gd, preset de entrada): FOV vertical 55, 36° de elevación, 7 u
JUEGO = {"azimut": [0, 35, 180], "elevacion": 36, "fov": 55, "distancia": 7.0, "pantalla_alto": 1080, "escala": 1.0}


def render_juego(azimut=0, factor=1.0, fondo="#707e62", motor=None, muestras=None):
    """El modelo como se ve en el juego (perspectiva; ficha «juego»). factor=1: tamaño REAL en una pantalla de
    pantalla_alto px; factor>1: la misma vista, ampliada renderizando con más píxeles."""
    j = dict(JUEGO, **(FICHA or {}).get("juego", {}))
    lo, hi = caja_escena()
    c = (lo + hi) * 0.5
    dist = float(j["distancia"]) / float(j["escala"])
    f = 0.5 * j["pantalla_alto"] / math.tan(math.radians(j["fov"]) / 2)
    tam = float(np.linalg.norm(hi - lo))
    lado = int(math.ceil(f * tam / max(dist - tam / 2, dist * 0.3) * 1.05 * factor))
    lado = max(16, min(lado, 1600))
    d, _, _ = _base(azimut, j["elevacion"])
    return _sobre(_render(c + d * dist, azimut, j["elevacion"], lado, lado, lente=f * factor * 36 / lado, motor=motor,
                          muestras=muestras), fondo)


# ------------------------------------------------------------------ escenas
def nueva():
    """Escena vacía lista para esculpir y renderizar."""
    global _COL_ACTUAL, _OCULTOS
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _COL_ACTUAL = None
    _OCULTOS = None
    _CON_ACCION.clear()
    _BVH.clear()


def guardar_parte(nombre):
    """Guarda output/<tema>/partes/<nombre>.blend con la colección <nombre> (si no existe, mete ahí todos los
    objetos)."""
    _exige_ficha()
    col = bpy.data.collections.get(nombre)
    if col is None:
        col = coleccion(nombre)
        for o in list(bpy.context.scene.collection.objects):
            if not o.name.startswith("_"):
                col.objects.link(o)
                bpy.context.scene.collection.objects.unlink(o)
    for o in col.all_objects:
        if o.type == "MESH":
            _exige_finitos(o.name, _coords(o.data))
            if not o.data.materials or o.data.materials[0] is None:
                poner(o, material())
    os.makedirs(PARTES, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0  # sin copias .blend1
    ruta = os.path.join(PARTES, nombre + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta, copy=True, compress=True)
    print("PARTE ->", ruta, "(%d objetos)" % len(col.all_objects), flush=True)
    return ruta


def cargar_partes(lista):
    """Añade las colecciones de partes/<n>.blend a la escena. Devuelve las que ha cargado."""
    _exige_ficha()
    hechas = []
    for n in lista:
        ruta = os.path.join(PARTES, n + ".blend")
        if not os.path.exists(ruta):
            print("AVISO falta la parte", ruta)
            continue
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.collections = [c for c in de.collections if c == n] or list(de.collections)
        for c in a.collections:
            bpy.context.scene.collection.children.link(c)
            hechas.append(c)
    return hechas
