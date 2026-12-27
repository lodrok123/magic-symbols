"""26/12/2026 · PASO 2 del camino de gestos del Canouro: IK de las cuatro patas, los tres gestos nuevos y su horneado.

Lee output/canouro_gestos/canouro_base.glb + meta.json (herramientas/exportar_gestos_canouro.gd) y escribe:
  --modo gestos      canouro_gestos.blend (con la IK montada: acciones «…_IK», se abren y se mueven los huesos «ctl_*») y canouro_horneado.glb
  --modo ida_vuelta  canouro_ida_vuelta.glb: los 33 clips antiguos pasados por Blender sin tocarlos (para medir el error del camino)
Se lanza con lanzar.ps1.

Medidas en UNIDADES DEL COMBATE (las de docs/conceptos/canouro_combate/hoy/clips.txt) y ejes del ANIMAL: x = su izquierda, y = arriba, z = delante.
Giros en grados: cabeceo + = morro abajo · guiñada + = hacia su izquierda · ladeo + = el lomo cae hacia su derecha.
"""
import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30

# ───────────────────────────── C34 · MORDISCO (1,00 s) ─────────────────────────────
# t (s) · cadera (z, y) · pecho (z, y) · cuello = cabeceo de cuello · cabeza = cabeceo final de la cabeza · ladeo
# `morro`: en vez de `cuello`, se busca el cabeceo de cuello que deja la punta del morro a esa altura (u).
# `curva`: cómo se llega a esta postura desde la anterior (suave, golpe = acelera hasta chocar, frena = sale rápido y frena).
MORDISCO_DURA = 1.0
MORDISCO = [
    dict(t=0.000, cad=(0.00, 0.00), pec=(0.00, 0.00), cuello=0.0, cabeza=0.0, ladeo=0.0),
    dict(t=0.1667, cad=(-0.24, -0.16), pec=(-0.20, -0.13), cuello=-30.0, cabeza=-21.0, ladeo=0.0, curva="frena"),
    dict(t=0.4333, cad=(-0.27, -0.18), pec=(-0.23, -0.15), cuello=-36.0, cabeza=-26.0, ladeo=0.0, curva="suave"),
    dict(t=0.5333, cad=(0.29, -0.09), pec=(0.45, -0.11), morro=0.70, cabeza=12.0, ladeo=15.0, curva="golpe"),
    dict(t=0.6333, cad=(0.26, -0.08), pec=(0.42, -0.10), morro=0.80, cabeza=8.0, ladeo=14.0, curva="suave"),
    dict(t=0.7333, cad=(0.28, -0.09), pec=(0.44, -0.11), morro=0.73, cabeza=10.0, ladeo=12.0, curva="suave"),
    dict(t=1.000, cad=(0.00, 0.00), pec=(0.00, 0.00), cuello=0.0, cabeza=0.0, ladeo=0.0, curva="suave"),
]
# Boca (° de apertura, se interpola recta). El rugido del juego abre 28°.
MORDISCO_BOCA = [(0.0, 0.0), (0.0667, 8.0), (0.1667, 30.0), (0.2667, 37.0), (0.4333, 39.0), (0.500, 22.0), (0.5333, 0.0), (1.0, 0.0)]
# Sacudida lateral de la cabeza con la presa: de A a B, ±grados, ciclos.
SACUDIDA = (0.5333, 0.7333, 12.0, 1.5)
CUELLO_REPARTO = {"Neck1": 0.35, "Neck2": 0.35, "Neck3": 0.30}

# ───────────────────────────── C35 · GALOPE COJO (sobre C10) ─────────────────────────────
# Criterio: que se LEA desde la vista de juego (cámara alta: el sube y baja apenas se nota; lo lateral y la silueta sí).
COJO_CAE = 0.0             # fotogramas tras el centro del apoyo izquierdo en que el cuerpo está más vencido
# La mano mala no toca nunca el suelo: va LLEVADA delante y arriba, respecto a la articulación del hombro.
COJO_LLEVA = (-0.02, 0.30)     # (bajo, delante) del hombro, u
COJO_ABRE = 0.65               # u abierta hacia fuera (su derecha), para que asome de la silueta
COJO_ALTO_MIN = 0.78           # la punta más baja de la planta no baja de aquí (u)
COJO_VAIVEN = (0.09, 0.07)     # (delante-detrás, arriba-abajo) u de vaivén al ritmo del galope
COJO_PECHO_X = 0.32            # u de pecho hacia la izquierda cuando carga la mano buena
COJO_PECHO_Y = 0.13            # u que además cae
COJO_BALANCEO = 22.0           # ° de pecho vencido a la izquierda
COJO_CABEZA_CAE = 30.0         # ° de cuello abajo en ese apoyo
COJO_CABEZA_SUBE = 6.0         # ° de cuello arriba cuando tocaría cargar la derecha
COJO_CABEZA_GIRA = 25.0        # ° de cabeza hacia la izquierda
COJO_ANCHO = 0.36              # media anchura del bandazo, en parte del ciclo
COJO_AGUANTA = 0.35            # 0 = la mano buena como en C10; más = pasa más despacio por su apoyo (misma trayectoria, aguanta más)

