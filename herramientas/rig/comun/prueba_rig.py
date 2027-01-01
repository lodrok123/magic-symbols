# -*- coding: utf-8 -*-
"""Prueba de la herramienta común con muñecos sintéticos de articulaciones CONOCIDAS. Alrededor de un minuto.

    herramientas\\blender\\comun\\lanzar.ps1 herramientas\\rig\\comun\\prueba_rig.py -Filtro "^OK|^FALLO|^PRUEBA"

Escribe solo en output/rig/prueba_sint_*. Código de salida 1 si hay algún FALLO.
"""
import json
import os
import sys
import time
import traceback

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import rig as R  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402

import taller as T  # noqa: E402
import r_malla as M  # noqa: E402
import r_vista as V  # noqa: E402

FALLOS = []


def ok(c, texto):
    print("%s %s" % ("OK   " if c else "FALLO", texto), flush=True)
    if not c:
        FALLOS.append(texto)


def limpio(nombre):
    d = R.carpeta(nombre)
    os.makedirs(d, exist_ok=True)
    return d


# ------------------------------------------------------------------ muñecos
BIPEDO = {"Hips": (0, 0, .40), "Neck": (0, 0, .635), "Arm": (.10, 0, .58), "Hand": (.262, -.02, .43),
          "UpLeg": (.067, 0, .365), "Leg": (.09, -.005, .215), "Foot": (.11, .015, .075), "Toe_End": (.115, -.115, .018)}
BIPEDO["ForeArm"] = tuple(a + (b - a) * .47 for a, b in zip(BIPEDO["Arm"], BIPEDO["Hand"]))


def munyeco(desplazado=0.0, girado=False, dos=False):
    j = {n: np.array(p, float) for n, p in BIPEDO.items()}

    def f(p):
        ds = [T.capsula(p, (0, 0, .39), (0, 0, .60), .085, .075), T.esfera(p, (0, 0, .78), .17),
              T.capsula(p, (0, 0, .60), (0, 0, .70), .035, .035)]
        for s in (1, -1):
            v = lambda n: (j[n][0] * s, j[n][1], j[n][2])
            punta = j["Hand"] + (j["Hand"] - j["ForeArm"]) * .7
            ds += [T.capsula(p, v("Arm"), v("ForeArm"), .036, .03), T.capsula(p, v("ForeArm"), v("Hand"), .03, .024),
                   T.capsula(p, v("Hand"), (punta[0] * s, punta[1], punta[2]), .03, .02),
                   T.capsula(p, (0, 0, .565), v("Arm"), .05, .04),
                   T.capsula(p, v("UpLeg"), v("Leg"), .05, .042), T.capsula(p, v("Leg"), v("Foot"), .042, .034),
                   T.capsula(p, (j["Foot"][0] * s, .015, .04), (j["Toe_End"][0] * s, -.09, .035), .038, .034)]
        return T.union(*ds)

    T.nueva()
    o = T.malla_sdf("munyeco", f, (-.45, -.25, -.02), (.45, .25, .97), voxel=.014)
    P = M.vertices(o)
    P[:, 2] -= P[:, 2].min()
    if girado:
        P = M.girar(P, 180)
    M.poner_vertices(o, P)
    if dos:
        o2 = o.copy()
        o2.data = o.data.copy()
        bpy.context.scene.collection.objects.link(o2)
        Q = P.copy()
        Q[:, 0] += desplazado
        M.poner_vertices(o2, Q)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        o2.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.join()
    return o


CUAD = {"ydel": -.34, "ytra": .50, "barriga": .34, "lomo": .93, "patax": .2}


def bestia():
    def f(p):
        ds = [T.capsula(p, (0, -.35, .62), (0, .45, .65), .29, .27),
              T.capsula(p, (0, -.45, .68), (0, -.68, .82), .17, .13), T.esfera(p, (0, -.76, .86), .17),
              T.capsula(p, (0, -.80, .83), (0, -.98, .78), .09, .06),
              T.capsula(p, (0, .66, .72), (0, 1.02, .58), .05, .03)]
        for s in (1, -1):
            ds.append(T.capsula(p, (.09 * s, -.74, .98), (.14 * s, -.76, 1.17), .045, .012))
            for y in (CUAD["ydel"], CUAD["ytra"]):
                ds.append(T.capsula(p, (CUAD["patax"] * s, y, .52), (CUAD["patax"] * s, y, .07), .09, .07))
        return T.union(*ds)

    T.nueva()
    o = T.malla_sdf("bestia", f, (-.5, -1.15, -.02), (.5, 1.15, 1.25), voxel=.034)
    P = M.vertices(o)
    P[:, 2] -= P[:, 2].min()
    M.poner_vertices(o, P)
    return o


