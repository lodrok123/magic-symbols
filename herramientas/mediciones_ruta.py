# -*- coding: utf-8 -*-
"""Reescribe docs/MEDICIONES_RUTA_2027-01-01.md: por cada nivel de la ruta hasta Monte Sumicio, enemigos, puzles y sus soluciones, cofres y uso real de hechizos.

    python herramientas\\mediciones_ruta.py            (escribe el documento)
    python herramientas\\mediciones_ruta.py --ver      (solo lo imprime)

Lee los mapas (mundo/datos_nivel/mapas, sin tocarlos), herramientas/soluciones_zonas.json, las plantillas del catálogo y los registros de partida (solo lectura).
Hay que volver a pasarlo cuando cambien los mapas. No mide nada jugando: cuenta lo que dicen los mapas y lo que apuntaron las partidas.
"""
import collections, datetime, glob, io, os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import metricas_partida as mp
import medir_niveles as mn

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESTINO = os.path.join(RAIZ, "docs", "MEDICIONES_RUTA_2027-01-01.md")
NIVELES = ["Cueva_Terrafina", "Bosque01Prototipo01", "BosqueProto02", "PuestoLeonardo", "CuevaCanouro", "MonteSumicio"]
NOTAS = {
    "CuevaCanouro": "El único enemigo es el Canouro, que no está en el mapa: lo pone el guion (escenas/canouro_ruta.gd). Las piezas son la entrada y el brasero.",
    "MonteSumicio": "El nivel que se juega es escenas/Nivel_MonteSumicio.tscn, no el .txt (que es solo un plano de referencia). Sin enemigos de combate: el jabalí y el cerdo son animales de los corrales y los guardianes son personajes.",
}
DESDE = "run_2026-12-20"      # registros anteriores: de antes del reparto actual de la ruta
MAXIMO_PARTIDAS = 5           # tramos reales más recientes que se suman por nivel
FORMAS = ("flecha", "haz", "muro", "toque", "suelo", "rebote", "buscar")


def git(*args):
    try:
        return subprocess.run(["git", "-C", RAIZ] + list(args), capture_output=True, text=True, encoding="utf-8", errors="replace").stdout.strip()
    except OSError:
        return ""


def estado_mapa(nivel):
    ruta = "mundo/datos_nivel/mapas/%s.txt" % nivel
    sucio = git("status", "--porcelain", "--", ruta)
    ultimo = git("log", "-1", "--format=%h del %ad", "--date=format:%d/%m %H:%M", "--", ruta)
    return "mapa en el commit %s%s" % (ultimo or "?", " **más cambios sin confirmar**" if sucio else "")


def zona_de(plano, x, y):
    """La zona con nombre más pequeña que contiene la casilla."""
    mejores = [((r[2] - r[0]) * (r[3] - r[1]), n) for r, n in plano._rects if n and r[0] <= x <= r[2] and r[1] <= y <= r[3]]
    return min(mejores)[1] if mejores else "(fuera de zona)"


def seccion_enemigos(plano, enemigos):
    if not enemigos:
        return ["**Enemigos en el mapa: 0.**"]
    por = collections.Counter((t, zona_de(plano, x, y)) for x, y, t in enemigos)
    total = collections.Counter(t for _x, _y, t in enemigos)
    L = ["**Enemigos en el mapa: %d** (%s)." % (len(enemigos), ", ".join("%s %d" % kv for kv in total.most_common())), "", "| Zona | Enemigos |", "|---|---|"]
    for z in sorted({z for _t, z in por}):
        L.append("| %s | %s |" % (z, ", ".join("%s ×%d" % (t, n) for (t, zz), n in sorted(por.items()) if zz == z)))
    return L


def resuelve(soluciones, forma):
    """Las soluciones declaradas en las que interviene esa forma o apoyo."""
    return any(forma in a.split(" de ")[0].split("+") for s in soluciones for a in s)


