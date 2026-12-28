# -*- coding: utf-8 -*-
"""Mide el loberno actual (arte/modelos/emberheart.glb, SOLO LECTURA) y lo retrata.

  lanzar.ps1 herramientas/blender/loberno/medir_wolf.py
Salidas: output/loberno/wolf.json (huesos en reposo en mundo, caja, frente, cruz, clips) y
output/loberno/capturas/actual_{lado,frente,tres_cuartos,juego}.png (la de lado, con el esqueleto encima).
"""
import os
import sys
import json
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

GLB = os.path.join(T.RAIZ, "arte", "modelos", "emberheart.glb")
# cadenas que se dibujan sobre la vista de lado (lado +X y centro)
ANCHO_VISTA = 8.0          # unidades visibles a lo ancho
CENTRO = (0.0, 0.3, 1.7)


def importar():
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=GLB)
    arm = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"][0]
    malla = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent == arm][0]
    for o in list(bpy.context.scene.objects):   # la icoesfera que usa el importador para pintar huesos
        if o.type == "MESH" and o != malla:
            bpy.data.objects.remove(o, do_unlink=True)
    return arm, malla


def datos(arm, malla):
    M = arm.matrix_world
    huesos = [{"nombre": b.name, "padre": b.parent.name if b.parent else None,
               "cabeza": [round(float(v), 4) for v in (M @ b.head_local)],
               "cola": [round(float(v), 4) for v in (M @ b.tail_local)]} for b in arm.data.bones]
    co = np.array([malla.matrix_world @ v.co for v in malla.data.vertices])
    lomo = co[(np.abs(co[:, 0]) < 0.15) & (np.abs(co[:, 1] + 0.9) < 0.1)]
    fps = bpy.context.scene.render.fps
    clips = [{"nombre": a.name, "fotogramas": [round(float(a.frame_range[0]), 2), round(float(a.frame_range[1]), 2)],
              "segundos": round(float(a.frame_range[1] - a.frame_range[0]) / fps, 3)} for a in bpy.data.actions]
    return {"archivo": "arte/modelos/emberheart.glb", "esqueleto": arm.name, "n_huesos": len(huesos),
            "malla": {"nombre": malla.name, "vertices": len(malla.data.vertices), "caras": len(malla.data.polygons),
                      "minimo": [round(float(v), 4) for v in co.min(axis=0)],
                      "maximo": [round(float(v), 4) for v in co.max(axis=0)]},
            "frente": "-Y (Z arriba; +X es su costado izquierdo)",
            "altura_cruz": round(float(lomo[:, 2].max()), 4), "altura_cruz_en_y": -0.9,
            "fps": fps, "clips": clips, "huesos": huesos}


def reposo(arm):
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)
    arm.data.pose_position = "REST"
    arm.hide_render = True
    bpy.context.view_layer.update()


def dibujar_huesos(img, huesos, objetivo, ancho, color=(0.0, 0.9, 1.0), rotular=()):
    """Sobre una vista ortográfica de lado (azimut 90): derecha = +Y, arriba = +Z."""
    h, w = img.shape[:2]
    s = w / ancho

    def px(p):
        return ((p[1] - objetivo[1]) * s + w / 2, h / 2 - (p[2] - objetivo[2]) * s)

    for b in huesos:
        n = b["nombre"]
        if n.endswith(".R") or n.startswith("PoleTarget") or n == "Body":
            continue
        a, c = px(b["cabeza"]), px(b["cola"])
        T.dibujo.linea(img, a, c, (0.0, 0.0, 0.0), 5)
        T.dibujo.linea(img, a, c, color, 3)
        T.dibujo.disco(img, a[0], a[1], 4, (1.0, 1.0, 0.0))
    for n in rotular:
        b = next(x for x in huesos if x["nombre"] == n)
        a = px(b["cabeza"])
        T.dibujo.texto(img, a[0] + 6, a[1] - 8, n, escala=2)
    return img


if __name__ == "__main__":
    arm, malla = importar()
    d = datos(arm, malla)
    os.makedirs(T.SALIDA, exist_ok=True)
    with open(os.path.join(T.SALIDA, "wolf.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
    print("WOLF huesos %d, clips %d, cruz %.3f, caja %s %s" % (d["n_huesos"], len(d["clips"]), d["altura_cruz"],
                                                              d["malla"]["minimo"], d["malla"]["maximo"]))
    reposo(arm)
    T.MOTOR = "BLENDER_EEVEE"
    # conserva la textura original: _preparar solo pone material a lo que no lo tiene, así que le damos
    # un 'Col' blanco para que no lo pinte de teja
    T.pintar(malla, "#ffffff")

    lado = T.render_libre(CENTRO, 90, 0, ANCHO_VISTA, 1600, 800)
    lado = dibujar_huesos(lado.copy(), d["huesos"], CENTRO, ANCHO_VISTA,
                          rotular=("Head", "Torso3", "Torso", "Back", "Tail1", "Tail8", "FrontUpperLeg.L",
                                   "FrontLowerLeg.L", "BackLeg.L", "BackUpperLeg.L", "BackLowerLeg.L", "IKFrontLeg.L",
                                   "IKBackLeg.L", "Ear4.L", "Neck1"))
    T.guardar(os.path.join(T.CAPTURAS, "actual_lado.png"), lado)
    T.render_libre(CENTRO, 0, 5, 3.6, 900, 900, salida="actual_frente")
    T.render_libre(CENTRO, 140, 14, 7.0, 1200, 900, salida="actual_tres_cuartos")
    T.render_libre(CENTRO, 42, 40, 7.0, 1200, 900, salida="actual_juego")
    print("CAPTURAS actual_* hechas")
