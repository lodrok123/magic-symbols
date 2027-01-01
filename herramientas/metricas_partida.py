"""Métricas de una partida (17/12/2026, Pablo: «añade métricas en el nivel para ver mis acciones; si revisándolas ves alguna cosa, pregúntame»).

Lee un diario de PlayLog (user://playtest_logs/run_*.jsonl) y escribe un resumen por nivel:
tiempos por zona, flags conseguidas (cofres, puzles, jefes) y cuándo, hechizos por receta, fallos al lanzar,
daño recibido y de quién, muertes, enemigos caídos y los ATASCOS (ratos largos en poco sitio sin conseguir nada,
o la misma receta lanzada muchas veces seguidas sin resultado).
30/12/2026 (I-7): además, por SALA (zona con nombre del mapa o isla de su plano de letras) el tiempo, el primer intento, los puzles abandonados y los
reintentos; por nivel los cofres ignorados, los retrocesos y el tiempo con el libro; y una fila por nivel y partida en metricas/historial.csv.
01/01/2027: las formas salen con su nombre completo (forma base + apoyos: «flecha+rebote+buscar de fuego») y además sumadas por base y por apoyo; el haz sostenido;
todos los enemigos que caen; y la tabla HECHIZO × ENEMIGO (desde hoy el golpe apunta enemigo y receta; en los registros de antes sale «sin dato»). Las salas cuya plantilla
no declara soluciones (o cuyo mapa ya no es el de la plantilla) las lee de herramientas/soluciones_zonas.json.
22/12/2026 (playtest, regla 3): y CÓMO se resolvió cada sala de puzle (evento `puzle_logro`), con una tabla final por nivel. La idea es PROBABLE:
sale de lo que pasó en los PREVIO_S segundos anteriores, y esos hechos van al lado. Se compara con las «; prueba solucion» de la plantilla de la sala.

    python herramientas/metricas_partida.py                 # la última partida jugada (con recorrido)
    python herramientas/metricas_partida.py <run.jsonl>     # una concreta
    python herramientas/metricas_partida.py --lista         # las últimas partidas con su duración

Escribe el resumen en Documents/magic-symbols/metricas/<run>.md y lo imprime.
"""
import collections
import csv
import glob
import json
import os
import re
import sys

CARPETA = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Magic_Symbols", "playtest_logs")
SALIDA = os.path.join(os.path.expanduser("~"), "Documents", "magic-symbols", "metricas")
ATASCO_S = 60.0          # segundos en poco sitio sin ninguna flag nueva
ATASCO_RADIO = 5         # casillas
GIRO_MIN_G = 15          # grados de giro a partir de los que se dice que el haz sostenido «giró»
REPITE_N = 6             # la misma receta tantas veces...
REPITE_S = 60.0          # ...en tantos segundos, en la misma zona, sin flag
PREVIO_S = 15.0          # 22/12/2026: segundos anteriores a un `puzle_logro` que se miran para suponer cómo se resolvió
MARGEN_S = 0.1           # lo que se apunta en el mismo fotograma que el logro puede ir justo detrás
CATALOGO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "generador_mapas", "catalogo")
MAPAS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "mundo", "datos_nivel", "mapas")
SOLUCIONES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "soluciones_zonas.json")
NIVELES_GD = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "nucleo", "niveles.gd")
VISITA_MIN_S = 4.0       # 30/12/2026: menos que dos muestras de `pos` es rozar el borde de una sala, no volver a ella
INTENTOS = ("cast", "golpe", "cogible_lanzar", "cogible_soltar", "lanzable", "barril_rueda")
COLUMNAS = ["partida", "fecha", "commit", "nivel", "segundos", "muertes", "daño", "hechizos", "segundos de libro", "salas resueltas",
    "abandonadas", "reintentos", "cofres abiertos", "cofres ignorados", "retrocesos"]
NO_SE = "no se sabe"
GLIFOS = {"linea_x": "haz", "linea": "haz", "linea_z": "muro"}      # ᛁ es dos glifos según la orientación (Grimorio, 10/12)
# 01/01/2027: el nombre que se ve en el libro (Sigils.NOMBRE_VISIBLE): en el registro `raido` es «pulso» y `pulso` es «crecer».
NOMBRE_GLIFO = {**GLIFOS, "raido": "pulso", "pulso": "crecer", "retardo": "carga", "posicion": "posición", "repeticion": "repetición", "retorno": "vuelve"}
ORDEN_APOYO = ("rebote", "buscar", "pulso", "suelo", "carga", "permanencia", "posición", "repetición", "crecer", "perforar", "vuelve", "altura", "barrera", "flecha", "haz", "muro")
# Hechizo.TOQUE_ELEMENTOS y Hechizo.GLIFOS_DE_APOYO_TOQUE (31/12/2026): fuego o agua con solo glifos de apoyo es un toque.
TOQUE_ELEMENTOS = ("fuego", "agua")
APOYOS_DE_TOQUE = ("carga", "permanencia", "pulso", "rebote", "buscar")
CAIDAS = {"verraco_derrotado": "Verraco", "gatipedro_capturado": "Gatipedro (capturado)", "coca_calmada": "Coca (calmada)", "compana_rota": "Santa Compaña (rota)"}
GOLPES = ("golpe_goblin", "golpe_verraco", "golpe_limo", "golpe_cuerpo_recibido")
SIN_DATO = "sin dato"
# Señales de `puzle_logro` que cierran una sala. `paso_puzle` es «vas bien»; `cofre_abierto` solo cuenta si nada más la cerró (cofre tras un obstáculo).
CIERRAN = ("puzle_resuelto", "puerta_abierta", "cofre_aparece")
ACCIONES = ("empujar", "lanzar cosas", "llevar cosas", "F")      # lo que hace el cuerpo, sin hechizo
EVENTOS_MUNDO = {"barril_explota": "explosión", "columna_puente_sima": "columna caída", "mamoa_agrietada": "mámoa agrietada", "verraco_agrieta": "embestida del jabalí",
    "coca_muro": "golpe de la Coca", "coca_rompe_losas": "golpe de la Coca", "ascensor_arriba": "ascensor", "jarron_cargado": "jarrón cargado"}
# Lo que pesa en una placa dice cómo llegó allí: andar empujando una roca no lo apunta ningún otro evento.
PESA_EMPUJADO = ("BloqueEmpujable3D", "Barril3D", "Vagoneta3D")
PESA_LLEVADO = ("jarron", "caja")


def leer(p):
    ev = []
    with open(p, encoding="utf-8", errors="replace") as f:
        for linea in f:
            try:
                ev.append(json.loads(linea))
            except ValueError:
                pass
    return ev


def partidas():
    fs = sorted(glob.glob(os.path.join(CARPETA, "run_*.jsonl")), key=os.path.getmtime)
    return fs


def ultima_jugada():
    for p in reversed(partidas()):
        with open(p, encoding="utf-8", errors="replace") as f:
            txt = f.read()
        if '"prueba":true' in txt:      # 30/12/2026: la escribió una prueba automática, no Pablo
            continue
        if '"evento":"pos"' in txt and '"evento":"cast"' in txt:
            return p
    return None


def tramos(ev):
    """Parte el diario por nivel (nivel_info marca el principio de cada uno)."""
    out = []
    cur = None
    for e in ev:
        if e.get("evento") == "nivel_info":
            cur = {"nivel": e.get("nivel") or "?", "info": e, "ev": []}
            out.append(cur)
            continue
        if cur is None:
            cur = {"nivel": "(antes de nivel_info)", "info": {}, "ev": []}
            out.append(cur)
        cur["ev"].append(e)
    return [t for t in out if t["ev"] and (t["info"] or len(t["ev"]) > 3)]