def cofre():
    T.nueva()
    partes = []
    for nombre, c, m in (("caja", (0, 0, .15), (.25, .18, .15)), ("tapa", (0, 0, .36), (.25, .18, .045))):
        bpy.ops.mesh.primitive_cube_add(size=2, location=c)
        o = bpy.context.object
        o.scale = m
        partes.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return partes[0]


# ------------------------------------------------------------------ pruebas
def mensaje(nombre, cambio, esperado, que):
    """Estropea la ficha, lanza rigear y comprueba que el error se entiende."""
    ruta = os.path.join(R.carpeta(nombre), "ficha.json")
    with open(ruta, encoding="utf-8") as h:
        buena = h.read()
    try:
        with open(ruta, "w", encoding="utf-8") as h:
            h.write(cambio(buena))
        try:
            R.rigear(nombre)
            ok(False, "%s: no dio error" % que)
        except R.ErrorRig as x:
            ok(esperado in str(x), "%s: «%s»" % (que, str(x)[:110]))
        except Exception as x:
            ok(False, "%s: traza en vez de mensaje (%r)" % (que, x))
    finally:
        with open(ruta, "w", encoding="utf-8") as h:
            h.write(buena)


def toca(fn):
    def cambio(t):
        f = json.loads(t)
        fn(f)
        return json.dumps(f)
    return cambio


def prueba_bipedo():
    d = limpio("prueba_sint_bip")
    entrada = os.path.join(d, "entrada.glb")
    M.exportar_malla(munyeco(desplazado=0.75, dos=True, girado=True), entrada)
    res = R.mirar(entrada, "prueba_sint_bip", 2)
    ok(res["modelos"] == 2, "dos modelos en una malla: detecta %d" % res["modelos"])
    ok(res["tipo"] == "bipedo", "tipo: %s" % res["tipo"])
    ok(res["giro"] == 180, "el muñeco mira a +Y: propone girar %d" % res["giro"])
    f = R.hacer_ficha(entrada, "prueba_sint_bip", 1, forzar=True)
    errores = {}
    for n, real in BIPEDO.items():
        puesta = f["tronco"].get(n) or f["extremidades"][n]
        errores[n] = 100 * float(np.linalg.norm(np.array(puesta) - np.array(real))) / 0.95
    print("PRUEBA error de articulaciones (%% del alto): %s" % "  ".join("%s %.1f" % t for t in errores.items()), flush=True)
    peor = max(errores, key=errores.get)
    ok(np.mean(list(errores.values())) < 3.0, "error medio de articulaciones %.1f %% (< 3)" % np.mean(list(errores.values())))
    ok(errores[peor] < 6.0, "peor articulación: %s %.1f %% (< 6)" % (peor, errores[peor]))
    R.huesos("prueba_sint_bip")
    ok(os.path.isfile(os.path.join(d, "huesos.png")), "huesos.png")
    glb = R.rigear("prueba_sint_bip")

    donante, _ = V.abrir_rig(os.path.join(R.RAIZ, f["donante"]))
    esperados = {V.corto(b.name) for b in donante.data.bones}
    arm, mallas = V.abrir_rig(glb)
    nombres = {V.corto(b.name) for b in arm.data.bones}
    ok(len(arm.data.bones) == 65, "se vuelve a leer: %d huesos" % len(arm.data.bones))
    ok(nombres == esperados and all("mixamorig" in b.name for b in arm.data.bones), "nombres mixamorig iguales a los del donante")
    clips = {a.name.split("_")[0] for a in bpy.data.actions}
    ok({"idle", "walk", "hablar"} <= clips, "clips: %s" % ", ".join(sorted(a.name for a in bpy.data.actions)))
    W = V.pesos_de(mallas)
    ok(all(w and abs(sum(w.values()) - 1) < 0.02 and len(w) <= 4 for w in W), "pesos: suman 1 y como mucho 4 huesos")
    res = V.revisar(glb)
    ok(all(c for c, _ in res), "revisar sin FALLO: %s" % "; ".join(t for c, t in res if not c))
    _, mallas = V.abrir_rig(glb)
    P = V.deformados(mallas)
    W = V.pesos_de(mallas)
    cruzados = sum(1 for p, w in zip(P, W) if abs(p[0]) > 0.045 and
                   sum(v for k, v in w.items() if V.corto(k).startswith("Right" if p[0] > 0 else "Left")) > 0.25)
    ok(cruzados == 0, "lados cruzados: %d vértices" % cruzados)
    tabla = R.poses("prueba_sint_bip")
    ok(tabla[0].startswith("reposo") and " 0 aristas" in tabla[0], "poses: en reposo no se estira nada")

    mensaje("prueba_sint_bip", toca(lambda f: f["extremidades"].pop("Leg")), "faltan: Leg", "falta una articulación")
    mensaje("prueba_sint_bip", toca(lambda f: f["extremidades"]["Leg"].__setitem__(2, 0.6)), "más bajo que", "rodilla por encima de la cadera")
    mensaje("prueba_sint_bip", toca(lambda f: f["extremidades"]["Hand"].__setitem__(0, -0.2)), "x > 0", "lado equivocado")
    mensaje("prueba_sint_bip", lambda t: t.replace("{", "{,", 1), "no es JSON", "JSON roto")
    mensaje("prueba_sint_bip", toca(lambda f: f.__setitem__("donante", "arte/no_hay.glb")), "No existe el donante", "donante que no está")


