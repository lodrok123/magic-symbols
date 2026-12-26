# -*- coding: utf-8 -*-
"""Esqueleto, pesos y unión de mallas de la víbora.

Se llama desde construir.py DESPUÉS de las comparaciones (que mueven las piezas sueltas) y deja:
  · armadura "Esqueleto" (hija de ViboraRaiz) y UNA malla "Vibora" con 4 materiales;
  · output/vibora_modelo/vibora_rig.blend (vibora.blend sigue siendo el modelo sin esqueleto).

HUESOS (reposo, unidades del juego; "d" = distancia desde el morro medida hacia la cola)
  Raiz        en el origen (centro de la víbora, a ras de suelo).
  Col_00…19   cadena de columna (en orden de la nuca a la cola), todas hijas de Raiz. En reposo
              rectas, a la altura Z_EJE, apuntando a la cola. Col_00..11 miden 0,12; Col_12..19,
              0,15125. Col_00 empieza en d = 0,80 (la nuca). Ejes locales en Blender = del mundo.
  Cabeza      hija de Raiz; nace en la nuca (d = 0,80) y apunta al morro (0,80 de largo).
  Mandibula   hija de Cabeza, en la comisura. Girar +X abre la boca.
  Colmillo_D/I hijos de Cabeza. En reposo van plegados; girar -82° en X los despliega.
  Parpado_D/I  hijos de Cabeza, en el centro de cada ojo. En reposo (escala 1) el párpado está
              encogido dentro del globo (ojo abierto); a escala 5 cubre el ojo (cerrado).

Pesos calculados por d (no automáticos): cada frontera entre huesos es un escalón suave ancho.
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma

L = forma.LARGO
Z_EJE = 0.18                       # altura del eje de los huesos (centro de la sección del cuerpo)
D_NUCA = 0.80                      # d donde empieza la columna
LARGOS = [0.12] * 12 + [(L - D_NUCA - 12 * 0.12) / 8] * 8
N_COL = len(LARGOS)
D_COL = [D_NUCA + sum(LARGOS[:i]) for i in range(N_COL + 1)]    # incluye la punta de la cola
NOMBRES_COL = ["Col_%02d" % i for i in range(N_COL)]
PARPADOS = ["Parpado_D", "Parpado_I"]
ESC_PARPADO = 5.0                  # escala del hueso con el ojo cerrado
HUESOS = ["Raiz", "Cabeza", "Mandibula", "Colmillo_D", "Colmillo_I"] + NOMBRES_COL + PARPADOS
BISAGRA = (0.0, -1.2971, 0.0802)
BISAGRA_COLMILLO = {"Colmillo_D": (0.067, -1.635, 0.147), "Colmillo_I": (-0.067, -1.635, 0.147)}
# La cabeza y los huesos de la columna son HERMANOS (hijos de Raiz): así se coloca cada uno sobre su
# punto de la curva sin arrastrar a los demás, y se puede engordar uno sin deformar a los siguientes.
PADRE = {"Raiz": None, "Cabeza": "Raiz", "Mandibula": "Cabeza", "Colmillo_D": "Cabeza", "Colmillo_I": "Cabeza"}
for _n in NOMBRES_COL:
    PADRE[_n] = "Raiz"
for _n in PARPADOS:
    PADRE[_n] = "Cabeza"


def y_de(d):
    return -L / 2 + d


CENTRO_OJO = {}                    # se rellena al crear los párpados (o se lee de la armadura)


def junta(nombre):
    """Cabeza del hueso en reposo (Blender)."""
    if nombre in PARPADOS:
        if nombre in CENTRO_OJO:
            return Vector(CENTRO_OJO[nombre])
        return bpy.data.objects["Esqueleto"].data.bones[nombre].head_local.copy()
    if nombre == "Raiz":
        return Vector((0, 0, 0))
    if nombre == "Cabeza":
        return Vector((0, y_de(D_NUCA), Z_EJE))
    if nombre == "Mandibula":
        return Vector(BISAGRA)
    if nombre in BISAGRA_COLMILLO:
        return Vector(BISAGRA_COLMILLO[nombre])
    return Vector((0, y_de(D_COL[NOMBRES_COL.index(nombre)]), Z_EJE))


def parpado(nombre, cerrado):
    """Matriz 4x4 (reposo -> postura, sin la cabeza): 0 abierto, 1 cerrado."""
    k = 1 + (ESC_PARPADO - 1) * min(max(cerrado, 0.0), 1.0)
    c = np.array(junta(nombre))
    M = np.eye(4)
    M[:3, :3] *= k
    M[:3, 3] = c - k * c
    return M


def _crear_parpados(col, mats):
    """Casquete que tapa cada ojo, con la línea de cierre oscura; se guarda encogido (1/ESC_PARPADO)."""
    import piel
    teja = piel.ALBEDO["teja"]
    res = []
    for n in PARPADOS:
        lado = 1 if n.endswith("D") else -1
        ojo = bpy.data.objects["Ojo_" + n[-1]]
        co = np.array([v.co for v in ojo.data.vertices])
        centro = (co.min(axis=0) + co.max(axis=0)) / 2
        # los mismos ejes y radios que el globo (cabeza.ojo)
        import cabeza
        f = Vector((lado * cabeza.OJO_F[0], cabeza.OJO_F[1], cabeza.OJO_F[2])).normalized()
        der = Vector((0, 0, 1)).cross(f).normalized()
        if der.y < 0:
            der = -der
        arr = f.cross(der)
        if arr.z < 0:
            arr = -arr
        R = tuple(r * forma.K for r in cabeza.OJO_R)
        anillos, lados = 12, 40
        verts, caras, colores = [], [], []
        for i in range(anillos + 1):
            r = i / anillos
            for j in range(lados):
                t = 2 * math.pi * j / lados
                y = math.cos(t) * r * 1.02
                z = math.sin(t) * r * 0.90 * (1 - 0.18 * math.cos(t) ** 2) + 0.15 * y
                x = math.sqrt(max(1 - y * y - z * z, 0.05))
                p = (f * (x * R[0]) + der * (y * R[1]) + arr * (z * R[2])) * 1.11
                verts.append(Vector(centro) + p / ESC_PARPADO)
                # línea de los párpados cerrados: algo por debajo del centro, curvada
                linea = math.exp(-((z - 0.12 * y + 0.22 - 0.18 * y * y) / 0.11) ** 2)
                base = [c * (0.80 + 0.16 * max(z, 0)) for c in teja]
                colores.append([b * (1 - linea) + o * linea for b, o in zip(base, (0.16, 0.07, 0.04))])
        for i in range(anillos):
            for j in range(lados):
                j1 = (j + 1) % lados
                a, b = i * lados + j, i * lados + j1
                c, d = (i + 1) * lados + j1, (i + 1) * lados + j
                caras.append([a, d, c, b] if i else [a, d, c])
        nombre = "Tapa_" + n[-1]                 # "Parpado_D/I" ya son los rebordes fijos de cabeza.py
        me = bpy.data.meshes.new(nombre)
        me.from_pydata(verts, [], caras)
        me.update()
        if me.polygons[len(caras) // 2].normal.dot(f) < 0:
            me.flip_normals()
        for p in me.polygons:
            p.use_smooth = True
        a = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        ids = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", ids)
        datos = np.ones((len(ids), 4), np.float32)
        datos[:, :3] = np.array(colores, np.float32)[ids]
        a.data.foreach_set("color_srgb", datos.ravel())
        me.materials.append(mats[1])
        ob = bpy.data.objects.new(nombre, me)
        col.objects.link(ob)
        CENTRO_OJO[n] = tuple(float(c) for c in centro)
        res.append(ob)
    bpy.context.view_layer.update()
    return res


def _suave(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def pesos_por_d(d):
    """d (N,) -> (N, len(HUESOS)): reparto entre Cabeza y la columna."""
    d = np.asarray(d, np.float64)
    escalones = []
    for i in range(N_COL):
        ancho = 0.11 if i == 0 else 0.8 * min(LARGOS[i - 1], LARGOS[i])
        escalones.append(_suave((d - (D_COL[i] - ancho)) / (2 * ancho)))
    escalones.append(np.zeros_like(d))
    w = np.zeros((len(d), len(HUESOS)), np.float32)
    w[:, HUESOS.index("Cabeza")] = 1 - escalones[0]
    for i, n in enumerate(NOMBRES_COL):
        w[:, HUESOS.index(n)] = np.clip(escalones[i] - escalones[i + 1], 0, 1)
    return w


# ---------------------------------------------------------------- armadura
def _armadura(col, raiz):
    arm = bpy.data.armatures.new("Esqueleto")
    ob = bpy.data.objects.new("Esqueleto", arm)
    col.objects.link(ob)
    ob.parent = raiz
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.edit_bones

    def hueso(nombre, direccion, largo, z):
        b = eb.new(nombre)
        b.head = junta(nombre)
        b.tail = b.head + Vector(direccion).normalized() * largo
        b.align_roll(Vector(z))
        return b

    hueso("Raiz", (0, 1, 0), 0.15, (0, 0, 1))
    for i, n in enumerate(NOMBRES_COL):
        hueso(n, (0, 1, 0), LARGOS[i], (0, 0, 1))
    hueso("Cabeza", (0, -1, 0), D_NUCA, (0, 0, 1))
    hueso("Mandibula", (0, -1, 0), 0.38, (0, 0, -1))               # X local = +X: girar +X abre
    for n in BISAGRA_COLMILLO:
        p = math.radians(forma.PLIEGUE)
        d = (0, math.sin(p), -math.cos(p))                        # plegado
        hueso(n, d, 0.1, (0, math.cos(p), math.sin(p)))
    for n in PARPADOS:
        hueso(n, (0, -1, 0), 0.04, (0, 0, 1))
    for n, p in PADRE.items():
        if p:
            eb[n].parent = eb[p]
            eb[n].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ob.pose.bones:
        pb.rotation_mode = "QUATERNION"
    ob.show_in_front = False
    return ob


# ---------------------------------------------------------------- mallas
def _a_srgb(c):
    return [12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055 for x in c]


def _clase_color(rgb):
    r, g = rgb[:, 0], rgb[:, 1]
    res = np.where(r - g > 0.16, 0, 1)
    res = np.where((r > 0.55) & (g > 0.38), 2, res)
    return res


def _preparar_materiales():
    """Deja cuatro materiales: Piel, Piezas, Ojos y Cuerno."""
    import cabeza
    piezas = cabeza.material_piezas("Piezas", 0.85, 0.1)
    ojos = cabeza.material_piezas("Ojos", 0.28, 0.35)
    piel = bpy.data.materials["Piel"]
    cuerno = bpy.data.materials["Cuerno"]
    for m in (piel, cuerno, piezas, ojos):
        m.use_backface_culling = True
    return [piel, piezas, ojos, cuerno]


def _preparar_malla(ob, mats):
    """Aplica la transformación, unifica color de vértice, materiales y marca la clase de cada cara."""
    me = ob.data
    n_loops = len(me.loops)
    color = np.ones((n_loops, 4), np.float32)
    if "Col" in me.color_attributes:
        me.color_attributes["Col"].data.foreach_get("color_srgb", color.ravel())
        datos = np.empty(n_loops * 4, np.float32)
        me.color_attributes["Col"].data.foreach_get("color_srgb", datos)
        color = datos.reshape(-1, 4)
        me.color_attributes.remove(me.color_attributes["Col"])
    viejos = [m.name for m in me.materials]
    clase = np.zeros(len(me.polygons), np.int32)
    indices = np.zeros(len(me.polygons), np.int32)
    for p in me.polygons:
        m = bpy.data.materials[viejos[p.material_index]]
        li = list(p.loop_indices)
        if m.name == "Piel":
            indices[p.index], clase[p.index] = 0, 9            # la clase sale de etiquetas.png
            color[li] = 1
            continue
        if m.name == "Cuerno":
            indices[p.index], clase[p.index] = 3, 4
            color[li] = 1
            continue
        if not any(n.type == "VERTEX_COLOR" for n in m.node_tree.nodes):
            base = m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value[:3]
            color[li, :3] = _a_srgb(base)
        indices[p.index] = 2 if m.name in ("OjoVivo", "Pupila2", "Brillo") else 1
        clase[p.index] = 5 if indices[p.index] == 2 else int(_clase_color(color[li, :3].mean(axis=0)[None])[0])
    col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    col.data.foreach_set("color_srgb", color.ravel())
    me.color_attributes.active_color = col
    me.materials.clear()
    for m in mats:
        me.materials.append(m)
    me.polygons.foreach_set("material_index", indices)
    a = me.attributes.new("clase", "INT", "FACE")
    a.data.foreach_set("value", clase)
    if "UVMap" not in me.uv_layers:
        me.uv_layers.new(name="UVMap")
    for nombre in ("zona", "s", "ang", "reposo"):
        if nombre in me.attributes:
            me.attributes.remove(me.attributes[nombre])


def _doble_cara(ob):
    """La membrana de la comisura se ve por los dos lados: se duplica con las caras al revés."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    copia = bmesh.ops.duplicate(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces))["geom"]
    caras = [g for g in copia if isinstance(g, bmesh.types.BMFace)]
    bmesh.ops.reverse_faces(bm, faces=caras)
    bm.to_mesh(ob.data)
    bm.free()


