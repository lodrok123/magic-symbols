# -*- coding: utf-8 -*-
"""Cámaras, luz suave y render sobre el fondo gris cálido de la lámina."""
import math
import os
import sys
import tempfile
import bpy
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util

FONDO = np.array([224, 214, 211], np.float32) / 255.0


def preparar(muestras=24):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = muestras
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    if sc.world is None or sc.world.name != "FondoVibora":
        w = bpy.data.worlds.new("FondoVibora")
        w.use_nodes = True
        bg = w.node_tree.nodes["Background"]
        bg.inputs["Color"].default_value = (0.82, 0.76, 0.74, 1)
        bg.inputs["Strength"].default_value = 0.62
        sc.world = w
    for nom, rot, fuerza, color in (
            ("SolVibora", (38, 28, 0), 2.3, (1.0, 0.95, 0.88)),
            ("RellenoVibora", (60, -55, 0), 0.6, (0.86, 0.88, 1.0))):
        if nom not in bpy.data.objects:
            l = bpy.data.lights.new(nom, "SUN")
            l.energy = fuerza
            l.color = color
            l.angle = math.radians(40)
            o = bpy.data.objects.new(nom, l)
            o.rotation_euler = [math.radians(a) for a in rot]
            sc.collection.objects.link(o)
    if "CamVibora" not in bpy.data.objects:
        c = bpy.data.cameras.new("CamVibora")
        o = bpy.data.objects.new("CamVibora", c)
        sc.collection.objects.link(o)
    sc.camera = bpy.data.objects["CamVibora"]


def _render(w, h):
    """Devuelve (rgb sobre fondo, alfa)."""
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = w, h
    ruta = os.path.join(tempfile.gettempdir(), "vibora_render_%d.png" % os.getpid())
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    img = util.cargar(ruta)
    os.remove(ruta)
    a = img[:, :, 3:4]
    return (img[:, :, :3] * a + FONDO * (1 - a)).astype(np.float32), a[:, :, 0]


def orto(ojo, derecha, arriba, ancho, w, h):
    """Cámara ortográfica centrada en 'ojo' mirando según derecha x arriba."""
    cam = bpy.context.scene.camera
    r, u = Vector(derecha), Vector(arriba)
    atras = r.cross(u)
    from mathutils import Matrix
    m = Matrix((r, u, atras)).transposed().to_4x4()
    m.translation = Vector(ojo) + atras * 10
    cam.matrix_world = m
    cam.data.type = "ORTHO"
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.ortho_scale = ancho
    return _render(w, h)


def perspectiva(objetivo, azimut, elevacion, distancia, focal, w, h):
    """azimut 0 = de frente (desde -Y), 90 = desde +X (perfil, cabeza a la izquierda)."""
    cam = bpy.context.scene.camera
    az, el = math.radians(azimut), math.radians(elevacion)
    d = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.lens = focal
    cam.location = Vector(objetivo) + d * distancia
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    return _render(w, h)