# ───────────────────────────── C36 · APUNTA COJO (sobre C19) ─────────────────────────────
APUNTA_CUERPO_X = 0.06         # u de todo el cuerpo hacia la mano buena…
APUNTA_PECHO_X = 0.14          # …y además el pecho (juntos ≈ 0,18)
APUNTA_LADEO = 11.0            # ° de pecho vencido a la izquierda (el hombro derecho queda alto)
APUNTA_CUELLO = 8.0            # ° de cuello más bajo
APUNTA_CABEZA_LADEO = 12.0     # ° de cabeza ladeada hacia el lado bueno
APUNTA_CABEZA_GIRA = 8.0       # ° de cabeza girada hacia el lado bueno
APUNTA_ADELANTA = 0.05         # u que la mano levantada va por delante de su sitio
APUNTA_ABRE = 0.55             # u abierta hacia fuera
# (parte del clip, altura del punto más bajo de la mano derecha): en el aire · baja, roza y se retira de un respingo · temblor
APUNTA_MANO = [(0.0, 0.72), (0.20, 0.76), (0.33, 0.25), (0.40, 0.0), (0.43, 0.0), (0.50, 0.95), (0.56, 0.68), (0.61, 0.86), (0.66, 0.66),
               (0.71, 0.80), (0.77, 0.68), (0.88, 0.75), (1.0, 0.72)]
APUNTA_RESPINGO = [(0.0, 0.0), (0.42, 0.0), (0.50, -14.0), (0.68, 0.0), (1.0, 0.0)]   # ° de cuello (− = arriba)

# ───────────────────────────── patas ─────────────────────────────
# (en el GLB los huesos se llaman «_L/_R»: Godot cambia el punto al exportar)
# nombre: (hueso FF de la IK original, cadena de arriba abajo; el último es el que lleva la planta)
PATAS = {
    "mano.L": ("FF_L", ["FrontUpperLeg_L", "FrontLowerLeg_L"]),
    "mano.R": ("FF_R", ["FrontUpperLeg_R", "FrontLowerLeg_R"]),
    "pie.L": ("FFB_L", ["BackLeg_L", "BackUpperLeg_L", "BackLowerLeg_L"]),
    "pie.R": ("FFB_R", ["BackLeg_R", "BackUpperLeg_R", "BackLowerLeg_R"]),
}
IK_PASADAS = 500
ALCANCE_MAX = 0.97           # cadera-punta como mucho esta parte del largo de la pata (en las puntas que se mueven de sitio)

E = 1.0          # escala del combate (meta.json)
ORIGEN = Vector((0, 0, 0))


def A(x, y, z):
    """Vector del animal (u) → vector de la armadura de Blender."""
    return Vector((x, -z, y)) / E


def DE_A(v):
    """Punto de la armadura → punto del animal (u, respecto al jefe en el suelo)."""
    return Vector((v.x * E, v.z * E, -v.y * E)) + ORIGEN


EJE_CABECEO = Vector((1, 0, 0))
EJE_GUINADA = Vector((0, 0, 1))
EJE_LADEO = Vector((0, -1, 0))


def suave(u):
    return u * u * (3.0 - 2.0 * u)


def curva(nombre, u):
    if nombre == "golpe":
        return u ** 1.1                                        # más brusco (u²), las patas se despegan del suelo ENTRE dos fotogramas
    if nombre == "frena":
        return 1.0 - (1.0 - u) * (1.0 - u)
    return suave(u)


def tabla(puntos, x, ease=False):
    if x <= puntos[0][0]:
        return puntos[0][1]
    for (x0, y0), (x1, y1) in zip(puntos, puntos[1:]):
        if x <= x1:
            u = (x - x0) / (x1 - x0)
            return y0 + (y1 - y0) * (suave(u) if ease else u)
    return puntos[-1][1]


