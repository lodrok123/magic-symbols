#!/usr/bin/env python3
"""MEDIDAS DE PROPORCIÓN POR RAZA (sumicios y mouros) leídas de los GLB de arte/modelos.

Sin Godot ni Blender: lee el GLB (JSON + binario), pone el esqueleto en su reposo, aplica la piel y mide.
Las correcciones que el juego hace al cargar (Pj3D.PROPORCIONES) se aplican igual que ProporcionChibi.

Mismo criterio de cabeza que herramientas/medidas_cabezas.gd: los vértices con peso >= 0,5 en el hueso Head
(pelo, orejas y gorro incluidos si el modelo los trae). Como el gorro falsea la medida, se da también la
cabeza «de hueso» (articulación Head -> HeadTop_End) y la coronilla SIN gorro cuando está anotada en ROSTER.

Uso:
    python tools/medir_proporciones_razas.py            # tabla por pantalla
    python tools/medir_proporciones_razas.py --json f   # además, todas las medidas a un JSON
"""
import argparse
import json
import os
import struct
import sys

import numpy as np

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MODELOS = os.path.join(RAIZ, "arte", "modelos")

# id del GLB -> raza, grupo con el que se compara, si es la figura base de su grupo y nota.
# «corona» = fracción del alto total (0 suelo, 1 tope de la malla) donde acaba el cráneo cuando el modelo lleva gorro,
# capucha o pelo que sube por encima: se lee a ojo en la lámina de frente (docs/capturas/proporciones_razas_2027-01-01).
ROSTER = [
    # ---- SUMICIOS (familia goblin de Monte Sumicio: presentacion/sumiciu_3d.gd) ----
    {"id": "goblin_base", "raza": "sumicio", "grupo": "varon", "papel": "gorro verde / caco (esqueleto donante de la familia)", "barbilla": 0.627, "corona": 0.870, "tapa": "gorro"},
    {"id": "goblin_warrior_chibi", "raza": "sumicio", "grupo": "varon", "papel": "vecino adulto y goblin guerrero", "barbilla": 0.610, "corona": 0.980},
    {"id": "goblin_archer_chibi", "raza": "sumicio", "grupo": "varon", "papel": "aprendiz y goblin arquero", "barbilla": 0.612, "corona": 0.960, "tapa": "capucha"},
    {"id": "goblin_asesino", "raza": "sumicio", "grupo": "varon", "papel": "goblin asesino", "barbilla": 0.560, "corona": 0.895, "tapa": "gorro y embozo"},
    {"id": "goblin_chaman_rig", "raza": "sumicio", "grupo": "anciano", "papel": "chamán goblin", "barbilla": 0.625, "corona": 0.860, "tapa": "gorro"},
    {"id": "benvito", "raza": "sumicio", "grupo": "varon", "papel": "Benvito Brisaboa, guardabosques", "barbilla": 0.605, "corona": 0.915, "tapa": "capucha de paja"},
    {"id": "wanderer_sumicio", "raza": "sumicio", "grupo": "mujer", "papel": "recolectora", "barbilla": 0.615, "corona": 0.905, "tapa": "gorro"},
    {"id": "grubwick_sumicio", "raza": "sumicio", "grupo": "varon", "base": True, "papel": "tejedor", "barbilla": 0.695, "corona": 1.000},
    {"id": "mosscap_sumicio", "raza": "sumicio", "grupo": "aprendiz", "base": True, "papel": "aprendiz Mosscap (figura de aprendiz)", "barbilla": 0.635, "corona": 0.915, "tapa": "gorro"},
    {"id": "grumbletwig_sumicio", "raza": "sumicio", "grupo": "aprendiz", "papel": "aprendiz Grumbletwig", "barbilla": 0.625, "corona": 0.910, "tapa": "gorro"},
    {"id": "anciano_sumicio", "raza": "sumicio", "grupo": "anciano", "papel": "anciano", "barbilla": 0.715, "corona": 0.985},
    {"id": "tendera_sumicio", "raza": "sumicio", "grupo": "mujer", "papel": "tendera anterior (Bramblebraid)", "barbilla": 0.665, "corona": 1.000},
    {"id": "dona_comba", "raza": "sumicio", "grupo": "mujer", "papel": "Doña Comba, tendera", "barbilla": 0.690, "corona": 1.000},
    {"id": "mira_sumicio", "raza": "sumicio", "grupo": "mujer", "papel": "escriba", "barbilla": 0.630, "corona": 0.910, "tapa": "gorro"},
    {"id": "iria_sumicio", "raza": "sumicio", "grupo": "mujer", "base": True, "papel": "panadera", "barbilla": 0.690, "corona": 1.000},
    {"id": "forest_witch_sumicio", "raza": "sumicio", "grupo": "aprendiz", "papel": "aprendiz Forest Witch", "barbilla": 0.630, "corona": 0.910, "tapa": "gorro"},
    {"id": "marimanta", "raza": "sumicio", "grupo": "anciana", "papel": "Maestre Marimanta (anciana)", "barbilla": 0.688, "corona": 0.950, "tapa": "gorro"},
    # ---- MOUROS (los «elfos» del juego: arte/meshy/PROMPTS_MOUROS_SANTA_COMPANA.md) ----
    {"id": "elfo_base", "raza": "mouro", "grupo": "varon", "papel": "elfo base (esqueleto donante de la familia)", "barbilla": 0.725, "corona": 1.000},
    {"id": "alchemist_elf", "raza": "mouro", "grupo": "varon", "papel": "alquimista", "barbilla": 0.695, "corona": 0.975},
    {"id": "fantasma_elfo_rig", "raza": "mouro", "grupo": "varon", "papel": "mouro espectral (da mámoa)", "barbilla": 0.717, "corona": 1.000},
    {"id": "pedro_chosco", "raza": "mouro", "grupo": "anciano", "papel": "Pedro Chosco (anciano)", "barbilla": 0.715, "corona": 1.000, "tapa": "barba"},
    {"id": "jugadora_base", "raza": "mouro", "grupo": "mujer", "papel": "Mid, jugadora chibi (hasta el 3/12)", "barbilla": 0.725, "corona": 1.000},
    {"id": "chibi_elf", "raza": "mouro", "grupo": "mujer", "papel": "elfa antigua", "barbilla": 0.695, "corona": 1.000},
    {"id": "woodland_wanderer_suave", "raza": "mouro", "grupo": "mujer", "papel": "elfa jugadora anterior", "barbilla": 0.665, "corona": 0.945, "tapa": "capucha", "orejas_tapadas": True},
    {"id": "moura_viajera", "raza": "mouro", "grupo": "mujer", "papel": "la Moura viajera", "barbilla": 0.735, "corona": 1.000},
    {"id": "jugadora_intermedia", "raza": "mouro", "grupo": "mujer", "base": True, "papel": "Mid, jugadora actual (desde el 3/12): canon de los mouros", "barbilla": 0.775, "corona": 1.000},
]

