# -*- coding: utf-8 -*-
"""Busca la curva, la cabeza y la cámara que mejor cuadran una postura con su dibujo.

Rasteriza en numpy una nube de puntos de la superficie (con su clase: teja, marrón, vientre,
calavera, cuerno) y la compara con el recorte de la lámina clasificado por color, más unos puntos
de referencia señalados a mano (morro, cuerno, ojo, calaveras). Estrategia evolutiva sencilla.

  blender --background output/vibora_modelo/vibora_rig.blend --python herramientas/blender/vibora/ajustar.py
        -- principal|cabeza|enroscada [--gen 300] [--semilla 1] [--salida ruta.json] [--desde ruta.json]
Sin --salida escribe el resultado en posturas.json.
"""
import json
import math
import os
import sys
import time
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma
import esqueleto as esq
import poses

ESC = 10                      # reducción del lienzo para comparar
GROSOR_MAX = 1.3


# ---------------------------------------------------------------- objetivos (px del recorte a 1600)
def y_u(u):
    return -forma.LARGO / 2 + (u - forma.U0) * forma.K


# puntos del modelo en reposo (px v, u, h) para las marcas
MARCAS = {"morro": (0, 9, 23), "cuerno": (0, 24.6, 76.6), "ojo": (30, 47.4, 32.6), "barbilla": (6, 30, 3),
          "cuerno_base": (0, 16, 40)}

OBJ = {
    "principal": dict(
        marcas={"morro": (25, 425), "cuerno": (162, 34), "ojo": (425, 362), "barbilla": (200, 578)},
        calaveras=[(995, 205), (1180, 545), (1315, 885), (1190, 1010)],
        radios=[(160, 150), (80, 160), (110, 70), (140, 90)],
        cuerno=[(20, 20), (175, 20), (275, 345), (60, 425), (25, 250)]),
    "cabeza": dict(
        marcas={"morro": (40, 668), "cuerno": (284, 58), "ojo": (615, 540), "barbilla": (225, 1105)},
        calaveras=[], radios=[],
        cuerno=[(105, 40), (320, 40), (410, 440), (160, 570), (110, 320)]),
    "enroscada": dict(
        marcas={"morro": (262, 455), "cuerno": (345, 158), "ojo": (565, 392)},
        calaveras=[(805, 110), (1165, 178), (1248, 365), (1090, 505)],
        radios=[(145, 80), (100, 75), (90, 60), (75, 50)],
        cuerno=[(235, 150), (360, 145), (440, 400), (290, 480), (230, 330)]),
}


def _poli(mx, my, pts):
    dentro = np.zeros(mx.shape, bool)
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        if y0 != y1:
            dentro ^= ((y0 > my) != (y1 > my)) & (mx < (x1 - x0) * (my - y0) / (y1 - y0) + x0)
    return dentro


def clases_lamina(nombre):
    """Mapa de clases del recorte: 0 fondo, 1 teja, 2 marrón, 3 vientre, 4 calavera, 5 cuerno."""
    W, H = poses.LIENZOS[nombre]
    ref = util.cargar(os.path.join(util.REF, nombre + "_grande.png"))[:H, :, :3]
    m = util.cargar(os.path.join(util.REF, nombre + "_mask.png"))[:, :, :3]
    m = util.escalar(m, 1600, int(m.shape[0] * 1600 / m.shape[1]))[:H, :, 0] > 0.5
    w, h = W // ESC, H // ESC
    ref, m = util.escalar(ref, w, h), util.escalar(m.astype(np.float32)[:, :, None], w, h)[:, :, 0] > 0.5
    r, g = ref[:, :, 0], ref[:, :, 1]
    claro = (r > 0.68) & (g > 0.45)
    marron = ~claro & ((r - g) < 0.19) & (r < 0.55)
    c = np.zeros((h, w), np.int8)
    c[m] = 1
    c[m & marron] = 2
    c[m & claro] = 3
    my, mx = np.mgrid[0:h, 0:w] * ESC + ESC / 2
    o = OBJ[nombre]
    if nombre == "enroscada":                              # la piedra no es víbora
        c[((r - g) < 0.14) & (r > 0.42) & (my > 430) & ~_poli(mx, my, o["cuerno"])] = 0
    for (cx, cy), (rx, ry) in zip(o["calaveras"], o["radios"]):
        c[claro & (((mx - cx) / rx) ** 2 + ((my - cy) / ry) ** 2 < 1)] = 4
    c[(c > 0) & _poli(mx, my, o["cuerno"]) & (r > 0.6) & (g > 0.45)] = 5
    return c


