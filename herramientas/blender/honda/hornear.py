# -*- coding: utf-8 -*-
"""De la escultura de honda.py a la malla de juego: malla ligera con las mismas fórmulas, UV en tiras, color y normales horneados.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\honda\\hornear.py
Deja en output/honda/juego/: honda.glb (como en la lámina, sin piedra), piedra_honda_1..3.glb, honda_baja.blend (lo que usa hondero.py)
y la hoja alta | baja en output/honda/hojas/.
"""
import math
import os
import sys

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import honda as H  # noqa: E402
from honda import T  # noqa: E402

LADO = 1024
DET = 0.26
AO_FUERZA = 0.55


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def uv_tira(o):
    """UV de la rejilla (u, v) de superficie(), en px reales para que todas las piezas tengan la misma densidad."""
    me = o.data
    a = T.atributo(o, "uv_sup")
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3) * H.ESC
    if len(a) < len(co):
        a = np.vstack([a, np.zeros((len(co) - len(a), 3))])
    capa = me.uv_layers.new(name="UVMap")
    lu, lv, n = [], [], 0
    datos = np.zeros((len(me.loops), 2))
    for p in me.polygons:
        ids = list(p.vertices)
        u, v = a[ids, 0].copy(), a[ids, 1].copy()
        if len(ids) == 3:                                  # abanico de la tapa: el centro es el vértice nuevo
            k = [i for i, x in enumerate(ids) if a[x, 0] == 0 and a[x, 1] == 0 and a[x, 2] == 0 and x >= len(me.vertices) - 2]
            if k:
                otros = [i for i in range(3) if i != k[0]]
                if abs(u[otros[0]] - u[otros[1]]) > 0.5:
                    u[otros] = np.where(u[otros] < 0.5, u[otros] + 1, u[otros])
                u[k[0]] = u[otros].mean()
                v[k[0]] = -0.004 if v[otros].mean() < 0.5 else 1.004
        if u.max() - u.min() > 0.5:
            u = np.where(u < 0.5, u + 1, u)
        datos[list(p.loop_indices)] = np.stack([u, v], -1)
        if len(ids) == 4 and n < 400:
            P = co[ids]
            du, dv = abs(u[1] - u[0]) + abs(u[2] - u[1]), abs(v[1] - v[0]) + abs(v[2] - v[1])
            e01, e12 = np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[2] - P[1])
            if abs(u[1] - u[0]) > abs(v[1] - v[0]):
                lu.append(e01 / max(du, 1e-9)), lv.append(e12 / max(dv, 1e-9))
            else:
                lu.append(e12 / max(du, 1e-9)), lv.append(e01 / max(dv, 1e-9))
            n += 1
    datos *= np.array([np.median(lu), np.median(lv)]) / 1000.0
    capa.data.foreach_set("uv", datos.ravel())


def activar(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[-1]


def empaquetar(objs):
    activar(objs)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.0035)
    bpy.ops.object.mode_set(mode="OBJECT")


