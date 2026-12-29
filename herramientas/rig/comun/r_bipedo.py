# -*- coding: utf-8 -*-
"""Bípedo: estimar articulaciones de la geometría, validar la ficha y riggear con `riggear` de tools/autorig_tendera.py.

Las proporciones de partida (las constantes) salen de las tablas medidas a mano de la tendera, Iria y el goblin asesino:
son de GOBLIN CHIBI. Benvito, Doña Comba y el anciano quedaron fuera para poder comparar.
"""
import os

import numpy as np
from mathutils import Vector

import r_malla as M
from r_malla import ErrorRig

TRONCO = ("Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End")
MIEMBROS = ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")


def _medio(v):
    return float(v.min() + v.max()) / 2


def estimar(S, H):
    """S: muestras de superficie ya normalizadas (pies en 0, centradas, alto H, mira a -Y). -> (ficha parcial, avisos)."""
    avisos = []
    x, y, z = S[:, 0], S[:, 1], S[:, 2]
    lados = []
    hombro_z, brazo_x = [], 0.105 * H
    manos, codos, pies = [], [], []
    for signo, nombre in ((1, "izquierdo"), (-1, "derecho")):
        X = x * signo
        # ---- mano: lo más lateral a la altura de las manos
        banda = (z > 0.28 * H) & (z < 0.58 * H) & (X > 0)
        alto_t = (z >= 0.58 * H) & (z < 0.70 * H) & (X > 0)
        if banda.sum() < 50:
            raise ErrorRig("No hay malla a la altura de las manos en el lado %s: ¿es un bípedo de pie?" % nombre)
        ancho = np.percentile(X[banda], 99.7)
        if alto_t.sum() > 50 and np.percentile(X[alto_t], 99.7) > 1.35 * ancho and ancho < 0.24 * H:
            banda, ancho = alto_t, np.percentile(X[alto_t], 99.7)
            avisos.append("brazo %s: parece pose en T (o lo que sobresale son orejas); mira la mano" % nombre)
        punta_s = S[banda & (X > ancho - 0.03 * H)]
        punta = np.array([np.median(punta_s[:, 0]) * signo, np.median(punta_s[:, 1]), np.median(punta_s[:, 2])])
        punta[0] = max(punta[0], ancho - 0.012 * H)
        hombro = np.array([brazo_x, 0.0, 0.59 * H])
        eje = hombro - punta
        eje /= np.linalg.norm(eje)
        Q = np.stack([X, y, z], 1)

        def loncha(dist, radio=0.075 * H):
            c = punta + eje * dist
            d = Q - c
            t = d @ eje
            r = np.linalg.norm(d - t[:, None] * eje, axis=1)
            m = (np.abs(t) < 0.012 * H) & (r < radio)
            if m.sum() < 25:
                return c
            q = Q[m]
            return np.array([_medio(q[:, 0]), _medio(q[:, 1]), _medio(q[:, 2])])

        mano = loncha(0.090 * H)
        medio = loncha(min(0.17 * H, 0.6 * np.linalg.norm(hombro - punta)), 0.065 * H)
        # el hombro sale de prolongar la línea mano -> antebrazo
        dx = medio[0] - mano[0]
        if dx < -0.02 * H:
            zh = mano[2] + (medio[2] - mano[2]) * (brazo_x - mano[0]) / dx
        else:
            zh = 0.59 * H
        zh = float(np.clip(0.5 * zh + 0.5 * 0.59 * H, 0.54 * H, 0.64 * H))
        hombro_z.append(zh)
        manos.append(mano)
        codos.append(medio)
        # ---- pie
        suela = (z < 0.055 * H) & (X > 0.005 * H) & (X < 0.30 * H)
        cana = (z > 0.075 * H) & (z < 0.115 * H) & (X > 0.01 * H) & (X < 0.25 * H)
        if suela.sum() < 30 or cana.sum() < 30:
            raise ErrorRig("No encuentro el pie %s: ¿apoya en el suelo? ¿es un bípedo de pie?" % nombre)
        punta_y = float(np.percentile(y[suela], 0.5))
        tobillo_x = _medio(np.percentile(X[cana], [2, 98]))
        tobillo_y = _medio(np.percentile(y[cana], [3, 97]))
        dedo_x = float(np.median(X[suela & (y < punta_y + 0.06 * H)]))
        tobillo_y = float(np.clip(tobillo_y, punta_y + 0.10 * H, punta_y + 0.19 * H))
        pies.append((tobillo_x, tobillo_y, punta_y, dedo_x))
    # ---- izquierda y derecha se promedian (la tabla es de un lado; si la pose es asimétrica, "derecha" lo recoge)
    zh = float(np.mean(hombro_z))
    cuello = float(np.clip(zh + 0.052 * H, 0.60 * H, 0.69 * H))
    # ---- entrepierna: lo más bajo del plano central
    centro = z[(np.abs(x) < 0.006 * H) & (z > 0.10 * H) & (z < 0.55 * H)]
    muslo = 0.375 * H
    if len(centro) > 40:
        entre = float(np.percentile(centro, 1))
        if 0.27 * H < entre < 0.40 * H:
            muslo = 0.5 * muslo + 0.5 * (entre + 0.045 * H)
        else:
            avisos.append("entrepierna tapada (falda, capa o faldón): la cadera sale de la proporción, no de la malla; "
                          "si es falda o túnica, añade la regla \"falda\" (cabecera de rig.py)")
    else:
        avisos.append("entrepierna tapada (falda, capa o faldón): la cadera sale de la proporción, no de la malla")
    cadera = muslo + 0.040 * H

    def tronco_y(zz):
        m = (np.abs(z - zz) < 0.015 * H) & (np.abs(x) < 0.05 * H)
        return float(np.clip(0.3 * _medio(y[m]), -0.04 * H, 0.04 * H)) if m.sum() > 20 else 0.0

    tronco = {}
    for n, f in (("Hips", 0.0), ("Spine", 0.185), ("Spine1", 0.41), ("Spine2", 0.66), ("Neck", 1.0)):
        zz = cadera + f * (cuello - cadera)
        tronco[n] = [0.0, tronco_y(zz), zz]
    tronco["Head"] = [0.0, tronco["Neck"][1] - 0.012 * H, cuello + 0.043 * H]
    tronco["HeadTop_End"] = [0.0, tronco["Head"][1], 0.955 * H]

    def mitad(vals):
        return np.mean(np.array(vals), axis=0)

    mano, medio = mitad(manos), mitad(codos)
    arm = np.array([brazo_x, 0.010 * H, zh])
    fore = arm + (mano - arm) * 0.47
    # el codo se centra en el grosor real del brazo (y), la altura sigue la recta hombro-muñeca salvo que la malla diga otra cosa
    fore[1] = float(np.clip(medio[1], arm[1] - 0.03 * H, arm[1] + 0.03 * H))
    tx, ty, py, dx = mitad(pies)
    pie = np.array([tx, ty, 0.080 * H])
    punta = py + 0.010 * H
    muslo_x = float(np.clip(0.62 * tx, 0.060 * H, 0.095 * H))
    ext = {
        "Shoulder": [0.040 * H, 0.012 * H, zh + 0.008 * H],
        "Arm": arm, "ForeArm": fore, "Hand": mano,
        "UpLeg": [muslo_x, 0.0, muslo],
        "Leg": [(muslo_x + tx) / 2, 0.3 * ty - 0.008 * H, (muslo + pie[2]) / 2 - 0.004 * H],
        "Foot": pie,
        "ToeBase": [dx, punta + 0.056 * H, 0.026 * H],
        "Toe_End": [dx, punta, 0.018 * H],
    }
    for n in ("Hand",):
        asim = np.linalg.norm(manos[0] - manos[1]) / H
        if asim > 0.04:
            avisos.append("las dos manos no están en espejo (%.0f %% del alto): revisa y usa \"derecha\"" % (asim * 100))
    red = lambda d: {n: [round(float(v), 4) for v in p] for n, p in d.items()}
    par = {"tronco": red(tronco), "extremidades": red(ext),
           "umbral_cabeza": [round((cuello + tronco["Head"][2]) / 2 - 0.021 * H, 4),
                             round((cuello + tronco["Head"][2]) / 2 + 0.013 * H, 4)]}
    return par, avisos