# Pj3D.PROPORCIONES (jugador/pj_3d.gd): [cabeza, piernas, torso, hombros, pecho, cadera]
PROPORCIONES = {"jugadora_base": [0.80, 1.0, 1.0]}

COMP = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, ruta):
        with open(ruta, "rb") as f:
            magia, _ver, _largo = struct.unpack("<4sII", f.read(12))
            if magia != b"glTF":
                raise ValueError("no es un GLB: " + ruta)
            n, _tipo = struct.unpack("<II", f.read(8))
            self.js = json.loads(f.read(n))
            n, _tipo = struct.unpack("<II", f.read(8))
            self.bin = f.read(n)
        usados = set(self.js.get("extensionsRequired", []))
        if usados & {"KHR_draco_mesh_compression", "EXT_meshopt_compression"}:
            raise ValueError("GLB comprimido (%s): no se puede medir sin descomprimir" % ", ".join(sorted(usados)))

    def acc(self, i):
        a = self.js["accessors"][i]
        bv = self.js["bufferViews"][a["bufferView"]]
        letra, tam = COMP[a["componentType"]]
        nc = NCOMP[a["type"]]
        ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        paso = bv.get("byteStride", 0) or tam * nc
        if paso == tam * nc:
            arr = np.frombuffer(self.bin, dtype="<" + letra, count=a["count"] * nc, offset=ini).reshape(a["count"], nc)
        else:
            bruto = np.frombuffer(self.bin, dtype=np.uint8, count=(a["count"] - 1) * paso + tam * nc, offset=ini)
            idx = (np.arange(a["count"])[:, None] * paso + np.arange(tam * nc)[None, :]).ravel()
            arr = np.frombuffer(bruto[idx].tobytes(), dtype="<" + letra).reshape(a["count"], nc)
        arr = arr.astype(np.float64)
        if a.get("normalized"):
            arr /= {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}[a["componentType"]]
        return arr


