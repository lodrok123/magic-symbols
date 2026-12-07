# -*- coding: utf-8 -*-
"""COMBINADOR DE PUZLES (contrapropuesta del 6/12/2026).

Lee herramientas/generador_mapas/modulos/modulos.json (módulos con puertos + combinaciones pedidas) y escribe:
  · una plantilla NATIVA del catálogo por combinación (catalogo/cb_*.txt), con su solución y sus pruebas negativas generadas;
  · la receta y el manifiesto del nivel de muestra (PtCombinados);
  · docs/combinados_datos.json, que lee la lámina.
No toca el motor ni el generador: lo que sale es el formato que ya entienden el generador y comprobar_puzles_agua.gd.

REGLAS DE COLOCACIÓN (sala de 3 × 3 a ras, entrada sur, cierre en 1,0, tiro desde 1:2):
  · las condiciones van a los lados de la fila central (0,1 y 2,1);
  · con un peligro que BLOQUEA el centro, un lado solo puede llevar un módulo sólido (si no, se rodea el peligro en diagonal):
    el módulo no sólido baja a la esquina de la fila de entrada y su hueco se vuelve pared;
  · dos condiciones iguales con ventana menor que la recarga se colocan EN FILA (2,1 y 3,1, en una sala de 4 de ancho,
    a un lado del paso a la reja) y se resuelven con una línea desde 1:1;
  · una grieta ocupa la fila central entera: todo lo demás baja a la fila de entrada.
PRUEBAS QUE SE GENERAN SOLAS:
  solucion A · nada (sin hacer nada) · nada_solo_<módulo> por cada condición de una Y · nada_sin_<peligro> (se abre pero hiere) ·
  nada_equivocado (el elemento que no es en cada módulo) · nada_sueltas (dos flechas en vez de la línea).
"""
import json, os, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR_GEN = os.path.join(RAIZ, "herramientas", "generador_mapas")
MAPA_PRUEBA = "ancho=64 alto=52 sala_min=4 sala_max=8 estilo=ruinas luz=mazmorra kit=demo enemigos=0.0 arqueros=0 charcas=0 barreras=0 llave=0 tesoro=0 decorado=0 acabado=0"
TIRO = "1:2"
LADOS = [(0, 1), (2, 1)]
ESQUINAS = [(0, 2), (2, 2)]


