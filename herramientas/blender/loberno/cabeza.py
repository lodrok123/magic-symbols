# -*- coding: utf-8 -*-
"""Cabeza del loberno: cráneo, hocico, ojos, cejas, mejillas, orejas, melena del cuello y pechera crema.
Ver docs/conceptos/loberno/PLAN_AGENTES.md, ENCARGO_ESCULTORES.md y CORRECCIONES_R1.md.

  powershell -ExecutionPolicy Bypass -File herramientas\\blender\\loberno\\lanzar.ps1 herramientas\\blender\\loberno\\cabeza.py
  ... -Argumentos "1"          calidad final (por defecto borrador, 2)
  ... -Argumentos "1 todas"    además las vistas comunes de cuerpo entero
Salida: output/loberno/partes/cabeza.blend y output/loberno/capturas/cabeza_*.png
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
TODAS = "todas" in ARG
DEPURA = "depura" in ARG                              # cada grupo de mechones de un color plano, para aislar
BORRADOR = T.CALIDAD > 1.5
if BORRADOR:
    T.DETALLE = 0.6


def _rejilla(salida, caja, esc, paso=10, grueso=50):
    """Recorte de la lámina ampliado con rejilla cada 10 px (fina) y 50 px (gruesa), para leer marcas a mano."""
    x0, y0, x1, y1 = caja
    w, h = (x1 - x0) * esc, (y1 - y0) * esc
    im = np.array(T.escalar(T.lamina()[y0:y1, x0:x1], w, h)[:, :, :3], np.float32)
    for px in range(x0 - x0 % paso + paso, x1, paso):
        g = px % grueso == 0
        c = (px - x0) * esc
        im[:, c:c + (2 if g else 1)] = (0.0, 0.9, 1.0) if g else im[:, c:c + 1] * 0.6 + np.array((0, 0.4, 0.5), np.float32) * 0.4
    for py in range(y0 - y0 % paso + paso, y1, paso):
        g = py % grueso == 0
        c = (py - y0) * esc
        im[c:c + (2 if g else 1), :] = (1.0, 0.2, 1.0) if g else im[c:c + 1, :] * 0.6 + np.array((0.5, 0.1, 0.5), np.float32) * 0.4
    T.guardar(T._ruta(salida), im)


if "rejilla" in ARG:
    _rejilla("ref_ojo_izq", (126, 786, 176, 830), 36, 2, 10)
    _rejilla("ref_ojo_der", (212, 786, 262, 830), 36, 2, 10)
    _rejilla("ref_ojos_frente", (60, 720, 310, 920), 8)
    _rejilla("ref_cabeza_frente", (15, 614, 355, 985), 4)
    _rejilla("ref_cabeza_lado", (980, 0, 1100, 130), 14)
    _rejilla("ref_ojo_lado", (1000, 50, 1060, 100), 30)
    sys.exit(0)


def unit(v):
    v = np.asarray(v, np.float64)
    return v / max(np.linalg.norm(v), 1e-12)


def f32(v):
    return np.asarray(v, np.float32)


def _n3(v):
    return np.sqrt(np.einsum("ij,ij->i", v, v))


# ------------------------------------------------------------------ medidas de la cara (lado +X; el otro, espejo)
OJO = np.array((0.128, -2.405, 2.326))               # R23: atrás y arriba, medido en las dos láminas
OJO_R22 = np.array((0.145, -2.50, 2.325))
MIRA = unit((0.54, -0.84, -0.02))                     # hacia dónde mira la cuenca
_l = unit(np.cross((0, 0, 1), MIRA))                  # hacia fuera
_v = np.cross(MIRA, _l)
_v = _v if _v[2] > 0 else -_v                         # hacia arriba
CAIDA = 0.55                                          # inclinación del ojo: lagrimal bajo, rabillo alto (30°)
PW = unit(_l + CAIDA * _v)                            # a lo largo del párpado, hacia fuera
PN = unit(_v - CAIDA * _l)                            # perpendicular al párpado, hacia arriba
R_OJO = 0.096                                         # radio de la cuenca
AB_A, AB_HU, AB_HD = 0.080, 0.032, 0.047             # abertura en almendra: semiancho, flecha de arriba y de abajo
GLOBO_R = 0.240
GLOBO_C = OJO - MIRA * 0.041                          # globo grande y hundido: se ve plano, no como una bola
PUPILA = GLOBO_C + unit(OJO + PN * 0.008 - PW * 0.004 + MIRA * 0.03 - GLOBO_C) * GLOBO_R   # pegada al párpado
TRUFA = np.array((0.0, -2.894, 2.072))
TRUFA_R = (0.086, 0.052, 0.046)

OR_B = np.array((0.333, -2.05, 2.48))                 # base de la oreja (hundida en el cráneo)
OR_P = np.array((0.472, -2.236, 3.19))                 # punta
OR_F = unit((0.55, -0.83, 0.10))                      # hacia dónde abre el pabellón: delante y afuera
OR_EJE = unit(OR_P - OR_B)
OR_F = unit(OR_F - OR_EJE * float(OR_F @ OR_EJE))        # perpendicular al eje
OR_LAT = unit(np.cross(OR_EJE, OR_F))
OR_LAT = OR_LAT if OR_LAT[0] > 0 else -OR_LAT         # hacia fuera
OR_LARGO = float(np.linalg.norm(OR_P - OR_B))
OR_W0, OR_FONDO, OR_PARED = 0.335, 0.62, 0.016      # semiancho en la base, fondo/ancho de la concha, pared

# cuello bajo la melena: (y, z del centro, semiancho, semialto)
ANILLOS = [(-1.98, 2.34, 0.45, 0.40), (-1.74, 2.34, 0.48, 0.46), (-1.48, 2.28, 0.46, 0.50), (-1.34, 2.23, 0.45, 0.48)]
CORTE_NUCA = ((-2.10, -1.98, -1.74, -1.48, -1.20), (2.72, 2.68, 2.58, 2.48, 2.38))      # (y, z máxima de la piel)
BABERO_A, BABERO_B = np.array((0.0, -2.18, 1.99)), np.array((0.0, -1.45, 1.68))

# cejas y franja ocre, dibujadas de frente: (|x|, z, semigrosor)
CEJA = np.array([(0.066, 2.300, 0.018), (0.112, 2.342, 0.030), (0.170, 2.376, 0.033), (0.240, 2.398, 0.032),
                 (0.315, 2.412, 0.030), (0.385, 2.422, 0.027), (0.455, 2.430, 0.022), (0.530, 2.438, 0.014)])
OCRE = np.array([(0.075, 2.362, 0.012), (0.125, 2.408, 0.026), (0.195, 2.442, 0.031), (0.255, 2.444, 0.021), (0.300, 2.442, 0.006)])
CREMA = "crema"


NARINA_A, NARINA_B = np.array((0.024, -2.940, 2.060)), np.array((0.050, -2.920, 2.047))     # coma: de dentro a fuera-atrás


def d_trufa(q):
    """Trufa ancha en corazón: dos lóbulos arriba y cuña redonda abajo. q ya reflejado (x >= 0)."""
    lob = T.elipsoide(q, TRUFA + np.array((0.034, 0.0, 0.016)), (0.052, TRUFA_R[1], 0.036))
    centro = T.elipsoide(q, TRUFA + np.array((0, -0.004, 0.008)), (0.050, TRUFA_R[1], 0.034))
    abajo = T.elipsoide(q, TRUFA - np.array((0, 0.004, 0.024)), (0.046, 0.050, 0.036))
    return T.union_s(T.union_s(lob, centro, 0.016), abajo, 0.016)


def d_narina(q):
    return T.capsula(q, NARINA_A, NARINA_B, 0.010, 0.006)


def z_boca(y):
    """Altura de la línea de la boca según Y: baja apenas a media boca y sube en curva a la comisura."""
    return np.interp(y, [-2.95, -2.80, -2.71, -2.60, -2.52, -2.47],
                     [2.004, 2.000, 2.000, 2.035, 2.066, 2.086])


def z_boca_xy(x, y):
    """Igual, con la «w» del labio de arriba vista de frente: sube en el filtrum y baja en cada belfo."""
    ax = np.abs(x)
    w = 0.003 * np.exp(-(ax / 0.014) ** 2) - 0.003 * np.exp(-((ax - 0.034) / 0.024) ** 2) + 0.003 * T.suave(ax, 0.050, 0.110)
    return z_boca(y) + w * T.suave(y, -2.82, -2.89)


def ojo_abc(q):
    r = q - f32(OJO)
    return r @ f32(PW), r @ f32(PN), r @ f32(MIRA)


AB_A0 = 0.22 * AB_A                                   # el fondo del párpado de abajo cae hacia el rabillo


def _ab(a, b):
    up = AB_HU * np.clip(1.0 - (a / AB_A) ** 2, 0.0, 1.0)
    ui = np.clip((AB_A0 - a) / (AB_A + AB_A0), 0.0, 1.0)          # hacia el lagrimal: en punta
    ue = np.clip((a - AB_A0) / (AB_A - AB_A0), 0.0, 1.0)          # hacia el rabillo: romo
    lo = AB_HD * np.where(a < AB_A0, (1.0 - ui * ui) ** 1.25, (1.0 - ue * ue) ** 0.42)
    return np.maximum(np.maximum(b - up, -b - lo), np.abs(a) - AB_A)


def abertura(a, b):
    """Contorno del ojo calcado de la lámina: párpado de arriba casi recto, el de abajo hondo y caído hacia el
    rabillo (romo); lagrimal en punta. Distancia aproximada (valor / gradiente)."""
    e = 0.0015
    f = _ab(a, b)
    ga = (_ab(a + e, b) - _ab(a - e, b)) / (2 * e)
    gb = (_ab(a, b + e) - _ab(a, b - e)) / (2 * e)
    return f / np.clip(np.sqrt(ga * ga + gb * gb), 0.7, 3.0)


HOC_Y, HOC_S = -2.62, 1.0                              # por delante de HOC_Y el hocico se alarga HOC_S veces


def enc(p):
    """Deshace el alargamiento del hocico: lleva un punto del modelo a las medidas con que está dibujada la cara."""
    p = np.array(p, np.float32, copy=True)
    y = p[:, 1]
    p[:, 1] = np.where(y < HOC_Y, HOC_Y + (y - HOC_Y) / HOC_S, y)
    return p


# ------------------------------------------------------------------ SDF
def d_cara(p, pliegue=True):
    p = enc(p)
    q = T.espejo(p)
    d = T.elipsoide(q, (0, -2.20, 2.31), (0.455, 0.37, 0.31))
    d = T.union_s(d, T.capsula(q, (0, -2.48, 2.19), (0, -2.845, 2.045), 0.170, 0.054), 0.10)     # hocico
    d = T.union_s(d, T.elipsoide(q, (0, -2.76, 2.044), (0.060, 0.14, 0.052)), 0.05)               # belfos: cuerpo de frente
    # caña: dos cordones paralelos; queda un puente plano por arriba con los cantos marcados
    d = T.union_s(d, T.capsula(q, (0.058, -2.60, 2.262), (0.046, -2.845, 2.095), 0.062, 0.040), 0.030)
    d = T.union_s(d, T.capsula(q, (0.0, -2.60, 2.262), (0.0, -2.845, 2.095), 0.062, 0.040), 0.030)
    # frente: rampa recta a 45° del stop a la base de las orejas (R24, medida en la lámina de lado); visera
    d = T.union_s(d, T.capsula(q, (0.052, -2.598, 2.368), (0.075, -2.40, 2.566), 0.052, 0.054), 0.04)
    d = T.union_s(d, T.capsula(q, (0.0, -2.598, 2.362), (0.0, -2.40, 2.56), 0.060, 0.060), 0.035)
    d = T.union_s(d, T.elipsoide(q, (0.030, -2.840, 2.034), (0.034, 0.070, 0.030)), 0.030)       # belfo redondo bajo la trufa
    d = T.union_s(d, T.elipsoide(q, (0.050, -2.760, 2.056), (0.034, 0.100, 0.040)), 0.045)       # almohadilla de los bigotes
    d = T.union_s(d, T.esfera(q, (0, -2.818, 1.984), 0.027), 0.035)                             # mentón pequeño y redondo
    d = T.union_s(d, T.capsula(q, (0, -2.40, 2.075), (0, -2.800, 1.984), 0.085, 0.032), 0.06)       # mandíbula
    d = T.union_s(d, T.elipsoide(q, (0.29, -2.26, 2.21), (0.21, 0.21, 0.165)), 0.10)              # carrillo
    d = T.union_s(d, T.esfera(q, OJO, R_OJO + 0.014), 0.035)                                     # párpados
    a, b, c = ojo_abc(q)
    # arco de la ceja: bulto alargado sobre el párpado, que lo deja en sombra (ceño)
    k0 = np.sqrt(((a - 0.03) / 0.19) ** 2 + ((b - 0.108) / 0.034) ** 2 + (c / 0.040) ** 2)
    d = T.union_s(d, (k0 - 1.0) * 0.036, 0.05)
    # abertura del ojo: almendra con el borde de arriba recto e inclinado
    corte = np.maximum(abertura(a, b), np.maximum(-(c + 0.025), c - 0.16))
    d = T.resta_s(d, corte, 0.010)
    d = T.resta_s(d, T.capsula(q, (0, -2.62, 2.44), (0, -2.50, 2.56), 0.008, 0.005), 0.018)   # pliegue del entrecejo
    # trufa ancha, con narinas en coma y filtrum hasta el labio
    d = T.union_s(d, d_trufa(q), 0.012)
    d = T.resta_s(d, d_narina(q), 0.006)
    d = T.resta_s(d, T.capsula(q, (0, -2.945, 2.050), (0, -2.930, 2.008), 0.004, 0.005), 0.005)   # filtrum
    if not pliegue:                                # sin el pliegue de la boca: para medir el grosor del labio
        return d
    # boca: pliegue cerrado, sin rendija (la línea la da el color); comisura hundida
    zb = z_boca_xy(p[:, 0], p[:, 1]).astype(np.float32)
    piel = -(d + 0.008)
    boca = np.maximum(np.maximum(np.abs(p[:, 2] - zb) - 0.0015, piel), p[:, 1] + 2.475)
    # de lado el pliegue empieza a un tercio del hocico; delante solo queda el tramo corto bajo la trufa
    boca = boca + 0.03 * (1.0 - np.maximum(T.suave(p[:, 1], -2.78, -2.70), T.suave(np.abs(p[:, 0]), 0.075, 0.050)))
    d = T.resta_s(d, boca, 0.008)
    d = T.resta_s(d, T.esfera(q, (0.180, -2.490, 2.080), 0.010), 0.012)                          # comisura
    return T.resta_s(d, boca, 0.008)


def or_w(h):
    """Semiancho de la oreja a la altura h (0 base, 1 punta): triángulo de lados apenas convexos."""
    base = 0.30 + 0.70 * np.clip((h + 0.02) / 0.42, 0.0, 1.0) ** 0.8        # esquinas de la base recogidas
    return OR_W0 * np.clip(1.0 - h, 0.0, 1.2) ** 0.85 * base


def _oreja_huv(q):
    r = q - f32(OR_B)
    return (r @ f32(OR_EJE)) / OR_LARGO, r @ f32(OR_LAT), r @ f32(OR_F)


def _oreja_fuera(q):
    """Cono ancho de sección elíptica (la concha maciza), con la base hundida en el cráneo."""
    h, u, v = _oreja_huv(q)
    a = np.maximum(or_w(h), 0.004)
    b = a * OR_FONDO
    d = (np.sqrt((u / a) ** 2 + (v / b) ** 2) - 1.0) * b
    return np.maximum(d, np.maximum((h - 1.0) * OR_LARGO, (-0.10 - h) * OR_LARGO)).astype(np.float32)


def _oreja_hueco(q):
    """Cono interior algo menor y adelantado: deja una pared fina detrás y a los lados y abre la cavidad delante."""
    h, u, v = _oreja_huv(q)
    w = or_w(h)
    a = np.maximum(w - OR_PARED, 0.002)
    b = np.maximum(w * OR_FONDO + 0.010, 0.004)
    d = (np.sqrt((u / a) ** 2 + ((v - 0.032) / b) ** 2) - 1.0) * np.minimum(a, b)
    return np.maximum(d, np.maximum((h - 0.90) * OR_LARGO, (-0.06 - h) * OR_LARGO)).astype(np.float32)


def d_orejas(p):
    q = T.espejo(p)
    d = T.resta_s(_oreja_fuera(q), _oreja_hueco(q), 0.006)
    h, u, v = _oreja_huv(q)                      # se rebana el frente del cono: queda una concha abierta, sin labio delante
    return np.maximum(d, (v - 0.012 - 0.12 * or_w(h)) * 0.8).astype(np.float32)


def oreja_hu(q):
    """(h a lo largo del eje 0-1, u a lo ancho: -1 borde de dentro, +1 borde de fuera)."""
    h, u, _ = _oreja_huv(q)
    h = np.clip(h, 0, 1)
    return h, u / np.maximum(or_w(h), 0.02)


def d_cuello(p):
    d = None
    for y, zc, rx, rz in ANILLOS:
        e = T.elipsoide(p, (0, y, zc), (rx, 0.30, rz))
        d = e if d is None else T.union_s(d, e, 0.18)
    # R29: la nuca no puede asomar entre las orejas con la cámara de la lámina: se rebaja en llano, dejando sitio al pelo
    d = T.inter_s(d, p[:, 2] - np.interp(p[:, 1], CORTE_NUCA[0], CORTE_NUCA[1]).astype(np.float32), 0.06)
    return T.union_s(d, T.capsula(p, BABERO_A, BABERO_B, 0.20, 0.33), 0.12)


def d_todo(p, pliegue=True):
    d = T.union_s(d_cara(p, pliegue), d_cuello(p), 0.08)
    return T.union_s(d, d_orejas(p), 0.03)


def _ajusta_globo():
    """Centro del globo (radio fijo) que queda justo detrás del borde de la abertura en todo el contorno: así la
    pared de la cuenca es un delineado y no un hueco."""
    S = []
    for t in np.linspace(0, 2 * math.pi, 49)[:-1]:
        lo, hi = 0.0, 0.16
        for _ in range(24):
            m = 0.5 * (lo + hi)
            if float(_ab(np.array([m * math.cos(t)]), np.array([m * math.sin(t)]))[0]) < 0:
                lo = m
            else:
                hi = m
        r = lo + 0.012
        cs = np.arange(0.16, -0.05, -0.002)
        P = OJO[None, :] + PW[None, :] * (r * math.cos(t)) + PN[None, :] * (r * math.sin(t)) + MIRA[None, :] * cs[:, None]
        dd = d_cara(P.astype(np.float32))
        k = np.nonzero(dd < 0)[0]
        if len(k):
            S.append(P[k[0]])
    S = np.array(S)
    C = OJO - MIRA * 0.20
    for _ in range(30):
        v = S - C
        n = np.linalg.norm(v, axis=1)
        J = -v / n[:, None]
        C = C - np.linalg.lstsq(J, n - (GLOBO_R + 0.008), rcond=None)[0]
    falta = 0.004 - float((np.linalg.norm(S - C, axis=1) - GLOBO_R).min())
    if falta > 0:
        C = C - MIRA * falta
    print("GLOBO centro %s (antes %s), holgura al borde %.3f a %.3f" % (
        np.round(C, 3), np.round(OJO - MIRA * 0.041, 3), float((np.linalg.norm(S - C, axis=1) - GLOBO_R).min()),
        float((np.linalg.norm(S - C, axis=1) - GLOBO_R).max())), flush=True)
    return C


GLOBO_C = _ajusta_globo()
PUPILA_XZ = (0.193, 2.336)                            # donde la marca la lámina de frente (R23); la Y la pone el globo
PUPILA = np.array((PUPILA_XZ[0], GLOBO_C[1] - math.sqrt(GLOBO_R ** 2 - (PUPILA_XZ[0] - GLOBO_C[0]) ** 2 - (PUPILA_XZ[1] - GLOBO_C[2]) ** 2), PUPILA_XZ[1]))


# ------------------------------------------------------------------ mandíbula separable y boca por dentro
MAND_EJE = np.array((0.0, -2.44, 2.09))               # eje transversal (X) de la articulación, tras la comisura
MAND_Y0, MAND_Y1 = -2.47, -2.30                       # peso «mandibula»: 1 por delante de Y0, 0 por detrás de Y1
MAND_FIN = -2.25                                      # hasta aquí llega el corte de la cabeza
LABIO_G, ENCIA, SUELO_B = 0.016, 0.010, 0.022
SOLAPE = 0.0015                                       # las dos piezas se montan esto en la junta: el alisado no la abre         # grosor del labio, resalte de la encía, hondura del suelo


def zs_boca(x, y):
    """Superficie por la que cierran los labios; tras la comisura sigue hacia atrás bajando un poco."""
    return z_boca_xy(x, y) - 0.3 * np.clip(y + 2.475, 0, 1)


def peso_mandibula(co):
    return T.suave(co[:, 1], MAND_Y1, MAND_Y0).astype(np.float32)


def d_cavidad(p, d=None):
    """Hueco de la boca (negativo dentro): bóveda del paladar arriba y suelo abajo, con la encía en resalte."""
    d = d_todo(p, False)
    y = p[:, 1]
    dz = p[:, 2] - zs_boca(p[:, 0], y).astype(np.float32)
    ins = LABIO_G + ENCIA * T.suave(np.abs(dz), 0.004, 0.010)
    hu = np.interp(y, [-2.93, -2.86, -2.72, -2.54], [0.012, 0.030, 0.055, 0.055]).astype(np.float32)
    return np.maximum.reduce([d + ins, dz - hu, -dz - SUELO_B, y + 2.54, -(y + 2.96)])


def d_cabeza(p):
    """La cabeza sin la mandíbula inferior y con la bóveda de la boca vaciada."""
    d = d_todo(p)
    y = p[:, 1]
    dz = p[:, 2] - zs_boca(p[:, 0], y).astype(np.float32)
    quita = np.maximum(dz + SOLAPE, y - MAND_FIN + SOLAPE)
    return np.maximum.reduce([d, -quita, -d_cavidad(p, d)])


def d_mandibula(p):
    """Mandíbula inferior: cierra contra el labio de arriba por zs_boca; por detrás entra bajo la piel de la cabeza."""
    d = d_todo(p)
    y = p[:, 1]
    dz = p[:, 2] - zs_boca(p[:, 0], y).astype(np.float32)
    return np.maximum.reduce([d, dz - SOLAPE, y - MAND_FIN - SOLAPE, -d_cavidad(p, d)])


def _medidas_boca():
    """Frente de la cavidad (y) y semiancho donde van los dientes, medidos en la propia forma."""
    ys = np.linspace(-2.97, -2.80, 341).astype(np.float32)
    p = np.stack([np.zeros_like(ys), ys, zs_boca(np.zeros_like(ys), ys).astype(np.float32)], axis=1)
    dentro = d_todo(p, False) + LABIO_G + 0.011 < 0
    yf = float(ys[np.argmax(dentro)])
    xs = np.linspace(0.0, 0.25, 251).astype(np.float32)

    def semi(y):
        q = np.stack([xs, np.full_like(xs, y), zs_boca(xs, np.full_like(xs, y)).astype(np.float32)], axis=1)
        m = d_todo(q, False) + LABIO_G + 0.011 < 0
        return float(xs[m].max()) if m.any() else 0.0
    return yf, semi


_DIENTES = None


def dientes():
    """(arriba, abajo): listas de (base, punta, radio) con x >= 0 (se reflejan)."""
    global _DIENTES
    if _DIENTES is not None:
        return _DIENTES
    yf, semi = _medidas_boca()
    arr, aba = [], []

    def pon(lista, x, y, largo, r, arriba, dy=0.0):
        z = float(zs_boca(np.array([x]), np.array([y]))[0])
        s = 1.0 if arriba else -1.0
        lista.append(((x, y, z + s * 0.012), (x, y + dy, z - s * largo), r))
    for x, dy in ((0.008, 0.0), (0.023, 0.004)):                       # incisivos
        pon(arr, x, yf + 0.009 + dy, 0.009, 0.0065, True)
        pon(aba, x * 0.85, yf + 0.021 + dy, 0.008, 0.0055, False)
    ya, yb = yf + 0.050, yf + 0.030                                   # colmillos: el de abajo, por delante
    pon(arr, semi(ya), ya, 0.027, 0.0105, True, -0.004)
    pon(aba, max(semi(yb) - 0.004, 0.02), yb, 0.026, 0.0095, False, 0.004)
    for i, l in enumerate((0.010, 0.013, 0.013, 0.011)):              # premolares en sierra, alternados
        y1, y2 = yf + 0.090 + 0.032 * i, yf + 0.074 + 0.032 * i
        pon(arr, semi(y1), y1, l, 0.0080, True)
        pon(aba, semi(y2) - 0.003, y2, l - 0.001, 0.0075, False)
    _DIENTES = (arr, aba, yf)
    print("DIENTES frente y %.3f, colmillo arriba %s abajo %s" % (yf, np.round(arr[2][1], 3), np.round(aba[2][1], 3)), flush=True)
    return _DIENTES


def _d_conos(p, lista):
    q = T.espejo(p)
    d = np.full(len(p), 1e3, np.float32)
    for a, b, r in lista:
        d = np.minimum(d, T.capsula(q, a, b, r, 0.0012))
    return d


def d_dientes_arriba(p):
    return _d_conos(p, dientes()[0])


def d_dientes_abajo(p):
    return _d_conos(p, dientes()[1])


def d_lengua(p):
    yf = dientes()[2]
    dz = p[:, 2] - zs_boca(p[:, 0], p[:, 1]).astype(np.float32)
    q = np.stack([np.abs(p[:, 0]), p[:, 1], (dz + 0.005) * 2.4], axis=1).astype(np.float32)
    d = T.capsula(q, (0, yf + 0.035, 0), (0, -2.58, 0), 0.016, 0.030) / 2.4
    return np.maximum(d, -(T.capsula(q, (0, yf + 0.05, 0.034), (0, -2.58, 0.046), 0.005, 0.007) / 2.4))   # surco


def color_dentro(co):
    """Interior de la boca: labio pardo-negro en el borde, encía granate y fondo casi negro."""
    y = co[:, 1]
    c = T.mezclar(T.base_color(co, "#70282f"), "#16060a", T.suave(y, -2.82, -2.58))
    return T.mezclar(c, "#241410", T.suave(d_todo(co), -0.020, -0.008))


def color_boca(co, no):
    dl = d_lengua(co)
    y = co[:, 1]
    lengua = T.mezclar(T.base_color(co, "#b9484f"), "#7a2530", T.suave(y, -2.74, -2.58))
    dz = np.abs(co[:, 2] - zs_boca(co[:, 0], y).astype(np.float32))
    diente = T.mezclar(T.base_color(co, "#efe5c9"), "#c9b089", T.suave(dz, 0.010, 0.002) * 0.6)
    dd = np.minimum(d_dientes_arriba(co), d_dientes_abajo(co))
    return np.where((dl < dd)[:, None], lengua, diente)


def atr_float(ob, nombre, v):
    a = ob.data.attributes.get(nombre)
    if a is None:
        a = ob.data.attributes.new(nombre, "FLOAT", "POINT")
    a.data.foreach_set("value", np.asarray(v, np.float32))


def abrir_boca(objetos, grados, reposo=None):
    """Gira (grados × peso «mandibula») alrededor del eje X por MAND_EJE. Devuelve las posiciones de reposo."""
    reposo = reposo or {}
    for ob in objetos:
        me = ob.data
        w = T._atr_float(ob, "mandibula")
        if w is None:
            continue
        if ob.name not in reposo:
            c0 = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", c0)
            reposo[ob.name] = c0.reshape(-1, 3).copy()
        c = reposo[ob.name].copy()
        a = np.radians(grados) * w
        ry, rz = c[:, 1] - MAND_EJE[1], c[:, 2] - MAND_EJE[2]
        c[:, 1] = MAND_EJE[1] + ry * np.cos(a) - rz * np.sin(a)
        c[:, 2] = MAND_EJE[2] + ry * np.sin(a) + rz * np.cos(a)
        me.vertices.foreach_set("co", c.astype(np.float32).ravel())
        me.update()
    return reposo


def d_ojos(p):
    q = T.espejo(p)
    a, b, c = ojo_abc(q)
    r = q - f32(OJO)
    lat = _n3(r - c[:, None] * f32(MIRA)[None, :])
    hueco = np.maximum(abertura(a, b) - 0.014, np.maximum(lat - 0.130, -(c + 0.060)))
    return np.maximum(T.esfera(q, GLOBO_C, GLOBO_R), hueco)


# ------------------------------------------------------------------ zonas y flujo del pelo
def z_centro_cuello(y):
    return np.interp(y, [a[0] for a in ANILLOS], [a[1] for a in ANILLOS])


def peso_crema(co):
    """0 rojo … 1 crema. Lados del hocico (queda la lista roja de la caña) y, desde el lagrimal, en diagonal por
    debajo del ojo hacia la mejilla; barbilla y pechera."""
    ax, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]
    pel = T.ruido(co * np.array((1.0, 0.35, 1.0), np.float32), 70.0, 2, 21) * T.suave(y, -2.40, -2.50)   # pelillos del borde
    ax, z = ax + 0.007 * pel, z + 0.008 * pel
    semi = np.interp(y, [-2.92, -2.62, -2.46], [0.110, 0.106, 0.118]).astype(np.float32)
    m_h = np.maximum(T.suave(ax, semi - 0.010, semi + 0.010), T.suave(y, -2.50, -2.42))
    zc = 2.284 + 0.075 * T.suave(ax, 0.17, 0.26) - 0.10 * np.clip(ax - 0.10, 0, 1) - 0.62 * np.clip(y + 2.32, 0, 2)
    zc = np.minimum(zc, np.interp(y, [-2.96, -2.86, -2.74, -2.60], [2.030, 2.062, 2.160, 2.290]))   # el rojo llega a la trufa y la rodea
    m_c = T.suave(z, zc + 0.030, zc - 0.025)
    bajo = T.suave(z, 2.11, 2.06) * T.suave(y, -1.98, -2.06)     # también la garganta, hasta el cuello
    bajo = bajo * np.maximum(T.suave(ax, 0.33, 0.25), T.suave(y, -2.24, -2.34))     # R26: en el cuello, solo la franja central
    zl = np.interp(y, [-2.96, -2.55], [2.042, 2.268])
    lado_h = T.suave(z, zl + 0.012, zl - 0.012) * T.suave(y, -2.50, -2.58)
    zt = np.interp(y, [-2.96, -2.78], [2.02, 2.12])
    labio = T.suave(z, zt + 0.04, zt) * T.suave(y, -2.38, -2.44)      # el labio de arriba y la comisura, siempre crema
    return np.maximum(np.maximum(np.maximum(m_h * m_c, lado_h), labio), bajo).astype(np.float32)


def en_oreja(co, margen=0.03):
    q = T.espejo(co)
    h, _ = oreja_hu(q)
    return (_oreja_fuera(q) < margen) & (h > 0.13)


def junto_oreja(co):
    """Demasiado cerca de la oreja para sembrar mechones largos: treparían por el pabellón."""
    return _oreja_fuera(T.espejo(co)) < 0.02


def flujo_piel(P):
    """Hacia dónde va el pelo corto: en la cara, desde la trufa hacia atrás, subiendo por la frente y abriéndose
    por las mejillas; en las orejas, hacia la punta; en el cuello, hacia atrás y abajo."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    sx = np.sign(x) * np.clip(np.abs(x) / 0.18, 0, 1)
    arriba = T.suave(z, 2.27, 2.44)
    f = np.stack([sx * (1.0 - 0.45 * arriba), np.full(len(P), 0.9), 0.95 * arriba - 0.55 * (1 - arriba)], axis=1)
    cu = T.suave(y, -2.10, -1.90)[:, None]
    f = f * (1 - cu) + np.stack([0.15 * sx, np.ones(len(P)), np.full(len(P), -0.6)], axis=1) * cu
    o = en_oreja(P)
    if o.any():
        f[o] = np.stack([np.sign(x[o]) * OR_EJE[0], np.full(o.sum(), OR_EJE[1]), np.full(o.sum(), OR_EJE[2])], axis=1)
    return f