def seccion_puzles(plano, nivel):
    zonas = sorted(z for z in plano.zonas if z.startswith("pz_"))
    if not zonas:
        return ["**Salas de puzle (zonas pz_): 0.**"]
    L = ["**Salas de puzle (zonas pz_): %d.** Una «x» = esa forma aparece en alguna solución declarada." % len(zonas), "",
         "| Zona | " + " | ".join(FORMAS) + " | empujar | Combinaciones | Soluciones | De dónde sale |", "|---|" + "---|" * (len(FORMAS) + 4)]
    cuenta = collections.Counter()
    sin = []
    for z in zonas:
        extra = mp.suplemento_de(nivel, z)
        dec = mp.declaradas_de(z, nivel=nivel)
        if extra is not None and extra.get("soluciones"):
            fuente = ("medida: " + extra["medida"]) if extra.get("medida") else "diseño, sin medir"
        elif dec is not None:
            fuente = "plantilla del catálogo"
        else:
            fuente = "**no se sabe**" + (" · " + extra["como"] if extra else "")
        dec = dec or []
        if not dec:
            sin.append(z)
        marcas = []
        for f in FORMAS:
            si = resuelve(dec, f)
            cuenta[f] += si
            marcas.append("x" if si else "")
        empuja = any("empujar" in s for s in dec)
        cuenta["empujar"] += empuja
        combos = sorted({a.split(" de ")[0] for s in dec for a in s if "+" in a.split(" de ")[0]})
        texto = " / ".join(" + ".join(sorted(s)) for s in dec) or "—"
        L.append("| %s | %s | %s | %s | %s | %s |" % (z, " | ".join(marcas), "x" if empuja else "", ", ".join(combos), texto, fuente))
    L += ["", "Salas que admiten cada cosa: " + " · ".join("%s %d" % (f, cuenta[f]) for f in FORMAS + ("empujar",)) + " · sin solución declarada %d." % len(sin)]
    return L


def seccion_cofres(plano, piezas):
    cofres = [p for p in piezas if p["tipo"] == "cofre"]
    if not cofres:
        return ["**Cofres: 0.**"]
    modelo = lambda p: (re.search(r"\smodelo=(\w+)", p["l"]) or [None, "común"])[1]
    por = collections.Counter(modelo(p) for p in cofres)
    L = ["**Cofres en el mapa: %d** (%s)." % (len(cofres), ", ".join("%s %d" % kv for kv in por.most_common())), "", "| Cofre | Zona | Clase | Da |", "|---|---|---|---|"]
    for p in sorted(cofres, key=lambda p: (p["c"][1], p["c"][0])):
        g = re.search(r"\sglifo=(\w+)", p["l"])
        da = re.search(r"\sda=(\S+)", p["l"])
        premio = " · ".join(x for x in (("glifo " + mp.NOMBRE_GLIFO.get(g.group(1), g.group(1))) if g else "", da.group(1) if da else "") if x) or "—"
        L.append("| %s | %s | %s | %s |" % (p["id"], zona_de(plano, *p["c"]), modelo(p), premio))
    return L


def es_real(ev):
    """True si la jugó una persona: `prueba: false` desde el 30/12; antes no se apuntaba, y entonces se pide que dure y tenga dibujo o libro (las pruebas duran segundos)."""
    marcas = [e.get("prueba") for e in ev if e.get("evento") == "nivel_info"]
    if not marcas or True in marcas:
        return False
    if False in marcas:
        return True
    return ev[-1].get("t", 0) >= 150 and any(e.get("evento") in ("trazo", "libro", "gesto", "gesto_3d") for e in ev)


def partidas_reales():
    """[(nombre, commit, tramos)] de los registros de personas, del más antiguo al más nuevo."""
    out = []
    for p in mp.partidas():
        nombre = os.path.basename(p)
        if nombre < DESDE:
            continue
        ev = mp.leer(p)
        if ev and es_real(ev):
            commit = next((str(e.get("version", "")) for e in ev if e.get("evento") == "nivel_info" and e.get("version")), "")
            out.append((nombre[4:-6], commit, mp.tramos(ev)))
    return out


def seccion_uso(nivel, reales):
    con = []
    for nombre, commit, tramos in reales:
        ev = [e for t in tramos if t["nivel"] == nivel for e in t["ev"]]
        if any(e.get("evento") == "cast" for e in ev):
            con.append((nombre, commit, ev))
    if not con:
        return ["**Uso real de hechizos: sin medir** (ninguna partida de una persona con hechizos en este nivel desde %s)." % DESDE[4:]], None
    con = con[-MAXIMO_PARTIDAS:]
    ev = [e for _n, _c, t in con for e in t]
    casts = [e for e in ev if e.get("evento") == "cast"]
    nombres = collections.Counter(mp.hechizo(c.get("elemento", "?"), c.get("glifos", [])) for c in casts)
    base, apoyo = mp.totales_de_forma(casts)
    L = ["**Uso real: %d hechizos en %d partidas.**" % (len(casts), len(con)), "",
         "- Partidas: " + " · ".join("%s (%s, %d hechizos)" % (n, c or "sin commit", sum(1 for e in t if e.get("evento") == "cast")) for n, c, t in con),
         "- Hechizos: " + " · ".join("%s ×%d" % kv for kv in nombres.most_common()),
         "- Por forma base: " + " · ".join("%s ×%d" % kv for kv in base.most_common()),
         "- Por apoyo: " + (" · ".join("%s ×%d" % kv for kv in apoyo.most_common()) or "ninguno")]
    haz = mp.haz_sostenido(ev)
    if haz:
        L.append(mp.linea_haz(haz))
    caidos = mp.enemigos_caidos(ev)
    if caidos:
        L.append("- Enemigos caídos: " + ", ".join("%s ×%d" % kv for kv in caidos.most_common()))
    golpes = mp.golpes_por_enemigo(ev)
    if golpes:
        L += ["", "Hechizo × enemigo (golpes que llegan; «sin dato» = registro anterior al 01/01/2027, que no lo apuntaba):", ""] + mp.tabla_golpes(golpes)
    return L, (len(casts), base, nombres)