# ---------------------------------------------------------------- nube del modelo
class Nube:
    def __init__(self, n=130000, semilla=3):
        ob = bpy.data.objects["Vibora"]
        me = ob.data
        me.calc_loop_triangles()
        nv = len(me.vertices)
        co = np.array([v.co for v in me.vertices], np.float64)
        W = np.zeros((nv, len(esq.HUESOS)))
        nombres = [g.name for g in ob.vertex_groups]
        for v in me.vertices:
            for g in v.groups:
                W[v.index, esq.HUESOS.index(nombres[g.group])] = g.weight
        lt = me.loop_triangles
        tri = np.array([t.vertices for t in lt])
        loops = np.array([t.loops for t in lt])
        poli = np.array([t.polygon_index for t in lt])
        clase = np.array([d.value for d in me.attributes["clase"].data])[poli]
        uv = np.array([d.uv for d in me.uv_layers["UVMap"].data])
        a, b, c = co[tri[:, 0]], co[tri[:, 1]], co[tri[:, 2]]
        nor = np.cross(b - a, c - a)
        area = np.linalg.norm(nor, axis=1)
        nor /= np.maximum(area, 1e-12)[:, None]
        rng = np.random.default_rng(semilla)
        ids = rng.choice(len(tri), n, p=area / area.sum())
        r1, r2 = np.sqrt(rng.random(n)), rng.random(n)
        bar = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], axis=1)
        self.p = np.einsum("nk,nkj->nj", bar, co[tri[ids]])
        self.n = nor[ids]
        w = np.einsum("nk,nkj->nj", bar, W[tri[ids]])
        self.clase = clase[ids].copy()
        et = util.cargar(os.path.join(util.SALIDA, "mapas", "etiquetas.png"))[:, :, :3]
        EH, EW = et.shape[:2]
        piel = np.nonzero(self.clase == 9)[0]
        t = np.einsum("nk,nkj->nj", bar[piel], uv[loops[ids[piel]]])
        x = np.clip((t[:, 0] * EW).astype(int), 0, EW - 1)
        y = np.clip(((1 - t[:, 1]) * EH).astype(int), 0, EH - 1)
        e = et[y, x] > 0.5
        self.clase[piel] = np.where(e.all(axis=1), 3, np.where(e[:, 2], 2, np.where(e[:, 1], 1, 0)))
        self.clase = np.where(self.clase == 5, 0, self.clase) + 1            # 1..5 como la lámina
        # calaveras numeradas de la nuca a la cola
        d = self.p[:, 1] + forma.LARGO / 2
        self.calavera = np.full(n, -1)
        cortes = [0.8, 1.55, 2.15, 2.65, 3.02, 3.45]
        for k in range(5):
            self.calavera[(self.clase == 4) & (d >= cortes[k]) & (d < cortes[k + 1])] = k
        # pesos dispersos (4 huesos)
        self.ih = np.argsort(-w, axis=1)[:, :4]
        self.wh = np.take_along_axis(w, self.ih, axis=1)
        self.wh /= self.wh.sum(axis=1, keepdims=True)
        # agrupados por hueso para transformar deprisa
        self.por_hueso = []
        for j in range(len(esq.HUESOS)):
            f, k = np.nonzero((self.ih == j) & (self.wh > 0.01))
            self.por_hueso.append((f, self.wh[f, k], self.p[f], self.n[f]))

    def posar(self, T):
        p = np.zeros_like(self.p)
        n = np.zeros_like(self.n)
        for j, nom in enumerate(esq.HUESOS):
            f, w, p0, n0 = self.por_hueso[j]
            if not len(f):
                continue
            R, t = T[nom][:3, :3], T[nom][:3, 3]
            p[f] += (p0 @ R.T + t) * w[:, None]          # cada punto sale como mucho una vez por hueso
            n[f] += (n0 @ R.T) * w[:, None]
        return p, n


