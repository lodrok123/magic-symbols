"""Métricas de una partida (17/12/2026, Pablo: «añade métricas en el nivel para ver mis acciones; si revisándolas ves alguna cosa, pregúntame»).

Lee un diario de PlayLog (user://playtest_logs/run_*.jsonl) y escribe un resumen por nivel:
tiempos por zona, flags conseguidas (cofres, puzles, jefes) y cuándo, hechizos por receta, fallos al lanzar,
daño recibido y de quién, muertes, enemigos caídos y los ATASCOS (ratos largos en poco sitio sin conseguir nada,
o la misma receta lanzada muchas veces seguidas sin resultado).

    python herramientas/metricas_partida.py                 # la última partida jugada (con recorrido)
    python herramientas/metricas_partida.py <run.jsonl>     # una concreta
    python herramientas/metricas_partida.py --lista         # las últimas partidas con su duración

Escribe el resumen en Documents/magic-symbols/metricas/<run>.md y lo imprime.
"""
import collections
import glob
import json
import os
import sys

CARPETA = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Magic_Symbols", "playtest_logs")
SALIDA = os.path.join(os.path.expanduser("~"), "Documents", "magic-symbols", "metricas")
ATASCO_S = 60.0          # segundos en poco sitio sin ninguna flag nueva
ATASCO_RADIO = 5         # casillas
REPITE_N = 6             # la misma receta tantas veces...
REPITE_S = 60.0          # ...en tantos segundos, en la misma zona, sin flag
PREVIO_S = 15.0          # 22/12/2026: segundos anteriores a un `puzle_logro` que se miran para suponer cómo se resolvió
# 22/12/2026: forma de un hechizo según sus glifos (el primero que aparezca); sin ninguno = toque.
FORMAS = ("haz", "muro", "raido", "flecha", "rebote", "buscar", "perforar", "retorno")
# Sucesos que apunta el propio juego: «se empujó/rodó algo» y «el mundo hizo algo».
EVENTOS_EMPUJAR = ("roca_cae", "roca_rellena_sima", "barril_rueda", "columna_puente_sima")
EVENTOS_MUNDO = ("barril_explota", "mamoa_agrietada", "verraco_agrieta", "coca_muro", "coca_rompe_losas", "ascensor_sube", "ascensor_arriba", "ascensor_abajo")
EVENTOS_LANZAR = ("cogible_lanzar", "cogible_impacto")
EVENTOS_F = ("cogible_coger", "cogible_soltar", "gesto")        # F = coger/soltar/abrir: lo único que el diario apunta de la tecla de usar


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


def forma_de(e):
    """Forma de un `cast`: el primer glifo de FORMAS que lleve; si no, el nombre de forma que apunta el juego (x_mano…); sin glifos, toque."""
    g = e.get("glifos", []) or []
    for f in FORMAS:
        if f in g:
            return f
    return str(e.get("forma", "")) or "toque"


def hechos_previos(ev, t_logro):
    """Lo ocurrido en los PREVIO_S segundos antes de un logro: listas de eventos por clase."""
    h = {"casts": [], "empujar": [], "mundo": [], "lanzar": [], "f": [], "objetos": []}
    for e in ev:
        t = e.get("t", 0)
        if t > t_logro or t < t_logro - PREVIO_S:
            continue
        k = e.get("evento")
        if k == "cast":
            h["casts"].append(e)
        elif k in EVENTOS_EMPUJAR:
            h["empujar"].append(e)
        elif k in EVENTOS_MUNDO:
            h["mundo"].append(e)
        elif k in EVENTOS_LANZAR:
            h["lanzar"].append(e)
        elif k in EVENTOS_F:
            h["f"].append(e)
        elif k == "golpe_objeto" and e.get("reacciona"):
            h["objetos"].append(e)
    return h


def idea_probable(h):
    """(forma, texto) de la idea PROBABLE: una suposición con lo ocurrido justo antes; los hechos van al lado."""
    mundo = [e.get("evento") for e in h["mundo"]]
    if "barril_explota" in mundo:
        return "mundo", "explosión de un barril"
    if h["empujar"]:
        return "empujar", "empujar/rodar " + ", ".join(sorted({e.get("evento", "") for e in h["empujar"]}))
    if mundo:
        return "mundo", "cambio del mundo (" + ", ".join(sorted(set(mundo))) + ")"
    if h["casts"]:
        recs = sorted({(forma_de(c), c.get("elemento", "?")) for c in h["casts"]})
        if len(recs) == 1:
            return recs[0][0], "%s de %s" % recs[0]
        return "combinada", " + ".join("%s de %s" % r for r in recs)
    if h["lanzar"]:
        return "lanzar", "cosa lanzada"
    if h["f"]:
        return "F", "usar/coger (F)"
    return "ninguna", "sin causa visible (pasar o estado del mundo)"


