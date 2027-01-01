"""Pone en fila las nueve piezas de casa junto a un cilindro de 1,0 u (la jugadora) y saca imágenes.

    & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup `
        -P herramientas\\terra_fina_hogar\\vista_hogar.py
"""
import math
from pathlib import Path

import bpy
from mathutils import Vector

RAIZ = Path(__file__).resolve().parents[2]
PIEZAS_DIR = RAIZ / "arte" / "terra_fina_pueblo" / "hogar"
SALIDA = RAIZ / "docs" / "capturas" / "terrafina_hogar_2026-12-30"
FILA = ["cama_moura", "manta_rombos", "cojin_capitone", "saco_grano", "cesta_ropa", "cesta_asa",
        "hogaza", "tarta_castanas", "racimo_uvas"]
HUECO = 0.12


def liso(nombre, color):
    m = bpy.data.materials.new(nombre)
    m.diffuse_color = color
    return m


bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene

# La jugadora: cilindro de 1,0 u
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.14, depth=1.0, location=(0, 0, 0.5))
bpy.context.object.data.materials.append(liso("jugadora", (0.75, 0.25, 0.2, 1)))
x = 0.14 + HUECO

for nombre in FILA:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(PIEZAS_DIR / (nombre + ".gltf")))
    o = [n for n in bpy.data.objects if n not in antes and n.type == "MESH"][0]
    bpy.context.view_layer.update()
    caja = [o.matrix_world @ Vector(c) for c in o.bound_box]
    ancho = max(v.x for v in caja) - min(v.x for v in caja)
    o.location.x += x + ancho / 2
    x += ancho + HUECO

izquierda, derecha = -0.14, x - HUECO
centro = Vector(((izquierda + derecha) / 2, 0, 0.45))
largo = derecha - izquierda

bpy.ops.mesh.primitive_plane_add(size=1, location=(centro.x, 0, -0.001))
suelo = bpy.context.object
suelo.scale = (largo + 0.8, 2.0, 1)
suelo.data.materials.append(liso("suelo", (0.32, 0.34, 0.30, 1)))

escena.render.engine = "BLENDER_WORKBENCH"
escena.display.shading.light = "STUDIO"
escena.display.shading.color_type = "TEXTURE"
escena.display.shading.show_cavity = True
escena.view_settings.view_transform = "Standard"
escena.world = bpy.data.worlds.new("fondo")
escena.world.color = (0.05, 0.05, 0.05)
cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
escena.collection.objects.link(cam)
escena.camera = cam
cam.data.type = "ORTHO"
SALIDA.mkdir(parents=True, exist_ok=True)

# nombre: (azimut desde el frente, elevación, ancho, alto de imagen, margen)
VISTAS = {
    "tres_cuartos": (-30, 30, 2200, 1100, 1.0),
    "frente": (0, 4, 2200, 800, 1.04),
    "planta": (0, 90, 2200, 900, 1.04),
}
for nombre, (azimut, elevacion, w, h, margen) in VISTAS.items():
    a, e = math.radians(azimut), math.radians(elevacion)
    hacia = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = centro + hacia * 10
    # el giro se da por ángulos: así la planta sale con el fondo arriba
    cam.rotation_euler = (math.radians(90 - elevacion), 0, a)
    cam.data.ortho_scale = largo * margen
    escena.render.resolution_x, escena.render.resolution_y = w, h
    escena.render.filepath = str(SALIDA / ("hogar_%s.png" % nombre))
    bpy.ops.render.render(write_still=True)
    print("IMAGEN", escena.render.filepath)