def flujo_melena(P):
    """Guadañas hacia atrás; en los costados barren además hacia abajo."""
    rel = (P[:, 2] - z_centro_cuello(P[:, 1])) / 0.45
    arriba = T.suave(rel, -0.1, 0.9)
    return np.stack([(0.10 + 0.25 * (1 - arriba)) * np.sign(P[:, 0]), np.ones(len(P)),
                     0.30 * arriba - 0.70 * (1 - arriba)], axis=1)


def flujo_pechera(P):
    return np.stack([0.15 * P[:, 0], np.full(len(P), 0.60), -np.ones(len(P))], axis=1)     # R26: cae casi vertical


def dist_franja(co, linea):
    """Distancia (con signo, <0 dentro) a una franja dibujada de frente en (|x|, z) con semigrosor variable."""
    p = np.stack([np.abs(co[:, 0]), co[:, 2]], axis=1).astype(np.float64)
    d = np.full(len(co), 1e9)
    for i in range(len(linea) - 1):
        a, b = linea[i, :2], linea[i + 1, :2]
        ab = b - a
        h = np.clip(((p - a) @ ab) / float(ab @ ab), 0, 1)
        g = linea[i, 2] + (linea[i + 1, 2] - linea[i, 2]) * h
        d = np.minimum(d, np.linalg.norm(p - a - ab[None, :] * h[:, None], axis=1) - g)
    return d.astype(np.float32)


def dist_seg2(a, b, p0, p1, g0, g1):
    """Distancia (<0 dentro) a un trazo en el plano (a, b) del ojo, de semigrosor g0 → g1."""
    ax, ay = p1[0] - p0[0], p1[1] - p0[1]
    h = np.clip(((a - p0[0]) * ax + (b - p0[1]) * ay) / (ax * ax + ay * ay), 0, 1)
    return np.sqrt((a - p0[0] - ax * h) ** 2 + (b - p0[1] - ay * h) ** 2) - (g0 + (g1 - g0) * h)


_li = OJO - PW * (AB_A + 0.004) - PN * 0.004 + MIRA * 0.085          # lagrimal: de la punta de dentro del ojo a media caña
BANDA_COLA = np.array([(0.222, 2.336, 0.011), (0.285, 2.352, 0.014), (0.355, 2.362, 0.012), (0.425, 2.368, 0.007)])
LAGRIMAL = np.array([(0.108, 2.286, 0.0055), (0.104, 2.262, 0.004), (0.100, 2.232, 0.003), (0.095, 2.200, 0.002), (0.090, 2.165, 0.000)])


