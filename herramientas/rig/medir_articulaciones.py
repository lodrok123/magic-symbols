"""MIDE las articulaciones de un cuerpo nuevo de Meshy (pose A, sin rig) a partir de las de jugadora_intermedia, que están afinadas a mano.

    blender -b -P herramientas/rig/medir_articulaciones.py -- <cuerpo_nuevo_decimado.glb> [<jugadora_intermedia_decimada.glb> [<lámina.png>]]

Por qué: las tablas TRONCO y EXTREMIDADES de un autorig se medían a ojo sobre capturas (tools/autorig_jugadora_intermedia.py). Aquí se buscan en las dos
mallas los mismos PUNTOS DE REFERENCIA, que sí se pueden encontrar solos (entrepierna, axila, cuello, eje del brazo, punta del dedo, eje de la pierna,
puntera y talón), y cada articulación del cuerpo nuevo se pone respecto a sus referencias donde la de ella está respecto a las suyas.
Las dos mallas se llevan a alto 1,0, pies en z = 0, mirando a −Y (como trabaja el autorig). Imprime las dos tablas listas para pegar.
No sustituye a mirar las capturas de prueba del rig (brazos arriba, codo y rodilla a 90°): da el punto de partida.
"""
import sys
from pathlib import Path

import bpy
import numpy as np

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import autorig_jugadora_intermedia as ella  # noqa: E402  (solo sus tablas)

DONANTE = RAIZ / "arte/meshy/entrada/jugadora_intermedia/decimada/jugadora_intermedia.glb"


def leer(ruta: str) -> np.ndarray:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ruta))
    o = max((x for x in bpy.data.objects if x.type == "MESH"), key=lambda x: len(x.data.vertices))
    v = np.array([list(o.matrix_world @ v.co) for v in o.data.vertices])
    # La malla decimada tiene pocos vértices en el tronco y las piernas (una banda de 1 cm de alto puede traer una docena): medir anchos y huecos con
    # ellos daba centros a saltos. Se mide sobre 400 000 puntos repartidos por la SUPERFICIE (al azar en cada triángulo, a razón de su área).
    o.data.calc_loop_triangles()
    t = np.array([list(x.vertices) for x in o.data.loop_triangles])
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    azar = np.random.default_rng(7)
    cual = azar.choice(len(t), 400000, p=area / area.sum())
    u, w = azar.random(400000), azar.random(400000)
    fuera = u + w > 1.0
    u[fuera], w[fuera] = 1.0 - u[fuera], 1.0 - w[fuera]
    p = np.vstack([v, a[cual] + (b[cual] - a[cual]) * u[:, None] + (c[cual] - a[cual]) * w[:, None]])
    p[:, 2] -= p[:, 2].min()
    p /= p[:, 2].max()
    tronco = p[(p[:, 2] > 0.5) & (p[:, 2] < 0.7) & (np.abs(p[:, 0]) < 0.06)]
    p[:, 0] -= (tronco[:, 0].min() + tronco[:, 0].max()) / 2.0
    return p


def banda(p: np.ndarray, z: float, dz: float = 0.006) -> np.ndarray:
    return p[np.abs(p[:, 2] - z) < dz]


def tramos(xs: np.ndarray, hueco: float = 0.012) -> list:
    """Los tramos continuos de una lista de x: [(mín, máx), ...] separados por huecos mayores que `hueco`."""
    xs = np.sort(xs)
    res = [[xs[0], xs[0]]]
    for x in xs[1:]:
        if x - res[-1][1] > hueco:
            res.append([x, x])
        else:
            res[-1][1] = x
    return res


