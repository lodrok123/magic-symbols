# -*- coding: utf-8 -*-
r"""Vistas del GLB de la sal.   lanzar.ps1 ver_sal.py -Argumentos "r1"   -> output\sal_gatipedro\r1_*.png
Con "final" escribe además docs\conceptos\gatipedro\hojas\sal_comparada.png."""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hornear as H  # noqa: E402
import numpy as np  # noqa: E402

T = H.T
ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["r"]
RONDA = ARG[0]
FINAL = RONDA == "final"
glb = H.ruta("arte", "modelos", "sal_gatipedro.glb") if FINAL else H.ruta("output", "sal_gatipedro", "sal_gatipedro.glb")
O = H.abrir_glb(glb)
s = H.suelo_plano("#fbe3c4")


def solo(*n):
    for k, o in O.items():
        o.hide_render = k not in n


def guarda(nombre, im):
    r = H.ruta("output", "sal_gatipedro", "%s_%s.png" % (RONDA, nombre))
    T.guardar(r, im.astype(np.float32))
    print("IMAGEN", r)
    return im


SECA, DILU = ("Losa", "Monton", "Sueltos"), ("Losa", "MontonDiluido", "Sueltos")
ref = T.cargar(os.path.join(H.RAIZ, "docs", "conceptos", "gatipedro", "recortes", "02_01_sal.png"))[:, :, :3]

# El encuadre del recorte: 870 px = ancho de la losa, centro del suelo en (610, 430), cámara a 10 grados.
solo(*SECA)
lam = H.ver((0, 0, 0), 0, 10, 1280 / 870.0, 1280, 600, "papel", centro=(610 / 1280, 430 / 600))
guarda("a_lamina", np.concatenate([H.con_rotulo(ref, "LÁMINA 02_01"), H.con_rotulo(lam, "MODELO, misma cámara")], 0))

H.suelo_plano  # el suelo pasa a ser el de la cueva
mat = s.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"]
mat.default_value = tuple(float(x) for x in T.lineal(T.hex_rgb("#4c463f"))) + (1,)
fs = []
for t, c in (("SECA", SECA), ("DILUIDA", DILU)):
    solo(*c)
    fs.append(H.con_rotulo(H.ver((0, 0, 0.08), 25, 50, 1.75, 900, 700, "cueva", 5.0), t + ", 50 grados, luz de la cueva"))
alta = guarda("b_alta", H.fila(fs))
fs = []
for t, c in (("SECA", ("Raya",)), ("DILUIDA", ("RayaDiluida",))):
    solo(*c)
    fs.append(H.con_rotulo(H.ver((0, 0, 0.0), 0, 50, 2.6, 1400, 420, "cueva", 5.0), "RAYA " + t))
    fs.append(H.con_rotulo(H.ver((0.55, 0, 0.0), 20, 50, 1.0, 1400, 560, "cueva", 5.0), "RAYA %s, de cerca" % t))
ray = guarda("c_raya", np.concatenate(fs, 0))
# a tamaño real de pantalla: 7 u de distancia, campo vertical de 55 grados, 900 px de alto
fs = []
for t, c in (("montón", SECA), ("diluido", DILU), ("raya", ("Raya",)), ("raya dil.", ("RayaDiluida",))):
    solo(*c)
    fs.append(H.con_rotulo(H.ver((0, 0, 0.05), 0, 50, 7 * 2 * 0.5206 * 420 / 900, 420, 260, "cueva", 7.0), t))
real = guarda("d_tamano_real", H.fila(fs))
if FINAL:
    w = 1280
    hoja = [H.con_rotulo(ref, "LÁMINA 02_01"), H.con_rotulo(lam, "MODELO, misma cámara")]
    for im in (alta, ray, real):
        hoja.append(T.reducir(im.astype(np.float32), w, round(im.shape[0] * w / im.shape[1])) if im.shape[1] != w else im)
    r = H.ruta("docs", "conceptos", "gatipedro", "hojas", "sal_comparada.png")
    T.guardar(r, np.concatenate(hoja, 0).astype(np.float32))
    print("HOJA", r)