def combinar(c, mod):
    """Una combinación → dict con el texto de la plantilla y lo que la lámina necesita."""
    conds = [dict(mod["condiciones"][n], tipo=n) for n in c["condiciones"]]
    peligro = dict(mod["peligros"][c["peligro"]], tipo=c["peligro"]) if c.get("peligro") else None
    cierre = dict(mod["cierres"][c["cierre"]], tipo=c["cierre"])
    corte = dict(mod["cortes"][c["corte"]], tipo=c["corte"]) if c.get("corte") else None      # tanda 2: otra manera de quitar el peligro
    if corte and not peligro:
        raise ValueError("%s: un corte necesita un peligro que apagar" % c["id"])
    temporal = bool(c.get("temporal"))               # tanda 2: el cierre se vuelve a cerrar cuando la condición se suelta (la pila se seca)
    if temporal and (len(conds) != 1 or "ventana" not in conds[0]):
        raise ValueError("%s: «temporal» pide una sola condición con rearme (una pila)" % c["id"])
    for m in conds:
        if m["tipo"] == "receptor" and c.get("pulso"):   # la sala enseña el pulso con otro elemento (p. ej. agua): cambia la solución de la prueba y las runas
            m["resuelve"] = m["resuelve"].replace("tierra", c["pulso"])
            m["runas"] = [c["pulso"] if r == "tierra" else r for r in m["runas"]]
            m["equivocados"] = ["golpe %s {id} desde {tiro}" % c["pulso"]]
    if cierre.get("propio") and conds:
        raise ValueError("%s: el cierre «%s» se abre solo; no admite condiciones" % (c["id"], cierre["nombre"]))
    if not cierre.get("propio") and not conds:
        raise ValueError("%s: una reja necesita al menos una condición" % c["id"])
    if len(conds) > 2:
        raise ValueError("%s: caben dos condiciones en 3 × 3" % c["id"])
    if len(conds) == 2 and conds[0]["tipo"] == conds[1]["tipo"] and c.get("ventana") is None:
        # Pablo, playtest del 6/12 (sala 7, dos braseros): «no aporta nada, es tirar dos flechas».
        raise ValueError("%s: dos módulos iguales sin ventana de tiempo no son un puzle (es repetir el gesto)" % c["id"])
    libre = bool(cierre.get("libre"))

    filas = [list("#R#"), list("..."), list("...")]
    if len(conds) == 2 and conds[0]["tipo"] == conds[1]["tipo"] and "ventana" in conds[0] and c.get("ventana") is not None and c["ventana"] < 1.0:
        filas = [list("#R##"), list("...."), list("....")]      # en fila: las dos pilas van a un lado del paso a la reja (1,1): la sala crece a 4 de ancho
    piezas, reglas, notas = [], [], []
    ventana = c.get("ventana")
    en_fila = len(conds) == 2 and conds[0]["tipo"] == conds[1]["tipo"] and "ventana" in conds[0] and ventana is not None and ventana < 1.0
    if en_fila and peligro:
        raise ValueError("%s: dos módulos en fila ocupan el centro; no cabe un peligro" % c["id"])

    # --- ids únicos
    for i, m in enumerate(conds):
        m["uid"] = m["id"] + ("ab"[i] if len(conds) == 2 and conds[0]["id"] == conds[1]["id"] else "")
    # --- colocación
    bloquea = bool(peligro and peligro.get("bloquea"))
    grieta = bool(peligro and peligro.get("fila"))
    for i, m in enumerate(conds):
        if en_fila:
            pos = [(2, 1), (3, 1)][i]
        elif grieta or (bloquea and not m["solido"]):
            pos = ESQUINAS[i]
            if not grieta:
                notas.append("%s baja a la esquina %d,%d: junto al peligro dejaría rodearlo." % (m["nombre"], pos[0], pos[1]))
        else:
            pos = [p for p in LADOS if not (peligro and list(p) == peligro.get("muro"))][i]
        m["pos"] = pos
        filas[pos[1]][pos[0]] = m["letra"]
    if bloquea and not grieta:
        for (x, y) in LADOS:
            if filas[y][x] == ".":
                filas[y][x] = "#"
    if grieta:
        filas[1] = list(peligro["fila"])
    if peligro and peligro.get("muro"):
        filas[peligro["muro"][1]][peligro["muro"][0]] = "#"      # el mascarón va empotrado en esa casilla de muro
    if corte:
        usadas = [m["pos"] for m in conds]
        libres = [p for p in [(2, 2), (0, 2)] if p not in usadas]
        if not libres:
            raise ValueError("%s: no queda esquina para el corte" % c["id"])
        corte["pos"] = libres[0]
        filas[corte["pos"][1]][corte["pos"][0]] = corte["letra"]

    # --- piezas
    if libre:
        filas[0] = list("#.#")
    else:
        piezas.append("; pieza %s %s" % (cierre["id"], cierre["pieza"]))
    for m in conds:
        v = ventana if (ventana is not None and "ventana" in m) else m.get("ventana", "")
        piezas.append("; pieza %s %s" % (m["uid"], m["pieza"].format(x=m["pos"][0], y=m["pos"][1], ventana=v)))
        if m.get("veta"):
            celdas = ["1,2"] if m["pos"][1] == 2 else ["1,2", "%d,2" % m["pos"][0]]
            piezas.append("; pieza veta veta 1 2 celdas=%s" % "+".join(celdas))
    if cierre.get("veta_centro"):
        piezas.append("; pieza veta veta 1 1 celdas=1,1..1,2")
    if peligro:
        piezas.append("; pieza %s %s" % (peligro["id"], peligro["pieza"]))
    if corte:
        piezas.append("; pieza %s %s" % (corte["id"], corte["pieza"].format(x=corte["pos"][0], y=corte["pos"][1])))

    # --- reglas (los puertos): Y de las condiciones → acción del cierre
    if conds:
        hace = "%s.%s" % (cierre["id"], cierre["accion"])
        if len(conds) == 1:
            reglas.append("; puzle abre cuando=%s.%s hace=%s" % (conds[0]["uid"], conds[0]["evento"], hace))
        else:
            a, b = conds
            reglas.append("; puzle abre_a cuando=%s.%s si=%s.%s hace=%s" % (a["uid"], a["evento"], b["uid"], b["estado"], hace))
            reglas.append("; puzle abre_b cuando=%s.%s si=%s.%s hace=%s" % (b["uid"], b["evento"], a["uid"], a["estado"], hace))

    if temporal:
        reglas.append("; puzle cierra cuando=%s.soltado hace=%s.cerrar" % (conds[0]["uid"], cierre["id"]))
    if corte:
        reglas.append("; puzle corta cuando=%s.%s hace=%s.apagar" % (corte["id"], corte["evento"], peligro["id"]))

    # --- pasos
    def paso(m, plantilla=None):
        return (plantilla or m["resuelve"]).format(id=m.get("uid", m["id"]), tiro=TIRO)

    resuelto = cierre.get("resuelto", "")
    runas = []
    def suma(l):
        for r in l:
            if r not in runas:
                runas.append(r)

    if en_fila:
        pasos_cond = ["golpe agua %s con linea_x+linea_x desde 1:1" % conds[0]["uid"]]
        suma(["agua", "linea"])
    else:
        pasos_cond = [paso(m) for m in sorted(conds, key=lambda m: m["orden"])]
        for m in conds:
            suma(m["runas"])
    if cierre.get("propio") and not libre:
        pasos_cond = [paso(cierre)]
        suma(cierre["runas"])
    paso_peligro = paso(peligro) if peligro and peligro["resuelve"] else ""
    if peligro:
        suma(peligro["runas"])
    if corte:
        suma(corte["runas"])
    hay_brasero = any(m["tipo"] == "brasero" for m in conds)
    cruce = "cruza 1:2 a 1:0" + ("" if (hay_brasero or (peligro and not bloquea)) else " sin_dano")
    if peligro and not bloquea:
        cruce = ""                                   # peligro esquivable: cruzar entre golpes es cosa de playtest
    al_final = bool(peligro and peligro.get("al_final"))
    if al_final or temporal:
        cruce = "cruza 1:2 a 1:0"

    pruebas = []
    sin_prueba = bool(peligro and peligro.get("sin_prueba"))
    if libre:
        pruebas.append(("solucion A", ["cruza 1:2 a 1:0"]))          # zona de tránsito: solo se comprueba que se puede cruzar (esquivar es cosa de playtest)
    elif not sin_prueba:
        reposo = max([m.get("reposo_tras", 0) for m in conds] + [0])
        if en_fila:
            reposo = 6                               # la línea de agua deja agua en el paso: hay que esperar a que se retire para cruzar sin nadar
        if temporal:
            sol = pasos_cond + ["espera " + resuelto, "max 3", cruce]
            notas.append("La reja se abre al mojar la pila y se cierra cuando se seca (%s s): hay que mojar y cruzar." % str(ventana))
        elif al_final:
            sol = pasos_cond + ["espera " + resuelto, "max 5", paso_peligro, cruce]
            notas.append("El mascarón calla 8 s: primero se abre la reja y lo último es mojarlo y cruzar.")
        elif reposo and paso_peligro:
            # la losa que atasca el peligro CADUCA: si hay que esperar antes de cruzar, el peligro se atasca lo último
            sol = pasos_cond + ["espera " + resuelto, "max 5", "reposo %d" % reposo, paso_peligro, cruce]
            notas.append("Orden obligado: la losa caduca, así que el peligro se atasca al final, justo antes de cruzar.")
        else:
            sol = ([paso_peligro] if paso_peligro else []) + pasos_cond + ["espera " + resuelto, "max 5"] + (["reposo %d" % reposo] if reposo and cruce else []) + ([cruce] if cruce else [])
        if en_fila:
            notas.append("La línea de agua deja agua en el paso: la prueba espera %d s antes de cruzar." % reposo)
        elif reposo:
            notas.append("El pulso de fuego deja el umbral ardiendo: cruzar enseguida quita vida (12 medido). La prueba espera %d s y cruza limpio." % reposo)
        pruebas.append(("solucion A", sol))
        if corte:
            cruce_b = "cruza 1:2 a 1:0" + ("" if (hay_brasero or corte["tipo"] == "brasero" or not bloquea) else " sin_dano")
            pruebas.append(("solucion B", [paso(corte), "espera %s apagada" % peligro["id"], "max 4"] + pasos_cond + ["espera " + resuelto, "max 5", cruce_b]))
            notas.append("Dos maneras de quitar el peligro: %s o %s." % (peligro["dice"] or "esquivarlo", corte["dice"]))
        if temporal:
            pruebas.append(("nada_se_cierra", pasos_cond + ["espera " + resuelto, "max 3", "espera %s cerrada" % cierre["id"], "max %d" % (int(ventana) + 4)]))
        pruebas.append(("nada", ["nunca " + resuelto, "durante 3"]))
        if len(conds) == 2 and not en_fila:
            for m in conds:
                pruebas.append(("nada_solo_" + m["uid"], [paso(m), "nunca " + resuelto, "durante 3"]))
        if len(conds) == 2 and conds[0]["tipo"] == conds[1]["tipo"] and not en_fila:
            a, b = conds
            pruebas.append(("nada_tarde", [paso(a), "reposo %d" % (int(ventana) + 2), paso(b), "nunca " + resuelto, "durante 2"]))
            notas.append("Las dos tienen que estar mojadas a la vez (%s s de margen). Vale cualquier forma de mojarlas: no se fuerza la línea." % str(ventana).replace(".", ","))
        if en_fila:
            a, b = conds
            pruebas.append(("nada_sueltas", ["golpe agua %s desde 1:2" % a["uid"], "reposo 1", "golpe agua %s desde 1:2" % b["uid"], "nunca " + resuelto, "durante 2"]))
        if (bloquea or al_final) and paso_peligro:
            # 7/12: la prensa avisa 1,4 s sin herir; para que la prueba no cruce en ese hueco, espera a que EMPIECE un golpe (`no golpeando` y luego `golpeando`)
            espera_golpe = ["espera %s no golpeando" % peligro["id"], "max 12", "espera %s golpeando" % peligro["id"], "max 12"] if peligro.get("pieza", "").find("tipo=prensa") >= 0 else []
            pruebas.append(("nada_sin_" + peligro["id"], pasos_cond + ["espera " + resuelto, "max 5"] + espera_golpe + ["cruza 1:2 a 1:0 con_dano"]))
        eq = []
        for m in conds:
            eq += [paso(m, e) for e in m["equivocados"]]
        if eq:
            pruebas.append(("nada_equivocado", eq + ["nunca " + resuelto, "durante 3"]))
        for nombre, p in cierre.get("solos", {}).items():
            pruebas.append(("nada_" + nombre, [p.format(tiro=TIRO), "nunca " + resuelto, "durante 3"]))

    dificultad = min(5, 1 + max(0, len(conds) - 1) + (1 if peligro else 0) + (1 if en_fila or cierre["tipo"] == "termica" else 0))
    dice = []
    if peligro and peligro["dice"]:
        dice.append(peligro["dice"])
    if en_fila:
        dice.append("riega las dos pilas a la vez con una línea de agua desde el lado (ventana de %s s)" % str(ventana).replace(".", ","))
    else:
        dice += [m["dice"] for m in sorted(conds, key=lambda m: m["orden"])]
    if cierre.get("propio"):
        dice.append(cierre["dice"])
    if corte:
        dice.append("otra manera de quitar el peligro: " + corte["dice"])
    if temporal:
        dice.append("la reja vuelve a cerrarse cuando la pila se seca: moja y cruza")
    formula = (" Y ".join(m["nombre"] for m in conds) if conds else cierre["nombre"]) + (" → " + cierre["nombre"] if conds else "") + (" · con " + peligro["nombre"] if peligro else "") + (" (o " + corte["nombre"] + ")" if corte else "")
    diseno = "Generada por tools/combinar_puzles.py: %s. %s." % (formula, "; ".join(dice).capitalize())

    t = ["; catalogo " + c["id"], "; titulo " + c["titulo"], "; tipo paso", "; necesita " + ("+".join(runas) if runas else "-"), "; bioma ruinas", "; solo_mano si",
         "; validacion " + c.get("validacion", "pendiente"), "; dificultad %d" % dificultad, "; espejo no", "; entrada s", "; bocas n"]
    t += ["; resuelto " + resuelto.replace(" ", ".")] if resuelto else []
    t += ["; nota_playtest " + n for n in c.get("notas_playtest", [])]
    t += ["; diseno " + diseno, "; prueba mapa " + MAPA_PRUEBA]
    t += ["; prueba %s: %s" % (n, " | ".join(p)) for n, p in pruebas]
    t += ["".join(f) for f in filas] + piezas + reglas
    return {"id": c["id"], "titulo": c["titulo"], "texto": "\n".join(t) + "\n", "filas": ["".join(f) for f in filas], "formula": formula, "dice": dice, "runas": runas,
            "dificultad": dificultad, "ancho": len(filas[0]), "pruebas": [n for n, _ in pruebas], "notas": notas, "rehace": c.get("rehace", ""), "sin_prueba": sin_prueba,
            "validacion": c.get("validacion", "pendiente"), "tanda": c.get("tanda", 1), "notas_playtest": c.get("notas_playtest", []),
            "piezas": [{"id": l.split()[2], "tipo": l.split()[3], "x": int(l.split()[4]), "y": int(l.split()[5])} for l in piezas],
            "modulos": [m["tipo"] for m in conds] + ([peligro["tipo"]] if peligro else []) + [cierre["tipo"]] + (["corte:" + corte["tipo"]] if corte else [])}


