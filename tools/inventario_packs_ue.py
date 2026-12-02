#!/usr/bin/env python
"""Inventario de los dos packs de Unreal integrados el 2/12/2026: «Fantasy Environment» (fe_*) y «Stylescape HD» (shd_*).

Genera, sin escribir nada a mano fila a fila:
  - docs/fab_ue/inventario_piezas_packs_2026-12-02.tsv            una fila por pieza (mismas columnas que inventario_piezas.tsv)
  - docs/INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md      resumen por pack y categoría, candidatas y lo que no se ha traído

Lee arte/<pack>/indice.json (lo que deja herramientas/generar_piezas_pack_ue.gd), arte/<pack>/informe.json (lo que había en Unreal),
docs/capturas/packs_2026-12-02/<pack>/hojas.json (en qué foto sale cada pieza) y el código del juego (si alguna ya se usa).

Uso (desde la raíz del repo):   python tools/inventario_packs_ue.py
Las reglas (categoría, bioma, uso) están en este fichero y son de Claude, por nombre y tamaño: se corrigen aquí y se regenera.
Tamaños en u de juego (la caja ya lleva la escala 0,575: 1 casilla = 2,3 u = 4 m; la jugadora mide 1 u).
"""
import csv
import json
import os
import re
import statistics
from collections import Counter, defaultdict

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SALIDA_TSV = os.path.join(RAIZ, "docs", "fab_ue", "inventario_piezas_packs_2026-12-02.tsv")
SALIDA_MD = os.path.join(RAIZ, "docs", "INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md")
CAPTURAS = "capturas/packs_2026-12-02"
PACKS = {"fantasy_env": ("fe", "Fantasy Environment (East Gate of Stratholme)"), "stylescape_hd": ("shd", "Stylescape HD")}
USOS = ["muro_arboles", "decor_claro", "adorno_borde", "hierba_corta", "flor_pequena", "roca", "tronco", "ruina", "atrezo", "no_usar"]


def leer(ruta):
    with open(ruta, encoding="utf-8") as f:
        return f.read()


# ----------------------------------------------------------------------------------------------------------------------
# Stylescape HD: categoría fina por nombre
# ----------------------------------------------------------------------------------------------------------------------
def fina_shd(n):
    reglas = [
        (r"(island_bg)", "fondo"),
        (r"(platform_showcase|jumppad|sshd_logo|sshd_skysphere|waterplane)", "escaparate"),
        (r"airballoon", "globo"),
        (r"cobblestone_base_brick", "adoquin_suelto"),
        (r"cobblestone", "camino_empedrado"),
        (r"stone_fence", "muro_piedra"),
        (r"animalskull", "hueso"),
        (r"(cliff|canyon_(arch|butte|mesa|cliff))", "acantilado"),
        (r"(.*rock_scatter|canyon_rock|.*rock|granite)", "roca"),
        (r"(pine_shrub|.*bush)", "arbusto"),
        (r"(pine_dead|dead_tree)", "arbol_muerto"),
        (r"pine_(snow_)?\d", "conifera"),
        (r"palm_\d", "palmera"),
        (r"(maple|oak|tropicaltree)", "arbol"),
        (r"(fallen|driftwood_log)", "tronco_caido"),
        (r"stump", "tocon"),
        (r"(branches|branch_scatter|driftwood_branch|dead_palm_fronds|needle_pile|leaf_scatter|pine_cone|coconut)", "hojarasca"),
        (r"fern", "helecho"),
        (r"bulrush", "espadana"),
        (r"waterlily", "nenufar"),
        (r"cactus", "cactus"),
        (r"flower_(pink|red|white)", "flor"),
        (r"(clover|mossy_grass|grass|flower_grass|desert_grass)", "hierba"),
        (r"(forestplant|desert_plant|banana_plant|palm_plant|underbrush)", "planta_baja"),
    ]
    for patron, cat in reglas:
        if re.match(patron, n):
            return cat
    return "otro"


