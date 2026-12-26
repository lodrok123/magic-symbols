# -*- coding: utf-8 -*-
"""Prueba del taller, en trozos independientes (se pueden lanzar a la vez, máximo 2 Blender).
  powershell -File herramientas\\blender\\asesino\\lanzar.ps1 herramientas\\blender\\asesino\\prueba_taller.py -Argumentos "cara"
Trozos: colores cara cara_lado hoja materiales tela partes (sin argumento: todos). "rapido" = borrador."""
import os
import sys
import math
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T  # noqa: E402

C = T.COLORES
QUE = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in QUE
QUE = [q for q in QUE if q != "rapido"] or ["colores", "cara", "cara_lado", "hoja", "materiales", "tela", "partes"]
ESC, MUE = (1.5, 8) if RAPIDO else (3, 32)
if RAPIDO:
    T.CALIDAD = 2.0


def mats():
    return {
        "piel": T.material("piel", "piel", C["piel_oliva"], C["piel_sombra"]),
        "lana": T.material("lana", "lana", C["lana_capa"]),
        "lino": T.material("lino", "lino", C["camisa"]),
        "cuero": T.material("cuero", "cuero", C["cuero"]),
        "metal": T.material("metal", "metal", "#4a4540"),
        "madera": T.material("madera", "madera", "#7a5232"),
        "hilo": T.material("hilo", "hilo", C["cian"]),
        "cordel": T.material("cordel", "hilo", "#8a6636"),
        "pelo": T.material("pelo", "pelo", C["pelo"]),
        "liso": T.material("liso", "liso", C["faja"]),
    }


def colores():
    print("COLORES", C)
    filas = []
    for n, (a, b, c, d) in T.ZONAS_COLOR.items():
        z = T.lamina()[b - 15:d + 15, a - 15:c + 15].copy()
        z[14, 14:-14] = z[-15, 14:-14] = z[14:-14, 14] = z[14:-14, -15] = (1, 0, 1)  # zona muestreada
        med = np.ones((160, 80, 3), np.float32) * T.hex_rgb(C[n])
        filas.append(np.concatenate([T.escalar(z, 160, 160), med], axis=1))
    filas += [np.ones((160, 240, 3), np.float32)] * (-len(filas) % 4)
    fil = [np.concatenate(filas[i:i + 4], axis=1) for i in range(0, len(filas), 4)]
    os.makedirs(T.CAPTURAS, exist_ok=True)
    T.guardar(os.path.join(T.CAPTURAS, "prueba_colores.png"), np.concatenate(fil, axis=0).astype(np.float32))


# ---------------------------------------------------------------- cabeza de prueba
def f_cabeza(p):
    pm = T.espejo(p)
    d = T.elipsoide(p, (0, -0.028, 0.842), (0.074, 0.084, 0.078))
    d = T.union_s(d, T.elipsoide(p, (0, -0.062, 0.79), (0.056, 0.052, 0.052)), 0.02)
    d = T.union_s(d, T.capsula(p, (0, -0.072, 0.772), (0, -0.092, 0.748), 0.026, 0.012), 0.018)
    d = T.union_s(d, T.esfera(pm, (0.034, -0.088, 0.795), 0.019), 0.015)
    d = T.union_s(d, T.tubo_curva(pm, [(0.006, -0.11, 0.832), (0.03, -0.111, 0.842), (0.055, -0.09, 0.85)],
                                  [0.011, 0.012, 0.007]), 0.008)
    d = T.resta_s(d, T.esfera(pm, (0.028, -0.113, 0.822), 0.016), 0.008)
    boca = T.tubo_curva(p, [(-0.04, -0.092, 0.781), (-0.02, -0.114, 0.766), (0, -0.119, 0.763), (0.02, -0.114, 0.766),
                            (0.04, -0.092, 0.781)], [0.002, 0.008, 0.009, 0.008, 0.002])
    d = T.resta_s(d, boca, 0.004)
    nariz = T.tubo_curva(p, [(0, -0.108, 0.824), (0, -0.137, 0.817), (0, -0.165, 0.797), (0, -0.170, 0.772)],
                         [0.010, 0.018, 0.019, 0.007])
    d = T.union_s(d, nariz, 0.01)
    d = T.union_s(d, T.esfera(pm, (0.014, -0.132, 0.800), 0.009), 0.007)
    d = T.union_s(d, T.capsula(p, (0, -0.012, 0.77), (0, -0.008, 0.665), 0.030, 0.038), 0.02)
    eje = [(0.064, -0.018, 0.805), (0.105, -0.006, 0.820), (0.150, 0.008, 0.829), (0.198, 0.028, 0.832)]
    oreja = T.tubo_curva(pm, eje, [0.026, 0.028, 0.017, 0.002], aplastado=0.32, arriba=(0, -1, 0.1))
    hueco = T.tubo_curva(pm, [(0.082, -0.028, 0.811), (0.115, -0.015, 0.821), (0.16, 0.003, 0.829)],
                         [0.012, 0.016, 0.004], aplastado=0.55, arriba=(0, -1, 0.1))
    d = T.union_s(d, T.resta_s(oreja, hueco, 0.004), 0.012)
    return d + T.surcos(p, 55, 3) * 0.0009 + T.ruido(p, 70, 2, 5) * 0.0004


