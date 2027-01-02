"""PARTE UN MODELO DE VARIOS OBJETOS EN REJILLA (1/1/2027: las doce cabezas de los vecinos, que Pablo generó en Meshy de una vez, con
topología inteligente). Cada objeto viene en varios trozos sueltos (la cabeza, los ojos...), así que no vale partir por piezas conexas
(arte/meshy/separar_lamina.py): cada trozo va a la celda de la rejilla en la que cae su centro.

    blender -b --factory-startup --python arte/meshy/partir_rejilla.py -- <modelo.fbx|.glb> <carpeta de salida> <columnas> <filas>

Escribe <carpeta>/c01.glb ... (por filas, de arriba abajo y de izquierda a derecha, como se lee la lámina), cada uno centrado y con su
textura. Un trozo más ancho que celda y media no es de ningún objeto (una peana, un resto del fondo) y se tira. El modelo se mira de
frente con X a lo ancho y Z a lo alto, como lo importa Blender.
"""
import sys

import bmesh
import bpy
from mathutils import Vector


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    modelo, salida, columnas, filas = a[0], a[1], int(a[2]), int(a[3])
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    if modelo.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=modelo)
    else:
        bpy.ops.import_scene.gltf(filepath=modelo)
    o = max((x for x in bpy.data.objects if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    isla = [-1] * len(bm.verts)
    cajas = []
    for v in bm.verts:
        if isla[v.index] >= 0:
            continue
        k = len(cajas)
        pila = [v]
        isla[v.index] = k
        mn, mx = v.co.copy(), v.co.copy()
        while pila:
            w = pila.pop()
            mn = Vector((min(mn.x, w.co.x), min(mn.y, w.co.y), min(mn.z, w.co.z)))
            mx = Vector((max(mx.x, w.co.x), max(mx.y, w.co.y), max(mx.z, w.co.z)))
            for e in w.link_edges:
                u = e.other_vert(w)
                if isla[u.index] < 0:
                    isla[u.index] = k
                    pila.append(u)
        cajas.append((mn, mx))
    # La rejilla se mide sin los trozos que se tiran (anchos de más): primero una pasada con todo, luego otra sin ellos.
    x0, x1 = min(c[0].x for c in cajas), max(c[1].x for c in cajas)
    ancho_celda = (x1 - x0) / columnas
    buenas = [k for k, c in enumerate(cajas) if c[1].x - c[0].x <= ancho_celda * 1.5]
    x0, x1 = min(cajas[k][0].x for k in buenas), max(cajas[k][1].x for k in buenas)
    z0, z1 = min(cajas[k][0].z for k in buenas), max(cajas[k][1].z for k in buenas)
    celda = {}
    for k in buenas:
        c = (cajas[k][0] + cajas[k][1]) * 0.5
        col = min(columnas - 1, int((c.x - x0) / (x1 - x0) * columnas))
        fil = min(filas - 1, int((z1 - c.z) / (z1 - z0) * filas))
        celda[k] = fil * columnas + col
    print("TROZOS: %d, tirados %d" % (len(cajas), len(cajas) - len(buenas)))
    capa = bm.faces.layers.int.new("objeto")
    for f in bm.faces:
        f[capa] = celda.get(isla[f.verts[0].index], -1)
    bm.to_mesh(o.data)
    bm.free()
    for k in range(columnas * filas):
        d = o.copy()
        d.data = o.data.copy()
        bpy.context.collection.objects.link(d)
        b = bmesh.new()
        b.from_mesh(d.data)
        c2 = b.faces.layers.int["objeto"]
        bmesh.ops.delete(b, geom=[f for f in b.faces if f[c2] != k], context='FACES')
        tris = sum(len(f.verts) - 2 for f in b.faces)
        b.to_mesh(d.data)
        b.free()
        bpy.ops.object.select_all(action='DESELECT')
        d.select_set(True)
        bpy.context.view_layer.objects.active = d
        bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
        d.location = (0.0, 0.0, 0.0)
        bpy.ops.export_scene.gltf(filepath="%s/c%02d.glb" % (salida, k + 1), use_selection=True, export_format='GLB')
        print("OBJETO c%02d: %d triángulos, %.3f x %.3f x %.3f" % (k + 1, tris, d.dimensions.x, d.dimensions.y, d.dimensions.z))
        bpy.data.objects.remove(d)


main()