def referencias(p: np.ndarray) -> dict:
    r = {}
    # ENTREPIERNA: el punto más bajo del tronco en el eje (las piernas no lo cruzan).
    centro = p[(np.abs(p[:, 0]) < 0.010) & (p[:, 2] > 0.15) & (p[:, 2] < 0.7)]
    r["entrepierna"] = float(centro[:, 2].min())
    # AXILA: la altura más alta a la que el brazo (lado +X) se separa del tronco por un hueco.
    r["axila"] = 0.0
    brazo = []
    for z in np.arange(0.80, 0.30, -0.004):
        b = banda(p, z, 0.004)
        b = b[b[:, 0] > 0.0]
        if len(b) < 6:
            continue
        t = tramos(b[:, 0])
        if len(t) >= 2 and z > r["entrepierna"] - 0.08:
            if r["axila"] == 0.0:
                r["axila"] = float(z)
            fuera = b[b[:, 0] >= t[-1][0] - 1e-6]
            brazo.append(fuera)
    brazo = np.vstack(brazo)
    # EJE DEL BRAZO: la dirección principal de los puntos del brazo ya separado del tronco (codo, antebrazo y mano).
    c = brazo.mean(0)
    _, _, vt = np.linalg.svd(brazo - c, full_matrices=False)
    d = vt[0] * (1.0 if vt[0][2] < 0 else -1.0)            # hacia la mano (abajo)
    t = (brazo - c) @ d
    r["brazo_eje"], r["brazo_dir"] = c, d
    r["dedo"] = c + d * float(np.percentile(t, 99.7))       # la punta del dedo más largo
    # HOMBRO: el punto del eje del brazo a la altura de la axila (de ahí hacia arriba el brazo ya es tronco).
    r["hombro"] = c + d * ((r["axila"] - c[2]) / d[2])
    r["largo_brazo"] = float(np.linalg.norm(r["dedo"] - r["hombro"]))
    # CUELLO: la altura a la que el tramo central es más estrecho, entre los hombros y la barbilla.
    mejor = (9.0, 0.0)
    for z in np.arange(r["axila"] + 0.02, 0.90, 0.003):
        b = banda(p, z, 0.004)
        b = b[np.abs(b[:, 0]) < 0.12]
        if len(b) < 6:
            continue
        ancho = float(b[:, 0].max() - b[:, 0].min())
        if ancho < mejor[0]:
            mejor = (ancho, float(z))
    r["cuello"] = mejor[1]
    # PIERNA (lado +X): centro de la sección a varias alturas, por debajo de la entrepierna y de la mano.
    def pierna(z):
        b = banda(p, z, 0.008)
        b = b[(b[:, 0] > 0.0)]
        t = tramos(b[:, 0])
        b = b[b[:, 0] <= t[0][1] + 1e-6] if z > 0.36 else b      # a la altura de la mano, solo el tramo de dentro
        return np.array([(b[:, 0].min() + b[:, 0].max()) / 2, (b[:, 1].min() + b[:, 1].max()) / 2, z])
    r["pierna"] = pierna
    pie = p[(p[:, 0] > 0.0) & (p[:, 2] < 0.05)]
    r["puntera"], r["talon"] = float(pie[:, 1].min()), float(pie[:, 1].max())
    r["pie_x"] = float((pie[:, 0].min() + pie[:, 0].max()) / 2)
    # FONDO DEL TRONCO: centro en Y (delante − / detrás +) del tramo central a cada altura.
    def fondo(z):
        b = banda(p, min(z, r["cuello"]), 0.008)          # por encima del cuello manda el pelo, que no dice dónde va el hueso: vale el centro del cuello
        b = b[np.abs(b[:, 0]) < 0.05]
        return float((b[:, 1].min() + b[:, 1].max()) / 2)
    r["fondo"] = fondo
    return r


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    re = referencias(leer(a[1] if len(a) > 1 and a[1] else DONANTE))
    rn = referencias(leer(a[0]))
    T, E = ella.TRONCO, ella.EXTREMIDADES
    print("REFERENCIAS        ella     nuevo")
    for k in ("entrepierna", "axila", "cuello", "largo_brazo", "puntera", "talon", "pie_x"):
        print("  %-14s %7.3f  %7.3f" % (k, re[k], rn[k]))
    print("  hombro         %s  %s" % (np.round(re["hombro"], 3), np.round(rn["hombro"], 3)))
    print("  dedo           %s  %s" % (np.round(re["dedo"], 3), np.round(rn["dedo"], 3)))
    tronco, extrem = {}, {}
    # TRONCO: las alturas, entre la entrepierna y el cuello como en ella; por encima del cuello, entre el cuello y la coronilla. El fondo (Y), el suyo
    # respecto al centro del tronco a esa altura.
    def alto(z):
        if z <= re["cuello"]:
            return rn["entrepierna"] + (z - re["entrepierna"]) * (rn["cuello"] - rn["entrepierna"]) / (re["cuello"] - re["entrepierna"])
        return rn["cuello"] + (z - re["cuello"]) * (1.0 - rn["cuello"]) / (1.0 - re["cuello"])
    for n, (x, y, z) in T.items():
        zn = alto(z)
        if n == "HeadTop_End":
            tronco[n] = (0.0, round(y, 3), 1.0)
            continue
        tronco[n] = (0.0, round(rn["fondo"](zn) + (y - re["fondo"](z)), 3), round(zn, 3))
    # BRAZO: cada articulación, a la misma fracción del largo hombro→dedo y al mismo desvío del eje (a escala del largo).
    k = rn["largo_brazo"] / re["largo_brazo"]
    def del_brazo(q):
        q = np.array(q)
        s = float((q - re["hombro"]) @ re["brazo_dir"])
        fuera = (q - re["hombro"]) - re["brazo_dir"] * s
        return rn["hombro"] + rn["brazo_dir"] * s * k + fuera * k
    for n in ("Arm", "ForeArm", "Hand"):
        extrem[n] = tuple(np.round(del_brazo(E[n]), 3))
    mano_e = np.array(E["Hand"])
    corazon = del_brazo(mano_e + np.array(ella.MANO_A_CORAZON)) - del_brazo(mano_e)
    # CLAVÍCULA: a la misma fracción entre el eje y el hombro, a su altura respecto al brazo.
    extrem["Shoulder"] = (round(E["Shoulder"][0] * extrem["Arm"][0] / E["Arm"][0], 3), round(tronco["Spine2"][1] + (E["Shoulder"][1] - T["Spine2"][1]), 3),
                          round(extrem["Arm"][2] + (E["Shoulder"][2] - E["Arm"][2]) * k, 3))
    # PIERNA: cadera, rodilla y tobillo a la misma fracción entre la entrepierna y el suelo; en X/Y, el centro de la sección más el desvío de ella.
    def de_pierna(n, zc_e, zc_n):
        x, y, z = E[n]
        zn = z * rn["entrepierna"] / re["entrepierna"] if z < re["entrepierna"] else rn["entrepierna"] + (z - re["entrepierna"])
        ce, cn = re["pierna"](zc_e), rn["pierna"](zc_n)
        return (round(cn[0] + (x - ce[0]), 3), round(cn[1] + (y - ce[1]), 3), round(zn, 3))
    extrem["UpLeg"] = de_pierna("UpLeg", re["entrepierna"] - 0.03, rn["entrepierna"] - 0.03)
    z_rod_e = E["Leg"][2]
    z_rod_n = z_rod_e * rn["entrepierna"] / re["entrepierna"]
    extrem["Leg"] = de_pierna("Leg", z_rod_e, z_rod_n)
    extrem["Foot"] = de_pierna("Foot", E["Foot"][2], E["Foot"][2] * rn["entrepierna"] / re["entrepierna"])
    largo_pie = (rn["talon"] - rn["puntera"]) / (re["talon"] - re["puntera"])
    for n in ("ToeBase", "Toe_End"):
        x, y, z = E[n]
        extrem[n] = (round(extrem["Foot"][0] + (x - E["Foot"][0]), 3), round(rn["puntera"] + (y - re["puntera"]) * largo_pie, 3), z)
    orden = ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")
    print("\nTRONCO = {")
    for n in T:
        print('    "%s": (%g, %g, %g),' % (n, *tronco[n]))
    print("}\nEXTREMIDADES = {")
    for n in orden:
        print('    "%s": (%g, %g, %g),' % (n, *[float(v) for v in extrem[n]]))
    print("}\nMANO_A_CORAZON = (%g, %g, %g)" % tuple(np.round(corazon, 3)))
    print("CUELLO_BARBILLA = (%g, %g)" % (round(alto(ella.UMBRAL_CABEZA[0]), 3), round(alto(ella.UMBRAL_CABEZA[1]), 3)))
    if len(a) > 2:
        dibujar(leer(a[0]), tronco, extrem, a[2])


