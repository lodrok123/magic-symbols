# -*- coding: utf-8 -*-
"""Cola del loberno (ronda 2): núcleo cerrado + plumas largas y finas a lo largo de cola_0 … cola_4.

  lanzar.ps1 herramientas/blender/loberno/cola.py                              (borrador)
  lanzar.ps1 herramientas/blender/loberno/cola.py -Argumentos "1"              (final, todas las vistas)
  lanzar.ps1 herramientas/blender/loberno/cola.py -Argumentos "2 lado cerca"   (borrador, solo esas vistas)
Vistas: lado detras juego juegodetras delante hoja cerca punta union.
Objetos: Cola_nucleo, Cola_mechones_relieve, Cola_mechones_silueta. Sale output/loberno/partes/cola.blend.
Coordenadas de cola: s = longitud desde cola_0 (u = s/TOTAL), th = ángulo alrededor (0 = dorso, hacia arriba y
atrás; 180 = cara de abajo, la que mira a las patas), rho = distancia al eje.
"""
import os
import sys
import math
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
T.CALIDAD = float(ARG[0]) if ARG and ARG[0].replace(".", "").isdigit() else 2.0
FINAL = T.CALIDAD <= 1.0
T.DETALLE = 1.0 if FINAL else 0.6

# ------------------------------------------------------------------ eje
ART = [T.artic("cola_%d" % i).astype(np.float64) for i in range(5)]       # ronda 5: otra vez el eje del contrato
_d = np.array((0.0, -0.90, -0.42))
RAIZ = ART[0] + _d / np.linalg.norm(_d) * 0.40          # ronda 8: 0,40 dentro de la grupa (la grupa ensancha)
_SEG = 24
# ronda 11: curva más marcada que la del contrato (cae y se tumba); cola_0 y cola_4 no se mueven
_EJE = [ART[0], ART[1], ART[2] + np.array((0.0, -0.03, -0.12)), ART[3] + np.array((0.0, -0.01, -0.10)), ART[4]]
_C, _ = T.catmull([RAIZ] + _EJE, _SEG)
_arco = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(_C, axis=0), axis=1))])
_arco = _arco - _arco[_SEG]                                # s = 0 en cola_0
TOTAL = float(_arco[-1])
S_RAIZ = float(_arco[0])
_TG = np.gradient(_C, axis=0)
_TG /= np.linalg.norm(_TG, axis=1)[:, None]
_UP = np.stack([np.zeros(len(_TG)), -_TG[:, 2], _TG[:, 1]], axis=1)
EJE_X = np.array((1.0, 0.0, 0.0))
ANCHO_X = 1.0         # sección redonda

# perfil de la envolvente (radio de la silueta): estrecha en el arranque, máximo 0,58 pasada la mitad, punta aguda
_PU = (-0.10, 0.00, 0.10, 0.20, 0.32, 0.45, 0.56, 0.66, 0.74, 0.82, 0.89, 0.95, 1.00, 1.05)
_PR = (0.22, 0.24, 0.30, 0.39, 0.53, 0.68, 0.77, 0.72, 0.60, 0.47, 0.35, 0.23, 0.13, 0.04)   # ronda 12: base estrecha, crema en gota   # ronda 5: perfil de la R3, máx 0,64


def r_env(u):
    return np.interp(u, _PU, _PR)


def r_nucleo(u):
    return np.maximum(r_env(u) * (0.80 - 0.22 * T.suave(u, 0.80, 0.95)) - 0.03, 0.03)      # en la ojiva, más hundido


def _corrida(u):
    """Desplazamiento del centro de la sección según `arriba`: la lámina engorda la cola por debajo en la primera
    mitad, y hacia la punta la cara de abajo se recoge para no arrastrar."""
    z_eje = np.interp(np.clip(u, 0, 1) * TOTAL, _arco, _C[:, 2])
    apoyo = np.maximum(0.60 * r_env(u) + 0.04 - z_eje, 0.0)      # la panza de abajo se aplasta contra el suelo          # ronda 11: la cola gorda APOYA: la sección sube lo que no cabe
    return (-0.11 * T.suave(u, 0.62, 0.30) * T.suave(u, 0.0, 0.2) - 0.12 * T.suave(u, 0.24, -0.04)) + apoyo          # ronda 8: el arranque, por debajo de la línea del lomo