def imagen(nombre):
    img = bpy.data.images.new(nombre, LADO, LADO, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    return img


def leer(img):
    d = np.empty(LADO * LADO * 4, np.float32)
    img.pixels.foreach_get(d)
    return d.reshape(LADO, LADO, 4)[:, :, :3].copy()


def mat_destino(img):
    m = bpy.data.materials.new("destino")
    m.use_nodes = True
    n = m.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = img
    m.node_tree.nodes.active = n
    return m, n


def mat_emision():
    m = bpy.data.materials.new("emite")
    m.use_nodes = True
    nt = m.node_tree
    a = nt.nodes.new("ShaderNodeAttribute")
    a.attribute_name = "Col"
    e = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(a.outputs["Color"], e.inputs["Color"])
    nt.links.new(e.outputs[0], nt.nodes["Material Output"].inputs["Surface"])
    return m


def unir(nombre, objs):
    return T.juntar(nombre, objs)


def principal():
    T.abrir("honda")
    T.nueva()
    T.coleccion("alta")
    alta = [o for g in H.construir(1.0).values() for o in g]
    T.coleccion("baja")
    piezas = H.construir(DET, next(o for o in alta if o.name == "cue_bolsa"))
    baja = [o for g in piezas.values() for o in g]
    for a, b in zip(alta, baja):
        assert a.name.split(".")[0] == b.name.split(".")[0], (a.name, b.name)
    print("BAJA", {g: sum(tris(o) for o in v) for g, v in piezas.items()}, "total sin piedras sueltas", sum(tris(o) for g, v in piezas.items() if g != "piedras" for o in v))
    for o in baja:
        uv_tira(o)
    empaquetar(baja)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.use_adaptive_sampling = False
    bk = sc.render.bake
    bk.margin = 0
    bk.use_clear = True
    bk.normal_space = "TANGENT"
    img = imagen("cocido")
    dest, _ = mat_destino(img)
    emite = mat_emision()
    for o in alta:
        T.poner(o, emite)
    for o in baja:
        T.poner(o, dest)

    # oclusión con todo en su sitio (sin las piedras: se van de la bolsa)
    bolsa_sola = [o for o in baja if not o.name.startswith("piedra")]
    for o in alta + [o for o in baja if o.name.startswith("piedra")]:
        o.hide_render = True
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = 0.05
    sc.cycles.samples = 48
    activar(bolsa_sola)
    bpy.ops.object.bake(type="AO")
    ao = leer(img)[:, :, 0]
    # separadas en el espacio, para que ninguna pieza se cueza sobre la vecina
    for i, (a, b) in enumerate(zip(alta, baja)):
        d = ((i % 12) * 3.0, (i // 12) * 3.0, 0.0)
        a.location, b.location = d, d
        a.hide_render = b.hide_render = False
    bpy.context.view_layer.update()
    A, B = unir("alta_todo", alta), unir("baja_cocer", [_copia(o) for o in baja])
    canales = {}
    sc.cycles.samples = 4
    bk.use_selected_to_active = True
    bk.cage_extrusion = 0.006
    bk.max_ray_distance = 0.016
    for tipo in ("EMIT", "NORMAL"):
        bpy.ops.object.select_all(action="DESELECT")
        A.select_set(True)
        B.select_set(True)
        bpy.context.view_layer.objects.active = B
        bpy.ops.object.bake(type=tipo, use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.016)
        canales[tipo] = leer(img)
    bk.use_selected_to_active = False
    # qué texeles son de alguna pieza, y cuáles de una piedra
    masc = _cobertura(baja, lambda o: True)
    es_piedra = _cobertura(baja, lambda o: o.name.startswith("piedra"))
    es_cuero = _cobertura(baja, lambda o: o.name.startswith("cue_") and "atado" not in o.name)
    color = np.clip(canales["EMIT"], 0, 1)
    s = np.where(color <= 0.0031308, color * 12.92, 1.055 * np.maximum(color, 1e-6) ** (1 / 2.4) - 0.055)
    k = np.where(es_piedra, 1.0, 1 - AO_FUERZA * (1 - np.clip(ao * 1.15, 0, 1)))
    s = s * k[:, :, None]
    vacio = (color.sum(2) <= 1e-5) & masc
    print("TEXELES sin color dentro de las piezas: %.2f %%" % (100.0 * vacio.sum() / masc.sum()))
    bueno = masc & ~vacio
    s, nor = _ensanchar(s, bueno, 14), _ensanchar(canales["NORMAL"], bueno, 14)
    nor[~_ensanchar_mascara(bueno, 14)] = (0.5, 0.5, 1.0)
    orm = np.zeros_like(s)
    orm[:, :, 0] = 1.0
    orm[:, :, 1] = np.where(_ensanchar_mascara(es_cuero, 4), 0.58, np.where(_ensanchar_mascara(es_piedra, 4), 0.78, 0.92))
    sal = os.path.join(T.SALIDA, "juego")
    os.makedirs(sal, exist_ok=True)
    rutas = {}
    for n, d, cs in (("color", s, "sRGB"), ("normal", nor, "Non-Color"), ("orm", orm, "Non-Color")):
        rutas[n] = (os.path.join(sal, "honda_%s.png" % n), cs)
        T.guardar(rutas[n][0], np.clip(d[::-1], 0, 1).astype(np.float32))
    mat = material_juego(rutas)
    for o in (A, B):
        bpy.data.objects.remove(o)
    for o in baja:
        o.location = (0, 0, 0)
        T.poner(o, mat)
    bpy.context.view_layer.update()
    # comparar la baja con la lámina
    hojas = os.path.join(T.SALIDA, "hojas")
    for v in ("honda", "bolsa", "nudo", "lazo", "piedras"):
        T.guardar(os.path.join(hojas, "baja_%s.png" % v), T.fila_de(T.medir(v), ampliar=1.0))
    for o in [o for o in baja if o.name.startswith("piedra_bolsa")]:
        o.name = "piedra_bolsa"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(sal, "honda_baja.blend"), compress=True)
    # GLB sueltos
    entera = unir("honda", [o for o in baja if not o.name.startswith("piedra")])
    exportar(entera, os.path.join(sal, "honda.glb"))
    for i in (1, 2, 3):
        o = next(x for x in bpy.data.objects if x.name.split(".")[0] == "piedra_%d" % i)
        activar([o])
        bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
        o.location = (0, 0, 0)
        exportar(o, os.path.join(sal, "piedra_honda_%d.glb" % i))


def _copia(o):
    c = o.copy()
    c.data = o.data.copy()
    o.users_collection[0].objects.link(c)
    return c


def _cobertura(objs, cual):
    """Texeles cubiertos por las UV de las piezas elegidas."""
    m = np.zeros((LADO, LADO), bool)
    for o in objs:
        if not cual(o):
            continue
        me = o.data
        uv = np.empty(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2) * LADO
        me.calc_loop_triangles()
        for t in me.loop_triangles:
            p = uv[list(t.loops)]
            x0, y0 = np.maximum(np.floor(p.min(0)).astype(int), 0)
            x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int) + 1, LADO)
            X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            a, b, c = p
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d
            v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d
            m[y0:y1, x0:x1] |= (u >= 0) & (v >= 0) & (u + v <= 1)
    return m


