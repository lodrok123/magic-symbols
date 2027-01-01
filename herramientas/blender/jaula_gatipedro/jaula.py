# -*- coding: utf-8 -*-
r"""LA JAULA-TRAMPA DEL GATIPEDRO (sin lámina; diseño escrito en docs/conceptos/gatipedro/PLAN_PASADA2.md, «Jaula»).

QUÉ LA HACE SER ESTA Y NO OTRA: es una TRAMPA DE GUILLOTINA hecha en casa. Dos postes delanteros el doble de altos que la jaula, con
un dintel y un gancho arriba, y por la canal de los postes baja un rastrillo de puntas: se ve por dónde se entra y que eso cae. El
resto es un cajón bajo de madera vieja y gris con pocos barrotes forjados, abierto de vista por arriba.

  lanzar.ps1 herramientas\blender\jaula_gatipedro\jaula.py                 -> output\jaula_gatipedro\jaula_gatipedro.glb
  ... -Argumentos "final"                                                  -> además arte\modelos\jaula_gatipedro.glb
Objetos: Cuerpo y Puerta (cerrada; el juego la sube con position.y hasta 1,25). Frente: -Y aquí, +Z en Godot.
"""
import math
import os
import shutil
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sal_gatipedro"))
import hornear as H  # noqa: E402
import numpy as np  # noqa: E402

T = H.T
FINAL = "final" in sys.argv
CARPETA = H.ruta("output", "jaula_gatipedro", "tex", "x")[:-2]
GLB = H.ruta("output", "jaula_gatipedro", "jaula_gatipedro.glb")

LADO, ALTO, SUBE = 1.28, 1.36, 1.25
M = LADO / 2
POSTE = 0.11
EJE = M - POSTE / 2              # eje de los postes
PISO = 0.06                      # cara de arriba de los tablones (la misma que hoy)
ALTO_PUERTA = 1.02
GUIA = PISO + ALTO_PUERTA + SUBE + 0.145     # hasta dónde llegan los postes de delante: la argolla queda colgada del gancho, sin tocar el dintel
Y_PUERTA = -EJE
rnd = np.random.RandomState(4)
PIEZAS = {"Cuerpo": [], "Puerta": []}


# ------------------------------------------------------------------ piezas
def viga(parte, a, b, ancho, grueso, arriba=(0, 0, 1), chaflan=0.012, paso=0.07, gasto=1.0, tono=None, mat="madera", punta=0.0,
         combado=0.0):
    """Madero labrado a hacha de a hasta b: sección rectangular con los cantos comidos de forma desigual, cabezas biseladas.
    ancho va perpendicular a `arriba`; grueso, según `arriba`. No se estira: la veta se genera con el largo real."""
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a)
    t = (b - a) / L
    u = np.array(arriba, float)
    u = u - t * (u @ t)
    if np.linalg.norm(u) < 1e-3:
        u = np.cross(t, (0, 1, 0)) if abs(t[1]) < 0.9 else np.cross(t, (1, 0, 0))
    u /= np.linalg.norm(u)
    l = np.cross(t, u)
    n = max(int(L / paso), 2)
    s = np.concatenate([[0, 0.006], np.linspace(0.03, L - 0.03, n), [L - 0.006, L]])
    sem = rnd.randint(1, 9999)
    fase = rnd.rand(8) * 50
    V, A = [], []
    ha, hg = ancho / 2, grueso / 2
    for i, si in enumerate(s):
        cabeza = 0.006 if i in (0, len(s) - 1) else 0.0
        p = np.stack([np.full(8, si * 7.0) + fase, np.arange(8) * 3.7, np.full(8, sem * 0.13)], 1).astype(np.float32)
        r = T.ruido(p, 1.0, 2, sem % 50)
        c = chaflan * (1 + 0.75 * gasto * r[:4]) + np.maximum(r[4:] - 0.45, 0) * chaflan * 3.0 * gasto      # algún bocado
        q = np.array([si * 2.2 + fase[0], sem * 0.37, 0.0], np.float32)[None, :]
        da = ha * (1 + 0.035 * gasto * float(T.ruido(q, 1.0, 2, 3)[0])) - cabeza
        dg = hg * (1 + 0.035 * gasto * float(T.ruido(q + 9, 1.0, 2, 4)[0])) - cabeza
        esq = [(da, -dg + c[0]), (da, dg - c[1]), (da - c[1], dg), (-da + c[2], dg), (-da, dg - c[2]), (-da, -dg + c[3]), (-da + c[3], -dg), (da - c[0], -dg)]
        com = combado * math.sin(math.pi * si / L)
        for x, y in esq:
            V.append(a + t * si + l * x + u * (y + com))
            A.append((x + sem % 17, y + sem % 23, si))
    k = len(s)
    F = []
    for i in range(k - 1):
        for j in range(8):
            j2 = (j + 1) % 8
            F.append((i * 8 + j, i * 8 + j2, (i + 1) * 8 + j2, (i + 1) * 8 + j))
    tapas = [tuple(range(7, -1, -1)), tuple((k - 1) * 8 + j for j in range(8))]
    V = np.array(V)
    F = np.array(F)
    if T._volumen(V, F) < 0:
        F = F[:, ::-1]
        tapas = [x[::-1] for x in tapas]
    tapas = np.array(tapas)
    ob = T._objeto("viga", V, [F, tapas], suave=True)
    H.vec_attr(ob, "veta", np.array(A))
    tn = rnd.rand() if tono is None else tono
    H.vec_attr(ob, "grumo", np.tile([tn, 0, 0], (len(V), 1)))
    ob.data.set_sharp_from_angle(angle=math.radians(28))
    PIEZAS[parte].append((ob, mat))
    return ob


