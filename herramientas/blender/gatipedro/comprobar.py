"""27/12/2026 · Gatipedro: comprueba el GLB exportado (lee los datos del glTF, no la escena de Blender). Imprime OK/FALLO; sale con 1 si
hay FALLO."""
import json
import math
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *   # noqa: F401,F403

NUEVOS_CLIPS = {"Marcha5": None, "Dormido": 90, "Sal": 48, "Ronroneo": 72, "Susto": 36, "Goteo": 60, "Lenguetazo": 18, "Estornudo": 45,
                "Pesadilla": 54, "Alerta": 60, "Despertar": 20, "Giro180": 18, "Capturado": 30}
# Suela de cada pata en reposo (coordenadas de Blender)
PLANTAS = {"mano_L": (0.64, -1.32, 0.0), "mano_R": (-0.71, -0.99, 0.0), "pie_L": (0.64, 1.41, 0.009), "pie_R": (-0.71, 1.26, 0.009)}
UMBRAL_PATINA = 0.04        # u de modelo por fotograma (0,007 u de juego)
ALTO_APOYADA = 0.03
TAM = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}
fallos = 0


def dice(bien, texto):
    global fallos
    fallos += 0 if bien else 1
    print("COMPRUEBA %-5s %s" % ("OK" if bien else "FALLO", texto))


