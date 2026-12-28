"""27/12/2026 · Gatipedro: rutas, ejes, escena y render comunes a modelo.py, clips.py, hojas.py y comprobar.py.

Ejes del ANIMAL que se usan en las poses: (arriba, delante, lado). En Blender el gato mira a -Y, su izquierda es +X y arriba es +Z.
"""
import os
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

FPS = 30
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
LINCE = os.path.join(RAIZ, "arte", "modelos", "lince.glb")
SALIDA = os.path.join(RAIZ, "output", "gatipedro", "trabajo")      # con .gdignore: Godot no importa lo de aquí
DOCS = os.path.join(RAIZ, "docs", "conceptos", "gatipedro")
HOJAS = os.path.join(DOCS, "hojas")
GLB_SALIDA = os.path.join(SALIDA, "gatipedro.glb")
GLB_FINAL = os.path.join(RAIZ, "arte", "modelos", "gatipedro.glb")
BLEND_MODELO = os.path.join(SALIDA, "gatipedro_modelo.blend")
BLEND_CLIPS = os.path.join(SALIDA, "gatipedro_clips.blend")

# Escala del juego: el gato mide 0,65 u de alto para las 3,84 u del modelo.
ALTO_MODELO = 3.84
ALTO_JUEGO = 0.65
U_JUEGO = ALTO_JUEGO / ALTO_MODELO          # u de juego por u de modelo

ORIGINALES = ["Attack", "Death", "Eating", "Gallop", "Gallop_Jump", "Idle", "Idle_2", "Idle_2_HeadLow", "Idle_HitReact1",
              "Idle_HitReact2", "Jump_ToIdle", "Walk"]

# Huesos nuevos
LENGUAS = ["Lengua%d" % i for i in range(1, 9)]
NUEVOS = ["Jaw", "Lenguita", "Parpado.L", "Parpado.R", "OjoSusto.L", "OjoSusto.R", "Barriga", "Barriga2", "Barriga3", "Vientre", "Erizo", "Erizo2", "Erizo3"] + LENGUAS
OCULTOS = ["Parpado.L", "Parpado.R", "OjoSusto.L", "OjoSusto.R", "Vientre"]
NADA = 0.001                                # escala de «oculto» (nunca 0)

# Reparto de huesos de la piel de la cara (boca, párpados, mandíbula) y de la frente donde nace el cuerno (media medida a 0,17 u de su base)
PESOS_CARA = {"Head": 0.30, "Neck3": 0.27, "Neck2": 0.215, "Neck1": 0.215}
PESOS_CUERNO = {"Head": 0.43, "Neck3": 0.33, "Neck2": 0.16, "Neck1": 0.08}

# Lengua recogida, en coordenadas de Blender
LENGUA_X = 0.32
LENGUA_RAIZ = Vector((LENGUA_X, -1.90, 1.390))
LENGUA_PUNTA = Vector((LENGUA_X, -2.13, 1.390))
LENGUA_ANCHO = 0.215                        # semiancho
LENGUA_GRUESO = 0.085                       # semigrueso
BISAGRA = Vector((LENGUA_X, -1.86, 1.50))   # giro de la mandíbula


def B(arriba, delante, lado=0.0):
    """(arriba, delante, lado a su izquierda) → vector de Blender."""
    return Vector((lado, -delante, arriba))


def carpeta_de_trabajo():
    os.makedirs(SALIDA, exist_ok=True)
    ig = os.path.join(SALIDA, ".gdignore")
    if not os.path.exists(ig):
        open(ig, "w").close()


def abrir_lince():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=LINCE)
    return preparar()