def marco(s):
    """(centro de la sección, tangente, arriba) en la longitud s (se prolonga recto pasado el final)."""
    sc = min(max(s, S_RAIZ), TOTAL)
    c = np.array([np.interp(sc, _arco, _C[:, k]) for k in range(3)])
    t = np.array([np.interp(sc, _arco, _TG[:, k]) for k in range(3)])
    t /= np.linalg.norm(t)
    up = np.array((0.0, -t[2], t[1]))
    return c + t * (s - sc) + up * float(_corrida(sc / TOTAL)), t, up


def punto(s, th, rho):
    c, t, up = marco(s)
    a = math.radians(th)
    return c + rho * (math.cos(a) * up + math.sin(a) * EJE_X * ANCHO_X)


def radial(s, th):
    _, _, up = marco(s)
    a = math.radians(th)
    return math.cos(a) * up + math.sin(a) * EJE_X


def en_eje(P):
    """Para puntos (N,3): (u, tangente (N,3), cos del ángulo th) del punto más próximo del eje."""
    P = np.asarray(P, np.float64)
    i = np.argmin(np.linalg.norm(P[:, None, 1:] - _C[None, ::2, 1:], axis=2), axis=1) * 2
    u = _arco[i] / TOTAL
    q = P - (_C[i] + _UP[i] * _corrida(u)[:, None])
    r = np.maximum(np.linalg.norm(q, axis=1), 1e-9)
    return u, _TG[i], np.einsum("ij,ij->i", q, _UP[i]) / r


# ------------------------------------------------------------------ núcleo
T.nueva()
T.coleccion("cola")
U_FIN = 0.985
_us = np.concatenate([[S_RAIZ / TOTAL], np.linspace(0, U_FIN, 16)])
_pn = [marco(u * TOTAL)[0] for u in _us]
_rn = [float(r_nucleo(u)) for u in _us]


def nucleo_sdf(p):
    d = T.tubo_curva(p, _pn, _rn, aplastado=ANCHO_X, arriba=(1, 0, 0))
    d = d + 0.010 * T.ruido(p, 5.0, 2, 3)
    return np.maximum(d, 0.05 - p[..., 2])          # la cola descansa: nada del núcleo bajo z = 0,12


with T.cronometro("nucleo"):
    nucleo = T.malla_sdf("Cola_nucleo", nucleo_sdf, (-1.0, 0.4, 0.0), (1.0, 4.35, 3.0), voxel=0.014)

# ------------------------------------------------------------------ plumas
rnd = np.random.RandomState(11)


def flujo(P):
    return en_eje(P)[1]


def talla(P):
    """1 en el cuerpo de la cola; pequeña en el arranque (mechones cortos que se funden con el anca)."""
    u = en_eje(P)[0]
    return 0.45 + 0.55 * T.suave(u, -0.04, 0.24)


def largo(P):
    return 0.62 * talla(P) * (1 + 0.27 * T.suave(en_eje(P)[0], 0.35, 0.5))        # ronda 11: más largos en la mitad final


def ancho(P):
    return 0.135 * (0.4 + 0.6 * talla(P))


def zona(co, no):
    u = en_eje(co)[0]
    return (u > S_RAIZ / TOTAL + 0.015) & (u < 0.95)


# receta de cola aprobada (prueba_pelo.py): mechón blando
# ronda 8: mechón largo, estrecho y de punta afilada; nervio atenuado
BL = dict(T.BLANDO, afilado=2.5, panza=0.25, raiz_ancha=0.5, fondo_estria=0.04, flecos=(1, 2))
RECETA = dict(mezcla=0.45, menor=(0.5, 0.85), azar=0.10, azar_ang=11, onda=0, torsion=(-8, 8), **BL)

