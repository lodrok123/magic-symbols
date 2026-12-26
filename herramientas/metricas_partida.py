"""Métricas de una partida (17/12/2026, Pablo: «añade métricas en el nivel para ver mis acciones; si revisándolas ves alguna cosa, pregúntame»).

Lee un diario de PlayLog (user://playtest_logs/run_*.jsonl) y escribe un resumen por nivel:
tiempos por zona, flags conseguidas (cofres, puzles, jefes) y cuándo, hechizos por receta, fallos al lanzar,
daño recibido y de quién, muertes, enemigos caídos y los ATASCOS (ratos largos en poco sitio sin conseguir nada,
o la misma receta lanzada muchas veces seguidas sin resultado).
22/12/2026 (playtest, regla 3): y CÓMO se resolvió cada sala de puzle (evento `puzle_logro`), con una tabla final por nivel. La idea es PROBABLE:
sale de lo que pasó en los PREVIO_S segundos anteriores, y esos hechos van al lado. Se compara con las «; prueba solucion» de la plantilla de la sala.

    python herramientas/metricas_partida.py                 # la última partida jugada (con recorrido)
    python herramientas/metricas_partida.py <run.jsonl>     # una concreta
    python herramientas/metricas_partida.py --lista         # las últimas partidas con su duración

Escribe el resumen en Documents/magic-symbols/metricas/<run>.md y lo imprime.
"""
import collections
import glob
import json
import os
import re
import sys

CARPETA = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Magic_Symbols", "playtest_logs")
SALIDA = os.path.join(os.path.expanduser("~"), "Documents", "magic-symbols", "metricas")
ATASCO_S = 60.0          # segundos en poco sitio sin ninguna flag nueva
ATASCO_RADIO = 5         # casillas
REPITE_N = 6             # la misma receta tantas veces...
REPITE_S = 60.0          # ...en tantos segundos, en la misma zona, sin flag
PREVIO_S = 15.0          # 22/12/2026: segundos anteriores a un `puzle_logro` que se miran para suponer cómo se resolvió
MARGEN_S = 0.1           # lo que se apunta en el mismo fotograma que el logro puede ir justo detrás
CATALOGO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "generador_mapas", "catalogo")
MAPAS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "mundo", "datos_nivel", "mapas")
GLIFOS = {"linea_x": "haz", "linea": "haz", "linea_z": "muro"}      # ᛁ es dos glifos según la orientación (Grimorio, 10/12)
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
    combate_t = [e["t"] for e in ev if e.get("evento") in ("golpe_goblin", "limo_golpe", "goblin_muere", "elemental_golpe", "limo_absorbe")]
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


def forma_de(glifos):
    """La forma que manda en un hechizo (haz, muro, flecha, rebote…). Sin glifos, toque."""
    g = [GLIFOS.get(x, x) for x in glifos or []]
    if g.count("muro") and g.count("muro") >= g.count("haz") and "suelo" not in g:
        return "muro"
    if "haz" in g and "flecha" not in g:
        return "haz"
    for f in ("suelo", "rebote", "buscar", "perforar", "retorno", "flecha", "raido"):
        if f in g:
            return f
    return g[0] if g else "toque"


def hechizo(elemento, glifos):
    return "%s de %s" % (forma_de(glifos), elemento)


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
            m = re.match(r";\s*(?:pieza|puzle)\s+%s_.*\.(gs_\w+)\." % re.escape(prefijo), linea)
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


def declaradas_de(sala, carpeta=CATALOGO):
    """Las soluciones que declara la plantilla de una sala `pz_<plantilla>`, como conjuntos de acciones. None = no se sabe (sin plantilla o sin soluciones)."""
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


def en_plantilla(acciones, sala, carpeta=CATALOGO):
    dec = declaradas_de(sala, carpeta)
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
            "idea": " + ".join(sorted(acciones) + sorted(mundo)) or "sin causa apuntada", "hechos": hechos, "dec": en_plantilla(acciones, sala, carpeta)})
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


def resumen_tramo(t):
    ev = t["ev"]
    info = t["info"]
    L = []
    t0, t1 = ev[0].get("t", 0), ev[-1].get("t", 0)
    L.append("## %s  (%s, de %s a %s)" % (t["nivel"], mmss(t1 - t0), mmss(t0), mmss(t1)))
    if info:
        L.append("- Entra con: sellos %s · glifos %s · %s huecos · %s páginas" % (
            ", ".join(info.get("sellos", [])), ", ".join(info.get("glifos", [])), info.get("huecos"), info.get("paginas")))
    zonas = collections.Counter()
    for e in ev:
        if e.get("evento") == "zona" and e.get("anterior"):
            zonas[e["anterior"]] += float(e.get("segundos", 0))
    if zonas:
        L.append("- Tiempo por zona: " + " · ".join("%s %s" % (z, mmss(s)) for z, s in zonas.most_common(12)))
    flags = [e for e in ev if e.get("evento") == "flag" and e.get("valor") not in (False, None)]
    if flags:
        L.append("- Consigue (flags): " + " · ".join("%s %s" % (mmss(e["t"]), e["nombre"]) for e in flags[:40]))
    casts = [e for e in ev if e.get("evento") == "cast"]
    formas = collections.Counter(hechizo(e.get("elemento", "?"), e.get("glifos", [])) for e in casts)
    if formas:
        L.append("- Formas usadas · " + " · ".join("%s ×%d" % kv for kv in formas.most_common()))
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
    caidos = collections.Counter(e.get("nombre", "?") for e in ev if e.get("evento") == "goblin_muere")
    if caidos:
        L.append("- Enemigos caídos: " + " · ".join("%s ×%d" % kv for kv in caidos.most_common(10)))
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
    if por_nivel:
        L += ["## Puzles por nivel", "", "En cada columna, en cuántas salas intervino; entre paréntesis, en cuántas bastó por sí sola. Andar empujando una roca solo se sabe si acaba en una placa.", ""] + tabla_niveles(por_nivel)
    elif not any(e.get("evento") == "puzle_logro" for e in ev):
        L += ["## Puzles por nivel", "", "Sin `puzle_logro` en este registro: o es anterior al 22/12/2026 o no se resolvió ningún puzle. No se sabe cómo se resolvió nada; solo quedan las flags de arriba."]
    txt = "\n".join(L)
    os.makedirs(SALIDA, exist_ok=True)
    destino = os.path.join(SALIDA, os.path.basename(p).replace(".jsonl", ".md"))
    with open(destino, "w", encoding="utf-8") as f:
        f.write(txt)
    sys.stdout.reconfigure(encoding="utf-8")
    print(txt)
    print("\nEscrito en", destino)


if __name__ == "__main__":
    main()