def validar(f, P=None):
    """Mensajes claros para una ficha mala. P: vértices del modelo ya preparado."""
    mal = []
    for grupo, nombres in (("tronco", TRONCO), ("extremidades", MIEMBROS)):
        d = f.get(grupo)
        if not isinstance(d, dict):
            raise ErrorRig("La ficha no tiene el bloque \"%s\"" % grupo)
        faltan = [n for n in nombres if n not in d]
        sobran = [n for n in d if n not in nombres]
        if faltan:
            mal.append("en \"%s\" faltan: %s" % (grupo, ", ".join(faltan)))
        if sobran:
            mal.append("en \"%s\" no existen: %s (valen: %s)" % (grupo, ", ".join(sobran), ", ".join(nombres)))
        for n, p in d.items():
            if not (isinstance(p, list) and len(p) == 3 and all(isinstance(v, (int, float)) for v in p)):
                mal.append("%s.%s tiene que ser [x, y, z] y es %r" % (grupo, n, p))
    if mal:
        raise ErrorRig("Ficha mala: " + "; ".join(mal))
    t, e = f["tronco"], f["extremidades"]
    for a, b in zip(TRONCO, TRONCO[1:]):
        if t[b][2] <= t[a][2]:
            mal.append("tronco: %s (z=%s) tiene que estar más alto que %s (z=%s)" % (b, t[b][2], a, t[a][2]))
    for a, b in (("Foot", "Leg"), ("Leg", "UpLeg"), ("ToeBase", "Foot")):
        if e[a][2] >= e[b][2]:
            mal.append("%s (z=%s) tiene que estar más bajo que %s (z=%s)" % (a, e[a][2], b, e[b][2]))
    for n, p in e.items():
        if p[0] <= 0:
            mal.append("extremidades.%s: x=%s; la tabla es del lado izquierdo del personaje, x > 0" % (n, p[0]))
    if not e["Arm"][0] < e["ForeArm"][0] < e["Hand"][0]:
        mal.append("el brazo no va hacia fuera: hace falta Arm.x < ForeArm.x < Hand.x")
    u = f.get("umbral_cabeza")
    if not (isinstance(u, list) and len(u) == 2 and u[0] < u[1]):
        mal.append("\"umbral_cabeza\" tiene que ser [z_abajo, z_arriba] con abajo < arriba")
    if P is not None:
        lo, hi = P.min(axis=0), P.max(axis=0)
        margen = 0.06 * (hi[2] - lo[2])
        for grupo in (t, e):
            for n, p in grupo.items():
                fuera = [k for k in range(3) if not lo[k] - margen <= p[k] <= hi[k] + margen]
                if fuera:
                    mal.append("%s=%s cae fuera de la malla (%s)" % (n, p, ", ".join("xyz"[k] for k in fuera)))
    if mal:
        raise ErrorRig("Ficha mala: " + "; ".join(mal))