def hierro(parte, puntos, r, lados=8, irregular=0.10, seg=3, punta=None):
    """Barra forjada: grosor que varía a martillo y un poco torcida. punta: largo de la punta afilada del final."""
    P = np.array(puntos, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    n = max(int(s[-1] / 0.075), 3)
    t = np.linspace(0, s[-1], n)
    Q = np.stack([np.interp(t, s, P[:, c]) for c in range(3)], 1)
    sem = rnd.rand(3) * 90
    des = np.stack([T.ruido(np.stack([t * 3.0 + sem[c], t * 0 + c, t * 0], 1).astype(np.float32), 1.0, 2, c) for c in range(3)], 1)
    Q = Q + des * r * 0.35 * np.minimum(np.minimum(t, t[-1] - t) / 0.08, 1)[:, None]
    R = r * (1 + irregular * T.ruido(np.stack([t * 14 + sem[0], t * 0, t * 0], 1).astype(np.float32), 1.0, 2, 7))
    if punta:
        d = (Q[-1] - Q[-2]) / np.linalg.norm(Q[-1] - Q[-2])
        base = Q[-1]
        Q = np.vstack([Q[:-1], base - d * 0.004, base, base + d * punta * 0.30, base + d * punta])
        R = np.concatenate([R[:-1], [r, r * 1.05, r * 2.4, r * 0.12]])
    ob = T.tubo("barra", Q, R, lados=lados, seg=1 if punta else seg, suave=not punta, tapas=True)
    _hierro(parte, ob)
    return ob


def _hierro(parte, ob):
    H.vec_attr(ob, "veta", T._verts(ob)[0])
    H.vec_attr(ob, "grumo", np.tile([rnd.rand(), 0, 0], (len(ob.data.vertices), 1)))
    PIEZAS[parte].append((ob, "hierro"))


def pletina(parte, a, b, ancho, grueso, arriba):
    return viga(parte, a, b, ancho, grueso, arriba, chaflan=min(ancho, grueso) * 0.22, paso=0.09, gasto=0.8, mat="hierro")


def clavo(parte, p, n, r=0.012):
    """Cabeza de clavo o remache: casquete aplastado, irregular."""
    n = np.array(n, float) / np.linalg.norm(n)
    d, f = H.icosfera(1)
    v = d * r * (1 + 0.10 * rnd.normal(size=(len(d), 1)))
    h = v @ n
    v = v - n[None, :] * (h * 0.40)[:, None]
    f = f[(h[f] > -r * 0.45).any(1)]
    usados = np.unique(f)
    idx = np.full(len(v), -1)
    idx[usados] = np.arange(len(usados))
    _hierro(parte, T._objeto("clavo", v[usados] + np.array(p), idx[f]))


def abrazadera(parte, c, lado_x, lado_y, z, alto=0.040, g=0.008, abierta=0):
    """Fleje de hierro que da la vuelta a un poste, con un remache por cara. abierta: lado (±1 en X) sin fleje, por donde corre la puerta."""
    x, y = c
    for sx, sy, w in ((1, 0, lado_y), (-1, 0, lado_y), (0, 1, lado_x), (0, -1, lado_x)):
        if abierta and sx == abierta:
            continue
        q = np.array([x + sx * (lado_x / 2 + g / 2), y + sy * (lado_y / 2 + g / 2), z])
        d = np.array([sy, sx, 0.0]) * (w / 2 + g)
        pletina(parte, q - d, q + d, alto, g, (sx, sy, 0))
        clavo(parte, q + np.array([sx, sy, 0]) * g * 0.6, (sx, sy, 0), 0.010)


def aro(parte, c, R, r, normal=(0, 1, 0)):
    ob = T.superficie("aro", lambda u, v: _toro(u, v, R, r), 20, 9, cerrada_u=True)
    q = np.array(T.Vector((0, 0, 1)).rotation_difference(T.Vector(normal)).to_matrix())
    v, _ = T._verts(ob)
    ob.data.vertices.foreach_set("co", np.ascontiguousarray(v @ q.T + np.array(c), np.float32).ravel())
    ob.data.update()
    _hierro(parte, ob)


def _toro(u, v, R, r):
    a, b = u * 2 * math.pi, -v * 2 * math.pi
    q = R + r * np.cos(b)
    return np.stack([q * np.cos(a), q * np.sin(a) * 1.0, r * np.sin(b)], 1) * np.array([1, 1, -1])


# ------------------------------------------------------------------ cuerpo
def cuerpo():
    C = "Cuerpo"
    # patines y tablones del suelo, cada uno de su ancho y con hueco entre ellos
    for x in (-0.45, 0.45):
        viga(C, (x, -M + 0.02, 0.012), (x, M - 0.02, 0.012), 0.09, 0.028)
    anchos = np.array([0.175, 0.150, 0.190, 0.160, 0.180, 0.150, 0.165])
    hueco = (LADO - 0.02 - anchos.sum()) / (len(anchos) - 1)
    y = -M + 0.01
    for w in anchos:
        c = y + w / 2
        dx = rnd.uniform(-0.012, 0.012)
        l = M - 0.005 + rnd.uniform(-0.012, 0.006)
        g = rnd.uniform(-0.8, 0.8) * 0.01
        z = PISO - 0.0175 + rnd.uniform(-0.003, 0.002)
        viga(C, (-l + dx, c - g, z), (l + dx, c + g, z), w, 0.035, chaflan=0.007, gasto=1.2)
        for x in (-0.45, 0.45):
            clavo(C, (x + rnd.uniform(-.02, .02), c + rnd.uniform(-.04, .04), z + 0.0175), (0, 0, 1), 0.012)
        y += w + hueco
    # postes: los de atrás a la altura de la jaula; los de delante son las guías y suben hasta donde llega la puerta
    for x in (-EJE, EJE):
        viga(C, (x, EJE, 0.0), (x, EJE, ALTO), POSTE, POSTE, (0, 1, 0), 0.016)
        viga(C, (x, -EJE, 0.0), (x, -EJE, GUIA), POSTE, POSTE, (0, 1, 0), 0.016)
        s = -np.sign(x)
        for dy in (-0.038, 0.038):                                                    # la canal: dos listones y el hueco entre ellos
            xx = x + s * (POSTE / 2 + 0.014)
            viga(C, (xx, Y_PUERTA + dy, PISO), (xx, Y_PUERTA + dy, GUIA - 0.02), 0.030, 0.026, (0, 1, 0), 0.005)
        for z in (0.16, 1.20):
            abrazadera(C, (x, EJE), POSTE, POSTE, z)
        for z in (0.16, 1.20, 1.86, GUIA - 0.10):
            abrazadera(C, (x + s * 0.014, -EJE), POSTE + 0.028, POSTE, z, abierta=s)
    # largueros de arriba y dintel
    zl = ALTO - 0.045
    tira = 0.075
    viga(C, (-M + 0.09, EJE, zl), (M - 0.09, EJE, zl), 0.07, tira, (0, 0, 1))
    for x in (-EJE, EJE):
        viga(C, (x, -EJE + 0.05, zl), (x, EJE - 0.05, zl), 0.07, tira, (0, 0, 1))
        viga(C, (x, -EJE + 0.05, PISO + 0.03), (x, EJE - 0.05, PISO + 0.03), 0.06, 0.06, (0, 0, 1))
        # tornapunta: aguanta la guía contra el larguero (y dice que lo alto es de la puerta, no otra jaula)
        viga(C, (x, -EJE + 0.03, 1.80), (x, -0.16, ALTO - 0.03), 0.055, 0.055, (0, 0, 1), 0.010)
    viga(C, (-EJE + 0.05, EJE, PISO + 0.03), (EJE - 0.05, EJE, PISO + 0.03), 0.06, 0.06, (0, 0, 1))
    viga(C, (-M - 0.05, -EJE, GUIA + 0.035), (M + 0.05, -EJE, GUIA + 0.035), 0.13, 0.095, (0, 0, 1), 0.018)
    # gancho del dintel, donde cuelga la argolla
    zg = GUIA - 0.012
    hierro(C, [(0, -EJE, zg + 0.02), (0, -EJE, zg - 0.035), (0.0, -EJE - 0.022, zg - 0.062), (0.0, -EJE - 0.048, zg - 0.048), (0.0, -EJE - 0.050, zg - 0.022)],
           0.010, 7, 0.05, 4)
    aro(C, (0, -EJE, zg - 0.004), 0.022, 0.007, (0, 0, 1))
    # barrotes: cuatro por lado, cuatro detrás, tres en el techo
    z0, z1 = PISO + 0.045, ALTO - 0.07
    for x in (-EJE, EJE):
        for y in np.linspace(-0.36, 0.36, 4):
            hierro(C, [(x, y, z0), (x + rnd.uniform(-.006, .006), y + rnd.uniform(-.010, .010), 0.7), (x, y, z1)], 0.0165)
        d = np.sign(x)
        pletina(C, (x + d * 0.021, -EJE + 0.05, 0.70), (x + d * 0.021, EJE - 0.05, 0.70), 0.042, 0.010, (1, 0, 0))
        for y in np.linspace(-0.36, 0.36, 4):
            clavo(C, (x + d * 0.027, y, 0.70), (d, 0, 0), 0.013)
    for x in np.linspace(-0.345, 0.345, 4):
        hierro(C, [(x, EJE, z0), (x + rnd.uniform(-.010, .010), EJE + rnd.uniform(-.006, .006), 0.7), (x, EJE, z1)], 0.0165)
        clavo(C, (x, EJE + 0.027, 0.70), (0, 1, 0), 0.013)
    pletina(C, (-EJE + 0.05, EJE + 0.021, 0.70), (EJE - 0.05, EJE + 0.021, 0.70), 0.042, 0.010, (0, 1, 0))
    for x in (-0.29, 0.0, 0.29):
        hierro(C, [(x, -EJE + 0.10, zl), (x + rnd.uniform(-.01, .01), 0, zl + 0.012), (x, EJE - 0.02, zl)], 0.0165)
    hierro(C, [(-EJE, -EJE + 0.10, zl), (0, -EJE + 0.10 + rnd.uniform(-.01, .01), zl), (EJE, -EJE + 0.10, zl)], 0.0165)   # el de delante sujeta los tres
    pletina(C, (-EJE + 0.02, 0.10, zl + 0.030), (EJE - 0.02, 0.10, zl + 0.030), 0.040, 0.010, (0, 0, 1))
    for x in (-0.29, 0.0, 0.29):
        clavo(C, (x, 0.10, zl + 0.036), (0, 0, 1), 0.013)
    paja(C)


def paja(parte):
    """Un puñado de paja echado al fondo: briznas finas dobladas, en montoncito, y algunas sueltas."""
    V, F, A, k = [], [], [], 0
    for i in range(190):
        suelta = i > 150
        a = rnd.rand() * 6.283
        q = abs(rnd.normal(0, 0.17)) if not suelta else rnd.uniform(0.25, 0.42)
        c = np.array([0.12 + q * math.cos(a), 0.22 + q * math.sin(a) * 0.8, 0.0])
        c[:2] = np.clip(c[:2], -0.47, 0.47)
        alto = 0 if suelta else 0.055 * math.exp(-(q / 0.17) ** 2) * rnd.rand()
        d = rnd.rand() * 6.283
        L = rnd.uniform(0.10, 0.24)
        w = rnd.uniform(0.0035, 0.0065)
        t = np.array([math.cos(d), math.sin(d), 0])
        lat = np.array([-t[1], t[0], 0])
        inc = rnd.uniform(-0.12, 0.20) if not suelta else 0
        cur = rnd.uniform(-0.25, 0.25)
        for j, s in enumerate((-0.5, -0.17, 0.17, 0.5)):
            p = c + t * s * L + lat * cur * L * (s * s) * 2
            z = PISO + 0.004 + alto + max(inc * s * L, -alto) + 0.004 * rnd.rand()
            p = np.clip(p, -0.52, 0.52)
            p[2] = z
            ww = w * (0.55 if j in (0, 3) else 1)
            V += [p - lat * ww, p + np.array([0, 0, ww * 1.3]), p + lat * ww]
            A += [(rnd.rand() * 0 + i % 13, 0, s * L)] * 3
        for j in range(3):
            b = k + j * 3
            F += [(b, b + 3, b + 4, b + 1), (b + 1, b + 4, b + 5, b + 2)]
        k += 12
    F = np.array(F)
    V = np.array(V)
    n = np.cross(V[F[:, 2]] - V[F[:, 0]], V[F[:, 3]] - V[F[:, 1]])
    F = np.where((n[:, 2] < 0)[:, None], F[:, ::-1], F)
    ob = T._objeto("paja", V, F, suave=False)
    H.vec_attr(ob, "veta", np.array(A))
    H.vec_attr(ob, "grumo", np.repeat(np.stack([rnd.rand(190), np.zeros(190), np.zeros(190)], 1), 12, 0))
    PIEZAS[parte].append((ob, "paja"))


# ------------------------------------------------------------------ puerta: el rastrillo
def puerta():
    P = "Puerta"
    y, z0, z1 = Y_PUERTA, PISO + 0.012, PISO + ALTO_PUERTA
    w = EJE - POSTE / 2 - 0.012                                                       # entra en la canal sin tocar el poste
    for s in (-1, 1):
        viga(P, (s * (w - 0.022), y, z0 + 0.06), (s * (w - 0.022), y, z1), 0.044, 0.036, (0, 1, 0), 0.006)
    ztr = z1 - 0.06
    viga(P, (-w + 0.045, y, ztr), (w - 0.045, y, ztr), 0.12, 0.055, (0, 1, 0), 0.012)      # travesaño
    for s in (-1, 1):                                                                   # escuadras del travesaño al montante
        x = s * (w - 0.110)
        pletina(P, (x - 0.085, y - 0.032, ztr), (x + 0.085, y - 0.032, ztr), 0.038, 0.009, (0, 1, 0))
        for dx in (-0.055, 0.055):
            clavo(P, (x + dx, y - 0.037, ztr), (0, -1, 0), 0.011)
    pletina(P, (0, y - 0.032, ztr - 0.058), (0, y - 0.032, ztr + 0.062), 0.060, 0.009, (0, 1, 0))
    clavo(P, (0, y - 0.037, ztr - 0.035), (0, -1, 0), 0.012)
    aro(P, (0, y - 0.016, z1 + 0.012), 0.016, 0.006, (1, 0, 0))                          # grapa y argolla
    aro(P, (0, y - 0.020, z1 + 0.052), 0.038, 0.0085, (0, 1, 0))
    for x in np.linspace(-0.345, 0.345, 4):                                               # barrotes con punta hacia abajo
        hierro(P, [(x, y, ztr - 0.05), (x + rnd.uniform(-.005, .005), y, 0.6), (x, y, z0 + 0.120)], 0.0165, punta=0.120)
    for z in (0.64, 0.27):
        pletina(P, (-w + 0.024, y - 0.022, z), (w - 0.024, y - 0.022, z), 0.044, 0.010, (0, 1, 0))
        for x in np.linspace(-0.345, 0.345, 4):
            clavo(P, (x, y - 0.028, z), (0, -1, 0), 0.013)


def cierre():
    """Tabla fija entre la puerta caída y el techo, justo por detrás de la canal: sin ella quedaba un hueco por el que cabía el gato.
    Va la última para no mover el azar de las demás piezas."""
    y, z = -EJE + 0.092, 1.185
    viga("Cuerpo", (-EJE + 0.04, y, z), (EJE - 0.04, y, z), 0.20, 0.036, (0, 1, 0), 0.008)
    for s in (-1, 1):
        for dz in (-0.055, 0.055):
            clavo("Cuerpo", (s * (EJE - 0.105), y - 0.018, z + dz), (0, -1, 0), 0.012)


# ------------------------------------------------------------------ materiales de partida
def _base(nombre):
    m, N, b = H.nuevo_material(nombre)
    v = N.nodo("ShaderNodeAttribute", attribute_name="veta").outputs["Vector"]
    s = N.nodo("ShaderNodeSeparateXYZ")
    N.pon(s.inputs[0], N.nodo("ShaderNodeAttribute", attribute_name="grumo").outputs["Vector"])
    g = N.nodo("ShaderNodeNewGeometry")
    return m, N, b, v, s.outputs[0], g


def _arista(N, g, radio, a, b_):
    bev = N.nodo("ShaderNodeBevel", samples=8)
    bev.inputs["Radius"].default_value = radio
    dot = N.nodo("ShaderNodeVectorMath", operation="DOT_PRODUCT")
    N.pon(dot.inputs[0], bev.outputs[0])
    N.pon(dot.inputs[1], g.outputs["Normal"])
    return N.rango(N.math("SUBTRACT", 1.0, dot.outputs["Value"]), a, b_)


def mat_madera():
    """Casi gris a propósito: la luz de la cueva es muy cálida y un marrón normal sale naranja (medido en m20)."""
    m, N, b, v, tono, g = _base("_madera")
    p = g.outputs["Position"]
    col = N.mezcla(T._lin4("#5a5047"), T._lin4("#74695e"), tono)
    ancha = N.ruido(N.vec(v, (1, 1, 0.07)), 42, 2, 0.5, 0.6)
    col = N.mezcla(col, T._lin4("#463d36"), N.rango(ancha, 0.50, 0.68, 0.0, 0.75))
    fina = N.ruido(N.vec(v, (1, 1, 0.03)), 190, 2, 0.5, 0.3)
    linea = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", fina, 0.5)), 0.0, 0.06, 1.0, 0.0)
    grieta = N.ruido(N.vec(v, (1, 1, 0.045), (4, 2, 7)), 60, 1, 0.4)                    # rajas largas, pocas
    grieta = N.math("MULTIPLY", N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", grieta, 0.5)), 0.0, 0.018, 1.0, 0.0),
                    N.rango(N.ruido(N.vec(v, (1, 1, 0.3), (1, 8, 3)), 9), 0.50, 0.58))
    col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", linea, 0.22)))
    col = N.mezcla(col, T._lin4("#272019"), N.math("MULTIPLY", grieta, 0.9))
    col = N.por(col, N.rango(N.ruido(p, 7, 3), 0.3, 0.7, 0.86, 1.12))
    gasto = N.math("MULTIPLY", _arista(N, g, 0.012, 0.01, 0.10), N.rango(N.ruido(p, 22, 3), 0.38, 0.62, 0.15, 0.85))
    col = N.mezcla(col, T._lin4("#958979"), gasto)
    col = N.mezcla(T._lin4("#2a231d"), col, N.rango(H.nodo_ao(N, 0.09), 0.15, 0.85))
    N.pon(b.inputs["Base Color"], col)
    alto = N.math("SUBTRACT", N.math("MULTIPLY", ancha, 0.6), N.math("ADD", N.math("MULTIPLY", linea, 0.35), N.math("MULTIPLY", grieta, 1.6)))
    N.pon(b.inputs["Normal"], N.relieve(alto, 0.0045, None, 0.8))
    return m


def mat_hierro():
    m, N, b, v, tono, g = _base("_hierro")
    p = g.outputs["Position"]
    col = N.mezcla(T._lin4("#484d55"), T._lin4("#5b6069"), tono)
    golpe = N.ruido(p, 34, 2)
    col = N.por(col, N.rango(golpe, 0.3, 0.7, 0.82, 1.18))
    oxido = N.rango(N.ruido(p, 17, 4, 0.65), 0.57, 0.70)
    col = N.mezcla(col, T._lin4("#4d3c32"), N.math("MULTIPLY", oxido, 0.75))
    col = N.mezcla(col, T._lin4("#7d828a"), N.math("MULTIPLY", _arista(N, g, 0.005, 0.02, 0.16), 0.55))
    col = N.mezcla(T._lin4("#1a1a1c"), col, N.rango(H.nodo_ao(N, 0.05), 0.15, 0.80))
    N.pon(b.inputs["Base Color"], col)
    N.pon(b.inputs["Normal"], N.relieve(golpe, 0.007, N.relieve(N.ruido(p, 120, 2), 0.0012, None, 0.5), 0.8))
    return m


def mat_paja():
    m, N, b, v, tono, g = _base("_paja")
    col = N.mezcla(T._lin4("#877c5c"), T._lin4("#b9ad88"), tono)
    col = N.mezcla(T._lin4("#443b2a"), col, N.rango(H.nodo_ao(N, 0.05), 0.15, 0.75))
    N.pon(b.inputs["Base Color"], col)
    N.pon(b.inputs["Normal"], N.relieve(N.ruido(v, 60), 0.0005))
    return m


def principal():
    T.nueva()
    cuerpo()
    puerta()
    cierre()
    trozos = {}
    for parte, l in PIEZAS.items():
        for mat in ("madera", "hierro", "paja"):
            obs = [o for o, m in l if m == mat]
            if obs:
                trozos[parte, mat] = T.juntar("%s_%s" % (parte, mat), obs)
                H.triangular(trozos[parte, mat])
                print("TRIS", parte, mat, len(trozos[parte, mat].data.polygons))
    suelo = H.suelo_plano("#888888")
    # la puerta se hornea aparte, a un lado: se mueve, así que no puede llevar pintada la sombra de los postes ni al revés
    lejos = (0, 6, 0)
    for mat, lado, hacer, kw in (("madera", 2048, mat_madera, dict(rugosidad=0.88, especular=0.25)),
                                 ("hierro", 1024, mat_hierro, dict(rugosidad=0.50, metalico=0.35)),
                                 ("paja", 256, mat_paja, dict(rugosidad=0.95, especular=0.2))):
        obs = [o for (q, m), o in trozos.items() if m == mat]
        H.desplegar(obs, lado, 60, 3)
        ver = [suelo] + [o for (q, m), o in trozos.items() if m != mat and q == "Cuerpo"]
        H.hornear(obs, hacer(), mat, lado, CARPETA, {o: lejos for (q, m), o in trozos.items() if q == "Puerta"}, visibles=ver, **kw)
    final = []
    for parte in ("Cuerpo", "Puerta"):
        o = T.juntar(parte, [x for (q, m), x in trozos.items() if q == parte])
        final.append(o)
    H.exportar(final, GLB)
    if FINAL:
        shutil.copyfile(GLB, H.ruta("arte", "modelos", "jaula_gatipedro.glb"))
        print("COPIADO a arte/modelos")


principal()