def de_frente(co, no):
    """Peso de la cara que se ve de frente (para lo que está dibujado en esa vista)."""
    return T.suave(-no[:, 1], -0.1, 0.15) * T.suave(co[:, 1], -2.08, -2.20)


# ------------------------------------------------------------------ color
def color_cara(co, no, raiz=None):
    """Color de la piel de la cabeza. raiz: posiciones peinadas (dónde nace el pelo de cada punto)."""
    co = enc(co)
    q0 = co if raiz is None else enc(raiz)
    q = T.espejo(co)
    y, z = co[:, 1], co[:, 2]
    c = T.base_color(co, "rojo_cara") * (1.0 + 0.05 * T.ruido(co, 5.0, 2, 4))[:, None]
    c = T.mezclar(c, "mancha", 0.30 * T.suave(np.abs(co[:, 0]), 0.022, 0.004) * T.suave(z, 2.42, 2.50) * T.suave(z, 2.66, 2.58))   # pliegue
    # ceño: sombra parda en el entrecejo y lista más viva por la caña
    c = T.mezclar(c, "mancha", 0.22 * T.suave(np.abs(co[:, 0]), 0.10, 0.02) * T.suave(z, 2.30, 2.40) * T.suave(z, 2.60, 2.46))
    c = T.mezclar(c, CREMA_CARA, peso_crema(q0))
    a, b, cc = ojo_abc(q)
    cerca = T.suave(cc, -0.07, -0.03) * T.suave(np.sqrt(a * a + b * b), 0.36, 0.28)
    fr = de_frente(co, no)
    qf = T.espejo(q0)
    # franja ocre clara sobre la ceja y ceja pardo-negra de la sien al entrecejo
    c = T.mezclar(c, OCRE_C, T.suave(dist_franja(qf, OCRE), 0.022, -0.012) * fr * 0.85)
    c = T.mezclar(c, "ceja", T.suave(dist_franja(q, CEJA) + 0.0012 * T.ruido(co, 40.0, 2, 11), 0.004, -0.003) * T.suave(-no[:, 1], -0.75, -0.35) * T.suave(co[:, 1], -2.02, -2.14)
                  * (1.0 - 0.9 * T.suave(np.abs(co[:, 0]), 0.135, 0.100) * T.suave(co[:, 2], 2.36, 2.33)))
    # raya parda bajo el ojo, del lagrimal a la mejilla
    raya = np.maximum(np.abs(b + 0.078 + 0.16 * a) - 0.004, np.maximum(-0.10 - a, a - 0.24))
    c = T.mezclar(c, "mancha", T.suave(raya, 0.030, -0.004) * T.suave(a, 0.06, -0.06) * cerca * 0.0)
    # cerco fino del ojo (más grueso en el párpado de arriba) y raya del lagrimal hacia el hocico
    ab = abertura(a, b)
    # banda parda oscura bajo el ojo, paralela al párpado de abajo, que sigue desde el rabillo hacia fuera y arriba
    bajo_ojo = T.suave(np.abs(ab - 0.034), 0.016, 0.006) * T.suave(b, 0.0, -0.02) * T.suave(a, -0.085, -0.045) * T.suave(a, 0.13, 0.07)
    bajo_ojo = np.maximum(bajo_ojo, T.suave(np.abs(ab - 0.036), 0.018, 0.008) * T.suave(b, 0.004, -0.016) * T.suave(a, -0.07, -0.03) * T.suave(a, 0.17, 0.10))
    cola = dist_franja(q, BANDA_COLA)                 # desde el rabillo hacia atrás, paralela a la ceja y por debajo
    bajo_ojo = np.maximum(bajo_ojo, T.suave(cola, 0.006, -0.004) * fr)
    c = T.mezclar(c, BANDA_C, bajo_ojo * cerca * 0.88)
    c = T.mezclar(c, "#17100c", T.suave(ab, 0.0135, 0.0075) * cerca)
    c = T.mezclar(c, "#17100c", T.suave(ab, 0.016, 0.010) * T.suave(b, -0.010, 0.005) * cerca)
    rab = dist_seg2(a, b, (AB_A - 0.004, 0.006), (AB_A + 0.020, 0.018), 0.0065, 0.001)      # rabillo corto hacia arriba
    c = T.mezclar(c, "#17100c", T.suave(rab, 0.003, -0.002) * cerca)      # párpado de arriba
    c = T.mezclar(c, "#17100c", T.suave(ab, 0.004, -0.004) * T.suave(cc, -0.012, -0.030) * T.suave(np.sqrt(a * a + b * b), 0.20, 0.15))   # paredes de la cuenca
    lag = dist_franja(q, LAGRIMAL)      # del lagrimal a media caña
    lag = lag + 0.0015 * T.ruido(co, 60.0, 2, 13)
    c = T.mezclar(c, LAGRIMAL_C, T.suave(lag, 0.014, -0.004) * T.suave(cc, -0.14, -0.06) * 0.15)      # sombra parda
    c = T.mezclar(c, "#22150f", T.suave(lag, 0.003, -0.003) * T.suave(cc, -0.14, -0.06) * 0.90)
    # sombra rojo oscuro sobre el borde de la crema, del lagrimal hacia la trufa (se ve de perfil)
    zl = np.interp(y, [-2.96, -2.55], [2.042, 2.268]).astype(np.float32)
    c = T.mezclar(c, BANDA_C, T.suave(np.abs(z - zl + 0.014), 0.022, 0.006) * T.suave(y, -2.93, -2.86) * T.suave(y, -2.55, -2.60)
                  * T.suave(np.abs(no[:, 0]), 0.45, 0.80) * (0.45 + 0.40 * T.suave(y, -2.86, -2.70)))      # trazo fino
    # almohadilla de los bigotes: cuatro hileras de puntitos pardos, muy sutiles
    pts = np.zeros(len(co), np.float32)
    for i, zf in enumerate((2.022, 2.044, 2.066, 2.088)):
        for j in range(5):
            yy = -2.865 + 0.036 * j + 0.018 * (i % 2)
            pts = np.maximum(pts, T.suave(np.sqrt((y - yy) ** 2 + (z - zf - 0.10 * (yy + 2.80)) ** 2), 0.0085, 0.003))
    c = T.mezclar(c, "#6b4a36", pts * T.suave(np.abs(co[:, 0]), 0.045, 0.065) * T.suave(y, -2.66, -2.70) * 0.22)
    # trufa y línea de la boca
    en_trufa = T.suave(d_trufa(q), 0.006, -0.002)
    c = T.mezclar(c, TRUFA_C, en_trufa)
    refl = np.linalg.norm((co - f32(TRUFA + np.array((0.0, -0.034, 0.034)))) * f32((0.7, 1.0, 1.8)), axis=1)   # brillo suave arriba
    c = T.mezclar(c, "#7d7482", T.suave(refl, 0.036, 0.004) * en_trufa * 0.34)
    c = T.mezclar(c, "#070504", T.suave(d_narina(q), 0.004, -0.003) * en_trufa)                  # narinas
    c = T.mezclar(c, "#120c0a", T.suave(np.abs(co[:, 0]), 0.006, 0.001) * T.suave(z, 2.040, 2.030) * T.suave(z, 2.000, 2.010)
                  * T.suave(y, -2.86, -2.90) * 0.45)                                            # filtrum
    zb = z_boca_xy(co[:, 0], y).astype(np.float32)
    linea = T.suave(np.abs(z - zb), 0.0068, 0.0015) * T.suave(y, -2.472, -2.495)
    linea = linea * np.maximum(np.maximum(T.suave(y, -2.78, -2.70), T.suave(np.abs(co[:, 0]), 0.075, 0.050)), 0.22)
    c = T.mezclar(c, "#3e2417", linea * 0.92)
    com = np.linalg.norm(q - f32((0.180, -2.490, 2.080)), axis=1)                                # comisura en sombra
    return T.mezclar(c, "#7a5a40", T.suave(com, 0.045, 0.010) * 0.50)


def color_base(co, no, ob=None):
    c = color_cara(co, no, T.peinar(ob or BASE, co, flujo_piel, 0.075))
    q = T.espejo(co)
    # cuello (queda bajo la melena): rojo oscuro arriba, crema apagado bajo la pechera
    cuello = T.suave(d_cuello(co) - d_cara(co), 0.03, -0.03)
    fondo = T.mezclar(T.base_color(co, "teja") * 0.45, T.hex_rgb(CREMA) * 0.60, peso_crema(co))
    c = c * (1 - cuello[:, None]) + fondo * cuello[:, None]
    # orejas: dorso rojo abajo y negro en el tercio alto y el borde; dentro, pardo rojizo
    df, dh = _oreja_fuera(q), _oreja_hueco(q)
    h, u = oreja_hu(q)
    oreja = T.suave(df, 0.03, 0.0) * T.suave(h, 0.10, 0.20)
    dentro = T.suave(dh, 0.022, 0.006)
    ho, _, vo = _oreja_huv(q)                    # la cara rebanada del canto va del color de dentro
    dentro = np.maximum(dentro, T.suave(vo - 0.012 - 0.12 * or_w(ho), -0.014, -0.004))
    hr = h + 0.06 * T.ruido(co, 14.0, 2, 6)
    dorso = T.degradado(hr - 0.10 * np.clip(u, -1, 1), [(0.68, "rojo_cara"), (0.88, "oreja_negra"), (1.0, "oreja_negra")])
    # negro: banda ancha en el borde exterior de la mitad alta y la punta; no baja hasta la base
    um = -u + 0.16 * T.ruido(co, 30.0, 3, 9)                       # borde peludo hacia el rojo
    umbral = 0.05 + 0.85 * T.suave(hr, 0.50, 0.06)                 # cuña: tercio medial arriba, se estrecha a la base
    negro = np.maximum(T.suave(um, umbral - 0.13, umbral + 0.13) * T.suave(dh, 0.008, 0.022) * T.suave(hr, 0.26, 0.40), T.suave(hr, 0.68, 0.92))   # R25: la cuña no baja a la base (manchaba la frente junto al penacho)
    canto = T.suave(u + 0.20 * T.ruido(co, 30.0, 3, 12), 0.58, 0.98) * T.suave(hr, 0.22, 0.50)   # filo fino del borde de fuera
    negro = np.maximum(negro, canto)
    filo = np.maximum(canto, T.suave(um, 0.76, 0.98) * T.suave(hr, 0.22, 0.50))
    dorso = T.mezclar(dorso, "oreja_negra", np.maximum(np.maximum(filo, negro), T.suave(hr, 0.68, 0.92)))   # dorso rojo por fuera; cuña medial, filo y punta negros
    fondo_or = T.suave(h, 0.40, 0.15) * 0.15                       # solo el fondo del pabellón, más oscuro
    hraw, uraw, _ = _oreja_huv(q)                # vetas de pelo a lo largo de la oreja
    veta = T.ruido(np.stack([uraw * 1.0, hraw * 0.07, np.zeros_like(uraw)], axis=1).astype(np.float32), 55.0, 3, 31)
    veta2 = T.ruido(np.stack([uraw * 1.0, hraw * 0.05, np.ones_like(uraw)], axis=1).astype(np.float32), 22.0, 2, 32)
    rojo_or = T.mezclar(T.base_color(co, "teja") * 1.02, "#d0612c", 0.30 + 0.25 * veta2) * (1.0 + 0.16 * veta)[:, None]
    _thr = 0.15 + 0.90 * T.suave(hr, 0.75, 0.35)
    umi = u + 0.34 * veta + 0.22 * veta2                          # la cuña negra entra peluda, sin canto
    interior = T.mezclar(T.mezclar(rojo_or, "mancha", fondo_or), "oreja_negra",
                         np.maximum(np.maximum(np.maximum(T.suave(umi, _thr, _thr + 0.45) * 0.95, T.suave(-u, 0.80, 0.95) * T.suave(h, 0.20, 0.45)), T.suave(u, 0.78, 0.95) * T.suave(h, 0.20, 0.45)), T.suave(h, 0.76, 0.92)))
    col_or = dorso * (1 - dentro[:, None]) + interior * dentro[:, None]
    return c * (1 - oreja[:, None]) + col_or * oreja[:, None]


def color_ojos(co, no):
    q = T.espejo(co)
    rad = np.linalg.norm(q - f32(PUPILA), axis=1)
    c = T.degradado(rad, [(0.0, "pupila"), (0.0240, "pupila"), (0.0270, "#dcc84e"), (0.052, "#d8c24c"),
                          (0.072, "#c9a030"), (0.092, "#b07a22"), (0.120, "#6a4a12")])
    brillo = np.linalg.norm(q - f32(PUPILA + PN * 0.012 - PW * 0.013), axis=1)
    c = T.mezclar(c, "#fff8e0", T.suave(brillo, 0.0068, 0.0046))
    a, b, _ = ojo_abc(q)
    c = T.mezclar(c, "#17100c", T.suave(abertura(a, b), -0.002, 0.004))      # fuera del contorno, el globo es delineado
    return c * (1.0 - 0.28 * T.suave(b, -0.004, 0.022))[:, None]                # sombra del párpado


CREMA_CARA = tuple(T.hex_rgb("crema_cara") * 0.35 + T.hex_rgb(CREMA) * 0.65)
OCRE_C = tuple(T.hex_rgb("p_ocre") * 0.50 + T.hex_rgb(CREMA) * 0.35 + T.hex_rgb("teja") * 0.15)
TRUFA_C = tuple(T.hex_rgb("#27232b"))            # negro cálido, como la lámina (gris pardo muy oscuro)
BANDA_C = tuple(T.hex_rgb("mancha") * 0.6 + T.hex_rgb("ceja") * 0.4)
LAGRIMAL_C = tuple(T.hex_rgb("ceja") * 0.55 + T.hex_rgb("mancha") * 0.45)

# ------------------------------------------------------------------ esculpir
T.nueva()
T.coleccion("cabeza")
with T.cronometro("base"):
    BASE = T.malla_sdf("Cabeza_base", d_todo, (-0.75, -3.05, 1.25), (0.75, -0.85, 3.36), voxel=0.0075, suavizar=2)
with T.cronometro("ojos"):
    OJOS = T.malla_sdf("Cabeza_ojos", d_ojos, (-0.33, -2.60, 2.16), (0.33, -2.28, 2.50), voxel=0.003)
    if BORRADOR:
        T.subdividir(OJOS, 2)


def donde_relieve(co, no):
    co = enc(co)
    q = T.espejo(co)
    w = T.suave(T.esfera(q, OJO, R_OJO + 0.014), 0.0, 0.03)             # párpados lisos
    w = w * T.suave(d_trufa(q), 0.004, 0.02)        # trufa lisa
    labio = (co[:, 1] < -2.50) & (co[:, 2] < z_boca(co[:, 1]) + 0.02) & (co[:, 2] > z_boca(co[:, 1]) - 0.02)
    w = w * np.where(labio, 0.0, 1.0)
    w = w * np.where(d_cuello(co) < d_cara(co), 0.2, 1.0)                # el cuello va bajo los mechones
    return w * (1.0 - 0.5 * T.suave(_oreja_hueco(q), 0.02, 0.0))        # dentro de la oreja, más fino


def tam_relieve(co):
    return np.full(len(co), 0.115)


def hondo_relieve(co):
    return 0.0015 + 0.0070 * T.suave(co[:, 1], -2.72, -2.45)            # hocico casi liso, frente y carrillo cortos


# ------------------------------------------------------------------ mechones
def es_cuello(co):
    return d_cuello(co) < d_cara(co) + 0.015


def altura_rel(co):
    return (co[:, 2] - z_centro_cuello(co[:, 1])) / 0.45


def zona_melena(co, no):
    return es_cuello(co) & (co[:, 1] > -2.16) & (co[:, 1] < MEL_Y1 + 0.36 * T.suave(altura_rel(co), 0.2, 0.7)) & (peso_crema(co) < 0.5) & (no[:, 1] < 0.93)


def zona_pechera(co, no):
    return (peso_crema(co) >= 0.5) & es_cuello(co) & (co[:, 1] < -1.12) & (co[:, 2] < 2.04) & (no[:, 1] < 0.6)


MEL_Y1 = -1.58                                         # hasta dónde nacen hojas de la melena (la cruz)
HOJA = dict(T.BLANDO, afilado=2.3, panza=0.30, flecos=(0, 1), fondo_estria=0.05)   # hoja grande y gruesa
FINO = dict(T.BLANDO, afilado=2.5, panza=0.24, flecos=(1, 2), fondo_estria=0.06)   # mechón estrecho de punta afilada


def penacho_oreja():
    """Penacho crema denso y blando: nace del fondo bajo del pabellón y sube en abanico hasta media oreja."""
    out = []
    rnd = np.random.RandomState(71)
    N = 20
    for i in range(N):
        t = ((i * 11) % N) / (N - 1.0)                       # reparto a lo ancho
        uu = -0.42 + 0.72 * t                                # del lado medial al centro-lateral de la cavidad
        h = 0.10 + 0.08 * rnd.uniform(0, 1)
        w = float(or_w(h))                                   # raíz sobre la pared del fondo de la cavidad, calculada
        aa, bb = w - OR_PARED, w * OR_FONDO + 0.010
        v = 0.032 - bb * math.sqrt(max(1.0 - uu * uu, 0.05)) + 0.012
        p = OR_B + OR_EJE * (h * OR_LARGO) + OR_LAT * (uu * aa) + OR_F * v
        largo = (0.40 - 0.20 * abs(uu - 0.03) / 0.3) * rnd.uniform(0.75, 1.10)
        d = OR_EJE + OR_LAT * (0.75 * (uu - 0.06)) + OR_F * (0.42 + 0.20 * abs(uu))    # sigue la pared
        out.append(T.crear_pluma(tuple(p), d, tuple(OR_F), largo, 0.050, grosor=0.015, inclinacion=3.0, curva=-2.0,
                                 hundir=0.2, direccion_libre=True, id_=0.1 + 0.09 * i, **dict(T.BLANDO, flecos=(1, 2))))
    return out + T.reflejar_mechones(out)