def cadena(c, mod):
    """Tanda 3: sala de 3 × 5 en dos cámaras. Filas: 0 salida · 1 cámara B · 2 PASO · 3 cámara A · 4 entrada. Ver `_cadenas_que_es` en modulos.json."""
    k = c["cadena"]
    paso_t = k["paso"]
    A = [dict(mod["condiciones"][n], tipo=n) for n in k.get("a", [])]
    B = [dict(mod["condiciones"][n], tipo=n) for n in k.get("b", [])]
    corte = dict(mod["cortes"][k["corte"]], tipo=k["corte"]) if k.get("corte") else None
    eco = bool(k.get("eco"))
    if paso_t == "reja" and not A and not eco:
        raise ValueError("%s: una reja interior necesita algo en A que la abra" % c["id"])
    if not B:
        raise ValueError("%s: la cámara B necesita al menos una condición para la salida" % c["id"])
    if len(A) + (1 if corte else 0) > 2 or len(B) + (1 if eco else 0) > 2:
        raise ValueError("%s: caben dos módulos por cámara" % c["id"])
    filas = [list("#R#"), list("..."), list("#.#"), list("..."), list("...")]
    piezas, reglas, notas, dice, runas = [], [], [], [], []
    def suma(l):
        for r in l:
            if r not in runas:
                runas.append(r)
    usados = set()
    def uid(mm):
        u = mm["id"]
        while u in usados:
            u += "2"
        usados.add(u)
        mm["uid"] = u
        return u
    TA, TB = "1:4", ("1:2" if k.get("b_mazo") else "1:1")
    def pon(mm, pos, ventana=""):
        mm["pos"] = pos
        filas[pos[1]][pos[0]] = mm["letra"]
        piezas.append("; pieza %s %s" % (mm["uid"], mm["pieza"].format(x=pos[0], y=pos[1], ventana=ventana or mm.get("ventana", ""))))
    def paso(mm, tiro):
        return mm["resuelve"].format(id=mm["uid"], tiro=tiro)

    piezas.append("; pieza rj puerta 1 0 modelo=reja")
    # --- cámara A
    for i, mm in enumerate(A):
        uid(mm)
        pon(mm, [(0, 3), (2, 3)][i], k.get("a_temporal", "") if "ventana" in mm else "")
        suma(mm["runas"])
    # --- el paso
    pasos_a, pel = [], None
    if paso_t == "reja":
        piezas.append("; pieza ri puerta 1 2 modelo=reja")
        usados.add("ri")
        if eco:
            rec = dict(mod["condiciones"]["receptor"], tipo="receptor")
            uid(rec)
            pon(rec, (0, 1))
            piezas.append("; pieza veta veta 1 4 celdas=1,4+1,3+1,2+1,1+0,1")
            reglas.append("; puzle paso cuando=%s.activado hace=ri.abrir" % rec["uid"])
            pasos_a = ["golpe agua 1:4 con raido desde 1:4"]
            suma(["agua", "raido"])
            dice.append("el receptor está al otro lado de la reja: emite un pulso sobre la veta y deja que llegue solo")
            notas.append("Aquí el pulso es la única manera: al receptor no se llega ni andando ni con una flecha.")
        elif len(A) == 1:
            reglas.append("; puzle paso cuando=%s.%s hace=ri.abrir" % (A[0]["uid"], A[0]["evento"]))
        else:
            a, b = A
            reglas.append("; puzle paso_a cuando=%s.%s si=%s.%s hace=ri.abrir" % (a["uid"], a["evento"], b["uid"], b["estado"]))
            reglas.append("; puzle paso_b cuando=%s.%s si=%s.%s hace=ri.abrir" % (b["uid"], b["evento"], a["uid"], a["estado"]))
        if A and (k.get("a_temporal") or k.get("a_mantenida")):
            reglas.append("; puzle paso_cierra cuando=%s.soltado hace=ri.cerrar" % A[0]["uid"])
            notas.append("La reja interior se cierra cuando la pila se seca (%s s)." % k["a_temporal"] if k.get("a_temporal") else "La reja interior solo sigue abierta mientras haya tierra en la placa.")
        if not eco:
            pasos_a = [paso(mm, TA) for mm in sorted(A, key=lambda q: q["orden"])]
            dice += [mm["dice"] for mm in sorted(A, key=lambda q: q["orden"])]
        dice[-1:] = [dice[-1] + ": se abre la reja interior"] if dice else []
        pasos_a += ["espera ri abierta", "max 5"]
    elif paso_t == "grieta":
        filas[2] = list("ccc")
        piezas.append("; pieza foso_galeria_vacio cuenca 0 2 celdas=0,2+1,2+2,2")
        suma(["tierra", "suelo", "flecha"])
        dice.append("tiende suelo sobre la grieta (tierra + suelo; con flecha llega más lejos)")
    else:
        pel = dict(mod["peligros"][paso_t], tipo=paso_t)
        piezas.append("; pieza pp " + pel["pieza"].replace(" 1 1 ", " 1 2 "))
        usados.add("pp")
        suma(["tierra", "suelo"])
        dice.append("%s corta el paso: atáscala con tierra (losa, o tierra + suelo desde delante)" % pel["nombre"].lower())
        pasos_a = ["golpe tierra 1:2 con suelo desde 1:3", "espera pp atascada", "max 3"]
        if corte:
            uid(corte)
            pon(corte, (2, 3))
            reglas.append("; puzle corta cuando=%s.%s hace=pp.apagar" % (corte["uid"], corte["evento"]))
            suma(corte["runas"])
            dice.append("otra manera: " + corte["dice"])
    # --- cámara B
    for i, mm in enumerate(B):
        uid(mm)
        pon(mm, [(2, 1), (0, 1)][i] if eco else [(0, 1), (2, 1)][i], k.get("b_temporal", "") if "ventana" in mm else "")
        suma(mm["runas"])
    if k.get("b_mazo"):
        piezas.append("; pieza mazo mecanismo 1 1 tipo=pendulo dir=e cada=2.8")
        dice.append("en la cámara del fondo barre un mazo: se pasa entre golpe y golpe")
    if len(B) == 1:
        reglas.append("; puzle abre cuando=%s.%s hace=rj.abrir" % (B[0]["uid"], B[0]["evento"]))
    else:
        a, b = B
        reglas.append("; puzle abre_a cuando=%s.%s si=%s.%s hace=rj.abrir" % (a["uid"], a["evento"], b["uid"], b["estado"]))
        reglas.append("; puzle abre_b cuando=%s.%s si=%s.%s hace=rj.abrir" % (b["uid"], b["evento"], a["uid"], a["estado"]))
    if k.get("b_temporal"):
        reglas.append("; puzle cierra cuando=%s.soltado hace=rj.cerrar" % B[0]["uid"])
        dice.append("la salida vuelve a cerrarse cuando la pila se seca (%s s)" % k["b_temporal"])
    ordenB = sorted(B, key=lambda q: q["orden"])
    pasos_b = [paso(mm, TB) for mm in ordenB] + ["espera rj abierta", "max 5"]
    dice += [mm["dice"] + (": se abre la salida" if mm is ordenB[-1] else "") for mm in ordenB]

    # --- pruebas
    pruebas = []
    sin_prueba = paso_t == "grieta"
    entra = "cruza 1:4 a %s" % ("1:2" if k.get("b_mazo") else "1:1")
    sale = "cruza %s a 1:0" % ("1:2" if k.get("b_mazo") else "1:1")
    if not sin_prueba:
        pasos_b += ["reposo 1"]                    # la reja de salida tarda en abrirse del todo: cruzar en el mismo instante choca con ella
        pruebas.append(("solucion A", pasos_a + [entra] + pasos_b + [sale]))
        if corte:
            pruebas.append(("solucion B", [paso(corte, TA), "espera pp apagada", "max 4", entra] + pasos_b + [sale]))
            notas.append("Dos maneras de quitar el peligro del paso: atascarlo con tierra o %s." % corte["dice"])
        pruebas.append(("nada", ["nunca rj abierta", "durante 3"]))
        if paso_t == "reja":
            # la placa de peso no entra: el comprobador pone la losa EN el blanco, cosa que la jugadora no puede hacer a distancia (la tierra nace de ella)
            fuera = [paso(mm, TA) for mm in ordenB if "con ninguno" not in mm["resuelve"]]
            if fuera:
                pruebas.append(("nada_desde_fuera", fuera + ["nunca rj abierta", "durante 3"]))
            if eco:
                pruebas.append(("nada_flecha_al_receptor", ["golpe agua %s desde 1:4" % rec["uid"], "golpe tierra %s desde 1:4" % rec["uid"], "nunca ri abierta", "durante 3"]))
            if len(A) == 2:
                for mm in A:
                    pruebas.append(("nada_solo_" + mm["uid"], [paso(mm, TA), "nunca ri abierta", "durante 3"]))
            if k.get("a_temporal") or k.get("a_mantenida"):
                pruebas.append(("nada_se_cierra", [paso(A[0], TA), "espera ri abierta", "max 5", "espera ri cerrada", "max 20"]))
        if pel:
            pruebas.append(("nada_sin_atascar", ["cruza 1:4 a 1:1 con_dano"]))
        if len(B) == 2:
            pre = pasos_a + [entra]
            for mm in B:
                pruebas.append(("nada_solo_" + mm["uid"], pre + [paso(mm, TB), "nunca rj abierta", "durante 3"]))
    acciones = len(A) + len(B) + (1 if (pel or paso_t == "grieta" or eco) else 0)
    dificultad = min(5, 1 + acciones + (1 if (k.get("b_mazo") or k.get("a_temporal") or k.get("a_mantenida")) else 0) - 1)
    nombres_a = " Y ".join(mm["nombre"] for mm in A) or ("Pulso por la veta" if eco else {"pinchos": "Atascar los pinchos", "prensa": "Atascar la prensa", "grieta": "Puente de tierra"}.get(paso_t, ""))
    formula = "%s → %s → %s → Salida" % (nombres_a + (" (o " + corte["nombre"] + ")" if corte else ""), {"reja": "Reja interior", "grieta": "Grieta", "pinchos": "Pinchos", "prensa": "Prensa"}[paso_t],
                                         " Y ".join(mm["nombre"] for mm in B) + (" bajo el mazo" if k.get("b_mazo") else ""))
    resuelto = "rj abierta"
    t = ["; catalogo " + c["id"], "; titulo " + c["titulo"], "; tipo paso", "; necesita " + "+".join(runas), "; bioma ruinas", "; solo_mano si",
         "; validacion " + c.get("validacion", "pendiente"), "; dificultad %d" % dificultad, "; espejo no", "; entrada s", "; bocas n", "; resuelto rj.abierta"]
    t += ["; nota_playtest " + n for n in c.get("notas_playtest", [])]
    t += ["; diseno Generada por tools/combinar_puzles.py (cadena de %d acciones): %s. %s." % (acciones, formula, "; ".join(dice).capitalize())]
    t += ["; referencia " + r for r in c.get("refs", [])]
    t += ["; prueba mapa " + MAPA_PRUEBA] + ["; prueba %s: %s" % (n, " | ".join(pp)) for n, pp in pruebas]
    t += ["".join(f) for f in filas] + piezas + reglas
    return {"id": c["id"], "titulo": c["titulo"], "texto": "\n".join(t) + "\n", "filas": ["".join(f) for f in filas], "formula": formula, "dice": dice, "runas": runas,
            "dificultad": dificultad, "ancho": 3, "alto": 5, "acciones": acciones, "refs": c.get("refs", []), "pruebas": [n for n, _ in pruebas], "notas": notas, "rehace": "", "sin_prueba": sin_prueba,
            "validacion": c.get("validacion", "pendiente"), "tanda": c.get("tanda", 3), "notas_playtest": c.get("notas_playtest", []),
            "piezas": [{"id": l.split()[2], "tipo": l.split()[3], "x": int(l.split()[4]), "y": int(l.split()[5])} for l in piezas],
            "modulos": [mm["tipo"] for mm in A + B]}