def bioma_uso_shd(n, carpeta, fina, horiz, alto):
    """(bioma principal, secundarios, uso, nota)."""
    zona = carpeta.split("/")[-1].lower()
    if fina == "fondo":
        return "ninguno", [], "no_usar", "telón lejano de islas (150-500 u)"
    if fina == "escaparate":
        return "ninguno", [], "no_usar", "pieza del nivel de demostración del pack (plataforma, logo, cielo, plano de agua)"
    if fina == "globo":
        return "ninguno", [], "no_usar", "globo aerostático: no encaja en el mundo; el pack trae además su versión con esqueleto, sin traer"
    if "snow" in n or zona == "alpine_snow":
        return "ninguno", [], "no_usar", "variante nevada: no hay bioma de nieve"
    if fina == "camino_empedrado":
        return "ruinas", ["bosque"], "ruina", "tramo de camino empedrado; candidato a suelo de exterior de ruinas y a caminos del bosque"
    if fina == "adoquin_suelto":
        return "ruinas", ["bosque"], "adorno_borde", "adoquín suelto de 0,1 u: solo se ve en grupo"
    if fina == "muro_piedra":
        return "bosque", ["ruinas"], "ruina", "muro bajo de piedra seca (0,6 u de alto: no tapa la vista); linde de finca o de camino"
    if fina == "hueso":
        return "cueva", ["ruinas", "pantano"], "adorno_borde", "cráneo de animal"
    if zona == "desert":
        if n == "dead_tree":
            return "pantano", ["bosque"], "muro_arboles", "árbol muerto: el pantano no tiene uno propio (tarjeta «Piezas del pantano que hoy son postes»)"
        if fina == "acantilado":
            return "ninguno", [], "no_usar", "arenisca roja de cañón (4-15 u)"
        return "ninguno", [], ("roca" if fina == "roca" else "decor_claro"), "desierto: no hay bioma seco"
    if zona == "tropical":
        if fina == "roca":
            return "bosque", ["cueva", "ruinas"], "roca", "rocas de granito; en el juego (PruebaMazmorraPacks) salen pardas, no grises"
        if fina in ("tronco_caido",) or n.startswith("driftwood"):
            return "pantano", ["bosque"], "tronco" if fina == "tronco_caido" else "adorno_borde", "madera de deriva, sin corteza"
        if n.startswith(("underbrush", "palm_plant")):
            return "pantano", [], "adorno_borde" if max(horiz, alto) < 0.9 else "decor_claro", ""
        return "ninguno", [], ("muro_arboles" if fina in ("palmera", "arbol") else "adorno_borde"), "tropical: palmeras, plataneros y cocos"
    # Forest, Grassland, Alpine
    sec = []
    bioma = "bosque"
    nota = ""
    if fina in ("espadana", "nenufar"):
        bioma, sec = "pantano", ["bosque"]
        nota = "sobre el agua o en la orilla"
        return bioma, sec, ("decor_claro" if fina == "espadana" else "adorno_borde"), nota
    if fina == "acantilado":
        return "bosque", ["cueva"], "roca", "peñasco de 5 u (dos casillas): zona de roca grande"
    if fina == "roca":
        return "bosque", ["cueva", "ruinas"], "roca", ("grupo de piedras pequeñas" if "scatter" in n else "")
    if fina in ("conifera", "arbol"):
        return "bosque", [], "muro_arboles", ("plantón" if alto < 1.6 else "")
    if fina == "arbol_muerto":
        return "pantano", ["bosque"], "muro_arboles", "pino seco: candidato a árbol muerto del pantano"
    if fina == "arbusto":
        return "bosque", [], ("decor_claro" if max(horiz, alto) >= 0.8 else "adorno_borde"), ""
    if fina == "helecho":
        return "bosque", ["cueva", "pantano"], "decor_claro", ""
    if fina == "tronco_caido":
        return "bosque", ["pantano"], "tronco", ("tronco de 5,7 u: cruza dos casillas" if horiz > 4 else "")
    if fina == "tocon":
        return "bosque", ["pantano"], "tronco", ""
    if fina == "hojarasca":
        return "bosque", ["pantano"], "adorno_borde", ("casi plana: manto de suelo" if alto < 0.15 else "")
    if fina == "flor":
        return "bosque", [], "flor_pequena", ""
    if fina == "hierba":
        return "bosque", [], "hierba_corta", ""
    if fina == "planta_baja":
        return "bosque", ["pantano"], "adorno_borde", ""
    return "ninguno", sec, "no_usar", "sin clasificar"