with T.cronometro("plumas"):
    capa = T.sembrar_plumas(nucleo, flujo, largo=largo, ancho=ancho, grosor=0.085, donde=zona, densidad=1.6,
                            inclinacion=(5, 9), curva=(-4, 1), arco=(-7, 7), garfio=(-7, 7), semilla=5, **RECETA)
    # arranque: mechones cortos desde la raíz (Y ≈ 1,0), acostados, para que el cuerpo monte encima sin bulto
    def zona_raiz(co, no):
        u = en_eje(co)[0]
        return (u < 0.12) & (co[:, 1] > 0.98)
    arranque = T.sembrar_plumas(nucleo, flujo, largo=lambda P: 0.30 + 0.9 * np.clip(en_eje(P)[0] + 0.07, 0, 0.2),
                                ancho=0.11, grosor=0.06, donde=zona_raiz, densidad=1.5, inclinacion=(2, 5),
                                curva=(-5, -1), arco=(-8, 8), semilla=13, **RECETA)
    capa = arranque + capa
    mullida = []

    def corona(u0, n, desfase, u1, ancho_p, k=1.0, alterna=0.0):
        """Mechones blandos puestos a mano de u0 a u1, en teja (hondos en la raíz, a ras de envolvente en la punta)."""
        out = []
        s0 = u0 * TOTAL
        r0 = float(r_nucleo(u0)) - 0.02
        for i in range(n):
            th = (i + desfase) / n * 360.0 + rnd.uniform(-0.3, 0.3) * 360.0 / n
            lg = min((u1 + (alterna if i % 2 else -alterna)) * TOTAL + rnd.uniform(-0.16, 0.04) - s0, 0.80)
            for _ in range(3):
                pts = []
                for t in np.linspace(0, 1, 7):
                    s = s0 + t * lg
                    re = k * float(r_env(s / TOTAL))
                    rho = max(re - (1 - t) ** 1.3 * (re - k * (float(r_nucleo(s / TOTAL)) - 0.02)), 0.3 * re)   # ronda 11: hondura local (la ojiva)
                    p = punto(s, th, rho)
                    p[2] = max(p[2], 0.10)
                    pts.append(p)
                camino = float(np.linalg.norm(np.diff(np.array(pts), axis=0), axis=1).sum())
                if camino <= 0.84:
                    break
                lg *= 0.83 / camino
            out.append(T.pluma_curva(pts, ancho_p * rnd.uniform(0.8, 1.2), 0.095, radial(s0 + 0.5 * lg, th), rnd=rnd, **BL))
        return out

    # unos pocos dientes rojos largos sobre la banda
    dientes_r = corona(0.26, 24, 0.3, 0.485, 0.15, k=0.97, alterna=0.03)
    dientes_n = (corona(0.505, 26, 0.1, 0.74, 0.15, k=0.98, alterna=0.05))
    dientes = dientes_r + dientes_n
    # penacho: seis mechones grandes que cierran en punta larga
    penacho = (corona(0.635, 28, 0.0, 0.86, 0.15, k=0.98, alterna=0.02) + corona(0.73, 24, 0.4, 0.955, 0.15, k=0.98, alterna=0.02)
               + corona(0.81, 16, 0.2, 1.03, 0.14, k=0.98, alterna=0.02) + corona(0.88, 10, 0.5, 1.06, 0.13, k=0.98, alterna=0.02))
    for n_, s_ini, perfil in ((8, 0.62, ((0.0, 0.64), (0.26, 0.92), (0.52, 0.92), (0.78, 0.3))),
                              (5, 0.36, ((0.0, 0.62), (0.17, 0.88), (0.34, 0.8), (0.52, 0.0)))):
        for i in range(n_):      # cierre de la ojiva: mechones que siguen la envolvente y cierran en punta suave
            th = (i + 0.5 * (n_ == 5)) * 360.0 / n_ + rnd.uniform(-10, 10)
            s0 = TOTAL - s_ini + rnd.uniform(-0.05, 0.05)
            esc = 1.0
            for _ in range(4):
                pts = []
                for ds, f in perfil:
                    s = s0 + esc * ds
                    p = punto(s, th, f * float(r_env(s / TOTAL)))
                    p[2] = max(p[2], 0.10)
                    pts.append(p)
                camino = float(np.linalg.norm(np.diff(np.array(pts), axis=0), axis=1).sum())
                if camino <= 0.82:
                    break
                esc *= 0.80 / camino
            penacho.append(T.pluma_curva(pts, 0.15, 0.09, radial(s0 + 0.2, th), rnd=rnd, **BL))
    # arranque sin copete: nada por encima de la línea del lomo junto a la grupa
    def copete(m):
        """Pluma despegada: algún punto sale de la envolvente (más margen lejos del arranque)."""
        P = np.asarray(m["P"], np.float64)
        i = np.argmin(np.linalg.norm(P[:, None, 1:] - _C[None, ::2, 1:], axis=2), axis=1) * 2
        u = _arco[i] / TOTAL
        rho = np.linalg.norm(P - (_C[i] + _UP[i] * _corrida(u)[:, None]), axis=1)
        margen = np.where(u < 0.22, 0.03, 0.09)
        return bool((rho > r_env(u) + margen).any())
    n_antes = len(capa)
    capa = [m for m in capa if not copete(m)]
    print("PLUMAS despegadas quitadas: %d de %d" % (n_antes - len(capa), n_antes), flush=True)    # nada bajo el suelo
    capa = [m for m in capa if m["P"][:, 2].min() > 0.07]
    _n = len(capa)
    capa = [m for m in capa if m["largo"] <= 0.88]
    print("PLUMAS largas de más quitadas: %d; largos arranque máx %.2f" % (_n - len(capa), max(m["largo"] for m in arranque)), flush=True)
    mullida = [m for m in mullida if m["P"][:, 2].min() > 0.05]
    todas = capa + mullida + dientes + penacho

