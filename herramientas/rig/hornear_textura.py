"""HORNEA el color de un modelo denso de Meshy sobre su malla ya reducida, con un despliegue de UV nuevo (2/1/2027, mouras generadas vestidas).

    blender -b -P herramientas/rig/hornear_textura.py -- <denso.glb> <reducido.glb> <salida.glb> [lado=4096] [cara=1.6] [distancia=0.0035]

Por qué: Meshy reparte la textura en cientos de islas pequeñas. `decimar_por_zonas.py` junta vértices de islas distintas y el dibujo se estira en púas (se vio en
la cenefa de la herrera). Aquí la malla reducida estrena UV y cada texel copia el color que tiene el modelo denso en ese punto.
`cara` agranda en la textura las islas de la cabeza por delante (lo que más se mira); `distancia`, en fracción del alto, es hasta dónde busca la superficie densa.
Solo color: los personajes del juego van en luz plana y no leen la normal. Blender 5.x con Cycles (CPU).
"""
import sys

import bpy
import bmesh
import numpy as np


def cargar(ruta):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ruta)
    ms = [o for o in bpy.data.objects if o not in antes and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for m in ms:
        m.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def empaquetar(lado):
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=3.0 / lado)
    bpy.ops.object.mode_set(mode="OBJECT")


def separar_solapes(me, lado):
    """El despliegue automático deja algún triángulo encima de otro de su misma isla: los dos leerían el mismo trozo de textura y uno saldría con una mancha
    ajena. Se pintan todos con su número y el que no encuentra el suyo en su sitio pasa a ser una isla suelta, a la misma escala. Devuelve cuántos."""
    from PIL import Image, ImageDraw
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)                       # todo triángulos
    im = Image.new("I", (lado, lado), -1)
    d = ImageDraw.Draw(im)
    centro = uv.mean(axis=1, keepdims=True)
    for i, t in enumerate((centro + (uv - centro) * 0.9) * lado):
        d.polygon([tuple(q) for q in t], fill=i)
    a = np.asarray(im)
    malos = np.zeros(len(uv), bool)
    for pesos in ((1 / 3, 1 / 3, 1 / 3), (0.6, 0.2, 0.2), (0.2, 0.6, 0.2), (0.2, 0.2, 0.6)):
        q = np.clip((np.tensordot(uv, pesos, axes=([1], [0])) * lado).astype(int), 0, lado - 1)
        quien = a[q[:, 1], q[:, 0]]
        malos |= (quien >= 0) & (quien != np.arange(len(uv)))
    # Los muy finos no llegan a un píxel y siempre fallan: esos no se ven.
    u, v = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    area = np.abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]) * 0.5 * lado * lado
    malos &= area > 6.0
    for n, i in enumerate(np.nonzero(malos)[0]):
        uv[i] += np.array([2.0 + (n % 50) * 0.2, 2.0 + (n // 50) * 0.2]) - uv[i].min(axis=0)
    me.uv_layers.active.data.foreach_set("uv", uv.reshape(-1))
    return int(malos.sum())


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    rutas = [x for x in a if "=" not in x]
    op = {"lado": 4096.0, "cara": 1.6, "distancia": 0.0035}
    op.update({x.split("=")[0]: float(x.split("=")[1]) for x in a if "=" in x})
    lado = int(op["lado"])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    denso = cargar(rutas[0])
    bajo = cargar(rutas[1])
    bajo.name = bajo.data.name = "cuerpo"
    # El denso enseña su color tal cual (emisión), sin luces.
    for m in denso.data.materials:
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        color = bsdf.inputs["Base Color"].links[0].from_socket
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(color, em.inputs["Color"])
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        nt.links.new(em.outputs[0], sal.inputs["Surface"])
    z = np.array([v.co.z for v in bajo.data.vertices])
    z0, alto = z.min(), z.max() - z.min()
    # Malla soldada, sombreado suave y UV nuevas.
    bm = bmesh.new()
    bm.from_mesh(bajo.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=alto * 1e-5)
    bm.to_mesh(bajo.data)
    bm.free()
    for c in list(bajo.data.uv_layers):
        bajo.data.uv_layers.remove(c)
    bajo.data.uv_layers.new(name="UVMap")
    for p in bajo.data.polygons:
        p.use_smooth = True
    bpy.ops.object.select_all(action="DESELECT")
    bajo.select_set(True)
    bpy.context.view_layer.objects.active = bajo
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, area_weight=0.0, correct_aspect=True)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    # La cara, más grande: se escalan las UV de las islas que están casi enteras en la cara.
    uv = bajo.data.uv_layers.active.data
    bm = bmesh.new()
    bm.from_mesh(bajo.data)
    capa = bm.loops.layers.uv.active
    bm.faces.ensure_lookup_table()
    isla, n = {}, 0
    for f in bm.faces:
        if f.index in isla:
            continue
        pila = [f]
        isla[f.index] = n
        while pila:
            g = pila.pop()
            for lp in g.loops:
                for otro in lp.edge.link_loops:
                    h = otro.face
                    if h.index in isla:
                        continue
                    q = {(round(k[capa].uv.x, 6), round(k[capa].uv.y, 6)) for k in h.loops}
                    if sum((round(k[capa].uv.x, 6), round(k[capa].uv.y, 6)) in q for k in (lp, lp.link_loop_next)) == 2:
                        isla[h.index] = n
                        pila.append(h)
        n += 1
    suma = {}
    for f in bm.faces:
        c = f.calc_center_median()
        en = 0.80 < (c.z - z0) / alto < 0.935 and c.y < 0.0 and abs(c.x) / alto < 0.085
        s = suma.setdefault(isla[f.index], [0.0, 0.0])
        s[0] += f.calc_area()
        s[1] += f.calc_area() if en else 0.0
    grandes = {i for i, (t, e) in suma.items() if e > 0.6 * t}
    for f in bm.faces:
        if isla[f.index] in grandes:
            for lp in f.loops:
                lp[capa].uv *= op["cara"]
    bm.to_mesh(bajo.data)
    bm.free()
    empaquetar(lado)
    for _ in range(3):
        k = separar_solapes(bajo.data, lado)
        print("UV: %d triángulos encima de otro, separados" % k)
        if k == 0:
            break
        empaquetar(lado)
    print("UV: %d islas, %d de la cara" % (n, len(grandes)))
    img = bpy.data.images.new("color", lado, lado, alpha=False)
    mat = bpy.data.materials.new("cuerpo")
    mat.use_nodes = True
    nodo = mat.node_tree.nodes.new("ShaderNodeTexImage")
    nodo.image = img
    mat.node_tree.nodes.active = nodo
    bajo.data.materials.clear()
    bajo.data.materials.append(mat)
    for p in bajo.data.polygons:
        p.material_index = 0
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    bpy.ops.object.select_all(action="DESELECT")
    denso.select_set(True)
    bajo.select_set(True)
    bpy.context.view_layer.objects.active = bajo
    bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=op["distancia"] * alto, max_ray_distance=op["distancia"] * alto * 2.5,
                        margin=12, use_clear=True)
    bsdf = next(x for x in mat.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(nodo.outputs["Color"], bsdf.inputs["Base Color"])
    bpy.data.objects.remove(denso, do_unlink=True)
    img.pack()
    bpy.ops.object.select_all(action="DESELECT")
    bajo.select_set(True)
    bpy.ops.export_scene.gltf(filepath=rutas[2], export_format="GLB", use_selection=True, export_image_format="AUTO")
    print("HORNEADA", rutas[2])


if __name__ == "__main__":
    main()