class Glb:
    def __init__(self, ruta):
        with open(ruta, "rb") as f:
            d = f.read()
        n = struct.unpack("<I", d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.bin = d[20 + n + 8:]
        self.nodos = self.j["nodes"]
        self.nombre = [x.get("name") for x in self.nodos]
        self.padre = {h: i for i, x in enumerate(self.nodos) for h in x.get("children", [])}
        self.anims = {}
        for a in self.j.get("animations", []):
            canales = {}
            for c in a["channels"]:
                s = a["samplers"][c["sampler"]]
                canales[(self.nombre[c["target"]["node"]], c["target"]["path"])] = (
                    self.leer(s["input"])[:, 0], self.leer(s["output"]), s.get("interpolation", "LINEAR"))
            self.anims[a["name"]] = canales

    def leer(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        tipo, ancho = {5126: ("<f4", 4), 5123: ("<u2", 2), 5121: ("u1", 1)}[a["componentType"]]
        k = TAM[a["type"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        paso = v.get("byteStride", ancho * k)
        r = np.array([np.frombuffer(self.bin, tipo, k, ini + paso * f) for f in range(a["count"])], dtype=np.float64)
        return r / {5126: 1.0, 5123: 65535.0, 5121: 255.0}[a["componentType"]] if a.get("normalized") else r

    def valor(self, anim, nodo, via, t):
        c = self.anims[anim].get((nodo, via))
        if c is None:
            x = self.nodos[self.nombre.index(nodo)]
            return np.array(x.get(via, {"translation": [0, 0, 0], "rotation": [0, 0, 0, 1], "scale": [1, 1, 1]}[via]), dtype=np.float64)
        tiempos, valores, modo = c
        i = int(np.searchsorted(tiempos, t + 1e-5, side="right")) - 1
        if i < 0:
            return valores[0]
        if i >= len(tiempos) - 1:
            return valores[-1]
        u = 0.0 if modo == "STEP" else max(0.0, (t - tiempos[i]) / (tiempos[i + 1] - tiempos[i]))
        a, b = valores[i], valores[i + 1]
        if via == "rotation":
            if np.dot(a, b) < 0:
                b = -b
            r = a + (b - a) * u
            return r / np.linalg.norm(r)
        return a + (b - a) * u

    def mundo(self, anim, t, i, cache):
        if i in cache:
            return cache[i]
        n = self.nombre[i]
        x, y, z, w = self.valor(anim, n, "rotation", t)
        R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                      [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                      [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        M = np.eye(4)
        M[:3, :3] = R * self.valor(anim, n, "scale", t)
        M[:3, 3] = self.valor(anim, n, "translation", t)
        if i in self.padre:
            M = self.mundo(anim, t, self.padre[i], cache) @ M
        cache[i] = M
        return M

    def intervalo(self, anim):
        ts = [c[0] for c in self.anims[anim].values()]
        return min(x[0] for x in ts), max(x[-1] for x in ts)


def angulo(a, b):
    return math.degrees(2 * math.acos(min(1.0, abs(float(np.dot(a, b)) / float(np.linalg.norm(a) * np.linalg.norm(b))))))


def main():
    g, o = Glb(GLB_SALIDA), Glb(LINCE)
    with open(os.path.join(SALIDA, "clips_meta.json"), encoding="utf-8") as f:
        meta = json.load(f)

    # 1. los 25 clips y su duración
    esperados = set(ORIGINALES) | set(NUEVOS_CLIPS)
    dice(set(g.anims) == esperados, "clips del GLB: %d (faltan %s, sobran %s)" % (
        len(g.anims), sorted(esperados - set(g.anims)), sorted(set(g.anims) - esperados)))
    malos, cuenta = [], []
    for n, f in NUEVOS_CLIPS.items():
        t0, t1 = g.intervalo(n)
        hay = int(round((t1 - t0) * FPS)) + 1
        f = f or meta["clips"][n]["fotogramas"]
        cuenta.append("%s %d" % (n, hay))
        if hay != f or (n == "Marcha5" and not 30 <= f - 1 <= 36):
            malos.append("%s: %d y se esperaban %d" % (n, hay, f))
    dice(not malos, "fotogramas de los clips nuevos: %s %s" % (", ".join(cuenta), malos or ""))
    huesos = [x for x in NUEVOS if x not in g.nombre]
    dice(not huesos, "huesos nuevos en el GLB: %d de %d %s" % (len(NUEVOS) - len(huesos), len(NUEVOS), huesos or ""))
    sin = sorted({"%s/%s" % (a, h) for a in g.anims for h in OCULTOS + ["Lengua1"] if (h, "scale") not in g.anims[a]})
    dice(not sin, "todos los clips fijan la escala de lo que se esconde %s" % (sin[:6] or ""))

    # 2. los 12 originales no cambian
    peor = {"translation": (0.0, ""), "rotation": (0.0, ""), "scale": (0.0, "")}
    faltan = []
    for n in ORIGINALES:
        if n not in g.anims or n not in o.anims:
            faltan.append(n)
            continue
        t0o, t1o = o.intervalo(n)
        t0g, t1g = g.intervalo(n)
        if abs((t1o - t0o) - (t1g - t0g)) > 0.5 / FPS:
            faltan.append("%s dura %.3f y duraba %.3f" % (n, t1g - t0g, t1o - t0o))
        for (nodo, via), (tiempos, _, _) in o.anims[n].items():
            for t in tiempos:
                a, b = o.valor(n, nodo, via, t), g.valor(n, nodo, via, t - t0o + t0g)
                e = angulo(a, b) if via == "rotation" else float(np.abs(a - b).max())
                if e > peor[via][0]:
                    peor[via] = (e, "%s · %s" % (n, nodo))
    dice(not faltan and peor["translation"][0] < 0.002 and peor["rotation"][0] < 0.25 and peor["scale"][0] < 0.002,
         "12 originales frente a lince.glb: error máx. traslación %.5f (%s) · rotación %.3f° (%s) · escala %.5f (%s) %s" % (
             peor["translation"] + peor["rotation"] + peor["scale"] + (faltan or "",)))

    # 3. bucles
    for n, d in meta["clips"].items():
        if not d.get("bucle") or n not in g.anims:
            continue
        t0 = g.intervalo(n)[0]
        ta, tb = t0 + d["bucle"]["inicio_s"], t0 + d["bucle"]["fin_s"]
        dt = dr = ds = 0.0
        for nodo, via in g.anims[n]:
            a, b = g.valor(n, nodo, via, ta), g.valor(n, nodo, via, tb)
            if via == "rotation":
                dr = max(dr, angulo(a, b))
            elif via == "translation":
                dt = max(dt, float(np.abs(a - b).max()))
            else:
                ds = max(ds, float(np.abs(a - b).max()))
        dice(dt < 0.02 and dr < 2.0 and ds < 0.03, "bucle %s %d-%d: traslación %.4f · rotación %.2f° · escala %.4f" % (
            n, d["bucle"]["inicio"], d["bucle"]["fin"], dt, dr, ds))

    # 4. las patas apoyadas no patinan
    piel = g.j["skins"][0]
    ibm = [m.reshape(4, 4).T for m in g.leer(piel["inverseBindMatrices"])]
    suelas = {}
    for nombre, p in PLANTAS.items():
        lado = ".L" if nombre.endswith("L") else ".R"
        hueso = ("FrontLowerLeg" if nombre.startswith("mano") else "BackLowerLeg") + lado
        if hueso not in g.nombre:
            hueso = "BackLeg" + lado
        i = g.nombre.index(hueso)
        suelas[nombre] = (i, ibm[piel["joints"].index(i)] @ np.array((p[0], p[2], -p[1], 1.0)))
    avance, paso = meta["clips"]["Marcha5"]["avance"], meta["clips"]["Marcha5"]["paso_u_modelo"]
    for n in NUEVOS_CLIPS:
        if n not in g.anims:
            continue
        t0, t1 = g.intervalo(n)
        total = int(round((t1 - t0) * FPS)) + 1
        sitios = []
        for k in range(total):
            cache = {}
            s = {q: (g.mundo(n, t0 + k / FPS, i, cache) @ v)[:3] for q, (i, v) in suelas.items()}
            if n == "Marcha5":
                for q in s:
                    s[q] = s[q] + np.array((0, 0, avance[k] * paso))
            sitios.append(s)
        maximo, donde, apoyos, pasan = 0.0, "", 0, 0
        for k in range(1, total):
            for q in suelas:
                a, b = sitios[k - 1][q], sitios[k][q]
                if a[1] < ALTO_APOYADA and b[1] < ALTO_APOYADA:
                    apoyos += 1
                    e = math.hypot(b[0] - a[0], b[2] - a[2])
                    pasan += 1 if e > UMBRAL_PATINA else 0
                    if e > maximo:
                        maximo, donde = e, "%s fot. %d" % (q, k + 1)
        dice(maximo <= UMBRAL_PATINA, "patas apoyadas %-10s: deslizamiento máx. %.4f u/fot. (%d de %d apoyos pasan de %.2f) %s" % (
            n, maximo, pasan, apoyos, UMBRAL_PATINA, donde))

    # 5. la punta de la lengua quieta y en el suelo mientras carga
    desde, hasta = meta["clips"]["Marcha5"]["lengua_plantada"]
    t0 = g.intervalo("Marcha5")[0]
    i = g.nombre.index("Lengua8")
    ps = []
    for f in range(desde, hasta + 1):
        p = g.mundo("Marcha5", t0 + (f - 1) / FPS, i, {})[:3, 3]
        ps.append(p + np.array((0, 0, avance[f - 1] * paso)))
    medio = ps[len(ps) // 2]
    alto = float(max(p[1] for p in ps))
    mueve = float(max(math.hypot(a[0] - medio[0], a[2] - medio[2]) for a in ps))
    dice(alto < 0.2 and mueve < 0.12, "Marcha5 lengua plantada %d-%d: punta a %.3f u de alto como máximo, se desvía %.3f u" % (
        desde, hasta, alto, mueve))

    # 6. patas sin estirar y 7. nada bajo el suelo (salvo la lengua)
    piel_v = []
    for malla in g.j["meshes"]:
        for prim in malla["primitives"]:
            at = prim["attributes"]
            piel_v.append((g.leer(at["POSITION"]), g.leer(at["JOINTS_0"]).astype(int), g.leer(at["WEIGHTS_0"])))
    pos = np.vstack([a for a, _, _ in piel_v])
    pos = np.hstack([pos, np.ones((len(pos), 1))])
    idx = np.vstack([b for _, b, _ in piel_v])
    pes = np.vstack([c for _, _, c in piel_v])
    pes = pes / pes.sum(axis=1, keepdims=True)
    es_lengua = np.array([g.nombre[j].startswith("Lengua") and g.nombre[j] != "Lenguita" for j in piel["joints"]])
    cuentan = (es_lengua[idx] * pes).sum(axis=1) < 0.05
    reposo_j = [np.linalg.inv(m)[:3, 3] for m in ibm]

    def junta(n):
        return reposo_j[piel["joints"].index(g.nombre.index(n))]
    cadenas = {"mano_L": ["FrontUpperLeg.L", "FrontLowerLeg.L"], "mano_R": ["FrontUpperLeg.R", "FrontLowerLeg.R"],
               "pie_L": ["BackLeg.L", "BackUpperLeg.L", "BackLowerLeg.L"], "pie_R": ["BackLeg.R", "BackUpperLeg.R", "BackLowerLeg.R"]}
    for n in NUEVOS_CLIPS:
        t0, t1 = g.intervalo(n)
        total = int(round((t1 - t0) * FPS)) + 1
        est, donde_e, bajo, donde_s = 0.0, "", 9.0, 0
        for k in range(total):
            cache = {}
            Dy = np.array([(g.mundo(n, t0 + k / FPS, j, cache) @ ibm[q])[1] for q, j in enumerate(piel["joints"])])
            ys = np.where(cuentan, (np.einsum("nkj,nj->nk", Dy[idx], pos) * pes).sum(axis=1), 9.0)
            v = int(ys.argmin())
            if ys[v] < bajo:
                hueso_bajo = g.nombre[piel["joints"][idx[v][pes[v].argmax()]]]
                bajo, donde_s = float(ys[v]), "%d, %s" % (k + 1, hueso_bajo)
            for q, c in cadenas.items():
                largo = sum(float(np.linalg.norm(junta(b) - junta(a))) for a, b in zip(c, c[1:]))
                e = float(np.linalg.norm(g.mundo(n, t0 + k / FPS, g.nombre.index(c[-1]), cache)[:3, 3]
                                         - g.mundo(n, t0 + k / FPS, g.nombre.index(c[0]), cache)[:3, 3])) / largo
                if e > est:
                    est, donde_e = e, "%s fot. %d" % (q, k + 1)
        dice(est <= 1.10, "estiramiento máx. %-10s: %.0f %% (%s)" % (n, est * 100, donde_e))
        dice(bajo >= -0.05, "suelo %-10s: punto más bajo %.3f u (fot. %s)" % (n, bajo, donde_s))

    print("COMPRUEBA RESUMEN: %s (%d fallos)" % ("TODO OK" if not fallos else "HAY FALLOS", fallos))
    sys.exit(1 if fallos else 0)


main()
