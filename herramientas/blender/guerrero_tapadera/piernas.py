# -*- coding: utf-8 -*-
"""Piernas del guerrero de la tapadera: pantalón corto con parches, piernas, vendas, cuero, sandalia y pies.
Qué las hace ser estas: pantalón muy acampanado con el bajo en lóbulos rotos, más largo por la entrepierna, y la pierna
sin tocarlo; vendas anchas que se cruzan en diagonal (altas por fuera, bajas por dentro), nunca aros iguales; pie
descalzo enorme de cuatro dedos con una tira de cuero que cruza el empeine y talonera cerrada con suela por detrás.
  herramientas\\blender\\comun\\ronda.ps1 herramientas\\blender\\guerrero_tapadera\\piernas.py guerrero_tapadera -Salida piernas_r1
Medidas en píxeles de la lámina: «sep» = separación en px del eje del cuerpo; «alt» = altura py medida en el eje.
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get("TALLER_COMUN") or os.path.join(_AQUI, "..", "comun"))
sys.path.insert(0, _AQUI)
import taller as T  # noqa: E402
from bulto import F, u, S, EX, EY  # noqa: E402

CE, SE = math.cos(math.radians(5.0)), math.sin(math.radians(5.0))
VOX = 0.0032


def alt(p):
    """Altura en px de la lámina, como si el punto estuviera en el eje (y = 0)."""
    return EY - S * CE * p[:, 2]


def visto(p):
    """py con el que se ve el punto desde su lado: de frente los de delante y de espalda los de detrás."""
    return EY - S * (p[:, 2] * CE - np.abs(p[:, 1]) * SE)


def tabla(x, pares):
    xs, ys = zip(*pares)
    return np.interp(x, xs, ys).astype(np.float32)


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def elipse2(dx, dy, rx, ry):
    """Distancia aproximada a una elipse en planta (rx, ry pueden cambiar por punto)."""
    k0 = np.sqrt((dx / rx) ** 2 + (dy / ry) ** 2)
    k1 = np.sqrt((dx / rx ** 2) ** 2 + (dy / ry ** 2) ** 2)
    return np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -np.minimum(rx, ry))


# ------------------------------------------------------------------ pantalón
FUERA = ((440, 76), (455, 78), (480, 87), (500, 98), (520, 110), (550, 119), (580, 134.5), (605, 149), (650, 163))
DENTRO = ((440, 0), (565, 0), (582, 2), (602, 10), (620, 13), (645, 15))
FONDO = ((440, 0.128), (455, 0.133), (480, 0.146), (500, 0.158), (520, 0.170), (560, 0.182), (605, 0.196), (650, 0.205))
BAJO_C, BAJO_R = 81.0, 68.0
# contorno del bajo: (sep, py) de dentro a fuera; ondas anchas y redondas, dos picos solo junto a la entrepierna
BAJO = ((13, 630), (14.5, 638), (18, 643.5), (21, 642), (23.5, 637.5), (25.5, 633.5), (28, 638.5), (31.5, 642), (36, 638.5), (41, 632), (45, 625.5),
        (47.5, 621), (50, 624.5), (55, 629.5), (61, 631.8), (64.5, 631.8), (67, 630), (70, 630.8), (75, 626.5), (80, 619), (85, 610.5), (89, 615),
        (96, 618.7), (103, 619.8), (106, 618.6), (109, 619.6), (117, 618.4), (123, 613.5), (126, 605.5), (130, 609.5), (137, 610.3), (143, 608.5), (147, 605), (149, 601))
MUESCAS = (25.5, 47.5, 85, 126, 149)


def _ang(sep):
    return math.degrees(math.acos(max(-1.0, min(1.0, (sep - BAJO_C) / BAJO_R))))


BAJO_ANG = sorted((_ang(s), y) for s, y in BAJO)
MUESCAS_ANG = [_ang(s) for s in MUESCAS]


def _pant_angulo(q):
    rx = u(BAJO_R)
    return np.degrees(np.arctan2(np.abs(q[:, 1]) / 0.196, (q[:, 0] - u(BAJO_C)) / rx))


def _pant_fuera(p, plieg=True):
    q = T.espejo(p)
    h = alt(q)
    f, d, ry = tabla(h, FUERA) / S, tabla(h, DENTRO) / S, tabla(h, FONDO)
    pierna = elipse2(q[:, 0] - (f + d) / 2, q[:, 1], (f - d) / 2, ry)
    pierna = np.maximum(pierna, (478 - h) / S * 0.8)
    cad = np.maximum(elipse2(q[:, 0], q[:, 1], f, ry * (1 - 0.6 * suave(h, 515, 571))), (h - 571) / S)
    r = T.union_s(cad, pierna, 0.035)
    # la raja de dentro no puede llenarse con la unión: por debajo de la entrepierna manda la línea de dentro
    r = np.maximum(r, np.where(h > 582, (d - q[:, 0]) * 0.9, -1.0))
    if not plieg:
        return r * 0.9
    a = _pant_angulo(q)
    # un valle que sube desde cada muesca y panza en cada lóbulo
    valle = np.zeros(len(q), np.float32)
    for m, anc in zip(MUESCAS_ANG, (6.0, 6.0, 7.0, 7.0, 9.0)):
        valle += np.exp(-((a - m) / anc) ** 2)
    r += 0.0085 * valle * suave(h, 555, 625)
    # pliegues que salen en abanico de la entrepierna
    dx, dz = q[:, 0] - u(4), (h - 566) / S
    ra, fi = np.sqrt(dx * dx + dz * dz), np.degrees(np.arctan2(dz, np.maximum(dx, 1e-4)))
    peso = suave(ra, u(8), u(32)) * (1 - suave(ra, u(75), u(125))) * suave(np.abs(q[:, 1]), 0.05, 0.11)
    for c, anc, pr in ((-46, 9, 0.003), (-14, 8, 0.0045), (16, 8, 0.003), (46, 9, 0.004)):
        r += pr * np.exp(-((fi - c + 10 * np.sin(ra * 14.0)) / anc) ** 2) * peso
    r -= 0.0035 * T.ruido(p, 7.0, 2, 5)
    # costura de la entrepierna
    r += 0.006 * np.exp(-(q[:, 0] / 0.005) ** 2) * suave(h, 480, 530) * (h < 590)
    return r * 0.88


def pantalon(p):
    q = T.espejo(p)
    h = alt(q)
    r = _pant_fuera(p)
    f, d, ry = tabla(h, FUERA) / S, tabla(h, DENTRO) / S, tabla(h, FONDO)
    gr = 0.021
    hueco = elipse2(q[:, 0] - (f + d) / 2, q[:, 1], (f - d) / 2 - gr, ry - gr)
    hueco = np.maximum(hueco, (562 - h) / S)
    r = T.resta_s(r, hueco, 0.006)
    bajo = tabla(_pant_angulo(q), BAJO_ANG) + 0.8 * T.ruido(p, 38.0, 2, 6)
    r = T.inter_s(r, (visto(q) - bajo) / S * 0.62, 0.005)
    return np.maximum(r, (455 - h) / S)


def _pinta_pantalon(co, no):
    q = np.abs(co)
    h = alt(co)
    base = T.hex_rgb("pantalon")          # el de la ficha; claros y sombras salen de él
    c = T.base_color(co, "pantalon")
    c = T.mezclar(c, T.rgb_hex(np.clip(base * (1.18, 1.23, 1.30), 0, 1)), np.clip(T.ruido(co, 9.0, 3, 2) * 0.9 + 0.45, 0, 1) * 0.85)
    ra = np.sqrt((q[:, 0] - 0.0) ** 2 + ((h - 572) / S) ** 2)
    c = T.mezclar(c, T.rgb_hex(base * 0.52), (1 - suave(ra, 0.0, 0.16)) * 0.75)
    c = T.mezclar(c, T.rgb_hex(base * 0.64), (1 - suave(h, 510, 548)) * 0.7)
    vis = visto(co)
    falta = tabla(_pant_angulo(q), BAJO_ANG) - vis
    canto = np.exp(-((falta - 5.0) / 2.5) ** 2)
    c = T.mezclar(c, T.rgb_hex(np.clip(base * 1.32, 0, 1)), canto * 0.45 * (0.5 + 0.5 * np.clip(T.ruido(co, 30, 2, 8) * 2 + 0.5, 0, 1)))
    c = T.mezclar(c, T.rgb_hex(base * 0.56), (1 - suave(falta, 0.5, 3.0)) * 0.7)
    dentro = _pant_fuera(co.astype(np.float32)) < -0.008
    c[dentro] = T.hex_rgb("#1e2126")
    return c


# ------------------------------------------------------------------ parches y grapas (px de su vista)
def _px(p, espalda):
    """Píxel de frente o de espalda con el que se ve cada punto."""
    if espalda:
        return 1472 - S * p[:, 0], 788 - S * (p[:, 2] * CE - p[:, 1] * SE)
    return EX + S * p[:, 0], EY - S * (p[:, 2] * CE + p[:, 1] * SE)


def _poligono(x, y, esq):
    """Distancia con signo a un polígono convexo (px), positiva fuera."""
    d = np.full(len(x), -1e9, np.float32)
    n = len(esq)
    cx, cy = np.mean(esq, axis=0)
    for i in range(n):
        (ax, ay), (bx, by) = esq[i], esq[(i + 1) % n]
        nx, ny = by - ay, ax - bx
        l = math.hypot(nx, ny)
        nx, ny = nx / l, ny / l
        if (cx - ax) * nx + (cy - ay) * ny > 0:
            nx, ny = -nx, -ny
        d = np.maximum(d, (x - ax) * nx + (y - ay) * ny)
    return d


PARCHES = {   # nombre: (color, espalda, esquinas)
    "ocre_f": ("#ae8038", False, ((811, 540), (847, 555), (832, 601), (791, 585))),
    "verde_f": ("#4a7274", False, ((1007, 562), (1046, 546), (1059, 587), (1023, 605))),
    "verde_e": ("#4a7274", True, ((1361, 545), (1399, 558), (1385, 603), (1344, 589))),
    "ocre_e": ("#ae8038", True, ((1552, 560), (1591, 546), (1605, 586), (1567, 605))),
}


def parche(clave):
    _, esp, esq = PARCHES[clave]
    sem = sorted(PARCHES).index(clave)

    def f(p):
        x, y = _px(p, esp)
        borde = _poligono(x, y, esq) + 1.8 * T.ruido(p, 34.0, 2, 20 + sem)
        fuera = _pant_fuera(p)
        abomba = 0.0025 * np.clip(-borde / 12.0, 0, 1) + 0.0012 * T.ruido(p, 22.0, 2, 3)
        abomba -= 0.0028 * suave(T.ruido(p, 55.0, 1, 40 + sem), 0.30, 0.55) * suave(borde, -11, -4)      # mellas del borde
        if clave == "verde_f":      # se afina al doblar la esquina para no asomar desde la espalda
            abomba -= 0.0055 * suave(p[:, 1], -0.095, -0.064)
        d = T.inter_s(np.maximum(fuera - 0.0085 - abomba, -(fuera + 0.006)), borde / S * 0.8, 0.005)
        return np.maximum(d, (0.078 - p[:, 1]) if esp else (p[:, 1] + (0.060 if clave == "verde_f" else 0.078)))
    return f


def _girado(cx, cy, a, b, grados):
    c, s = math.cos(math.radians(grados)), math.sin(math.radians(grados))
    return tuple((cx + x * c - y * s, cy + x * s + y * c) for x, y in ((-a, -b), (a, -b), (a, b), (-a, b)))


# el del costado: x = profundidad en px (delante es negativo), y = altura; en la ladera del pantalón mide unos 35 x 40
LADO_C, LADO_A, LADO_B, LADO_G = (1.0, 563.0), 16.5, 17.5, 7.0
ESQ_LADO = _girado(*LADO_C, LADO_A, LADO_B, LADO_G)


def parche_lado(p):
    """El parche ocre del costado: de frente y de espalda solo asoma su filo (py 548-578)."""
    q = T.espejo(p)
    fuera = _pant_fuera(p)
    borde = _poligono(S * q[:, 1], alt(q), ESQ_LADO) + 1.5 * T.ruido(p, 34.0, 2, 27)
    abomba = 0.0008 * T.ruido(p, 22.0, 2, 3) - 0.0022 * suave(T.ruido(p, 55.0, 1, 46), 0.30, 0.55) * suave(borde, -11, -4)
    d = T.inter_s(np.maximum(fuera - 0.0044 - abomba, -(fuera + 0.006)), borde / S * 0.8, 0.003)
    return np.maximum(d, u(90) - q[:, 0])


# las del parche del costado, (y, alt) de cada punta: una puntada en mitad de cada lado
def _puntada(x, y, dx, dy, l=4.6):
    gx, gy = _girado(*LADO_C, x, y, LADO_G)[2]
    c, s = math.cos(math.radians(LADO_G)), math.sin(math.radians(LADO_G))
    vx, vy = dx * c - dy * s, dx * s + dy * c
    return ((gx - vx * l) / S, gy - vy * l, (gx + vx * l) / S, gy + vy * l)


GRAPAS_LADO = (_puntada(-6, -LADO_B, 0.15, 1), _puntada(7, LADO_B, 0.1, 1), _puntada(-LADO_A, 3, 1, 0.1), _puntada(LADO_A, -3, 1, -0.1))
GRAPA_VERDE = ((-0.072, 577, -0.050, 575.5),)      # la del verde de delante que dobla la esquina: se cose desde el costado
GRAPAS = {
    False: ((829.5, 544, 824.5, 554.5), (832.5, 575.5, 843.5, 580.5), (810, 586, 806.5, 597), (791, 573, 797, 571),
            (1024, 550.5, 1029.5, 559), (1010, 585.5, 1021, 581), (1042, 589, 1045, 599.5), (1040, 543, 1041, 551)),
    True: ((1381, 546.5, 1376, 557), (1387, 577.5, 1397, 582.5), (1363, 588, 1360, 598), (1365, 545.5, 1361, 554.5), (1345, 578, 1350.5, 575.5),
           (1573, 545, 1577, 556), (1565, 550.5, 1569, 560), (1554, 586.5, 1566, 582), (1590, 588, 1593.5, 599), (1598, 570, 1603, 567.5)),
}


def grapas(objetos):
    """Hilo gordo con volumen: cada grapa se proyecta sobre la tela por la línea de mira de su vista."""
    def rayos(esp, px, py):
        if esp in ("izq", "der"):
            m = 1.0 if esp == "izq" else -1.0
            z = (EY - py) / S / CE
            return np.array([m * 0.7, px, z]), np.array([0.0, px, z])
        if esp:
            m = np.array([1, -1, 1])
            return F(921 - (px - 1472), py - 1, -0.7) * m, F(921 - (px - 1472), py - 1, 0.0) * m
        return F(px, py, -0.7), F(px, py, 0.0)

    hechas = []
    for esp, lista in list(GRAPAS.items()) + [("izq", GRAPAS_LADO + GRAPA_VERDE), ("der", GRAPAS_LADO)]:
        for i, (x0, y0, x1, y1) in enumerate(lista):
            pts = []
            for t, alza in ((0.0, -0.004), (0.14, 0.0025), (0.5, 0.0045), (0.86, 0.0025), (1.0, -0.004)):
                o, a = rayos(esp, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
                d = (a - o) / np.linalg.norm(a - o)
                mejor = None
                for ob in objetos:
                    c, n = T.rayo(ob, o, d, 0.75)
                    if c is not None and (mejor is None or np.linalg.norm(c - o) < np.linalg.norm(mejor[0] - o)):
                        mejor = (c, n)
                if mejor:
                    pts.append(mejor[0] + mejor[1] * (alza - (0.0022 if esp in ("izq", "der") and alza > 0 else 0)))
            if len(pts) >= 3:
                hechas.append(T.tubo("g%s%d" % (esp, i), pts, u(1.6), lados=10, seg=5, arriba=(0, 0, 1)))
            else:
                print("AVISO grapa sin tela debajo", esp, i)
    return T.juntar("pie_grapas", hechas)


# ------------------------------------------------------------------ pierna y pie (lado +X, con espejo)
EJE = ((540, 78), (620, 79), (650, 80), (675, 82), (700, 84), (725, 88), (745, 89), (800, 88))
RADIO = ((540, 41), (600, 38), (622, 38.5), (630, 40.5), (639, 45), (650, 47.2), (660, 47.5), (666, 46.5), (676, 46), (690, 45.3), (700, 41),
         (712, 37.5), (725, 37), (745, 35), (800, 34))
# perfil: px que sobresale por delante (rodilla) y por detrás (corva hundida y gemelo); no se ve de frente ni de espalda
DELANTE = ((540, 0), (600, 1), (622, 4), (636, 5), (650, 2), (668, -1.5), (690, -2.5), (712, 0), (800, 0))
DETRAS = ((540, 0), (605, -1), (628, -4), (642, -1), (662, 4.5), (676, 5), (692, 2.5), (712, 0), (800, 0))
EJE_Y = ((540, 0.0), (650, -0.005), (680, 0.005), (720, 0.015), (800, 0.025))


def pierna(q):
    h = alt(q)
    cx, cy = tabla(h, EJE) / S, tabla(h, EJE_Y)
    r = sum(tabla(h + k, RADIO) for k in (-6, -4, -2, 0, 2, 4, 6)) / 7 / S
    dy = q[:, 1] - cy
    dy = dy * r / (r + np.where(dy < 0, tabla(h, DELANTE), tabla(h, DETRAS)) / S)
    d = (np.sqrt((q[:, 0] - cx) ** 2 + dy ** 2) - r) * 0.85
    d = np.maximum(d, np.maximum(540 - h, h - 768) / S)
    rot = T.elipsoide(q, F(921 + 86, 634, -0.082), (u(17), 0.041, u(12)))     # rótula blanda
    d = T.union_s(d, rot, 0.014)
    for sep, py in ((66, 636), (106, 634)):      # los dos hoyos a los lados de la rótula
        d = d + 0.0062 * np.exp(-((q[:, 0] - u(sep)) / u(8)) ** 2 - ((h - py) / 11) ** 2) * suave(-q[:, 1], 0.03, 0.07)
    return d


def _z(x, y, z):
    return np.array([u(x), y, z], np.float32)


# dedo: (sep, y de la punta, radio px a lo ancho, radio px en alto)
DEDOS = ((89.0, -0.202, 19.8, 18.6), (120.5, -0.200, 14.6, 16.2), (142.5, -0.178, 12.6, 14.6), (155.0, -0.146, 9.4, 12.0))


def _talon(q):
    talon = T.elipsoide(q, _z(87, 0.045, 0.062), (u(33.5), 0.108, 0.08))
    tobillo = T.capsula(q, _z(88, 0.022, 0.17), _z(88, 0.0, 0.085), u(34), u(34.5))
    return T.union_s(talon, tobillo, 0.03)


def pie(q):
    d = _talon(q)
    # empeine: un radio de cada dedo al tobillo, cada vez más bajo hacia fuera
    for (x, y, r, k), (x0, y0, z0, r0) in zip(((90, -0.135, 21, 0.03), (117, -0.135, 17, 0.03), (134, -0.118, 14, 0.028), (146.5, -0.088, 11.8, 0.022)),
                                          ((86, -0.03, 0.105, 0.056), (97, -0.03, 0.097, 0.052), (107, -0.015, 0.075, 0.048), (119, 0.0, 0.050, 0.046))):
        d = T.union_s(d, T.capsula(q, _z(x0, y0, z0), _z(x, y, u(r)), r0, u(r)), k)
    dd = None
    for x, y, rx, rz in DEDOS:
        lado = 0.16 * (x - 89) / 67
        yema = T.elipsoide(q, _z(x, y, u(rz)), (u(rx), u(rx) * 1.12, u(rz)))
        cuello = T.capsula(q, _z(x, y, u(rz)), _z(x - lado * 60, y + 0.075, u(rz) * 0.95), u(rx) * 0.8, u(rx) * 0.85)
        t = T.union_s(yema, cuello, 0.012)
        dd = t if dd is None else T.union_s(dd, t, 0.004)
    d = T.union_s(d, dd, 0.006)
    # pliegue detrás de cada dedo, solo por abajo y los lados: por detrás se ven sueltos y de frente no cambia nada
    for x, y, rx, rz in DEDOS:
        d = d + 0.0050 * np.exp(-((q[:, 1] - y - u(rx) * 1.0) / 0.0075) ** 2 - ((q[:, 0] - u(x)) / u(rx * 1.25)) ** 4) * (1 - suave(q[:, 2], u(rz) * 1.2, u(rz) * 1.9))
    return T.inter_s(d, -q[:, 2], 0.006)


def piel(p):
    q = T.espejo(p)
    return T.union_s(pierna(q), pie(q), 0.03)


def una(p):
    """Uña blanda: media luna echada sobre cada dedo."""
    q = T.espejo(p)
    d = np.full(len(q), 1.0, np.float32)
    for x, y, rx, rz in DEDOS:
        c = _z(x, y, u(rz))
        yema = T.elipsoide(q, c, (u(rx), u(rx) * 1.12, u(rz)))
        v = q - c
        # región en la cara de arriba y delante: más ancha que larga, con el canto de delante recto
        z1 = v[:, 2] / u(rz)
        x1 = v[:, 0] / u(rx)
        reg = np.sqrt((x1 / 0.51) ** 2 + ((z1 - 0.54) / 0.32) ** 2) - 1.0
        reg = np.maximum(reg * u(rx) * 0.4, (0.58 - 0.065 * (1 - (x1 / 0.51) ** 2) - z1) * u(rz) * 0.8)
        reg = np.maximum(reg, v[:, 1])
        d = np.minimum(d, T.inter_s(np.maximum(yema - 0.0020, -(yema + 0.004)), reg, 0.003))
    return d


def _pinta_piel(co, no):
    q = T.espejo(co.astype(np.float32))
    h = alt(co)
    c = T.base_color(co, "#d0d282")
    c = T.mezclar(c, "#d8dfa1", suave(no[:, 2], -0.1, 0.35) * (1 - suave(no[:, 2], 0.35, 0.7)) * 0.4)
    c = T.mezclar(c, "#c1c275", suave(no[:, 2], 0.45, 0.95) * 0.8)       # el empeine mira al sol y se quemaba
    c = T.mezclar(c, "#b3ac58", suave(-no[:, 2], 0.1, 0.9) * 0.6)
    c = T.mezclar(c, "#a29a49", (1 - suave(h, 616, 655)) * 0.95)          # sombra del pantalón, lisa
    c = T.mezclar(c, "#b3ac58", suave(h, 650, 662) * (h < 700) * 0.5)      # y la que echa la venda
    for sep, py in ((66, 637), (107, 635)):
        c = T.mezclar(c, "#a29a49", 0.55 * np.exp(-((q[:, 0] - u(sep)) / u(9)) ** 2 - ((h - py) / 11) ** 2) * (co[:, 1] < 0))
    # pliegue entre dedos: donde dos están a la misma distancia
    dd = np.sort(np.stack([T.elipsoide(q, _z(x, y, u(rz)), (u(rx), u(rx) * 1.12, u(rz))) for x, y, rx, rz in DEDOS], 1), 1)
    c = T.mezclar(c, "#a29a49", 0.6 * np.exp(-((dd[:, 1] - dd[:, 0]) / 0.007) ** 2) * suave(-dd[:, 0], -0.02, -0.004))
    return T.mezclar(c, "#b3ac58", (1 - suave(co[:, 2], 0.0, 0.05)) * 0.6)


# ------------------------------------------------------------------ vendas y cuero: cada vuelta, su malla
def _base(q, k=0.03):
    return T.union_s(pierna(q), pie(q), k)


def _x(q):
    """De -1 (dentro) a +1 (fuera) y de -1 (delante) a +1 (detrás)."""
    cx = tabla(alt(q), EJE) / S
    return np.clip((q[:, 0] - cx) / u(47), -1.2, 1.2), np.clip((q[:, 1] - 0.005) / u(47), -1.2, 1.2)


# nombre: (altura en el eje, cuánto sube hacia fuera, cuánto baja hacia atrás, media anchura, grosor, semilla), en px
VENDAS = {"venda1": (690, 4, 0, 10.5, 2.4, 1), "venda2": (687, -4, 1, 8, 2.9, 2), "venda3": (669.5, 5.5, 0, 10, 3.3, 3),
          "venda4": (683, 10, 0, 7.5, 3.9, 4), "venda5": (723, 2, 0, 13, 1.8, 6), "venda6": (725, 5, 0, 5, 2.5, 7)}
TIRA = (709.0, 4.3, 0, 11.8, 4.2, 11)
HONDO = 5.0     # px que se mete cada tira por debajo de lo que abraza


def _t(q, v):
    """Posición a lo ancho de la tira: -1 el canto de arriba, +1 el de abajo."""
    X, Y = _x(q)
    return (alt(q) - (v[0] - v[1] * X + v[2] * Y)) / v[3]


def _aro(q, base, v, redondo, bulto):
    """Vuelta cerrada de sección rectangular de cantos redondos. bulto en px hacia fuera."""
    a = np.abs(_t(q, v)) * v[3]
    qa = a - v[3] + redondo
    qb = np.abs(base * S - bulto - (v[4] - HONDO) / 2) - (v[4] + HONDO) / 2 + redondo
    return ((np.hypot(np.maximum(qa, 0), np.maximum(qb, 0)) + np.minimum(np.maximum(qa, qb), 0) - redondo) / S).astype(np.float32)


def _giro(q, k):
    a = np.arctan2(q[:, 1], q[:, 0] - tabla(alt(q), EJE) / S)
    return np.cos(a) * k, np.sin(a) * k


def _pliegues(q, sem):
    """Px por debajo de los pliegues dibujados en cada vuelta: casi todos caen hacia dentro, y uno corto al revés."""
    X, _ = _x(q)
    h = alt(q)
    return {3: (h - (663 - 13 * X), h - (682 + 5 * X)), 1: (h - (694 - 18 * X),), 2: (h - (694 - 18 * X),), 4: (h - (685 - 13 * X),)}.get(sem, ())


def _surco(e, ancho=1.0):
    return np.exp(-(e / ancho) ** 2)


def venda(v):
    def f(p):
        q = T.espejo(p)
        t = _t(q, v)
        base = pierna(q) if v[0] < 705 else _base(q)
        c, s = _giro(q, 1.0)
        blando = T.ruido(np.stack([c, s, t * 0.5 + v[5] * 3], 1).astype(np.float32), 1.0, 1, v[5])
        cruces = sum(0.3 * suave(-e, -1.0, 1.0) * np.exp(np.minimum(e, 0) / 6) - 0.4 * _surco(e, 1.2) for e in _pliegues(q, v[5]))
        return _aro(q, base, v, 1.7, 0.9 * (1 - t * t) + 0.7 * blando + cruces)
    return f


def venda_talon(p):
    """Venda lisa que asoma entre la talonera y las tiras."""
    q = T.espejo(p)
    d = np.maximum(np.maximum(_base(q) - u(2.0), -0.03 + 0.3 * np.maximum(q[:, 0] - u(95), 0) - q[:, 1]), 725 / S - alt(q) / S)
    return np.maximum(d, 0.02 - q[:, 2])


def _cruces(q):
    """Px por debajo de las marcas de la tira de la pantorrilla: delante una diagonal; detrás, dos en ángulo. Y cuánto es detrás."""
    X, _ = _x(q)
    return alt(q) - (699 + 21 * (0.30 - X)), (alt(q) - (701.5 + np.where(X < 0, -30 * X, 18 * X))) * 0.85, suave(q[:, 1], -0.02, 0.03)


def tira(p):
    q = T.espejo(p)
    t = _t(q, TIRA)
    ed, et, w = _cruces(q)
    c, s = _giro(q, 1.2)
    blando = T.ruido(np.stack([c, s, t * 0.6], 1).astype(np.float32), 1.0, 1, 11)
    canto = np.exp(-((np.abs(t) - 0.80) / 0.09) ** 2)
    delante = 0.9 * suave(-ed, -0.7, 0.7) - 0.5 * _surco(ed - 1.0, 0.9)
    detras = 0.45 * suave(-et, -0.9, 0.9) * np.exp(np.minimum(et, 0) / 4) - 0.35 * _surco(et - 1.0)
    return _aro(q, _base(q), TIRA, 2.4, 0.6 * blando - 0.45 * canto + 0.5 * (1 - t * t) + delante * (1 - w) + detras * w)


# borde de arriba de la talonera (y, z): cúpula alta que toca por detrás la tira del tobillo y cae hacia delante
TAPA = ((-0.05, 0.030), (0.0, 0.036), (0.02, 0.053), (0.05, 0.084), (0.075, 0.106), (0.095, 0.119), (0.2, 0.121))
TAPA_X = ((0, 0.121), (16, 0.119), (25, 0.112), (31, 0.101), (36, 0.086), (42, 0.066))     # lo mismo según los px que se aparta del centro


def talonera(p):
    q = T.espejo(p)
    dentro = suave(-_x(q)[0], 0.3, 0.9)      # por dentro no baja: solo deja un huequito de venda
    alto = tabla(q[:, 1], TAPA)
    alto = alto + (np.maximum(alto, 0.086) - alto) * suave(dentro, 0.0, 0.6)
    lados = tabla(np.abs(S * q[:, 0] - 87), TAPA_X)
    lados = np.maximum(lados, 0.086 * suave(dentro, 0.0, 0.6))
    alto = np.minimum(alto, lados)
    tal = np.maximum((q[:, 2] - alto) * 0.6, 0.024 - 0.070 * dentro - q[:, 1])
    on = T.ruido(q, 9.0, 1, 14) * 0.0010 + u(1.8) * np.exp(-((q[:, 2] - 0.064) / 0.032) ** 2) * suave(q[:, 1], 0.0, 0.06)      # abombada
    on = on - u(4.3) * (1 - dentro) * (1 - suave(q[:, 1], 0.030, 0.080))
    on = on - u(3.4) * dentro * (1 - suave(q[:, 1], -0.030, -0.006))      # se afina para meterse bajo la tira
    return np.maximum(T.inter_s(_base(q) - 0.0125 - on, tal, 0.006), 0.001 - q[:, 2])


# ------------------------------------------------------------------ tiras del pie: sección propia barrida sobre el pie
# (sep, altura z, y, alza, media anchura) del centro de la tira, en px menos z e y; se pegan solas a la piel
TIRA_ALTA = (   # sube por dentro desde la suela, cruza el empeine por encima y cae por fuera, por debajo de la otra, hasta la suela
    (57, -0.012, -0.046, -0.6, 10.5), (57, 0.045, -0.047, -0.6, 10.5), (61, 0.090, -0.054, 0.4, 11), (75, 0.122, -0.069, 2.2, 12.5),
    (98, 0.137, -0.077, 2.4, 13), (118, 0.130, -0.055, 2.4, 11), (131, 0.106, -0.012, 2.2, 9.5), (136, 0.062, 0.020, 0.8, 9.5), (131, -0.012, 0.030, 0.0, 9.5))
TIRA_BAJA = (   # asoma por fuera bajo la otra y baja a la suela por encima de la talonera; por dentro va tapada
    (131, -0.012, 0.006, 1.2, 10.5), (138, 0.045, 0.003, 2.8, 11), (138, 0.084, -0.016, 4.8, 10.5), (120, 0.115, -0.056, 2.0, 10),
    (98, 0.124, -0.085, -0.6, 9), (76, 0.110, -0.072, -3.0, 9), (61, 0.080, -0.040, -4.0, 9))
TIRA_TOBILLO = (   # vuelta del tobillo por detrás: nace y muere tapada por la tira alta
    (110, 0.124, -0.066, -4.0, 8), (120, 0.120, -0.052, -2.6, 8), (131, 0.116, -0.012, -0.6, 8.5), (127, 0.122, 0.045, 1.6, 9.5), (112, 0.1315, 0.088, 2.6, 11),
    (88, 0.1345, 0.110, 3.0, 11.8), (64, 0.1315, 0.088, 2.6, 11), (52, 0.123, 0.045, 1.8, 10), (45, 0.114, 0.000, 0.5, 10), (54, 0.114, -0.045, -1.6, 9), (68, 0.122, -0.070, -4.0, 8))


def _horma(p):
    """Lo que abrazan las tiras del pie: salta el hueco entre empeine y espinilla y sigue recto hasta el suelo."""
    q = p.copy()
    q[:, 2] = np.sqrt(np.maximum(q[:, 2], 0.0) ** 2 + 0.024 ** 2)
    return T.union_s_v(pierna(q), pie(q), 0.022 + 0.033 * suave(p[:, 2], 0.07, 0.115) * (1 - 0.65 * suave(q[:, 1], -0.05, 0.0)))


def _normal(f, p, e=0.005):
    g = np.stack([f(p + d) - f(p - d) for d in np.eye(3, dtype=np.float32) * e], 1)
    return g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]


def _pega(f, p, pasos=9):
    p = p.astype(np.float32)
    for _ in range(pasos):
        p = p - _normal(f, p) * np.clip(f(p), -0.02, 0.02)[:, None]
    return p


def tira_pie(nombre, puntos, grosor, redondo=2.3, n=220):
    """Tira de cuero de ancho y grosor constantes (px) que abraza el pie. Devuelve (objeto, t a lo ancho por vértice)."""
    f = _horma
    P = np.array([_z(x, y, z) for x, z, y, *_ in puntos], np.float32)
    semi = 10.0
    alza = np.array([p[3:] for p in puntos], np.float64)
    C, k = T.catmull(P, 24, np.linspace(0, 1, len(P)))
    A = np.stack([np.interp(k, np.linspace(0, 1, len(P)), alza[:, j]) for j in (0, 1)], 1)
    for vuelta in range(3):
        C = _pega(f, np.asarray(C))
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
        x = np.linspace(0, s[-1], n)
        C, A = np.stack([np.interp(x, s, C[:, k]) for k in range(3)], 1), np.stack([np.interp(x, s, A[:, j]) for j in (0, 1)], 1)
        for _ in range(12):
            C[1:-1] = C[1:-1] * 0.5 + (C[:-2] + C[2:]) * 0.25
            A[1:-1] = A[1:-1] * 0.5 + (A[:-2] + A[2:]) * 0.25
    N = _normal(f, C.astype(np.float32), 0.012)
    tg = np.gradient(C, axis=0)
    W = np.cross(N, tg)
    W /= np.linalg.norm(W, axis=1)[:, None]
    # sección: (a lo ancho, alto) en px, dando la vuelta; el fondo queda dentro del pie
    ar = np.radians(np.linspace(0, 90, 7))
    izq = [(-semi + redondo * (1 - math.cos(b)), grosor - redondo * (1 - math.sin(b))) for b in ar]
    cara = [(s, grosor) for s in np.linspace(-semi + redondo, semi - redondo, 19)[1:-1]]
    der = [(-s, h) for s, h in izq[::-1]]
    fondo = [(s, -4.0) for s in np.linspace(semi, -semi, 9)]
    sec = np.array([(-semi, -1.5)] + izq + cara + der + [(semi, -1.5)] + fondo)
    ts = sec[:, 0] / semi
    cor = np.where(sec[:, 1] > grosor - 0.01, 0.6 * (1 - ts ** 2) - 0.45 * np.exp(-((np.abs(ts) - 0.80) / 0.08) ** 2), 0.0)
    m = len(sec)
    pts = np.repeat(C, m, 0) + np.repeat(W, m, 0) * (np.tile(u(sec[:, 0]), n) * np.repeat(A[:, 1], m) / semi)[:, None]
    pts = _pega(f, pts)
    no = _normal(f, pts, 0.010)
    h = np.tile(sec[:, 1] + cor, n) + np.repeat(A[:, 0], m) * np.tile(np.clip((sec[:, 1] + 1.5) / 3.0, 0, 1), n)
    pts = pts + no * u(h)[:, None]
    pts[:, 2] = np.maximum(pts[:, 2], 0.0008)
    ob = T.superficie(nombre, lambda U, V: pts, m, n, cerrada_u=True, tapas=True)
    uv = T.atributo(ob, "uv_sup")
    return ob, ts[np.clip(np.round(uv[:, 0] * m).astype(int), 0, m - 1)]


def suela(p):
    q = T.espejo(p)
    r = q.copy()
    r[:, 2] = np.clip(q[:, 2], 0.045, 0.06)
    d = _talon(r) - 0.0215
    d = T.inter_s(d, np.abs(q[:, 2] - 0.0195) - 0.0195, 0.016)
    return T.inter_s(d, -0.045 - q[:, 1], 0.01)


def _pinta_cuero(t=None, filo=0.85):
    """El cuero de los brazos: dos marrones, canto claro y filo oscuro. t(co) = posición a lo ancho (-1 a 1)."""
    def f(co, no):
        q = T.espejo(co.astype(np.float32))
        c = T.mezclar(T.base_color(co, "#8a431b"), "#a35a2c", np.clip(0.35 + 1.1 * T.ruido(q, 16.0, 3, 41), 0, 0.8))
        if t is not None:
            x = np.abs(t(q) if callable(t) else t)
            c = T.mezclar(c, "#b8683c", 0.55 * np.exp(-((x - 0.84) / 0.06) ** 2))
            c = T.mezclar(c, "#4a2110", filo * suave(x, 0.93, 1.0))
        return T.mezclar(c, "#4a2412", (1 - suave(co[:, 2], 0.0, 0.06)) * 0.35)
    return f


def _pinta_tira(co, no):
    q = T.espejo(co.astype(np.float32))
    ed, et, w = _cruces(q)
    c = _pinta_cuero(lambda x: _t(x, TIRA))(co, no)
    for e, k in ((ed, 1 - w), (et, 0.6 * w)):
        c = T.mezclar(c, "#5a2a12", 0.45 * k * _surco(e - 0.9, 0.9))
        c = T.mezclar(c, "#b8683c", 0.4 * k * _surco(e + 1.2, 0.9))
    return c


def _pinta_venda(v=None):
    def f(co, no):
        q = T.espejo(co.astype(np.float32))
        c = T.base_color(co, "#ebd1bb")
        c = T.mezclar(c, "#d9b294", np.clip(0.25 + 0.9 * T.ruido(q, 14.0, 2, 41), 0, 0.6))
        if v is None:
            return c
        for e in _pliegues(q, v[5]):
            c = T.mezclar(c, "#b98f72", 0.35 * _surco(e, 1.1))
        return T.mezclar(c, "#b98f72", 0.5 * suave(np.abs(_t(q, v)), 0.76, 1.0))
    return f


# ------------------------------------------------------------------ montaje
def construir():
    mat = T.material("piernas", ao_distancia=0.09, grano=60.0, vetas=0.03)

    def pieza(nombre, f, a, b, color, voxel=VOX, suavizar=1):
        ob = T.malla_sdf(nombre, f, a, b, voxel=voxel, suavizar=suavizar)
        T.pintar(ob, color)
        return T.poner(ob, mat)

    pant = pieza("pie_pantalon", pantalon, (-0.42, -0.26, 0.30), (0.42, 0.26, 0.84), _pinta_pantalon, 0.0025)
    telas = [pant]
    for k, (col, esp, _) in PARCHES.items():
        telas.append(pieza("pie_parche_" + k, parche(k), (-0.42, -0.26, 0.38), (0.42, 0.26, 0.66), col, 0.0026))
    telas.append(pieza("pie_parche_lado", parche_lado, (-0.42, -0.12, 0.42), (0.42, 0.12, 0.64), "#9c6c34", 0.0018))
    g = grapas(telas)
    T.pintar(g, "#c5a583")
    T.poner(g, mat)
    mat = T.material("pie_piel", rugosidad=0.62, especular=0.22, vetas=0.0, ao=0.0, pelo_fino=0)      # sin AO: la sombra va pintada, lisa
    pieza("pie_piel", piel, (-0.45, -0.30, -0.02), (0.45, 0.22, 0.62), _pinta_piel)
    pieza("pie_unas", una, (-0.45, -0.30, -0.01), (0.45, -0.05, 0.11), "#d4c981", 0.0013)
    mat = T.material("piernas")
    for n, v in VENDAS.items():
        pieza("pie_" + n, venda(v), (-0.38, -0.20, 0.0), (0.38, 0.22, 0.36), _pinta_venda(v), 0.0019)
    pieza("pie_venda_talon", venda_talon, (-0.40, -0.20, 0.0), (0.40, 0.22, 0.20), _pinta_venda(), 0.0026)
    mat = T.material("pie_cuero", vetas=0.05, grano=40.0, ao=0.6, ao_distancia=0.06, rugosidad=0.5, especular=0.35)
    pieza("pie_tira", tira, (-0.40, -0.22, 0.08), (0.40, 0.24, 0.26), _pinta_tira, 0.0017)
    pieza("pie_talonera", talonera, (-0.42, -0.22, -0.01), (0.42, 0.24, 0.16), _pinta_cuero(), 0.0024)
    pieza("pie_suela", suela, (-0.40, -0.14, -0.02), (0.40, 0.26, 0.08), _pinta_cuero())
    for n, puntos in (("pie_tira_baja", TIRA_BAJA), ("pie_tira_alta", TIRA_ALTA), ("pie_tira_tobillo", TIRA_TOBILLO)):
        ob, t = tira_pie(n + "_izq", puntos, 3.4)
        T.pintar(ob, _pinta_cuero(t, 0.4))
        T.poner(ob, mat)
        T.reflejar(ob, n + "_der")
        print("PIEZA", n, T.revisar(ob))


if __name__ == "__main__":
    T.abrir("guerrero_tapadera")
    T.nueva()
    T.coleccion("piernas")
    construir()
    T.guardar_parte("piernas")