# ---------------------------------------------------------------- parámetros <-> postura
def vector(d):
    p = np.array(d["puntos"], float)
    c = d["camara"]
    return np.concatenate([[p[0, 2]], (p[1:]).ravel(), d["cabeza"], d["torsion"], [d.get("grosor", 1.0)],
                           [c["az"], c["el"], c["dist"], c["esc"], c["cx"], c["cy"]]])


def datos(x, base):
    n = len(base["puntos"])
    i = 0
    z0 = x[0]
    p = x[1:1 + 3 * (n - 1)].reshape(n - 1, 3)
    i = 1 + 3 * (n - 1)
    cab = x[i:i + 3]
    i += 3
    nt = len(base["torsion"])
    tor = x[i:i + nt]
    i += nt
    grosor = x[i]
    i += 1
    az, el, dist, esc, cx, cy = x[i:i + 6]
    d = dict(base)
    d["puntos"] = [[base["puntos"][0][0], base["puntos"][0][1], float(z0)]] + p.tolist()
    d["cabeza"] = [float(a) for a in cab]
    d["torsion"] = [float(a) for a in tor]
    d["grosor"] = float(min(max(grosor, 0.95), GROSOR_MAX))
    d["camara"] = dict(az=float(az), el=float(el), dist=float(min(max(dist, 4), 14)), esc=float(esc),
                       cx=float(cx), cy=float(cy))
    return d


def escalas(base):
    n = len(base["puntos"])
    W = poses.LIENZOS[base["vista"]][0]
    return np.concatenate([[0.05], np.tile([0.07, 0.09, 0.05], n - 1), [9, 6, 5],
                           np.full(len(base["torsion"]), 8.0), [0.05], [4, 3, 0.7, W * 0.025, W * 0.02, W * 0.02]])