def no_oreja(pt):
    return bool(en_oreja(f32(pt)[None, :], 0.02)[0])


def filas_halo():
    """Costado de la cara: pocas hojas grandes que nacen tras el ojo y bajo la oreja y barren hacia atrás y abajo."""
    rnd = np.random.RandomState(57)
    filas = []
    for capa, (dx, fon, n) in enumerate([(0.0, 2.0, 5), (0.04, 2.7, 4)]):
        for i in range(n):
            t = (i + 0.5 * capa) / (n - 0.5)
            z = 2.54 - 0.56 * t + rnd.uniform(-0.012, 0.012)
            x = 0.40 + 0.05 * math.sin(math.pi * min(t * 1.3, 1.0)) + dx
            largo = (0.56 - 0.06 * t) * rnd.uniform(0.80, 1.15)
            filas.append((x, z, 8 - 78 * t + rnd.uniform(-6, 6), largo, largo / 2.3, fon))
    return filas


with T.cronometro("sembrar"):
    # melena: collar compacto de hojas grandes y gruesas, puntas hacia atrás y arriba; acaba en la cruz
    melena = T.sembrar_plumas(BASE, flujo_melena, largo=0.58, ancho=0.26, grosor=0.10,
                              donde=lambda co, no: zona_melena(co, no) & (altura_rel(co) > -0.95) & ~junto_oreja(co),
                              densidad=2.3, mezcla=0.30, menor=(0.6, 0.8), azar=0.35, azar_ang=12,
                              inclinacion=(6, 13), curva=(2, 10), arco=(4, 16), garfio=(8, 26), onda=(-3, 3),
                              torsion=(-8, 8), arco_por_lado=True, semilla=3, **HOJA)
    tp = T.puntas_de(melena) if melena else []      # fuera lo que cuelga a los lados de la pechera
    melena = [m for m, t in zip(melena, tp) if 1.75 < t[2] < 2.90 and t[1] < (-0.82 if t[2] > 2.55 else -1.10)
              and not (abs(t[0]) > 0.62 and t[2] < 2.00)
              and not (abs(t[0]) < 0.55 and t[2] < 2.00 and t[1] < -2.05)]
    rz = T.raices(melena)[0] if melena else []
    tp = T.puntas_de(melena) if melena else []
    melena = [m for m, r, t in zip(melena, rz, tp) if not (r[2] < 2.12 and r[1] < -1.85)
              and not (r[2] > 2.56 and -2.20 < r[1] < -1.88 and abs(r[0]) > 0.15)        # detrás y alrededor de la oreja
              and not (t[2] > 2.80 and t[1] < -1.75)]
    # nuca: cresta de mechones erguidos entre las orejas y la cruz
    corona = T.a_mano(BASE, "lado", [(-1.99, 2.66, 24, 0.30, 0.140, 0.5), (-1.85, 2.69, 18, 0.38, 0.170, 0.3),
                                     (-1.71, 2.72, 15, 0.30, 0.140, 0.6), (-1.58, 2.74, 11, 0.38, 0.175, 0.3)],
                      omitir=no_oreja, inclinacion=6, curva=-4, garfio=0, hundir=0.5, semilla=55, variar=0.6,
                      direccion_libre=True, **HOJA)
    # hacia la cruz: tumbadas siguiendo el lomo, con la punta apenas levantada
    corona += T.a_mano(BASE, "lado", [(-1.46, 2.68, 4, 0.42, 0.210, 0.3), (-1.33, 2.66, -4, 0.38, 0.190, 0.5),
                                      (-1.22, 2.60, -12, 0.40, 0.200, 0.3)],
                       omitir=no_oreja, inclinacion=4, curva=6, garfio=0, hundir=0.5, semilla=56, variar=0.4,
                       direccion_libre=True, **HOJA)
    # costado del cuello, detrás del carrillo: mechones tendidos hacia atrás y abajo que enlazan halo y melena
    corona += T.a_mano(BASE, "lado", [(-2.06, 2.33, -6, 0.50, 0.130, -0.25), (-2.03, 2.21, -16, 0.40, 0.105, -0.25),
                                      (-2.02, 2.09, -26, 0.54, 0.140, -0.20),
                                      (-1.90, 2.27, -10, 0.56, 0.145, -0.20), (-1.88, 2.13, -22, 0.44, 0.115, -0.20),
                                      (-1.76, 2.20, -14, 0.46, 0.120, -0.15),
                                      (-1.74, 2.05, -26, 0.58, 0.150, -0.15)],
                       omitir=no_oreja, sobre=BASE, inclinacion=14, curva=4, garfio=(-24, -8), hundir=0.5, semilla=59,
                       variar=1.0, direccion_libre=True, **FINO)
    corona = corona + T.reflejar_mechones(corona)
    halo = T.a_mano(BASE, "frente", filas_halo(), simetrico=True, omitir=no_oreja, inclinacion=4,
                    curva=-4, garfio=(-24, -8), hundir=0.5, variar=1.0, semilla=57, direccion_libre=True, **HOJA)
    # tupé: pocos dientes bajos y finos, planos, hacia atrás-arriba; detrás, una fila que tapa el cráneo
    PLANO = dict(FINO, flecos=0)
    cresta = T.a_mano(BASE, "frente", [(-0.205, 2.610, 112, 0.30, 0.125, 0.9), (-0.100, 2.615, 102, 0.25, 0.120, 1.0),
                                       (0.005, 2.622, 89, 0.33, 0.135, 0.85),
                                       (0.105, 2.612, 76, 0.27, 0.125, 1.0), (0.210, 2.606, 66, 0.31, 0.120, 0.9)],
                      omitir=no_oreja, grosor=0.04, inclinacion=6, curva=-4, onda=0, torsion=0, hundir=0.8,
                      variar=0.8, semilla=51, direccion_libre=True, **PLANO)
    tupe = []
    # nuca alta, entre las orejas: mechones finos tendidos hacia atrás que tapan el cuello liso
    tupe += T.a_mano(BASE, "frente", [(-0.15, 2.610, 100, 0.30, 0.130, 4.6), (-0.05, 2.630, 94, 0.36, 0.150, 5.0),
                                      (0.08, 2.620, 85, 0.28, 0.125, 4.8), (0.17, 2.605, 80, 0.33, 0.140, 4.6),
                                      (0.02, 2.650, 90, 0.32, 0.140, 5.2)],
                     omitir=no_oreja, sobre=BASE, grosor=0.06, inclinacion=8, curva=2, onda=0, torsion=0, hundir=0.4,
                     variar=0.5, semilla=54, **PLANO)
    # base de la oreja: tres mechones que tapan su esquina de fuera y la funden con la sien
    frente_m = cresta + T.a_mano(BASE, "frente", [(0.395, 2.500, 76, 0.25, 0.100, 0.9), (0.425, 2.455, 62, 0.28, 0.115, 0.9),
                                                  (0.440, 2.400, 46, 0.25, 0.105, 0.9)],
                                 simetrico=True, grosor=0.04, inclinacion=3, curva=-4, onda=0, torsion=0, hundir=0.7,
                                 variar=0.6, semilla=53, direccion_libre=True, **PLANO)
    # borde de la cara: mechones cortos del color de la cara que rompen la costura en sienes y mejillas
    frente_m += T.a_mano(BASE, "frente", [(0.375, 2.405, 10, 0.26, 0.115, 1.0),
                                          (0.345, 2.330, -8, 0.25, 0.105, 0.9), (0.380, 2.255, -28, 0.27, 0.115, 1.0)],
                         simetrico=True, grosor=0.04, inclinacion=4, curva=-3, onda=0, torsion=0, hundir=0.7,
                         variar=0.9, semilla=58, direccion_libre=True, **PLANO)
    # frente: mechones cortos y anchos del color de la cara, que nacen en su tercio alto y montan sobre el penacho
    frente_pelo = T.a_mano(BASE, "frente", [(0.0, 2.455, 92, 0.24, 0.115, 1.0), (-0.085, 2.478, 110, 0.26, 0.125, 1.0), (0.090, 2.482, 68, 0.23, 0.115, 1.0),
                                            (-0.185, 2.500, 128, 0.24, 0.120, 1.0), (0.180, 2.496, 54, 0.27, 0.125, 1.0),
                                            (-0.045, 2.522, 100, 0.28, 0.135, 1.1), (0.050, 2.528, 80, 0.25, 0.125, 1.1),
                                            (-0.140, 2.540, 118, 0.25, 0.120, 1.2), (0.135, 2.536, 62, 0.28, 0.130, 1.2),
                                            (-0.255, 2.530, 138, 0.23, 0.110, 1.2), (0.250, 2.534, 44, 0.24, 0.115, 1.2),
                                            (0.0, 2.580, 88, 0.27, 0.135, 1.5), (-0.095, 2.586, 106, 0.24, 0.125, 1.6),
                                            (0.100, 2.590, 72, 0.26, 0.125, 1.6), (-0.200, 2.585, 126, 0.26, 0.120, 1.7),
                                            (0.195, 2.580, 56, 0.23, 0.115, 1.7), (-0.300, 2.560, 146, 0.22, 0.105, 1.6),
                                            (0.305, 2.556, 36, 0.24, 0.110, 1.6)],
                           omitir=no_oreja, sobre=BASE, grosor=0.026, inclinacion=2, curva=2, onda=0, torsion=0, hundir=0.6,
                           variar=0.7, semilla=61, **PLANO)
    # mechón ocre sobre la ceja (volumen) y cola de la ceja que se mete en la melena de la sien
    ocre_m = T.a_mano(BASE, "frente", [(0.095, 2.392, 40, 0.12, 0.046, 0.3), (0.140, 2.432, 34, 0.13, 0.052, 0.4),
                                       (0.190, 2.466, 26, 0.12, 0.046, 0.5)],
                      simetrico=True, sobre=BASE, grosor=0.010, inclinacion=2, curva=0, onda=0, torsion=0, hundir=0.8,
                      variar=0.5, semilla=62, **PLANO)
    ceja_m = T.a_mano(BASE, "frente", [(0.345, 2.428, 12, 0.20, 0.058, 1.0), (0.375, 2.440, 8, 0.23, 0.062, 1.2)],
                      simetrico=True, sobre=BASE, grosor=0.03, inclinacion=5, curva=2, onda=0, torsion=0, hundir=0.6,
                      variar=0.4, semilla=63, **PLANO)
    # sienes: hojas medianas tumbadas que nacen tras el ojo y bajo la oreja y montan sobre la melena (R25)
    sien_m = T.a_mano(BASE, "lado", [(-2.30, 2.355, -5, 0.30, 0.115, -0.12), (-2.27, 2.290, -13, 0.34, 0.125, -0.12),
                                     (-2.23, 2.225, -22, 0.30, 0.115, -0.10), (-2.26, 2.495, 9, 0.28, 0.110, -0.10),
                                     (-2.17, 2.545, 15, 0.27, 0.105, -0.08), (-2.14, 2.330, -9, 0.33, 0.125, -0.10),
                                     (-2.12, 2.440, 3, 0.30, 0.115, -0.08)],
                      simetrico=True, omitir=no_oreja, sobre=BASE, grosor=0.030, inclinacion=4, curva=3, onda=0, torsion=0,
                      hundir=0.6, variar=0.8, semilla=66, **PLANO)
    # mejilla: mechones crema que nacen del lateral del hocico y bajo el ojo y barren hacia fuera y algo arriba
    AFILADO = dict(FINO, afilado=3.0, raiz_ancha=0.6)
    # R26: tres escalones (junto al ojo, medio y bajo) que barren hacia fuera y ABAJO en diagonal y hacia atrás
    MASA_C = dict(T.BLANDO, afilado=1.6, panza=0.44, flecos=0, puntas=1, raiz_ancha=0.5, fondo_estria=0.05)
    mejillas = T.a_mano(BASE, "frente", [(0.275, 2.238, -22, 0.38, 0.152, 1.0), (0.225, 2.226, -27, 0.42, 0.136, 0.9),
                                         (0.180, 2.205, -32, 0.34, 0.112, 0.8), (0.300, 2.205, -26, 0.31, 0.128, 1.1),
                                         (0.250, 2.165, -38, 0.48, 0.160, 1.0), (0.205, 2.150, -44, 0.38, 0.128, 0.9),
                                         (0.290, 2.130, -40, 0.34, 0.120, 1.1), (0.165, 2.125, -48, 0.30, 0.104, 0.8),
                                         (0.225, 2.085, -55, 0.46, 0.152, 1.0), (0.185, 2.060, -62, 0.38, 0.128, 0.9),
                                         (0.265, 2.060, -52, 0.36, 0.120, 1.1), (0.150, 2.040, -70, 0.32, 0.112, 0.8),
                                         (0.130, 2.010, -76, 0.40, 0.130, 0.6), (0.185, 1.995, -68, 0.42, 0.135, 0.7),
                                         (0.240, 2.035, -62, 0.26, 0.120, 0.6), (0.195, 2.075, -66, 0.24, 0.110, 0.5)],
                        simetrico=True, omitir=lambda q: q[1] < -2.66, sobre=BASE, inclinacion=14, curva=(2, 7),
                        garfio=(-16, -4), hundir=0.5, variar=1.0, semilla=4, **MASA_C)
    # crema bajo el ojo, de perfil: mechones largos afilados tendidos hacia atrás-abajo, sobre la melena roja (R25)
    mejillas += T.a_mano(BASE, "lado", [(-2.40, 2.215, -24, 0.50, 0.080, -0.28), (-2.37, 2.165, -34, 0.54, 0.088, -0.25),
                                        (-2.34, 2.110, -46, 0.48, 0.080, -0.22)],
                         simetrico=True, sobre=BASE, inclinacion=16, curva=3, garfio=(-14, -4), hundir=0.5, variar=0.6,
                         semilla=67, **AFILADO)
    # pechera: pocos mechones largos y continuos que caen desde detrás de la mandíbula
    pechera = T.sembrar_plumas(BASE, flujo_pechera, largo=0.48, ancho=0.15, grosor=0.07,
                               donde=lambda co, no: zona_pechera(co, no) & (co[:, 1] > -2.46) & (np.abs(co[:, 0]) < 0.30),
                               densidad=2.6, mezcla=0.35, azar=0.35, azar_ang=10, inclinacion=(8, 14), curva=(-2, 4),
                               arco=(-8, 8), garfio=(-8, 8), onda=0, semilla=6, **FINO)
    tp = T.puntas_de(pechera) if pechera else []
    pechera = [m for m, t in zip(pechera, tp) if t[1] > -2.58]
    rz = T.raices(pechera)[0] if pechera else []
    pechera = [m for m, r in zip(pechera, rz) if peso_crema(r[None, :])[0] >= 0.5]      # ninguno rojo en la pechera
    barba = T.a_mano(BASE, "frente", [(0.0, 1.925, -90, 0.38, 0.130, 0.85), (0.085, 1.935, -82, 0.46, 0.135, 0.85),
                                      (-0.085, 1.935, -98, 0.36, 0.125, 0.85), (0.175, 1.965, -74, 0.38, 0.125, 0.65),
                                      (-0.175, 1.965, -106, 0.46, 0.130, 0.65), (0.215, 2.000, -80, 0.36, 0.105, 1.05),
                                      (-0.215, 2.000, -100, 0.32, 0.100, 1.05)],
                     grosor=0.08, inclinacion=12, curva=-3, garfio=(-10, 6), hundir=0.5, variar=0.8, semilla=8,
                     direccion_libre=True, **FINO)
    # bajo el mentón: mechones anchos pegados al cuello, hacia abajo y atrás, que cierran el hueco liso
    barba += T.a_mano(BASE, "frente", [(-0.105, 1.945, -97, 0.42, 0.130, 1.2), (-0.035, 1.940, -92, 0.50, 0.140, 1.2),
                                       (0.035, 1.940, -88, 0.44, 0.135, 1.2), (0.105, 1.945, -83, 0.52, 0.140, 1.2)],
                      grosor=0.05, inclinacion=6, curva=-2, onda=0, torsion=0, hundir=0.6, variar=0.5,
                      semilla=81, direccion_libre=True, **FINO)

    # R28: pechera en cuña. Mechones anchos de punta única (cada uno hace de tres agrupados), tres filas que se
    # estrechan hacia abajo, pegados al pecho (fondo alto: hacia atrás), 5-7 puntas en el borde inferior.
    MASA_P = dict(T.BLANDO, afilado=1.7, panza=0.42, flecos=0, puntas=1, raiz_ancha=0.55, fondo_estria=0.06)
    _rn = np.random.RandomState(280)
    _sp = []
    for _fila, (_z, _fo, _xs, _la) in enumerate([(1.94, 0.55, (-0.23, -0.115, 0.0, 0.115, 0.23), 0.36),
                                                 (1.81, 0.50, (-0.17, -0.057, 0.057, 0.17), 0.36),
                                                 (1.69, 0.45, (-0.10, 0.0, 0.10), 0.38)]):
        for _x in _xs:
            _sp.append((_x + _rn.uniform(-0.012, 0.012), _z + _rn.uniform(-0.02, 0.02), -90 + 22 * _x + _rn.uniform(-3, 3),
                        _la * _rn.uniform(0.9, 1.1), 0.135 * _rn.uniform(0.9, 1.1), _fo))
    barba += T.a_mano(BASE, "frente", _sp, omitir=lambda q: q[1] < -2.50, sobre=BASE, grosor=0.05, inclinacion=7, curva=(-4, 2),
                      arco=(-5, 5), onda=0, hundir=0.5, variar=0.4, semilla=281, **MASA_P)
    def _en_cuna(m):                                 # semiancho 0,30 arriba → 0,19 abajo
        P = m["P"]
        return bool(np.all(np.abs(P[:, 0]) <= 0.23 + 0.10 * np.clip((P[:, 2] - 1.45) / 0.45, 0.0, 1.0)) and P[:, 2].min() > 1.30)
    _n0 = len(pechera) + len(barba)
    pechera = [m for m in pechera if _en_cuna(m)]
    barba = [m for m in barba if _en_cuna(m)]
    print("PECHERA fuera de la cuña, quitados", _n0 - len(pechera) - len(barba), "de", _n0, flush=True)

    def bajo_barbilla(m):                            # algún punto del mechón pasa bajo la mandíbula
        P = m["P"]
        return bool(np.any((P[:, 2] < 2.03) & (np.abs(P[:, 0]) < 0.38) & (P[:, 1] < -2.02)))
    for nombre, lista in (("melena", melena), ("corona", corona), ("halo", halo), ("frente", frente_m)):
        print("BAJO_BARBILLA", nombre, sum(bajo_barbilla(m) for m in lista), flush=True)
    melena = [m for m in melena if not bajo_barbilla(m)]
    corona = [m for m in corona if not bajo_barbilla(m)]
    n0 = len(corona)                                 # el del costado lejano asomaba, rojo, bajo la mandíbula
    corona = [m for m in corona if not (np.any(m["P"][:, 2] < 2.00) and m["P"][0, 1] < -1.95)]
    corona_baja = []
    print("CORONA_BAJA quitadas", n0 - len(corona), "de", n0, flush=True)
    halo = [m for m in halo if not bajo_barbilla(m)]
    frente_m = [m for m in frente_m if not bajo_barbilla(m)]

    def sin_bajo_mandibula(lista):                  # nada rojo asomando bajo la mandíbula
        tp = T.puntas_de(lista) if lista else []
        return [m for m, t in zip(lista, tp) if not (t[2] < 1.98 and t[1] < -2.12)]
    halo, corona = sin_bajo_mandibula(halo), sin_bajo_mandibula(corona)

    def cuelga_fuera(m):                             # de frente se sale del contorno por las esquinas de abajo
        P = m["P"]
        return bool(np.any((np.abs(P[:, 0]) > 0.60) & (P[:, 2] < 1.98)) or np.any((np.abs(P[:, 0]) > 0.45) & (P[:, 2] < 1.86)))
    for nombre, lista in (("melena", melena), ("corona", corona), ("halo", halo)):
        print("CUELGA_FUERA", nombre, sum(cuelga_fuera(m) for m in lista), flush=True)
    melena = [m for m in melena if not cuelga_fuera(m)]
    corona = [m for m in corona if not cuelga_fuera(m)]
    halo = [m for m in halo if not cuelga_fuera(m)]
    def bajo_quijada(m):                             # con la mandíbula más fina, el halo del otro lado asomaba rojo por debajo
        P = m["P"]
        return bool(np.any((P[:, 2] < 2.02) & (P[:, 1] < -2.08) & (np.abs(P[:, 0]) < 0.45)))
    print("BAJO_QUIJADA halo", sum(bajo_quijada(m) for m in halo), "de", len(halo), flush=True)
    halo = [m for m in halo if not bajo_quijada(m)]
    rz = T.raices(halo)[0] if halo else []
    halo = [m for m, r in zip(halo, rz) if r[2] > 2.13]            # las filas más bajas asomaban bajo la mejilla
    # sienes (a la altura de la base de la oreja) y esquinas de abajo: hojas anchas hasta el contorno
    halo += T.a_mano(BASE, "frente", [(0.420, 2.520, -8, 0.28, 0.200, 1.6), (0.440, 2.420, -28, 0.30, 0.205, 1.6)],
                     simetrico=True, omitir=no_oreja, inclinacion=4, curva=-4, garfio=(-20, -8), hundir=0.5, variar=0.8,
                     semilla=64, direccion_libre=True, **HOJA)
    halo += T.a_mano(BASE, "frente", [(0.470, 2.130, -52, 0.50, 0.240, 2.4), (0.425, 2.060, -66, 0.47, 0.225, 2.8)],
                     simetrico=True, omitir=no_oreja, inclinacion=4, curva=-4, garfio=(-34, -20), hundir=0.5, variar=0.6,
                     semilla=65, direccion_libre=True, **HOJA)
    def en_pabellon(m, margen=-0.004, h0=0.12, n=None):      # algún punto del eje del mechón se mete en la cavidad de la oreja (R25)
        q = T.espejo(f32(m["P"]))[:n]
        h, _ = oreja_hu(q)
        return bool(np.any((_oreja_hueco(q) < margen) & (h > h0)))
    _fuera = {}
    for nombre in ("melena", "corona", "halo", "cresta", "tupe", "frente_m", "frente_pelo", "sien_m"):
        _l = locals()[nombre]
        _n0 = len(_l)
        _gr = nombre in ("melena", "corona", "halo", "cresta")       # hojas gruesas de detrás: su panza atravesaba la pared
        _l[:] = [m for m in _l if not (en_pabellon(m, 0.10, 0.04, 6) if _gr else en_pabellon(m))]
        _fuera[nombre] = _n0 - len(_l)
    print("EN_PABELLON quitados", _fuera, flush=True)
    # R25: los bollos de la melena tras las orejas (de frente inclinado se ven por encima) rematan en hojas con punta
    import bpy as _bpy
    _tmp = T.mechones("_tmp_melena", melena)
    _picos = T.a_mano(_tmp, "arriba", [(0.05, -1.93, 84, 0.25, 0.115, -0.45), (0.15, -1.86, 78, 0.27, 0.125, -0.40),
                                        (0.25, -1.90, 68, 0.24, 0.110, -0.45), (0.34, -1.82, 60, 0.26, 0.120, -0.35),
                                        (0.10, -1.72, 82, 0.27, 0.125, -0.35), (0.22, -1.70, 72, 0.25, 0.115, -0.35),
                                        (0.33, -1.66, 62, 0.26, 0.120, -0.30), (0.42, -1.74, 52, 0.24, 0.110, -0.30)],
                      simetrico=True, omitir=no_oreja, inclinacion=6, curva=-4, garfio=0, hundir=0.5, semilla=68, variar=0.8,
                      direccion_libre=True, **HOJA)
    _bpy.data.objects.remove(_tmp, do_unlink=True)
    _picos = [m for m in _picos if not en_pabellon(m, 0.10, 0.04, 6)]
    print("PICOS de coronilla", len(_picos), "punta más alta", round(max(float(m["P"][:, 2].max()) for m in _picos), 3), flush=True)
    corona += _picos
    # R26: collar rojo ancho y bajo. Mechones largos y puntiagudos que nacen en los costados del cuello (de −1,98 hacia
    # atrás: de perfil la garganta sigue crema por delante) y caen hacia abajo y afuera en cuatro capas.
    # R27: hoja ancha y plana, de una sola punta corta, curvada en coma (sale hacia fuera y vuelve hacia el cuello),
    # barriendo hacia atrás-abajo; tres capas muy solapadas. De lado no baja de la diagonal de la melena de la lámina.
    COLLAR_E = dict(T.BLANDO, afilado=1.45, panza=0.48, flecos=0, puntas=1, raiz_ancha=0.55, fondo_estria=0.05)
    def _bajo_diagonal(m, holgura=0.60):       # R28: manda el frente; ya solo quita lo que cuelga muchísimo
        P = m["P"]
        return bool(np.any(P[:, 2] < 1.95 - 0.70 * (P[:, 1] + 2.10) - holgura))
    collar = []
    for _k, (_z, _fo, _an, _la, _an2, _ys) in enumerate([
            (2.22, -0.58, -70, 0.50, 0.215, (-1.97, -1.85, -1.72, -1.59, -1.46)),
            (2.08, -0.74, -62, 0.54, 0.215, (-1.94, -1.81, -1.68, -1.55, -1.43)),
            (1.92, -0.60, -50, 0.44, 0.185, (-1.88, -1.76, -1.64, -1.52, -1.40)),
            (1.84, -0.65, -60, 0.50, 0.200, (-1.44, -1.34, -1.24, -1.14))]):          # R29: fuera las dos bajas, salían en horizontal
        _rn = np.random.RandomState(190 + _k)
        _sp = [(_y + _rn.uniform(-0.015, 0.015), _z + _rn.uniform(-0.025, 0.025), _an + _rn.uniform(-7, 7),
                _la * _rn.uniform(0.85, 1.12), _an2 * _rn.uniform(0.85, 1.15), _fo * _rn.uniform(0.85, 1.15)) for _y in _ys]
        collar += T.a_mano(BASE, "lado", _sp, simetrico=True, omitir=no_oreja, grosor=0.05, inclinacion=4, curva=(-34, -22),
                           arco=(8, 22), garfio=(4, 14), hundir=0.5, variar=0.6, semilla=191 + _k,
                           direccion_libre=True, **COLLAR_E)
    # por delante, a los lados de la garganta y bajo las mejillas: hojas cortas pegadas al cuello, hacia atrás-abajo
    collar += T.a_mano(BASE, "frente", [(0.36, 2.10, -40, 0.34, 0.150, 1.6), (0.44, 2.13, -32, 0.36, 0.155, 1.8),
                                        (0.32, 2.02, -50, 0.32, 0.140, 1.5), (0.41, 2.01, -44, 0.34, 0.150, 1.7),
                                        (0.30, 1.93, -58, 0.28, 0.125, 1.4)],
                       simetrico=True, omitir=lambda q: q[1] < -2.30, sobre=BASE, grosor=0.05, inclinacion=8, curva=(-6, 0),
                       hundir=0.5, variar=0.6, semilla=196, **COLLAR_E)
    _n0 = len(collar)
    collar = [m for m in collar if not _bajo_diagonal(m) and float(np.abs(m["P"][:, 0]).max()) < 0.84]
    print("COLLAR bajo la diagonal de lado o demasiado afuera, quitados", _n0 - len(collar), "de", _n0, flush=True)
    # transición crema→rojo: primera capa del rojo, junto a la mejilla, con la punta ocre-anaranjada clara
    collar_ocre = T.a_mano(BASE, "frente", [(0.425, 2.250, -22, 0.42, 0.120, 0.8), (0.400, 2.185, -34, 0.40, 0.115, 0.7),
                                            (0.435, 2.120, -44, 0.40, 0.115, 0.8), (0.385, 2.065, -54, 0.34, 0.100, 0.7)],
                           simetrico=True, omitir=no_oreja, sobre=BASE, grosor=0.05, inclinacion=16, curva=(-6, 2),
                           hundir=0.5, variar=0.8, semilla=97, **COLLAR_E)
    print("COLLAR mechones", len(collar), "ocre", len(collar_ocre), flush=True)
    # ---------------------------------------------------------------- R29: silueta de frente
    # Contorno medio (izquierda y derecha) de la lámina en coordenadas de su cámara: x lateral, v altura en pantalla.
    # Ajuste de cámara: 19°, 212,1 px por unidad, origen (192,1; 1101,9) px; lo recalcula y lo imprime «marcas de la lámina».
    CI, CS, CX, CV = 19.0, 212.1, 192.13, 1101.87
    SEN, COS = math.sin(math.radians(CI)), math.cos(math.radians(CI))
    _GX, _GV, _PASO = 200, 480, 0.005                    # rejilla |x| 0-1, v 0-2,4
    _mk = T.escalar(T.cargar(os.path.join(T.recortes.REF, "cabeza_acecho_mascara.png"))[:, :, :1], 340 * 4, 371 * 4)[:, :, 0] > 0.5
    def _lam_en(x, v):
        c, f = np.round((CX + CS * x - 15) * 4).astype(int), np.round((CV - CS * v - 614) * 4).astype(int)
        return _mk[np.clip(f, 0, _mk.shape[0] - 1), np.clip(c, 0, _mk.shape[1] - 1)]
    _vv = (np.arange(_GV) + 0.5) * _PASO
    _xx = (np.arange(_GX) + 0.5) * _PASO
    _mi, _md = [_lam_en(s * _xx[None, :], _vv[:, None]) for s in (-1.0, 1.0)]
    _ext = lambda m: np.where(m.any(axis=1), (_GX - np.argmax(m[:, ::-1], axis=1)) * _PASO, 0.0)
    _env = 0.5 * (_ext(_mi) + _ext(_md))
    _vc = (CV - 955.0) / CS
    _k = int(_vc / _PASO)
    _env[:_k] = np.maximum(_env[_k] - 1.2 * (_vc - _vv[:_k]), 0.0)
    ENV = np.array([_env[max(i - 9, 0):i + 10].max() if v < 1.70 else e for i, (v, e) in enumerate(zip(_vv, _env))])
    PERMITIDO = _xx[None, :] <= ENV[:, None]
    _alto = lambda m: np.where(m.any(axis=0), (_GV - np.argmax(m[::-1], axis=0)) * _PASO, 0.0)
    TECHO = 0.5 * (_alto(_mi) + _alto(_md))              # entre las orejas: el tupé
    PERMITIDO[:, _xx < 0.20] &= (_vv[:, None] <= np.minimum(TECHO[None, _xx < 0.20], 2.03))
    PERMITIDO[(_vv > 1.90)[:, None] & (_xx >= 0.20)[None, :]] = False
    _vb = T._verts(BASE)[0]                              # más lo que tapan las orejas del modelo
    _vb = _vb[(_vb[:, 1] < -1.93) & (np.abs(_vb[:, 0]) > 0.14) & (_vb[:, 2] > 2.45)]
    _oj = np.zeros_like(PERMITIDO)
    _oj[np.clip(((_vb[:, 1] * SEN + _vb[:, 2] * COS) / _PASO).astype(int), 0, _GV - 1),
        np.clip((np.abs(_vb[:, 0]) / _PASO).astype(int), 0, _GX - 1)] = True
    for _ in range(2):
        _oj = _oj | np.roll(_oj, 1, 0) | np.roll(_oj, -1, 0) | np.roll(_oj, 1, 1) | np.roll(_oj, -1, 1)
    PERMITIDO |= _oj

    def _asoma(m, tol=0.015):
        """Cuánto (0-1) del contorno de la hoja sale de lo permitido con la cámara de la lámina."""
        P, L, a = [np.asarray(m[k], np.float64) for k in ("P", "L", "a")]
        q = np.concatenate([P, P + L * a[:, None], P - L * a[:, None]])
        x, v = np.abs(q[:, 0]), q[:, 1] * SEN + q[:, 2] * COS
        i, j = np.clip((v / _PASO).astype(int), 0, _GV - 1), np.clip((x / _PASO).astype(int), 0, _GX - 1)
        k = int(round(tol / _PASO))
        ok = np.zeros(len(q), bool)
        for di, dj in ((0, 0), (-k, 0), (0, -k), (0, k)):
            ok |= PERMITIDO[np.clip(i + di, 0, _GV - 1), np.clip(j + dj, 0, _GX - 1)]
        return float((~ok).mean())

    def _escalar_hoja(m, f):
        """La misma hoja, más corta y más estrecha a la vez (sin deformarla), desde su raíz."""
        r = np.asarray(m["P"][0], np.float64)
        def uno(d):
            d = dict(d)
            d["P"] = (r + (np.asarray(d["P"], np.float64) - r) * f).astype(np.float32)
            d["a"], d["b"] = d["a"] * f, d["b"] * f
            return d
        n = uno(m)
        n["hebras"] = [uno(h) for h in m["hebras"]]
        n["largo"], n["ancho"] = m["largo"] * f, m["ancho"] * f
        return n

    def encajar(nombre, lista, minimo=0.6):
        out, acorta, fuera = [], 0, 0
        for m in lista:
            f = 1.0
            n = m
            while _asoma(n) > 0.0 and f > minimo:
                f -= 0.08
                n = _escalar_hoja(m, f)
            if _asoma(n) > 0.0:
                fuera += 1
                continue
            acorta += f < 1.0
            out.append(n)
        print("SILUETA_ENCAJE %s: %d hojas, acortadas %d, quitadas %d" % (nombre, len(lista), acorta, fuera), flush=True)
        return out

    def hoja_v(raiz, punta, yr, yp, ancho, coma=0.05, nor=(0.70, -0.62, 0.20), bomba=0.05, grosor=0.07, **kw):
        """Hoja dibujada en la vista de la lámina: raíz y punta en (x, v), con la hondura Y de cada extremo aparte.
        coma > 0: la panza sale hacia fuera/abajo y la punta vuelve."""
        a = np.array((raiz[0], yr, (raiz[1] - yr * SEN) / COS))
        b = np.array((punta[0], yp, (punta[1] - yp * SEN) / COS))
        dx, dv = punta[0] - raiz[0], punta[1] - raiz[1]
        l = math.hypot(dx, dv)
        lx, lv = -dv / l, dx / l                          # perpendicular en pantalla, del lado de fuera
        n = unit(nor)
        pts = [a + (b - a) * t + np.array((lx, 0.0, lv / COS)) * (coma * math.sin(math.pi * t) * (1.25 - 0.5 * t))
               + n * (bomba * math.sin(math.pi * t)) for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
        return T.pluma_curva([tuple(p) for p in pts], ancho, grosor, arriba=tuple(n), **kw)

    melena, corona, halo = encajar("melena", melena), encajar("corona", corona), encajar("halo", halo)
    tupe, collar, collar_ocre = encajar("tupe", tupe), encajar("collar", collar), encajar("ocre", collar_ocre)
    # borde del collar: hojas puntiagudas en escalones; cada punta, en la media de las dos puntas que dibuja la lámina.
    # (raíz x, v), (punta x, v), y raíz, y punta, ancho, coma
    HOJA_B = dict(T.BLANDO, afilado=1.45, panza=0.42, flecos=0, puntas=1, raiz_ancha=0.6, fondo_estria=0.05)
    _borde_v = [
        ((0.42, 1.52), (0.608, 1.737), -1.98, -1.80, 0.15, -0.02), ((0.42, 1.46), (0.700, 1.594), -1.98, -1.75, 0.18, 0.01),
        ((0.44, 1.52), (0.755, 1.335), -1.96, -1.50, 0.20, 0.025), ((0.47, 1.34), (0.755, 1.095), -1.86, -1.30, 0.20, 0.025),
        ((0.45, 1.19), (0.690, 0.915), -1.68, -1.12, 0.20, 0.03), ((0.38, 1.02), (0.520, 0.710), -1.55, -1.14, 0.19, 0.03),
        ((0.33, 0.95), (0.405, 0.630), -1.50, -1.14, 0.17, 0.02),
        # relleno por detrás de las muescas de abajo: el cuello sigue, no se ve fondo entre punta y punta
        ((0.42, 1.10), (0.595, 0.800), -1.60, -1.12, 0.18, 0.02), ((0.35, 1.00), (0.465, 0.670), -1.46, -1.08, 0.18, 0.02),
        ((0.28, 0.96), (0.330, 0.620), -1.46, -1.10, 0.18, 0.01),
        # segunda capa, por delante y más adentro, al tresbolillo
        ((0.38, 1.54), (0.670, 1.465), -2.08, -1.85, 0.17, 0.02), ((0.40, 1.46), (0.690, 1.225), -2.04, -1.60, 0.19, 0.025),
        ((0.41, 1.29), (0.645, 0.985), -1.88, -1.34, 0.19, 0.03), ((0.38, 1.13), (0.550, 0.800), -1.74, -1.22, 0.18, 0.03),
        ((0.33, 1.03), (0.430, 0.715), -1.68, -1.30, 0.17, 0.02),
        # tercera, bajo la mejilla
        ((0.37, 1.38), (0.600, 1.120), -2.12, -1.88, 0.17, 0.02), ((0.36, 1.23), (0.540, 0.930), -2.00, -1.68, 0.17, 0.03),
        ((0.33, 1.12), (0.440, 0.810), -1.85, -1.50, 0.16, 0.02)]
    _rn = np.random.RandomState(290)
    # la tercera capa mira más al frente: en tres cuartos, la del lado lejano se vería de canto, como colmillos sueltos
    _bd = [hoja_v(r, p, yr, yp, an, co, nor=(0.30, -0.90, 0.20) if _i >= 15 else (0.45, -0.85, 0.20) if _i in (2, 3, 4) else (0.70, -0.62, 0.20), rnd=_rn, **HOJA_B)
           for _i, (r, p, yr, yp, an, co) in enumerate(_borde_v)]
    _bd += [hoja_v(r, p, yr, yp, an, 0.02, nor=(0.25, -0.93, 0.20), rnd=_rn, **HOJA_B) for r, p, yr, yp, an in (
        ((0.40, 1.46), (0.660, 1.330), -2.02, -1.75, 0.22), ((0.42, 1.34), (0.640, 1.060), -1.92, -1.55, 0.23),
        ((0.40, 1.18), (0.570, 0.880), -1.78, -1.38, 0.23), ((0.36, 1.06), (0.470, 0.760), -1.64, -1.26, 0.22))]
    # relleno de costado: miran hacia fuera, para que desde atrás no se vea el borde como tiras sueltas de canto
    _bd += [hoja_v(r, p, yr, yp, an, 0.02, nor=(0.93, -0.28, 0.20), bomba=0.03, rnd=_rn, **HOJA_B) for r, p, yr, yp, an in (
        ((0.44, 1.60), (0.640, 1.330), -1.90, -1.55, 0.24), ((0.45, 1.46), (0.650, 1.170), -1.84, -1.42, 0.25),
        ((0.44, 1.32), (0.620, 1.010), -1.74, -1.28, 0.25), ((0.41, 1.18), (0.560, 0.880), -1.62, -1.16, 0.24),
        ((0.36, 1.08), (0.470, 0.770), -1.52, -1.08, 0.22))]
    collar += _bd + T.reflejar_mechones(_bd)
    # lomo de la melena: tejas anchas tumbadas hacia atrás, con la cara hacia arriba. Suben poco a poco del centro a los
    # lados, donde las orejas las tapan con la cámara de la lámina (nada de dos crestas de pie: parecían otras orejas)
    _lomo, _rl = [], np.random.RandomState(291)
    for _f, _y0 in enumerate((-1.93, -1.82, -1.71, -1.60, -1.49, -1.38, -1.27)):
        for _x0 in ((0.0, 0.12, 0.24, 0.35, 0.44) if _f % 2 else (0.06, 0.18, 0.30, 0.40)):
            _p, _ = T.rayo(BASE, (_x0, _y0 + _rl.uniform(-0.025, 0.025), 3.6), (0.0, 0.0, -1.0))
            if _p is None or no_oreja(_p):
                continue
            _p, _la, _an = np.array(_p), 0.30 * _rl.uniform(0.88, 1.12), 0.19 * _rl.uniform(0.9, 1.1)
            _top, _sd = 0.05 + 0.05 * min(_x0 / 0.36, 1.0), int(_rl.randint(1e6))
            _gx = _rl.uniform(-0.03, 0.03) + 0.10 * _x0
            for _dz, _e in ((_top, 1.0), (_top * 0.7, 1.0), (_top * 0.4, 1.0), (_top * 0.1, 0.9), (-0.03, 0.85), (-0.05, 0.7), (-0.06, 0.6)):      # la más alta que no asoma
                _b = _p + np.array((_gx, _la * _e, _dz))
                _m = _p + np.array((_gx * 0.4, _la * _e * 0.5, 0.020 + max(_dz, 0.0) * 0.5))
                _h = T.pluma_curva([tuple(_p - np.array((0.0, 0.0, 0.03))), tuple(_m), tuple(_b)], _an * _e, 0.09 * _e,
                                   arriba=(0.9 * _x0, -0.15, 1.0), rnd=np.random.RandomState(_sd), **HOJA_B)
                if _asoma(_h, 0.0) == 0.0 and (_x0 > 0.25 or float((_h['P'][:, 1] * SEN + _h['P'][:, 2] * COS).max()) < 1.965) and not en_pabellon(_h, 0.10, 0.04, 6):
                    _lomo.append(_h)
                    break
    print("LOMO de la melena: %d hojas por lado, punta más alta %.2f" % (len(_lomo), max([float(m["P"][:, 2].max()) for m in _lomo] or [0])), flush=True)
    corona += _lomo + T.reflejar_mechones(_lomo)
    # tupé corto de tres puntas entre las orejas
    _tp3 = [hoja_v((x0, 1.74), (x1, v1), -2.02, -1.96, an, c, nor=(0.0, -0.85, 0.5), bomba=0.02, rnd=_rn, **HOJA_B)
            for x0, x1, v1, an, c in ((-0.11, -0.165, 2.005, 0.15, 0.0), (0.11, 0.150, 1.995, 0.15, 0.0), (0.0, -0.005, 2.03, 0.14, 0.0))]
    tupe += _tp3
    # pechera: hojas largas que caen del cuello hasta la línea de corte, tan ancha como el borde crema de la lámina
    HOJA_P = dict(T.BLANDO, afilado=1.5, panza=0.45, flecos=0, puntas=1, raiz_ancha=0.6, fondo_estria=0.06)
    _pv = [(0.20, 1.24, 0.375, 0.850, -1.98, -1.72, 0.15, 0.03), (0.18, 1.12, 0.310, 0.735, -1.84, -1.50, 0.16, 0.03),
           (0.14, 0.98, 0.205, 0.665, -1.80, -1.38, 0.15, 0.02), (0.05, 0.98, 0.085, 0.640, -1.80, -1.36, 0.15, 0.01),
           (0.20, 1.34, 0.360, 0.980, -2.05, -1.88, 0.14, 0.03), (0.15, 1.18, 0.265, 0.825, -2.00, -1.68, 0.14, 0.02),
           (0.09, 1.10, 0.140, 0.780, -1.98, -1.62, 0.14, 0.01)]
    _pb = [hoja_v((x0, v0), (x1, v1), yr, yp, an, co, nor=(0.35, -0.9, 0.1), rnd=_rn, **HOJA_P) for x0, v0, x1, v1, yr, yp, an, co in _pv]
    _pr = [hoja_v((x0, 0.98), (x1, v1), -1.62, -1.24, 0.17, 0.0, nor=(0.25, -0.95, 0.1), rnd=_rn, **HOJA_P)      # fondo de las muescas
           for x0, x1, v1 in ((0.04, 0.045, 0.58), (0.13, 0.155, 0.635), (0.20, 0.250, 0.605))]
    barba += _pb + T.reflejar_mechones(_pb) + _pr + T.reflejar_mechones(_pr)
    barba += [hoja_v((0.0, 1.06), (0.005, 0.70), -1.95, -1.55, 0.15, 0.0, nor=(0.0, -0.95, 0.1), rnd=_rn, **HOJA_P)]
    penacho = penacho_oreja()
print("PLUMAS melena %d, tupe+frente %d, nuca+halo %d, pechera %d, penacho %d, mejillas %d" % (
    len(melena), len(tupe) + len(frente_m), len(corona) + len(halo), len(pechera) + len(barba), len(penacho), len(mejillas)), flush=True)


TONO_CUERPO = 0.95                                     # teja de la lámina, apenas oscurecido (dirección R5)


def pintar_pelo(ob, lista, semilla=1, rojo=False, luz=1.0, alto=False):
    """Rojo del cuerpo o crema según dónde nace y dónde acaba cada mechón."""
    rnd = np.random.RandomState(semilla)
    n = len(lista)
    P0, _ = T.raices(lista)
    wr = (peso_crema(P0)[:, None] >= 0.5).astype(np.float64)      # el color lo decide la raíz: mechón entero
    if rojo:
        wr = wr * 0.0
    wp = wr
    r = (T.hex_rgb("teja") * TONO_CUERPO * luz)[None, :] * (1.0 + rnd.uniform(-0.05, 0.05, (n, 1)))
    if alto:                                                       # lo alto de la melena, ×0,85 como el cuerpo
        r = r * (1.0 - 0.15 * T.suave(P0[:, 2], 2.45, 2.70))[:, None]
    var = 1 + rnd.uniform(-0.04, 0.04, (n, 1))
    crema, sombra = T.hex_rgb(CREMA)[None, :], T.hex_rgb("crema_sombra")[None, :]
    raiz = (r * 0.90) * (1 - wr) + ((crema * 0.35 + sombra * 0.65) * var) * wr
    punta = T.mezclar(r, "p_ocre", 0.12) * (1 - wp) + ((crema * 0.6 + sombra * 0.4) * var) * wp
    T.pintar_mechones(ob, lista, raiz=raiz.astype(np.float32), punta=punta.astype(np.float32), sombra_raiz=0.45,
                      veta=0.14, lomo=0.05)


def pintar_crema(ob, lista, semilla=5, punta_clara=0.6):
    var = 1 + np.random.RandomState(semilla).uniform(-0.04, 0.04, (len(lista), 1))
    crema, sombra = T.hex_rgb(CREMA)[None, :], T.hex_rgb("crema_sombra")[None, :]
    T.pintar_mechones(ob, lista, raiz=((crema * 0.35 + sombra * 0.65) * var).astype(np.float32),
                      punta=((crema * punta_clara + sombra * (1 - punta_clara)) * var).astype(np.float32), sombra_raiz=0.42,
                      veta=0.12, lomo=0.05)


# el relieve se talla DESPUÉS de sembrar: los mechones se acuestan sobre la piel lisa, no sobre los surcos
# Los mechones ya están sembrados sobre la cabeza entera (boca cerrada). Ahora se rehace la piel en dos piezas que
# cierran una contra otra por la línea de la boca: la cabeza (con la bóveda vaciada) y la mandíbula inferior.
with T.cronometro("cabeza y mandíbula separadas"):
    bpy.data.objects.remove(BASE, do_unlink=True)
    BASE = T.malla_sdf("Cabeza_base", d_cabeza, (-0.75, -3.05, 1.25), (0.75, -0.85, 3.36), voxel=0.0075, suavizar=2)
    MAND = T.malla_sdf("Cabeza_mandibula", d_mandibula, (-0.70, -3.02, 1.45), (0.70, -2.20, 2.20), voxel=0.005, suavizar=2)
    BOCA_A = T.malla_sdf("_dientes_arriba", d_dientes_arriba, (-0.14, -2.98, 1.92), (0.14, -2.50, 2.14), voxel=0.0022, suavizar=1)
    BOCA_B = T.malla_sdf("_boca_abajo", lambda p: np.minimum(d_dientes_abajo(p), d_lengua(p)),
                         (-0.14, -2.98, 1.92), (0.14, -2.50, 2.14), voxel=0.0022, suavizar=1)
    atr_float(BOCA_A, "mandibula", np.zeros(len(BOCA_A.data.vertices)))
    atr_float(BOCA_B, "mandibula", np.ones(len(BOCA_B.data.vertices)))
    BOCA = T.juntar("Cabeza_boca", [BOCA_A, BOCA_B])
    PIEL = {}
    for _ob in (BASE, MAND):
        _co, _no = T._verts(_ob)
        _d = d_todo(_co)
        _dz = _co[:, 2] - zs_boca(_co[:, 0], _co[:, 1]).astype(np.float32)
        _corte = np.where(_co[:, 1] < MAND_FIN + 0.012, np.minimum(np.abs(_dz), np.where(_dz < 0.01, np.abs(_co[:, 1] - MAND_FIN), 1.0)), 1.0)
        _g = np.stack([d_todo(_co + f32(e)) - d_todo(_co - f32(e)) for e in ((0.002, 0, 0), (0, 0.002, 0), (0, 0, 0.002))], axis=1)
        _g = _g / np.maximum(np.linalg.norm(_g, axis=1, keepdims=True), 1e-9)
        # el borde del corte, sobre la piel exacta de la cabeza entera: sin dientes de sierra ni escalón en la junta
        _m = (T.suave(_d, -0.003, -0.007) < 0.5) & (_corte < 0.02)
        if _m.any():
            _c = _co[_m].copy()
            for _ in range(3):
                _dd = d_todo(_c)
                _gg = np.stack([d_todo(_c + f32(e)) - d_todo(_c - f32(e)) for e in ((0.002, 0, 0), (0, 0.002, 0), (0, 0, 0.002))], axis=1) / 0.004
                _c = _c - _gg * (_dd / np.maximum((_gg * _gg).sum(axis=1), 1e-6))[:, None]
            _mov = np.linalg.norm(_c - _co[_m], axis=1)
            _ok = _mov < 0.010
            _co2 = _co.copy()
            _idx = np.where(_m)[0][_ok]
            _co2[_idx] = _c[_ok]
            # y el filo del labio, exactamente sobre la línea de cierre (la malla lo dejaba en escalera)
            _sg = 1.0 if _ob.name == "Cabeza_mandibula" else -1.0
            _dz2 = _co2[:, 2] - zs_boca(_co2[:, 0], _co2[:, 1]).astype(np.float32)
            _f = np.zeros(len(_co2), bool)
            _f[_idx] = True
            _f &= (_co2[:, 1] < MAND_FIN - 0.01) & ((_sg * SOLAPE - _dz2) * _sg < 0.0045) & ((_sg * SOLAPE - _dz2) * _sg > -0.002)
            _c = _co2[_f].copy()
            for _ in range(3):
                _c[:, 2] = zs_boca(_c[:, 0], _c[:, 1]) + _sg * SOLAPE
                _dd = d_todo(_c)
                _gg = np.stack([d_todo(_c + f32(e)) - d_todo(_c - f32(e)) for e in ((0.002, 0, 0), (0, 0.002, 0))], axis=1) / 0.004
                _c[:, :2] -= _gg * (_dd / np.maximum((_gg * _gg).sum(axis=1), 1e-6))[:, None]
            _c[:, 2] = zs_boca(_c[:, 0], _c[:, 1]) + _sg * SOLAPE
            _bien = np.linalg.norm(_c - _co2[_f], axis=1) < 0.016
            _fi = np.where(_f)[0][_bien]
            _co2[_fi] = _c[_bien]
            print("FILO", _ob.name, len(_fi), "de", int(_f.sum()), flush=True)
            _ob.data.vertices.foreach_set("co", _co2.astype(np.float32).ravel())
            _ob.data.update()
            print("JUNTA", _ob.name, "vértices del borde llevados a la piel:", len(_idx), "máx %.4f" % float(_mov[_ok].max() if _ok.any() else 0), flush=True)
        PIEL[_ob.name] = dict(interior=T.suave(_d, -0.003, -0.007).astype(np.float32), corte=_corte.astype(np.float32), grad=_g.astype(np.float32))


def donde_de(ob):
    k = PIEL[ob.name]
    return lambda co, no: donde_relieve(co, no) * (1.0 - k["interior"]) * T.suave(k["corte"], 0.004, 0.014)


def color_de(ob):
    k = PIEL[ob.name]

    def f(co, no):
        c = color_base(co, no, ob)
        c = c * (1 - k["interior"][:, None]) + color_dentro(co) * k["interior"][:, None]
        # la línea de la boca: también en las caras del corte que asoman en el pliegue
        y = co[:, 1]
        dz = np.abs(co[:, 2] - zs_boca(co[:, 0], y).astype(np.float32))
        lin = T.suave(dz, 0.0068, 0.0020) * T.suave(y, -2.472, -2.495) * np.maximum(np.maximum(T.suave(y, -2.78, -2.70), T.suave(np.abs(co[:, 0]), 0.075, 0.050)), 0.22)
        return T.mezclar(c, "#3e2417", lin * 0.92)
    return f


with T.cronometro("relieve de pelo corto"):
    for _ob in (BASE, MAND):
        T.relieve_pelo(_ob, flujo_piel, tam=0.12 if BORRADOR else tam_relieve, profundidad=hondo_relieve, donde=donde_de(_ob),
                       veta=0.45, azar_ang=12, oscurecer=0.14, tono=0.06, semilla=4)

with T.cronometro("mallar y pintar mechones"):
    o1 = T.mechones("_melena", melena + corona + pechera)
    pintar_pelo(o1, melena + corona + pechera, alto=True)
    o2 = T.mechones("_halo", halo + collar)
    pintar_pelo(o2, halo + collar, 9, rojo=True, luz=1.05)
    o2b = T.mechones("_collar_ocre", collar_ocre)
    _tjc = T.hex_rgb("teja") * TONO_CUERPO
    _occ = T.mezclar(_tjc[None, :], "p_ocre", 0.85)[0] * 0.42 + T.hex_rgb(CREMA) * 0.58
    T.pintar_mechones(o2b, collar_ocre, raiz=np.tile(_tjc * 0.55 + _occ * 0.45, (len(collar_ocre), 1)).astype(np.float32),
                      punta=np.tile(_occ, (len(collar_ocre), 1)).astype(np.float32), sombra_raiz=0.30, veta=0.14, lomo=0.05)
    o3 = T.mechones("_mejillas", mejillas + barba + corona_baja)       # la barba es crema nazca donde nazca
    pintar_crema(o3, mejillas + barba + corona_baja)
    _l3 = mejillas + barba + corona_baja             # los mechones que nacen en la mandíbula se mueven con ella
    _r3 = np.asarray(T.raices(_l3)[0], np.float32)
    _en = (_r3[:, 1] < MAND_FIN) & (_r3[:, 2] < zs_boca(_r3[:, 0], _r3[:, 1]) + 0.01)
    _w3 = np.where(_en, peso_mandibula(_r3), 0.0).astype(np.float32)
    _a = o3.data.attributes.get("mechon_i")
    _id = np.empty(len(_a.data), np.int32 if _a.data_type == "INT" else np.float32)
    _a.data.foreach_get("value", _id)
    _id = np.round(_id).astype(int)
    print("BARBA_MANDIBULA ids", int(_id.min()), int(_id.max()), "de", len(_l3), "con peso", int((_w3 > 0).sum()), np.round(_w3[_w3 > 0], 2), flush=True)
    atr_float(o3, "mandibula", _w3[np.clip(_id, 0, len(_l3) - 1)])
    ob_sil = T.juntar("Cabeza_mechones_silueta", [o1, o2, o2b, o3])
    ob_a = T.mechones("_tupe", tupe)
    pintar_pelo(ob_a, tupe, 2, rojo=True)
    _rc, _tj = T.hex_rgb("rojo_cara"), T.hex_rgb("teja") * TONO_CUERPO
    _oc, _cj = np.array(OCRE_C), T.hex_rgb("ceja")
    ocre_m = []                                      # no fundían: queda la franja pintada, de borde peludo
    _grupos = [(frente_m, _rc, _tj), (frente_pelo, _rc, _rc * 0.80), (sien_m, _rc, _tj), (ocre_m, _oc * 0.55 + _rc * 0.45, _oc * 0.97), (ceja_m, _cj, _cj * 0.6 + _tj * 0.4)]
    _todos = [m for l, _, _ in _grupos for m in l]
    ob_f = T.mechones("_frente", _todos)
    cf = np.concatenate([np.tile(a, (len(l), 1)) for l, a, _ in _grupos if len(l)]).astype(np.float32)
    ct = np.concatenate([np.tile(b, (len(l), 1)) for l, _, b in _grupos if len(l)]).astype(np.float32)
    T.pintar_mechones(ob_f, _todos, raiz=cf, punta=ct, sombra_raiz=0.08, veta=0.12, lomo=0.04)
    ob_b = T.mechones("_penacho", penacho)
    pintar_crema(ob_b, penacho, 7, punta_clara=0.70)
    ob_rel = T.juntar("Cabeza_mechones_relieve", [ob_a, ob_f, ob_b])

if DEPURA:
    def _plano(ob, grupos):
        cols = np.concatenate([np.tile(np.array(c, np.float32), (len(l), 1)) for l, c in grupos if len(l)])
        lista = [m for l, _ in grupos for m in l]
        T.pintar_mechones(ob, lista, raiz=cols, punta=cols, sombra_raiz=0.0, veta=0.0, lomo=0.0)
    o1 = T.mechones("_d1", melena + corona + pechera)
    _plano(o1, [(melena, (0, 1, 0)), (corona, (0, 0, 1)), (pechera, (1, 1, 0))])
    o2 = T.mechones("_d2", halo)
    _plano(o2, [(halo, (1, 0, 1))])
    o3 = T.mechones("_d3", mejillas + barba)
    _plano(o3, [(mejillas, (0, 1, 1)), (barba, (0.4, 1, 0.7))])      # (corona_baja no sale en este modo)
    o4 = T.mechones("_d4", tupe + frente_m + penacho)
    _plano(o4, [(tupe, (1, 1, 1)), (frente_m, (0, 0, 0)), (penacho, (1, 0.5, 0))])      # (frente_pelo, ocre_m, ceja_m no salen)
    for ob in (ob_sil, ob_rel):
        ob.hide_render = True
    for ob in (o1, o2, o3, o4):
        T.poner(ob, T.material())

with T.cronometro("color"):
    T.pintar(BASE, color_de(BASE))
    T.pintar(MAND, color_de(MAND))
    T.pintar(BOCA, color_boca)
    T.poner(BOCA, T.material("Boca", None, rugosidad=0.45, especular=0.3, vetas=0.0, ao=0.3, pelo_fino=0.0, relieve_fino=0.0))
    T.pintar(OJOS, color_ojos)
    T.poner(OJOS, T.material_ojos())
    _b = T.material_ojos().node_tree.nodes.get("Principled BSDF")      # menos espejo: de perfil reflejaba el fondo como una losa gris
    if _b is not None:
        _b.inputs["Roughness"].default_value = 0.5
    for ob in (BASE, ob_sil, ob_rel):
        T.poner(ob, T.material())

tris = 0
atr_float(BASE, "mandibula", np.zeros(len(BASE.data.vertices)))
atr_float(MAND, "mandibula", peso_mandibula(T._verts(MAND)[0]))
for _ob in (ob_sil, ob_rel, OJOS):
    if _ob.data.attributes.get("mandibula") is None:
        atr_float(_ob, "mandibula", np.zeros(len(_ob.data.vertices)))
# normales del borde del corte: las de la cabeza entera, para que con la boca cerrada no se vea la junta
for _ob in (BASE, MAND):
    k = PIEL[_ob.name]
    _co, _no = T._verts(_ob)
    _w = (T.suave(k["corte"], 0.014, 0.005) * (1.0 - k["interior"]))[:, None]
    _n = _no * (1 - _w) + k["grad"] * _w
    _n = _n / np.maximum(np.linalg.norm(_n, axis=1, keepdims=True), 1e-9)
    _ob.data.normals_split_custom_set_from_vertices([tuple(float(c) for c in v) for v in _n])
_w = T._atr_float(ob_sil, "mandibula")
print("MANDIBULA eje", MAND_EJE.tolist(), "vértices con peso en la silueta", int((_w > 0).sum()), flush=True)
_cm = T._verts(MAND)[0]
_i = int(np.argmin(_cm[:, 1] + 4.0 * np.abs(_cm[:, 0])))
MENTON = [0.0, round(float(_cm[_i, 1]), 3), round(float(_cm[_i, 2]), 3)]
print("MENTON", MENTON, flush=True)
for ob in (BASE, MAND, BOCA, OJOS, ob_sil, ob_rel):
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    tris += n
    print("REVISAR", ob.name, T.revisar(ob, avisar=False), "tris", n, flush=True)
print("TRIANGULOS", tris, flush=True)
_cb = T._verts(BOCA)[0]
_fb = d_todo(_cb)
print("BOCA_FUERA vértices de dientes/lengua a menos de 2 mm de la piel o fuera:", int((_fb > -0.002).sum()), "máx %.4f" % float(_fb.max()), flush=True)

T.guardar_parte("cabeza")


# ------------------------------------------------------------------ capturas
def junto(salida, caja, objetivo, azimut, ancho, escala, contorno=False):
    """Recorte de la lámina (px x0,y0,x1,y1) junto a una vista ortográfica del modelo del mismo tamaño."""
    x0, y0, x1, y1 = caja
    w, h = round((x1 - x0) * escala), round((y1 - y0) * escala)
    mod = T.render_libre(objetivo, azimut, 0, ancho, w, h)
    ref = T.escalar(T.lamina()[y0:y1, x0:x1], w, h)
    if contorno:                                   # contorno de la lámina (vista lado) en azul sobre el modelo
        import os
        X0, Y0, X1, Y1 = T.VISTAS["lado"]
        m = T.cargar(os.path.join(T.recortes.REF, "lado_mascara.png"))[:, :, :1]
        H, W = m.shape[:2]
        r0, r1 = int((y0 - Y0) / (Y1 - Y0) * H), int((y1 - Y0) / (Y1 - Y0) * H)
        c0, c1 = int((x0 - X0) / (X1 - X0) * W), int((x1 - X0) / (X1 - X0) * W)
        ml = T.escalar(m[max(r0, 0):r1, max(c0, 0):c1], w, h)[:, :, 0] > 0.5
        dentro = ml.copy()
        for d in (1, 2, 3):
            dentro &= np.roll(ml, d, 0) & np.roll(ml, -d, 0) & np.roll(ml, d, 1) & np.roll(ml, -d, 1)
        mod = np.array(mod[:, :, :3], np.float32)
        mod[ml & ~dentro] = (0.0, 0.55, 1.0)
        print("CONTORNO caja", caja, "vista", (X0, Y0, X1, Y1), "mascara", (H, W), flush=True)
    T.guardar(T._ruta(salida), np.concatenate([ref, np.full((h, 8, 3), 0.25, np.float32), mod], axis=1))


with T.cronometro("capturas"):
    T.comparar("frente", "cabeza_frente")
    Y, Z = T.lado((978 + 1170) / 2, (5 + 185) / 2)
    junto("cabeza_perfil", (978, 5, 1170, 185), (0, Y, Z), 90, 192 * T.K, 4)
    # la mirada, a tamaño grande: ojos y cejas de la lámina junto a los del modelo
    junto("cabeza_mirada", (72, 748, 298, 848), (0.0, -2.6, OJO[2] + 0.045), 0, 226 * T.K_CARA, 6)
    T.hoja("cabeza_hoja", objetivo=(0, -1.95, 2.15), ancho=3.0,
           vistas=((40, 12), (140, 14), (55, 38), (180, 12), (0, 35), (20, -15)), w=760, h=640)
    T.render_libre((0, -2.35, 2.40), 28, 6, 1.6, 1000, 900, "cabeza_cara")
    # primeros planos del hocico junto al recorte de la lámina: frente, tres cuartos (misma lámina de frente) y perfil
    caja_f = (117, 800, 259, 930)
    cz = 2.07 + (889 - 865) * T.K_CARA
    junto("cabeza_hocico_frente", caja_f, (0.0, -2.75, cz), 0, 142 * T.K_CARA, 6)
    junto("cabeza_hocico_34", caja_f, (0.0, -2.75, cz), 35, 142 * T.K_CARA, 6)
    xa, ya = T.a_lado(-3.02, 2.50)
    xb, yb = T.a_lado(-2.38, 1.86)
    caja_p = (int(round(xa)), int(round(ya)), int(round(xb)), int(round(yb)))
    Yh, Zh = T.lado((caja_p[0] + caja_p[2]) / 2, (caja_p[1] + caja_p[3]) / 2)
    junto("cabeza_hocico_perfil", caja_p, (0, Yh, Zh), 90, (caja_p[2] - caja_p[0]) * T.K, 16, contorno=True)
    if TODAS:
        for v in ("lado", "tres_cuartos_detras", "tres_cuartos_delante", "juego", "juego_detras", "frente_cuerpo"):
            T.comparar(v, "cabeza_" + v.replace("tres_cuartos", "34"))

# ------------------------------------------------------------------ marcas de la lámina sobre el modelo (R23)
def _de(origen, esc, pts):
    return [(origen[0] + x / esc, origen[1] + y / esc) for x, y in pts]


# cabeza de frente («Acecho»), en píxeles de la lámina; leídas a mano sobre recortes con rejilla (modo «rejilla»)
MF = {
    "ojo_i": _de((126, 786), 36.0, [(470, 400), (440, 620), (470, 820), (560, 1000), (700, 1130), (860, 1215), (1050, 1235),
                                    (1250, 1200), (1390, 1110), (1440, 1010), (1380, 940), (1200, 740), (1000, 560),
                                    (800, 470), (600, 410), (470, 400)]),
    "ojo_d": _de((212, 786), 36.0, [(1330, 400), (1355, 620), (1325, 820), (1240, 1000), (1100, 1130), (940, 1215), (750, 1235),
                                    (550, 1200), (410, 1110), (365, 1010), (425, 940), (600, 740), (800, 560),
                                    (1000, 470), (1200, 410), (1330, 400)]),
    "pupila_i": (153.1, 806.6), "pupila_d": (234.2, 806.0),
    "ceja_i": [(110.0, 787.5), (130.0, 793.1), (147.5, 798.1)], "ceja_d": [(277.3, 787.5), (257.3, 793.1), (239.8, 798.1)],
    "ceja_alta_i": [(110.0, 775.0), (130.0, 782.5), (147.5, 793.75)],
    "trufa": (196.25, 887.5), "boca": (195.5, 905.0), "comisura_i": (175.0, 904.0), "comisura_d": (216.0, 904.0),
    "punta_i": (83.75, 618.5), "punta_d": (290.0, 618.5),
    "oreja_dentro_i": (150.0, 689.0), "oreja_dentro_d": (228.75, 681.5),
    "oreja_fuera_i": (68.75, 734.0), "oreja_fuera_d": (306.0, 731.5),
    # R26: mitad inferior. Silueta del collar rojo (de la altura del ojo hacia abajo, hasta donde se difumina),
    # borde crema/rojo de las mejillas (tres escalones) que baja a la pechera
    "collar_i": [(28.8, 805.3), (22.5, 854.0), (37.0, 886.5), (40.0, 910.3), (75.0, 947.8), (100.0, 970.3)],
    "collar_d": [(342.5, 814.0), (341.3, 856.5), (336.3, 879.0), (316.3, 919.0), (290.0, 950.3), (265.0, 971.5)],
    "crema_i": [(132.5, 814.0), (75.0, 840.3), (98.8, 851.5), (96.3, 865.3), (112.5, 879.0), (110.0, 924.0), (130.0, 936.5), (155.0, 964.0)],
    "crema_d": [(267.5, 814.0), (302.5, 841.5), (283.8, 854.0), (286.3, 876.5), (270.0, 880.3), (272.5, 920.3), (255.0, 939.0), (235.0, 964.0)],
}
# cabeza de la vista de lado
ML = {
    "ojo": _de((1000, 50), 30.0, [(590, 885), (640, 760), (760, 690), (900, 695), (880, 800), (800, 880), (590, 885)]),
    "amarillo": (1026.0, 76.3), "ojo_centro": (1024.8, 76.3),
    "ceja": [(1030.0, 71.7), (1040.0, 70.3), (1050.0, 70.0)],
    "trufa": (992.9, 95.7), "comisura": (1026.5, 94.3), "boca_delante": (1001.0, 103.0),
    "linea_alta": [(993.6, 91.4), (1003.6, 84.3), (1011.4, 77.9), (1014.3, 68.6), (1020.0, 62.9), (1025.7, 57.1), (1030.0, 52.9)],
    "punta": (1045.0, 8.9), "punta_lejana": (1031.0, 12.9), "oreja_delante": (1040.7, 56.4), "oreja_detras": (1069.0, 45.7),
}


def _cruz(im, x, y, col, r=9, g=1):
    h, w = im.shape[:2]
    x, y = int(round(x)), int(round(y))
    for d in range(-r, r + 1):
        for k in range(-g, g + 1):
            if 0 <= y + k < h and 0 <= x + d < w:
                im[y + k, x + d] = col
            if 0 <= y + d < h and 0 <= x + k < w:
                im[y + d, x + k] = col


def _poli(im, pts, col, g=1):
    h, w = im.shape[:2]
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for t in np.linspace(0, 1, n + 1):
            x, y = int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t))
            if not (0 <= x < w and 0 <= y < h):
                continue
            im[max(y - g, 0):min(y + g + 1, h), max(x - g, 0):min(x + g + 1, w)] = col


