"""27/12/2026 · Gatipedro, parte A: de arte/modelos/lince.glb a output/gatipedro/gatipedro_modelo.blend.

Añade: Jaw (mandíbula, fondo de boca y colmillos), lengua ancha Lengua1…8, Lenguita (la lengüita que ya traía, para poder esconderla),
Parpado.L/R, OjoSusto.L/R, Barriga, Erizo y el cuerno de azabache. La malla del lince no cambia de forma: solo se reparten pesos.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *   # noqa: F401,F403

# puntos de referencia sobre la malla de reposo (coordenadas de Blender)
REF_OJOS = {"L": Vector((0.66, -2.12, 1.84)), "R": Vector((-0.10, -2.10, 1.81))}
REF_LENGUITA = Vector((0.33, -2.36, 1.32))
REF_CUERNO = Vector((0.318, -2.83, 2.878))

COLOR_LENGUA = (232, 128, 132)
COLOR_SURCO = (207, 98, 108)
COLOR_BOCA = (105, 30, 36)
COLOR_COLMILLO = (244, 235, 214)
COLOR_LINEA = (38, 24, 20)
COLOR_BLANCO = (250, 244, 232)
COLOR_AMBAR = (232, 150, 28)
COLOR_VIENTRE = (240, 214, 180)
COLOR_PUPILA = (20, 12, 8)
TINTE_CUERNO = (0.085, 0.060, 0.055, 1.0)   # multiplica la textura: azabache cálido


def material(nombre, color, rugosidad=0.75, especular=0.25):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = srgb(color)
    p.inputs["Roughness"].default_value = rugosidad
    p.inputs["Metallic"].default_value = 0.0
    p.inputs["Specular IOR Level"].default_value = especular
    m.use_backface_culling = False
    return m


def islas(me):
    """Componentes sueltas soldando vértices que coinciden (el GLB los parte en las costuras de UV)."""
    par = list(range(len(me.vertices)))

    def f(i):
        while par[i] != i:
            par[i] = par[par[i]]
            i = par[i]
        return i
    visto = {}
    for v in me.vertices:
        k = (round(v.co.x, 4), round(v.co.y, 4), round(v.co.z, 4))
        if k in visto:
            par[f(v.index)] = f(visto[k])
        else:
            visto[k] = v.index
    for e in me.edges:
        par[f(e.vertices[0])] = f(e.vertices[1])
    de = [f(i) for i in range(len(me.vertices))]
    grupos = {}
    for i, r in enumerate(de):
        grupos.setdefault(r, []).append(i)
    return de, grupos


class Obra:
    def __init__(self):
        self.arm, self.malla = abrir_lince()
        me = self.malla.data
        self.co = [v.co.copy() for v in me.vertices]
        self.caras = [list(p.vertices) for p in me.polygons]
        self.de, self.grupos = islas(me)
        self.bvh = BVHTree.FromPolygons(self.co, self.caras)
        self.bigotes = set()
        for r, vs in self.grupos.items():
            anchos = [max(self.co[i][k] for i in vs) - min(self.co[i][k] for i in vs) for k in range(3)]
            if len(vs) < 200 and min(self.co[i].y for i in vs) < -2.0 and anchos[0] > 0.3:
                self.bigotes.add(r)
        cerca = lambda p: self.de[min(range(len(self.co)), key=lambda i: (self.co[i] - p).length)]
        self.isla_ojo = {l: cerca(p) for l, p in REF_OJOS.items()}
        self.isla_lenguita = cerca(REF_LENGUITA)
        self.isla_cuerno = cerca(REF_CUERNO)
        # la cara sin bigotes ni lengüita: sobre ella se pegan párpados y ojos de susto
        limpias = [c for c in self.caras if self.de[c[0]] not in self.bigotes and self.de[c[0]] != self.isla_lenguita]
        self.bvh_cara = BVHTree.FromPolygons(self.co, limpias)
        print("BIGOTES", len(self.bigotes))
        print("ISLAS ojos %s · lengüita %d v · cuerno %d v" % ([len(self.grupos[i]) for i in self.isla_ojo.values()],
              len(self.grupos[self.isla_lenguita]), len(self.grupos[self.isla_cuerno])))
        img = next(n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.outputs[0].links and
                   n.outputs[0].links[0].to_socket.name == "Base Color")
        w, h = img.size
        px = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
        uv = me.uv_layers.active.data
        self.color_v = np.zeros((len(me.vertices), 3))
        for l in me.loops:
            u, v = uv[l.index].uv
            self.color_v[l.vertex_index] = px[int((v % 1) * (h - 1)), int((u % 1) * (w - 1)), :3]
        self.piezas = []
        self.ojos = {}
        self.cupula = {}

    # ── huesos ──
    def huesos(self):
        arm = self.arm
        bpy.context.view_layer.objects.active = arm
        arm.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        eb = arm.data.edit_bones

        def nuevo(nombre, padre, cabeza, cola, z=Vector((0, 0, 1))):
            b = eb.new(nombre)
            b.head, b.tail = cabeza, cola
            b.align_roll(z)
            b.parent = eb[padre]
            b.use_connect = False
            b.use_deform = True
            return b
        nuevo("Jaw", "Head", BISAGRA, BISAGRA + Vector((0, -0.3, -0.05)))
        nuevo("Lenguita", "Jaw", Vector((LENGUA_X, -2.05, 1.36)), Vector((LENGUA_X, -2.2, 1.36)))
        padre = "Jaw"
        for i, n in enumerate(LENGUAS):
            p = LENGUA_RAIZ.lerp(LENGUA_PUNTA, i / 7.0)
            nuevo(n, padre, p, p + Vector((0, -0.035, 0)))
            padre = n
        for l, ojo in self.ojos.items():
            c, u, v, n, ru, rv = ojo
            arriba = c + v * rv * 1.18
            nuevo("Parpado." + l, "Head", arriba, arriba - v * 0.1, z=n)
            nuevo("OjoSusto." + l, "Head", c, c + v * 0.1, z=n)
        nuevo("Barriga", "Torso", Vector((0, 0.05, 1.80)), Vector((0, 0.05, 1.50)), z=Vector((0, -1, 0)))
        for base, z0, z1, y in (("Barriga", 1.80, 1.50, 0.05), ("Erizo", 1.75, 2.05, 0.20)):
            for sufijo, padre_ in (("2", "Torso2"), ("3", "Back")):
                nuevo(base + sufijo, padre_, Vector((0, y, z0)), Vector((0, y, z1)), z=Vector((0, -1, 0)))
        nuevo("Vientre", "Barriga", Vector((0, -0.10, 1.47)), Vector((0, -0.10, 1.20)), z=Vector((0, -1, 0)))
        nuevo("Erizo", "Torso", Vector((0, 0.20, 1.75)), Vector((0, 0.20, 2.05)), z=Vector((0, -1, 0)))
        bpy.ops.object.mode_set(mode="OBJECT")
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"

    # ── pesos de la malla original ──
    def reparto(self, i, hueso, w):
        """Pasa la parte `w` de los pesos del vértice a `hueso` (el resto se conserva en proporción)."""
        if w <= 0.001:
            return
        v = self.malla.data.vertices[i]
        previos = [(g.group, g.weight) for g in v.groups]
        total = sum(p for _, p in previos) or 1.0
        for g, p in previos:
            self.malla.vertex_groups[g].add([i], p / total * (1.0 - w), "REPLACE")
        vg = self.malla.vertex_groups.get(hueso) or self.malla.vertex_groups.new(name=hueso)
        vg.add([i], w, "REPLACE")

    def pesos_malla(self):
        ojos = set(self.isla_ojo.values())
        fuera = ojos | {self.isla_cuerno}
        n_j = n_b = n_e = 0
        nombres = [g.name for g in self.malla.vertex_groups]
        for i, c in enumerate(self.co):
            isla = self.de[i]
            if isla == self.isla_lenguita:
                self.reparto(i, "Lenguita", 1.0)
                continue
            if isla in fuera:
                continue
            tam = len(self.grupos[isla])
            # mandíbula: labio de abajo y barbilla
            linea = 1.412 if c.y < -2.15 else 1.412 + (c.y + 2.15) * 0.44
            if tam > 2000 and -0.12 < c.x < 0.76 and c.y < -1.78 and 1.10 < c.z < linea:
                w = suave(max(0.0, min(1.0, (-1.80 - c.y) / 0.22)))
                self.reparto(i, "Jaw", w)
                n_j += 1
                continue
            # vientre
            if c.z < 2.15 and -1.20 < c.y < 1.45:
                fy = math.sin(math.pi * (c.y + 1.20) / 2.65)
                fz = max(0.0, min(1.0, (2.15 - c.z) / 0.6))
                q = 0.75 * max(0.0, fy) ** 0.4 * fz
                if q > 0.02 and self.del_tronco(i, "Barriga", q):
                    n_b += 1
                    continue
            # lomo erizado
            if c.z > 1.95 and -1.35 < c.y < 1.75:
                q = 0.85 * suave(min(1.0, (c.z - 1.95) / 0.35))
                q *= min(1.0, (c.y + 1.35) / 0.4) * min(1.0, (1.75 - c.y) / 0.3)
                if q > 0.02 and self.del_tronco(i, "Erizo", q):
                    n_e += 1
        print("PESOS mandíbula %d · barriga %d · erizo %d vértices" % (n_j, n_b, n_e))

    def limpiar_patas(self):
        """Los pesos automáticos del lince dan a la tripa y a la barbilla parte de las manos y de las patas de atrás (a veces de las
        cuatro a la vez): al levantar una mano la tripa se rasga. Ese peso pasa al tronco."""
        me = self.malla.data
        nombres = [g.name for g in self.malla.vertex_groups]
        k = 0
        for i, c in enumerate(self.co):
            if c.z < 0.55:
                continue
            w = {nombres[g.group]: g.weight for g in me.vertices[i].groups if g.weight > 0}
            delante = suave(max(0.0, min(1.0, (c.y + 0.80) / 0.40)))       # cuánto sobra de las manos
            detras = suave(max(0.0, min(1.0, (0.85 - c.y) / 0.45)))         # cuánto sobra de las de atrás
            if c.y < -1.65 and c.z > 1.05:
                delante = 1.0
            suelto = 0.0
            for n in list(w):
                q = delante if n.startswith("Front") else (detras if n.startswith("Back") and n != "Back" else 0.0)
                if q > 0:
                    suelto += w[n] * q
                    self.malla.vertex_groups[n].add([i], w[n] * (1 - q), "REPLACE")
            if suelto > 0.005:
                destino = "Torso3" if c.y < -1.0 else ("Torso2" if c.y < -0.35 else ("Torso" if c.y < 0.7 else "Back"))
                vg = self.malla.vertex_groups.get(destino) or self.malla.vertex_groups.new(name=destino)
                vg.add([i], w.get(destino, 0.0) + suelto, "REPLACE")
                k += 1
        print("PATAS %d vértices de tripa y barbilla sin peso de las patas" % k)

    def suavizar_cuello(self):
        """La piel pasa de cabeza a tronco en muy poco trecho y al bajar o subir mucho la cabeza se rasga. Se reparte en un tramo de 1 u
        (de la cara hacia atrás) y se quita al pecho alto el peso que tenía de las manos."""
        me = self.malla.data
        nombres = [g.name for g in self.malla.vertex_groups]
        cab = lambda n: n == "Head" or n.startswith("Neck") or n.startswith("Ear")
        fuera = set(self.isla_ojo.values()) | {self.isla_cuerno, self.isla_lenguita}
        k = 0
        for i, c in enumerate(self.co):
            if self.de[i] in fuera or len(self.grupos[self.de[i]]) < 2000 or c.z < 1.0 or c.y > -0.7:
                continue
            w = {nombres[g.group]: g.weight for g in me.vertices[i].groups if g.weight > 0}
            total = sum(w.values()) or 1.0
            w = {n: v / total for n, v in w.items()}
            nuevo = dict(w)
            cara = suave(max(0.0, min(1.0, (-1.20 - c.y) / 0.25))) * suave(max(0.0, min(1.0, (c.z - 1.10) / 0.25)))
            for n in list(nuevo):                                           # carrillos: nada de las manos
                if n.startswith("Front") and cara > 0:
                    nuevo["Neck1"] = nuevo.get("Neck1", 0.0) + nuevo[n] * cara
                    nuevo[n] *= 1.0 - cara
            q = suave(max(0.0, min(1.0, (c.z - 1.45) / 0.5)))           # pecho alto: fuera el peso de las manos
            for n in list(nuevo):
                if n.startswith("Front"):
                    nuevo["Torso3"] = nuevo.get("Torso3", 0.0) + nuevo[n] * q
                    nuevo[n] *= 1.0 - q
            orejas = sum(v for n, v in nuevo.items() if n.startswith("Ear"))
            patas = sum(v for n, v in nuevo.items() if "Leg" in n)
            if orejas < 0.3 and patas < 0.45 and c.y > -1.95:
                h0 = sum(v for n, v in nuevo.items() if cab(n))
                h = suave(max(0.0, min(1.0, (-0.90 - c.y - max(0.0, 1.9 - c.z) * (0.6 if c.y > -1.45 else 0.2)) / 1.05)))
                de_cabeza = {n: v / h0 for n, v in nuevo.items() if cab(n)} if h0 > 0.01 else PESOS_CARA
                de_tronco = {n: v / (1 - h0) for n, v in nuevo.items() if not cab(n)} if h0 < 0.99 else {"Torso3": 1.0}
                nuevo = {n: v * h for n, v in de_cabeza.items()}
                for n, v in de_tronco.items():
                    nuevo[n] = nuevo.get(n, 0.0) + v * (1 - h)
            for n in set(w) | set(nuevo):
                vg = self.malla.vertex_groups.get(n) or self.malla.vertex_groups.new(name=n)
                vg.add([i], nuevo.get(n, 0.0), "REPLACE")
            k += 1
        print("CUELLO %d vértices repartidos" % k)

    def rigidizar_mechones(self):
        """Los mechones son tarjetas sueltas con pesos propios: al doblar el cuello se estiraban en planos. Cada uno pasa a moverse
        rígido con el punto de la piel donde nace."""
        from mathutils.kdtree import KDTree
        me = self.malla.data
        nombres = [g.name for g in self.malla.vertex_groups]
        fuera = set(self.isla_ojo.values()) | {self.isla_cuerno, self.isla_lenguita}
        grandes = [i for i in range(len(self.co)) if len(self.grupos[self.de[i]]) >= 2000]
        arbol = KDTree(len(grandes))
        for i in grandes:
            arbol.insert(self.co[i], i)
        arbol.balance()
        k = 0
        for r, vs in self.grupos.items():
            if len(vs) >= 2000 or r in fuera:
                continue
            centro = sum((self.co[i] for i in vs), Vector()) / len(vs)
            if centro.y > 0.2 or centro.z < 0.9:
                continue
            if any(nombres[g.group].startswith("Ear") and g.weight > 0.3 for i in vs for g in me.vertices[i].groups):
                continue
            _, piel, _ = min((arbol.find(self.co[i]) for i in vs), key=lambda q: q[2])
            pesos = [(g.group, g.weight) for g in me.vertices[piel].groups if g.weight > 0]
            for i in vs:
                for g in [g.group for g in me.vertices[i].groups]:
                    self.malla.vertex_groups[g].remove([i])
                for g, w in pesos:
                    self.malla.vertex_groups[g].add([i], w, "REPLACE")
            k += 1
        print("MECHONES %d tarjetas rígidas" % k)

    def cortar_boca(self):
        """Las caras que unen el labio de arriba con el de abajo por delante se estirarían como una tela al abrir: se quitan."""
        me = self.malla.data
        j = self.malla.vertex_groups["Jaw"].index
        wj = [next((g.weight for g in v.groups if g.group == j), 0.0) for v in me.vertices]
        bm = bmesh.new()
        bm.from_mesh(me)
        fuera = []
        for f in bm.faces:
            ws = [wj[v.index] for v in f.verts]
            if max(ws) > 0.55 and min(ws) < 0.1 and f.calc_center_median().y < -1.97:
                fuera.append(f)
        bmesh.ops.delete(bm, geom=fuera, context="FACES_ONLY")
        bm.to_mesh(me)
        bm.free()
        print("BOCA %d caras quitadas entre los labios" % len(fuera))

    def del_tronco(self, i, base, q):
        """Pasa la parte q de lo que el vértice tiene de Torso, Torso2 y Back a sus huesos gemelos (base, base2, base3): a escala 1 la
        piel se mueve exactamente igual que antes."""
        v = self.malla.data.vertices[i]
        nombres = [g.name for g in self.malla.vertex_groups]
        previos = {nombres[g.group]: g.weight for g in v.groups}
        movido = False
        for origen, sufijo in (("Torso", ""), ("Torso2", "2"), ("Back", "3")):
            w = previos.get(origen, 0.0)
            if w * q > 0.01:
                self.malla.vertex_groups[origen].add([i], w * (1 - q), "REPLACE")
                vg = self.malla.vertex_groups.get(base + sufijo) or self.malla.vertex_groups.new(name=base + sufijo)
                vg.add([i], w * q, "REPLACE")
                movido = True
        return movido

    # ── piezas nuevas ──
    def pieza(self, nombre, verts, caras, mat, pesos):
        """`pesos`: lista (una por vértice) de dicts hueso → peso."""
        me = bpy.data.meshes.new(nombre)
        me.from_pydata([tuple(v) for v in verts], [], caras)
        me.materials.append(mat)
        for p in me.polygons:
            p.use_smooth = True
        if self.malla.data.uv_layers:
            me.uv_layers.new(name=self.malla.data.uv_layers.active.name)
        o = bpy.data.objects.new(nombre, me)
        bpy.context.scene.collection.objects.link(o)
        for i, d in enumerate(pesos):
            for h, w in d.items():
                if w > 0.0005:
                    vg = o.vertex_groups.get(h) or o.vertex_groups.new(name=h)
                    vg.add([i], w, "REPLACE")
        self.piezas.append(o)
        return o

    def lengua(self):
        rosa = material("gp_lengua", COLOR_LENGUA, 0.45, 0.4)
        surco = material("gp_surco", COLOR_SURCO, 0.5, 0.35)
        anillos, lados = 36, 14
        verts, pesos, caras, mats = [], [], [], []
        largo = (LENGUA_PUNTA - LENGUA_RAIZ).length

        def peso(s):
            x = max(0.0, min(1.0, s)) * 7.0
            i = min(6, int(x))
            f = x - i
            return {LENGUAS[i]: 1.0 - f, LENGUAS[i + 1]: f}
        perfil = []
        for k in range(anillos):
            perfil.append((k / (anillos - 1), 1.0))
        for k in range(1, 6):                                   # punta redondeada
            a = k / 6.0 * math.pi / 2
            perfil.append((1.0 + math.sin(a) * 0.09 / largo, math.cos(a)))
        for s, r in perfil:
            y = LENGUA_RAIZ.y - s * largo
            ancho = LENGUA_ANCHO * r * (0.62 + 0.38 * min(1.0, s * 4))
            grueso = LENGUA_GRUESO * max(0.35, r)
            for j in range(lados):
                a = 2 * math.pi * j / lados
                ca, sa = math.cos(a), math.sin(a)
                z = sa * grueso
                if sa > 0.7:
                    z -= grueso * 0.28 * max(0.0, 1 - abs(ca) * 3)     # surco central
                verts.append(Vector((LENGUA_X + ca * ancho, y, LENGUA_RAIZ.z + z)))
                pesos.append(peso(s))
        n = len(perfil)
        for k in range(n - 1):
            for j in range(lados):
                a, b = k * lados + j, k * lados + (j + 1) % lados
                caras.append((a, b, b + lados, a + lados))
                mats.append(1 if j == lados // 4 - 1 or j == lados // 4 else 0)
        caras.append(tuple(range((n - 1) * lados, n * lados)))
        mats.append(0)
        o = self.pieza("lengua", verts, caras, rosa, pesos)
        o.data.materials.append(surco)
        for p, m in zip(o.data.polygons, mats):
            p.material_index = m
        # plato de la punta: dentro de la boca no se ve; aplanado contra el suelo es el charco que la sostiene
        verts, pesos, caras = [], [], []
        m = 24
        cen = LENGUA_PUNTA
        for k, (rad, z) in enumerate(((0.9, -0.040), (1.08, -0.030), (0.95, -0.008), (0.55, 0.028))):
            for j in range(m):
                a = 2 * math.pi * j / m
                onda = 1.0 + 0.07 * math.sin(a * 5 + 0.7)
                verts.append(cen + Vector((math.cos(a) * LENGUA_ANCHO * rad * onda, math.sin(a) * LENGUA_ANCHO * 0.9 * rad * onda, z)))
                pesos.append({"Lengua8": 1.0})
        for k in range(3):
            for j in range(m):
                a, b = k * m + j, k * m + (j + 1) % m
                caras.append((a, b, b + m, a + m))
        caras.append(tuple(range(3 * m, 4 * m)))
        caras.append(tuple(reversed(range(0, m))))
        self.pieza("lengua_plato", verts, caras, rosa, pesos)

    def boca(self):
        rojo = material("gp_boca", COLOR_BOCA, 0.9, 0.05)
        cen = Vector((LENGUA_X + 0.02, -2.08, 1.42))
        nu, nv = 18, 10
        verts, pesos, caras = [], [], []

        def pesos_de(z):
            wj = max(0.0, min(1.0, (1.445 - z) / 0.055))
            d = {h: w * (1 - wj) for h, w in PESOS_CARA.items()}
            d["Jaw"] = wj
            return d
        for i in range(nv + 1):
            lat = -math.pi / 2 + math.pi * i / nv
            for j in range(nu + 1):
                lon = math.pi * j / nu                        # solo la mitad de atrás: un cuenco abierto hacia delante
                p = cen + Vector((math.cos(lat) * math.cos(lon) * 0.25, math.cos(lat) * math.sin(lon) * 0.17, math.sin(lat) * 0.065))
                verts.append(p)
                pesos.append(pesos_de(p.z))
        for i in range(nv):
            for j in range(nu):
                a = i * (nu + 1) + j
                caras.append((a, a + 1, a + nu + 2, a + nu + 1))
        self.pieza("boca", verts, caras, rojo, pesos)
        marfil = material("gp_colmillo", COLOR_COLMILLO, 0.4, 0.4)
        for nombre, x, z, largo, abajo in (("s1", 0.17, 1.462, 0.046, False), ("s2", 0.49, 1.465, 0.046, False),
                                           ("i1", 0.20, 1.315, 0.032, True), ("i2", 0.46, 1.318, 0.032, True)):
            base = Vector((x, -2.21, z))
            punta = base + Vector((0, -0.012, largo if abajo else -largo))
            m = 8
            verts = [base + Vector((math.cos(2 * math.pi * j / m) * 0.026, math.sin(2 * math.pi * j / m) * 0.02, 0)) for j in range(m)]
            verts.append(punta)
            caras = [(j, (j + 1) % m, m) for j in range(m)]
            d = {"Jaw": 1.0} if abajo else PESOS_CARA
            self.pieza("colmillo_" + nombre, verts, caras, marfil, [d] * len(verts))

    def vientre(self):
        """Bola clara metida dentro del tronco: con Barriga a 1 no se ve; hinchada asoma como el vientre redondo de la lámina."""
        tripa = [self.color_v[i] for i, c in enumerate(self.co) if -0.7 < c.y < 0.8 and 0.9 < c.z < 1.35 and abs(c.x) < 0.6]
        tripa.sort(key=lambda q: q.sum())
        medio = np.mean(tripa[int(len(tripa) * 0.55):int(len(tripa) * 0.92)], axis=0)
        print("VIENTRE color de la tripa (%.0f, %.0f, %.0f)" % tuple(float(x) * 255 for x in medio))
        claro = material("gp_vientre", tuple(float(x) * 255 for x in medio), 0.9, 0.05)
        cen = Vector((0.0, -0.10, 1.47))
        nu, nv = 28, 18
        verts, caras = [], []
        for i in range(nv + 1):
            lat = -math.pi / 2 + math.pi * i / nv
            for j in range(nu):
                lon = 2 * math.pi * j / nu
                verts.append(cen + Vector((math.cos(lat) * math.cos(lon) * 0.43, math.cos(lat) * math.sin(lon) * 0.76, math.sin(lat) * 0.33)))
        for i in range(nv):
            for j in range(nu):
                a, b = i * nu + j, i * nu + (j + 1) % nu
                caras.append((a, b, b + nu, a + nu))
        self.pieza("vientre", verts, caras, claro, [{"Vientre": 1.0}] * len(verts))
        radios = Vector((0.43, 0.76, 0.33))
        tonos = [material("gp_vientre_%d" % i, tuple(min(255.0, float(x) * 255 * f) for x in medio), 0.95, 0.0)
                 for i, f in enumerate((0.90, 1.0, 1.09))]
        mechones = [([], []) for _ in tonos]
        total = 520
        for i in range(total):
            z = 1.0 - 2.0 * (i + 0.5) / total
            a = i * 2.399963
            d = Vector((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
            p = cen + Vector((d.x * radios.x, d.y * radios.y, d.z * radios.z))
            nn = Vector((d.x / radios.x, d.y / radios.y, d.z / radios.z)).normalized()
            cae = Vector((0.0, 0.35, -1.0))
            t = (cae - nn * cae.dot(nn)).normalized()
            s = nn.cross(t)
            verts_, caras_ = mechones[(i * 7) % 3]
            b = len(verts_)
            largo = 0.13 + 0.05 * ((i * 13) % 5) / 4
            verts_ += [p - s * 0.045 - nn * 0.004, p + s * 0.045 - nn * 0.004, p + t * largo + nn * 0.030]
            caras_.append((b, b + 1, b + 2))
        for i, (verts_, caras_) in enumerate(mechones):
            self.pieza("vientre_pelo_%d" % i, verts_, caras_, tonos[i], [{"Vientre": 1.0}] * len(verts_))

    # ── ojos ──
    def medir_ojos(self):
        for l, ref in REF_OJOS.items():
            isla = self.isla_ojo[l]
            normales = Vector((0, 0, 0))
            for p in self.malla.data.polygons:
                if self.de[p.vertices[0]] == isla and p.normal.y < -0.3:
                    normales += p.normal * p.area
            n = normales.normalized()
            u = Vector((0, 0, 1)).cross(n).normalized()      # horizontal
            v = n.cross(u).normalized()                      # arriba del ojo
            vistos, alturas = [], []
            for i in range(-30, 31):
                for j in range(-30, 31):
                    o = ref + u * (i * 0.013) + v * (j * 0.013) + n * 1.5
                    loc, _, cara, _ = self.bvh.ray_cast(o, -n)
                    if loc is not None and self.de[self.caras[cara][0]] == isla:
                        vistos.append((i * 0.013, j * 0.013))
                        alturas.append((i * 0.013, j * 0.013, (loc - ref).dot(n)))
            us = sorted(x for x, _ in vistos)
            vs = sorted(y for _, y in vistos)
            u0, u1 = us[len(us) // 100], us[len(us) * 99 // 100]
            v0, v1 = vs[len(vs) // 100], vs[len(vs) * 99 // 100]
            c = ref + u * (u0 + u1) / 2 + v * (v0 + v1) / 2
            ru, rv = (u1 - u0) / 2, (v1 - v0) / 2
            self.ojos[l] = (c, u, v, n, ru, rv)
            # el globo como una cúpula lisa (ajuste de 2.º grado) que no deja nada del ojo por fuera
            cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
            A = np.array([(1.0, x - cu, y - cv, (x - cu) ** 2, (y - cv) ** 2) for x, y, _ in alturas])
            z = np.array([q[2] for q in alturas])
            k = np.linalg.lstsq(A, z, rcond=None)[0]
            k[0] += float(np.percentile(z - A @ k, 99.0)) + float((ref + u * cu + v * cv - c).dot(n))
            self.cupula[l] = k
            print("OJO %s centro (%.3f %.3f %.3f) radios %.3f x %.3f normal (%.2f %.2f %.2f)" % ((l,) + tuple(c) + (ru, rv) + tuple(n)))

    def pegar(self, ojo, du, dv, sobre):
        """Punto de la cúpula del ojo en (du, dv), separado `sobre` hacia fuera. Fuera del globo no sigue curvando."""
        c, u, v, n, ru, rv = ojo
        k = self.cupula[min(self.ojos, key=lambda l: (self.ojos[l][0] - c).length)]
        x, y = max(-ru, min(ru, du)), max(-rv, min(rv, dv))
        alto = k[0] + k[1] * x + k[2] * y + k[3] * x * x + k[4] * y * y
        return c + u * du + v * dv + n * (float(alto) + sobre)

    def ojo_redondo(self, l, ojo, mats):
        """Ojo de susto: apenas mayor que el pintado, orientado según la cara en su sitio y pegado a ella: esclerótica en aro fino,
        iris ámbar grande, pupila pequeña, brillo arriba y borde marrón fino."""
        c, u0, v0, n0, ru, rv = ojo
        radio = 0.150
        lado = 1.0 if l == "L" else -1.0
        pts = []
        for i in range(-10, 11):
            for j in range(-10, 11):
                o = c + Vector((i * radio / 6, -1.0, j * radio / 6))
                loc, _, _, d = self.bvh_cara.ray_cast(o, Vector((0, 1, 0)))
                if loc is not None and d < 1.6 and (loc - c).length < radio * 1.9:
                    pts.append((loc.x, loc.y, loc.z))
        P = np.array(pts)
        nn = np.linalg.svd(P - P.mean(axis=0))[2][2]
        nn = Vector((float(nn[0]), float(nn[1]), float(nn[2])))
        if nn.y > 0:
            nn = -nn
        n = (nn.normalized() * 0.4 + Vector((0.30 if lado > 0 else -0.08, -0.95, 0.06)).normalized() * 0.6).normalized()
        u = Vector((0, 0, 1)).cross(n).normalized()
        v = n.cross(u).normalized()
        muestras = []
        for i in range(-10, 11):
            for j in range(-10, 11):
                if i * i + j * j > 100:
                    continue
                x, y = radio * i / 10, radio * j / 10
                loc, _, _, d = self.bvh_cara.ray_cast(c + u * x + v * y + n * 0.6, -n)
                if loc is not None and d < 0.9:
                    muestras.append((x, y, (loc - c).dot(n)))
        A = np.array([(1.0, x, y, x * x, y * y) for x, y, _ in muestras])
        z = np.array([q[2] for q in muestras])
        k = np.linalg.lstsq(A, z, rcond=None)[0]
        k[3] *= 0.5
        k[4] *= 0.5
        k[0] += float(np.percentile(z - A @ k, 88)) + (0.008 if lado > 0 else 0.032)
        h = "OjoSusto." + l
        print("SUSTO %s radio %.3f normal (%.2f %.2f %.2f)" % (l, radio, n.x, n.y, n.z))

        def punto(r, a, sobre=0.0):
            x, y = math.cos(a) * radio * r, math.sin(a) * radio * r
            alto = float(k[0] + k[1] * x + k[2] * y + k[3] * x * x + k[4] * y * y) + 0.028 * max(0.0, 1.0 - r * r) + sobre
            return c + u * x + v * y + n * alto
        pasos = 36
        anillos = [0.10, 0.22, 0.44, 0.66, 0.80, 0.92, 1.0]       # pupila .22 · iris .66 · blanco .92 · borde
        material_de = [0, 0, 1, 1, 2, 2, 3]
        verts = [punto(0.0, 0.0)]
        for r in anillos:
            verts += [punto(r, 2 * math.pi * j / pasos) for j in range(pasos)]
        verts += [punto(1.02, 2 * math.pi * j / pasos) - n * 0.05 for j in range(pasos)]
        caras = [(0, 1 + j, 1 + (j + 1) % pasos) for j in range(pasos)]
        indices = [material_de[0]] * pasos
        for q in range(len(anillos)):
            for j in range(pasos):
                a, b = 1 + q * pasos + j, 1 + q * pasos + (j + 1) % pasos
                caras.append((a, a + pasos, b + pasos, b))
                indices.append(material_de[q + 1] if q + 1 < len(anillos) else 3)
        o = self.pieza("susto_" + l, verts, caras, mats[0], [{h: 1.0}] * len(verts))
        for m in mats[1:]:
            o.data.materials.append(m)
        for p, m_ in zip(o.data.polygons, indices):
            p.material_index = m_
        centro = punto(0.42, 2.0, 0.010)
        brillo = [centro + (u * math.cos(a) + v * math.sin(a)) * radio * 0.11 for a in (2 * math.pi * j / 10 for j in range(10))]
        self.pieza("brillo_" + l, brillo, [tuple(range(10))], mats[4], [{h: 1.0}] * len(brillo))
    def disco(self, ojo, ru, rv, radios, sobre, pasos=28):
        verts = [self.pegar(ojo, 0, 0, sobre)]
        for r in radios:
            for j in range(pasos):
                a = 2 * math.pi * j / pasos
                verts.append(self.pegar(ojo, math.cos(a) * ru * r, math.sin(a) * rv * r, sobre))
        caras = [(0, 1 + j, 1 + (j + 1) % pasos) for j in range(pasos)]
        anillo = [0] * pasos
        for k in range(len(radios) - 1):
            for j in range(pasos):
                a, b = 1 + k * pasos + j, 1 + k * pasos + (j + 1) % pasos
                caras.append((a, a + pasos, b + pasos, b))
                anillo.append(k + 1)
        return verts, caras, anillo

    def parpados_y_susto(self):
        linea = material("gp_linea", COLOR_LINEA, 0.9, 0.05)
        borde = material("gp_borde", (78, 44, 24), 0.8, 0.1)
        blanco = material("gp_blanco", COLOR_BLANCO, 0.35, 0.3)
        ambar = material("gp_ambar", COLOR_AMBAR, 0.35, 0.3)
        pupila = material("gp_pupila", COLOR_PUPILA, 0.3, 0.3)
        brillo = material("gp_brillo", (255, 255, 255), 0.2, 0.5)
        for l, ojo in self.ojos.items():
            c, u, v, n, ru, rv = ojo
            # color del pelo de alrededor
            muestras = []
            ojos = set(self.isla_ojo.values())
            for j in range(48):
                a = 2 * math.pi * j / 48
                for r in (1.45, 1.7):
                    p = c + u * math.cos(a) * ru * r + v * abs(math.sin(a)) * rv * r
                    loc, _, cara, _ = self.bvh.ray_cast(p + n * 0.8, -n)
                    if loc is not None and self.de[self.caras[cara][0]] not in ojos:
                        muestras.append(self.color_v[self.caras[cara][0]])
            muestras.sort(key=lambda q: q.sum())
            medio = np.mean(muestras[int(len(muestras) * 0.45):int(len(muestras) * 0.85)], axis=0)
            pelo = material("gp_parpado_" + l, tuple(float(x) * 255 for x in medio), 0.8, 0.15)
            h = "Parpado." + l
            verts, caras, _ = self.disco(ojo, ru * 1.18, rv * 1.22, [0.2, 0.4, 0.55, 0.7, 0.85, 1.0], 0.032)
            self.pieza("parpado_" + l, verts, caras, pelo, [{h: 1.0}] * len(verts))
            # raya curva del ojo cerrado: ‿ con el rabillo exterior un poco alto
            fuera = 1.0 if l == "L" else -1.0
            verts, caras = [], []
            m = 24
            for i in range(m + 1):
                t = -1.0 + 2.0 * i / m
                du = t * ru * 1.04
                dv = -rv * 0.38 + rv * 0.40 * t * t + rv * 0.14 * t * fuera
                g = rv * 0.14 * (1.0 - 0.6 * t * t) + 0.008
                verts.append(self.pegar(ojo, du, dv + g, 0.048))
                verts.append(self.pegar(ojo, du, dv - g, 0.048))
            caras = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(m)]
            self.pieza("pestana_" + l, verts, caras, linea, [{h: 1.0}] * len(verts))
            self.ojo_redondo(l, ojo, (pupila, ambar, blanco, borde, brillo))

    # ── cuerno ──
    def cuerno(self):
        me = self.malla.data
        base = me.materials[0]
        m = base.copy()
        m.name = "gp_cuerno"
        nt = m.node_tree
        p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        enlace = p.inputs["Base Color"].links[0]
        origen = enlace.from_socket
        nt.links.remove(enlace)
        mez = nt.nodes.new("ShaderNodeMix")
        mez.data_type = "RGBA"
        mez.blend_type = "MULTIPLY"
        mez.inputs[0].default_value = 1.0
        nt.links.new(origen, mez.inputs[6])
        mez.inputs[7].default_value = TINTE_CUERNO
        nt.links.new(mez.outputs[2], p.inputs["Base Color"])
        for e in list(p.inputs["Roughness"].links):
            nt.links.remove(e)
        for e in list(p.inputs["Metallic"].links):
            nt.links.remove(e)
        p.inputs["Roughness"].default_value = 0.42
        p.inputs["Metallic"].default_value = 0.0
        me.materials.append(m)
        k = 0
        for f in me.polygons:
            if self.de[f.vertices[0]] == self.isla_cuerno:
                f.material_index = len(me.materials) - 1
                k += 1
        punta = max((self.co[i] for i in self.grupos[self.isla_cuerno]), key=lambda c: c.z)
        self.punta_cuerno = punta.copy()
        # El lince reparte el cuerno entre la cabeza, el cuello y la oreja izquierda (la punta, solo de la oreja): se doblaba al bajarla.
        # Todo el cuerno con los mismos pesos que la frente de la que sale: se mueve en bloque con ella.
        for i in self.grupos[self.isla_cuerno]:
            for g in [g.group for g in me.vertices[i].groups]:
                self.malla.vertex_groups[g].remove([i])
            for h, w in PESOS_CUERNO.items():
                self.malla.vertex_groups[h].add([i], w, "REPLACE")
        print("CUERNO %d caras en azabache · punta (%.3f %.3f %.3f)" % ((k,) + tuple(punta)))

    def juntar(self):
        bpy.ops.object.select_all(action="DESELECT")
        for o in self.piezas:
            o.select_set(True)
        self.malla.select_set(True)
        bpy.context.view_layer.objects.active = self.malla
        bpy.ops.object.join()
        self.malla.name = "Gatipedro"
        nombres = {g.name for g in self.malla.vertex_groups}
        for n in NUEVOS:
            if n not in nombres:
                self.malla.vertex_groups.new(name=n)


def main():
    carpeta_de_trabajo()
    bpy.context.preferences.filepaths.save_version = 0
    O = Obra()
    O.medir_ojos()
    O.huesos()
    O.limpiar_patas()
    O.suavizar_cuello()
    O.pesos_malla()
    O.rigidizar_mechones()
    O.cuerno()
    O.cortar_boca()
    O.lengua()
    O.boca()
    O.vientre()
    O.parpados_y_susto()
    O.juntar()
    hueso = O.arm.data.bones["Head"]
    O.arm["punta_cuerno_en_head"] = list(hueso.matrix_local.inverted() @ O.punta_cuerno)
    O.arm["punta_cuerno_reposo"] = list(O.punta_cuerno)
    for a in bpy.data.actions:
        a.use_fake_user = True
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_MODELO, compress=True)
    print("MODELO", BLEND_MODELO, len(O.malla.data.vertices), "vértices,", len(O.arm.data.bones), "huesos")


main()