class Juez:
    def __init__(self, nombre):
        self.nombre = nombre
        self.ref = clases_lamina(nombre)
        self.h, self.w = self.ref.shape
        self.nube = Nube()
        self.marcas = {k: np.array(esq.forma.mundo(u, v, h)) for k, (v, u, h) in MARCAS.items()}
        d = np.array([0.15, 0.42, 0.68])
        self.cab_pts = np.array([[0, -forma.LARGO / 2 + a, esq.Z_EJE + 0.03] for a in d])
        self.cab_d = d

    def raster(self, d, T):
        cam = d["camara"]
        dv, r, u, C = poses.camara(cam)
        f = cam["esc"] * cam["dist"] / ESC
        p, n = self.nube.posar(T)
        q = p - C
        visto = np.nonzero(-(n * q).sum(axis=1) < 0)[0] if False else np.nonzero((n * q).sum(axis=1) < 0)[0]
        q = q[visto]
        z = -(q @ dv)
        px = cam["cx"] / ESC + f * (q @ r) / z
        py = cam["cy"] / ESC - f * (q @ u) / z
        ok = (px >= 0) & (px < self.w - 1) & (py >= 0) & (py < self.h - 1) & (z > 0.5)
        ix, iy, z, visto = px[ok].astype(np.int32), py[ok].astype(np.int32), z[ok], visto[ok]
        orden = np.argsort(-z)
        ids = np.full(self.h * self.w, -1, np.int64)
        ids[iy[orden] * self.w + ix[orden]] = visto[orden]
        return ids

    def nota(self, d, detalle=False):
        T = poses.colocar(d["puntos"], d["cabeza"], d.get("boca", 0), d["torsion"], d.get("normales"), grosor=d.get("grosor", 1.0))
        cam = d["camara"]
        ids = self.raster(d, T)
        cls = np.where(ids >= 0, self.nube.clase[ids], 0).reshape(self.h, self.w)
        # huecos sueltos de la nube
        for eje, s in ((0, 1), (1, 1)):
            vec = np.roll(cls, s, eje)
            otro = np.roll(cls, -s, eje)
            cls = np.where((cls == 0) & (vec > 0) & (otro > 0), vec, cls)
        ref = self.ref
        mr, mm = ref > 0, cls > 0
        sil = (mr & mm).sum() / max((mr | mm).sum(), 1)
        ious = []
        for k in range(1, 6):
            a, b = ref == k, cls == k
            ious.append((a & b).sum() / max((a | b).sum(), 1))
        nota = d.get("peso_sil", 2.5) * sil + 0.8 * ious[0] + 1.3 * ious[1] + 1.8 * ious[2] + 1.4 * ious[3] + 0.5 * ious[4]
        # marcas
        W = poses.LIENZOS[self.nombre][0]
        dv, r, u, C = poses.camara(cam)
        f = cam["esc"] * cam["dist"]

        def proy(pt):
            q = pt - C
            z = -q.dot(dv)
            return np.array([cam["cx"] + f * q.dot(r) / z, cam["cy"] - f * q.dot(u) / z])

        errores = {}
        o = OBJ[self.nombre]
        for k, t in o["marcas"].items():
            pt = (T["Mandibula" if k == "barbilla" else "Cabeza"] @ np.append(self.marcas[k], 1))[:3]
            errores[k] = float(np.linalg.norm(proy(pt) - t)) / W
        nota -= 3.0 * sum(errores.values())
        if o["calaveras"]:
            gan = ids[ids >= 0]
            gan = gan[self.nube.calavera[gan] >= 0]
            cent = []
            pix = np.nonzero(ids >= 0)[0][self.nube.calavera[ids[ids >= 0]] >= 0]
            for k in range(5):
                s = self.nube.calavera[gan] == k
                if s.sum() > 40:
                    cent.append((k, np.array([(pix[s] % self.w).mean(), (pix[s] // self.w).mean()]) * ESC))
            usados = set()
            ec = []
            for i, t in enumerate(o["calaveras"]):
                cand = [(np.linalg.norm(c - t) / W, k) for k, c in cent if k not in usados]
                if cand:
                    e, k = min(cand)
                    usados.add(k)
                    ec.append((min(e, 0.4), k))
                else:
                    ec.append((0.4, -1))
            nota -= 2.2 * sum(e for e, _ in ec)
            for (rx, ry), (_, k) in zip(o["radios"], ec):    # que se vean enteras, no un borde
                visto = (self.nube.calavera[gan] == k).sum() if k >= 0 else 0
                nota -= 0.15 * max(0.0, 1 - visto / (0.5 * math.pi * rx * ry / ESC ** 2))
            errores["calaveras"] = [(round(float(e), 3), int(k)) for e, k in ec]
        if d.get("guia"):                                  # por dónde pasa el eje: (s, px, py)
            c = poses.curva(d["puntos"])
            for s_, gx, gy, peso in d["guia"]:
                nota -= peso * float(np.linalg.norm(proy(c[min(int(s_ * 100), len(c) - 1)]) - (gx, gy))) / W
        nota -= d.get("peso_castigo", 1.0) * self.castigos(d, T)
        if detalle:
            return nota, dict(silueta=float(sil), clases=[round(float(a), 3) for a in ious], marcas=errores,
                              castigo=float(self.castigos(d, T))), cls
        return nota

    def castigos(self, d, T):
        col = esq.NOMBRES_COL
        P, ejes = [], []
        for n in col:
            M = T[n]
            j = np.array(esq.junta(n))
            P.append(M[:3, :3] @ j + M[:3, 3])
            ejes.append(M[:3, 1])
        g = d.get("grosor", 1.0)
        suelo = esq.Z_EJE * g
        P = np.array(P)
        ejes = np.array(ejes)
        dc = np.array([esq.D_COL[i] + 0.06 for i in range(len(col))])
        medio = P + ejes * np.array(esq.LARGOS)[:, None] * 0.5
        res = 0.0
        # doblez entre huesos vecinos
        ang = np.degrees(np.arccos(np.clip((ejes[1:] * ejes[:-1]).sum(axis=1), -1, 1)))
        res += 0.012 * np.clip(ang - 30, 0, None).sum()
        # nuca: la cabeza no puede doblarse demasiado respecto al cuello
        atras = -T["Cabeza"][:3, :3] @ np.array([0.0, -1.0, 0.0])
        a = math.degrees(math.acos(max(-1, min(1, atras.dot(ejes[0])))))
        res += 0.02 * max(a - 30, 0)
        # el lomo no se retuerce de golpe, ni respecto a la cabeza ni entre huesos
        lomo = np.array([T[n][:3, 2] / np.linalg.norm(T[n][:3, 2]) for n in col])
        giro = np.degrees(np.arccos(np.clip((lomo[1:] * lomo[:-1]).sum(axis=1), -1, 1)))
        res += 0.01 * np.clip(giro - 30, 0, None).sum()
        u_cab = T["Cabeza"][:3, 2] / np.linalg.norm(T["Cabeza"][:3, 2])
        res += 0.02 * max(math.degrees(math.acos(max(-1, min(1, u_cab.dot(lomo[0]))))) - 25, 0)
        res += 0.008 * np.clip(np.abs(d["torsion"]) - 60, 0, None).sum()
        res += 0.006 * np.clip(np.abs(np.diff(d["torsion"])) - 30, 0, None).sum()
        # suelo
        anch = g * np.array([forma.SEMIANCHO(forma.U0 + a / forma.K) * forma.K for a in dc])
        hundido = np.clip(suelo - 0.015 - medio[:, 2], 0, None)
        hundido[-4:] = np.clip(suelo - 0.08 - medio[-4:, 2], 0, None)
        res += 2.5 * hundido.sum()
        # cruces
        cab = np.array([(T["Cabeza"] @ np.append(p, 1))[:3] for p in self.cab_pts])
        todos = np.vstack([cab, medio])
        dd = np.concatenate([self.cab_d, dc])
        rad = np.concatenate([[0.13, 0.2, 0.19], np.maximum(anch * 0.78, 0.03)])
        dist = np.linalg.norm(todos[:, None] - todos[None], axis=2)
        lejos = np.abs(dd[:, None] - dd[None]) > 0.55
        solape = np.clip((rad[:, None] + rad[None]) * 0.95 - dist, 0, None) * lejos
        res += (0.15 if d["vista"] == "principal" else 0.45) * solape.sum()   # el dibujo junta los tramos
        if d["vista"] == "principal":                      # la parte de atrás descansa en el suelo
            res += 0.5 * np.clip(medio[10:, 2] - suelo - 0.02, 0, None).sum()
        return res


def torsion_a_tientas(juez, base):
    """El giro del lomo tiene muchos mínimos: se prueba nudo a nudo con saltos grandes."""
    x = vector(base)
    n = len(base["torsion"])
    ini = 1 + 3 * (len(base["puntos"]) - 1) + 3
    mejor = juez.nota(datos(x, base))
    for _ in range(2):
        for bloque in [range(i, n) for i in range(n)] + [[i] for i in range(n)]:
            for salto in (-90, -50, -25, 25, 50, 90):
                y = x.copy()
                y[[ini + i for i in bloque]] += salto
                v = juez.nota(datos(y, base))
                if v > mejor:
                    mejor, x = v, y
    return datos(x, base)


def evolucionar(juez, base, generaciones, semilla, pob=32, mejores=9, solo=None):
    rng = np.random.default_rng(semilla)
    media = vector(base)
    sig = escalas(base) * base.get("paso", 1.0)
    libre = np.ones_like(sig)
    if solo in ("camara", "encuadre"):                     # postura fija: solo cabeza y encuadre
        n_cab = 1 + 3 * (len(base["puntos"]) - 1)
        libre[:] = 0
        libre[n_cab:n_cab + 3] = 1
        libre[-6:] = 1
        if solo == "encuadre":                             # además, sin mover el punto de vista
            libre[-6:-3] = 0
    sig *= libre
    sig0 = sig.copy()
    pesos = np.log(mejores + 0.5) - np.log(np.arange(1, mejores + 1))
    pesos /= pesos.sum()
    mejor, xm = juez.nota(datos(media, base)), media.copy()
    paso = np.zeros_like(media)
    t0 = time.time()
    for g in range(generaciones):
        z = rng.standard_normal((pob, len(media)))
        X = media + z * sig
        notas = np.array([juez.nota(datos(x, base)) for x in X])
        orden = np.argsort(-notas)[:mejores]
        nueva = pesos @ X[orden]
        desv = np.sqrt(pesos @ (X[orden] - media) ** 2)
        paso = 0.7 * paso + 0.3 * (nueva - media) / np.maximum(sig, 1e-9)
        sig = np.clip(0.82 * sig + 0.18 * desv * (1.08 + 0.5 * np.abs(paso)), sig0 * 0.07, sig0 * 1.6)
        media = nueva
        if notas[orden[0]] > mejor:
            mejor, xm = notas[orden[0]], X[orden[0]].copy()
        if g % 60 == 59:                                   # reinicio suave desde el mejor
            media = xm.copy()
            sig = np.maximum(sig, sig0 * 0.3)
        if g % 25 == 0:
            print("GEN %d mejor=%.4f (%.0f s)" % (g, mejor, time.time() - t0), flush=True)
    return datos(xm, base), mejor


def encuadrar(juez, d):
    """Escala y centra la imagen (sin mover nada en el mundo) para que la caja del modelo sea la del dibujo."""
    T = poses.colocar(d["puntos"], d["cabeza"], d.get("boca", 0), d["torsion"], d.get("normales"),
                      grosor=d.get("grosor", 1.0))
    cam = d["camara"]
    dv, r, u, C = poses.camara(cam)
    q = juez.nube.posar(T)[0] - C
    f = cam["esc"] * cam["dist"]
    z = -(q @ dv)
    px, py = cam["cx"] + f * (q @ r) / z, cam["cy"] - f * (q @ u) / z
    ys, xs = np.nonzero(juez.ref > 0)
    x0, x1, y0, y1 = xs.min() * ESC, (xs.max() + 1) * ESC, ys.min() * ESC, (ys.max() + 1) * ESC
    k = math.sqrt((x1 - x0) / (px.max() - px.min()) * (y1 - y0) / (py.max() - py.min()))
    cam["esc"] *= k
    cam["cx"] = float((x0 + x1) / 2 - k * ((px.max() + px.min()) / 2 - cam["cx"]))
    cam["cy"] = float((y0 + y1) / 2 - k * ((py.max() + py.min()) / 2 - cam["cy"]))
    return d


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    nombre = args[0]
    with open(poses.JSON, encoding="utf-8") as f:
        actual = json.load(f).get(nombre, {})
    if "trazo" in actual or actual.get("por_punto"):
        print("La postura '%s' está compuesta a mano: este ajuste por silueta la estropearía. Edita posturas.json." % nombre)
        return
    op = dict(zip(args[1::2], args[2::2]))
    if "--desde" in op:
        with open(op["--desde"], encoding="utf-8") as f:
            base = json.load(f)
            base = base if "camara" in base else base[nombre]
    else:
        base = poses.leer()[nombre]
    base["vista"] = nombre
    juez = Juez(nombre)
    if "--encuadrar" in op:
        base = encuadrar(juez, base)
        with open(op["--salida"], "w", encoding="utf-8") as g:
            json.dump(base, g, indent=1)
        return
    if "--tientas" in op:
        base = torsion_a_tientas(juez, base)
    res, nota = evolucionar(juez, base, int(op.get("--gen", 300)), int(op.get("--semilla", 1)),
                            solo=op.get("--solo"))
    _, det, cls = juez.nota(res, True)
    print("FINAL", nombre, round(float(nota), 4), json.dumps(det))
    res["nota"] = round(float(nota), 4)
    paleta = np.array([[0.88, 0.84, 0.83], [0.72, 0.3, 0.15], [0.35, 0.2, 0.15], [0.85, 0.65, 0.35],
                       [1, 0.95, 0.75], [1, 1, 0]], np.float32)
    ruta_png = op.get("--salida", os.path.join(util.SALIDA, "ajuste_%s.json" % nombre)) + ".png"
    img = np.hstack([paleta[juez.ref], np.zeros((juez.h, 2, 3), np.float32), paleta[cls]])
    util.guardar(ruta_png, util.escalar(img, img.shape[1] * 4, img.shape[0] * 4))
    if "--salida" in op:
        with open(op["--salida"], "w", encoding="utf-8") as f:
            json.dump(res, f, indent=1)
    else:
        todo = poses.leer()
        todo[nombre] = res
        with open(poses.JSON, "w", encoding="utf-8") as f:
            json.dump(todo, f, indent=1)


if __name__ == "__main__":
    main()