def _reglas(reglas, tocados):
    """Reglas de la ficha (bolsa, trenza, falda...) como la función ajustar_pesos de riggear."""
    from autorig_tendera import mezclar, rampa
    for i, r in enumerate(reglas):
        if "caja" not in r or len(r["caja"]) != 6 or not r.get("huesos"):
            raise ErrorRig("Regla %d: hace falta \"caja\" [x0,x1,y0,y1,z0,z1] y \"huesos\" {hueso: peso}" % i)
        for n in r["huesos"]:
            if n not in TRONCO + MIEMBROS and not any(n == l + m for l in ("Left", "Right") for m in MIEMBROS):
                raise ErrorRig("Regla %d: no existe el hueso \"%s\" (ejemplos: Hips, LeftUpLeg)" % (i, n))

    def parecido(color, ref, tol):
        return max(abs(color[k] - ref[k]) for k in range(3)) <= tol

    def ajustar(p, color, w, pre):
        for i, r in enumerate(reglas):
            c = r["caja"]
            b = max(r.get("borde", 0.015), 1e-6)
            t = float(r.get("fuerza", 1.0))
            for k in range(3):
                t *= rampa(p[k], c[2 * k] - b, c[2 * k] + b) * (1 - rampa(p[k], c[2 * k + 1] - b, c[2 * k + 1] + b))
            if t <= 0:
                continue
            tol = r.get("tolerancia", 0.18)
            if "color" in r and not parecido(color, r["color"], tol):
                continue
            if "excepto_color" in r and parecido(color, r["excepto_color"], tol):
                continue
            # piel goblin (amarillo verdoso): la regla de la falda de Doña Comba
            if r.get("excepto_piel") and color[1] >= 0.85 * color[0] and color[1] >= color[2] + 0.10:
                continue
            tocados[i] += 1
            w = mezclar(w, {pre + n: v for n, v in r["huesos"].items()}, t)
        return w

    return ajustar if reglas else None


def rigear(f, preparado, salida, raiz):
    """`riggear` de la tendera con las tablas de la ficha."""
    import autorig_tendera as AT
    tronco = {n: tuple(p) for n, p in f["tronco"].items()}
    ext = {n: tuple(p) for n, p in f["extremidades"].items()}
    derecha = f.get("derecha") or {}
    for n in derecha:
        if n not in MIEMBROS:
            raise ErrorRig("\"derecha\": no existe %s (valen: %s)" % (n, ", ".join(MIEMBROS)))

    def encajar(huesos, pre):
        try:
            pos = AT.encajar(huesos, pre, tronco, ext)
        except ValueError as x:
            raise ErrorRig("El donante %s no es de la familia de 65 huesos mixamorig: %s" % (f["donante"], x))
        for n, p in derecha.items():
            nombre = pre + "Right" + n
            delta = Vector(p) - pos[nombre]
            for h in pos:
                if h == nombre or (n == "Hand" and h.startswith(nombre)):
                    pos[h] = pos[h] + delta
        return pos

    reglas = f.get("reglas") or []
    tocados = [0] * len(reglas)
    donante = f.get("donante", "arte/modelos/goblin_base.glb")
    if not os.path.isfile(os.path.join(raiz, donante)):
        raise ErrorRig("No existe el donante %s" % donante)
    mixamo = f.get("clips_mixamo") or {}
    AT.riggear(preparado, salida, "".join(p.capitalize() for p in f["nombre"].split("_")), tronco, ext,
               tuple(f["umbral_cabeza"]), _reglas(reglas, tocados), clips_mixamo=mixamo or None,
               clips_base=tuple(f.get("clips", AT.CLIPS)), donante_glb=donante,
               corte_donante=f.get("corte_donante", 0.89), textura_max=f.get("textura_max", 1024),
               escala_final=f.get("escala_final") if f.get("escala_final", 1.0) != 1.0 else None, encajar_fn=encajar)
    for i, n in enumerate(tocados):
        print("Regla %d (%s): %d vértices%s" % (i, reglas[i].get("nombre", "sin nombre"), n,
                                               "" if n else "  *** NO TOCA NADA: revisa la caja o el color ***"))