def texto_hechos(h):
    p = []
    if h["casts"]:
        p.append("hechizos " + ", ".join("%s+%s" % (c.get("elemento", "?"), "+".join(c.get("glifos", [])) or "toque") for c in h["casts"][-4:]))
    if h["empujar"]:
        p.append("empujó %d" % len(h["empujar"]))
    if h["mundo"]:
        p.append("mundo " + ", ".join(sorted({e.get("evento", "") for e in h["mundo"]})))
    if h["lanzar"]:
        p.append("lanzó %d" % sum(1 for e in h["lanzar"] if e.get("evento") == "cogible_lanzar"))
    if h["f"]:
        p.append("F %d" % len(h["f"]))
    if h["objetos"]:
        p.append("tocó " + ", ".join(sorted({str(e.get("objeto", "?")) for e in h["objetos"]})[:3]))
    return "; ".join(p) or "nada registrado"


def tabla_logros(ev, declaradas=None):
    """Tabla del nivel con cada `puzle_logro` (los repetidos del mismo fotograma no cuentan) y una línea de totales.
    Registros viejos, sin el evento: devuelve [] y quien llama lo dice."""
    logros = [e for e in ev if e.get("evento") == "puzle_logro" and not e.get("repetido")]
    if not logros:
        return []
    declaradas = declaradas or {}
    filas = []
    formas = collections.Counter()
    ideas = set()
    tot = {"F": 0, "empujar": 0, "mundo": 0}
    for e in logros:
        h = hechos_previos(ev, e.get("t", 0))
        forma, idea = idea_probable(h)
        formas[forma] += 1
        ideas.add(idea)
        tot["F"] += len(h["f"])
        tot["empujar"] += len(h["empujar"])
        tot["mundo"] += len(h["mundo"])
        pieza = e.get("pieza", "") or "(sin pieza)"
        if pieza in declaradas:
            dec = "sí" if idea in declaradas[pieza] else "NO (no estaba declarada)"
        else:
            dec = "no se sabe"
        filas.append("| %s | %s | %s | %s | %s | %s |" % (mmss(e.get("t", 0)), pieza, e.get("senal", "?"), "probable: " + idea, texto_hechos(h), dec))
    cab = ["- Puzles resueltos (puzle_logro): %d en %d piezas · ideas distintas (probables): %d · reparto por forma: %s · F %d · empujar %d · mundo %d" % (
        len(logros), len({e.get("pieza", "") for e in logros}), len(ideas), ", ".join("%s %d" % kv for kv in formas.most_common()),
        tot["F"], tot["empujar"], tot["mundo"]),
        "", "| Cuándo | Pieza | Señal | Idea | Hechos de los %d s previos | ¿Declarada en la plantilla? |" % int(PREVIO_S), "|---|---|---|---|---|---|"]
    return cab + filas


def resumen_tramo(t, declaradas=None):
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
        L.append("- **Prueba y error**: %s en %s, %s ×%d en un minuto sin resultado" % (mmss(r["t0"]), r["zona"], r["receta"], r["n"]))
    err = sum(1 for e in ev if e.get("evento") == "consola" and e.get("tipo") == "error")
    if err:
        L.append("- Errores en consola: %d" % err)
    # 22/12/2026: cómo se resolvió cada puzle. Los registros anteriores no llevan `puzle_logro`: se dice y se sigue.
    tl = tabla_logros(ev, declaradas)
    if tl:
        L += ["", "### Cómo se resolvieron los puzles (ideas PROBABLES: suposición con lo ocurrido justo antes)", ""] + tl
    else:
        hechas = [e for e in ev if e.get("evento") == "flag" and e.get("valor") is True and str(e.get("nombre", "")).endswith(".hecho")]
        L.append("- Puzles: este registro no trae `puzle_logro` (es anterior a la medición): no se sabe cómo se resolvió nada; flags `.hecho`: %d" % len(hechas))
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
    sueltos = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--declaradas")]
    p = sueltos[0] if sueltos else ultima_jugada()
    if not p or not os.path.exists(p):
        print("No hay partidas con recorrido en", CARPETA)
        return
    ev = leer(p)
    declaradas = None
    if "--declaradas" in args:       # 22/12/2026: json {pieza: [idea, ...]} con lo que declara la plantilla; sin él, «no se sabe»
        with open(args[args.index("--declaradas") + 1], encoding="utf-8") as fd:
            declaradas = json.load(fd)
    L = ["# Métricas de %s" % os.path.basename(p), ""]
    for t in tramos(ev):
        L += resumen_tramo(t, declaradas) + [""]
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