# ───────────────────────────── escena ─────────────────────────────
class Taller:
    def __init__(self, glb):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = bpy.context.scene
        sc.render.fps = FPS
        bpy.ops.import_scene.gltf(filepath=glb)
        self.arm = next(o for o in sc.objects if o.type == "ARMATURE")
        ad = self.arm.animation_data or self.arm.animation_data_create()
        for t in list(ad.nla_tracks):
            ad.nla_tracks.remove(t)
        ad.action = None
        self.originales = {a.name.split("_Armature")[0]: a for a in bpy.data.actions}
        self.huesos = [b.name for b in self.arm.data.bones]
        # orden de padres a hijos
        self.orden = []

        def baja(b):
            self.orden.append(b.name)
            for h in b.children:
                baja(h)
        for b in self.arm.data.bones:
            if b.parent is None:
                baja(b)
        for pb in self.arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        print("IMPORTADO", self.arm.name, len(self.huesos), "huesos,", len(self.originales), "acciones")

    def poner_accion(self, a):
        ad = self.arm.animation_data
        ad.action = a
        if a is not None and len(a.slots):
            ad.action_slot = a.slots[0]

    def reposo(self):
        for pb in self.arm.pose.bones:
            pb.location = (0, 0, 0)
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.scale = (1, 1, 1)

    def fotogramas(self, a):
        return int(round(a.frame_range[1] - a.frame_range[0])) + 1

    def evaluar(self, a, k):
        """Canales locales de la acción en el fotograma k (sin restricciones)."""
        self.poner_accion(None)
        self.reposo()
        self.poner_accion(a)
        bpy.context.scene.frame_set(int(round(a.frame_range[0])) + k)
        bpy.context.view_layer.update()
        return {n: (p.location.copy(), p.rotation_quaternion.copy(), p.scale.copy()) for n, p in ((n, self.arm.pose.bones[n]) for n in self.huesos)}

    def poner(self, canales):
        for n, (l, r, s) in canales.items():
            p = self.arm.pose.bones[n]
            p.location, p.rotation_quaternion, p.scale = l, r, s
        bpy.context.view_layer.update()

    def matrices(self):
        return {n: self.arm.pose.bones[n].matrix.copy() for n in self.huesos}

    # ── huesos auxiliares e IK ──
    def medir_plantas(self):
        """La planta VISIBLE de cada pata, sacada de la piel (en la mano derecha queda 0,4 u por delante del hueso «FF», que no sirve).
        punta = centro de la planta (es lo que persigue la IK) · talón y dedos = sus dos bordes de apoyo."""
        malla = max((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
        al_arm = self.arm.matrix_world.inverted() @ malla.matrix_world
        self.plantas, self.centro, self.talon, self.dedos = {}, {}, {}, {}
        for nombre, (ff, cadena) in PATAS.items():
            grupo = malla.vertex_groups[cadena[-1]].index
            vs = []
            for v in malla.data.vertices:
                if any(g.group == grupo and g.weight > 0.5 for g in v.groups):
                    co = al_arm @ v.co
                    if DE_A(co).y < 0.14:
                        vs.append(co)
            self.plantas[nombre] = vs
            p = [DE_A(c) for c in vs]
            suelo = min(q.y for q in p)
            base = [q for q in p if q.y < suelo + 0.05]
            x = sum(q.x for q in base) / len(base)
            zs = sorted(q.z for q in base)
            z0, z1 = zs[len(zs) // 20], zs[len(zs) * 19 // 20]
            self.centro[nombre] = A(*(Vector((x, suelo, (z0 + z1) * 0.5)) - ORIGEN))
            self.talon[nombre] = A(*(Vector((x, suelo, z0)) - ORIGEN))
            self.dedos[nombre] = A(*(Vector((x, suelo, z1)) - ORIGEN))
            print("PLANTA %s: %d vértices, suelo %.3f, apoyo z %.2f…%.2f (hueso FF en z %.2f)" % (nombre, len(vs), suelo, z0, z1,
                                                                                         DE_A(self.arm.data.bones[ff].matrix_local.translation).z))

    def deforma(self, nombre):
        """Del reposo a la pose puesta, para lo que va con el hueso de abajo de la pata."""
        hueso = PATAS[nombre][1][-1]
        return self.arm.pose.bones[hueso].matrix @ self.arm.data.bones[hueso].matrix_local.inverted()

    def suela(self, nombre):
        """Altura (u) del punto más bajo de la planta en la pose puesta."""
        m = self.deforma(nombre)
        return min(DE_A(m @ c).y for c in self.plantas[nombre])

    def poner_ctl(self, nombre, punto):
        reposo = self.arm.data.bones["ctl_" + nombre].matrix_local
        self.arm.pose.bones["ctl_" + nombre].location = reposo.to_3x3().inverted() @ (A(*(punto - ORIGEN)) - reposo.translation)

    def orientar(self, destino):
        """Postura de salida de las manos (dos huesos) para la IK: el codo, resuelto con giros mínimos y en el plano que ya traía. Sin esto
        la IK puede retorcer el brazo sobre su eje y el hombro se arruga."""
        pb = self.arm.pose.bones
        for nombre, punto in destino.items():
            ff, cadena = PATAS[nombre]
            if len(cadena) != 2:
                continue
            arriba, abajo = pb[cadena[0]], pb[cadena[1]]
            H = arriba.matrix.translation.copy()
            C = abajo.matrix.translation.copy()
            P = pb["punta_" + nombre].tail.copy()
            T = A(*(punto - ORIGEN))
            a, b = (C - H).length, (P - C).length
            u = (T - H).normalized()
            d = max(abs(a - b) + 1e-5, min((T - H).length, a + b - 1e-5))
            x = (a * a - b * b + d * d) / (2.0 * d)
            # hacia dónde sale el codo: el de la postura que había respecto a su línea hombro-punta, llevado con esa línea
            u0 = (P - H).normalized()
            n = (C - H) - u0 * (C - H).dot(u0)
            n = u0.rotation_difference(u) @ n
            if n.length < 1e-6:
                continue
            codo = H + u * x + n.normalized() * math.sqrt(max(a * a - x * x, 0.0))
            self.girar_q(cadena[0], (C - H).rotation_difference(codo - H))
            C = abajo.matrix.translation.copy()
            P = pb["punta_" + nombre].tail.copy()
            self.girar_q(cadena[1], (P - C).rotation_difference(T - C))

    def girar_q(self, hueso, q):
        p = self.arm.pose.bones[hueso]
        m = p.matrix.copy()
        c = m.translation.copy()
        p.matrix = Matrix.Translation(c) @ q.to_matrix().to_4x4() @ Matrix.Translation(-c) @ m
        bpy.context.view_layer.update()

    def no_tan_cerca(self, nombre, punto):
        """El brazo mide mucho menos que la pierna: a menos de (pierna − brazo) del hombro no llega la punta. Si cae dentro, se aparta hacia delante o hacia atrás."""
        ff, cadena = PATAS[nombre]
        pb = self.arm.pose.bones
        H, C, P = pb[cadena[0]].matrix.translation, pb[cadena[1]].matrix.translation, pb["punta_" + nombre].tail
        minimo = (abs((P - C).length - (C - H).length) + 0.004) * E
        cadera = DE_A(H)
        v = punto - cadera
        if v.length >= minimo:
            return punto
        lado = 1.0 if v.z >= 0.0 else -1.0
        return Vector((punto.x, punto.y, cadera.z + lado * math.sqrt(max(minimo * minimo - v.x * v.x - v.y * v.y, 0.0))))

    def elevar(self, nombre, punto, minimo):
        """Sube la punta hasta que el punto MÁS BAJO de la planta (que al girar la pata cuelga por debajo de su centro) quede a `minimo` u."""
        destino = self.no_tan_cerca(nombre, punto.copy())
        for _ in range(8):
            self.silenciar_ik(True)
            self.orientar({nombre: destino})
            self.silenciar_ik(False)
            self.poner_ctl(nombre, destino)
            bpy.context.view_layer.update()
            falta = minimo - self.suela(nombre)
            if falta < 0.002:
                break
            destino.y += falta
            destino = self.no_tan_cerca(nombre, destino)
        self.silenciar_ik(True)
        return destino

    def apoyar(self, apoyos):
        """Dónde tiene que ir cada punta para que la planta no se hunda al inclinarse la pata: rueda sobre los dedos si la pata se echa
        adelante y sobre el talón si se echa atrás. `apoyos`: nombre → (matriz de la planta, punta, talón, dedos) de la postura de partida."""
        destino = {n: a[1] for n, a in apoyos.items()}
        for _ in range(5):
            self.silenciar_ik(True)
            self.orientar(destino)
            self.silenciar_ik(False)
            for n, p in destino.items():
                self.poner_ctl(n, p)
            bpy.context.view_layer.update()
            for n, (m0, c0, talon, dedos) in apoyos.items():
                giro = self.deforma(n).to_3x3() @ m0.to_3x3().inverted()
                arriba = giro @ Vector((0, 0, 1))
                d = math.atan2(-arriba.y, arriba.z)              # + = la pata se echa adelante
                eje = dedos if d > 0 else talon
                v = c0 - eje
                destino[n] = eje + Vector((v.x, v.y * math.cos(d) - v.z * math.sin(d), v.y * math.sin(d) + v.z * math.cos(d)))
        self.silenciar_ik(True)
        return destino

    def montar_ik(self):
        bpy.context.view_layer.objects.active = self.arm
        self.arm.select_set(True)
        self.poner_accion(None)
        self.reposo()
        bpy.ops.object.mode_set(mode="EDIT")
        eb = self.arm.data.edit_bones
        for nombre, (ff, cadena) in PATAS.items():
            punta = self.centro[nombre]
            baja = eb[cadena[-1]]
            aux = eb.new("punta_" + nombre)
            aux.head = baja.head.copy()
            aux.tail = punta
            aux.parent = baja
            aux.use_deform = False
            ctl = eb.new("ctl_" + nombre)
            ctl.head = punta
            ctl.tail = punta + A(0, 0.12, 0)
            ctl.use_deform = False
        bpy.ops.object.mode_set(mode="OBJECT")
        for nombre, (ff, cadena) in PATAS.items():
            aux = self.arm.pose.bones["punta_" + nombre]
            aux.rotation_mode = "QUATERNION"
            aux.lock_ik_x = aux.lock_ik_y = aux.lock_ik_z = True
            c = aux.constraints.new("IK")
            c.name = "ik_pata"
            c.target = self.arm
            c.subtarget = "ctl_" + nombre
            c.chain_count = len(cadena) + 1
            c.iterations = IK_PASADAS
            c.use_stretch = False
            self.arm.pose.bones["ctl_" + nombre].rotation_mode = "QUATERNION"

    def silenciar_ik(self, si):
        for nombre in PATAS:
            p = self.arm.pose.bones.get("punta_" + nombre)
            if p is not None:
                for c in p.constraints:
                    c.mute = si
        bpy.context.view_layer.update()

    def punta(self, nombre):
        """Punta de la pata (u, animal) en la pose que haya puesta."""
        return DE_A(self.arm.pose.bones["punta_" + nombre].tail)

    def alcance(self, nombre):
        """Distancia cadera-punta partida por el largo de la pata."""
        ff, cadena = PATAS[nombre]
        pb = self.arm.pose.bones
        juntas = [pb[n].matrix.translation.copy() for n in cadena] + [pb["punta_" + nombre].tail.copy()]
        largo = sum((b - a).length for a, b in zip(juntas, juntas[1:]))
        return (juntas[-1] - juntas[0]).length / largo

    def al_alcance(self, nombre, punto, tope=ALCANCE_MAX):
        """Acerca la punta a la cadera si con ella allí la pata quedaría más estirada que `tope`."""
        ff, cadena = PATAS[nombre]
        pb = self.arm.pose.bones
        juntas = [pb[n].matrix.translation.copy() for n in cadena] + [pb["punta_" + nombre].tail.copy()]
        largo = sum((b - a).length for a, b in zip(juntas, juntas[1:])) * E * tope
        cadera = DE_A(juntas[0])
        v = punto - cadera
        return punto if v.length <= largo else cadera + v.normalized() * largo

    def morro(self):
        return DE_A(self.arm.pose.bones["Head"].matrix @ self.morro_local)

    # ── retoques sobre la pose ──
    def girar(self, hueso, eje, grados, alrededor=None):
        if abs(grados) < 1e-6:
            return
        p = self.arm.pose.bones[hueso]
        m = p.matrix.copy()
        c = m.translation.copy() if alrededor is None else alrededor
        p.matrix = Matrix.Translation(c) @ Matrix.Rotation(math.radians(grados), 4, eje) @ Matrix.Translation(-c) @ m
        bpy.context.view_layer.update()

    def mover(self, hueso, delta):
        p = self.arm.pose.bones[hueso]
        p.matrix = Matrix.Translation(delta) @ p.matrix
        bpy.context.view_layer.update()

    def cabeza(self, cabeceo, guinada, ladeo):
        """Gira la cabeza y, con ella, las orejas (cuelgan de Neck3, no de Head)."""
        pivote = self.arm.pose.bones["Head"].matrix.translation.copy()
        for n in ["Head", "Ear1_L", "Ear1_R"]:
            self.girar(n, EJE_GUINADA, guinada, pivote)
            self.girar(n, Matrix.Rotation(math.radians(guinada), 3, EJE_GUINADA) @ EJE_CABECEO, cabeceo, pivote)
            self.girar(n, EJE_LADEO, ladeo, pivote)

    def cuello(self, grados):
        for n, parte in CUELLO_REPARTO.items():
            self.girar(n, EJE_CABECEO, grados * parte)

    # ── claves ──
    def nueva_accion(self, nombre):
        self.poner_accion(None)
        a = bpy.data.actions.new(nombre)
        a.use_fake_user = True
        self.poner_accion(a)
        self._previas = {}
        return a

    def clave(self, hueso, k, loc, rot, sca=None):
        p = self.arm.pose.bones[hueso]
        rot = rot.copy()
        if hueso in self._previas:
            rot.make_compatible(self._previas[hueso])
        self._previas[hueso] = rot
        p.location, p.rotation_quaternion = loc, rot
        p.keyframe_insert("location", frame=k, group=hueso)
        p.keyframe_insert("rotation_quaternion", frame=k, group=hueso)
        if sca is not None:
            p.scale = sca
            p.keyframe_insert("scale", frame=k, group=hueso)

    def local_de(self, m):
        """Canales locales que dan las matrices de pose `m` (espacio de la armadura)."""
        r = {}
        for n in self.huesos:
            b = self.arm.data.bones[n]
            if b.parent is None:
                base = b.matrix_local.inverted() @ m[n]
            else:
                base = (b.parent.matrix_local.inverted() @ b.matrix_local).inverted() @ (m[b.parent.name].inverted() @ m[n])
            r[n] = base.decompose()
        return r


# ───────────────────────────── gestos ─────────────────────────────
def postura_mordisco(t, claves):
    for k0, k1 in zip(claves, claves[1:]):
        if t <= k1["t"] + 1e-6:
            u = curva(k1.get("curva", "suave"), max(0.0, min(1.0, (t - k0["t"]) / (k1["t"] - k0["t"]))))
            mez = lambda a, b: a + (b - a) * u
            return {
                "cad": (mez(k0["cad"][0], k1["cad"][0]), mez(k0["cad"][1], k1["cad"][1])),
                "pec": (mez(k0["pec"][0], k1["pec"][0]), mez(k0["pec"][1], k1["pec"][1])),
                "cuello": mez(k0["cuello"], k1["cuello"]), "cabeza": mez(k0["cabeza"], k1["cabeza"]), "ladeo": mez(k0["ladeo"], k1["ladeo"]),
            }
    ult = claves[-1]
    return {c: ult[c] for c in ("cad", "pec", "cuello", "cabeza", "ladeo")}


def aplicar_mordisco(T, base, p, guinada, boca):
    T.poner(base)
    cad = A(0, p["cad"][1], p["cad"][0])
    resto = A(0, p["pec"][1], p["pec"][0]) - cad
    T.mover("Body", cad)
    T.mover("Torso", resto * 0.5)
    T.mover("Torso2", resto * 0.5)
    T.cuello(p["cuello"])
    # `cabeza` es el cabeceo final: se le descuenta lo que ya ha girado el cuello
    T.cabeza(p["cabeza"] - p["cuello"], guinada, p["ladeo"])
    j = T.arm.pose.bones["Jaw"]
    j.rotation_quaternion = Quaternion(T.eje_boca, math.radians(boca))
    bpy.context.view_layer.update()


def resolver_morro(T, base, claves):
    """Cambia cada `morro` por el cabeceo de cuello que lo consigue (bisección)."""
    for k in claves:
        if "morro" not in k:
            continue
        a, b = -30.0, 85.0
        for _ in range(24):
            m = (a + b) * 0.5
            aplicar_mordisco(T, base, dict(k, cuello=m), 0.0, 0.0)
            if T.morro().y > k["morro"]:
                a = m
            else:
                b = m
        k["cuello"] = (a + b) * 0.5
        aplicar_mordisco(T, base, k, 0.0, 0.0)
        print("MORRO t=%.3f pedido %.2f: cuello %.1f° → morro (%.2f, %.2f, %.2f)" % ((k["t"], k["morro"], k["cuello"]) + tuple(T.morro())))


def hacer_mordisco(T):
    base = T.evaluar(T.originales["C01_Guardia"], 0)
    T.silenciar_ik(True)
    T.poner(base)
    apoyos = {n: (T.deforma(n).copy(), T.punta(n), DE_A(T.deforma(n) @ T.talon[n]), DE_A(T.deforma(n) @ T.dedos[n])) for n in PATAS}
    claves = [dict(k) for k in MORDISCO]
    resolver_morro(T, base, claves)

    def pose(k):
        t = k / FPS
        p = postura_mordisco(t, claves)
        a, b, amp, ciclos = SACUDIDA
        g = amp * math.sin(2 * math.pi * ciclos * (t - a) / (b - a)) if a < t < b else 0.0
        aplicar_mordisco(T, base, p, g, tabla(MORDISCO_BOCA, t))
        return T.apoyar(apoyos)
    return "C34_Mordisco", int(round(MORDISCO_DURA * FPS)) + 1, pose


def dist_ciclo(k, c, n):
    d = abs((k - c) % n)
    return min(d, n - d)


def centro_apoyo(ys, n):
    """Fotograma central del apoyo: media circular de los fotogramas con la punta pegada al suelo."""
    suelo = min(ys)
    s = c = 0.0
    for k in range(n):
        if ys[k] - suelo < 0.04:
            s += math.sin(2 * math.pi * k / n)
            c += math.cos(2 * math.pi * k / n)
    return (math.atan2(s, c) / (2 * math.pi) * n) % n, suelo


def fuente(T, nombre):
    a = T.originales[nombre]
    total = T.fotogramas(a)
    canales = [T.evaluar(a, k) for k in range(total)]
    T.silenciar_ik(True)
    puntas = []
    alc = {n: 0.0 for n in PATAS}
    for k in range(total):
        T.poner(canales[k])
        puntas.append({n: T.punta(n) for n in PATAS})
        alc = {n: max(alc[n], T.alcance(n)) for n in PATAS}
    bajo = {n: 9.0 for n in PATAS}
    for k in range(total):
        T.poner(canales[k])
        bajo = {n: min(bajo[n], T.suela(n)) for n in PATAS}
    print("ORIGEN %s: suela mínima %s" % (nombre, " · ".join("%s %.3f u" % (n, v) for n, v in bajo.items())))
    print("ORIGEN %s: alcance máx %s" % (nombre, " · ".join("%s %.1f %%" % (n, v * 100) for n, v in alc.items())))
    return canales, puntas, total


def hacer_galope(T):
    canales, puntas, total = fuente(T, "C10_Patrulla")
    n = total - 1                                              # el último fotograma repite el primero
    c_izq, suelo_izq = centro_apoyo([p["mano.L"].y for p in puntas], n)
    c_der, suelo_der = centro_apoyo([p["mano.R"].y for p in puntas], n)
    cae = c_izq + COJO_CAE
    print("GALOPE: apoyo izquierda f=%.1f, derecha f=%.1f (suelo %.3f / %.3f)" % (c_izq, c_der, suelo_izq, suelo_der))
    suelo = T.suelo["mano.R"]

    def bulto(k, c):
        return suave(max(0.0, 1.0 - dist_ciclo(k, c, n) / (COJO_ANCHO * n)))

    def trayecto(pata, x):
        a = int(math.floor(x)) % n
        u = x - math.floor(x)
        return puntas[a][pata].lerp(puntas[(a + 1) % n][pata], u)

    def pose(k):
        i = k % n
        T.poner(canales[k])
        wl, wr = bulto(i, cae), bulto(i, c_der)
        T.mover("Torso", A(COJO_PECHO_X * 0.5 * wl, -COJO_PECHO_Y * 0.5 * wl, 0))
        T.mover("Torso2", A(COJO_PECHO_X * 0.5 * wl, -COJO_PECHO_Y * 0.5 * wl, 0))
        T.girar("Torso2", EJE_LADEO, -COJO_BALANCEO * wl)
        cuello = COJO_CABEZA_CAE * wl - COJO_CABEZA_SUBE * wr
        T.cuello(cuello)
        T.cabeza(0.0, COJO_CABEZA_GIRA * wl, 0.0)
        hombro = DE_A(T.arm.pose.bones[PATAS["mano.R"][1][0]].matrix.translation)
        fase = 2.0 * math.pi * (i - c_der) / n
        punto = Vector((puntas[k]["mano.R"].x - COJO_ABRE, max(hombro.y + COJO_LLEVA[0], suelo + COJO_ALTO_MIN) + COJO_VAIVEN[1] * math.sin(fase),
                        hombro.z + COJO_LLEVA[1] + COJO_VAIVEN[0] * math.cos(fase)))
        destino = dict(puntas[k])
        # la buena: la misma trayectoria de C10, recorrida más despacio alrededor de su apoyo
        x = i - COJO_AGUANTA * n / (2.0 * math.pi) * math.sin(2.0 * math.pi * (i - c_izq) / n)
        destino["mano.L"] = T.al_alcance("mano.L", trayecto("mano.L", x), 0.995)   # 99,5 % = lo que ya estira C10; con el pecho ido no pasa de ahí
        destino["mano.R"] = T.elevar("mano.R", T.al_alcance("mano.R", punto), suelo + COJO_ALTO_MIN - COJO_VAIVEN[1])
        return destino
    return "C35_Galope_cojo", total, pose


def hacer_apunta(T):
    canales, puntas, total = fuente(T, "C19_Seguir_objetivo")

    def pose(k):
        u = k / (total - 1)
        T.poner(canales[k])
        T.mover("Body", A(APUNTA_CUERPO_X, 0, 0))
        T.mover("Torso", A(APUNTA_PECHO_X * 0.5, 0, 0))
        T.mover("Torso2", A(APUNTA_PECHO_X * 0.5, 0, 0))
        T.girar("Torso", EJE_LADEO, -APUNTA_LADEO)
        respingo = tabla(APUNTA_RESPINGO, u, True)
        T.cuello(APUNTA_CUELLO + respingo)
        T.cabeza(0.0, APUNTA_CABEZA_GIRA, -APUNTA_CABEZA_LADEO)
        alto = tabla(APUNTA_MANO, u, True)
        arriba = min(1.0, alto / 0.3)
        orig = puntas[k]["mano.R"]
        punto = Vector((orig.x - APUNTA_ABRE * arriba, T.suelo["mano.R"] + alto, orig.z + APUNTA_ADELANTA * arriba))
        destino = dict(puntas[k])
        destino["mano.R"] = T.elevar("mano.R", T.al_alcance("mano.R", punto), T.suelo["mano.R"] + alto) if alto > 0.02 else punto
        return destino
    return "C36_Apunta_cojo", total, pose


def construir_ik(T, nombre, total, pose):
    """Acción con la IK montada: el cuerpo en claves directas y las puntas en los huesos ctl_*."""
    puestas = []
    for k in range(total):
        T.poner_accion(None)
        destino = pose(k)
        T.orientar(destino)
        puestas.append(({n: (p.location.copy(), p.rotation_quaternion.copy(), p.scale.copy()) for n, p in ((n, T.arm.pose.bones[n]) for n in T.huesos)}, destino))
    a = T.nueva_accion(nombre + "_IK")
    for k, (canales, destino) in enumerate(puestas):
        for n in T.huesos:
            T.clave(n, k, *canales[n])
        for pata, punto in destino.items():
            T.poner_ctl(pata, punto)
            T.clave("ctl_" + pata, k, T.arm.pose.bones["ctl_" + pata].location.copy(), Quaternion())
    a.frame_range = (0, total - 1)
    return a, [p[1] for p in puestas]


def hornear_ik(T, a, total, destinos, nombre):
    T.silenciar_ik(False)
    mats = []
    suelas = {n: 9.0 for n in PATAS}
    peor = {n: [0.0, 0.0] for n in PATAS}                     # [error u, alcance]
    for k in range(total):
        T.poner_accion(None)
        T.reposo()
        T.poner_accion(a)
        bpy.context.scene.frame_set(k)
        bpy.context.view_layer.update()
        mats.append(T.matrices())
        for n in PATAS:
            suelas[n] = min(suelas[n], T.suela(n))
        for n in PATAS:
            if (T.punta(n) - destinos[k][n]).length > 0.02:
                print("FUERA %s %s f%d: %.3f u" % (nombre, n, k, (T.punta(n) - destinos[k][n]).length))
            peor[n][0] = max(peor[n][0], (T.punta(n) - destinos[k][n]).length)
            peor[n][1] = max(peor[n][1], T.alcance(n))
        H = DE_A(T.arm.pose.bones[PATAS["mano.R"][1][0]].matrix.translation)
        C = DE_A(T.arm.pose.bones[PATAS["mano.R"][1][1]].matrix.translation)
        print("BRAZO %s %2d hombro(%.2f %.2f %.2f) codo(%.2f %.2f %.2f) punta(%.2f %.2f %.2f)" % ((nombre, k) + tuple(H) + tuple(C) + tuple(T.punta("mano.R"))))
        print("F %s %2d morro(%.2f %.2f %.2f) manoR(%.2f %.2f)" % ((nombre, k) + tuple(T.morro()) + (T.punta("mano.R").y, T.punta("mano.R").z)))
    print("SUELA %s: punto más bajo %s" % (nombre, " · ".join("%s %.3f u" % (n, v) for n, v in suelas.items())))
    for n, (err, alc) in peor.items():
        print("IK %s %s: error máx %.4f u · alcance máx %.1f %%%s" % (nombre, n, err, alc * 100, "  ¡PASA DE 97 %!" if alc > 0.97 else ""))
    return mats


def accion_horneada(T, nombre, mats):
    a = T.nueva_accion(nombre)
    for k, m in enumerate(mats):
        canales = T.local_de(m)
        for n in T.huesos:
            T.clave(n, k, *canales[n])
    return a


def exportar(T, acciones, ruta):
    """GLB con la armadura, un ancla con piel (para que salga el esqueleto) y una animación por acción."""
    for o in list(bpy.context.scene.objects):
        if o != T.arm:
            bpy.data.objects.remove(o, do_unlink=True)
    me = bpy.data.meshes.new("ancla")
    me.from_pydata([(0, 0, 0), (0.01, 0, 0), (0, 0.01, 0)], [], [(0, 1, 2)])
    o = bpy.data.objects.new("ancla", me)
    bpy.context.scene.collection.objects.link(o)
    o.vertex_groups.new(name="Body").add([0, 1, 2], 1.0, "REPLACE")
    o.parent = T.arm
    o.modifiers.new("piel", "ARMATURE").object = T.arm
    T.silenciar_ik(True)
    T.poner_accion(None)
    T.reposo()
    ad = T.arm.animation_data
    for a in acciones:
        t = ad.nla_tracks.new()
        t.name = a.name
        s = t.strips.new(a.name, 0, a)
        if len(a.slots):
            s.action_slot = a.slots[0]
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_optimize_animation_size=False, export_anim_slide_to_zero=False,
                              export_frame_range=False, export_reset_pose_bones=True, export_rest_position_armature=True)
    print("EXPORTADO", ruta, len(acciones), "animaciones")


def main():
    global E, ORIGEN
    p = argparse.ArgumentParser()
    p.add_argument("--carpeta", required=True)
    p.add_argument("--modo", choices=["gestos", "ida_vuelta"], default="gestos")
    args = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
    carpeta = os.path.abspath(args.carpeta)
    meta = json.load(open(os.path.join(carpeta, "meta.json"), encoding="utf-8"))
    E = meta["escala"]
    ORIGEN = Vector(meta["origen"])
    T = Taller(os.path.join(carpeta, "canouro_base.glb"))

    if args.modo == "ida_vuelta":
        horneadas = []
        datos = {}
        for nombre in meta["clips"]:
            a = T.originales[nombre]
            datos[nombre] = []
            for k in range(T.fotogramas(a)):
                T.evaluar(a, k)
                datos[nombre].append(T.matrices())
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
        for nombre, mats in datos.items():
            horneadas.append(accion_horneada(T, nombre, mats))
        exportar(T, horneadas, os.path.join(carpeta, "canouro_ida_vuelta.glb"))
        return

    mx, my, mz = meta["morro"]
    T.morro_local = T.arm.data.bones["Head"].matrix_local.inverted() @ Vector((mx, -mz, my))
    # eje de la boca: el del rugido, con la boca más abierta
    rugido = T.originales["C12_Rugido"]
    q = T.evaluar(rugido, int(round(0.56 * (T.fotogramas(rugido) - 1))))["Jaw"][1]
    eje, ang = q.to_axis_angle()
    T.eje_boca = eje
    print("BOCA: el rugido abre %.1f°" % math.degrees(ang))
    T.medir_plantas()
    T.montar_ik()
    T.suelo = {n: DE_A(T.centro[n]).y for n in PATAS}

    horneados = {}
    primera = None
    for hacer in (hacer_mordisco, hacer_galope, hacer_apunta):
        nombre, total, pose = hacer(T)
        T.silenciar_ik(True)
        a, destinos = construir_ik(T, nombre, total, pose)
        horneados[nombre] = hornear_ik(T, a, total, destinos, nombre)
        T.silenciar_ik(True)
        primera = primera or (a, total)

    # el .blend se guarda con la IK puesta y el mordisco a la vista
    T.silenciar_ik(False)
    T.poner_accion(None)
    T.reposo()
    T.poner_accion(primera[0])
    bpy.context.scene.frame_start = 0
    bpy.context.scene.frame_end = primera[1] - 1
    bpy.context.scene.frame_set(0)
    for a in bpy.data.actions:
        a.use_fake_user = True
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(carpeta, "canouro_gestos.blend"), compress=True)

    T.poner_accion(None)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    finales = [accion_horneada(T, n, m) for n, m in horneados.items()]
    exportar(T, finales, os.path.join(carpeta, "canouro_horneado.glb"))


main()
