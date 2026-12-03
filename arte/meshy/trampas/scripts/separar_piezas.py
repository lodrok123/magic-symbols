# Separa un set de Meshy (ya arreglado) en un GLB por pieza, con el origen en el CENTRO DE LA BASE de cada una (3/12/2026).
# Las piezas se reconocen por planta (islas que se solapan en XY) y se nombran por orden de X, con la lista de nombres que se le pasa.
# blender --background --factory-startup --python separar_piezas.py -- <set.glb> <carpeta_salida> <nombre1,nombre2,...>
import sys, os, bpy
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C

args = sys.argv[sys.argv.index("--") + 1:]
glb, carpeta, nombres = args[0], args[1], args[2].split(",")
o = C.importar(glb)
islas = C.separar(o)
grupos = C.grupos_planta(islas, margen=0.002)
grupos = [g for g in grupos if len(g) > 2 or max(C.caja_de(g)[1] - C.caja_de(g)[0]) > 0.05]
cen = lambda g: (C.caja_de(g)[0] + C.caja_de(g)[1]) / 2
grupos.sort(key=lambda g: cen(g).x)
if len(grupos) != len(nombres):
    print("FALLO: %d piezas y %d nombres" % (len(grupos), len(nombres)))
    for g in grupos:
        print("   pieza en", tuple(round(v, 3) for v in cen(g)), "tam", tuple(round(v, 3) for v in C.caja_de(g)[1] - C.caja_de(g)[0]))
    sys.exit(1)
os.makedirs(carpeta, exist_ok=True)
for nombre, g in zip(nombres, grupos):
    mn, mx = C.caja_de(g)
    base = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    for x in g:
        C.hornear(x)
        x.data.transform(Matrix.Translation(-base))
    pieza = C.unir(g, nombre)
    for ob in bpy.context.scene.objects:
        ob.select_set(ob == pieza)
    bpy.context.view_layer.objects.active = pieza
    # textura en JPG (en PNG cada pieza pesaba 3,5–6,8 MB)
    bpy.ops.export_scene.gltf(filepath=os.path.join(carpeta, nombre + ".glb"), export_format="GLB", use_selection=True, export_apply=True,
                              export_image_format="JPEG", export_jpeg_quality=88)
    print("PIEZA %s tam (ancho X, fondo Y, alto Z) = %s" % (nombre, tuple(round(v, 3) for v in mx - mn)))
    pieza.hide_set(True)