def _pintar_marcas(im, marcas, caja, esc):
    x0, y0 = caja[0], caja[1]
    P = lambda p: ((p[0] - x0) * esc, (p[1] - y0) * esc)
    for k, v in marcas.items():
        if isinstance(v, list):
            _poli(im, [P(p) for p in v], (0.0, 1.0, 0.2) if k.startswith("ojo") else (0.0, 0.9, 1.0), 1)
        else:
            _cruz(im, *P(v), (1.0, 0.0, 1.0) if "pupila" in k or k in ("amarillo", "ojo_centro") else (0.0, 0.4, 1.0))
    return im


INCL_FIJA = None


def _proy(p, e):
    """Punto 3D -> (x, v) de pantalla con la cámara de frente elevada e grados (cabeza inclinada e hacia abajo)."""
    p = np.asarray(p, np.float64)
    return p[..., 0], p[..., 1] * math.sin(math.radians(e)) + p[..., 2] * math.cos(math.radians(e))


with T.cronometro("marcas de la lámina"):
    _cb = T._verts(BASE)[0]
    _i = int(np.argmax(_cb[:, 2] + 0.0 * _cb[:, 0] - 100.0 * (_cb[:, 0] < 0)))
    PUNTA = _cb[_i].astype(np.float64)
    M3 = {"punta_i": PUNTA * (-1, 1, 1), "punta_d": PUNTA, "trufa": np.array((0.0, -2.935, 2.068)),
          "boca": np.array((0.0, -2.935, float(z_boca(-2.935)))),
          "pupila_d": PUPILA, "pupila_i": PUPILA * (-1, 1, 1)}
    mejor = None
    for e in np.arange(0.0, 40.01, 1.0):
        A, B = [], []
        for k, p3 in M3.items():
            x, v = _proy(p3, e)
            px, py = MF[k]
            A += [[x, 1, 0], [-v, 0, 1]]
            B += [px, py]
        A, B = np.array(A), np.array(B)
        sol, *_ = np.linalg.lstsq(A, B, rcond=None)
        res = float(np.sqrt(np.mean((A @ sol - B) ** 2)))
        if int(e) % 5 == 0:
            print("INCLINACION %4.1f  px/unidad %.1f  residuo %.2f px" % (e, sol[0], res), flush=True)
        if mejor is None or res < mejor[0]:
            mejor = (res, float(e), sol)
    _res, INCL, (_s, _x0, _v0) = mejor
    INCL_MIN = INCL
    if INCL_FIJA is not None:                      # la que además casa el ojo de la vista de lado (ver informe)
        INCL = INCL_FIJA
        A, B = [], []
        for k, p3 in M3.items():
            x, v = _proy(p3, INCL)
            A += [[x, 1, 0], [-v, 0, 1]]
            B += list(MF[k])
        A, B = np.array(A), np.array(B)
        (_s, _x0, _v0), *_ = np.linalg.lstsq(A, B, rcond=None)
        print("INCLINACION usada %.1f (mínimo del ajuste %.1f), residuo %.2f px" % (INCL, INCL_MIN, float(np.sqrt(np.mean((A @ np.array((_s, _x0, _v0)) - B) ** 2)))), flush=True)
    print("INCLINACION origen %.2f %.2f" % (_x0, _v0), flush=True)
    print("INCLINACION hallada %.1f grados, %.1f px/unidad (a nivel serían %.1f), residuo %.2f px" % (INCL, _s, 1 / T.K_CARA, _res), flush=True)

    def a_lamina_frente(p3):
        x, v = _proy(p3, INCL)
        return np.array((_x0 + _s * x, _v0 - _s * v))

    for nombre, ojo in (("R22", OJO_R22), ("ahora", OJO)):
        pup = PUPILA
        if nombre == "R22":
            pup = np.array((0.175, -2.582, 2.310))
        dpx = a_lamina_frente(pup) - np.array(MF["pupila_d"])
        dpi = a_lamina_frente(pup * (-1, 1, 1)) - np.array(MF["pupila_i"])
        d = (dpx * (1, 1) + dpi * (-1, 1)) / 2 / _s            # medio de los dos ojos: (hacia fuera, hacia abajo) en unidades
        yl, zl_ = T.lado(*ML["amarillo"])
        print("OJO %s pupila %s | frente_lamina: fuera %+.3f, abajo %+.3f | perfil: delante %+.3f, arriba %+.3f" % (
            nombre, np.round(pup, 3), d[0], d[1], yl - pup[1], pup[2] - zl_), flush=True)

    # R24: oreja, línea superior del cráneo y ancho de la caña, contra las marcas
    yl, zl_ = T.lado(*ML["punta"])
    print("OREJA punta %s | perfil: detrás %+.3f, arriba %+.3f" % (np.round(PUNTA, 3), PUNTA[1] - yl, PUNTA[2] - zl_), flush=True)
    _or = _cb[(_cb[:, 0] > 0.1) & (np.abs(_cb[:, 2] - 2.72) < 0.03) & (_oreja_fuera(_cb) < 0.012)]
    print("OREJA ancho de perfil a z 2.69: %.3f (lámina %.3f)" % (float(_or[:, 1].max() - _or[:, 1].min()),
          T.lado(*ML["oreja_detras"])[0] - T.lado(*ML["oreja_delante"])[0]), flush=True)
    _txt = []
    for px, py in ML["linea_alta"]:
        yl, zl_ = T.lado(px, py)
        _m = (np.abs(_cb[:, 1] - yl) < 0.012) & (np.abs(_cb[:, 0]) < 0.30)
        _txt.append("%+.3f" % (float(_cb[_m, 2].max()) - zl_))
    print("LINEA_ALTA piel menos lámina, de trufa a oreja: " + " ".join(_txt), flush=True)
    _zl = float(np.interp(-2.70, [-2.96, -2.55], [2.042, 2.268]))
    _m = (np.abs(_cb[:, 1] + 2.70) < 0.012) & (_cb[:, 2] > _zl) & (_cb[:, 0] > 0)
    print("CANA semiancho rojo a media caña %.3f; entre pupilas %.3f; razón %.2f (lámina 0.55)" % (
        float(_cb[_m, 0].max()), 2 * PUPILA[0], float(_cb[_m, 0].max()) / PUPILA[0]), flush=True)

    # R26: pelaje inferior. Medido sobre los ejes de los mechones proyectados con la cámara de la lámina (sin oclusión)
    def _lam(lista):
        if not lista:
            return np.zeros((0, 3))
        P = np.concatenate([np.asarray(m["P"], np.float64) for m in lista])
        x, v = _proy(P, INCL)
        return np.stack([np.abs(x), _v0 - _s * v, P[:, 2]], axis=1)
    _g = globals()
    _rj = _lam(melena + corona + halo + _g.get("collar", []) + _g.get("collar_ocre", []))
    _cr = _lam(pechera + barba)
    _f = lambda a, lo, hi: float(a[(a[:, 1] >= lo) & (a[:, 1] < hi), 0].max()) if np.any((a[:, 1] >= lo) & (a[:, 1] < hi)) else 0.0
    print("COLLAR semiancho rojo: a la altura de la boca (py 840-900) %.2f (lámina 0.82 izq / 0.69 der); bajo (py 935-955) %.2f (lámina 0.57 / 0.44); "
          "rojo más bajo con |x|>0.25: py %.0f (lámina >=970, se difumina)" % (
              _f(_rj, 840, 900), _f(_rj, 935, 955), float(_rj[_rj[:, 0] > 0.25, 1].max())), flush=True)
    print("PECHERA semiancho crema: py 925-945 %.2f (lámina 0.31 / 0.28); py 955-970 %.2f (lámina 0.19)" % (_f(_cr, 925, 945), _f(_cr, 955, 970)), flush=True)
    _an, _tx = [], []
    for m in mejillas:
        (x0_, v0_), (x1_, v1_) = [_proy(np.asarray(m["P"][k], np.float64), INCL) for k in (0, -1)]
        _an.append(math.degrees(math.atan2(v0_ - v1_, abs(x1_) - abs(x0_))))
        _tx.append(abs(float(x1_)))
    _an = np.array(_an)
    print("MEJILLA ángulo bajo la horizontal (raíz→punta, en la vista de la lámina): mediana %.0f, de %.0f a %.0f (lámina 25 arriba, ~40 medio, ~60 abajo); "
          "punta más afuera %.2f (lámina 0.57 / 0.50)" % (float(np.median(_an)), float(_an.min()), float(_an.max()), max(_tx)), flush=True)

    caja, esc = (15, 614, 355, 985), 4
    w, h = (caja[2] - caja[0]) * esc, (caja[3] - caja[1]) * esc
    xc, vc = ((caja[0] + caja[2]) / 2 - _x0) / _s, (_v0 - (caja[1] + caja[3]) / 2) / _s
    yt = -2.5
    zt = (vc - yt * math.sin(math.radians(INCL))) / math.cos(math.radians(INCL))
    mod = np.array(T.render_libre((xc, yt, zt), 0, INCL, (caja[2] - caja[0]) / _s, w, h)[:, :, :3], np.float32)
    ref = np.array(T.escalar(T.lamina()[caja[1]:caja[3], caja[0]:caja[2]], w, h)[:, :, :3], np.float32)
    T.guardar(T._ruta("cabeza_marcas_frente"), np.concatenate([_pintar_marcas(ref, MF, caja, esc), np.full((h, 8, 3), 0.25, np.float32),
                                                             _pintar_marcas(mod, MF, caja, esc)], axis=1))
    # R29: silueta completa con la cámara de la lámina (19°): contorno, diferencias, IoU y semianchos
    _rgba = T._render(np.array((xc, yt, zt)) + T._direccion(0, INCL) * 30, 0, INCL, w, h, ortho=(caja[2] - caja[0]) / _s)
    _mm = _rgba[:, :, 3] > 0.5
    _ml = T.escalar(T.cargar(os.path.join(T.recortes.REF, "cabeza_acecho_mascara.png"))[:, :, :1], w, h)[:, :, 0] > 0.5
    _corte = 343 * esc                               # por debajo la lámina se difumina: no cuenta
    _val = np.zeros_like(_ml); _val[:_corte] = True
    _iou = float((_ml & _mm & _val).sum()) / max(float(((_ml | _mm) & _val).sum()), 1.0)
    def _borde(m, n=3):
        d = m.copy()
        for k in range(1, n + 1):
            d &= np.roll(m, k, 0) & np.roll(m, -k, 0) & np.roll(m, k, 1) & np.roll(m, -k, 1)
        return m & ~d
    _sup = mod.copy(); _sup[_borde(_ml)] = (0.55, 0.05, 1.0)
    _gris = (mod.mean(axis=2, keepdims=True) * 0.35 + 0.60) * np.ones(3, np.float32)
    _dif = np.where(_mm[:, :, None], _gris, np.float32(0.97) * np.ones_like(mod)).astype(np.float32)
    _falta, _sobra = _ml & ~_mm & _val, _mm & ~_ml & _val
    _dif[_falta] = (0.05, 0.35, 1.0)                 # lámina sí, modelo no: azul (falta)
    _dif[_sobra] = (1.0, 0.10, 0.65)                 # modelo sí, lámina no: magenta (sobra)
    _dif[_borde(_ml, 1)] = (0.0, 0.0, 0.0)
    _dif[_corte:_corte + 2] = (0.3, 0.3, 0.3)
    T.guardar(T._ruta("cabeza_silueta_dif"), np.concatenate([_sup, np.full((h, 8, 3), 0.25, np.float32), _dif], axis=1))
    print("SILUETA IoU con la cámara de la lámina (%.1f grados, hasta el corte del difuminado): %.3f" % (INCL, _iou), flush=True)
    _cx = (_x0 - caja[0]) * esc
    _f0 = int(np.argmax(_ml.any(axis=1)))
    print("SILUETA semiancho por franjas de 5 %% de altura (0 %% = punta de oreja, 100 %% = corte); lámina izq/der | modelo izq/der | modelo-lámina", flush=True)
    for _k in range(20):
        _a, _b = _f0 + (_corte - _f0) * _k // 20, _f0 + (_corte - _f0) * (_k + 1) // 20
        _r = []
        for _m in (_ml, _mm):
            _c = np.nonzero(_m[_a:_b].any(axis=0))[0]
            _r += [(_cx - _c.min()) / (_s * esc), (_c.max() - _cx) / (_s * esc)] if len(_c) else [0.0, 0.0]
        print("SILUETA %3d-%3d %%  py %3.0f  lam %.2f / %.2f | mod %.2f / %.2f | dif %+.2f / %+.2f" % (
            _k * 5, _k * 5 + 5, caja[1] + (_a + _b) / 2 / esc, _r[0], _r[1], _r[2], _r[3], _r[2] - _r[0], _r[3] - _r[1]), flush=True)
    for _nom, _m in (("falta (lámina sí, modelo no)", _falta), ("sobra (modelo sí, lámina no)", _sobra)):
        _e, _n, _ult = _m[::esc, ::esc].copy(), 0, None
        while _e.any() and _n < 60:
            _ult = _e
            _e = _e & np.roll(_e, 1, 0) & np.roll(_e, -1, 0) & np.roll(_e, 1, 1) & np.roll(_e, -1, 1)
            _n += 1
        _q = np.argwhere(_ult)[0] if _ult is not None else (0, 0)
        print("SILUETA %s: %.1f %% del área de la lámina; grosor máximo %.2f en px (%d, %d), x %+.2f" % (
            _nom, 100.0 * _m.sum() / max((_ml & _val).sum(), 1), 2 * _n / _s, caja[0] + _q[1], caja[1] + _q[0],
            (_q[1] - _cx / esc) / _s), flush=True)
    # los ojos, de cerca, con la misma cámara
    caja, esc = (118, 770, 270, 840), 12
    w, h = (caja[2] - caja[0]) * esc, (caja[3] - caja[1]) * esc
    xc, vc = ((caja[0] + caja[2]) / 2 - _x0) / _s, (_v0 - (caja[1] + caja[3]) / 2) / _s
    zt = (vc - yt * math.sin(math.radians(INCL))) / math.cos(math.radians(INCL))
    mod = np.array(T.render_libre((xc, yt, zt), 0, INCL, (caja[2] - caja[0]) / _s, w, h)[:, :, :3], np.float32)
    ref = np.array(T.escalar(T.lamina()[caja[1]:caja[3], caja[0]:caja[2]], w, h)[:, :, :3], np.float32)
    T.guardar(T._ruta("cabeza_marcas_ojos"), np.concatenate([_pintar_marcas(ref, MF, caja, esc), np.full((8, w, 3), 0.25, np.float32),
                                                           _pintar_marcas(mod, MF, caja, esc)], axis=0))
    caja, esc = (985, 0, 1085, 120), 12
    w, h = (caja[2] - caja[0]) * esc, (caja[3] - caja[1]) * esc
    Yc, Zc = T.lado((caja[0] + caja[2]) / 2, (caja[1] + caja[3]) / 2)
    mod = np.array(T.render_libre((0, Yc, Zc), 90, 0, (caja[2] - caja[0]) * T.K, w, h)[:, :, :3], np.float32)
    ref = np.array(T.escalar(T.lamina()[caja[1]:caja[3], caja[0]:caja[2]], w, h)[:, :, :3], np.float32)
    T.guardar(T._ruta("cabeza_marcas_perfil"), np.concatenate([_pintar_marcas(ref, ML, caja, esc), np.full((h, 8, 3), 0.25, np.float32),
                                                             _pintar_marcas(mod, ML, caja, esc)], axis=1))