def construir():
    conocidos, alias = mn.tipos_conocidos()
    reales = partidas_reales()
    cuerpo, resumen, avisos = [], [], []
    for nivel in NIVELES:
        grid, piezas, _zonas, _pl, _par = mn.leer(nivel, mp.MAPAS)
        plano = mp.Plano(nivel, nivel, mp.MAPAS)
        raros = mn.avisos_de_tipos(piezas, conocidos, alias)
        if raros:
            avisos.append("%s: tipos de pieza desconocidos: %s" % (nivel, ", ".join(raros)))
        enemigos = mn.enemigos_de(grid, piezas, alias)
        uso, datos = seccion_uso(nivel, reales)
        cuerpo += ["## " + nivel, "", "Leído de: %s." % estado_mapa(nivel), ""]
        if nivel in NOTAS:
            cuerpo += [NOTAS[nivel], ""]
        for s in (seccion_enemigos(plano, enemigos), seccion_puzles(plano, nivel), seccion_cofres(plano, piezas), uso):
            cuerpo += s + [""]
        resumen.append("| %s | %d | %d | %d | %s | %s |" % (nivel, len(enemigos), sum(1 for z in plano.zonas if z.startswith("pz_")), sum(1 for p in piezas if p["tipo"] == "cofre"),
            datos[0] if datos else "sin medir", ("%s (%d de %d)" % (datos[1].most_common(1)[0][0], datos[1].most_common(1)[0][1], datos[0])) if datos else "—"))
    ahora = datetime.datetime.now().strftime("%d/%m/%Y %H:%M")
    L = ["# Mediciones de la ruta hasta Monte Sumicio", "",
         "> Generado el %s con `python herramientas\\mediciones_ruta.py` (commit %s). **No editar a mano: se reescribe entero.** Vuelve a pasarlo cuando cambien los mapas." % (ahora, git("log", "-1", "--format=%h") or "?"), "",
         "| Nivel | Enemigos | Salas pz_ | Cofres | Hechizos medidos | Forma que domina |", "|---|---|---|---|---|---|"] + resumen + ["",
         "## Qué está medido, con qué y cuándo", "",
         "| Dato | Con qué | Al día | Ojo |", "|---|---|---|---|",
         "| Enemigos, cofres y salas | Los mapas .txt, al generar este documento | %s | El nivel horneado (.tscn) puede ir por detrás del .txt |" % ahora[:10],
         "| Soluciones de cada sala | herramientas/soluciones_zonas.json y el catálogo | 01/01/2027 | «diseño, sin medir» y «plantilla del catálogo» no están probadas en el motor; las «medida» dicen con qué prueba, que no se ha vuelto a pasar al generar |",
         "| Uso de hechizos | Registros de partida de personas desde el %s, hasta %d por nivel | al generar | Muestras pequeñas; las partidas son de commits distintos y de antes de los cambios posteriores |" % (DESDE[4:], MAXIMO_PARTIDAS),
         "| Hechizo × enemigo | Eventos `golpe_*` | desde el 01/01/2027 | Todo registro anterior sale «sin dato» |",
         "| Daño y tinta | herramientas/medir_dano_vivos.gd y prueba_dano_tinta | ver docs/DANO_Y_TINTA.md | Aquí no se repite |", ""]
    if avisos:
        L += ["**Avisos:** " + " · ".join(avisos), ""]
    return "\n".join(L + cuerpo)


def main():
    txt = construir()
    sys.stdout.reconfigure(encoding="utf-8")
    if "--ver" in sys.argv:
        print(txt)
        return
    with io.open(DESTINO, "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)
    print("Escrito en", DESTINO)


if __name__ == "__main__":
    main()
