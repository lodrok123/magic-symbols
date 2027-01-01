"""27/12/2026 · Gatipedro: el «muñeco». De unos parámetros de postura saca la matriz de pose de cada hueso (todo con álgebra, sin
restricciones de Blender) y sus canales locales. La IK de las patas es analítica: la pata de abajo se coloca donde diga la planta
(así una planta apoyada no patina) y lo de arriba llega hasta ella.

Unidades del modelo. Ternas (arriba, delante, lado). Giros en grados: cabeceo + = morro abajo · guiñada + = hacia su izquierda ·
ladeo + = el lomo cae a su derecha.
"""
import math

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

from comun import *   # noqa: F401,F403

CIERRE = 9.0            # grados que hay que subir la mandíbula de reposo para cerrar la boca

PATAS = {   # nombre: (lado, huesos de arriba abajo; el último lleva la planta)
    "mano_L": (1.0, ["FrontUpperLeg.L", "FrontLowerLeg.L"]),
    "mano_R": (-1.0, ["FrontUpperLeg.R", "FrontLowerLeg.R"]),
    "pie_L": (1.0, ["BackLeg.L", "BackUpperLeg.L", "BackLowerLeg.L"]),
    "pie_R": (-1.0, ["BackLeg.R", "BackUpperLeg.R", "BackLowerLeg.R"]),
}
OREJAS = {"L": 1.0, "R": -1.0}
COLA = ["Tail%d" % i for i in range(1, 9)]

P_CADERA = Vector((0, 1.45, 1.90))
P_PECHO = Vector((0, -0.90, 1.90))
P_CUELLO = Vector((0.20, -1.55, 2.15))

# Postura neutra = la de reposo de la malla, con la boca cerrada.
NEUTRA = {
    "cad": (0.0, 0.0, 0.0), "cad_r": (0.0, 0.0, 0.0),
    "pec": (0.0, 0.0, 0.0), "pec_r": (0.0, 0.0, 0.0),
    "lomo": 0.0,
    "cab": (0.0, 0.0, 0.0), "cab_r": (0.0, 0.0, 0.0),
    "boca": 0.0,
    "orejas": (0.0, 0.0, 0.0, 0.0),          # atrás izq, abre izq, atrás der, abre der
    "cola": (0.0, 0.0, 0.0, 0.0),            # base, rizo por tramo, giro base, giro por tramo
    "ojos": 0.0, "susto": 0.0,
    "barriga": 1.0, "erizo": 0.0, "salto": 0.0,
    "mano_L": (0.0, 0.0, 0.0, 0.0, 0.0),     # arriba, delante, abre, cabeceo de la planta, ladeo
    "mano_R": (0.0, 0.0, 0.0, 0.0, 0.0),
    "pie_L": (0.0, 0.0, 0.0, 0.0, 0.0),
    "pie_R": (0.0, 0.0, 0.0, 0.0, 0.0),
    "enrosca": 0.0,                          # 0…1: la cola rodea las patas (sentado)
    "lenguita": 0.0,
    "giro": 0.0,                             # guiñada de todo el gato
    "guino": 0.0,                            # cierra solo el ojo izquierdo
    "libre": 0.0,                            # 1 = sin tope de cabeza (reverencias y barbilla al cielo)
    "alta": 0.0,                             # 0…1: la cola tiesa hacia arriba
    "caida": 0.0,                            # 0…1: la cola caída del todo
    "entre": 0.0,                            # 0…1: la cola entre las patas
    "punta": 0.0,                            # 0…1: la punta de la cola tumbada se levanta
    "cola_alza": 0.0, "cab_suelo": 0.0,      # correcciones automáticas para no atravesar el suelo
}


def Rx(g):
    return Matrix.Rotation(math.radians(g), 4, "X")


def Ry(g):
    return Matrix.Rotation(math.radians(g), 4, "Y")


def Rz(g):
    return Matrix.Rotation(math.radians(g), 4, "Z")


def rot(cab, gui, lad):
    return Rz(gui) @ Rx(cab) @ Ry(-lad)


def rigido(p0, r, q):
    """Deformación que gira `r` alrededor de p0 y lleva p0 a q."""
    return Matrix.Translation(q) @ r @ Matrix.Translation(-p0)


def mezcla(a, b, t, p0):
    qa, qb = a.to_quaternion(), b.to_quaternion()
    r = qa.slerp(qb, t).to_matrix().to_4x4()
    return rigido(p0, r, (a @ p0).lerp(b @ p0, t))