def _trs(nodo):
    if "matrix" in nodo:
        return np.array(nodo["matrix"], dtype=np.float64).reshape(4, 4).T
    t = np.array(nodo.get("translation", [0, 0, 0]), dtype=np.float64)
    x, y, z, w = nodo.get("rotation", [0, 0, 0, 1])
    s = np.array(nodo.get("scale", [1, 1, 1]), dtype=np.float64)
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * s[None, :]
    m[:3, 3] = t
    return m


def _fin(nombre, fin):
    return nombre == fin or nombre.endswith(":" + fin) or nombre.endswith("_" + fin)


def medir(ident, proporcion=None):
    """Devuelve el diccionario de medidas de arte/modelos/<ident>.glb en su reposo (con la corrección de Pj3D si la hay)."""
    g = Glb(os.path.join(MODELOS, ident + ".glb"))
    nodos = g.js["nodes"]
    padre = {}
    for i, n in enumerate(nodos):
        for h in n.get("children", []):
            padre[h] = i
    local = [_trs(n) for n in nodos]

    def hueso(fin):
        for i, n in enumerate(nodos):
            if _fin(n.get("name", ""), fin):
                return i
        return -1

    # --- ProporcionChibi, sobre el reposo ---
    if proporcion:
        p = list(proporcion) + [1.0] * (6 - len(proporcion))
        cabeza, piernas, torso, hombros, pecho, _cadera = p
        for lado in ("Left", "Right"):
            for fin in (lado + "Leg", lado + "Foot"):
                b = hueso(fin)
                if b >= 0:
                    local[b][:3, 3] *= piernas
            b = hueso(lado + "Arm")
            if b >= 0:
                local[b][:3, 3] *= hombros
        for fin in ("Spine1", "Spine2", "Neck"):
            b = hueso(fin)
            if b >= 0:
                local[b][:3, 3] *= torso
        b = hueso("Spine2")
        if b >= 0:
            local[b][:3, :3] *= pecho
        b = hueso("Head")
        if b >= 0:
            local[b][:3, :3] *= cabeza / pecho

    glob = [None] * len(nodos)

    def g_de(i):
        if glob[i] is None:
            glob[i] = local[i] if i not in padre else g_de(padre[i]) @ local[i]
        return glob[i]

    for i in range(len(nodos)):
        g_de(i)

    # --- piel: todos los vértices del modelo en el espacio de la escena ---
    pos_todos, peso_cabeza_todos, peso_de = [], [], {}
    for ni, n in enumerate(nodos):
        if "mesh" not in n:
            continue
        malla = g.js["meshes"][n["mesh"]]
        piel = g.js["skins"][n["skin"]] if "skin" in n else None
        if piel is not None:
            ibm = g.acc(piel["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
            mats = np.stack([glob[j] @ ibm[k] for k, j in enumerate(piel["joints"])])
            nombres = [nodos[j].get("name", "") for j in piel["joints"]]
        for prim in malla["primitives"]:
            at = prim["attributes"]
            v = g.acc(at["POSITION"])
            vh = np.concatenate([v, np.ones((len(v), 1))], axis=1)
            if piel is not None and "JOINTS_0" in at:
                js_ = g.acc(at["JOINTS_0"]).astype(int)
                ws = g.acc(at["WEIGHTS_0"])
                suma = ws.sum(axis=1, keepdims=True)
                ws = ws / np.where(suma > 0, suma, 1.0)
                out = np.zeros((len(v), 3))
                for k in range(4):
                    out += ws[:, k:k + 1] * np.einsum("nij,nj->ni", mats[js_[:, k]], vh)[:, :3]
                es_cabeza = np.array([_fin(x, "Head") or _fin(x, "HeadTop_End") or x == "headfront" for x in nombres])
                pc = (ws * es_cabeza[js_]).sum(axis=1)
                for clave, fines in (("mano", ("Hand",)), ("pie", ("Foot", "ToeBase", "Toe_End"))):
                    sel = np.array([any(x.endswith(f) for f in fines) or ("Hand" in x and clave == "mano") for x in nombres])
                    peso_de.setdefault(clave, []).append((ws * sel[js_]).sum(axis=1))
            else:
                out = (vh @ glob[ni].T)[:, :3]
                pc = np.zeros(len(v))
                for clave in ("mano", "pie"):
                    peso_de.setdefault(clave, []).append(np.zeros(len(v)))
            pos_todos.append(out)
            peso_cabeza_todos.append(pc)
    P = np.concatenate(pos_todos)
    WC = np.concatenate(peso_cabeza_todos)

    def j(fin):
        b = hueso(fin)
        return glob[b][:3, 3] if b >= 0 else None

    suelo = P[:, 1].min()
    tope = P[:, 1].max()
    alto = tope - suelo
    cab = P[WC >= 0.5]
    m = {"id": ident, "alto_glb": alto, "suelo": suelo, "tope": tope, "centro_x": float((P[:, 0].min() + P[:, 0].max()) / 2),
         "centro_z": float((P[:, 2].min() + P[:, 2].max()) / 2)}
    # articulaciones que se dibujan en las láminas (x, y, z en unidades del GLB)
    m["articulaciones"] = {}
    for fin in ("Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder",
                "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"):
        q = j(fin)
        if q is not None:
            m["articulaciones"][fin] = [float(q[0]), float(q[1]), float(q[2])]
    if len(cab) == 0:
        return m
    barbilla = cab[:, 1].min()
    m["cabeza_alto"] = cab[:, 1].max() - barbilla                 # barbilla -> tope de lo que cuelga del hueso Head
    m["cabeza_ancho"] = cab[:, 0].max() - cab[:, 0].min()          # de oreja a oreja
    m["barbilla_y"] = (barbilla - suelo) / alto
    m["cabeza_tope_y"] = (cab[:, 1].max() - suelo) / alto
    head, top, neck = j("Head"), j("HeadTop_End"), j("Neck")
    hips = j("Hips")
    la, ra = j("LeftArm"), j("RightArm")
    lfa, lh = j("LeftForeArm"), j("LeftHand")
    lul, rul, ll, lf = j("LeftUpLeg"), j("RightUpLeg"), j("LeftLeg"), j("LeftFoot")
    m["cabeza_hueso"] = float(np.linalg.norm(top - head)) if top is not None else 0.0
    m["y_hombro"] = ((la[1] + ra[1]) / 2 - suelo) / alto
    m["y_cuello"] = (neck[1] - suelo) / alto
    m["y_cadera"] = ((lul[1] + rul[1]) / 2 - suelo) / alto        # articulación del muslo
    m["y_rodilla"] = (ll[1] - suelo) / alto
    m["y_tobillo"] = (lf[1] - suelo) / alto
    m["hombros"] = abs(la[0] - ra[0])
    m["caderas"] = abs(lul[0] - rul[0])
    m["brazo"] = float(np.linalg.norm(lfa - la) + np.linalg.norm(lh - lfa))     # hombro -> muñeca
    m["muslo"] = float(np.linalg.norm(ll - lul))
    m["espinilla"] = float(np.linalg.norm(lf - ll))
    m["torso"] = float(neck[1] - (lul[1] + rul[1]) / 2)                          # cadera -> base del cuello
    m["y_hips"] = (hips[1] - suelo) / alto
    # mano: de la muñeca a la punta del dedo más lejano (vértices con peso de mano)
    WM = np.concatenate(peso_de["mano"])
    izq = P[(WM >= 0.5) & (P[:, 0] * np.sign(lh[0] if lh[0] != 0 else 1) > 0)]
    m["mano"] = float(np.linalg.norm(izq - lh, axis=1).max()) if len(izq) else 0.0
    WP = np.concatenate(peso_de["pie"])
    pie = P[(WP >= 0.5) & (P[:, 0] * np.sign(lf[0] if lf[0] != 0 else 1) > 0)]
    m["pie"] = float(pie[:, 2].max() - pie[:, 2].min()) if len(pie) else 0.0
    # ancho del cuerpo (sin brazos) a la altura del pecho y de la cadera: vértices sin peso de cabeza, dentro de los hombros
    cuerpo = P[WC < 0.5]
    semi = m["hombros"] / 2 * 1.15
    for nombre, y in (("ancho_pecho", (la[1] + ra[1]) / 2 - 0.08 * alto), ("ancho_cadera", (lul[1] + rul[1]) / 2)):
        franja = cuerpo[(np.abs(cuerpo[:, 1] - y) < 0.02 * alto)]
        if nombre == "ancho_pecho":
            franja = franja[np.abs(franja[:, 0] - (la[0] + ra[0]) / 2) < semi]
        m[nombre] = float(franja[:, 0].max() - franja[:, 0].min()) if len(franja) else 0.0
    return m


def derivadas(m, barbilla, corona):
    """Relaciones sin unidades. `barbilla` y `corona` (tope de la cabeza con su pelo, SIN gorro) son fracciones del alto del GLB
    leídas en las láminas ampliadas; todo lo demás sale de la malla y del esqueleto. La unidad es el alto sin gorro."""
    glb = m["alto_glb"]
    alto = corona * glb                                       # alto del personaje sin gorro
    cabeza = (corona - barbilla) * glb                        # barbilla -> coronilla
    d = {}
    d["cabezas"] = alto / cabeza                              # alturas de cabeza
    d["cabeza"] = cabeza / alto
    d["piernas"] = m["y_cadera"] * glb / alto                 # altura de la articulación de la cadera
    d["rodilla"] = m["y_rodilla"] * glb / alto
    d["tronco"] = (m["y_hombro"] - m["y_cadera"]) * glb / alto   # cadera -> hombro
    d["brazo"] = m["brazo"] / alto                            # hombro -> muñeca
    d["mano"] = m["mano"] / alto
    d["pie"] = m["pie"] / alto
    d["hombros"] = m["hombros"] / alto                        # entre las articulaciones del hombro
    d["orejas"] = m["cabeza_ancho"] / alto                    # envergadura de la cabeza con orejas (y pelo o ala del gorro)
    d["cadera"] = m["ancho_cadera"] / alto                    # ancho del cuerpo vestido a la altura de la cadera
    d["hombros_cabezas"] = m["hombros"] / cabeza              # ancho de hombros medido en cabezas
    d["cabezas_metodo_gd"] = glb / m["cabeza_alto"]           # herramientas/medidas_cabezas.gd (gorro, pelo y barba dentro): solo para comparar
    return d


CLAVES = ["cabezas", "piernas", "tronco", "brazo", "mano", "pie", "hombros", "orejas", "cadera"]


def medir_todo():
    filas = []
    for r in ROSTER:
        m = medir(r["id"], PROPORCIONES.get(r["id"]))
        d = derivadas(m, r["barbilla"], r["corona"])
        filas.append({**r, "medidas": {k: (v if isinstance(v, (str, dict)) else float(v)) for k, v in m.items()}, "relaciones": d})
    return filas


# ---------- figura base y tolerancias ----------
# Cada modelo se compara con la FIGURA BASE de su raza y tipo (las filas con "base": True de ROSTER). Los ancianos no tienen
# figura propia: se comparan con la del adulto de su género. Tolerancia = desviación relativa admitida respecto a la base.
# 1/1/2027 (Pablo: «el canon de los mouros es la jugadora intermedia»): todos los mouros, del tipo que sean, se comparan con ella.
BASE_DE = {("sumicio", "anciano"): "varon", ("sumicio", "anciana"): "mujer", ("mouro", "anciano"): "mujer", ("mouro", "varon"): "mujer"}
TOLERANCIA = {"cabezas": 0.10, "piernas": 0.12, "tronco": 0.20, "brazo": 0.15, "hombros": 0.20, "orejas": 0.25}
TOLERANCIA_ESTIMADA = 0.15      # «cabezas» cuando la coronilla o la barbilla van tapadas (gorro, capucha, embozo, barba): se leen a ojo
MARGEN = 1.25                   # hasta 1,25 veces la tolerancia se da por «en el límite»; por encima, «no cumple»
INFORMATIVAS = ["mano", "pie", "cadera"]      # dependen de la ropa (mangas, botas, faldas): se dan, pero no deciden


def evaluar(filas):
    """Añade a cada fila: base, desviaciones (fracción respecto a la base), estado por medida y veredicto."""
    por_id = {f["id"]: f for f in filas}
    bases = {(f["raza"], f["grupo"]): f["id"] for f in filas if f.get("base")}
    for f in filas:
        grupo = BASE_DE.get((f["raza"], f["grupo"]), f["grupo"])
        b = por_id[bases[(f["raza"], grupo)]]
        f["figura_base"] = b["id"]
        f["desviacion"], f["estado"] = {}, {}
        peor = "cumple"
        for k in list(TOLERANCIA) + INFORMATIVAS:
            dv = f["relaciones"][k] / b["relaciones"][k] - 1.0
            f["desviacion"][k] = dv
            if k not in TOLERANCIA or (k == "orejas" and f.get("orejas_tapadas")):      # con las orejas dentro de la capucha se mediría la capucha
                continue
            tol = TOLERANCIA[k]
            if k == "cabezas" and (f.get("tapa") or b.get("tapa")):
                tol = TOLERANCIA_ESTIMADA
            r = abs(dv) / tol
            est = "cumple" if r <= 1.0 else ("limite" if r <= MARGEN else "fuera")
            f["estado"][k] = est
            if est == "fuera" or (est == "limite" and peor == "cumple"):
                peor = est
        f["veredicto"] = "base" if f.get("base") else peor
    return filas


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", help="escribe aquí todas las medidas y el veredicto de cada modelo")
    a = ap.parse_args()
    filas = evaluar(medir_todo())
    marca = {"cumple": " ", "limite": "~", "fuera": "!"}
    print("Relaciones sobre el alto sin gorro (cabezas = alto / cabeza).  ! fuera de tolerancia   ~ en el límite")
    print("%-24s %-7s %-8s " % ("modelo", "raza", "tipo") + " ".join("%8s" % c for c in CLAVES) + "  veredicto (figura base)")
    for f in filas:
        d = f["relaciones"]
        celdas = []
        for c in CLAVES:
            celdas.append(("%7.2f" % d[c] if c == "cabezas" else "%7.3f" % d[c]) + marca.get(f["estado"].get(c, "cumple"), " "))
        print("%-24s %-7s %-8s " % (f["id"], f["raza"], f["grupo"]) + " ".join(celdas) + "  %s (%s)" % (f["veredicto"].upper(), f["figura_base"]))
    print()
    print("Desviación respecto a la figura base, en %:")
    for f in filas:
        if f.get("base"):
            continue
        print("%-24s " % f["id"] + " ".join("%s %+4.0f%s" % (k[:4], f["desviacion"][k] * 100, marca.get(f["estado"].get(k, "cumple"), " ")) for k in list(TOLERANCIA) + INFORMATIVAS))
    if a.json:
        with open(a.json, "w", encoding="utf-8") as fh:
            json.dump({"tolerancia": TOLERANCIA, "tolerancia_estimada": TOLERANCIA_ESTIMADA, "margen": MARGEN, "modelos": filas}, fh, ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