def _pesos_de(ob, nombre):
    me = ob.data
    n = len(me.vertices)
    w = np.zeros((n, len(HUESOS)), np.float32)
    if nombre.startswith("Tapa_"):
        w[:, HUESOS.index("Parpado_" + nombre[-1])] = 1
    elif nombre in ("Mandibula", "PlacasMandibula", "LabioInf", "Lengua") or nombre.startswith("ColmilloInf"):
        w[:, HUESOS.index("Mandibula")] = 1
    elif nombre.startswith(("Colmillo_", "Encia_")):
        w[:, HUESOS.index("Colmillo_" + nombre[-1])] = 1
    elif "peso_mand" in me.attributes:                              # membranas y carrillos
        p = np.empty(n, np.float32)
        me.attributes["peso_mand"].data.foreach_get("value", p)
        w[:, HUESOS.index("Mandibula")] = p
        w[:, HUESOS.index("Cabeza")] = 1 - p
    else:
        y = np.array([v.co.y for v in me.vertices], np.float32)    # ya en coordenadas del mundo
        w = pesos_por_d(y + L / 2)
    return w


def construir():
    import comparar
    comparar.abrir_boca(0)
    col = bpy.data.collections["Vibora"]
    raiz = bpy.data.objects["ViboraRaiz"]
    bpy.context.view_layer.update()
    mallas = [o for o in col.objects if o.type == "MESH"]
    mats = _preparar_materiales()
    mundos = {o.name: o.matrix_world.copy() for o in mallas}
    for ob in mallas:
        ob.parent = None
        ob.data.transform(mundos[ob.name])
        ob.matrix_world = Matrix.Identity(4)
        ob.data.update()
    mallas += _crear_parpados(col, mats)          # ya en coordenadas del mundo
    for ob in mallas:
        nombre = ob.name
        if nombre.startswith("Membrana"):
            _doble_cara(ob)
        w = _pesos_de(ob, nombre)
        ob.vertex_groups.clear()
        _preparar_malla(ob, mats)
        if "peso_mand" in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes["peso_mand"])
        w /= w.sum(axis=1, keepdims=True)
        for j, hueso in enumerate(HUESOS):
            g = ob.vertex_groups.new(name=hueso)
            for i in np.nonzero(w[:, j] > 0.001)[0]:
                g.add([int(i)], float(w[i, j]), "REPLACE")
    cuerpo = bpy.data.objects["Cuerpo"]
    bpy.ops.object.select_all(action="DESELECT")
    for ob in mallas:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = cuerpo
    bpy.ops.object.join()
    cuerpo.name = "Vibora"
    cuerpo.data.name = "Vibora"
    esq = _armadura(col, raiz)
    cuerpo.parent = esq
    mod = cuerpo.modifiers.new("Esqueleto", "ARMATURE")
    mod.object = esq
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)
    bpy.context.view_layer.update()
    ruta = os.path.join(util.SALIDA, "vibora_rig.blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta, check_existing=False, copy=True)
    tris = sum(len(p.vertices) - 2 for p in cuerpo.data.polygons)
    print("RIG huesos=%d triangulos=%d" % (len(HUESOS), tris))


if __name__ == "__main__":
    # blender --background output/vibora_modelo/vibora.blend --python herramientas/blender/vibora/esqueleto.py
    construir()