class Rig:
    def __init__(self, arm, malla):
        self.arm, self.malla = arm, malla
        self.huesos = []

        def baja(b):
            self.huesos.append(b.name)
            for h in b.children:
                baja(h)
        for b in arm.data.bones:
            if b.parent is None:
                baja(b)
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.padre = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
        self.rel = {n: (self.rest[p].inverted() @ self.rest[n] if p else self.rest[n]) for n, p in self.padre.items()}
        self.cab = {n: self.rest[n].translation.copy() for n in self.rest}
        self.inv = {n: m.inverted() for n, m in self.rest.items()}
        t = [(math.cos(a) * math.cos(b), math.cos(a) * math.sin(b), math.sin(a))
             for a in [-math.pi / 2 + math.pi * i / 8 for i in range(9)] for b in [math.pi * j / 6 for j in range(12)]]
        self.huevo = [Vector((0.43 * x, -0.10 + 0.76 * y, 1.47 + 0.33 * z)) for x, y, z in t]
        self.medir_plantas()
        self.preparar_piel()

    def preparar_piel(self):
        """Pesos y posiciones de la piel en tablas, para saber en cada fotograma qué parte se mete bajo el suelo."""
        nombres = [g.name for g in self.malla.vertex_groups]
        indice = {n: i for i, n in enumerate(self.huesos)}
        self.indice = indice
        me = self.malla.data
        N = len(me.vertices)
        self.p_co = np.ones((N, 4))
        self.p_id = np.zeros((N, 6), dtype=np.int64)
        self.p_w = np.zeros((N, 6))
        self.p_parte = np.zeros(N, dtype=np.int64)
        ultimos = {cad[-1]: k + 1 for k, (_, cad) in enumerate(PATAS.values())}
        for i, v in enumerate(me.vertices):
            self.p_co[i, :3] = v.co
            gs = sorted(((g.weight, nombres[g.group]) for g in v.groups if nombres[g.group] in indice and g.weight > 0), reverse=True)[:6]
            if not gs:
                continue
            total = sum(w for w, _ in gs)
            for k, (w, n) in enumerate(gs):
                self.p_id[i, k], self.p_w[i, k] = indice[n], w / total
            d = gs[0][1]
            if any(n.startswith("Lengua") or n == "Vientre" for _, n in gs):
                parte = 0
            elif d in ultimos:
                parte = ultimos[d]
            elif d.startswith("Tail"):
                parte = 5
            elif d.startswith(("Head", "Neck", "Ear", "Jaw", "Parpado", "OjoSusto")):
                parte = 6
            elif d.startswith(("Front", "Torso3", "Torso2")):
                parte = 7
            else:
                parte = 8
            self.p_parte[i] = parte

    def minimos(self, M):
        Dz = np.zeros((len(self.huesos), 4))
        for n, i in self.indice.items():
            Dz[i] = (M[n] @ self.inv[n])[2]
        z = (np.einsum("nkj,nj->nk", Dz[self.p_id], self.p_co) * self.p_w).sum(axis=1)
        return {k: float(z[self.p_parte == k].min()) for k in range(1, 9) if (self.p_parte == k).any()}

    def medir_plantas(self):
        """La planta VISIBLE de cada pata, sacada de la piel."""
        me = self.malla.data
        self.planta, self.suela_v = {}, {}
        for nombre, (lado, cadena) in PATAS.items():
            g = self.malla.vertex_groups[cadena[-1]].index
            vs = [v.co.copy() for v in me.vertices if v.co.z < 0.14 and any(x.group == g and x.weight > 0.5 for x in v.groups)]
            suelo = min(c.z for c in vs)
            base = [c for c in vs if c.z < suelo + 0.05]
            x = sum(c.x for c in base) / len(base)
            ys = sorted(c.y for c in base)
            y = (ys[len(ys) // 20] + ys[len(ys) * 19 // 20]) / 2
            self.planta[nombre] = Vector((x, y, suelo))
            self.suela_v[nombre] = vs
            print("PLANTA %s (%.2f, %.2f, %.3f) %d v" % (nombre, x, y, suelo, len(vs)))

    def punto_planta(self, nombre, v, salto=0.0):
        """Centro de la planta en (cat) para el parámetro de pata v."""
        lado = PATAS[nombre][0]
        return self.planta[nombre] + B(v[0] + salto, v[1], v[2] * lado)

    def seguir(self, M, n):
        return M[self.padre[n]] @ self.rel[n]

    @staticmethod
    def apuntar(Rpar, rest, desde, hasta, cabeza):
        """Matriz de un hueso puesto en `cabeza` que apunta su tramo de reposo (desde→hasta) a donde se pide."""
        def f(objetivo):
            v0 = Rpar @ (hasta - desde)
            q = v0.rotation_difference(objetivo - cabeza)
            r = q.to_matrix() @ Rpar @ rest.to_3x3()
            m = r.to_4x4()
            m.translation = cabeza
            return m
        return f

    def cuerpo(self, p):
        """Deformaciones de cadera (H), pecho (C) y cabeza (D)."""
        s = B(p["salto"], 0)
        H = rigido(P_CADERA, rot(*p["cad_r"]), P_CADERA + B(*p["cad"]) + s)
        C = rigido(P_PECHO, rot(*p["pec_r"]), P_PECHO + B(*p["pec"]) + s)
        # Tope blando: con la cabeza muy baja la cara desaparece tras el cuerno y con la barbilla muy alta el pelo se descuelga.
        def tope(x, lim, resto):
            return x if (x - lim) * (1 if lim > 0 else -1) <= 0 else lim + (x - lim) * resto
        arriba, lado_, izq = p["cab"]
        cab, gui, lad = p["cab_r"]
        li = max(0.0, min(1.0, p["libre"]))
        arriba += (tope(tope(arriba, -0.08, 0.2), 0.20, 0.5) - arriba) * (1 - li)
        cab += (tope(tope(cab, 12.0, 0.3), -14.0, 0.7) - cab) * (1 - li)
        q = C @ P_CUELLO + B(arriba + p["cab_suelo"], lado_, izq)
        D = rigido(P_CUELLO, rot(cab, gui, lad), q)
        return H, C, D

    def gemelos(self, M, base, escala, empuje):
        """La misma deformación (escala en ejes del hueso de reposo) sobre Torso, Torso2 y Back."""
        S = self.rest[base] @ escala @ self.rest[base].inverted()
        for sufijo, padre in (("", "Torso"), ("2", "Torso2"), ("3", "Back")):
            n = base + sufijo
            M[n] = empuje @ (M[padre] @ self.rest[padre].inverted()) @ S @ self.rest[n]

    def orientar_cola(self, M, ctl, cuanto, maximo=35.0):
        """Lleva la cola a lo largo del recorrido `ctl` SOLO girando sus huesos (ni escala ni estira), con no más de `maximo` grados
        entre un hueso y el siguiente."""
        acum = [0.0]
        for a, b_ in zip(ctl, ctl[1:]):
            acum.append(acum[-1] + (b_ - a).length)

        def en(d):
            for j in range(len(ctl) - 1):
                if d <= acum[j + 1]:
                    return ctl[j].lerp(ctl[j + 1], (d - acum[j]) / (acum[j + 1] - acum[j]))
            return ctl[-1] + (ctl[-1] - ctl[-2]).normalized() * (d - acum[-1])
        largos = [(self.cab[COLA[i + 1]] - self.cab[COLA[i]]).length for i in range(7)]
        pos, s, antes, dirs = M["Tail1"].translation.copy(), 0.0, None, []
        for largo in largos:
            s += largo
            d = (en(s) - pos).normalized()
            if antes is not None and d.angle(antes) > math.radians(maximo):
                d = Quaternion().slerp(antes.rotation_difference(d), math.radians(maximo) / d.angle(antes)) @ antes
            dirs.append(d)
            antes = d
            pos = pos + d * largo
        dirs.append(dirs[-1])
        viejas = {n: M[n].copy() for n in COLA}
        for i, n in enumerate(COLA):
            if i:
                local = (viejas[COLA[i - 1]] @ self.rel[n]).inverted() @ viejas[n]
                base = M[COLA[i - 1]] @ self.rel[n] @ local
            else:
                base = viejas[n]
            a, c = (i, i + 1) if i < 7 else (6, 7)
            ahora = (base @ self.inv[n]).to_3x3() @ (self.cab[COLA[c]] - self.cab[COLA[a]])
            q = Quaternion().slerp(ahora.rotation_difference(dirs[i]), max(0.0, min(1.0, cuanto)))
            h = base.translation.copy()
            M[n] = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ base

    def tumbar_cola(self, M, ctl, cuanto, punta):
        """Cola tumbada a lo largo de `ctl`, sin torsión: cada hueso lleva el lado de la cola siempre horizontal. `punta` (0…1)
        levanta los últimos huesos. No escala ni estira ni mueve su nacimiento."""
        acum = [0.0]
        for a, b_ in zip(ctl, ctl[1:]):
            acum.append(acum[-1] + (b_ - a).length)

        def en(d):
            for j in range(len(ctl) - 1):
                if d <= acum[j + 1]:
                    return ctl[j].lerp(ctl[j + 1], (d - acum[j]) / (acum[j + 1] - acum[j]))
            return ctl[-1] + (ctl[-1] - ctl[-2]).normalized() * (d - acum[-1])

        def marco(d):
            d = d.normalized()
            dorsal = Vector((0, 0, 1)) - d * d.z
            dorsal.normalize()
            return Matrix((d, d.cross(dorsal), dorsal)).transposed()
        cuanto = max(0.0, min(1.0, cuanto))
        viejas = {n: M[n].copy() for n in COLA}
        pos, s, antes = M["Tail1"].translation.copy(), 0.0, None
        for i, n in enumerate(COLA):
            a, c = (i, i + 1) if i < 7 else (6, 7)
            reposo = self.cab[COLA[c]] - self.cab[COLA[a]]
            largo = reposo.length
            s += largo
            d = (en(s) - pos).normalized()
            if antes is not None and d.angle(antes) > math.radians(35.0):
                d = Quaternion().slerp(antes.rotation_difference(d), math.radians(35.0) / d.angle(antes)) @ antes
            antes = d
            sube = math.radians(11.0 * max(0, i - 3)) * punta
            visto = d * math.cos(sube) + Vector((0, 0, math.sin(sube)))
            meta = (marco(visto) @ marco(reposo).transposed() @ self.rest[n].to_3x3()).to_quaternion()
            if i:
                local = (viejas[COLA[i - 1]] @ self.rel[n]).inverted() @ viejas[n]
                base = M[COLA[i - 1]] @ self.rel[n] @ local
            else:
                base = viejas[n]
            q = base.to_quaternion().slerp(meta, cuanto)
            M[n] = Matrix.LocRotScale(base.translation, q, base.to_scale())
            pos = pos + d * largo

    def formas_de_cola(self, M, p):
        ini = M["Tail1"].translation.copy()
        if p["enrosca"] > 0.001:          # tumbada en el suelo, pegada al anca del lado de la cámara, con la punta hacia delante
            sube = B(0.06 * p["cola_alza"], 0, 0)
            ctl = [ini] + [B(*q) + sube for q in ((0.80, -1.55, 0.55), (0.60, -1.30, 0.92), (0.52, -0.85, 1.05),
                                                  (0.52, -0.30, 1.05), (0.52, 0.40, 1.00))]
            self.tumbar_cola(M, ctl, p["enrosca"], p["punta"])

        if p["alta"] > 0.001:
            self.orientar_cola(M, [ini] + [ini + B(*q) for q in ((0.6, -0.4, 0.55), (1.6, -0.5, 1.15), (2.8, -0.45, 1.55), (4.8, -0.4, 1.7))], p["alta"])
        if p["caida"] > 0.001:
            self.orientar_cola(M, [ini] + [ini + B(*q) for q in ((-0.10, -0.55, 0.15), (-0.65, -0.90, 0.30), (-1.30, -1.00, 0.40),
                                                                  (-1.70, -1.35, 0.60), (-1.75, -2.2, 0.9))], p["caida"])
        if p["entre"] > 0.001:
            self.orientar_cola(M, [ini] + [ini + B(*q) for q in ((-0.55, -0.20, 0.1), (-0.95, 0.40, 0.2), (-0.85, 1.20, 0.3),
                                                                  (-0.35, 1.90, 0.4), (0.3, 2.30, 0.4))], p["entre"])

    def resolver(self, p, p_orejas, p_cola, lengua):
        """Resuelve la postura y la corrige hasta que ninguna pata pase del 110 % y nada (salvo la lengua) baje del suelo."""
        q = dict(p)
        for _ in range(14):
            M, extra = self._resolver(q, p_orejas, p_cola, lengua)
            cambio = False
            desgiro = Matrix.Rotation(math.radians(-q["giro"]), 3, "Z")
            for nombre, (lado, cadena) in PATAS.items():
                if self.alcance.get(nombre, 0) <= 1.095:
                    continue
                largo = sum((self.cab[b_] - self.cab[a]).length for a, b_ in zip(cadena, cadena[1:]))
                d = desgiro @ (M[cadena[-1]].translation - M[cadena[0]].translation)
                d = d.normalized() * (d.length - 1.085 * largo)
                clave = "pec" if nombre.startswith("mano") else "cad"
                q[clave] = (q[clave][0] + d.z, q[clave][1] - d.y, q[clave][2] + d.x)
                cambio = True
            bajo = {k: -0.03 - z for k, z in self.minimos(M).items() if z < -0.035}
            for k, falta in bajo.items():
                cambio = True
                if k <= 4:
                    n = list(PATAS)[k - 1]
                    q[n] = (q[n][0] + falta + 0.004,) + tuple(q[n][1:])
                elif k == 5:
                    q["cola_alza"] += 14.0 * min(0.5, falta) + 1.0
                elif k == 6:
                    q["cab_suelo"] += falta + 0.01
                else:
                    clave = "pec" if k == 7 else "cad"
                    q[clave] = (q[clave][0] + falta * 0.9 + 0.005,) + tuple(q[clave][1:])
            if not cambio:
                break
        return M, extra

    def _resolver(self, p, p_orejas, p_cola, lengua):
        """p: parámetros del cuerpo; p_orejas y p_cola(i): los mismos, leídos con retardo; lengua(Djaw, Dcab) → (8 puntos, escalas,
        aplanado de la punta). Devuelve (matrices de pose, escalas locales extra)."""
        rest = self.rest
        M, extra = {}, {}
        H, C, D = self.cuerpo(p)
        M["Body"] = rest["Body"].copy()
        M["Back"] = H @ rest["Back"]
        lomo = Matrix.Translation(B(p["lomo"], 0))
        M["Torso"] = lomo @ mezcla(H, C, 0.35, Vector((0, 0.2, 1.9))) @ rest["Torso"]
        M["Torso2"] = Matrix.Translation(B(p["lomo"] * 0.65, 0)) @ mezcla(H, C, 0.78, Vector((0, -0.5, 1.9))) @ rest["Torso2"]
        M["Torso3"] = mezcla(C, D, 0.25, Vector((0, -1.2, 2.0))) @ rest["Torso3"]
        for n in ("Neck1", "Neck2", "Neck3", "Head"):
            M[n] = D @ rest[n]
        for lado, sg in OREJAS.items():
            o = p_orejas["orejas"]
            atras, abre = (o[0], o[1]) if lado == "L" else (o[2], o[3])
            n = "Ear1." + lado
            h = self.cab[n]
            M[n] = D @ Matrix.Translation(h) @ Rx(-atras) @ Ry(sg * abre) @ Matrix.Translation(-h) @ rest[n]
        # mandíbula
        j = M["Head"] @ self.rel["Jaw"]
        h = j.translation.copy()
        eje = D.to_3x3() @ Vector((1, 0, 0))
        boca = Matrix.Rotation(math.radians(p["boca"] - CIERRE), 4, eje)
        M["Jaw"] = Matrix.Translation(h) @ boca @ Matrix.Translation(-h) @ j
        Dj = M["Jaw"] @ rest["Jaw"].inverted()
        # lengua
        puntos, escalas, plano = lengua(Dj, D)
        izq = (D.to_3x3() @ Vector((1, 0, 0))).normalized()
        for i, n in enumerate(LENGUAS):
            a, b = puntos[max(0, i - 1)], puntos[min(7, i + 1)]
            t = (b - a)
            if t.length < 1e-5:
                t = D.to_3x3() @ Vector((0, -1, 0))
            t.normalize()
            if i == 7 and plano > 0:
                f = D.to_3x3() @ Vector((0, -1, 0))
                f.z = 0
                f.normalize()
                t = t.slerp(f, min(1.0, plano)) if t.angle(f) < math.radians(179) else f
            arriba = t.cross(izq)
            if arriba.length < 1e-4:
                arriba = Vector((0, 0, 1))
            arriba.normalize()
            x = t.cross(arriba).normalized()
            m = Matrix((x, t, arriba)).transposed().to_4x4()
            m.translation = puntos[i]
            M[n] = m @ Matrix.Scale(escalas[i], 4)
        # cola
        giro_h = H.to_quaternion().to_matrix()
        for i, n in enumerate(COLA):
            c = p_cola(i)["cola"]
            base = M["Back"] @ self.rel[n] if i == 0 else M[COLA[i - 1]] @ self.rel[n]
            h = base.translation.copy()
            cab, gui = (c[0] + p["cola_alza"], c[2]) if i == 0 else (c[1], c[3])
            r = Matrix.Rotation(math.radians(gui), 4, giro_h @ Vector((0, 0, 1))) @ Matrix.Rotation(math.radians(cab), 4, giro_h @ Vector((1, 0, 0)))
            M[n] = Matrix.Translation(h) @ r @ Matrix.Translation(-h) @ base
        self.formas_de_cola(M, p)
        e = p["erizo"]
        if e > 0.001:
            extra["Tail1"] = Vector((1 + 0.8 * e, 1, 1 + 0.8 * e))
        # resto de huesos que siguen al padre
        hechas_patas = {h for _, cad in PATAS.values() for h in cad}
        self.alcance = {}
        for n in self.huesos:
            if n in M or n in hechas_patas:
                continue
            if self.padre[n] is None:
                M[n] = rest[n].copy()
            elif self.padre[n] in M:
                M[n] = self.seguir(M, n)
        # patas
        for nombre, (lado, cadena) in PATAS.items():
            v = p[nombre]
            planta = self.planta[nombre]
            P = self.punto_planta(nombre, v, p["salto"])
            yaw = v[5] if len(v) > 5 else 0.0
            Rp = rot(v[3], yaw, v[4] * lado)
            aire = suave(max(0.0, min(1.0, (v[0] + p["salto"]) / 0.45)))            # 0 = apoyada (planta plana), 1 = en el aire (IK entera)
            baja, arriba = cadena[-1], cadena[0]
            raiz = M[self.padre[arriba]] @ self.rel[arriba]
            Hh = raiz.translation.copy()
            Rpar = (M[self.padre[arriba]] @ rest[self.padre[arriba]].inverted()).to_3x3()
            h0, c0 = self.cab[arriba], self.cab[baja]
            if len(cadena) == 2 and aire > 0.001:
                a, b = (c0 - h0).length, (planta - c0).length
                d = P - Hh
                u = d.normalized()
                dd = max(abs(a - b) + 1e-3, min(d.length, (a + b) * 0.995))
                x = (a * a - b * b + dd * dd) / (2 * dd)
                u0 = (planta - h0).normalized()
                n0 = (c0 - h0) - u0 * (c0 - h0).dot(u0)
                nn = (Rpar @ u0).rotation_difference(u) @ (Rpar @ n0)
                nn.normalize()
                codo = Hh + u * x + nn * math.sqrt(max(a * a - x * x, 0))
                Tt = Hh + u * dd
                q = (Rpar @ (planta - c0)).rotation_difference(Tt - codo)
                Rik = Rx(v[3] * 0.55).to_quaternion() @ q @ Rpar.to_quaternion()
                qf = Rp.to_quaternion()
                qf = qf.slerp(Rik, aire)
                K_plano = P + Rp.to_3x3() @ (c0 - planta)
                K = K_plano.lerp(codo, aire)
                Rm = qf.to_matrix().to_4x4()
                Dl = rigido(c0, Rm, K)
            else:
                Dl = rigido(planta, Rp, P)
                if len(cadena) == 3 and aire > 0.001:
                    largo_max = (self.cab[cadena[1]] - h0).length + (c0 - self.cab[cadena[1]]).length
                    Kp = Dl @ c0
                    sobra = (Kp - Hh).length - largo_max * 0.99
                    if sobra > 0:
                        Dl = Matrix.Translation((Hh - Kp).normalized() * sobra * aire) @ Dl
            M[baja] = Dl @ rest[baja]
            K = M[baja].translation.copy()
            if len(cadena) == 2:
                M[arriba] = self.apuntar(Rpar, rest[arriba], self.cab[arriba], self.cab[baja], Hh)(K)
                largo = (self.cab[baja] - self.cab[arriba]).length
                self.alcance[nombre] = (K - Hh).length / largo
            else:
                medio = cadena[1]
                k0 = self.cab[medio]
                a, b = (k0 - h0).length, (c0 - k0).length
                d = K - Hh
                largo = d.length
                u = d / largo
                dd = max(abs(a - b) + 1e-4, min(largo, a + b - 1e-4))
                x = (a * a - b * b + dd * dd) / (2 * dd)
                u0 = (c0 - h0).normalized()
                n0 = (k0 - h0) - u0 * (k0 - h0).dot(u0)
                nn = (Rpar @ u0).rotation_difference(u) @ (Rpar @ n0)
                nn.normalize()
                est = largo / dd
                rod = Hh + (u * x + nn * math.sqrt(max(a * a - x * x, 0))) * est
                M[arriba] = self.apuntar(Rpar, rest[arriba], h0, k0, Hh)(rod)
                M[medio] = self.apuntar(Rpar, rest[medio], k0, c0, rod)(K)
                self.alcance[nombre] = largo / (a + b)
        # piezas de la cara y del vientre
        def esc(x, y, z):
            return Matrix.Diagonal((x, y, z, 1.0))
        for l in ("L", "R"):
            k = max(p["ojos"], p["guino"]) if l == "L" else p["ojos"]
            n = "Parpado." + l
            M[n] = self.seguir(M, n) @ (esc(NADA, NADA, NADA) if k < 0.06 else esc(1, min(1.0, k), 1))
            n = "OjoSusto." + l
            k = p["susto"]
            M[n] = self.seguir(M, n) @ (esc(NADA, NADA, NADA) if k < 0.06 else esc(k, k, k))
        lt = max(NADA, p["lenguita"])
        M["Lenguita"] = self.seguir(M, "Lenguita") @ esc(lt, lt, lt)
        b = p["barriga"]
        empuje = Matrix.Translation((C.to_3x3() @ B(-0.12, 0.45)) * (b - 1))
        self.gemelos(M, "Barriga", esc(1 + (b - 1) * 1.30, 1 + (b - 1) * 1.45, 1 + (b - 1) * 0.55), empuje)
        k = max(NADA, min(1.0, (b - 1.15) / 0.20))
        M["Vientre"] = Matrix.Translation(B(-0.55 * max(0.0, b - 1), 0)) @ M["Barriga"] @ self.rel["Vientre"] @ esc(k * (1 + 0.6 * max(0.0, b - 1)), k * (1 + 0.5 * max(0.0, b - 1)), k)
        Dv = M["Vientre"] @ self.inv["Vientre"]
        fondo = min((Dv @ v).z for v in self.huevo)
        if fondo < 0.07:
            M["Vientre"] = Matrix.Translation((0, 0, 0.07 - fondo)) @ M["Vientre"]
        self.gemelos(M, "Erizo", esc(1 + 0.14 * e, 1 + 0.36 * e, 1), Matrix.Identity(4))
        if abs(p["giro"]) > 1e-6:
            G = Rz(p["giro"])
            M = {n: G @ m for n, m in M.items()}
        return M, extra

    def canales(self, M, extra=None):
        r = {}
        for n in self.huesos:
            p = self.padre[n]
            base = self.rel[n].inverted() @ (M[p].inverted() @ M[n] if p else M[n])
            l, q, s = base.decompose()
            if extra and n in extra:
                s = Vector((s.x * extra[n].x, s.y * extra[n].y, s.z * extra[n].z))
            r[n] = (l, q, s)
        return r

    def poner(self, canales):
        for n, (l, q, s) in canales.items():
            pb = self.arm.pose.bones[n]
            pb.location, pb.rotation_quaternion, pb.scale = l, q, s
        bpy.context.view_layer.update()

    def nueva_accion(self, nombre, fotogramas):
        """`fotogramas`: lista de canales; el primero va en el fotograma 0 de Blender (= fotograma 1 de la ficha)."""
        a = bpy.data.actions.new(nombre)
        a.use_fake_user = True
        poner_accion(self.arm, a)
        previas = {}
        for k, canales in enumerate(fotogramas):
            for n, (l, q, s) in canales.items():
                pb = self.arm.pose.bones[n]
                q = q.copy()
                if n in previas:
                    q.make_compatible(previas[n])
                previas[n] = q
                pb.location, pb.rotation_quaternion, pb.scale = l, q, s
                pb.keyframe_insert("location", frame=k, group=n)
                pb.keyframe_insert("rotation_quaternion", frame=k, group=n)
                pb.keyframe_insert("scale", frame=k, group=n)
        poner_accion(self.arm, None)
        reposo(self.arm)
        return a
