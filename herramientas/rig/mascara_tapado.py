"""Máscara de lo que TAPA una prenda ya encajada, vista de frente y de espalda (3/12/2026, chaleco de la skin roja).

Pablo: «está un poco contaminado el chaleco. Creo que están mezclados con la camisa blanca». Las zonas de la camisa eran cajas (alto / x) y el chaleco tiene
un escote en V: dentro del escote faltaban trozos de camisa (se veía el forro del chaleco) y fuera de él sobraban (la camisa lo atravesaba). Con esta máscara
`montar_ropa_glb.gd` (regla `mapa` de las zonas) apaga exactamente la camisa que queda debajo de la prenda y deja la del escote entera.

    blender -b --factory-startup --python herramientas/rig/mascara_tapado.py -- <prenda.glb> <salida.png>

Imagen de PROFUNDIDAD: canal ROJO = fondo de lo primero que toca un rayo de frente, VERDE = lo mismo de espalda; el fondo va de −0,25 (0) a +0,25 (1),
delante negativo; sin prenda, rojo 1 y verde 0. Caja fija (la misma que va en `mapa_caja` de la regla): x de −0,30 a 0,30, alto de 1,40 (fila 0) a 0,95,
3 mm por píxel. Quien la lee compara con el fondo de cada punto de la camisa: está tapado si la prenda queda por delante de él (o a menos de 1 cm por
detrás: ahí la camisa la atravesaría). Por el escote el rayo llega al forro de la espalda, muy por detrás de la camisa: «a la vista».
"""
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

X0, ALTO1, ALTO0, PASO = -0.30, 1.40, 0.95, 0.003
F0, F1 = -0.25, 0.25


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1:]
    prenda, salida = args[:2]
    # 3/12: con `espinilla`, la prenda montada viene acortada (jugadora_intermedia) y la máscara se hace sin acortar, que es donde se parten las zonas.
    estirar = lambda p: p
    if "espinilla" in args[2:]:
        import os
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import espinilla_intermedia
        import muslos_intermedia

        def estirar(p):
            # deshace la espinilla corta y (3/12) la cadera y la cintura más anchas; el muslo no llega a la caja de la máscara (de 0,95 a 1,40)
            z = espinilla_intermedia.alargar(p.z, 1.7)
            x, y = muslos_intermedia.cadera_inversa(p.x / 1.7, p.y / 1.7, z / 1.7)
            return Vector((x * 1.7, y * 1.7, z))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=prenda)
    vs, ts = [], []
    for o in bpy.data.objects:
        if o.type != "MESH" or not o.data.materials:
            continue
        n0 = len(vs)
        vs += [estirar(o.matrix_world @ v.co) for v in o.data.vertices]
        o.data.calc_loop_triangles()
        ts += [tuple(n0 + i for i in t.vertices) for t in o.data.loop_triangles]
    arbol = BVHTree.FromPolygons(vs, ts, all_triangles=True)
    ancho = int(round((0.60) / PASO))
    alto = int(round((ALTO1 - ALTO0) / PASO))
    img = bpy.data.images.new("tapado", ancho, alto, alpha=False, is_data=True)
    px = [0.0] * (ancho * alto * 4)
    n = [0, 0]
    for j in range(alto):
        z = ALTO1 - (j + 0.5) * PASO
        for i in range(ancho):
            x = X0 + (i + 0.5) * PASO
            d = arbol.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))
            t = arbol.ray_cast(Vector((x, 2.0, z)), Vector((0, -1, 0)))
            k = ((alto - 1 - j) * ancho + i) * 4      # Blender guarda las filas de abajo arriba
            px[k] = 1.0
            if d[0] is not None:
                px[k] = min(1.0, max(0.0, (d[0].y - F0) / (F1 - F0)))
                n[0] += 1
            if t[0] is not None:
                px[k + 1] = min(1.0, max(0.0, (t[0].y - F0) / (F1 - F0)))
                n[1] += 1
            px[k + 3] = 1.0
    img.pixels = px
    img.filepath_raw = salida
    img.file_format = "PNG"
    img.save()
    print("MASCARA %s: %dx%d, delante %d px, detrás %d px" % (salida, ancho, alto, n[0], n[1]))


main()
