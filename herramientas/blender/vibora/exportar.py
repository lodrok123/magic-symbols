# -*- coding: utf-8 -*-
"""Animaciones cortas y exportación a arte/modelos/vibora/vibora.glb.

  blender --background output/vibora_modelo/vibora_rig.blend --python herramientas/blender/vibora/exportar.py

Animaciones (30 fps):
  reposo        2 s en bucle: respira y asoma un poco la cabeza.
  morder        0,5 s, una vez: recoge el cuello, lanza la cabeza con la boca a 40° y vuelve.
  boca_abierta  postura fija (la cabeza del dibujo, boca abierta).
  enroscada     postura fija.
  erguida       postura fija (la principal del dibujo).
Las posturas se giran y centran para que la cabeza mire igual que en reposo (-Y; en Godot +Z) y el
origen quede bajo la parte apoyada.

Los .blend se quedan en output/: en arte/ solo entra el GLB.
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma
import esqueleto as esq
import poses

DESTINO = os.path.join(util.RAIZ, "arte", "modelos", "vibora")
ANCHO_TEXTURA = 2048
FPS = 30
COLA = esq.D_COL[-1] - forma.LARGO / 2          # y de la punta de la cola en reposo


# ---------------------------------------------------------------- posturas para el juego
def centrar(T):
    """Gira la postura para que la cabeza mire a -Y y la centra sobre la parte apoyada."""
    f = -T["Cabeza"][:3, :3] @ np.array([0.0, 1.0, 0.0])
    a = -math.atan2(f[0], -f[1])
    G = np.eye(4)
    G[:2, :2] = [[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]]
    pts = []
    for n in esq.NOMBRES_COL:
        p = (T[n] @ np.append(np.array(esq.junta(n)), 1))[:3]
        if p[2] < 0.3:
            pts.append(p)
    pts = np.array(pts)
    medio = (pts.min(axis=0) + pts.max(axis=0)) / 2
    G[:2, 3] = -(G[:2, :2] @ medio[:2])
    return {n: (np.eye(4) if n == "Raiz" else G @ M) for n, M in T.items()}


def respiracion(t):
    """t en 0..1."""
    ola = math.sin(2 * math.pi * t)
    asoma = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    T = poses.reposo()
    for i, n in enumerate(esq.NOMBRES_COL):
        s = 1 + 0.04 * ola * math.sin(math.pi * min(max((i + 1) / 17, 0), 1))
        j = np.array(esq.junta(n))
        M = np.eye(4)
        M[:3, :3] = np.diag([s, 1.0, s])
        M[:3, 3] = j + (0, 0, (s - 1) * esq.Z_EJE) - M[:3, :3] @ j
        T[n] = M
    nuca = np.array(esq.junta("Cabeza"))
    a = math.radians(-4.0 * asoma)                       # -X levanta el morro
    R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    H = np.eye(4)
    H[:3, :3] = R
    H[:3, 3] = nuca + (0, -0.05 * asoma, 0.008 * asoma) - R @ nuca
    for n in ["Cabeza", "Mandibula", "Colmillo_D", "Colmillo_I"] + esq.PARPADOS:
        T[n] = H @ T[n]
    for n, h in esq.BISAGRA_COLMILLO.items():
        T[n] = H
    return T


def _recta(z=esq.Z_EJE):
    return [[0, y, z] for y in np.linspace(-forma.LARGO / 2 + esq.D_NUCA, COLA, 7)]


# claves de la mordida: (fotograma, puntos, (giro, cabeceo, alabeo), boca, colmillos, avance)
def _claves_mordida():
    y0 = -forma.LARGO / 2 + esq.D_NUCA
    recta = _recta()
    recogida = [[0, y0, 0.46], [0.07, y0 + 0.2, 0.36], [0.13, y0 + 0.42, 0.21], [0.02, y0 + 0.75, 0.18],
                [-0.07, y0 + 1.2, 0.18], [0, y0 + 1.8, 0.18], [0, COLA, 0.18]]
    lanzada = [[0, y0, 0.30], [0, y0 + 0.3, 0.24], [0, y0 + 0.6, 0.18], [0, y0 + 0.9, 0.18],
               [0, y0 + 1.4, 0.18], [0, y0 + 2.0, 0.18], [0, COLA, 0.18]]
    return [(0, recta, (0, 0, 0), 0, 0.0, 0.0),
            (5, recogida, (0, 6, 0), 22, 0.8, 0.0),
            (8, lanzada, (0, -4, 0), 40, 1.0, 0.30),
            (10, lanzada, (0, -10, 0), 34, 1.0, 0.33),
            (12, lanzada, (0, -6, 0), 6, 0.2, 0.20),
            (15, recta, (0, 0, 0), 0, 0.0, 0.0)]


def mordida(f):
    claves = _claves_mordida()
    for a, b in zip(claves, claves[1:]):
        if a[0] <= f <= b[0]:
            break
    t = (f - a[0]) / (b[0] - a[0])
    t = t * t * (3 - 2 * t)
    mez = lambda x, y: (np.array(x, float) * (1 - t) + np.array(y, float) * t)
    pts, cab = mez(a[1], b[1]), mez(a[2], b[2])
    T = poses.colocar(pts.tolist(), cab.tolist(), float(mez(a[3], b[3])), colmillos=float(mez(a[4], b[4])))
    # la cola no se mueve del sitio: el cuerpo se recoge y se estira desde ella
    n = esq.NOMBRES_COL[-1]
    fin = (T[n] @ np.append(np.array(esq.junta(n)) + (0, esq.LARGOS[-1], 0), 1))[:3]
    d = np.array([-fin[0], COLA - fin[1] - float(mez(a[5], b[5])), 0.0])
    for k in T:
        if k != "Raiz":
            T[k] = T[k].copy()
            T[k][:3, 3] += d
    return T


def animaciones():
    datos = poses.leer()
    fija = lambda nombre: [centrar(poses.postura(nombre, datos[nombre]))] * 2
    return {
        "reposo": [respiracion(f / 60) for f in range(61)],
        "morder": [mordida(f) for f in range(16)],
        "boca_abierta": fija("cabeza"),
        "enroscada": fija("enroscada"),
        "erguida": fija("principal"),
    }


def crear_acciones():
    bpy.context.scene.render.fps = FPS
    arm = bpy.data.objects["Esqueleto"]
    ad = arm.animation_data_create()
    for nombre, cuadros in animaciones().items():
        accion = bpy.data.actions.new(nombre)
        ad.action = accion
        antes = {}
        for f, T in enumerate(cuadros):
            poses.aplicar(T)
            for pb in arm.pose.bones:
                q = Quaternion(pb.rotation_quaternion)
                if pb.name in antes and q.dot(antes[pb.name]) < 0:
                    q.negate()
                    pb.rotation_quaternion = q
                antes[pb.name] = q
                for canal in ("location", "rotation_quaternion", "scale"):
                    pb.keyframe_insert(canal, frame=f)
        ad.action = None
        pista = ad.nla_tracks.new()
        pista.name = nombre
        pista.strips.new(nombre, 0, accion)
        pista.mute = True
    poses.aplicar(poses.reposo())


# ---------------------------------------------------------------- texturas
def _imagen_de(material, normal):
    nt = bpy.data.materials[material].node_tree
    for n in nt.nodes:
        if n.type == "TEX_IMAGE" and ("normal" in n.image.name) == normal:
            return n
    return None


def reducir_texturas(ancho):
    """Deja en el material de la piel copias de color y normal a 'ancho' px (las originales, intactas)."""
    for normal, nombre in ((False, "color"), (True, "normal")):
        nodo = _imagen_de("Piel", normal)
        img = bpy.data.images.load(os.path.join(util.SALIDA, "mapas", nombre + ".png"), check_existing=False)
        img.scale(ancho, ancho // 2)
        img.filepath_raw = os.path.join(util.SALIDA, "mapas", "%s_%d.png" % (nombre, ancho))
        img.file_format = "PNG"
        img.save()
        if normal:
            img.colorspace_settings.name = "Non-Color"
        img.name = "vibora_" + nombre + "_juego"
        nodo.image = img


def comparar_texturas():
    """Primer plano del cuello y el lomo con 4096 y con 2048, y la diferencia."""
    import luces
    luces.preparar()
    obj = forma.mundo(150, 0, 25)
    a, _ = luces.perspectiva(obj, 45, 30, 3.0, 100, 900, 700)
    reducir_texturas(ANCHO_TEXTURA)
    b, _ = luces.perspectiva(obj, 45, 30, 3.0, 100, 900, 700)
    dif = np.abs(a - b)
    print("TEXTURA diferencia media 4096-%d: %.2f niveles de 255 (p99 %.1f)"
          % (ANCHO_TEXTURA, dif.mean() * 255, np.percentile(dif, 99) * 255))
    sep = np.zeros((700, 8, 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_texturas.png"), np.hstack([a, sep, b]))


def exportar():
    os.makedirs(DESTINO, exist_ok=True)
    comparar_texturas()                                # deja puestas las de 2048
    crear_acciones()
    bpy.ops.object.select_all(action="DESELECT")
    for n in ("ViboraRaiz", "Esqueleto", "Vibora"):
        bpy.data.objects[n].hide_set(False)
        bpy.data.objects[n].select_set(True)
    ruta = os.path.join(DESTINO, "vibora.glb")
    bpy.ops.export_scene.gltf(
        filepath=ruta, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
        export_optimize_animation_size=False, export_skins=True, export_vertex_color="MATERIAL",
        export_image_format="AUTO", export_extras=False, export_cameras=False, export_lights=False)
    print("GLB", ruta, "%.2f MB" % (os.path.getsize(ruta) / 1e6))


if __name__ == "__main__":
    exportar()
