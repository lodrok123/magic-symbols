# -*- coding: utf-8 -*-
r"""Vistas del GLB de la jaula.   lanzar.ps1 ver_jaula.py -Argumentos "r1"   -> output\jaula_gatipedro\r1_*.png
Con "final" escribe además docs\conceptos\gatipedro\hojas\jaula_vistas.png."""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sal_gatipedro"))
import hornear as H  # noqa: E402
import numpy as np  # noqa: E402

T = H.T
ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["r"]
RONDA = ARG[0]
FINAL = RONDA == "final"
O = H.abrir_glb(H.ruta("arte", "modelos", "jaula_gatipedro.glb") if FINAL else H.ruta("output", "jaula_gatipedro", "jaula_gatipedro.glb"))
H.suelo_plano("#4c463f")
P = O["Puerta"]


def gato():
    """Bulto del tamaño del gato (1,1 de largo con la cola): solo para juzgar si cabe y si se ve."""
    def f(p):
        d = T.capsula(p, (0, 0.22, 0.34), (0, -0.16, 0.36), 0.17, 0.15)
        d = T.union_s(d, T.esfera(p, (0, -0.30, 0.52), 0.145), 0.05)
        for x in (-0.09, 0.09):
            d = T.union(d, T.capsula(p, (x, 0.20, 0.25), (x, 0.20, 0.09), 0.05, 0.045), T.capsula(p, (x, -0.16, 0.25), (x, -0.18, 0.09), 0.045, 0.04))
            d = T.union(d, T.capsula(p, (x, -0.27, 0.62), (x * 1.3, -0.26, 0.74), 0.045, 0.012))
        return T.union(d, T.tubo_curva(p, [(0, 0.36, 0.38), (0.06, 0.47, 0.48), (0.02, 0.44, 0.66)], [0.05, 0.05, 0.03]))
    o = T.malla_sdf("_gato", f, (-.4, -.6, 0), (.4, .6, .9), voxel=0.014)
    m = T.material("_gatomat", "#d8b28c", vetas=0, ao=0)
    return T.poner(o, m)


def guarda(nombre, im):
    r = H.ruta("output", "jaula_gatipedro", "%s_%s.png" % (RONDA, nombre))
    T.guardar(r, im.astype(np.float32))
    print("IMAGEN", r)
    return im


G = gato()


def toma(alto, con_gato, az, el, ancho, w, h, z, luz="cueva", dist=7.0):
    P.location.z = alto                     # en Godot, position.y
    G.hide_render = not con_gato
    return H.ver((0, 0, z), az, el, ancho, w, h, luz, dist)


a = H.fila([H.con_rotulo(toma(1.25, False, 25, 45, 3.0, 860, 940, 1.05), "PUERTA LEVANTADA (y = 1,25)"),
            H.con_rotulo(toma(0.0, True, 25, 45, 3.0, 860, 940, 1.05), "CERRADA, con un bulto del tamaño del gato")])
guarda("a_tres_cuartos", a)
b = H.fila([H.con_rotulo(toma(1.25, False, -35, 14, 3.3, 860, 940, 1.2, "papel"), "LUZ CLARA, levantada"),
            H.con_rotulo(toma(0.0, False, -35, 14, 3.3, 860, 940, 1.2, "papel"), "LUZ CLARA, cerrada")])
guarda("b_clara", b)
c = H.fila([H.con_rotulo(toma(0.0, True, 0, 50, 2.0, 860, 760, 0.6), "DESDE DONDE MIRA EL JUEGO, cerrada"),
            H.con_rotulo(toma(0.6, True, 155, 45, 2.6, 860, 760, 0.9), "POR DETRÁS, cayendo")])
guarda("c_juego", c)
d = H.fila([H.con_rotulo(toma(1.25, False, 30, 8, 1.15, 860, 700, 2.30, "papel"), "GANCHO, ARGOLLA Y CANAL"),
            H.con_rotulo(toma(0.0, False, 30, 48, 1.0, 860, 700, 0.12), "SUELO, PAJA Y PUNTAS")])
guarda("d_detalle", d)
k = 7 * 2 * 0.5206 / 900
e = H.fila([H.con_rotulo(toma(1.25, False, 15, 48, k * 420, 420, 420, 0.9), "TAMAÑO REAL"),
            H.con_rotulo(toma(0.0, True, 15, 48, k * 420, 420, 420, 0.9), "TAMAÑO REAL, con gato")])
guarda("e_real", e)
if FINAL:
    r = H.ruta("docs", "conceptos", "gatipedro", "hojas", "jaula_vistas.png")
    w = max(x.shape[1] for x in (a, b, c, d))
    hoja = []
    for x in (a, c, b, d, e):
        q = np.ones((x.shape[0], w, 3), np.float32)
        q[:, :x.shape[1]] = x
        hoja.append(q)
    T.guardar(r, np.concatenate(hoja, 0))
    print("HOJA", r)