def pintar_cabeza(co, no):
    base = np.tile(T.hex_rgb(C["piel_oliva"]), (len(co), 1))

    def mancha(col, mascara):
        m = np.clip(mascara, 0, 1)[:, None]
        return base * (1 - m) + T.hex_rgb(col) * m

    q = T.espejo(co)
    base = mancha(C["nariz"], -T.tubo_curva(co, [(0, -0.135, 0.814), (0, -0.168, 0.793), (0, -0.172, 0.77)],
                                            [0.021, 0.024, 0.014]) * 120 + 0.3)
    base = mancha(C["oreja_interior"], (q[:, 0] - 0.08) * 30)
    base = mancha(C["piel_sombra"], -T.esfera(q, (0.028, -0.112, 0.822), 0.024) * 90)
    base = mancha("#5c2a22", -T.tubo_curva(co, [(-0.035, -0.095, 0.778), (0, -0.117, 0.763), (0.035, -0.095, 0.778)],
                                           [0.004, 0.009, 0.004]) * 400)
    return base


def bordado(obj, arco, mat, radio):
    """Ojo cerrado: arco + tres pestañas, cosido sobre obj."""
    P, _ = T.adherir(T.remuestrear(arco, 0.004), obj, radio * 0.8)
    T.poner(T.tubo("bordado", P, radio, lados=16, seg=4, torcido=0.18), mat)
    for i, f in enumerate((0.18, 0.5, 0.82)):
        k = int(f * (len(P) - 1))
        a = P[k]
        b = a + np.array(((f - 0.5) * 0.016, 0, -0.017))
        Q, _ = T.adherir([a, (a + b) / 2, b], obj, radio * 0.8)
        T.poner(T.tubo("pestana%d" % i, Q, radio * 0.85, lados=16, seg=5, torcido=0.18), mat)