def dibujar(p: np.ndarray, tronco: dict, extrem: dict, ruta: str) -> None:
    """Lámina de comprobación: la malla de frente (X, Z) y de lado (Y, Z) como nube de puntos, con las articulaciones encima. Sin PIL: la escribe Blender."""
    lado = 900
    img = np.ones((lado, lado * 2, 4), dtype=np.float32)
    def pinta(u, v, desplaza, color, r=0):
        i = np.clip(((1.02 - v) * (lado - 1) / 1.04).astype(int), 0, lado - 1)
        j = np.clip(((u + 0.52) * (lado - 1) / 1.04).astype(int) + desplaza, 0, lado * 2 - 1)
        for di in range(-r, r + 1):
            for dj in range(-r, r + 1):
                img[np.clip(i + di, 0, lado - 1), np.clip(j + dj, 0, lado * 2 - 1), :3] = color
    pinta(p[:, 0], p[:, 2], 0, (0.72, 0.72, 0.72))
    pinta(p[:, 1], p[:, 2], lado, (0.72, 0.72, 0.72))
    for n, (x, y, z) in list(tronco.items()) + list(extrem.items()):
        q = np.array([[x, y, z]], dtype=float)
        pinta(q[:, 0], q[:, 2], 0, (0.9, 0.1, 0.1), 3)
        pinta(q[:, 1], q[:, 2], lado, (0.9, 0.1, 0.1), 3)
        if n in extrem:
            pinta(-q[:, 0], q[:, 2], 0, (0.1, 0.2, 0.9), 3)
    im = bpy.data.images.new("articulaciones", lado * 2, lado)
    im.pixels.foreach_set(img[::-1].ravel())
    im.filepath_raw = ruta
    im.file_format = "PNG"
    im.save()
    print("lámina: " + ruta)


if __name__ == "__main__":
    main()