def receta(e):
    return "%s+%s" % (e.get("elemento", "?"), "+".join(e.get("glifos", [])) or "(sin glifo)")


def atascos(ev):
    pos = [e for e in ev if e.get("evento") == "pos" and e.get("celda")]
    flags_t = [e["t"] for e in ev if e.get("evento") == "flag"]
    res = []
    i = 0
    while i < len(pos):
        x0, y0 = pos[i]["celda"]
        j = i
        while j + 1 < len(pos):
            x, y = pos[j + 1]["celda"]
            if abs(x - x0) > ATASCO_RADIO or abs(y - y0) > ATASCO_RADIO:
                break
            j += 1
        t0, t1 = pos[i]["t"], pos[j]["t"]
        if t1 - t0 >= ATASCO_S and not any(t0 < tf <= t1 for tf in flags_t):
            res.append({"t0": t0, "dura": t1 - t0, "celda": [x0, y0], "zona": pos[i].get("zona", "")})
            i = j + 1
        else:
            i += 1
    return res


def repeticiones(ev):
    casts = [e for e in ev if e.get("evento") == "cast"]
    flags_t = [e["t"] for e in ev if e.get("evento") == "flag"]
    # Golpear enemigos es combate, no un puzle que no sale: esos ratos no cuentan.
    combate_t = [e["t"] for e in ev if e.get("evento") in ("golpe_goblin", "golpe_verraco", "golpe_limo", "limo_golpe", "goblin_muere", "elemental_golpe", "limo_absorbe")]
    res = []
    usados = set()
    for k, c in enumerate(casts):
        if k in usados:
            continue
        r, z = receta(c), c.get("zona", "")
        grupo = [k]
        for m in range(k + 1, len(casts)):
            if casts[m]["t"] - c["t"] > REPITE_S:
                break
            if receta(casts[m]) == r and casts[m].get("zona", "") == z:
                grupo.append(m)
        if len(grupo) >= REPITE_N:
            t0, t1 = c["t"], casts[grupo[-1]]["t"]
            if not any(t0 <= tf <= t1 + 5 for tf in flags_t) and not any(t0 <= tc <= t1 + 1 for tc in combate_t):
                res.append({"t0": t0, "n": len(grupo), "receta": r, "zona": z})
                usados.update(grupo)
    return res