def escena_cabeza():
    T.nueva()
    T.coleccion("prueba_cabeza")
    M = mats()
    with T.cronometro("cabeza SDF voxel 0.0012"):
        cab = T.malla_sdf("cabeza", f_cabeza, (-0.22, -0.2, 0.62), (0.22, 0.08, 0.94), voxel=0.0012)
    with T.cronometro("pintar"):
        T.pintar(cab, pintar_cabeza)
    T.poner(cab, T.material("piel_pintada", "piel", C["piel_oliva"], atributo="Col"))
    ojo = T.malla_sdf("ojo_i", lambda p: T.esfera(p, (0.028, -0.103, 0.822), 0.0115), (0.012, -0.12, 0.806),
                      (0.044, -0.087, 0.838), voxel=0.0006)
    T.poner(ojo, T.material("ojo", "liso", C["ojo"], emision=0.25, rugosidad=0.15))
    pup = T.tubo("pupila_i", [(0.028, -0.1143, 0.826), (0.028, -0.1148, 0.818)], 0.0022)
    T.poner(pup, T.material("pupila", "liso", "#140c08", rugosidad=0.1))
    T.reflejar(ojo, "ojo_d")
    T.reflejar(pup, "pupila_d")
    m_diente = T.material("diente", "liso", C["diente"])
    for i, x in enumerate(np.linspace(-0.022, 0.022, 7)):
        z = 0.768 + (x / 0.024) ** 2 * 0.006
        y = -0.114 + (x / 0.03) ** 2 * 0.012
        T.poner(T.tubo("diente%d" % i, [(x, y, z + 0.004), (x * 1.02, y - 0.001, z - 0.004)], [0.0033, 0.0022]), m_diente)
    ceja = T.mechon("ceja_i", [(0.006, -0.124, 0.834), (0.028, -0.122, 0.847), (0.058, -0.10, 0.861)], 0.014, 0.008)
    T.poner(ceja, M["pelo"])
    T.reflejar(ceja, "ceja_d")
    T.poner(T.mechon("perilla", [(0, -0.102, 0.748), (0, -0.108, 0.725), (0, -0.101, 0.705)], 0.022, 0.012), M["pelo"])
    rnd = np.random.RandomState(4)
    for i in range(22):
        a = math.radians(50 + 260 * i / 21 + rnd.uniform(-6, 6))  # 0 = frente
        s, c = math.sin(a), -math.cos(a)
        r0 = (0.070 * s, -0.028 + 0.082 * c, 0.885 + rnd.uniform(-0.01, 0.008))
        r1 = (0.088 * s, -0.028 + 0.100 * c, 0.835)
        r2 = (0.092 * s, -0.024 + 0.100 * c, 0.775)
        r3 = (0.105 * s + rnd.uniform(-0.01, 0.01), -0.022 + 0.108 * c, 0.735 + rnd.uniform(-0.015, 0.02))
        T.poner(T.mechon("pelo%d" % i, [r0, r1, r2, r3], 0.03, 0.01, arriba=(s, c, 0.2), semilla=i), M["pelo"])

    def capa(u, v):  # cuello de capa de prueba
        a = -u * 2 * math.pi  # así la normal mira hacia fuera
        r = 0.045 + 0.085 * v ** 0.8
        pliegue = 1 + 0.07 * np.sin(a * 9) * v
        return np.stack([r * pliegue * np.sin(a) * 1.05, -0.01 - r * pliegue * np.cos(a) * 0.85,
                         0.718 - 0.12 * v + 0.004 * np.sin(a * 9 + 1) * v], axis=1)

    tela_ = T.superficie("capa", capa, 360, 70, cerrada_u=True, grosor=0.006)
    T.poner(tela_, M["lana"])
    T.pelusa("pelusa_capa", tela_, C["lana_capa"])
    ribete = [tuple(capa(np.array([u]), np.array([0.88]))[0]) for u in np.linspace(-0.4, 0.4, 24)]
    with T.cronometro("puntadas"):
        T.puntadas("ribete", ribete, tela_, 0.014, 0.012, 0.0016, material=M["cordel"], separacion=0.0018)
    arco = [(x, -0.115, 0.668 - 0.018 * (1 - (x / 0.035) ** 2)) for x in np.linspace(-0.035, 0.035, 9)]
    bordado(tela_, arco, M["hilo"], 0.0032)


def cara():
    escena_cabeza()
    with T.cronometro("comparar cara"):
        T.comparar("cara", "prueba_cara", escala=ESC, muestras=MUE)


def cara_lado():
    escena_cabeza()
    with T.cronometro("comparar cara_lado"):
        T.comparar("cara_lado", "prueba_cara_lado", escala=ESC, muestras=MUE)


def hoja():
    escena_cabeza()
    with T.cronometro("hoja cabeza"):
        T.hoja("prueba_cabeza_hoja", (0, -0.04, 0.775), 0.44, vistas=[(0, 5), (40, 10), (90, 5), (180, 5)],
               escala=ESC / 3, muestras=MUE)


def partes():
    escena_cabeza()
    with T.cronometro("revisar mallas"):
        mallas = [o for o in T.bpy.data.collections["prueba_cabeza"].all_objects if not o.name.startswith("pelusa")]
        mal = [o.name for o in mallas if T.revisar(o)[:2] != (0, 0) or T.revisar(o, False)[2] <= 0]
        esp = T.reflejar(T.bpy.data.objects["ribete"], "_ribete_d")
        print("REVISION %d mallas, con fallos: %s; reflejada: %s" % (len(mallas), mal, T.revisar(esp)))
        T.bpy.data.objects.remove(esp)
    with T.cronometro("guardar y cargar parte"):
        T.guardar_parte("prueba_cabeza")
        T.nueva()
        print("CARGADAS", [(c.name, len(c.all_objects)) for c in T.cargar_partes(["prueba_cabeza", "no_existe"])])