# ----------------------------------------------------------------------------------------------------------------------
# Fantasy Environment: 29 piezas, una a una
# ----------------------------------------------------------------------------------------------------------------------
FE = {
    "barrel01": ("barril", "ruinas", ["cueva", "bosque"], "atrezo", "barril"),
    "barrel02": ("barril", "ruinas", ["cueva", "bosque"], "atrezo", "cubo de madera"),
    "bigtorch_01b": ("luz", "ruinas", ["cueva"], "atrezo", "brasero de piedra sobre pedestal (1 u): candidato a sustituir los braseros del bosque en las ruinas"),
    "torch_01a": ("luz", "ruinas", ["cueva"], "atrezo", "brasero de pared o de poste, sin el pedestal"),
    "streetlight_01a": ("luz", "ruinas", ["bosque"], "atrezo", "farol de brazo (1,5 u) con textura de emisión"),
    "chest01": ("cofre", "ruinas", ["cueva", "bosque"], "atrezo", "cofre cerrado; el juego ya tiene sus cofres"),
    "chest02": ("cofre", "ruinas", ["cueva", "bosque"], "atrezo", "cofre abierto vacío"),
    "chest03": ("cofre", "ruinas", ["cueva", "bosque"], "atrezo", "cofre abierto con monedas: 26.590 triángulos (20 veces los otros)"),
    "coin01": ("tesoro", "ruinas", ["cueva"], "adorno_borde", "moneda suelta de 0,07 u: no se ve desde la cámara"),
    "coin02": ("tesoro", "ruinas", ["cueva"], "adorno_borde", "montoncito de monedas"),
    "coin03": ("tesoro", "ruinas", ["cueva"], "adorno_borde", "montón de monedas"),
    "shield01": ("arma", "ruinas", ["cueva"], "atrezo", "escudo redondo"),
    "shield02": ("arma", "ruinas", ["cueva"], "atrezo", "escudo de lágrima"),
    "sword01": ("arma", "ruinas", ["cueva"], "atrezo", "espada ancha"),
    "sword02": ("arma", "ruinas", ["cueva"], "atrezo", "espada fina"),
    "woodenplanks01": ("tabla", "ruinas", ["pantano", "bosque"], "adorno_borde", "tabla suelta de 0,9 u"),
    "woodenplanks02": ("tabla", "ruinas", ["pantano", "bosque"], "adorno_borde", "tabla suelta"),
    "woodenplanks03": ("tabla", "ruinas", ["pantano", "bosque"], "adorno_borde", "tabla suelta"),
    "rock_01": ("roca", "bosque", ["cueva"], "roca", "piedra parda de 0,4 u (el tinte naranja es del pack)"),
    "rock_02": ("roca", "bosque", ["cueva"], "roca", "guijarro de 0,1 u"),
    "rock_03": ("roca", "bosque", ["cueva"], "roca", "piedra de 0,3 u"),
    "rock_04": ("roca", "bosque", ["cueva"], "roca", "guijarro de 0,1 u"),
    "mushroom_01a": ("seta", "bosque", ["cueva", "pantano"], "adorno_borde", "seta de 0,35 u; el pack le da brillo, pero en el juego (PruebaMazmorraPacks) sale parda y sin brillar"),
    "grass_01a": ("hierba", "bosque", [], "hierba_corta", "mata de hierba seca de 0,2 u"),
    "firtree_01a": ("conifera", "bosque", [], "muro_arboles", "abeto estilizado de 6 u, ramas rojizas"),
    "herotree": ("arbol", "bosque", ["ruinas", "pantano"], "decor_claro",
                 "árbol retorcido de 9 u con raíces al aire y hoja roja: pieza única de lugar, no de masa. 71.697 triángulos"),
    "tower_01a": ("arquitectura", "ruinas", [], "ruina",
                  "frente de muralla con portón de rastrillo y torre redonda, 12 × 9 u de planta y 5 u de alto: es UNA malla, no un kit"),
    "mountain_01a": ("fondo", "ninguno", [], "no_usar", "montaña de fondo de 104 u"),
    "planebasic": ("escaparate", "ninguno", [], "no_usar", "plano de 1 m del nivel de muestra"),
}


