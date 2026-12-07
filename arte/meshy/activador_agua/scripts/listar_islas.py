# Lista las islas de cada pieza (para saber qué se separa: engranaje, pestillo, rueda).
# blender --background --factory-startup --python listar_islas.py
import os, sys, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
C = A.C

for nombre, n in (("taller", 3), ("mecanismos", 3), ("polea", 1), ("acueducto", 3)):
    o = A.importar(nombre)
    for gi, grupo in enumerate(A.piezas(o, n)):
        mn, mx = C.caja_de(grupo)
        print("== %s pieza %d: caja %s .. %s" % (nombre, gi, tuple(round(v, 3) for v in mn), tuple(round(v, 3) for v in mx)))
        for ob in sorted(grupo, key=lambda x: -len(x.data.vertices)):
            a, b = C.caja(ob)
            print("     isla %6d verts  centro %s  tam %s" % (len(ob.data.vertices), tuple(round(v, 3) for v in (a + b) / 2), tuple(round(v, 3) for v in b - a)))