def materiales():
    T.nueva()
    M = mats()
    for i, (n, m) in enumerate(M.items()):
        x = (i % 5 - 2) * 0.13
        z = 0.5 - (i // 5) * 0.13
        if n == "pelo":
            for j in range(5):
                dx = (j - 2) * 0.022
                o = T.mechon("m%d" % j, [(x + dx, 0, z + 0.055), (x + dx * 1.3, -0.03, z), (x + dx, -0.01, z - 0.055)],
                             0.035, 0.014, semilla=j)
                T.poner(o, m)
            continue
        if n in ("hilo", "cordel"):
            pts = [(x - 0.055 + 0.11 * t, 0.03 * math.sin(t * 9), z + 0.04 * math.sin(t * 6.3)) for t in np.linspace(0, 1, 12)]
            T.poner(T.tubo(n, pts, 0.008, lados=16), m)
            continue
        if i % 2 == 0:
            f = lambda p, x=x, z=z: T.union_s(T.esfera(p, (x, 0, z), 0.052),
                                              T.caja(p, (x, -0.02, z - 0.035), (0.045, 0.03, 0.018), 0.006), 0.008)
        else:
            f = lambda p, x=x, z=z: T.resta_s(T.esfera(p, (x, 0, z), 0.056),
                                              T.toro(p, (x, -0.02, z), 0.045, 0.01, rot=(70, 0, 0)), 0.006)
        T.poner(T.malla_sdf(n, f, (x - 0.07, -0.07, z - 0.07), (x + 0.07, 0.07, z + 0.07), voxel=0.0012), m)
    with T.cronometro("materiales 1950x780"):
        T.render_libre((0, 0, 0.435), 0, 12, 0.66, 1950, 780, "prueba_materiales", escala=ESC / 3, muestras=MUE)


def tela():
    """El mismo motivo que tela_x3, para juzgar lana, hilo y cordel."""
    T.nueva()
    M = mats()
    k = T.K * 0.5  # 325 px de la muestra = 0.2 u
    W, H = 325 * k, 225 * k

    def pano(u, v):
        y = -0.006 * np.sin(u * math.pi) * np.sin(v * math.pi)
        return np.stack([(u - 0.5) * W, y, 0.5 + (v - 0.5) * H], axis=1)

    pa = T.superficie("pano", pano, 200, 140, grosor=0.008)
    T.poner(pa, M["lana"])
    T.pelusa("pelusa_pano", pa, C["lana_capa"])

    def esquina(u, v):  # retal granate abajo a la derecha
        A, B, Cc = np.array((0.99, 0.01)), np.array((0.99, 0.42)), np.array((0.66, 0.01))
        P = A + (B - A) * u[:, None] + (Cc - A) * (v * (1 - u))[:, None]
        q = pano(P[:, 0], P[:, 1])
        q[:, 1] -= 0.0015
        return q

    T.poner(T.superficie("retal", esquina, 80, 60, grosor=0.0015), T.material("retal", "lana", C["faja"]))

    def zarco(px):
        return np.array((px * k, -0.02, 0.5 + (38 - 62 * (1 - (px / 110) ** 2)) * k))

    P, _ = T.adherir(T.remuestrear([zarco(x) for x in np.linspace(-110, 110, 11)], 0.004), pa, 9 * k * 0.7)
    T.poner(T.tubo("arco", P, 9.5 * k, lados=20, seg=4, torcido=0.18), M["hilo"])
    for i, (px, ang) in enumerate(((-78, -35), (0, 0), (78, 35))):
        a = zarco(px)
        b = a + np.array((math.sin(math.radians(ang)) * 60 * k, 0, -math.cos(math.radians(ang)) * 60 * k))
        Q, _ = T.adherir([a, (a + b) / 2, b], pa, 9 * k * 0.7)
        T.poner(T.tubo("pest%d" % i, Q, 8 * k, lados=20, seg=6, torcido=0.18), M["hilo"])
    for i, (a, b) in enumerate((((-150, 40), (-45, 105)), ((35, -108), (160, -30)))):
        cam = [(a[0] * k, -0.02, 0.5 + a[1] * k), ((a[0] + b[0]) / 2 * k, -0.02, 0.5 + (a[1] + b[1]) / 2 * k),
               (b[0] * k, -0.02, 0.5 + b[1] * k)]
        for d in (-4.5, 4.5):
            Q, _ = T.adherir([(x, y, z + d * k) for x, y, z in cam], pa, 4 * k)
            T.poner(T.tubo("cordon%d" % i, Q, 4 * k, lados=12), M["cordel"])
        T.puntadas("cose%d" % i, cam, pa, 0.012, 0.015, 2.6 * k, estilo="barra", material=M["cordel"])
    with T.cronometro("tela"):
        img = T.render_libre((0, 0, 0.5), 0, 0, 355 * k, 975, 675, muestras=MUE)
    ref = T.cargar(os.path.join(T.recortes.REF, "tela_x3.png"))[:, :, :3]
    T.guardar(os.path.join(T.CAPTURAS, "prueba_tela.png"),
              np.concatenate([ref, np.full((675, 8, 3), 0.25, np.float32), img], axis=1).astype(np.float32))


for n in QUE:
    with T.cronometro("TOTAL " + n):
        {"colores": colores, "cara": cara, "cara_lado": cara_lado, "hoja": hoja, "materiales": materiales,
         "tela": tela, "partes": partes}[n]()
