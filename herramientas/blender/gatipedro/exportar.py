"""27/12/2026 · Gatipedro, parte D: exporta gatipedro_clips.blend a gatipedro.glb (25 clips con su nombre exacto). En el GLB, en reposo,
los párpados, los ojos de susto y la bola del vientre quedan escondidos y la lengua recogida."""
import json
import os
import struct
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *   # noqa: F401,F403

RECOGIDA = 0.60
NUEVOS_CLIPS = ["Marcha5", "Dormido", "Sal", "Ronroneo", "Susto", "Goteo", "Lenguetazo", "Estornudo", "Pesadilla", "Alerta",
                "Despertar", "Giro180", "Capturado"]


def main():
    bpy.ops.wm.open_mainfile(filepath=BLEND_CLIPS)
    bpy.context.scene.render.fps = FPS
    arm, malla = preparar()
    ad = arm.animation_data
    acciones = {}
    for a in list(bpy.data.actions):
        acciones[a.name.split("_Armature")[0].split("_AnimalArmature")[0]] = a
    faltan = [n for n in ORIGINALES + NUEVOS_CLIPS if n not in acciones]
    if faltan:
        raise SystemExit("Faltan acciones: %s (hay %s)" % (faltan, [a.name for a in bpy.data.actions]))
    for n in ORIGINALES + NUEVOS_CLIPS:
        a = acciones[n]
        a.name = n
        pista = ad.nla_tracks.new()
        pista.name = n
        tira = pista.strips.new(n, int(round(a.frame_range[0])), a)
        tira.name = n
        if len(a.slots):
            tira.action_slot = a.slots[0]
        pista.mute = True
    poner_accion(arm, None)
    reposo(arm)
    for o in bpy.context.scene.objects:
        o.select_set(o in (arm, malla))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=GLB_SALIDA, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                              export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_optimize_animation_size=False, export_optimize_animation_keep_anim_armature=True,
                              export_anim_slide_to_zero=True, export_def_bones=False, export_image_format="AUTO", export_morph=False)
    esconder_en_reposo(GLB_SALIDA)
    print("GLB", GLB_SALIDA, os.path.getsize(GLB_SALIDA), "bytes")


def esconder_en_reposo(ruta):
    """Escribe la escala de reposo de los huesos ocultos y de la lengua en los nodos del GLB."""
    with open(ruta, "rb") as f:
        d = f.read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    resto = d[20 + n:]
    for nodo in j["nodes"]:
        if nodo.get("name") in OCULTOS:
            nodo["scale"] = [NADA] * 3
        elif nodo.get("name") == "Lengua1":
            nodo["scale"] = [RECOGIDA] * 3
    txt = json.dumps(j, separators=(",", ":")).encode("utf-8")
    txt += b" " * (-len(txt) % 4)
    cuerpo = struct.pack("<II", len(txt), 0x4E4F534A) + txt + resto
    with open(ruta, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + len(cuerpo)) + cuerpo)


main()