def _ensanchar_mascara(m, n):
    for _ in range(n):
        m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
    return m


def _ensanchar(d, m, n):
    d, m = d.copy(), m.copy()
    for _ in range(n):
        s, w = np.zeros_like(d), np.zeros(m.shape, np.float32)
        for eje, paso in ((0, 1), (0, -1), (1, 1), (1, -1)):
            mm = np.roll(m, paso, eje)
            s += np.roll(d, paso, eje) * mm[:, :, None]
            w += mm
        nuevo = ~m & (w > 0)
        d[nuevo] = s[nuevo] / w[nuevo][:, None]
        m |= nuevo
    return d


def material_juego(rutas):
    m = bpy.data.materials.new("Honda")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    nodos = {}
    for n, (r, cs) in rutas.items():
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(r)
        t.image.colorspace_settings.name = cs
        t.image.name = "honda_" + n
        nodos[n] = t
    nt.links.new(nodos["color"].outputs["Color"], b.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nodos["normal"].outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    sp = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(nodos["orm"].outputs["Color"], sp.inputs["Color"])
    nt.links.new(sp.outputs["Green"], b.inputs["Roughness"])
    nt.links.new(sp.outputs["Blue"], b.inputs["Metallic"])
    return m


def exportar(o, ruta):
    activar([o])
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_yup=True, export_tangents=True, export_animations=False,
                              export_vertex_color="NONE", export_attributes=False)
    print("GLB", ruta, tris(o), "triángulos")


if __name__ == "__main__":
    principal()
