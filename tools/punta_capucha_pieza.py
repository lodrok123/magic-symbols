"""Capa con capucha en UNA pieza (1/12, arte/meshy/PROMPTS_CAPUCHA_ROJA.md versión 2): paso posterior a herramientas/rig/encajar_ropa.py con
herramientas/rig/ropa_capa_capucha_pieza.json.

    python tools/punta_capucha_pieza.py <carpeta> -0.36 0.3

Lee <carpeta>/pieza/capa.json (lo que escribe encajar_ropa.py) y escribe <carpeta>/pieza2/capucha.json y la textura, listos para
herramientas/montar_ropa_glb.gd (prenda `capucha`, sin muelles).
- La PUNTA (por detrás, z < -0,30, entre 1,05 y 1,38 de alto) va entera al hueso Head: el traspaso de pesos le daba hasta un 57 % de torso y se doblaba al
  girar la cabeza.
- La punta de Meshy sale casi horizontal hacia atrás (z -0,61): lo que pasa de Z0 se acerca a Z0 por K (con -0,36 y 0,3 queda en -0,44; prueba_ropa_capa
  pide -0,45 como mucho).
"""
import json
import os
import shutil
import sys

import numpy as np

D = sys.argv[1]
Z0 = float(sys.argv[2])
K = float(sys.argv[3])
dat = json.load(open(os.path.join(D, "pieza", "capa.json")))
P = np.array(dat["pos"]) * 100
J = np.array(dat["joints"])
W = np.array(dat["weights"])
H = dat["huesos"]
N = np.array(dat["nor"])
h = H.index("mixamorig_Head")
punta = (P[:, 2] < -0.30) & (P[:, 1] < 1.38) & (P[:, 1] > 1.05)
J[punta] = [h, 0, 0, 0]
W[punta] = [1.0, 0, 0, 0]
m = P[:, 2] < Z0
P[m, 2] = Z0 + (P[m, 2] - Z0) * K
N[m, 2] *= 1.0 / K
N /= np.linalg.norm(N, axis=1, keepdims=True)
print("punta a Head:", int(punta.sum()), "recogidos:", int(m.sum()), "atrás ahora", round(float(P[:, 2].min()), 3))
dat["pos"] = (P / 100).tolist()
dat["joints"] = J.tolist()
dat["weights"] = W.tolist()
dat["nor"] = N.tolist()
dat["nombre"] = "capucha"
o = os.path.join(D, "pieza2")
os.makedirs(o, exist_ok=True)
json.dump(dat, open(os.path.join(o, "capucha.json"), "w"))
shutil.copy(os.path.join(D, "pieza", "ropa_basecolor.png"), o)