def prueba_cuadrupedo():
    d = limpio("prueba_sint_cuad")
    entrada = os.path.join(d, "entrada.glb")
    M.exportar_malla(bestia(), entrada)
    f = R.hacer_ficha(entrada, "prueba_sint_cuad", forzar=True)
    ok(f["tipo"] == "cuadrupedo" and f["giro_z"] == 0, "tipo %s, giro %d" % (f["tipo"], f["giro_z"]))
    k, m = f["escala"], f["medidas"]
    largo = (m["ytra"] - m["ydel"]) / k
    e = 100 * abs(largo - (CUAD["ytra"] - CUAD["ydel"])) / largo
    ok(e < 6, "distancia entre patas delanteras y traseras: %.1f %% de error" % e)
    for n in ("barriga", "lomo"):
        e = 100 * abs(m[n] / k - CUAD[n]) / 1.2
        ok(e < 6, "%s: %.1f %% del alto de error" % (n, e))
    e = max(abs(abs(p[0]) / k - CUAD["patax"]) for p in f["patas"].values()) / 1.2 * 100
    ok(e < 5, "x de las patas: %.1f %% de error" % e)
    glb = R.rigear("prueba_sint_cuad")
    arm, mallas = V.abrir_rig(glb)
    ok(len(arm.data.bones) == 51 and "Ear4.L" in arm.data.bones and "BackLowerLeg.R" in arm.data.bones,
       "Wolf: %d huesos" % len(arm.data.bones))
    ok(len(bpy.data.actions) >= 14, "clips del Wolf: %d" % len(bpy.data.actions))
    res = V.revisar(glb)
    ok(all(c for c, _ in res), "revisar sin FALLO: %s" % "; ".join(t for c, t in res if not c))
    mensaje("prueba_sint_cuad", toca(lambda f: f["medidas"].__setitem__("ytra", -9)), "tiene que ser mayor", "patas traseras delante")


def prueba_rigido():
    d = limpio("prueba_sint_cofre")
    entrada = os.path.join(d, "entrada.glb")
    M.exportar_malla(cofre(), entrada)
    f = R.hacer_ficha(entrada, "prueba_sint_cofre", tipo="rigido", forzar=True)
    ok(len(f["piezas"]) == 2, "dos piezas sueltas: %d" % len(f["piezas"]))
    glb = R.rigear("prueba_sint_cofre")
    arm, mallas = V.abrir_rig(glb)
    W = V.pesos_de(mallas)
    ok(len(arm.data.bones) == 2 and all(len(w) == 1 for w in W), "rígido: 2 huesos y un hueso por vértice")
    res = V.revisar(glb)
    ok(all(c for c, _ in res), "revisar rígido sin FALLO")


if __name__ == "__main__":
    t0 = time.time()
    for prueba in (prueba_bipedo, prueba_cuadrupedo, prueba_rigido):
        try:
            prueba()
        except Exception as x:
            traceback.print_exc()
            ok(False, "%s se rompe: %s" % (prueba.__name__, x))
    print("PRUEBA %s: %d fallos en %.0f s" % ("BIEN" if not FALLOS else "MAL", len(FALLOS), time.time() - t0))
    if FALLOS:
        sys.exit(1)