def visible(horiz, alto):
    m = max(horiz, alto)
    if m < 0.25:
        return "no"
    if m < 0.6:
        return "poco"
    return "si"


def usos_en_juego(prefijo):
    """pieza -> archivos del juego que la nombran (fuera de herramientas, tools y laboratorios)."""
    res = defaultdict(set)
    patron = re.compile(r"\b%s_[a-z0-9_]+" % prefijo)
    for c in ["presentacion", "mundo", "nucleo", "objetos", "enemigos", "jugador", "magia", "escenas"]:
        for dp, _, fn in os.walk(os.path.join(RAIZ, c)):
            for f in fn:
                if f.endswith((".gd", ".tscn", ".txt")):
                    try:
                        txt = leer(os.path.join(dp, f))
                    except (OSError, UnicodeDecodeError):
                        continue
                    for m in patron.finditer(txt):
                        res[m.group(0)].add(f)
    return res


def main():
    filas = []
    extra = {}
    for pack, (prefijo, _) in PACKS.items():
        base = os.path.join(RAIZ, "arte", pack)
        if not os.path.exists(os.path.join(base, "indice.json")):
            print("AVISO: no está generado", pack)
            continue
        indice = json.loads(leer(os.path.join(base, "indice.json")))
        informe = json.loads(leer(os.path.join(base, "informe.json")))
        recetas = json.loads(leer(os.path.join(base, "recetas.json")))
        ruta_hojas = os.path.join(RAIZ, "docs", CAPTURAS, pack, "hojas.json")
        hojas = json.loads(leer(ruta_hojas)) if os.path.exists(ruta_hojas) else {}
        foto = {pid: h for h, ids in hojas.items() for pid in ids}
        usos = usos_en_juego(prefijo)
        extra[pack] = {"informe": informe, "recetas": recetas, "hojas": hojas,
                       "peso_mb": sum(os.path.getsize(os.path.join(dp, f)) for dp, _, fn in os.walk(base) for f in fn) / 1e6}
        for pid in sorted(indice):
            d = indice[pid]
            n = pid[len(prefijo) + 1:]
            sx, sy, sz = d["caja"][3:6]
            horiz = max(sx, sz)
            if pack == "fantasy_env":
                fina, bioma, sec, uso, nota = FE.get(n, ("otro", "ninguno", [], "no_usar", "sin clasificar"))
            else:
                fina = fina_shd(n)
                bioma, sec, uso, nota = bioma_uso_shd(n, d["carpeta"], fina, horiz, sy)
            notas = [nota] if nota else []
            vis = visible(horiz, sy)
            if vis == "no" and uso != "no_usar":
                notas.append("a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada")
            if d["triangulos"] > 20000 and "triángulos" not in nota:
                notas.append("%d triángulos" % d["triangulos"])
            if uso == "no_usar":
                bioma, sec = "ninguno", []
            filas.append({
                "id": pid, "pack": pack, "categoria": d["carpeta"], "categoria_fina": fina,
                "ruta_tscn": "res://arte/%s/piezas/%s.tscn" % (pack, pid), "x": sx, "y": sy, "z": sz,
                "usada_en_juego": ";".join(sorted(usos.get(pid, []))), "bioma": bioma, "sec": sec, "uso": uso,
                "nota": "; ".join(notas), "visible": vis, "triangulos": d["triangulos"], "recorte": d.get("recorte", False),
                "foto": foto.get(pid, ""),
            })
    cols = ["id", "pack", "categoria", "ruta_tscn", "tam_x", "tam_y", "tam_z", "usada_en_juego", "tiene_version_juego",
            "bioma_sugerido", "uso_sugerido", "nota", "categoria_fina", "biomas_secundarios", "visible_camara", "triangulos", "foto"]
    os.makedirs(os.path.dirname(SALIDA_TSV), exist_ok=True)
    with open(SALIDA_TSV, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(cols)
        for r in filas:
            w.writerow([r["id"], r["pack"], r["categoria"], r["ruta_tscn"], "%.3f" % r["x"], "%.3f" % r["y"], "%.3f" % r["z"],
                        r["usada_en_juego"], "no", r["bioma"], r["uso"], r["nota"], r["categoria_fina"], ",".join(r["sec"]),
                        r["visible"], r["triangulos"], r["foto"]])
    print("TSV:", SALIDA_TSV, len(filas), "filas")
    escribir_md(filas, extra)
    print("MD:", SALIDA_MD)


def med(v):
    return statistics.median(v) if v else 0.0


def lista(rs, prefijo):
    return ", ".join("`%s`" % r["id"] for r in rs)


def escribir_md(filas, extra):
    L = []
    a = L.append
    por_pack = defaultdict(list)
    for r in filas:
        por_pack[r["pack"]].append(r)
    a("# Inventario de los packs «Fantasy Environment» y «Stylescape HD» — 2/12/2026")
    a("")
    a("Generado por `python tools/inventario_packs_ue.py` (se puede repetir). Una fila por pieza en "
      "[`docs/fab_ue/inventario_piezas_packs_2026-12-02.tsv`](fab_ue/inventario_piezas_packs_2026-12-02.tsv), con las mismas columnas que el "
      "inventario del 26/11 más `triangulos` y `foto`. La categoría, el bioma y el uso son reglas de Claude por nombre y tamaño, "
      "revisadas contra las hojas de contacto y, 55 de ellas, dentro de la mazmorra de prueba: Pablo decide.")
    a("")
    a("Tamaños en **u de juego** (escala 0,575 u por metro, la de Pure Nature y Stylescape: Ruins; 1 casilla = 2,3 u; la jugadora mide 1 u). "
      "En cada foto, la cápsula roja mide 1 u y el cuadrado blanco es una casilla.")
    a("")
    a("## Resumen")
    a("")
    a("| Pack | Piezas | Prefijo | Aprovechables | `no_usar` | Bosque | Pantano | Cueva | Ruinas | Usadas por el juego | Peso en `arte/` |")
    a("|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|")
    for pack, (prefijo, nombre) in PACKS.items():
        rs = por_pack[pack]
        if not rs:
            continue

        def cuenta(b):
            return "%d (+%d)" % (sum(1 for r in rs if r["bioma"] == b), sum(1 for r in rs if b in r["sec"]))
        a("| %s | %d | `%s_` | %d | %d | %s | %s | %s | %s | %d | %.0f MB |" % (
            nombre, len(rs), prefijo, sum(1 for r in rs if r["uso"] != "no_usar"), sum(1 for r in rs if r["uso"] == "no_usar"),
            cuenta("bosque"), cuenta("pantano"), cuenta("cueva"), cuenta("ruinas"), sum(1 for r in rs if r["usada_en_juego"]),
            extra[pack]["peso_mb"]))
    a("")
    a("En las columnas de bioma: piezas con ese bioma como principal y, entre paréntesis, las que lo tienen de secundario.")
    a("")
    a("### Por uso sugerido")
    a("")
    a("| Pack | " + " | ".join(USOS) + " |")
    a("|---|" + "---:|" * len(USOS))
    for pack, (_, nombre) in PACKS.items():
        c = Counter(r["uso"] for r in por_pack[pack])
        a("| %s | " % nombre + " | ".join(str(c.get(u, 0)) for u in USOS) + " |")
    a("")
    a("`atrezo` = objeto suelto para colocar con la línea `; atrezo` de los mapas (barriles, braseros, armas). El resto de usos son los del "
      "inventario del 26/11.")
    a("")

    # ---- candidatas
    a("## Lo que más aporta, cruzado con lo que falta en el tablero")
    a("")

    def de(pack, patron):
        return [r for r in por_pack[pack] if re.search(patron, r["id"])]
    shd, fe = "stylescape_hd", "fantasy_env"
    a("- **Pantano, «Piezas del pantano que hoy son postes con rótulo»** (árbol muerto, ciprés calvo, seta luminosa…): árboles secos %s; "
      "espadañas %s; nenúfares %s; tocones viejos %s; seta `fe_mushroom_01a` (en el juego no brilla). Siguen sin pieza: pasarelas, ciprés calvo, "
      "raíces en arco, flor carnívora y farolillo." % (
          lista(de(shd, r"shd_(pine_dead_0|dead_tree)"), "shd"), lista(de(shd, r"bulrush"), "shd"), lista(de(shd, r"waterlily"), "shd"),
          lista(de(shd, r"stump_old"), "shd")))
    a("- **Ruinas, «pulido visual pendiente»** (braseros del bosque en vez de antorchas): `fe_bigtorch_01b`, `fe_torch_01a` y el farol "
      "`fe_streetlight_01a`. Son de piedra gris, como el pack de ruinas.")
    a("- **Ruinas 01 (Gondemunde), «assets que faltan»**: el portón. `fe_tower_01a` es un frente de muralla con portón de rastrillo y torre "
      "redonda, pero es una sola malla de 12 × 9 u (cinco casillas de ancho) y gris oscuro, no adamantio negro: vale de silueta o de telón, "
      "no de puerta de puzle. Para el suelo exterior, el camino empedrado %s; para lindes, el muro de piedra seca %s." % (
          lista(de(shd, r"cobblestone_(floor|base_floor)"), "shd"), lista(de(shd, r"stone_fence"), "shd")))
    a("- **Cueva, «Fuentes de luz»**: los mismos braseros. Huesos: `shd_animalskull_01` y `shd_animalskull_02`.")
    a("- **Bosque**: robles %s y arces %s con plantones (masa con edades distintas); pinos %s para un pinar; peñascos de dos casillas %s; "
      "flores, tréboles y hojarasca de suelo. Rocas de granito %s (pardas en el juego, no grises)." % (
          lista(de(shd, r"shd_oak"), "shd"), lista(de(shd, r"shd_maple"), "shd"), lista(de(shd, r"shd_pine_0"), "shd"),
          lista(de(shd, r"shd_cliff"), "shd"), lista(de(shd, r"granite_rocks"), "shd")))
    a("- **Árbol único**: `fe_herotree` (9 u, raíces al aire, hoja roja) es una pieza de lugar, no de masa: candidato a hito de un claro.")
    a("")

    # ---- por pack
    for pack, (prefijo, nombre) in PACKS.items():
        rs = por_pack[pack]
        if not rs:
            continue
        inf = extra[pack]["informe"]
        a("## %s (%d piezas `%s_*`)" % (nombre, len(rs), prefijo))
        a("")
        if pack == fe:
            a("Proyecto de Unreal 4.27 (`EastGateOfStratholme.uproject`), abierto con Unreal 5.8 sin convertir nada. Escena estilizada de "
              "fantasía: una puerta de muralla con su atrezo. La carpeta `Content/Demo` es el «Starter Content» de Epic (sillas, formas, "
              "paredes de prueba) y **no se ha traído**.")
        else:
            a("Proyecto de Unreal 5.6 (`StylescapeHD_56.uproject`) con el complemento Nwiro, que no está instalado: se le quitó del "
              "`.uproject` de la copia de trabajo para poder abrirlo (el original queda como `.uproject.original`). Naturaleza estilizada "
              "en seis conjuntos (Forest, Grassland, Alpine, Alpine_Snow, Desert, Tropical) y varios (camino, muro, globo).")
        a("")
        porfina = defaultdict(list)
        for r in rs:
            porfina[r["categoria_fina"]].append(r)
        a("| Categoría | Piezas | Tamaño típico (ancho × alto, mediana; rango de alto) | Visible desde la cámara | Encaja en | Uso |")
        a("|---|---:|---|---|---|---|")
        for fina in sorted(porfina, key=lambda k: (-len(porfina[k]), k)):
            g = porfina[fina]
            hz = [max(r["x"], r["z"]) for r in g]
            al = [r["y"] for r in g]
            vis = Counter(r["visible"] for r in g)
            vtxt = "/".join("%s %d" % (k, vis[k]) for k in ("si", "poco", "no") if vis.get(k))
            enc = Counter(r["bioma"] for r in g)
            sec = set()
            for r in g:
                sec.update(r["sec"])
            etxt = ", ".join("%s (%d)" % (k, v) for k, v in enc.most_common())
            if sec:
                etxt += "; sec.: " + ", ".join(sorted(sec))
            utxt = ", ".join("%s (%d)" % (k, v) for k, v in Counter(r["uso"] for r in g).most_common())
            a("| %s | %d | %.1f × %.1f u (alto %.1f–%.1f) | %s | %s | %s |" % (fina, len(g), med(hz), med(al), min(al), max(al), vtxt, etxt, utxt))
        a("")
        if pack == fe:
            a("| Pieza | Tamaño (ancho × alto × fondo) | Triángulos | Bioma | Uso | Nota |")
            a("|---|---|---:|---|---|---|")
            for r in rs:
                a("| `%s` | %.2f × %.2f × %.2f u | %d | %s%s | %s | %s |" % (
                    r["id"], r["x"], r["y"], r["z"], r["triangulos"], r["bioma"], (" (+" + ", ".join(r["sec"]) + ")") if r["sec"] else "",
                    r["uso"], r["nota"]))
            a("")
        else:
            porcarp = defaultdict(list)
            for r in rs:
                porcarp[r["categoria"]].append(r)
            a("| Conjunto del pack | Piezas | Aprovechables | Bioma principal | Qué trae |")
            a("|---|---:|---:|---|---|")
            for carp in sorted(porcarp):
                g = porcarp[carp]
                enc = Counter(r["bioma"] for r in g)
                que = ", ".join("%s %d" % (k, v) for k, v in Counter(r["categoria_fina"] for r in g).most_common())
                a("| %s | %d | %d | %s | %s |" % (carp, len(g), sum(1 for r in g if r["uso"] != "no_usar"),
                                              ", ".join("%s (%d)" % (k, v) for k, v in enc.most_common()), que))
            a("")
        raras = [r for r in rs if r["uso"] == "no_usar"]
        if raras:
            motivos = defaultdict(list)
            for r in raras:
                motivos[r["nota"].split(";")[0]].append(r)
            a("`no_usar` (%d):" % len(raras))
            a("")
            for mot, g in sorted(motivos.items(), key=lambda kv: -len(kv[1])):
                a("- %s (%d): %s" % (mot, len(g), lista(g, prefijo)))
            a("")
        pesadas = sorted((r for r in rs if r["triangulos"] > 6000), key=lambda r: -r["triangulos"])
        if pesadas:
            a("Las más pesadas: " + ", ".join("`%s` %d triángulos" % (r["id"], r["triangulos"]) for r in pesadas[:8]) + ".")
            a("")
        a("### Fotos")
        a("")
        for h in sorted(extra[pack]["hojas"]):
            a("- [`%s`](%s/%s/%s) — %d piezas" % (h, CAPTURAS, pack, h, len(extra[pack]["hojas"][h])))
        a("")
        a("### Qué había en Unreal y qué no se ha traído")
        a("")
        otras = inf.get("otras_clases", {})
        a("- Traído: %d mallas estáticas, %d recetas de material, %d texturas (a 1K). Errores de exportación: %d%s." % (
            len(inf["mallas"]), len(inf["materiales"]), len(inf["texturas"]), len(inf["errores"]),
            "" if not inf["errores"] else " (%d son las texturas de los «impostores», los carteles con que Unreal pinta los árboles de lejos, "
            "que no se usan; el resto: %s)" % (sum(1 for e in inf["errores"] if "Impostor" in e),
                                             ", ".join(e.split("__")[-1] for e in inf["errores"] if "Impostor" not in e) or "ninguno")))
        if pack == shd:
            a("- **Sin traer, con posible interés**: sonido (%d ondas y %d «cues»: 73 de pasos por superficie, 12 de naturaleza y 2 de música); "
              "35 texturas de terreno (hierba, tierra, roca, arena, nieve) con sus 12 capas; el material de agua." % (
                  otras.get("SoundWave", 0), otras.get("SoundCue", 0)))
            a("- Sin traer, sin interés: %d ajustes de follaje y %d sembradores procedurales (reglas de Unreal, no mallas), %d partículas, "
              "el globo con esqueleto (%d mallas con huesos y %d animaciones), los 3 niveles de muestra, la interfaz del logo." % (
                  otras.get("FoliageType_InstancedStaticMesh", 0), otras.get("ProceduralFoliageSpawner", 0),
                  otras.get("ParticleSystem", 0) + otras.get("NiagaraSystem", 0), otras.get("SkeletalMesh", 0), otras.get("AnimSequence", 0)))
        else:
            a("- Sin traer: el nivel `Scene` montado (20 MB) y `AssetsOverview`, la secuencia de cámara, las 4 capas de terreno con sus "
              "texturas de suelo, 2 tablas de color (LUT) y todo `Content/Demo` (Starter Content de Epic: 18 formas, 11 paredes, 19 muebles, "
              "24 sonidos, 16 partículas).")
        a("")

    a("## Límites de esta integración")
    a("")
    a("- **Materiales simples.** Cada material es un `StandardMaterial3D` con color, relieve, oclusión, emisión, tinte y "
      "recorte (lo arma `tools/preparar_pack_ue.py` en `recetas.json`). No lleva el grafo del maestro de Unreal: sin viento, sin la "
      "translucidez de las hojas, sin el musgo que el pack pinta por vértices en rocas y acantilados (Fantasy) ni la capa de musgo y tierra "
      "de las rocas (Stylescape HD). Se eligió así porque es el material que el juego sabe convertir al suyo (quemarse, mojarse, helarse). "
      "Portar los maestros, como se hizo con `M_RuinsMaster`, es trabajo aparte.")
    a("- **Sin colisión y sin tabla.** Ninguna pieza está en `tabla_decorado_bioma.gd` ni en una plantilla del generador. La línea "
      "`; atrezo <id> x y` de los mapas ya busca en las dos carpetas nuevas (`RUTAS_ATREZO` de `prueba_test2.gd`), pero "
      "probada el 3/12 en `escenas/PruebaMazmorraPacks.tscn` con 55 piezas (fotos en `capturas/packs_2026-12-02/mazmorra/`).")
    a("- **Visto en el juego solo en la mazmorra de prueba** (3/12): las piezas de menos de 0,5 u (monedas, trébol, hojarasca, adoquines) "
      "no se distinguen sobre las losas; barriles y cofres piden escala 1,5; el brasero `fe_bigtorch_01b`, entre 1,5 y 2 para igualar al "
      "del juego; la antorcha de pared `fe_torch_01a`, 2,5. Bosque, cueva y pantano, sin ver. Las fotos de las hojas de contacto son "
      "sobre suelo gris con luz neutra.")
    a("- **Texturas a 1K** (el pack las trae a 2K y 4K). Si alguna malla es Nanite en Unreal, lo exportado sería su malla de respaldo, "
      "más pobre (no comprobado).")
    a("- **Licencia sin confirmar.** No sé de dónde salió «Fantasy Environment» ni con qué licencia; su proyecto se llama «East Gate of "
      "Stratholme», que es un lugar de Warcraft (Blizzard): conviene mirarlo antes de que algo suyo salga en una build pública. Los dos "
      "packs quedan fuera de git, como los demás.")
    a("")
    a("## Cómo se regenera")
    a("")
    a("Los pasos están en `arte/fantasy_env/LEEME.md` y `arte/stylescape_hd/LEEME.md`: `tools/ue_exportar_pack.py` (Unreal, sin abrir el "
      "editor), `tools/preparar_pack_ue.py`, importar en Godot, `herramientas/generar_piezas_pack_ue.gd`, "
      "`herramientas/captura_muestrario_pack_ue.gd` y este inventario.")
    a("")
    with open(SALIDA_MD, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


if __name__ == "__main__":
    main()