def oficial(s):
    """6/12 (Pablo: «adapta el generador de mapas para que pueda crear mapas con los últimos avances aceptados»): una sala ACEPTADA en playtest deja de ser
    `solo_mano` y el reparto automático del generador puede ponerla en un mapa de ruinas (con «solo los aceptados» son las únicas combinadas que entran).
    Las de GRIETA siguen a mano: su foso solo se abre con el post-paso `adaptar_huecos`, que los mapas normales no aplican."""
    s["oficial"] = s["validacion"] == "aceptado" and not s["sin_prueba"]
    if s["oficial"]:
        s["texto"] = s["texto"].replace("; solo_mano si\n", "", 1)
    return s


def main():
    mod = json.load(open(os.path.join(DIR_GEN, "modulos", "modulos.json"), encoding="utf-8"))
    salas = [oficial(cadena(c, mod) if "cadena" in c else combinar(c, mod)) for c in mod["combinaciones"]]
    # las plantillas cb_* son SOLO de esta herramienta: las que ya no están en la lista se borran
    vivas = {s["id"] + ".txt" for s in salas}
    for f in os.listdir(os.path.join(DIR_GEN, "catalogo")):
        if (f.startswith("cb_") or f.startswith("cd_")) and (f.endswith(".txt") or f.endswith(".txt.uid")) and f.replace(".uid", "") not in vivas:
            os.remove(os.path.join(DIR_GEN, "catalogo", f))
            print("BORRADA (ya no está en la lista):", f)
    for s in salas:
        with open(os.path.join(DIR_GEN, "catalogo", s["id"] + ".txt"), "w", encoding="utf-8", newline="\n") as f:
            f.write(s["texto"])
    todas = salas
    tanda = max(s["tanda"] for s in salas)
    salas = [s for s in todas if s["tanda"] == tanda]      # el nivel de muestra y la lámina enseñan SOLO la última tanda; las plantillas de las anteriores siguen en el catálogo
    # receta en cadena: inicio → s1 → … → tesoro
    nodos = [{"id": "inicio", "tipo": "inicio", "titulo": "Salas combinadas"}] + [{"id": "s%d" % (i + 1), "tipo": "puzle", "plantilla": s["id"]} for i, s in enumerate(salas)] + [{"id": "tesoro", "tipo": "tesoro"}]
    uniones = [{"de": nodos[i]["id"], "a": nodos[i + 1]["id"]} for i in range(len(nodos) - 1)]
    json.dump({"nodos": nodos, "uniones": uniones}, open(os.path.join(DIR_GEN, "recetas", "combinados_demo.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    datos = {"fecha": "2026-12-06", "tanda": tanda, "salas": [{k: v for k, v in s.items() if k != "texto"} for s in salas],
             "modulos": {g: {n: {"nombre": m["nombre"], "runas": m.get("runas", [])} for n, m in mod[g].items()} for g in ["condiciones", "peligros", "cierres", "cortes"]}}
    json.dump(datos, open(os.path.join(DIR_GEN, "propuestas", "combinados_demo_2026-12-06.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    for s in todas:
        print("%-24s %-44s dif %d · %d pruebas%s" % (s["id"], s["formula"], s["dificultad"], len(s["pruebas"]), (" · SIN PRUEBA" if s["sin_prueba"] else "") + (" · OFICIAL (el generador la reparte)" if s["oficial"] else "")))
    print("PLANTILLAS: %d (tanda %d: %d)" % (len(todas), tanda, len(salas)))


if __name__ == "__main__":
    sys.exit(main())
