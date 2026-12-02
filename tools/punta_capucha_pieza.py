"""Capa con capucha en UNA pieza (1/12, arte/meshy/PROMPTS_CAPUCHA_ROJA.md versión 2): paso posterior a herramientas/rig/encajar_ropa.py con
herramientas/rig/ropa_capa_capucha_pieza.json.

    python tools/punta_capucha_pieza.py <carpeta> -0.36 0.3 [<brazo_max>]

Lee <carpeta>/pieza/capa.json (lo que escribe encajar_ropa.py) y escribe <carpeta>/pieza2/capucha.json y la textura, listos para
herramientas/montar_ropa_glb.gd (prenda `capucha`, sin muelles).
- 2/12 (Pablo: «arréglalos», los cruces de prueba_ropa_capa): la CAPELINA (por debajo de CAPELINA_HASTA, fuera de la punta) cuelga del pecho. El traspaso de
  pesos de Blender le daba antebrazo (31 % en el borde de delante), cadera y muslos (16 % delante, 19 % detrás) y hasta un 9 % de Head: al andar el antebrazo y
  el muslo la metían en el cuerpo y al girar la cabeza se movía. Antebrazo y mano pasan al brazo de su lado; cadera, muslos, columna baja, cuello y cabeza, a
  Spine2; y hombro + brazo de cada lado se limitan a <brazo_max> (lo que sobra, a Spine2). Por encima, la capucha y el cuello quedan como estaban.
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
CAPELINA_HASTA = 1.05
FUNDIDO = 0.10
BRAZO_X0 = 0.08
BRAZO_X1 = 0.20
CADERA_DESDE = 1.00
EMPUJE_DESDE = 1.02
MUSLO_DESDE = 0.97
MUSLO_MAX = float(sys.argv[7]) if len(sys.argv) > 7 else 0.0
## prueba_ropa_capa (a) pide el borde entre 0,86 y 0,91 en cada sector: delante, la V de la abertura lo subía a 0,919
BAJA_DELANTE = 0.025
SUELO_BORDE = 0.8605
CADERA_MAX = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0
if len(sys.argv) > 4:
    brazo_max = float(sys.argv[4])
    capelina = (P[:, 1] < CAPELINA_HASTA + FUNDIDO) & ~punta
    pecho = H.index("mixamorig_Spine2")
    cadera = H.index("mixamorig_Hips")
    muslo = {lado: H.index("mixamorig_" + lado + "UpLeg") for lado in ("Left", "Right")}
    destino = {}
    cabeza = set()
    for i, nombre in enumerate(H):
        corto = nombre.replace("mixamorig_", "")
        for lado in ("Left", "Right"):
            if corto.startswith(lado + "ForeArm") or corto.startswith(lado + "Hand"):
                destino[i] = H.index("mixamorig_" + lado + "Arm")
        if corto in ("Hips", "Spine", "Spine1") or "UpLeg" in corto or corto.endswith("Leg"):
            destino[i] = pecho
        if corto in ("Neck", "Head", "HeadTop_End"):
            cabeza.add(i)
    brazos = {lado: [H.index("mixamorig_" + lado + "Shoulder"), H.index("mixamorig_" + lado + "Arm")] for lado in ("Left", "Right")}
    for v in np.nonzero(capelina)[0]:
        # del todo por debajo de CAPELINA_HASTA; entre ella y FUNDIDO más arriba se mezcla con los pesos de antes (la cabeza solo se quita por debajo)
        u = min(max((CAPELINA_HASTA + FUNDIDO - P[v, 1]) / FUNDIDO, 0.0), 1.0)
        t = u * u * (3 - 2 * u)
        abajo = P[v, 1] < CAPELINA_HASTA
        antes = {}
        acc = {}
        for j, w in zip(J[v], W[v]):
            if w > 0:
                antes[int(j)] = antes.get(int(j), 0.0) + float(w)
                j = pecho if (abajo and int(j) in cabeza) else destino.get(int(j), int(j))
                acc[j] = acc.get(j, 0.0) + float(w)
        for lado, hs in brazos.items():
            # cada brazo solo en SU lado: el tope va de 0 (x en BRAZO_X0, delante y detrás del centro) a brazo_max (x en BRAZO_X1); la izquierda es +X
            x = P[v, 0] if lado == "Left" else -P[v, 0]
            a = min(max((x - BRAZO_X0) / (BRAZO_X1 - BRAZO_X0), 0.0), 1.0)
            tope = brazo_max * a * a * (3 - 2 * a)
            total = sum(acc.get(h_, 0.0) for h_ in hs)
            if total > tope:
                f = tope / total if total > 0 else 0.0
                for h_ in hs:
                    if h_ in acc:
                        acc[pecho] = acc.get(pecho, 0.0) + acc[h_] * (1 - f)
                        acc[h_] *= f
        # la banda baja sigue en parte a la cadera (lo que mueve el cuerpo a esa altura): de 0 en CADERA_DESDE a CADERA_MAX en el borde, sacado de Spine2
        c = min(max((CADERA_DESDE - P[v, 1]) / (CADERA_DESDE - 0.86), 0.0), 1.0)
        mover = min(acc.get(pecho, 0.0), CADERA_MAX * c * c * (3 - 2 * c))
        if mover > 0:
            acc[pecho] -= mover
            acc[cadera] = acc.get(cadera, 0.0) + mover
        # como una falda: el borde de DELANTE sigue en parte al muslo de su lado (al levantarse, lo aparta en vez de atravesarlo); de 0 en MUSLO_DESDE a
        # MUSLO_MAX en el borde, solo por delante (z > 0) y fundido hacia los lados
        if MUSLO_MAX > 0 and P[v, 2] > 0:
            mu = min(max((MUSLO_DESDE - P[v, 1]) / (MUSLO_DESDE - 0.86), 0.0), 1.0)
            fr = min(P[v, 2] / max(np.hypot(P[v, 0], P[v, 2]), 1e-6) / 0.5, 1.0)
            mover = min(acc.get(pecho, 0.0), MUSLO_MAX * mu * mu * (3 - 2 * mu) * fr)
            if mover > 0:
                acc[pecho] -= mover
                lado = "Left" if P[v, 0] >= 0 else "Right"
                # el centro reparte entre los dos muslos
                mitad = min(abs(P[v, 0]) / 0.05, 1.0) * 0.5 + 0.5
                acc[muslo[lado]] = acc.get(muslo[lado], 0.0) + mover * mitad
                otro = muslo["Right" if lado == "Left" else "Left"]
                acc[otro] = acc.get(otro, 0.0) + mover * (1 - mitad)
        for j in set(acc) | set(antes):
            acc[j] = t * acc.get(j, 0.0) + (1 - t) * antes.get(j, 0.0)
        par = sorted(acc.items(), key=lambda x: -x[1])[:4]
        s = sum(w for _, w in par)
        J[v] = [j for j, _ in par] + [0] * (4 - len(par))
        W[v] = [w / s for _, w in par] + [0.0] * (4 - len(par))
    print("capelina repesada:", int(capelina.sum()), "vértices; hombro + brazo como mucho", brazo_max)
EMPUJE = float(sys.argv[6]) if len(sys.argv) > 6 else 0.0
if EMPUJE > 0:
    # la falda de la capelina se abre: por debajo de EMPUJE_DESDE cada vértice se aparta del eje vertical del cuerpo hasta EMPUJE en el borde (más holgura
    # con muslos y antebrazos sin muelles que la aparten)
    e = np.clip((EMPUJE_DESDE - P[:, 1]) / (EMPUJE_DESDE - 0.86), 0.0, 1.0)
    e = e * e * (3 - 2 * e)
    e[punta] = 0.0
    r = np.sqrt(P[:, 0] ** 2 + P[:, 2] ** 2) + 1e-6
    P[:, 0] += P[:, 0] / r * EMPUJE * e
    P[:, 2] += P[:, 2] / r * EMPUJE * e
    print("falda abierta", EMPUJE, "en el borde:", int((e > 0).sum()), "vértices")
    # el centro de delante baja hasta BAJA_DELANTE en el borde (±30° de delante, fundido) y nada queda bajo SUELO_BORDE
    ang = np.degrees(np.abs(np.arctan2(P[:, 0], P[:, 2])))
    fd = np.clip((40.0 - ang) / 20.0, 0.0, 1.0)
    P[:, 1] -= BAJA_DELANTE * e * fd * fd * (3 - 2 * fd)
    P[:, 1] = np.where(e > 0, np.maximum(P[:, 1], SUELO_BORDE), P[:, 1])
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