def mmss(t):
    return "%d:%02d" % (int(t) // 60, int(t) % 60)


def partes_forma(glifos, elemento="fuego"):
    """(forma base, [apoyos]). Base: muro, haz, flecha; sin forma, «toque» (fuego y agua), «piedra» (tierra) o «suelo»; si no, «sin forma»."""
    g = collections.Counter(NOMBRE_GLIFO.get(x, x) for x in glifos or [])
    if g["muro"] and g["muro"] >= g["haz"]:
        base = "muro"
    elif g["haz"] and not g["flecha"]:
        base = "haz"
    elif g["flecha"]:
        base = "flecha"
    elif g["muro"]:
        base = "muro"
    elif g["haz"]:
        base = "haz"
    elif elemento in TOQUE_ELEMENTOS and all(x in APOYOS_DE_TOQUE for x in g):
        base = "toque"
    elif g["suelo"]:
        base = "suelo"
    elif elemento == "tierra" and set(g) <= {"permanencia"}:
        base = "piedra"
    else:
        base = "toque" if not g else "sin forma"
    resto = [x for x in g if x != base]
    return base, sorted(resto, key=lambda x: (ORDEN_APOYO.index(x) if x in ORDEN_APOYO else len(ORDEN_APOYO), x))


def forma_de(glifos, elemento="fuego"):
    """El nombre completo de un hechizo: forma base + apoyos («flecha+rebote+buscar», «haz+rebote», «toque»)."""
    base, apoyos = partes_forma(glifos, elemento)
    return "+".join([base] + apoyos)


def hechizo(elemento, glifos):
    return "%s de %s" % (forma_de(glifos, elemento), elemento)


def totales_de_forma(casts):
    """(por forma base, por apoyo): cuántos hechizos de cada una. Un hechizo con dos apoyos cuenta en los dos."""
    base, apoyo = collections.Counter(), collections.Counter()
    for c in casts:
        b, a = partes_forma(c.get("glifos"), c.get("elemento", "?"))
        base[b] += 1
        apoyo.update(a)
    return base, apoyo


def enemigos_caidos(ev):
    """Counter de lo que cae: `goblin_muere` (todo `Combate3D`) y lo que muere o se gana por otra vía. El Canouro escribe las dos cosas: cuenta una."""
    c = collections.Counter(e.get("nombre", "?") for e in ev if e.get("evento") == "goblin_muere")
    for e in ev:
        k = e.get("evento")
        if k in CAIDAS:
            c[CAIDAS[k] + (" (barda %s)" % e["barda"] if e.get("barda") else "")] += 1
        elif k == "canouro_vencido" and not any("Canouro" in n for n in c):
            c["Canouro"] += 1
    return c


def golpes_por_enemigo(ev):
    """{(enemigo, hechizo): [golpes, daño]}. Los registros de antes del 01/01/2027 no dicen enemigo ni receta: salen como «sin dato»."""
    out = collections.defaultdict(lambda: [0, 0.0])
    for e in ev:
        k = e.get("evento")
        if k not in GOLPES:
            continue
        if k == "golpe_cuerpo_recibido":
            quien, que = e.get("nombre") or SIN_DATO, "golpe F"
        else:
            quien = e.get("enemigo") or SIN_DATO
            el = e.get("elemento") or "?"
            if "glifos" not in e:
                que = "%s (forma sin dato)" % el
            else:
                que = hechizo(el, e["glifos"])
        d = out[quien, que]
        d[0] += 1
        d[1] += float(e.get("dano", 0) or 0)
    return dict(out)


def tabla_golpes(golpes):
    L = ["| Enemigo | Hechizo | Golpes | Daño |", "|---|---|---|---|"]
    for (quien, que), (n, d) in sorted(golpes.items(), key=lambda kv: (kv[0][0], -kv[1][0], kv[0][1])):
        L.append("| %s | %s | %d | %d |" % (quien, que, n, round(d)))
    return L


def haz_sostenido(ev):
    """None si no hay; si no, las cifras del chorro sostenido (`haz_sostenido_*`). `giro_g` solo lo traen los registros desde el 01/01/2027."""
    empieza = sum(1 for e in ev if e.get("evento") == "haz_sostenido_empieza")
    fin = [e for e in ev if e.get("evento") == "haz_sostenido_fin"]
    if not empieza and not fin:
        return None
    con_giro = [e for e in fin if "giro_g" in e]
    return {"veces": max(empieza, len(fin)), "seg": sum(float(e.get("s", 0)) for e in fin),
        "largo": sum(float(e.get("largo_cas", 0)) for e in fin) / len(fin) if fin else 0.0,
        "motivos": collections.Counter(e.get("motivo", "?") for e in fin),
        "dano": sum(float(e.get("dano_sostenido", 0)) for e in fin),
        "giran": sum(1 for e in con_giro if float(e["giro_g"]) >= GIRO_MIN_G) if con_giro else None, "con_giro": len(con_giro)}


def linea_haz(h):
    giro = "sin dato de giro" if h["giran"] is None else "girando (≥ %d°) %d de %d" % (GIRO_MIN_G, h["giran"], h["con_giro"])
    return "- Haz sostenido: %d veces · %.1f s en total · %.1f casillas de media al soltar · %s · acaba por %s%s" % (h["veces"], h["seg"], h["largo"], giro,
        ", ".join("%s %d" % kv for kv in h["motivos"].most_common()) or "?", " · daño sostenido %d" % round(h["dano"]) if h["dano"] else "")


def hechos_previos(ev, i):
    """Lo ocurrido en los PREVIO_S segundos antes del suceso `i`. Se recorre hacia atrás y se para donde el reloj vuelve a 0 (partida nueva o cargada)."""
    t = ev[i].get("t", 0)
    previos = []
    for e in reversed(ev[:i]):
        if e.get("evento") == "inicio_partida" or e.get("t", 0) > t + MARGEN_S or e.get("t", 0) < t - PREVIO_S:
            break
        previos.append(e)
    previos.reverse()
    for e in ev[i + 1:]:
        if e.get("evento") == "inicio_partida" or e.get("t", 0) > t + MARGEN_S:
            break
        previos.append(e)
    return previos


def idea_probable(previos, pesa):
    """(acciones, mundo, hechos): lo que hizo la jugadora, lo que hizo el mundo y los hechos en texto. Es una suposición."""
    casts = [e for e in previos if e.get("evento") == "cast"]
    acciones = {hechizo(c.get("elemento", "?"), c.get("glifos")) for c in casts}
    mundo, n, tocado = set(), collections.Counter(), set()
    for e in previos:
        k = e.get("evento")
        if k == "barril_rueda" or (k == "golpe" and e.get("movidos")) or k in ("roca_cae", "roca_rellena_sima"):
            n["empujar"] += 1
        elif k == "golpe" and (e.get("enemigos") or e.get("rompibles")):      # al aire o contra una roca que no cede no resuelve nada
            n["F"] += 1
        elif k in ("cogible_lanzar", "lanzable"):
            n["lanzar cosas"] += 1
        elif k == "cogible_soltar":
            n["llevar cosas"] += 1
        elif k == "quimica":
            mundo.add("química: %s" % e.get("regla", "?"))
        elif k in EVENTOS_MUNDO:
            mundo.add(EVENTOS_MUNDO[k])
        elif k == "golpe_objeto" and e.get("reacciona"):
            tocado.add(str(e.get("objeto", "?")))
    encima = [q for lista in (pesa or {}).values() for q in lista]
    if any(q in PESA_EMPUJADO for q in encima):
        n["empujar"] += 1
    if any(q in PESA_LLEVADO for q in encima):
        n["llevar cosas"] += 1
    acciones |= {k for k in n if n[k]}
    h = []
    if casts:
        rec = collections.Counter("%s+%s" % (c.get("elemento", "?"), "+".join(GLIFOS.get(g, g) for g in c.get("glifos") or []) or "toque") for c in casts)
        h.append("hechizos " + ", ".join("%s ×%d" % kv for kv in rec.most_common(4)))
    h += ["%s ×%d" % (k, n[k]) for k in ACCIONES if n[k]]
    if mundo:
        h.append("mundo: " + ", ".join(sorted(mundo)))
    if tocado:
        h.append("reaccionó: " + ", ".join(sorted(tocado)[:4]))
    if pesa:
        h.append("pesa: " + ", ".join("%s en %s" % ("+".join(v), k) for k, v in sorted(pesa.items())))
    return acciones, mundo, "; ".join(h) or "nada apuntado"


def plantilla_en_mapa(nivel, prefijo):
    """La plantilla de las piezas `<prefijo>_…` de un mapa cuyas zonas no se llaman `pz_…` (Gondemunde): sale de sus flags `<nivel>.gs_<plantilla>.…`. "" = no se sabe."""
    ruta = os.path.join(MAPAS, nivel + ".txt")
    if not nivel or not os.path.exists(ruta):
        return ""
    with open(ruta, encoding="utf-8") as f:
        for linea in f:
            m = re.match(r";\s*(?:pieza|puzle)\s+%s_.*\.(g[a-z]_\w+)\." % re.escape(prefijo), linea)
            if m:
                return m.group(1)
    return ""


def sala_de(e):
    """La sala de un logro: la zona `pz_<plantilla>` donde está la pieza; sin ella, la plantilla que dice el mapa, el prefijo de la pieza (cats9_puerta -> cats9) o la pieza entera."""
    zona = str(e.get("sala", ""))
    if zona.startswith("pz_"):
        return zona
    pieza = str(e.get("pieza", ""))
    m = re.match(r"(cats?\d+)_", pieza)
    if not m:
        return pieza or "(sin pieza)"
    plantilla = plantilla_en_mapa(str(e.get("nivel", "")), m.group(1))
    return "pz_" + plantilla if plantilla else m.group(1)


def es_de_combate(e):
    """El vigía y el cerrojo de una sala de enemigos avisan igual que un puzle, pero no lo son."""
    return e.get("senal") == "sala_limpia" or re.match(r"(cerrojo|vigia)_|puerta_\d+_\d+$", str(e.get("pieza", ""))) is not None


def suplemento_de(nivel, sala, ruta=SOLUCIONES):
    """La entrada de soluciones_zonas.json de una sala de un nivel, por su nombre o por cualquiera de sus `otros_nombres` (salas renombradas). None = no hay."""
    if not nivel or not os.path.isfile(ruta):
        return None
    with open(ruta, encoding="utf-8") as f:
        zonas = json.load(f).get("zonas", {})
    if nivel + "/" + sala in zonas:
        return zonas[nivel + "/" + sala]
    for clave, v in zonas.items():
        if clave.startswith(nivel + "/") and sala in v.get("otros_nombres", []):
            return v
    return None


def declaradas_de(sala, carpeta=CATALOGO, nivel="", suplemento=SOLUCIONES):
    """Las soluciones que declara la plantilla de una sala `pz_<plantilla>`, como conjuntos de acciones. None = no se sabe (sin plantilla o sin soluciones).
    01/01/2027: lo que diga herramientas/soluciones_zonas.json para `nivel`/`sala` manda sobre la plantilla (el mapa de la ruta se ha cambiado a mano en varias salas)."""
    extra = suplemento_de(nivel, sala, suplemento)
    if extra and extra.get("soluciones"):
        return [set(x) for x in extra["soluciones"]]
    ruta = os.path.join(carpeta, sala[3:] + ".txt")
    if not sala.startswith("pz_") or not os.path.exists(ruta):
        return None
    out = []
    with open(ruta, encoding="utf-8") as f:
        for linea in f:
            m = re.match(r";\s*prueba\s+solucion[^:]*:(.*)", linea)
            if not m:
                continue
            acc = set()
            for paso in m.group(1).split("|"):
                w = paso.split()
                if not w:
                    continue
                if w[0] == "golpe" and len(w) > 1:
                    con = w[w.index("con") + 1] if "con" in w[:-1] else "flecha"      # sin `con`, el comprobador tira una flecha
                    acc.add(hechizo(w[1], [] if con == "ninguno" else con.split("+")))
                elif w[0] == "empuja":
                    acc.add("empujar")
                elif w[0] == "lanza":
                    acc.add("lanzar cosas")
                elif w[0] == "lleva":
                    acc.add("llevar cosas")
            if acc and acc not in out:
                out.append(acc)
    return out or None


def en_plantilla(acciones, sala, carpeta=CATALOGO, nivel=""):
    dec = declaradas_de(sala, carpeta, nivel)
    if dec is None or not acciones:
        return "no se sabe"
    if any(d == acciones for d in dec):
        return "sí"
    if any(d < acciones for d in dec):
        return "sí, con algo más"
    return "NO; declara: " + " / ".join(" + ".join(sorted(d)) for d in dec[:4])


def salas_resueltas(ev, carpeta=CATALOGO):
    """(filas, combate): una fila por sala de puzle, con su PRIMER cierre, y el conjunto de salas de combate. Los registros viejos no traen el evento: ([], set())."""
    combate, cierre, cofre = set(), {}, {}
    for i, e in enumerate(ev):
        if e.get("evento") != "puzle_logro" or e.get("repetido"):
            continue
        sala = sala_de(e)
        if es_de_combate(e):
            combate.add(sala)
        elif sala in combate:
            continue                      # el cofre o la puerta que premia haberla limpiado
        elif e.get("senal") in CIERRAN:
            cierre.setdefault(sala, i)
        elif e.get("senal") == "cofre_abierto" and re.match(r"pz_|cats?\d+$", sala):
            cofre.setdefault(sala, i)
    filas = []
    for sala, i in sorted({**cofre, **cierre}.items(), key=lambda kv: kv[1]):
        e = ev[i]
        acciones, mundo, hechos = idea_probable(hechos_previos(ev, i), e.get("pesa"))
        filas.append({"t": e.get("t", 0), "sala": sala, "senal": e.get("senal", "?"), "pieza": e.get("pieza", ""), "acciones": acciones, "mundo": mundo,
            "idea": " + ".join(sorted(acciones) + sorted(mundo)) or "sin causa apuntada", "hechos": hechos, "dec": en_plantilla(acciones, sala, carpeta, str(e.get("nivel", "")))})
    return filas, combate


def tabla_salas(filas):
    L = ["| Cuándo | Sala | La cerró | Idea probable | Hechos de los %d s previos | ¿En la plantilla? |" % int(PREVIO_S), "|---|---|---|---|---|---|"]
    for f in filas:
        L.append("| %s | %s | %s (%s) | %s | %s | %s |" % (mmss(f["t"]), f["sala"], f["pieza"], f["senal"], f["idea"], f["hechos"], f["dec"]))
    return L


def tabla_niveles(por_nivel):
    """Una fila por nivel (todas sus visitas juntas). En el reparto, cada sala cuenta una vez en cada cosa que intervino; entre paréntesis, donde bastó ella sola."""
    L = ["| Nivel | Salas resueltas | Ideas distintas | Fuera de la plantilla | Formas | F | Empujar | Mover cosas | Mundo |", "|---|---|---|---|---|---|---|---|---|"]
    for nivel, filas in por_nivel.items():
        con, sola = collections.defaultdict(set), collections.defaultdict(set)      # cosa -> salas: repetir una sala (morir, cargar) no la cuenta dos veces
        for f in filas:
            cosas = {a.split(" de ")[0] for a in f["acciones"] if a not in ACCIONES} | {a for a in f["acciones"] if a in ACCIONES} | ({"mundo"} if f["mundo"] else set())
            for x in cosas:
                con[x].add(f["sala"])
                if len(cosas) == 1:
                    sola[x].add(f["sala"])
        def c(*k):
            return "%d (%d)" % (len(set().union(*(con[x] for x in k))), len(set().union(*(sola[x] for x in k))))
        formas = " · ".join("%s %s" % (k, c(k)) for k in sorted(con, key=lambda x: (-len(con[x]), x)) if k not in ACCIONES and k != "mundo") or "ninguna"
        ideas = {f["idea"] for f in filas if f["acciones"] or f["mundo"]}
        L.append("| %s | %d | %d | %d | %s | %s | %s | %s | %s |" % (nivel, len({f["sala"] for f in filas}), len(ideas), len({f["sala"] for f in filas if f["dec"].startswith("NO")}),
            formas, c("F"), c("empujar"), c("lanzar cosas", "llevar cosas"), c("mundo")))
    return L


def diagnostico(ev):
    """Una fila por transición, incluyendo errores antes de nivel_info."""
    visitas = []
    actual = None
    for e in ev:
        tipo = e.get("evento")
        if tipo == "inicio_partida":
            actual = None
        elif tipo == "transicion":
            actual = {"de": e.get("de", "?"), "a": e.get("a", "?"),
                      "t": e.get("t", 0), "errores": []}
            visitas.append(actual)
        elif tipo == "nivel_info" and actual and e.get("nivel") != actual["a"]:
            actual = None
        elif actual and tipo == "consola" and e.get("tipo") == "error":
            actual["errores"].append(e)
    return visitas


def alias_piezas(nivel):
    """En registros antiguos solo hay tipo. Desambiguar únicamente si es único."""
    if not re.fullmatch(r"\w+", nivel):
        return {}
    mapa = os.path.join(MAPAS, nivel + ".txt")
    if not os.path.isfile(mapa):
        return {}
    nombres = collections.defaultdict(set)
    with open(mapa, encoding="utf8") as f:
        for linea in f:
            m = re.match(r";\s*pieza\s+(\w+)\s+.*\btipo=(\w+)", linea)
            if m:
                nombres[m[2]].add(m[1])
    return {tipo: next(iter(ids)) for tipo, ids in nombres.items() if len(ids) == 1}


def impactos(ev, nivel=""):
    """Comparar solo piezas del mismo mecanismo, en orden de registro."""
    alias = alias_piezas(nivel)
    abiertas = set()
    conteo = collections.Counter()
    for e in ev:
        tipo = e.get("evento")
        if tipo in ("inicio_partida", "nivel_info"):
            abiertas.clear()
            alias = alias_piezas(e.get("nivel") or "")
        if tipo == "puzle_logro" and e.get("senal") in CIERRAN:
            pieza = e.get("pieza", "")
            grupo = re.match(r"^(cats?\d+)_(?:rj|puerta|reja)$", pieza)
            if grupo:
                abiertas.add(grupo[1])
        if tipo != "golpe_objeto" or e.get("reacciona") is not False:
            continue
        obj = e.get("objeto", "?")
        grupo = re.match(r"^(cats?\d+)_", e.get("pieza") or alias.get(obj,obj))
        clave = grupo[1] if grupo else None
        fase = ("después" if clave in abiertas else "antes") if clave else "sin asociar"
        conteo[obj, e.get("elemento", "?"), fase] += 1
    return conteo


def tabla_transiciones(ev):
    filas = diagnostico(ev)
    if not filas:
        return []
    out = ["## Transiciones y errores", ""]
    for v in filas:
        out.append("- %.2f s · %s → %s · %d errores" %
                   (v["t"], v["de"], v["a"], len(v["errores"])))
        for e in v["errores"]:
            out.append("  - %.2f s (+%.2f s) · %s · %s" %
                       (e["t"], e["t"] - v["t"], e.get("donde", "?"), e.get("texto", "")))
    return out + [""]


def antes_de_cargar(ev):
    """Los eventos de un tramo hasta que se carga o reinicia: desde ese `inicio_partida` el reloj vuelve a 0."""
    for i, e in enumerate(ev):
        if i and e.get("evento") == "inicio_partida":
            return ev[:i]
    return ev


def datos_de_niveles(ruta=NIVELES_GD):
    """De nucleo/niveles.gd, para no copiar la ruta a mano: (vueltas permitidas {(de, a)}, {subnivel: su nivel}, {nivel: nombre visible})."""
    with open(ruta, encoding="utf-8") as f:
        txt = f.read()
    def bloque(nombre, cierre):
        m = re.search(r"const %s[^=]*=\s*[\[{](.*?)%s" % (nombre, cierre), txt, re.S)
        return m.group(1) if m else ""
    vistos, vueltas = set(), set()
    for de, a in re.findall(r'\[\s*"(\w+)"\s*,\s*"\w+"\s*,\s*"(\w+):\w+"\s*\]', bloque("RUTA_DEMO", r"\n\]")):
        vistos.add(de)
        if a in vistos:
            vueltas.add((de, a))
        vistos.add(a)
    subs = dict(re.findall(r'"(\w+)"\s*:\s*"(\w+)"', bloque("SUBNIVELES", r"\}")))
    nombres = dict(re.findall(r'"(\w+)"\s*:\s*"([^"]+)"', bloque("NOMBRES_VISIBLES", r"\n\}")))
    return vueltas, subs, nombres


class Plano:
    """Las salas de un nivel. Con zonas `nombre=` en el mapa, esas (van en el campo `zona` de cada evento). Sin ellas, las islas del plano de letras:
    casillas no `#` unidas, cortando en rejas (`R`), puertas y pasos de una casilla. Sin piezas de sala (`cat…`), el nivel entero es una sala."""

    def __init__(self, nivel, visible, carpeta=MAPAS):
        self.visible = visible
        self.zonas, self.celda_sala, self.piezas, self.puzles, self.sala_de_cat = set(), {}, {}, set(), {}
        self.rotulos, self.cierres = {}, collections.defaultdict(set)      # sala -> flags del mapa que la dan por hecha
        self._rects = []                                                   # zonas en su orden: (rect, nombre o "")
        ruta = os.path.join(carpeta, nivel + ".txt")
        lineas = []
        if re.fullmatch(r"\w+", nivel) and os.path.isfile(ruta):
            with open(ruta, encoding="utf-8") as f:
                lineas = f.read().split("\n")
        letras = [l for l in lineas if l.strip() and not l.startswith(";")]
        puertas, titulos, puzles_mapa, flags_pieza, cabecera = set(), {}, [], {}, ""
        for l in lineas:
            m = re.match(r";\s*zona\s+(\d+),(\d+)\.\.(\d+),(\d+)\s+\S+(.*)", l)
            if m:
                n = re.search(r"\s(?:nombre|id)=(\w+)", m.group(5))
                nombre = n.group(1) if n else ""
                self._rects.append((tuple(int(v) for v in m.groups()[:4]), nombre))
                if nombre:
                    self.zonas.add(nombre)
                    r = re.search(r"\s(?:rotulo|titulo)=(\S+)", m.group(5))
                    if r:
                        self.rotulos[nombre] = r.group(1).replace("_", " ")
            m = re.match(r";\s*pieza\s+(\w+)\s+(\w+)\s+(\d+)\s*,?\s*(\d+)(.*)", l)
            if m:
                self.piezas[m.group(1)] = (m.group(2), int(m.group(3)), int(m.group(4)))
                cat = re.match(r"(cats?\d+)_", m.group(1))
                if cat and cabecera:
                    titulos.setdefault(cat.group(1), cabecera)
                flags_pieza[m.group(1)] = re.findall(r"\b(?:abierto|flag)=([\w.]+)", m.group(5))
                if m.group(2) in ("puerta", "reja"):
                    puertas.add((int(m.group(3)), int(m.group(4))))
            m = re.match(r";\s*puzle\s+\S+\s+(.*)", l)
            if m:
                puzles_mapa.append(m.group(1))
            if re.match(r";\s*-{3,}", l):
                m = re.match(r";\s*-{3,}\s*(.+?)\s*\(g[a-z]_\w+\)", l)
                cabecera = m.group(1).capitalize() if m else ""
        if not self.zonas:
            self._islas(nivel, letras, puertas, titulos)
        # Qué cierra cada sala: el `abierto=`/`flag=` de sus piezas y los `flag.poner` de los `; puzle` que disparan ellas. Sin nada de eso, no hay forma de saber si se hizo.
        con_cierre = set()
        for i, flags in flags_pieza.items():
            s = self.sala_de_pieza(i)
            if s:
                self.cierres[s] |= set(flags)
                if flags or self.piezas[i][0] in ("cofre", "puerta"):
                    con_cierre.add(s)
        for p in puzles_mapa:
            for i in re.findall(r"\b(\w+)\.\w+", p.split("hace=")[0]):
                s = self.sala_de_pieza(i)
                if s:
                    self.cierres[s] |= set(re.findall(r"flag\.poner\(([\w.]+)\)", p))
                    con_cierre.add(s)
        if self.zonas:
            candidatas = {z for z in self.zonas if z.startswith("pz_")}
        else:      # en las islas, las salas de plantilla; las que tienen vigía son de combate
            candidatas = set(self.sala_de_cat.values()) - {self.sala_de_pieza(i) for i, p in self.piezas.items() if p[0] == "vigia"}
        self.puzles = candidatas & con_cierre

    def _islas(self, nivel, letras, puertas, titulos):
        def muro(x, y):
            return y < 0 or y >= len(letras) or x < 0 or x >= len(letras[y]) or letras[y][x] == "#"
        libres = {(x, y) for y, fila in enumerate(letras) for x, c in enumerate(fila)
            if c not in "#R" and (x, y) not in puertas and not (muro(x - 1, y) and muro(x + 1, y)) and not (muro(x, y - 1) and muro(x, y + 1))}
        islas = []
        while libres:
            pila = [libres.pop()]
            isla = set(pila)
            while pila:
                x, y = pila.pop()
                for d in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if d in libres:
                        libres.remove(d)
                        isla.add(d)
                        pila.append(d)
            if len(isla) > 3:
                islas.append(isla)
        claves = []
        for isla in islas:
            cats = collections.Counter()
            for i, (_, x, y) in self.piezas.items():
                m = re.match(r"(cats?\d+)_", i)
                if m and (x, y) in isla:
                    cats[m.group(1)] += 1
            claves.append(cats.most_common(1)[0][0] if cats else "")
        for isla, cat in zip(islas, claves):
            if cat:
                plantilla = plantilla_en_mapa(nivel, cat)
                nombre = titulos.get(cat) or ("pz_" + plantilla if plantilla else "sala " + cat)
                self.sala_de_cat[cat] = nombre
            else:
                nombre = "pasillos y galería" if any(claves) else self.visible
            for c in isla:
                self.celda_sala[c] = nombre

    def etiqueta(self, sala):
        return "%s (%s)" % (sala, self.rotulos[sala]) if sala in self.rotulos else sala

    def sala(self, e):
        """La sala de un evento con `celda` o `zona`. None = no se sabe (una casilla de paso: se sigue en la de antes)."""
        if self.zonas:
            z = e.get("zona", "")
            return z if z in self.zonas else "pasillos"
        c = e.get("celda")
        if not c:
            return None
        return self.celda_sala.get((c[0], c[1])) if self.celda_sala else self.visible      # sin plano: el nivel entero

    def es_pasillo(self, sala):
        return sala.startswith("pasillos")

    def sala_de_pieza(self, pieza):
        """La sala donde está una pieza del mapa (para saber qué sala cerró un `puzle_logro`)."""
        p = self.piezas.get(pieza)
        if p is None:
            return None
        if not self.zonas:      # por su prefijo: el cofre suele estar en un nicho tras su reja, fuera de la isla
            cat = re.match(r"(cats?\d+)_", pieza)
            return self.sala_de_cat.get(cat.group(1) if cat else "") or self.celda_sala.get((p[1], p[2]))
        for (x0, y0, x1, y1), nombre in reversed(self._rects):      # manda la última zona declarada, como en Zonas3D
            if x0 <= p[1] <= x1 and y0 <= p[2] <= y1:
                return nombre or None
        return None


def salas_del_tramo(t, plano):
    """(salas, orden de visitas). Cada sala: segundos, casts, segundos dentro hasta el primer cast (None = ninguno), intentos, muertes, reapariciones,
    combates repuestos y retrocesos. El tiempo entre dos `pos` es de la sala de la primera (incluye libro y pausa)."""
    salas = {}
    def de(n):
        return salas.setdefault(n, {"seg": 0.0, "casts": 0, "primero": None, "intentos": 0, "muertes": 0, "reintentos": 0, "repuestos": 0, "vueltas": 0})
    ev = antes_de_cargar(t["ev"])
    if not any(e.get("evento") == "pos" for e in ev):
        return {}, []
    actual, desde, muerte_en, anterior_t = None, None, None, t["info"].get("t", ev[0].get("t", 0))
    orden = []      # [sala, segundos] sin pasillos
    def cerrar_hasta(hasta):
        nonlocal anterior_t
        if actual is not None and hasta > anterior_t:
            de(actual)["seg"] += hasta - anterior_t
            if orden and orden[-1][0] == actual:
                orden[-1][1] += hasta - anterior_t
            anterior_t = hasta
    for e in ev:
        k = e.get("evento")
        if k == "pos" or (plano.zonas and k in ("cast",)):
            s = plano.sala(e)
            if s is not None and s != actual:
                if actual is None:
                    actual = s
                    de(s)
                    if not plano.es_pasillo(s):
                        orden.append([s, 0.0])
                    cerrar_hasta(e["t"])
                else:
                    cerrar_hasta(e["t"])
                    actual = s
                    de(s)
                    if not plano.es_pasillo(s) and (not orden or orden[-1][0] != s):
                        orden.append([s, 0.0])
        if k == "transicion":
            cerrar_hasta(e["t"])
            break
        if actual is None:
            continue
        if k in INTENTOS:
            de(actual)["intentos"] += 1
        if k == "cast":
            d = de(actual)
            d["casts"] += 1
            if d["primero"] is None:
                d["primero"] = d["seg"] + max(e["t"] - anterior_t, 0.0)
        elif k == "muerte":
            muerte_en = actual
            de(actual)["muertes"] += 1
        elif k == "reaparece":
            de(muerte_en or actual)["reintentos"] += 1
        elif k == "encuentro_reiniciado":
            de(muerte_en or actual)["repuestos"] += 1
    else:
        cerrar_hasta(ev[-1]["t"])
    vistas, previa = set(), None
    for s, seg in orden:
        if seg < VISITA_MIN_S or s == previa:
            continue
        if s in vistas:
            de(s)["vueltas"] += 1
        vistas.add(s)
        previa = s
    return salas, orden


def resueltas_en(filas, ev, plano):
    """Las salas (con el nombre del plano) que un `puzle_logro` cerró."""
    logros = {(e.get("pieza"), e.get("senal")): e for e in ev if e.get("evento") == "puzle_logro"}
    out = set()
    for f in filas:
        e = logros.get((f["pieza"], f["senal"]), {})
        s = plano.sala_de_pieza(f["pieza"])
        if s is None and str(e.get("sala", "")) in plano.zonas:
            s = e["sala"]
        out.add(s or f["sala"])
    return out


def por_niveles(ev, carpeta=MAPAS):
    """{nivel: cifras de todas sus visitas juntas}, en el orden en que se pisaron."""
    vueltas, subs, visibles = datos_de_niveles()
    out, planos, permitidas = {}, {}, set()
    lista = tramos(ev)
    for n, t in enumerate(lista):
        nivel = t["nivel"]
        if nivel not in planos:
            planos[nivel] = Plano(nivel, visibles.get(nivel, nivel.replace("_", " ")), carpeta)
        plano = planos[nivel]
        info = t["info"]
        d = out.setdefault(nivel, {"seg": 0.0, "muertes": 0, "dano": 0.0, "hechizos": 0, "libro": 0.0, "paginas": 0, "con_libro": False,
            "salas": {}, "resueltas": set(), "cofres": None, "ya": None, "abiertos": set(), "retrocesos_nivel": 0, "recargas": 0,
            "commit": "", "plano": plano})
        e_t = antes_de_cargar(t["ev"])
        if e_t:
            d["seg"] += max(e_t[-1].get("t", 0) - info.get("t", e_t[0].get("t", 0)), 0.0)
        d["commit"] = d["commit"] or info.get("version", "")
        d["con_libro"] = d["con_libro"] or "version" in info
        if d["cofres"] is None and "cofres" in info:
            d["cofres"], d["ya"] = set(info["cofres"]), set(info.get("cofres_abiertos", []))
        for e in e_t:
            k = e.get("evento")
            if k == "muerte":
                d["muertes"] += 1
            elif k == "dano_jugador":
                d["dano"] += float(e.get("cantidad", 0))
            elif k == "cast":
                d["hechizos"] += 1
            elif k == "libro":
                d["libro"] += float(e.get("segundos", 0))
                d["paginas"] += int(e.get("paginas", 0))
                d["con_libro"] = True
            elif k == "flag" and e.get("valor") not in (False, None):
                d["abiertos"].add(e.get("nombre"))
            elif k == "cofre_abierto":
                d["abiertos"].add(e.get("cofre"))
            elif k == "transicion":
                a, desde = e.get("a"), e.get("de")
                pisados = {x["nivel"] for x in lista[:n + 1]}
                if a in pisados and subs.get(a, a) != subs.get(desde, desde):
                    if (desde, a) in vueltas and (desde, a) not in permitidas:
                        permitidas.add((desde, a))      # la vuelta que pide la ruta, una vez
                    else:
                        out[a]["retrocesos_nivel"] += 1
        salas, _ = salas_del_tramo(t, plano)
        for s, v in salas.items():
            acc = d["salas"].get(s)
            if acc is None:
                d["salas"][s] = dict(v)
                continue
            if acc["primero"] is None and v["primero"] is not None:
                acc["primero"] = acc["seg"] + v["primero"]
            for c in ("seg", "casts", "intentos", "muertes", "reintentos", "repuestos", "vueltas"):
                acc[c] += v[c]
        filas = salas_resueltas(t["ev"])[0]
        d["resueltas"] |= resueltas_en(filas, t["ev"], plano)
        # Cargar o reiniciar: un `inicio_partida` al final del tramo y el mismo nivel a continuación.
        if n + 1 < len(lista) and lista[n + 1]["nivel"] == nivel and len(e_t) < len(t["ev"]):
            d["recargas"] += 1
    for nivel, d in out.items():
        plano = d["plano"]
        d["resueltas"] |= {sala for sala, flags in plano.cierres.items() if sala in plano.puzles and flags & d["abiertos"]}
        if plano.puzles:      # solo salas de puzle: una puerta suelta de un pasillo no es otra sala
            d["resueltas"] &= plano.puzles
        d["abandonadas"] = sorted(s for s, v in d["salas"].items() if s in d["plano"].puzles and v["intentos"] and s not in d["resueltas"])
        d["reintentos"] = sum(v["reintentos"] for v in d["salas"].values()) + d["recargas"]
        d["retrocesos"] = sum(v["vueltas"] for v in d["salas"].values()) + d["retrocesos_nivel"]
        if d["cofres"] is not None:
            d["cofres_abiertos"] = len((d["abiertos"] & d["cofres"]) - d["ya"])
            d["cofres_ignorados"] = len(d["cofres"] - d["ya"] - d["abiertos"])
        else:      # registro viejo: lo abierto sale de las flags que el mapa dice que son de cofre; lo ignorado no se puede saber
            del_mapa = flags_de_cofre(nivel, carpeta)
            d["cofres_abiertos"] = len(d["abiertos"] & del_mapa) if del_mapa else NO_SE
            d["cofres_ignorados"] = NO_SE
    return out


def flags_de_cofre(nivel, carpeta=MAPAS):
    ruta = os.path.join(carpeta, nivel + ".txt")
    if not re.fullmatch(r"\w+", nivel) or not os.path.isfile(ruta):
        return set()
    with open(ruta, encoding="utf-8") as f:
        return set(re.findall(r"^;\s*pieza\s+\S+\s+cofre\s.*?\babierto=([\w.]+)", f.read(), re.M))


def tabla_de_salas(d):
    L = ["| Sala | Tiempo | Primer intento | Hechizos | Reintentos | Vueltas | Puzle |", "|---|---|---|---|---|---|---|"]
    for s, v in sorted(d["salas"].items(), key=lambda kv: -kv[1]["seg"]):
        puzle = "resuelto" if s in d["resueltas"] else ("**abandonado**" if s in d["abandonadas"] else ("sin intentar" if s in d["plano"].puzles else "—"))
        rein = str(v["reintentos"]) + (" (%d combates repuestos)" % v["repuestos"] if v["repuestos"] else "")
        L.append("| %s | %s | %s | %d | %s | %d | %s |" % (d["plano"].etiqueta(s), mmss(v["seg"]), mmss(v["primero"]) if v["primero"] is not None else "—",
            v["casts"], rein, v["vueltas"], puzle))
    return L


def resumen_por_nivel(niveles):
    L = ["## Salas, cofres y libro por nivel", "",
        "Sala: sale de la casilla apuntada cada 2 s de juego (±2 s). «Primer intento»: tiempo dentro de la sala hasta el primer hechizo lanzado allí; no cuenta empujar ni el golpe F.",
        "«Reintentos»: reapariciones tras morir; las cargas y reinicios del nivel van aparte en la línea del nivel.", ""]
    for nivel, d in niveles.items():
        L.append("### %s (%s)" % (nivel, mmss(d["seg"])))
        L.append("- Cofres: abiertos %s · ignorados %s%s" % (d["cofres_abiertos"], d["cofres_ignorados"],
            "" if d["cofres"] is None else " · del nivel %d, ya abiertos al entrar %d" % (len(d["cofres"]), len(d["ya"]))))
        L.append("- Libro: " + ("%s abierto, %d páginas cambiadas" % (mmss(d["libro"]), d["paginas"]) if d["con_libro"] else NO_SE))
        L.append("- Retrocesos: %d a salas y %d al nivel · cargas o reinicios: %d" % (d["retrocesos"] - d["retrocesos_nivel"], d["retrocesos_nivel"], d["recargas"]))
        if d["abandonadas"]:
            L.append("- **Puzles abandonados**: " + ", ".join(d["plano"].etiqueta(s) for s in d["abandonadas"]))
        if d["salas"]:
            L += [""] + tabla_de_salas(d)
        L.append("")
    return L


def filas_historial(nombre, niveles):
    partida = nombre.replace(".jsonl", "")
    m = re.match(r"run_(\d{4}-\d\d-\d\d)T(\d\d)-(\d\d)", partida)
    fecha = "%s %s:%s" % m.groups() if m else ""
    return [dict(zip(COLUMNAS, [partida, fecha, d["commit"], nivel, round(d["seg"]), d["muertes"], round(d["dano"]), d["hechizos"],
        round(d["libro"]) if d["con_libro"] else NO_SE, len(d["resueltas"]), len(d["abandonadas"]), d["reintentos"],
        d["cofres_abiertos"], d["cofres_ignorados"], d["retrocesos"]])) for nivel, d in niveles.items()]


def guardar_historial(ruta, filas):
    """Una fila por nivel y partida; volver a pasar una partida sustituye sus filas. `;` y BOM para el Excel en español."""
    nuevas = {f["partida"] for f in filas}
    viejas = []
    if os.path.isfile(ruta):
        with open(ruta, encoding="utf-8-sig", newline="") as f:
            viejas = [r for r in csv.DictReader(f, delimiter=";") if r.get("partida") not in nuevas]
    with open(ruta, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNAS, delimiter=";", extrasaction="ignore", restval="")
        w.writeheader()
        w.writerows(sorted(viejas + filas, key=lambda r: r["partida"]))


def causa_muro(e):
    """«haz de fuego», «barril (f6_grande)»… del evento `muro_roto` (31/12/2026, MS-858)."""
    por = e.get("por", "?")
    if por == "hechizo":
        forma = forma_de(e.get("glifos")) if e.get("glifos") else (e.get("forma") or "toque")
        por = "%s de %s" % (forma, e.get("elemento") or "?")
    elif por == "trampa" and e.get("forma"):
        por = "trampa (%s)" % e["forma"]
    elif e.get("causante_id"):
        por = "%s (%s)" % (por.replace("_", " "), e["causante_id"])
    else:
        por = por.replace("_", " ")
    return por + (", choque térmico" if e.get("choque_termico") else "")


def lineas_muros_palancas(ev):
    """Qué rompió cada muro agrietado y las palancas usadas. Los registros anteriores al 31/12/2026 no traen estos eventos: no sale nada."""
    L = []
    muros = [e for e in ev if e.get("evento") == "muro_roto"]
    if muros:
        L.append("- Muros rotos (%d): %s" % (len(muros), " · ".join("%s %s %s con %s" % (mmss(e.get("t", 0)),
            str(e.get("tipo", "muro")).replace("_", " "), e.get("id") or e.get("celda"), causa_muro(e)) for e in muros[:20])))
    usos = [e for e in ev if e.get("evento") == "palanca_usada"]
    suyos = [e for e in usos if e.get("jugadora")]
    if suyos:
        c = collections.Counter(str(e.get("id") or e.get("celda")) for e in suyos)
        L.append("- Palancas usadas con E (%d): %s" % (len(suyos), " · ".join("%s ×%d" % kv for kv in c.most_common(10))))
    if len(usos) > len(suyos):
        L.append("- Palancas movidas sin la jugadora: %d" % (len(usos) - len(suyos)))
    return L


def resumen_tramo(t):
    ev = t["ev"]
    info = t["info"]
    L = []
    reloj = [e.get("t", 0) for e in antes_de_cargar(ev)] or [0]      # 30/12/2026: al cargar, el reloj vuelve a 0 y el tramo salía con duración negativa
    t0, t1 = reloj[0], reloj[-1]
    L.append("## %s  (%s, de %s a %s)" % (t["nivel"], mmss(t1 - t0), mmss(t0), mmss(t1)))
    if info:
        L.append("- Entra con: sellos %s · glifos %s · %s huecos · %s páginas" % (
            ", ".join(info.get("sellos", [])), ", ".join(info.get("glifos", [])), info.get("huecos"), info.get("paginas")))
    zonas = collections.Counter()
    for e in ev:
        if e.get("evento") == "zona" and e.get("anterior"):
            zonas[e["anterior"]] += float(e.get("segundos", 0))
    if zonas and not any(e.get("evento") == "pos" for e in ev):      # con recorrido, el tiempo va por sala más abajo
        L.append("- Tiempo por zona: " + " · ".join("%s %s" % (z, mmss(s)) for z, s in zonas.most_common(12)))
    flags = [e for e in ev if e.get("evento") == "flag" and e.get("valor") not in (False, None)]
    if flags:
        L.append("- Consigue (flags): " + " · ".join("%s %s" % (mmss(e["t"]), e["nombre"]) for e in flags[:40]))
    casts = [e for e in ev if e.get("evento") == "cast"]
    formas = collections.Counter(hechizo(e.get("elemento", "?"), e.get("glifos", [])) for e in casts)
    if formas:
        L.append("- Formas usadas · " + " · ".join("%s ×%d" % kv for kv in formas.most_common()))
        base, apoyo = totales_de_forma(casts)
        L.append("- Por forma base: " + " · ".join("%s ×%d" % kv for kv in base.most_common()))
        if apoyo:
            L.append("- Por apoyo: " + " · ".join("%s ×%d" % kv for kv in apoyo.most_common()))
    haz = haz_sostenido(ev)
    if haz:
        L.append(linea_haz(haz))
    for (obj, elemento, fase), n in sorted(impactos(ev, t["nivel"]).items()):
        L.append("- Sin reacción · %s · %s · %s · %d" % (obj, elemento, fase, n))
    rec = collections.Counter(receta(e) for e in casts)
    if rec:
        L.append("- Hechizos (%d): %s" % (len(casts), " · ".join("%s ×%d" % kv for kv in rec.most_common(12))))
    bloq = sum(1 for e in ev if e.get("evento") == "cast_bloqueado")
    canc = collections.Counter(e.get("motivo", "?") for e in ev if e.get("evento") == "cast_cancelado")
    if bloq:
        L.append("- Intentos con la página recargando: %d" % bloq)
    if canc and casts:
        # `cast_cancelado` = cortar el cierre del libro DESPUÉS del disparo (moverse, rodar, otra página): no es un hechizo perdido.
        L.append("- Corta el cierre del libro tras disparar: %d de %d (%s)" % (sum(canc.values()), len(casts), ", ".join("%s %d" % kv for kv in canc.most_common())))
    sin_tinta = sum(1 for e in ev if e.get("evento") in ("sin_tinta", "tinta_insuficiente"))
    if sin_tinta:
        L.append("- Sin tinta: %d veces" % sin_tinta)
    dano = collections.Counter()
    for e in ev:
        if e.get("evento") == "dano_jugador":
            dano[e.get("de") or "(sin enemigo cerca)"] += float(e.get("cantidad", 0))
    if dano:
        L.append("- Daño recibido: " + " · ".join("%s %d" % (k, v) for k, v in dano.most_common(8)))
    guardia = sum(1 for e in ev if e.get("evento") == "guardia_para")
    if guardia or dano:
        L.append("- Golpes parados con la guardia: %d" % guardia)
    muertes = [e for e in ev if e.get("evento") == "muerte"]
    if muertes:
        L.append("- Muertes: " + " · ".join("%s en %s (%s)" % (mmss(e["t"]), e.get("celda"), e.get("zona", "")) for e in muertes))
    caidos = enemigos_caidos(ev)
    if caidos:
        L.append("- Enemigos caídos: " + " · ".join("%s ×%d" % kv for kv in caidos.most_common(10)))
    L += lineas_muros_palancas(ev)
    golpes = golpes_por_enemigo(ev)
    if golpes:
        L += ["", "### Hechizo × enemigo (golpes que llegan)", ""] + tabla_golpes(golpes) + [""]
    for a in atascos(ev):
        L.append("- **Atasco**: %s en %s (casilla %s), %s sin conseguir nada" % (mmss(a["t0"]), a["zona"], a["celda"], mmss(a["dura"])))
    for r in repeticiones(ev):
        L.append("- **Repetición**: %s en %s, %s ×%d en un minuto sin cambio de progreso registrado" % (mmss(r["t0"]), r["zona"], r["receta"], r["n"]))
    err = sum(1 for e in ev if e.get("evento") == "consola" and e.get("tipo") == "error")
    if err:
        L.append("- Errores en consola: %d" % err)
    filas, combate = salas_resueltas(ev)
    if combate:
        L.append("- Salas de combate limpias: %d" % len(combate))
    if filas:
        L += ["", "### Cómo se resolvieron los puzles (idea PROBABLE, con lo ocurrido justo antes)", ""] + tabla_salas(filas)
    return L


def main():
    args = sys.argv[1:]
    if "--lista" in args:
        for p in partidas()[-20:]:
            ev = leer(p)
            dur = ev[-1].get("t", 0) if ev else 0
            niveles = [e.get("nivel") for e in ev if e.get("evento") == "nivel_info"]
            print("%s  %s  %s" % (os.path.basename(p), mmss(dur), ", ".join(n for n in niveles if n)))
        return
    p = args[0] if args else ultima_jugada()
    if not p or not os.path.exists(p):
        print("No hay partidas con recorrido en", CARPETA)
        return
    ev = leer(p)
    L = ["# Métricas de %s" % os.path.basename(p), ""]
    L += tabla_transiciones(ev)
    por_nivel = {}
    for t in tramos(ev):
        L += resumen_tramo(t) + [""]
        filas = salas_resueltas(t["ev"])[0]
        if filas:
            por_nivel.setdefault(t["nivel"], []).extend(filas)
    niveles = por_niveles(ev)
    L += resumen_por_nivel(niveles)
    golpes = golpes_por_enemigo(ev)
    if golpes:
        L += ["## Hechizo × enemigo, toda la partida", ""] + tabla_golpes(golpes) + [""]
    if por_nivel:
        L += ["## Puzles por nivel", "", "En cada columna, en cuántas salas intervino; entre paréntesis, en cuántas bastó por sí sola. Andar empujando una roca solo se sabe si acaba en una placa.", ""] + tabla_niveles(por_nivel)
    elif not any(e.get("evento") == "puzle_logro" for e in ev):
        L += ["## Puzles por nivel", "", "Sin `puzle_logro` en este registro: o es anterior al 22/12/2026 o no se resolvió ningún puzle. No se sabe cómo se resolvió nada; solo quedan las flags de arriba."]
    txt = "\n".join(L)
    os.makedirs(SALIDA, exist_ok=True)
    destino = os.path.join(SALIDA, os.path.basename(p).replace(".jsonl", ".md"))
    with open(destino, "w", encoding="utf-8") as f:
        f.write(txt)
    historial = os.path.join(SALIDA, "historial.csv")
    try:
        guardar_historial(historial, filas_historial(os.path.basename(p), niveles))
    except PermissionError:
        print("No se ha podido escribir %s: ciérralo en Excel y vuelve a pasar la partida." % historial, file=sys.stderr)
    sys.stdout.reconfigure(encoding="utf-8")
    print(txt)
    print("\nEscrito en", destino)


if __name__ == "__main__":
    main()