# largo máximo: ningún mechón de más de un tramo de hueso
largos = np.array([m["largo"] for m in todas])
print("PLUMAS capa %d, dientes %d, penacho %d; largo máx %.2f" % (len(capa), len(dientes), len(penacho), largos.max()),
      flush=True)
assert largos.max() <= 0.90, "mechón de más de un tramo de hueso"

# silueta = las que más despegan la punta del núcleo (más el penacho); relieve = las acostadas
P0, _ = T.raices(todas)
PT = T.puntas_de(todas)
u_p, _, _ = en_eje(PT)
c_p = np.stack([marco(u * TOTAL)[0] for u in u_p])
alza = np.linalg.norm(PT - c_p, axis=1) - r_nucleo(u_p)
es_pen = np.arange(len(todas)) >= len(capa) + len(mullida)        # dientes y penacho: siempre silueta
_n0 = len(capa) + len(mullida)
_i = np.arange(len(todas))
es_diente = (_i >= _n0) & (_i < _n0 + len(dientes_r))
es_dneg = (_i >= _n0 + len(dientes_r)) & (_i < _n0 + len(dientes))
es_crema = _i >= _n0 + len(dientes)
corte = np.percentile(alza[~es_pen], 68)
es_sil = (alza > corte) | es_pen

# ------------------------------------------------------------------ color
B1, B2 = 0.42, 0.66       # rojo -> banda -> crema, en u del punto al 66 % del mechón
BANDA = "#30222a"
vis = P0 + (PT - P0) * 0.66
u_v, _, cos_v = en_eje(vis)
rc = np.random.RandomState(2)
# color por mechón según dónde cae el 66 % de su largo, con azar; la banda empieza antes por debajo que por el dorso
uc = u_v - 0.03 * cos_v + rc.uniform(-0.11, 0.11, len(todas))        # ronda 12: franjas de mezcla más anchas
uc = uc + rc.uniform(-0.03, 0.03, len(todas)) * (uc > 0.6)        # la frontera con la crema, más rota
uc[es_diente] = B1 - 0.03
uc[es_dneg] = 0.5 * (B1 + B2)
uc[es_crema] = B2 + 0.1
roja, negra, crema = uc < B1, (uc >= B1) & (uc < B2), uc >= B2
tinte = 1 + rc.uniform(-0.04, 0.04, (len(todas), 1))
c = T.hex_rgb(T.COLORES["teja"])[None, :] * 0.95 * tinte
c[negra] = T.hex_rgb(T.COLORES["banda_cola"])[None, :] * tinte[negra]
c[crema] = T.hex_rgb(T.COLORES["crema"])[None, :] * (1 + 0.5 * (tinte[crema] - 1))
punta_c = c.copy()
raiz_c = c * 0.90
raiz_c = T.mezclar(raiz_c, "crema_sombra", 0.45 * crema)
raiz_c = T.mezclar(raiz_c, "banda_cola", 0.2 * (crema & (en_eje(P0)[0] < B2 - 0.01)))      # la crema que nace bajo la banda, raíz oscura
raiz_c = raiz_c * (1 - 0.25 * T.suave(u_v, 0.10, -0.02))[:, None]          # oclusión en el arranque, bajo la grupa
with T.cronometro("mallar y pintar"):
    objs = []
    for nombre, sel in (("Cola_mechones_relieve", ~es_sil), ("Cola_mechones_silueta", es_sil)):
        idx = np.nonzero(sel)[0]
        lista = [todas[i] for i in idx]
        ob = T.mechones(nombre, lista)
        T.pintar_mechones(ob, lista, raiz=raiz_c[idx], punta=punta_c[idx], sombra_raiz=0.45)
        objs.append(ob)


