# -*- coding: utf-8 -*-
"""Espada mellada del guerrero de la tapadera (pieza suelta).
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\espada.py -Argumentos "r1"

Qué la hace distinta de una genérica: más cuchilla de carnicero que espada, casi tan ancha como la mitad de su largo; se
curva hacia el lado de las mellas y ensancha hacia la punta, cortada en chaflán; tres mordiscos con diente y bisel claro
que ondula con ellos; el acero se abre como una trompeta hasta el canto de un disco macizo ribeteado de cobre rosado, y el
mango de cuero nace directamente del disco y acaba en un pomo ancho y plano.
La lámina solo la enseña empuñada y algo de lado: los contornos van en px de ese dibujo y plano() los endereza.
Origen en el centro del puño, hoja hacia +Z, plano de la hoja XZ, mellas hacia +X.
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _AQUI)
from bulto import u, T  # noqa: E402

VOX = 0.0016
# ------------------------------------------------------------------ del dibujo al plano de la hoja
G = np.array([151.5, 440.0])             # centro del borde del cazo en la lámina
A = np.array([-0.625, -0.78])             # hacia dónde sale la hoja en la imagen
A = A / np.linalg.norm(A)
B = np.array([-A[1], A[0]])              # hacia las mellas
C_VISTA = 0.90                           # la hoja viene un poco hacia el que mira: acortada a 0,9
S_VISTA = math.sqrt(1 - C_VISTA ** 2)
Z_CAZO, Z_POMO = u(46), u(-37.5)         # centro del disco de la guarda y del pomo, desde el centro del puño


def plano(pts):
    """px de la lámina -> (x, z) en el plano de la hoja."""
    q = np.asarray(pts, np.float64) - G
    return np.stack([u(q @ B), Z_CAZO + u(q @ A) / C_VISTA], -1)


def curva(pts, seg=5):
    q = plano(pts)
    q3 = np.stack([q[:, 0], 0 * q[:, 0], q[:, 1]], -1)
    return T.catmull(q3, seg)[0][:, [0, 2]]


# contorno por tramos; en cada unión queda una esquina viva
TRAMOS = [
    [(172, 441), (160, 426), (152, 417), (148, 410), (149, 404), (152.5, 397), (152.5, 391)],                       # mella del talón y su diente
    [(152.5, 391), (147, 386), (138, 383.5), (130, 379), (125.5, 372), (124.5, 364)],                   # segunda mella
    [(124.5, 364), (120.5, 357), (113, 353), (105, 352), (98.5, 351), (95, 346), (95.5, 340), (98, 335)],   # tercera
    [(98, 335), (92, 328.5), (82, 322), (72, 317), (63, 316), (57, 317.5)],                             # chaflán de la punta
    [(57, 317.5), (53.5, 327), (51.5, 342), (52, 357), (54.5, 372), (59, 387), (65, 400), (72, 410), (80, 415.5), (88, 417)],   # filo
    [(88, 417), (96, 422), (104, 432), (111, 441.5), (117, 447), (122.5, 448.5), (127, 445), (130.5, 441)],                             # talón
    [(130.5, 441), (138, 448), (152, 462), (172, 441)],                                                 # raíz, metida en el cazo
]
CONTORNO = np.concatenate([curva(t)[:-1] for t in TRAMOS])
# meseta: por dentro, la cara plana; de ella al contorno, los biseles
MESETA = np.concatenate([curva(t)[:-1] for t in (
    [(60, 322), (72, 339), (81, 341), (89, 338.5)], [(89, 338.5), (89, 345), (92, 353), (98, 362), (107, 369), (115, 370), (119, 365)],
    [(119, 365), (118, 372), (121.5, 381), (129, 391.5), (136, 395), (144, 393)],
    [(144, 393), (141, 398), (141, 406), (142, 415), (146, 432), (153, 452)],
    [(153, 452), (143, 446), (131, 435), (122, 424), (113, 415), (104, 401), (92, 391), (80, 386), (72, 373), (69, 357), (69, 343), (60, 322)])])
# óxido: vetas (px de la lámina, ancho en px) y manchas (centro, semiejes)
VETAS = [([(57, 360), (63, 361), (67, 364), (68, 354), (71, 341)], 1.3), ([(70, 371), (76, 383), (90, 390), (105, 400), (110, 411), (116, 423)], 1.7),
         ([(112, 423), (118, 422), (126, 427), (131, 434), (132, 440)], 2.0), ([(72, 340), (82, 342), (90, 355), (95, 378)], 1.2),
         ([(131, 416), (134, 424), (140, 433), (143, 444), (140, 449)], 1.7), ([(146, 444), (152, 437), (156, 429), (159, 421)], 2.0),
         ([(166, 429), (169, 427)], 1.6), ([(80, 327), (79, 332), (82, 340)], 0.6), ([(96, 360), (102, 366)], 1.4),
         ([(135, 395), (140, 396)], 1.8), ([(73, 388), (75, 392)], 2.2)]
MANCHAS = [[(71, 339), (80, 343), (87, 356), (94, 377), (91, 389), (80, 385), (72, 372), (69, 357)],
           [(72, 402), (82, 395), (94, 394), (106, 402), (117, 423), (106, 418), (96, 409), (84, 406)]]


def poligono(x, z, V):
    """Distancia con signo a un polígono cerrado (negativa dentro)."""
    x, z = np.asarray(x, np.float32), np.asarray(z, np.float32)
    V = np.asarray(V, np.float32)
    d = np.full(x.shape, 1e9, np.float32)
    dentro = np.zeros(x.shape, bool)
    for (ax, az), (bx, bz) in zip(V, np.roll(V, -1, 0)):
        ex, ez = bx - ax, bz - az
        px, pz = x - ax, z - az
        h = np.clip((px * ex + pz * ez) / max(ex * ex + ez * ez, 1e-14), 0, 1)
        d = np.minimum(d, (px - ex * h) ** 2 + (pz - ez * h) ** 2)
        if az != bz:
            dentro ^= ((az > z) != (bz > z)) & (x < ex * (z - az) / ez + ax)
    d = np.sqrt(d)
    return np.where(dentro, -d, d)


def hoja(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    # canto algo irregular, como chapa cortada a golpes
    q = np.stack([x, 0 * x, z], -1)
    d = poligono(x, z, CONTORNO) + u(0.5) * T.ruido(q, 38.0, 2, 4)
    m = np.maximum(poligono(x, z, MESETA), 0.0)
    t = np.clip(-d, 0, None) / np.maximum(np.clip(-d, 0, None) + m, 1e-6)
    lado = T.suave(x, *(np.array([-0.01, 0.03]) + 0.0))          # el lado de las mellas acaba más grueso que el filo
    canto = u(1.1) + u(1.1) * lado
    h = canto + (u(6.2) - canto) * t
    # abolladuras blandas y golpes de martillo
    h = h + u(0.55) * T.ruido(q, 22.0, 2, 9) * np.clip(t * 1.5, 0, 1) - u(0.5) * np.clip(1 - T.celdas(q, 26.0, 2)[0] * 2.4, 0, 1)
    e = np.abs(y) - h
    return T.inter_s(d, e * 0.85, u(0.8)).astype(np.float32)


# ------------------------------------------------------------------ guarda, mango y pomo
LADEO = math.radians(11.0)                # cazo y pomo no van a escuadra: suben por el lado de las mellas
RX, RY = u(38.5), u(32)
ALTO = u(24)                             # hasta dónde sube la trompeta desde el disco


def _disco(p, z):
    """Coordenadas propias de un disco ladeado a la altura z."""
    c, s = math.cos(LADEO), math.sin(LADEO)
    x, zz = p[:, 0], p[:, 2] - z
    return np.stack([x * c + zz * s, p[:, 1], -x * s + zz * c], -1).astype(np.float32)


def guarda(p):
    """Disco macizo de labio redondo; encima, el acero de la hoja se abre de canto a canto. Todo una pieza con la hoja."""
    q = _disco(p, Z_CAZO)
    r = np.sqrt((q[:, 0] / RX) ** 2 + (q[:, 1] / RY) ** 2)
    fuera = (r - 1.0) * np.hypot(q[:, 0], q[:, 1]) / np.maximum(r, 1e-4)
    b = u(3.4)
    qa, qb = fuera + b, np.abs(q[:, 2] - u(1.6)) - u(4.4) + b
    disco = np.hypot(np.maximum(qa, 0), np.maximum(qb, 0)) + np.minimum(np.maximum(qa, qb), 0) - b
    h = np.clip((q[:, 2] - u(3.0)) / ALTO, 0, 1)
    k = (1 - h) ** 2.3
    # arriba acaba por dentro de la hoja, y más corta por el talón, para no tapar su muesca
    ax, ay = u(13.0) + k * (RX * 0.93 - u(13.0)), u(3.0) + k * (RY * 0.93 - u(3.0))
    e = np.sqrt(((q[:, 0] - u(3.5) * (1 - k)) / ax) ** 2 + (q[:, 1] / ay) ** 2)
    cono = (e - 1.0) * np.hypot(q[:, 0], q[:, 1]) / np.maximum(e, 1e-3) * 0.62
    cono = np.maximum(cono, np.maximum(q[:, 2] - u(3.0) - ALTO, u(1.0) - q[:, 2]))
    d = T.union_s(disco, cono, u(3.0)) + u(0.4) * T.ruido(p, 20.0, 2, 31)
    return T.union_s(d, np.maximum(hoja(p), u(1.0) - q[:, 2]), u(4)).astype(np.float32)      # la hoja no asoma por debajo


def canto(p):
    """Ribete de cobre alrededor del disco, por el lado del mango."""
    q = _disco(p, Z_CAZO)
    r = np.sqrt((q[:, 0] / RX) ** 2 + (q[:, 1] / RY) ** 2)
    fuera = (r - 1.01) * np.hypot(q[:, 0], q[:, 1]) / np.maximum(r, 1e-4)
    grueso = u(2.7) + u(0.35) * T.ruido(p, 16.0, 2, 8)
    return (np.hypot(fuera, q[:, 2] + u(1.6)) - grueso).astype(np.float32)


def mango(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    fi = np.arctan2(y, x)
    paso = u(13.0)
    f = (z / paso + fi / (2 * math.pi)) % 1.0
    vuelta = u(1.5) * (np.clip(f / 0.16, 0, 1) ** 0.6 * (1 - 0.45 * f))              # tira de cuero solapada en espiral
    r = u(9.0) + u(1.4) * np.cos(np.clip(z / u(40), -1, 1) * math.pi / 2) + vuelta + u(0.4) * T.ruido(p, 40.0, 2, 3)
    d = (np.hypot(x, y * 1.12) - r) * 0.8
    return np.maximum(d, np.maximum(z - Z_CAZO, (Z_POMO - u(2)) - z)).astype(np.float32)


def pomo(p):
    q = _disco(p, Z_POMO)
    r = np.sqrt(q[:, 0] ** 2 + (q[:, 1] * 1.10) ** 2)
    fi = np.arctan2(q[:, 1], q[:, 0])
    qa, qb = np.maximum(r - u(24) + u(4.8), 0), np.maximum(np.abs(q[:, 2]) - u(5.6) + u(4.8), 0)
    d = np.hypot(qa, qb) - u(4.8)
    d = T.union_s(d, T.elipsoide(q, (0, 0, u(3)), (u(15), u(14), u(6.5))), u(4))
    costura = np.exp(-((q[:, 2] - u(2.0)) / u(0.8)) ** 2) * (r > u(17))              # dos tapas cosidas por el canto
    arrugas = T.ruido(np.stack([np.cos(fi) * 3, np.sin(fi) * 3, r * 14], -1).astype(np.float32), 1.0, 2, 6)
    return (d + u(1.0) * costura - u(0.6) * arrugas).astype(np.float32)


# ------------------------------------------------------------------ color
def _visto(co):
    """Dónde cae cada punto en la lámina, llevado al plano de la hoja: así el óxido del disco queda donde está dibujado."""
    y = np.abs(co[:, 1]) * 414.0
    px = G + np.outer(co[:, 0] * 414.0, B) + np.outer((co[:, 2] - Z_CAZO) * 414.0 * C_VISTA, A) + np.outer(y, (0.2725, 0.340))
    return plano(px).T


def _oxido(co):
    """(vetas, aguada) 0-1"""
    x, z = _visto(co)
    p = np.stack([x, 0 * x, z], -1).astype(np.float32)
    n, fino = T.ruido(p, 30.0, 3, 11), T.ruido(p, 75.0, 2, 12)
    f, g = np.zeros(len(co)), np.zeros(len(co))
    for pts, w in VETAS:
        c = curva(pts, 6)
        d = T.tubo_curva(p, np.stack([c[:, 0], 0 * c[:, 0], c[:, 1]], -1), [0.0] * len(c), seg=1) + u(0.9) * fino
        f = np.maximum(f, np.clip(0.85 + 0.9 * n, 0.25, 1) * np.exp(-(np.maximum(d, 0) / u(w * (0.75 + 0.6 * n))) ** 2))
        g = np.maximum(g, 0.25 * np.exp(-(np.maximum(d, 0) / u(w * 3.5)) ** 2))
    for c in MANCHAS:
        d = poligono(x, z, curva(c + c[:1], 4)[:-1]) + u(4.5) * n + u(0.8) * fino
        g = np.maximum(g, np.clip(0.72 + 0.35 * n, 0, 0.9) * T.suave(d, u(2.0), -u(2.5)))
    return f, g


ACERO, ACERO_OSCURO = "#a2a7ad", "#8e949a"


def color_hoja(co):
    p = co.astype(np.float32)
    q = np.stack([p[:, 0], 0 * p[:, 0], p[:, 2]], -1)
    d, m = poligono(p[:, 0], p[:, 2], CONTORNO), poligono(p[:, 0], p[:, 2], MESETA)
    c = T.mezclar(T.base_color(co, ACERO), ACERO_OSCURO, np.clip(0.4 + 1.2 * T.ruido(q, 14.0, 3, 2), 0, 1))
    mellas = T.suave(p[:, 0], -0.025, 0.015) * (m > 0)
    c = T.mezclar(c, "#bec4c9", 0.75 * mellas * T.suave(m, 0, u(1.2)))
    c = T.mezclar(c, "#dbe0e3", 0.85 * np.exp(-((m - u(0.3)) / u(0.7)) ** 2) * T.suave(p[:, 0], -0.03, 0.0) * T.suave(p[:, 2], u(60), u(80)))
    c = T.mezclar(c, "#b4babf", 0.6 * T.suave(d, -u(2.5), -u(0.5)))
    f, g = _oxido(co)
    return T.mezclar(T.mezclar(c, "#8f706d", g), "#9c523e", 0.85 * f)


def color_chapa(co, no):
    """Hoja y guarda, que son una sola pieza."""
    p = co.astype(np.float32)
    q = _disco(p, Z_CAZO)
    r = np.sqrt((q[:, 0] / RX) ** 2 + (q[:, 1] / RY) ** 2)
    c = T.mezclar(T.base_color(co, ACERO), ACERO_OSCURO, np.clip(0.4 + 1.2 * T.ruido(p, 14.0, 3, 2), 0, 1))
    c = c * 0.90
    c = T.mezclar(c, "#5a646c", 0.72 * T.suave(r, 0.30, 0.65) * T.suave(r, 1.0, 0.88))      # el acero se oscurece antes del labio
    c = T.mezclar(c, "#9aa2a8", 0.55 * T.suave(r, 0.90, 1.0))
    f, g = _oxido(co)
    c = T.mezclar(T.mezclar(c, "#8f706d", g), "#9c523e", 0.85 * f)
    k = T.suave(q[:, 2], u(14), u(24))
    return c + (color_hoja(co) - c) * k[:, None]


def color_canto(co, no):
    n = T.ruido(co.astype(np.float32), 24.0, 3, 9)
    return T.mezclar(T.base_color(co, "#ab8672"), "#7d6254", np.clip(0.35 + 1.3 * n, 0, 0.9))


def color_cuero(base, claro):
    def f(co, no):
        n = T.ruido(co.astype(np.float32), 24.0, 3, 13)
        return T.mezclar(T.base_color(co, base), claro, np.clip(0.3 + 1.1 * n, 0, 0.8))
    return f


# ------------------------------------------------------------------ comparar
def comparar(salida, objetos, k=5):
    """Coloca la espada como en la lámina (empuñada, girada) y la pinta junto al recorte; la mano no está."""
    from mathutils import Matrix
    z = np.array([A[0] * C_VISTA, -S_VISTA, -A[1] * C_VISTA])
    x = np.array([B[0], 0.0, -B[1]])
    y = np.cross(z, x)
    M = Matrix([[x[i], y[i], z[i], 0] for i in range(3)] + [[0, 0, 0, 1]])
    pu = G - A * (Z_CAZO * 414.0 * C_VISTA)
    caja = [40, 300, 230, 530]
    T.FICHA["vistas"]["espada"] = dict(T.FICHA["vistas"]["frente"], caja=caja, azimut=0, elevacion=0, ancla_px=[float(pu[0]), float(pu[1])])
    T.VISTAS["espada"] = tuple(caja)
    for o in objetos:
        o.matrix_world = M
    import bpy
    bpy.context.view_layer.update()
    rgba = T.render_vista("espada", k, muestras=256)
    for o in objetos:
        o.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    h, w = rgba.shape[:2]
    lam = T.lamina_entera(T.F.ruta_lamina(T.FICHA)) if hasattr(T.F, "ruta_lamina") else None
    ref = T.lamina("espada") if lam is None else lam[caja[1]:caja[3], caja[0]:caja[2]]
    ref = T.escalar(ref[:, :, :3], w, h)
    al = rgba[:, :, 3:4]
    m = rgba[:, :, :3] * al + T.hex_rgb(T.FONDO) * (1 - al)
    mm = al[:, :, 0] > 0.5
    fino = mm & ~(mm & np.roll(mm, 3, 0) & np.roll(mm, -3, 0) & np.roll(mm, 3, 1) & np.roll(mm, -3, 1))
    o = ref.copy()
    o[fino] = (1, 0, 0)
    for n, (a, b, c, d) in {"plano": (112, 385, 132, 408), "filo": (56, 366, 66, 390), "bisel": (103, 356, 114, 366), "guarda": (150, 440, 160, 450),
                             "punta": (72, 321, 82, 334), "ribete": (160, 440, 168, 448), "pomo": (197, 500, 207, 512)}.items():
        z_ = (slice((b - 300) * k, (d - 300) * k), slice((a - 40) * k, (c - 40) * k))
        print("COLOR %-7s lamina %s modelo %s" % (n, T.rgb_hex(np.median(ref[z_].reshape(-1, 3), 0)), T.rgb_hex(np.median(m[z_].reshape(-1, 3), 0))))
    ruta = os.path.join(T.CAPTURAS, "espada_%s.png" % salida)
    T.guardar(ruta, np.concatenate([ref, m, o], axis=1).astype(np.float32))
    print("ESPADA ->", ruta)


if __name__ == "__main__":
    sal = (sys.argv[sys.argv.index("--") + 1:] or ["r1"])[0] if "--" in sys.argv else "r1"
    T.abrir("guerrero_tapadera")
    T.nueva()
    T.coleccion("espada")
    metal = T.material("esp_metal", vetas=0.05, grano=60.0, ao=0.6, ao_distancia=0.05, rugosidad=0.5, especular=0.4)
    cobre = T.material("esp_cobre", vetas=0.05, grano=60.0, ao=0.5, ao_distancia=0.04, rugosidad=0.38, especular=0.5)
    cuero = T.material("esp_cuero", vetas=0.05, grano=60.0, ao=0.6, ao_distancia=0.04, rugosidad=0.55, especular=0.3)
    objetos = []
    for nombre, f, col, mat, lo, hi in (
            ("esp_hoja", guarda, color_chapa, metal, (-0.16, -0.11, 0.02), (0.2, 0.11, 0.62)),
            ("esp_canto", canto, color_canto, cobre, (-0.13, -0.11, 0.06), (0.13, 0.11, 0.16)),
            ("esp_mango", mango, color_cuero("#7f3d1e", "#9c552e"), cuero, (-0.05, -0.05, -0.13), (0.05, 0.05, 0.11)),
            ("esp_pomo", pomo, color_cuero("#633820", "#8a5433"), cuero, (-0.08, -0.08, -0.15), (0.08, 0.08, -0.06))):
        o = T.malla_sdf(nombre, f, lo, hi, voxel=VOX)
        T.pintar(o, col)
        T.poner(o, mat)
        objetos.append(o)
        print("PIEZA", nombre, len(o.data.polygons), T.revisar(o))
    lo, hi = T.caja_escena()
    print("CAJA", lo, hi)
    x, z = CONTORNO[:, 0], CONTORNO[:, 1]
    print("MEDIDAS largo total %.3f | hoja desde el disco %.3f | mango (disco a pomo, por dentro) %.3f" % (
        hi[2] - lo[2], z.max() - Z_CAZO, (Z_CAZO - u(2.8)) - (Z_POMO + u(5.6))))
    T.guardar_parte("espada")
    comparar(sal, objetos)
    T.hoja("espada_%s_libre" % sal, ancho=0.70, w=800, h=800, vistas=((0, 0), (90, 0), (35, 35), (180, -20)), muestras=256)