def preparar():
    """Armadura y malla de la escena abierta, sin la esfera que mete el importador y sin pistas."""
    sc = bpy.context.scene
    for o in list(sc.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    arm = next(o for o in sc.objects if o.type == "ARMATURE")
    for pb in arm.pose.bones:
        pb.custom_shape = None
        pb.rotation_mode = "QUATERNION"
    ad = arm.animation_data or arm.animation_data_create()
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    ad.action = None
    malla = max((o for o in sc.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    return arm, malla


def poner_accion(arm, a):
    ad = arm.animation_data
    ad.action = a
    if a is not None and len(a.slots):
        ad.action_slot = a.slots[0]


def reposo(arm):
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.scale = (1, 1, 1)


def ocultar_extras(arm):
    for n in OCULTOS:
        if n in arm.pose.bones:
            arm.pose.bones[n].scale = (NADA, NADA, NADA)


def suave(u):
    return u * u * (3.0 - 2.0 * u)


def srgb(c):
    """Color 0-255 → lineal (para materiales)."""
    def f(x):
        x /= 255.0
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)


# ───────────────────────────── render ─────────────────────────────
CREMA = (0.96, 0.90, 0.79)
VISTA_LAMINA = Vector((0.74, -0.66, 0.16))     # desde su izquierda y algo delante: se le ve mirando a la izquierda
VISTA_JUEGO = Vector((0.45, -0.46, 0.76))      # unos 50° sobre el horizonte


class Camara:
    def __init__(self, ancho, alto, muestras=12):
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_EEVEE"
        sc.eevee.taa_render_samples = muestras
        sc.render.film_transparent = True
        sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x, sc.render.resolution_y = ancho, alto
        sc.render.resolution_percentage = 100
        sc.render.image_settings.file_format = "PNG"
        sc.render.image_settings.color_mode = "RGBA"
        w = bpy.data.worlds.new("luz")
        w.use_nodes = True
        fondo = w.node_tree.nodes["Background"]
        fondo.inputs["Color"].default_value = (0.75, 0.72, 0.70, 1)
        fondo.inputs["Strength"].default_value = 1.05
        sc.world = w
        for nombre, rot, fuerza in (("sol", (48, 0, 35), 2.4), ("relleno", (65, 0, -60), 0.8)):
            l = bpy.data.lights.new(nombre, "SUN")
            l.energy = fuerza
            l.use_shadow = nombre == "sol"
            o = bpy.data.objects.new(nombre, l)
            o.rotation_euler = [math.radians(a) for a in rot]
            sc.collection.objects.link(o)
        cam = bpy.data.cameras.new("camara")
        cam.type = "ORTHO"
        self.obj = bpy.data.objects.new("camara", cam)
        sc.collection.objects.link(self.obj)
        sc.camera = self.obj
        self.tmp = os.path.join(SALIDA, "_tmp_render.png")
        # sombra de contacto plana
        me = bpy.data.meshes.new("sombra")
        n = 48
        me.from_pydata([(math.cos(2 * math.pi * i / n) * 0.95, math.sin(2 * math.pi * i / n) * 1.85, -0.015) for i in range(n)], [], [list(range(n))])
        m = bpy.data.materials.new("sombra")
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = srgb((214, 190, 152))
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(em.outputs[0], out.inputs[0])
        me.materials.append(m)
        self.sombra = bpy.data.objects.new("sombra", me)
        sc.collection.objects.link(self.sombra)

    def foto(self, centro, direccion, escala):
        d = Vector(direccion).normalized()
        self.obj.location = Vector(centro) + d * 40
        self.obj.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        self.obj.data.ortho_scale = escala
        self.obj.data.clip_end = 200
        sc = bpy.context.scene
        sc.render.filepath = self.tmp
        bpy.ops.render.render(write_still=True)
        return leer_png(self.tmp)


def leer_png(ruta):
    """RGBA en coma flotante, fila 0 = arriba."""
    img = bpy.data.images.load(ruta, check_existing=False)
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(h, w, 4)[::-1].copy()


def sobre_crema(a):
    fondo = np.array(CREMA, dtype=np.float32)
    alfa = a[:, :, 3:4]
    return a[:, :, :3] * alfa + fondo * (1 - alfa)


def guardar_png(rgb, ruta):
    h, w = rgb.shape[:2]
    img = bpy.data.images.new("hoja", w, h, alpha=True)
    a = np.ones((h, w, 4), dtype=np.float32)
    a[:, :, :3] = np.clip(rgb[::-1], 0, 1)
    img.pixels.foreach_set(a.ravel())
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    img.filepath_raw = ruta
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


DIGITOS = {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001",
           "5": "111100111001111", "6": "111100111101111", "7": "111001001001001", "8": "111101111101111", "9": "111101111001111"}


def escribir(rgb, texto, x, y, t=6):
    """Cifras de 3x5 en verde oscuro (para numerar las poses)."""
    color = np.array((0.14, 0.25, 0.10), dtype=np.float32)
    for c in texto:
        patron = DIGITOS.get(c)
        if patron:
            for i, b in enumerate(patron):
                if b == "1":
                    rgb[y + (i // 3) * t:y + (i // 3 + 1) * t, x + (i % 3) * t:x + (i % 3 + 1) * t] = color
        x += 4 * t


def rejilla(celdas, rotulos, columnas=3):
    """Monta las celdas (RGB) con su número debajo, en filas de `columnas`."""
    h, w = celdas[0].shape[:2]
    pie = 44
    filas = (len(celdas) + columnas - 1) // columnas
    hoja = np.ones((filas * (h + pie), columnas * w, 3), dtype=np.float32) * np.array(CREMA, dtype=np.float32)
    for i, (c, r) in enumerate(zip(celdas, rotulos)):
        fy, fx = (i // columnas) * (h + pie), (i % columnas) * w
        hoja[fy:fy + h, fx:fx + w] = c
        escribir(hoja, r, fx + w // 2 - len(r) * 12, fy + h + 5)
    for f in range(1, filas):
        hoja[f * (h + pie) - 1:f * (h + pie) + 1, :] = (0.72, 0.60, 0.30)
    return hoja