def color_nucleo(co, no):
    u = en_eje(co)[0] + 0.03
    k = T.base_color(co, "teja")
    k = T.mezclar(k, "banda_cola", T.suave(u, B1 - 0.03, B1 + 0.03))
    k = T.mezclar(k, "crema", T.suave(u, B2 - 0.03, B2 + 0.03))
    return k * (0.55 + 0.41 * T.suave(u, B2 - 0.03, B2 + 0.03))[:, None]      # ronda 12: en la gota el núcleo asoma entre mechones; mismo tono


T.pintar(nucleo, color_nucleo)

total_tris = 0
for ob in [nucleo] + objs:
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    total_tris += tris
    co, _ = T._verts(ob)
    print("REVISAR", ob.name, T.revisar(ob), "tris", tris, "caja", np.round(co.min(0), 2), np.round(co.max(0), 2),
          flush=True)
print("EJE", [tuple(np.round(a, 3)) for a in ART], "largo %.3f" % TOTAL, flush=True)
print("TOTAL tris", total_tris, "relieve", int((~es_sil).sum()), "silueta", int(es_sil.sum()), flush=True)

T.guardar_parte("cola")

# ------------------------------------------------------------------ capturas
VISTAS = [a for a in ARG if not a.replace(".", "").isdigit()]


def quiere(v):
    return not VISTAS or v in VISTAS


if quiere("lado"):
    T.comparar("lado", "cola_lado")
if quiere("detras"):
    T.comparar("tres_cuartos_detras", "cola_34")
if quiere("juego"):
    T.comparar("juego", "cola_juego")
if quiere("juegodetras"):
    T.comparar("juego_detras", "cola_juego_detras")
if quiere("delante"):
    T.comparar("tres_cuartos_delante", "cola_34_delante")
if quiere("hoja"):
    T.hoja("cola_hoja", objetivo=(0, 2.55, 1.25), ancho=4.5, vistas=((90, 0), (180, 4), (0, 4), (270, 0)),
           w=800, h=640)
if quiere("cerca"):
    T.render_libre((0, 2.2, 1.6), 100, 5, 2.6, 1300, 1000, "cola_cerca_rojo")
    T.render_libre((0, 3.1, 0.8), 100, 5, 2.6, 1300, 1000, "cola_cerca_punta")
if quiere("punta"):
    T.render_libre((0, 3.5, 0.45), 90, 0, 1.7, 1300, 800, "cola_punta_lado")
    T.render_libre((0, 3.4, 0.45), 120, -25, 2.2, 1300, 900, "cola_punta_abajo")
if quiere("union"):
    # fantasma de la grupa y los muslos (anca ancha de la ronda 2), solo para mirar la unión; no va en la parte
    def grupa(p):
        q = T.espejo(p)
        d = T.elipsoide(p, (0, 0.55, 2.02), (0.72, 0.95, 0.52))
        d = T.union_s(d, T.elipsoide(q, (0.38, 0.85, 1.75), (0.36, 0.55, 0.62)), 0.12)
        for a, b, ra, rb in (("cadera", "rodilla", 0.34, 0.2), ("rodilla", "corvejon", 0.2, 0.11),
                             ("corvejon", "zarpa_tra", 0.11, 0.14)):
            d = T.union_s(d, T.capsula(q, T.artic(a), T.artic(b), ra, rb), 0.08)
        return d
    g = T.malla_sdf("_grupa", grupa, (-1, -0.6, -0.05), (1, 1.9, 2.7), voxel=0.03, coleccion="_fantasma")
    T.pintar(g, "#8a8a8a")
    T.poner(g, T.material("_gris", "#8a8a8a", vetas=0, ao=0))
    T.hoja("cola_union", objetivo=(0, 1.9, 1.4), ancho=5.2, vistas=((90, 0), (146, 8), (180, 5), (90, 89)),
           w=800, h=640)