if "boca" in ARG or TODAS:
    with T.cronometro("boca abierta"):
        _objs = [o for o in (BASE, MAND, BOCA, ob_sil, ob_rel)]
        _rep = {}
        _vistas = {"perfil": (90, 0), "34": (35, 4), "frente": (0, -8), "abajo": (25, -30)}
        _tiras = {k: [] for k in _vistas}
        T.render_libre((0.03, -2.80, 2.00), 25, -30, 0.30, 1100, 800, "cabeza_boca_junta")      # la junta cerrada, de cerca
        T.render_libre((0.07, -2.64, 2.03), 90, 0, 0.22, 1100, 700, "cabeza_boca_junta_lado")
        for _g in (0, 15, 30):
            _rep = abrir_boca(_objs, _g, _rep)
            for k, (az, el) in _vistas.items():
                _tiras[k].append(np.array(T.render_libre((0.0, -2.72, 2.03), az, el, 0.80, 620, 620))[:, :, :3])
        abrir_boca(_objs, 0, _rep)
        for k, v in _tiras.items():
            T.guardar(T._ruta("cabeza_boca_" + k), np.concatenate(v, axis=1).astype(np.float32))
        print("BOCA capturas cabeza_boca_{perfil,34,frente,abajo}.png (0, 15 y 30 grados)", flush=True)
