# -*- coding: utf-8 -*-
"""Brazos del guerrero de la tapadera: piel, vendas, tiras de cuero y manos.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\brazos.py -Argumentos "r1"

Qué los hace distintos de unos brazos genéricos: el antebrazo es tan gordo como el brazo y va casi tapado por cuatro
anillos planos y anchos (venda, cuero, cuero, venda) que se abren en abanico, más inclinados cuanto más cerca de la mano;
la mano es de TRES dedos gordos en escalera hacia atrás (índice delante y más bajo) y un pulgar de salchicha separado por
un arco ancho. Manda la media entre frente y espalda; las cotas van en px desde el centro del cuerpo.
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _AQUI)
from bulto import F, u, ART, T, EX  # noqa: E402

VOX = 0.0022


def P(dx, py, y=0.0):
    """Píxeles desde el centro del cuerpo (media de frente y espalda) y altura en px de frente -> 3D, lado +X."""
    return F(EX + dx, py, y)


# ------------------------------------------------------------------ antebrazo: cortes medidos en la lámina
# (borde de fuera dx, py), (borde de dentro dx, py), y del centro. Es el contorno de fuera de vendas y cuero.
CORTES = [((158, 361), (106, 407), 0.020), ((171, 378), (119, 424), 0.016), ((184, 391), (129, 435.5), 0.008), ((196, 404), (141, 447.5), -0.002),
          ((206.5, 420), (156, 460), -0.013), ((217, 440), (167, 470), -0.024), ((230, 462), (171.5, 481.5), -0.036), ((240, 480), (176, 494), -0.046)]
CABECEO = math.radians(15.0)     # cuánto apunta el antebrazo hacia delante (lo dice la curva de los anillos)


def _eje():
    C, N, E, H = [], [], [], []
    for (ox, oy), (ix, iy), y in CORTES:
        d = np.array([ox - ix, oy - iy], np.float64)
        l = np.linalg.norm(d)
        C.append(P((ox + ix) / 2, (oy + iy) / 2, y))
        N.append((-d[1] / l * math.cos(CABECEO), -math.sin(CABECEO), -d[0] / l * math.cos(CABECEO)))
        E.append((d[0] / l, 0.0, -d[1] / l))
        H.append(u(l / 2))
    C, N, E, H = [np.array(a, np.float64) for a in (C, N, E, H)]
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    return t - t[1], C, N, E, H      # s = 0 en el borde de arriba de la primera venda


_S, _C, _N, _E, _H = _eje()
_FIN = _S[-2]                    # borde de abajo de la segunda venda


def _en(s, tabla):
    return np.stack([np.interp(s, _S, tabla[:, k]) for k in range(3)], -1).astype(np.float32)


def local(p):
    """3D -> (s a lo largo, fi alrededor: 0 = fuera, 90 = delante, distancia al eje, radio de la lámina ahí)."""
    s = np.clip((p - _C[1].astype(np.float32)) @ _N[3].astype(np.float32), _S[0], _S[-1])
    for _ in range(7):
        n = _en(s, _N)
        s = np.clip(s + 0.85 * np.einsum("ij,ij->i", p - _en(s, _C), n), _S[0], _S[-1])
    n, e = _en(s, _N), _en(s, _E)
    q = p - _en(s, _C)
    resto = np.einsum("ij,ij->i", q, n)      # lo que se sale por las puntas
    f = np.cross(e, n)
    f *= np.where(f[:, 1:2] > 0, -1.0, 1.0)
    x, y = np.einsum("ij,ij->i", q, e), np.einsum("ij,ij->i", q, f)
    return s + resto, np.arctan2(y, x), np.hypot(x, y), np.interp(s, _S, _H).astype(np.float32)


# vueltas: nombre, centro y semiancho a lo largo (px), fase y desvío en diagonal (px), alza (px), grosor (px), semilla
VENDAS = [
    ("venda1a", 7.8, 9.8, 2.0, 1.2, 0.0, 3.2, 3),
    ("venda1c", 20.5, 8.8, 1.85, 3.2, -1.1, 3.0, 12),
    ("venda1b", 31.0, 9.5, 0.6, 1.0, -2.0, 3.0, 7),
    ("venda2a", 76.5, 7.2, 2.3, 0.8, -1.7, 3.0, 21),
    ("venda2b", 86.0, 5.8, 0.9, 1.2, -0.4, 3.2, 26),
]
CUEROS = [("cuero1", 45.4, 9.5, 2.0, 0.7, 1.0, 4.2, 41), ("cuero2", 64.3, 9.5, 1.8, 0.7, 0.6, 4.2, 47)]
# vueltas lisas: un par de pliegues blandos y largos por tira, y casi todo el dibujo lo hace la junta
# fi del centro, t del centro, cuánto cruza (t por radián), medio largo (rad), hondura (px)
PLIEGUES = {
    3: [(1.7, 0.00, 0.34, 0.90, 0.55), (-1.5, 0.10, 0.24, 1.0, 0.5)],
    7: [(1.4, 0.00, 0.40, 0.80, 0.5), (-1.7, 0.0, -0.30, 0.9, 0.5)],
    12: [(1.2, 0.10, 0.38, 0.80, 0.5), (-1.2, 0.0, 0.25, 1.0, 0.45)],
    21: [(1.6, 0.05, 0.30, 0.90, 0.45)],
    26: [(-1.6, 0.0, 0.25, 1.0, 0.4)],
}



def _aro(p, c, w, fase, desvio, alza, g, r, bulto):
    """Tira cerrada alrededor del brazo. bulto(a, fi, s) = relieve hacia fuera, en unidades."""
    s, fi, ro, R = local(p)
    a = s - u(c) - u(desvio) * np.cos(fi - fase)
    ancho = u(w)
    b = ro - (R + u(alza) - u(g) * 0.5) - bulto(a / ancho, fi, s)
    qa, qb = np.abs(a) - ancho + u(r), np.abs(b) - u(g) * 0.5 - u(1.0) + u(r)
    return (np.hypot(np.maximum(qa, 0), np.maximum(qb, 0)) + np.minimum(np.maximum(qa, qb), 0) - u(r)).astype(np.float32)


def _venda(p, c, w, fase, desvio, alza, g, sem):
    def bulto(t, fi, s):
        cx, cy = np.cos(fi), np.sin(fi)
        z = np.zeros(len(t), np.float32)
        for f0, t0, k, largo, hondo in PLIEGUES[sem]:      # un pliegue: hendido fino con un lomo blando a un lado
            df = (fi - f0 + math.pi) % (2 * math.pi) - math.pi
            e = np.clip(1 - (df / largo) ** 2, 0, 1)
            x = t - t0 - k * df - 0.06 * np.sin(4 * df + sem)
            z += u(hondo) * e * (0.8 * np.exp(-((x + 0.30) / 0.26) ** 2) - np.exp(-(x / 0.16) ** 2))
        blando = T.ruido(np.stack([cx * 1.1, cy * 1.1, t * 0.35 + sem], -1).astype(np.float32), 1.0, 1, sem + 3)
        return z + u(1.5) * (1 - t * t) + u(0.6) * blando
    d = _aro(p, c, w, fase, desvio, alza, g, 2.0, bulto)
    return T.union_s(d, _fondo(p, c, w, fase, desvio, alza, sem), u(2.0)).astype(np.float32) if sem == BOCA else d


BOCA = VENDAS[0][7]      # la venda de arriba, la que enseña la boca al doblar el codo


def _fondo(p, c, w, fase, desvio, alza, sem):
    """Tapa de tela en la boca de la venda, a ras del canto (hundida seguía pareciendo un tubo). Con el codo doblado la piel se
    aparta de la venda, que es rígida, y sin esto se veía hueca. Tras tocarla, la cadena se lanza desde «copiar»."""
    s, fi, ro, R = local(p)
    dentro = np.clip(1 - ro / R, 0, 1)
    a = s - u(c) - u(desvio) * np.cos(fi - fase) + u(w - 3.4) - u(3.0) * dentro
    return np.maximum(np.abs(a) - u(3.4), ro - (R + u(alza) - u(1.0))).astype(np.float32)


def _cuero(p, c, w, fase, desvio, alza, g, sem):
    def bulto(t, fi, s):
        cx, cy = np.cos(fi), np.sin(fi)
        suave = T.ruido(np.stack([cx * 1.3, cy * 1.3, t * 0.6 + sem], -1).astype(np.float32), 1.0, 2, sem)
        canto = np.exp(-((np.abs(t) - 0.80) / 0.09) ** 2)      # hendido fino junto al canto
        return u(0.9) * suave - u(0.45) * canto + u(0.5) * (1 - t * t)
    return _aro(p, c, w, fase, desvio, alza, g, 2.6, bulto)


# ------------------------------------------------------------------ mano: tres dedos y pulgar
# puntos (dx, py, y) del nudillo a la punta y radios en px
DEDOS = {
    "indice": (((203, 484, -0.050), (210, 501, -0.080), (215.5, 516, -0.093), (218, 524, -0.093), (218.5, 532.5, -0.089)), (13.0, 11.8, 10.9, 11.1, 10.7)),
    "medio": (((217, 483, -0.018), (229, 499, -0.033), (238, 515, -0.037), (240, 523, -0.036), (240, 530.0, -0.031)), (12.5, 11.0, 10.0, 10.2, 9.9)),
    "anular": (((227, 481, 0.010), (240.5, 497, 0.021), (247, 511, 0.028), (248, 517, 0.030), (247.5, 523.5, 0.030)), (12.0, 10.2, 9.3, 9.5, 9.2)),
}
PULGAR = (((191, 479, -0.050), (178, 490, -0.082), (173, 504, -0.103), (172.5, 512, -0.109), (173.5, 520.5, -0.111)), (17.0, 13.5, 11.0, 11.0, 10.5))
# uñas: dedo, hacia dónde mira
UNAS = {"indice": (0.55, -0.80, 0.10), "medio": (0.72, -0.62, 0.10), "anular": (0.92, -0.30, 0.10), "pulgar": (-0.62, -0.75, 0.10)}

_FILA = np.array([0.60, 0.80, 0.0])          # de índice a anular
_DORSO = np.array([0.80, -0.60, 0.0])        # la palma mira al muslo y un poco atrás


def _dedo(p, puntos, radios):
    return T.tubo_curva(p, [P(*q) for q in puntos], [u(r) for r in radios], seg=10)


def _marco_una(nombre):
    puntos, radios = DEDOS.get(nombre, PULGAR)
    a, b = P(*puntos[-2]).astype(np.float64), P(*puntos[-1]).astype(np.float64)
    t = (b - a) / np.linalg.norm(b - a)
    n = np.array(UNAS[nombre], np.float64)
    n -= t * (n @ t)
    n /= np.linalg.norm(n)
    return b, t, n, np.cross(t, n), u(radios[-1])


def _una(p, nombre):
    """Cuánto de lejos del centro de la uña, sobre la piel: 1 = su borde. Muy grande por el lado de la yema."""
    c, t, n, l, r = _marco_una(nombre)
    q = (p - c.astype(np.float32)) / r
    x, y, z = q @ l.astype(np.float32), q @ t.astype(np.float32), q @ n.astype(np.float32)
    e = (np.abs(x / 0.56) ** 2.6 + np.abs((y - 0.10) / 0.60) ** 2.6) ** (1 / 2.6)
    return np.where((z > 0.1) & (z < 1.8), e, 9.0).astype(np.float32)


def mano(p):
    c = P(212, 482, -0.026)
    q = (p - c) @ np.array([_FILA, _DORSO, (0, 0, 1)], np.float32).T
    palma = T.elipsoide(q, (0, 0, 0), (u(36), u(20), u(26)))
    muneca = T.capsula(p, _C[-2] - _N[-2] * u(14), P(207, 476, -0.034), u(26), u(24))
    palma = T.union_s(palma, muneca, u(8))
    palma = T.union_s(palma, T.elipsoide(p, P(192, 490, -0.068), (u(13), u(13), u(14))), u(8))      # tela entre pulgar e índice
    d = T.union_s(palma, _dedo(p, *PULGAR), u(8))
    d = T.union(*[T.union_s(d, _dedo(p, *v), u(6)) for v in DEDOS.values()])
    for v in DEDOS.values():       # nudillos
        k = P(*v[0][1]) * 0.45 + P(*v[0][0]) * 0.55 + (_DORSO * u(2.2)).astype(np.float32)
        d = T.union_s(d, T.esfera(p, k, u(v[1][1] * 0.95)), u(5))
    for n in UNAS:
        e = _una(p, n)
        d = d - u(0.7) * T.suave(e, 1.0, 0.82) + u(0.8) * np.exp(-((e - 1.06) / 0.10) ** 2)
    # palma: el pliegue que separa la almohadilla de los dedos, visto por detrás
    a = np.stack([p[:, 0], np.zeros(len(p), np.float32), p[:, 2]], -1)
    linea = [P(*c) * np.array([1, 0, 1], np.float32) for c in ((186, 487), (200, 495), (214, 501), (228, 503))]
    e = T.tubo_curva(a, linea, [0.0, 0.0, 0.0, 0.0])
    lado = T.suave(q[:, 1], -u(4), -u(9))
    d = d + (u(1.6) * np.exp(-(e / u(1.8)) ** 2) - u(1.6) * np.exp(-((e - u(6)) / u(5)) ** 2) * (p[:, 2] > linea[1][2])) * lado
    # la mano nace por dentro de la segunda venda: ahí no puede asomar
    s, fi, ro, R = local(p)
    tope = ro - (R - u(5.0) + 1.1 * np.maximum(s - (_FIN - u(5)), 0))
    return T.inter_s(d, np.where(s < _FIN + u(22), tope, -1.0).astype(np.float32), u(3)).astype(np.float32)

def piel(p):
    hom = T.elipsoide(p, ART["hombro"] + np.array([u(1), 0, -u(4)], np.float32), (u(33), u(34), u(36)))
    alto = T.tubo_curva(p, [P(109, 352, 0.010), P(123, 377, 0.014), P(140, 396, 0.016)], [u(30), u(34.5), u(32)], seg=10)
    biceps = T.elipsoide(p, P(118, 379, -0.022), (u(26), u(26), u(30)))
    d = T.union_s(T.union_s(hom, alto, u(5)), biceps, u(12))
    s, fi, ro, R = local(p)
    ante = T.tubo_curva(p, [c.astype(np.float32) for c in _C[1:7]], [h - u(5.0) for h in _H[1:7]], seg=6)
    d = T.union_s(d, ante, u(6))
    return T.union_s(d, mano(p), u(3))


# ------------------------------------------------------------------ color
PIEL, PIEL_LUZ, PIEL_SOMBRA = "#d0d282", "#d8dfa1", "#b3ac58"


def color_piel(co, no):
    c = T.base_color(co, PIEL)              # la misma paleta que la cara
    z = co[:, 2]
    c = T.mezclar(c, PIEL_LUZ, 0.12 * np.exp(-np.sum(((np.abs(co) - np.abs(P(125, 368, 0))) * (1, 0, 1) / u(26)) ** 2, 1)) * (no[:, 0] * np.sign(co[:, 0]) > -0.6))
    c = T.mezclar(c, PIEL_LUZ, 0.10 * T.suave(no[:, 2], 0.1, 0.8))
    c = T.mezclar(c, PIEL_LUZ, 0.45 * np.exp(-np.sum(((np.abs(co) - np.abs(P(209, 486, 0))) * (1, 0, 1) / u(28)) ** 2, 1)) * T.suave(no[:, 1], 0.2, -0.3))   # dorso de la mano
    # punta de los dedos y hueco de la mano algo más oliva; dorso del brazo un punto más claro
    c = T.mezclar(c, PIEL_SOMBRA, 0.45 * T.suave(z, F(0, 505)[2], F(0, 545)[2]))
    c = T.mezclar(c, PIEL_SOMBRA, 0.45 * T.suave(no[:, 2], -0.1, -0.9))
    for n in UNAS:
        c = T.mezclar(c, "#d9d29a", 0.38 * T.suave(_una(co.astype(np.float32), n), 1.0, 0.8))
    return c * (1 + 0.012 * T.ruido(co.astype(np.float32), 8.0, 2, 5))[:, None]


def _borde(co, c, w, fase, desvio):
    s, fi, ro, R = local(co.astype(np.float32))
    return (s - u(c) - u(desvio) * np.cos(fi - fase)) / u(w), fi


def color_venda(v):
    def f(co, no):
        t, fi = _borde(co, *v[1:5])
        c = T.base_color(co, "#dec6b1")
        c = T.mezclar(c, "#c39d80", 0.70 * T.suave(np.abs(t), 0.84, 1.0))
        n = T.ruido(np.stack([np.cos(fi) * 1.4, np.sin(fi) * 1.4, t * 0.5 + v[7]], -1).astype(np.float32), 1.0, 2, v[7])
        return T.mezclar(c, "#dcbda3", np.clip(0.20 + 0.6 * n, 0, 0.45))
    return f


def color_cuero(v):
    def f(co, no):
        t, fi = _borde(co, *v[1:5])
        n = T.ruido(co.astype(np.float32), 16.0, 3, v[7])
        c = T.mezclar(T.base_color(co, "#8a431b"), "#a35a2c", np.clip(0.35 + 1.1 * n, 0, 0.8))
        c = T.mezclar(c, "#b8683c", 0.55 * np.exp(-((np.abs(t) - 0.84) / 0.06) ** 2))
        return T.mezclar(c, "#4a2110", 0.85 * T.suave(np.abs(t), 0.93, 1.0))
    return f


# ------------------------------------------------------------------ comparar por trozos
def trozos(salida, k=5):
    """[lámina | modelo | contorno] del brazo +X de frente y del mismo brazo de espalda, ampliados."""
    filas = []
    for v, caja in (("frente", (1010, 325, 1195, 550)), ("espalda", (1218, 325, 1403, 550))):
        x0, y0 = T.vista(v)["caja"][:2]
        ref = T.lamina(v)
        rgba = T.render_vista(v, k, muestras=256)
        a, b, c, d = caja[0] - x0, caja[1] - y0, caja[2] - x0, caja[3] - y0
        corte = (slice(b * k, d * k), slice(a * k, c * k))
        r = T.escalar(ref[b:d, a:c], (c - a) * k, (d - b) * k)
        al = rgba[corte][:, :, 3:4]
        m = rgba[corte][:, :, :3] * al + T.hex_rgb(T.FONDO) * (1 - al)
        ml = T.escalar(T.mascara_lamina(v)[b:d, a:c].astype(np.float32)[:, :, None], (c - a) * k, (d - b) * k)[:, :, 0] > 0.5
        dentro = ml & np.roll(ml, 3, 0) & np.roll(ml, -3, 0) & np.roll(ml, 3, 1) & np.roll(ml, -3, 1)
        for n, dx, py in (("hombro", 127, 366), ("brazo", 140, 385), ("mano", 212, 487), ("venda1", 158, 408), ("cuero", 178, 436), ("venda2", 195, 460)):
            q = (921 + dx if v == "frente" else 1472 - dx) - caja[0], py - caja[1]
            z_ = (slice((q[1] - 4) * k, (q[1] + 4) * k), slice((q[0] - 4) * k, (q[0] + 4) * k))
            print("COLOR %s %-7s lamina %s modelo %s" % (v, n, *[T.rgb_hex(np.median(i[z_].reshape(-1, i.shape[-1])[:, :3], 0)) for i in (r, m)]))
        o = m.copy()
        o[ml & ~dentro] = (1, 0, 0)
        filas.append(np.concatenate([r[:, :, :3], m, o], axis=1))
    for n, f in zip(("frente", "espalda"), filas):
        T.guardar(os.path.join(T.CAPTURAS, "brazos_%s_%s.png" % (salida, n)), f.astype(np.float32))
        print("TROZO", os.path.join(T.CAPTURAS, "brazos_%s_%s.png" % (salida, n)))


if __name__ == "__main__":
    sal = (sys.argv[sys.argv.index("--") + 1:] or ["r1"])[0] if "--" in sys.argv else "r1"
    T.abrir("guerrero_tapadera")
    T.nueva()
    T.coleccion("brazos")
    mat_p = T.material("bra_piel_mat", rugosidad=0.62, especular=0.22, vetas=0.02, ao=0.45, ao_distancia=0.07, pelo_fino=0, grano=40)   # el de la cabeza
    mat = T.material("bra_mate", vetas=0.02, grano=40.0, ao=0.6, ao_distancia=0.06, rugosidad=0.75)
    mat_c = T.material("bra_cuero", vetas=0.05, grano=40.0, ao=0.6, ao_distancia=0.06, rugosidad=0.5, especular=0.35)
    hechos = []
    o = T.malla_sdf("bra_piel_izq", piel, (0.14, -0.22, 0.52), (0.68, 0.18, 1.22), voxel=VOX)
    T.pintar(o, color_piel)
    hechos.append((o, mat_p))
    for lista, f, col, m in ((VENDAS, _venda, color_venda, mat), (CUEROS, _cuero, color_cuero, mat_c)):
        for v in lista:
            o = T.malla_sdf("bra_%s_izq" % v[0], lambda p, v=v: f(p, *v[1:]), (0.2, -0.2, 0.62), (0.62, 0.2, 1.08), voxel=VOX * 0.65)
            T.pintar(o, col(v))
            hechos.append((o, m))
    for o, m in hechos:
        T.poner(o, m)
        T.reflejar(o, o.name.replace("_izq", "_der"))
        print("PIEZA", o.name, len(o.data.polygons), T.revisar(o))
    T.guardar_parte("brazos")
    trozos(sal, 8 if "zoom" in sys.argv else 5)
    c = P(190, 440, -0.02)
    T.hoja("brazos_%s_libre" % sal, objetivo=c, ancho=0.62, w=800, h=800, vistas=((90, 5), (45, 15), (-60, 5), (150, 5)), muestras=256)
