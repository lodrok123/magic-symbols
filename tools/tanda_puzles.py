# -*- coding: utf-8 -*-
"""TANDAS DE CONCEPTOS DE PUZLES desde un solo archivo de datos, sin Pillow (28/12/2026).

Cada tanda es `docs/conceptos/<tanda>/tanda.json`. De él salen las láminas <id>.jpg (SVG pasado a imagen con Microsoft Edge sin
ventana), conceptos.json, analisis.json y tools/revisar_conceptos_<tanda>.cmd para el laboratorio de revisión. Nunca toca revision.json.

ÓRDENES
    python tools\\tanda_puzles.py nueva <tanda> "<título>"   carpeta y tanda.json de partida (no sobrescribe)
    python tools\\tanda_puzles.py etapas                     sellos, glifos y huecos de cada etapa, leídos del código y los mapas
    python tools\\tanda_puzles.py comprobar <tanda>          errores (no se genera) y avisos (se genera)
    python tools\\tanda_puzles.py generar <tanda>            comprueba, dibuja y escribe
    python tools\\tanda_puzles.py estado [tanda]             aceptados, a cambiar, rechazados, pendientes y comentarios
    python tools\\tanda_puzles.py parecidos <palabra o glifo> [...]
        lo ya propuesto que se parece: tandas y plantillas del catálogo, con la decisión y el comentario de Pablo; primero lo decidido.
        Con varias palabras tienen que estar todas. Sin acentos ni mayúsculas; haz = linea_x, muro = linea_z, carga = retardo.
        De las tandas antiguas no se guardan los textos de la lámina: se busca en id, título, receta, objetivo, antes y solución.

VARIABLES DE ENTORNO (para ensayos): MS_CONCEPTOS = otra raíz en vez de docs/conceptos (el .cmd se deja entonces en la carpeta
de la tanda, no en tools/; `estado` y `parecidos` leen siempre las tandas reales y además las de ensayo, marcadas «[ensayo]») · MS_RAIZ = otra raíz del proyecto de la que leer código y mapas · MS_EDGE = ruta de msedge.exe.

FORMATO DE tanda.json (UTF-8)
{
  "titulo": "Suelo y Carga", "nota": "Lo que se lee arriba del análisis.", "fecha": "2026-12-28",
  "puzles": [{
    "id": "espantajo",                       minúsculas, cifras y _ ; es el nombre del .jpg
    "titulo": "1 · El espantajo mojado",
    "nivel": "Bosque 03, hueco A",           texto libre
    "etapa": "bosque03",                     cueva | bosque01 | bosque02 | bosque03 | canouro | sumicio | gondemunde
    "filas": ["#####", "#.J.#", "#####"],    plano visto desde arriba (norte arriba), una letra por casilla; espacio = hueco (avisa)
    "leyenda": {"Y": {"color": "#a88c68", "icono": "Y", "texto": "espantajo",
                      "paso": "si|no|abrible", "premio": false}},
        Solo las letras propias o las que cambian la común. color: "#rrggbb" o [r,g,b]. icono: "" | jugadora | goblin | cofre |
        epico | brasero | fuego | reja | agua | roca | zarzas | limo | ceniza | hueco | cuerda | vagoneta | estatua | 1-2 letras.
        `paso` y `premio` son opcionales: sirven para saber si al premio se llega. Sin `paso`, «no se pasa» o «no se pisa» en el
        texto vale "no", el icono reja vale "abrible" y lo demás "si".
    "textos": [["Qué enseña", ["línea", "línea"]]],        hasta 4 bloques [título, líneas]
    "flechas": [{"de": [4,4], "a": [3,2], "color": "naranja", "que": "plantar el fuego"}],   casillas [columna, fila] desde 0; valen decimales (un rebote en una cara)
        color: naranja | rojo | azul | gris | verde | morado | "#rrggbb" | [r,g,b]
    "objetivo": "...", "antes": "...", "solucion": "...",
    "fallo": "Qué enseña fallar.",
    "soluciones": [{"sello": "fuego", "glifos": ["flecha","carga"], "como": "..."}, {"sin_hechizo": true, "como": "..."}],
        glifos por su nombre en el juego: flecha, haz, muro, suelo, rebote, buscar, carga, pulso (ᚱ), crecer, posicion…
        Repetir un glifo = varios huecos. [] = toque sin glifos.
        Si un puzle pide varios hechizos, una solución puede ser {"pasos": [{"sello":…, "glifos":…, "como":…}, {"sin_hechizo": true, "como":…}]}:
        cada paso se comprueba por separado; se lee «A, y después B» en la receta y en un bloque «Soluciones» de la lámina.
    "analisis": {"existe": "", "falta": "", "riesgo": "", "mejora": "", "coste": "bajo|medio|alto",
                 "recomendacion": "aceptar|cambiar|rechazar"},
    "receta": "opcional: si falta, sale de `soluciones`",
    "pendiente": "opcional: trabajo que anota la lámina; si falta, «Qué falta: » + analisis.falta"
  }]
}
La leyenda común (no hace falta escribirla): . suelo · # muro · J jugadora · C cofre · E cofre épico · B brasero apagado ·
F brasero encendido · H reja · P puerta · ~ agua · G goblin · L limo · R roca pequeña · k roca · p piedra · z zarzas ·
r raíces secas · _ sima · h ceniza · c poste con cuerda · u puente levantado · S estatua · m mecha · v vagoneta.

QUÉ MIRA `comprobar`
  Errores (no se genera): falta título de la tanda o del puzle · id mal escrito, repetido o de «Fuera de la ruta» · recomendación que
  el laboratorio no entiende · falta `filas`, filas de distinto ancho, letra sin leyenda, sin jugadora, color no válido, flecha fuera
  del plano · más de 4 bloques de texto o mal formados · etapa desconocida · sin soluciones o `pasos` mal formados · sello o glifo
  desconocido o que no se tiene en la etapa · barrera o altura · dos formas distintas en un hechizo · más de 6 glifos o más que huecos.
  Avisos (se genera): falta `fallo` · hueco en blanco en `filas` · premio al que no se llega · título, leyenda, plano o textos que no
  caben · sello, glifo o hueco que se gana dentro de la etapa · menos de 3 soluciones distintas · todas las soluciones del puzle con el
  mismo glifo, o con un mismo paso obligatorio · la misma forma en más de la mitad de las soluciones de la tanda · toda la tanda con el
  mismo glifo.

QUÉ CUENTA COMO «FORMA» en los avisos: para saber si dos soluciones son distintas, el conjunto de glifos sin contar repetidos,
sello ni glifos de Tiempo (carga, permanencia); «sin hechizo» es una más. Con `pasos`, cuenta el conjunto de formas de todos. Para la forma dominante de la tanda, la que manda en el
hechizo: haz/muro, si no suelo/posición, si no flecha (con rebote, buscar…), si no pulso, si no toque.
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unicodedata
from collections import deque
from pathlib import Path
from xml.sax.saxutils import escape

RAIZ_HERRAMIENTA = Path(__file__).resolve().parent.parent


def raiz():
    return Path(os.environ.get("MS_RAIZ") or RAIZ_HERRAMIENTA)


def raiz_conceptos():
    return Path(os.environ.get("MS_CONCEPTOS") or (raiz() / "docs" / "conceptos"))


class Fallo(Exception):
    pass


def leer(rel):
    p = raiz() / rel
    if not p.is_file():
        raise Fallo("No encuentro %s" % p)
    return p.read_text(encoding="utf-8-sig")


def leer_json(p):
    try:
        return json.loads(p.read_text(encoding="utf-8-sig"))
    except ValueError as e:
        raise Fallo("%s no es un JSON válido: %s" % (p, e))


def escribir_json(p, dato):
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dato, f, ensure_ascii=False, indent=1)


# ------------------------------------------------------------------------------------------------ lo que dice el código

NOMBRES_GLIFO = {
    "flecha": "Flecha", "haz": "Haz", "muro": "Muro", "rebote": "Rebote", "buscar": "Buscar", "suelo": "Suelo", "retardo": "Carga",
    "raido": "Pulso", "posicion": "Posición", "pulso": "Crecer", "altura": "Altura", "barrera": "Barrera", "repeticion": "Repetición",
    "retorno": "Vuelve", "perforar": "Perforar", "permanencia": "Permanencia",
}
# Cómo se escribe en tanda.json → id del código. «pulso» es la runa ᚱ (id raido), como en el libro; el id `pulso` del código es «crecer».
ENTRADA_GLIFO = {"carga": "retardo", "pulso": "raido", "crecer": "pulso", "posicion": "posicion", "repeticion": "repeticion",
                 "vuelve": "retorno", "levitacion": "altura"}
SELLOS = ["fuego", "agua", "tierra", "viento", "rayo", "hielo"]
ETAPAS = [("cueva", "Cueva_Terrafina"), ("bosque01", "Bosque01Prototipo01"), ("bosque02", "BosqueProto02"), ("bosque03", "PuestoLeonardo"),
          ("canouro", "CuevaCanouro"), ("sumicio", "MonteSumicio"), ("gondemunde", "Ruinas_01")]


def plano_texto(s):
    return "".join(c for c in unicodedata.normalize("NFD", str(s).strip().lower()) if unicodedata.category(c) != "Mn")


def id_glifo(s):
    s = plano_texto(s)
    return ENTRADA_GLIFO.get(s, s)


def nombre_glifo(g):
    return NOMBRES_GLIFO.get(g, g)


def buscar_re(patron, texto, que, banderas=re.S | re.M):
    m = re.search(patron, texto, banderas)
    if not m:
        raise Fallo("No sé leer %s: ha cambiado la forma de escribirlo en el código." % que)
    return m


def comillas(s):
    return re.findall(r'"([^"]*)"', s)


def sin_comentarios(s):
    return "\n".join(l for l in s.split("\n") if not l.lstrip().startswith("#"))


def lineas_ruta(*palabras):
    """Números de línea de docs/RUTA_DEMO.md que nombran todas las palabras (sin mayúsculas ni acentos)."""
    p = raiz() / "docs" / "RUTA_DEMO.md"
    if not p.is_file():
        return []
    return [i for i, l in enumerate(p.read_text(encoding="utf-8-sig").split("\n"), 1) if all(plano_texto(x) in plano_texto(l) for x in palabras)]


def reglas():
    """Las reglas generales, leídas de su sitio."""
    sig = leer("nucleo/sigils.gd")
    cat = {}
    bloque = buscar_re(r"^const CATEGORIAS: Array = \[(.*?)^\]", sig, "Sigils.CATEGORIAS").group(1)
    for m in re.finditer(r'"id": "(\w+)".*?"glifos": \[([^\]]*)\]', bloque):
        for g in comillas(m.group(2)):
            cat[g] = m.group(1)
    fuera = comillas(buscar_re(r"const GLIFOS_FUERA_DE_DEMO[^=]*=\s*\[([^\]]*)\]", leer("nucleo/repertoire.gd"), "GLIFOS_FUERA_DE_DEMO").group(1))
    maximo = int(buscar_re(r"const MAX_GLIFOS: int = (\d+)", leer("nucleo/hechizo.gd"), "Hechizo.MAX_GLIFOS").group(1))
    rec = comillas(buscar_re(r"const REC: Dictionary = \{([^}]*)\}", leer("laboratorios/lab_revision_conceptos.gd"), "REC del laboratorio").group(1))[0::2]
    m = re.search(r"^.*\*\*Fuera de la ruta\*\*.*$", leer("docs/DECISIONES_VIGENTES.md"), re.M)
    if not m:
        raise Fallo("No encuentro la lista «Fuera de la ruta» en docs/DECISIONES_VIGENTES.md")
    return {"categorias": cat, "fuera_demo": set(fuera), "max_glifos": maximo, "recomendaciones": set(rec),
            "fuera_ruta": set(re.findall(r"`(\w+)`", m.group(0)))}


def etapas():
    """Qué se tiene en cada etapa: {etapa: {niveles, entrar: {sellos, glifos, huecos}, durante: {…}, notas}}; sellos y glifos = {id: de dónde}."""
    niv = leer("nucleo/niveles.gd")
    ruta = re.findall(r'\["(\w+)",\s*"\w+",\s*"(\w+):\w+"\]', buscar_re(r"^const RUTA_DEMO: Array = \[(.*?)^\]", niv, "Niveles.RUTA_DEMO").group(1))
    if not ruta:
        raise Fallo("Niveles.RUTA_DEMO está vacía o ha cambiado de forma")
    orden = [ruta[0][0]]
    for _, destino in ruta:
        if destino not in orden:
            orden.append(destino)
    kit = {}
    bloque = sin_comentarios(buscar_re(r"^const HECHIZOS_RUTA: Dictionary = \{(.*?)^\}", niv, "Niveles.HECHIZOS_RUTA").group(1))
    for m in re.finditer(r'^\s*"(\w+)":\s*\{(.*)\},?\s*$', bloque, re.M):
        kit[m.group(1)] = {k: comillas((re.search(r'"%s": \[([^\]]*)\]' % k, m.group(2)) or [None, ""])[1]) for k in ("sellos", "glifos")}
    sub = dict(re.findall(r'"(\w+)": "(\w+)"', buscar_re(r"^const SUBNIVELES: Dictionary = \{(.*?)\}", niv, "Niveles.SUBNIVELES").group(1)))

    # 29/12: el lanzador va en capas (magia/lanzador/)
    lan = leer("magia/lanzador/lanzador_datos.gd") + "\n" + leer("magia/lanzador/lanzador_progresion.gd")
    base = int(buscar_re(r"^const HUECOS_RUTA_DEMO: int = (\d+)", lan, "HUECOS_RUTA_DEMO").group(1))
    m = buscar_re(r"minimo_huecos_ruta = (\d+) if ruta and [^\[\n]*\[([^\]]*)\]", lan, "minimo_huecos_ruta")
    minimo, con_minimo = int(m.group(1)), set(comillas(m.group(2)))

    sumicio = sorted((raiz() / "escenas").glob("monte_sumicio*.gd"))
    agua_sumicio = any(re.search(r"^[^#\n]*\bdar_sello_agua\(\)", p.read_text(encoding="utf-8-sig"), re.M) for p in sumicio)

    tengo = {"sellos": {}, "glifos": {}}
    huecos = base
    salida = {}
    for etapa, nivel in ETAPAS:
        if nivel not in orden:
            raise Fallo("La etapa «%s» (%s) ya no está en Niveles.RUTA_DEMO: actualiza ETAPAS en tools/tanda_puzles.py" % (etapa, nivel))
        niveles = [nivel] + [s for s, padre in sub.items() if padre == nivel]
        for n in orden[:orden.index(nivel) + 1]:
            for clase in tengo:
                for x in kit.get(n, {}).get(clase, []):
                    viejo = tengo[clase].get(x, "")
                    if not viejo or viejo.startswith("cofre"):
                        tengo[clase][x] = "kit de la ruta desde " + n
        notas = []
        huecos = max(huecos, minimo if nivel in con_minimo else base)
        entrar = {"sellos": dict(tengo["sellos"]), "glifos": dict(tengo["glifos"]), "huecos": huecos}
        durante = {"sellos": {}, "glifos": {}, "huecos": None}
        engarces = 0
        jefe = False
        for n in niveles:
            mapa = raiz() / "mundo" / "datos_nivel" / "mapas" / (n + ".txt")
            if not mapa.is_file():
                continue
            for linea in mapa.read_text(encoding="utf-8-sig").split("\n"):
                p = re.match(r"\s*;\s*pieza\s+(\S+)\s+(\S+)", linea)
                if not p:
                    continue
                jefe = jefe or p.group(2) == "elemental_jefe"
                for clave, clase in (("glifo", "glifos"), ("sello", "sellos")):
                    g = re.search(r"\s%s=(\w+)" % clave, linea)
                    if g:
                        x = id_glifo(g.group(1)) if clave == "glifo" else g.group(1)
                        for y in (["haz", "muro"] if x == "linea" else [x]):
                            if y not in tengo[clase]:
                                durante[clase][y] = "cofre %s de %s" % (p.group(1), n)
                e = re.search(r"\sda=\S*?engarce_glifo:(\d+)", linea)
                if e:
                    engarces += int(e.group(1))
        if nivel == "MonteSumicio" and "agua" not in tengo["sellos"]:
            if agua_sumicio:
                durante["sellos"]["agua"] = "cofre de Marimanta (escenas/monte_sumicio_visita.gd, dar_sello_agua)"
            else:
                ls = lineas_ruta("agua", "Sumicio")
                notas.append("el agua de Monte Sumicio no se puede deducir del código; lo explica docs/RUTA_DEMO.md, línea %s"
                             % ", ".join(map(str, ls or ["?"])))
        i = orden.index(nivel)
        despues = huecos + engarces
        if i + 1 < len(orden) and orden[i + 1] in con_minimo:
            despues = max(despues, minimo)
        if despues > huecos:
            durante["huecos"] = despues
            notas.append("el hueco %d se gana dentro%s" % (despues, " (al vencer al Xigantón)" if jefe else ""))
        elif jefe:
            notas.append("hay jefe elemental, pero no sé deducir qué hueco da: ver docs/RUTA_DEMO.md, líneas %s"
                         % ", ".join(map(str, lineas_ruta("hueco") or ["?"])))
        if nivel not in con_minimo and huecos > base and minimo > base:
            notas.append("%s no está en la lista de mínimos de lanzador_progresion.gd: los %d huecos vienen del engarce guardado; abierto suelto da %d" % (nivel, huecos, base))
        for clase in tengo:
            tengo[clase].update(durante[clase])
        huecos = despues
        salida[etapa] = {"niveles": niveles, "entrar": entrar, "durante": durante, "notas": notas}
    return salida


def texto_etapas(et):
    lin = ["ETAPAS DE LA RUTA (leído de nucleo/niveles.gd, magia/lanzador/ y los mapas; «ganado durante» supone que se abre el cofre)"]

    def de_cofre(d):
        return ", ".join("%s%s" % (nombre_glifo(x), " (si abrió su cofre)" if o.startswith("cofre") else "") for x, o in d.items())

    for etapa, e in et.items():
        a, d = e["entrar"], e["durante"]
        lin.append("")
        lin.append("%s · %s" % (etapa, ", ".join(e["niveles"])))
        lin.append("  al entrar:      sellos %s · glifos %s · %d huecos por página" % (
            de_cofre(a["sellos"]) or "ninguno", de_cofre(a["glifos"]) or "ninguno", a["huecos"]))
        gana = ["%s %s [%s]" % (tipo, nombre_glifo(x), o) for tipo, cl in (("sello", "sellos"), ("glifo", "glifos")) for x, o in d[cl].items()]
        if d["huecos"]:
            gana.append("hueco %d" % d["huecos"])
        lin.append("  ganado durante: " + ("; ".join(gana) if gana else "nada"))
        lin.extend("  nota: " + n for n in e["notas"])
    return "\n".join(lin)


# ------------------------------------------------------------------------------------------------ leyenda y plano

def _c(color, icono="", texto="", paso="si", premio=False):
    return {"color": color, "icono": icono, "texto": texto, "paso": paso, "premio": premio}


_SUELO = "#d6ccb8"
COMUN = {
    ".": _c(_SUELO), "#": _c("#60544a", "", "roca / muro", "no"), "J": _c(_SUELO, "jugadora", "jugadora"),
    "C": _c(_SUELO, "cofre", "cofre", premio=True), "E": _c(_SUELO, "epico", "cofre épico", premio=True),
    "B": _c(_SUELO, "brasero", "brasero apagado", "no"), "F": _c(_SUELO, "fuego", "brasero encendido", "no"),
    "H": _c(_SUELO, "reja", "reja: para los hechizos", "abrible"), "P": _c("#967854", "", "puerta", "abrible"),
    "~": _c("#6096b0", "agua", "agua (no se pisa)", "no"), "G": _c(_SUELO, "goblin", "goblin"), "L": _c(_SUELO, "limo", "limo"),
    "R": _c(_SUELO, "roca", "roca pequeña (se empuja)", "abrible"), "k": _c("#78726a", "", "roca que tapa la vista", "no"),
    "p": _c("#96928a", "", "piedra (no arde)", "no"), "z": _c(_SUELO, "zarzas", "zarzas (arden)", "abrible"),
    "r": _c("#967042", "zarzas", "raíces secas (arden)", "abrible"), "_": _c("#28221e", "", "grieta / sima", "no"),
    "h": _c(_SUELO, "ceniza", "restos de hoguera (pista)"), "c": _c(_SUELO, "cuerda", "poste con cuerda", "no"),
    "u": _c("#b28454", "", "puente levantado", "abrible"), "S": _c("#aaa69c", "estatua", "estatua", "no"),
    "m": _c("#b05c34", "", "mecha de resina (arde y corre)"), "v": _c(_SUELO, "vagoneta", "vagoneta", "no"),
}
COLORES_FLECHA = {"naranja": "#e25c28", "rojo": "#c44634", "azul": "#5296dc", "gris": "#5c5864", "verde": "#549654", "morado": "#804696"}


def color_css(c, donde=""):
    if isinstance(c, str):
        c = COLORES_FLECHA.get(plano_texto(c), c)
        if re.fullmatch(r"#[0-9a-fA-F]{6}", c):
            return c
    elif isinstance(c, (list, tuple)) and len(c) == 3 and all(isinstance(v, int) and 0 <= v <= 255 for v in c):
        return "#%02x%02x%02x" % tuple(c)
    raise Fallo("color no válido%s: %r" % (donde, c))


def leyenda_de(puzle):
    ley = {k: dict(v) for k, v in COMUN.items()}
    for ch, d in (puzle.get("leyenda") or {}).items():
        comun = COMUN.get(ch)
        icono = d.get("icono", "")
        icono = {"J": "jugadora", "G": "goblin"}.get(icono, icono)
        texto = d.get("texto", "")
        paso = d.get("paso")
        if paso is None:
            if re.search(r"no se (pasa|pisa)|^muro\b", texto):
                paso = "no"
            elif comun and texto and comun["icono"] == icono:       # sin texto es una casilla de fondo: no hereda
                paso = comun["paso"]
            else:
                paso = "abrible" if icono == "reja" else "si"
        ley[ch] = {"color": color_css(d.get("color", _SUELO), " en la leyenda «%s»" % ch), "icono": icono, "texto": texto, "paso": paso,
                   "premio": bool(d.get("premio", icono in ("cofre", "epico")))}
    return ley


def premios_fuera(filas, ley):
    """Casillas de premio a las que no se llega desde la jugadora, andando o abriendo lo «abrible»."""
    celdas = {(x, y): ley[ch] for y, f in enumerate(filas) for x, ch in enumerate(f) if ch != " " and ch in ley}
    visto = {c for c, d in celdas.items() if d["icono"] == "jugadora"}
    cola = deque(visto)
    while cola:
        x, y = cola.popleft()
        for v in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if v in celdas and v not in visto and (celdas[v]["paso"] != "no" or celdas[v]["premio"]):
                visto.add(v)
                if not celdas[v]["premio"] or celdas[v]["paso"] != "no":
                    cola.append(v)
    return sorted(c for c, d in celdas.items() if d["premio"] and c not in visto)


# ------------------------------------------------------------------------------------------------ medir texto (Arial negrita)

_ANCHOS = dict(zip(" !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~", [
    278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556,
    333, 333, 584, 584, 584, 611, 975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611, 833, 722, 778, 667, 778, 722, 667,
    611, 722, 667, 944, 667, 667, 611, 333, 278, 333, 584, 556, 333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278, 556, 278, 889,
    611, 611, 611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584]))
_OTROS = {"·": 278, "«": 556, "»": 556, "¿": 611, "¡": 333, "×": 584, "—": 1000, "–": 556, "…": 1000, "→": 1000}


def ancho(texto, tam):
    total = 0
    for ch in texto:
        total += _ANCHOS.get(ch) or _OTROS.get(ch) or _ANCHOS.get(unicodedata.normalize("NFD", ch)[0], 750)
    return total * tam / 1000.0


def partir(texto, tam, maximo):
    """Parte en renglones que caben; una palabra más larga que el renglón se corta."""
    renglones, actual = [], ""
    for palabra in str(texto).split(" "):
        junto = (actual + " " + palabra) if actual else palabra
        if ancho(junto, tam) <= maximo:
            actual = junto
            continue
        if actual:
            renglones.append(actual)
        while ancho(palabra, tam) > maximo and len(palabra) > 1:
            corte = len(palabra) - 1
            while corte > 1 and ancho(palabra[:corte], tam) > maximo:
                corte -= 1
            renglones.append(palabra[:corte])
            palabra = palabra[corte:]
        actual = palabra
    renglones.append(actual)
    return renglones


# ------------------------------------------------------------------------------------------------ lámina en SVG

W, H = 1560, 600
FONDO, TINTA, GRIS, VERDE = "#f3ead6", "#3a2c22", "#78685a", "#549654"


def _rect(x, y, w, h, relleno, borde="none", grosor=1):
    return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="%s"/>' % (x, y, w, h, relleno, borde, grosor)


def _linea(x1, y1, x2, y2, color, grosor):
    return '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%s"/>' % (x1, y1, x2, y2, color, grosor)


def _elipse(cx, cy, rx, ry, relleno, borde="none", grosor=1):
    return '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" stroke="%s" stroke-width="%s"/>' % (cx, cy, rx, ry, relleno, borde, grosor)


def _poli(puntos, relleno, borde=TINTA):
    return '<polygon points="%s" fill="%s" stroke="%s"/>' % (" ".join("%.1f,%.1f" % p for p in puntos), relleno, borde)


def _texto(x, y, texto, tam, color=TINTA, centro=False):
    """(x, y) = arriba a la izquierda, como en las láminas de antes."""
    ancla = ' text-anchor="middle"' if centro else ""
    return '<text x="%.1f" y="%.1f" font-size="%.1f" fill="%s" xml:space="preserve"%s>%s</text>' % (x, y + 0.905 * tam, tam, color, ancla, escape(texto))


def simbolo(s, cx, cy, t):
    r = t * 0.32
    o = []
    if s in ("fuego", "brasero"):
        o.append(_poli([(cx - r, cy - r * .2), (cx + r, cy - r * .2), (cx + r * .6, cy + r), (cx - r * .6, cy + r)], "#5c6068"))
        if s == "fuego":
            o.append(_poli([(cx - r * .6, cy - r * .2), (cx, cy - r * 1.5), (cx + r * .6, cy - r * .2)], "#e25c28"))
    elif s in ("cofre", "epico"):
        o.append(_rect(cx - r, cy - r * .7, 2 * r, 1.4 * r, "#b28454" if s == "cofre" else "#804696", TINTA, 2))
        o.append(_linea(cx - r, cy - r * .1, cx + r, cy - r * .1, TINTA, 2))
    elif s == "jugadora":
        o.append(_elipse(cx, cy, r, r, "#c44634", TINTA, 2))
    elif s == "goblin":
        o.append(_poli([(cx - r * 1.15, cy - r), (cx - r * .3, cy - r * .5), (cx + r * .3, cy - r * .5), (cx + r * 1.15, cy - r),
                        (cx + r * .7, cy + r * .2), (cx, cy + r), (cx - r * .7, cy + r * .2)], "#6f9a3c"))
        for dx in (-.32, .32):
            o.append(_elipse(cx + dx * r, cy, r * .13, r * .13, TINTA))
    elif s == "limo":
        o.append(_elipse(cx, cy + r * .05, r, r * .75, "#5296dc", TINTA, 2))
    elif s == "ceniza":
        o.append(_elipse(cx, cy, r, r * .5, "#6e6862", TINTA))
    elif s == "hueco":
        o.append(_linea(cx - r, cy, cx + r, cy, "#b05c34", 2))
        o.append(_texto(cx, cy - 8, "?", min(13, t * .7), centro=True))
    elif s == "reja":
        for k in (-2, -1, 0, 1, 2):
            o.append(_linea(cx + k * r * .5, cy - t / 2 + 2, cx + k * r * .5, cy + t / 2 - 2, "#5c6068", 3 if t > 30 else 2))
    elif s == "cuerda":
        o.append(_elipse(cx, cy, r * .5, r * .5, "#5c4634"))
        o.append(_linea(cx, cy, cx, cy + t / 2, "#967854", 3))
    elif s == "vagoneta":
        o.append(_rect(cx - r, cy - r * .6, 2 * r, 1.2 * r, "#5c6068", TINTA))
    elif s == "agua":
        for dy in (-.35, .35):
            y = cy + dy * r
            o.append('<path d="M%.1f %.1f q%.1f %.1f %.1f 0 t%.1f 0" fill="none" stroke="#dcecf2" stroke-width="2"/>' % (cx - r, y, r / 2, -r / 2, r, r))
    elif s == "roca":
        o.append(_poli([(cx - r, cy + r * .6), (cx - r * .7, cy - r * .4), (cx, cy - r * .8), (cx + r * .8, cy - r * .3), (cx + r, cy + r * .6)], "#96928a"))
    elif s == "zarzas":
        for a, b, c, d in ((-1, .8, .3, -.9), (1, .8, -.3, -.9), (-.9, -.2, .9, .2)):
            o.append(_linea(cx + a * r, cy + b * r, cx + c * r, cy + d * r, "#4c3a24", 3 if t > 30 else 2))
    elif s == "estatua":
        o.append(_rect(cx - r * .55, cy - r * .2, r * 1.1, r * 1.2, "#8a867c", TINTA))
        o.append(_elipse(cx, cy - r * .55, r * .42, r * .42, "#8a867c", TINTA))
    elif s:
        tam = max(9.0, min(16.0, t * .6))
        o.append(_texto(cx, cy - tam * .56, s, tam, centro=True))
    return "".join(o)


def pasos_de(s):
    """Los pasos de una solución (la forma simple es un solo paso); None si `pasos` está mal."""
    if not isinstance(s, dict):
        return None
    if "pasos" not in s:
        return [s]
    pasos = s["pasos"]
    if not isinstance(pasos, list) or not pasos or not all(isinstance(x, dict) and "pasos" not in x for x in pasos):
        return None
    return pasos


def texto_paso(s):
    if s.get("sin_hechizo"):
        return "sin hechizo"
    glifos = [nombre_glifo(id_glifo(g)) for g in s.get("glifos") or []]
    partes = [str(s.get("sello", "")).capitalize()]
    for g in dict.fromkeys(glifos):
        partes.append("%s ×%d" % (g, glifos.count(g)) if glifos.count(g) > 1 else g)
    return " + ".join(partes)


def textos_de_soluciones(p):
    return list(dict.fromkeys(", y después ".join(map(texto_paso, pasos_de(s))) for s in p.get("soluciones") or [] if pasos_de(s)))


def bloque_soluciones(p):
    """El bloque que la lámina añade cuando alguna solución va por pasos (si `textos` no trae ya uno con ese título)."""
    if any(isinstance(b, list) and b and str(b[0]).strip().lower() == "soluciones" for b in p.get("textos") or []):
        return []
    if not any(isinstance(s, dict) and "pasos" in s for s in p.get("soluciones") or []):
        return []
    return [["Soluciones", ["· " + x for x in textos_de_soluciones(p)]]]


def lamina(p):
    """(svg, avisos) de un puzle."""
    filas, ley, avisos = p["filas"], leyenda_de(p), []
    o = [_rect(0, 0, W, H, FONDO)]
    tam_t = 22.0
    while ancho(p["titulo"], tam_t) > W - 36 and tam_t > 12:
        tam_t -= 1
    if tam_t < 22:
        avisos.append("el título no cabe a tamaño normal: sale a %d" % tam_t)
    o.append(_texto(18, 12, p["titulo"], tam_t))
    cols, rows = max(len(f) for f in filas), len(filas)
    t = int(min(560 / cols, 470 / rows))
    if t < 18:
        avisos.append("el plano es demasiado grande: las casillas salen de %d px" % t)
    x0, y0, usados = 24, 56, []
    for j, fila in enumerate(filas):
        for i, ch in enumerate(fila):
            if ch == " ":
                continue
            d = ley[ch]
            o.append(_rect(x0 + i * t, y0 + j * t, t, t, d["color"], "#bab09e"))
            o.append(simbolo(d["icono"], x0 + i * t + t / 2, y0 + j * t + t / 2, t))
            if d["texto"] and ch != "." and ch not in usados:
                usados.append(ch)
    notas = []
    for f in p.get("flechas") or []:
        col = color_css(f.get("color", "naranja"), " en una flecha")
        (ax, ay), (bx, by) = [(x0 + c[0] * t + t / 2, y0 + c[1] * t + t / 2) for c in (f["de"], f["a"])]
        o.append(_linea(ax, ay, bx, by, col, 4) + _elipse(bx, by, 6, 6, col))
        if f.get("que") and (col, f["que"]) not in notas:
            notas.append((col, f["que"]))
    # Leyenda: entre el plano y la raya de los textos; si no cabe a lo alto, se encoge.
    lx, ly = x0 + cols * t + 24, 60
    hueco_texto = 968 - (lx + 30)
    o.append(_texto(lx, ly - 4, "Leyenda", 16, GRIS))
    for escala in (1.0, .92, .85, .77, .7):
        tam, alto = 13 * escala, 28 * escala
        entradas = [(ch, None, partir(ley[ch]["texto"], tam, hueco_texto)) for ch in usados] + [(None, c, partir(q, tam, hueco_texto)) for c, q in notas]
        total = sum(max(alto, len(r) * tam * 1.2 + 4) for _, _, r in entradas)
        if total <= H - 90:
            break
    if escala < .85 or total > H - 90:
        avisos.append("la leyenda no cabe bien (%d entradas): sobran casillas distintas o notas de flecha" % len(entradas))
    ly += 24
    for ch, col, renglones in entradas:
        lado = 22 * escala
        if ch is None:
            o.append(_linea(lx, ly + lado / 2, lx + 22, ly + lado / 2, col, 4))
        else:
            o.append(_rect(lx + (22 - lado) / 2, ly, lado, lado, ley[ch]["color"], "#bab09e"))
            o.append(simbolo(ley[ch]["icono"], lx + 11, ly + lado / 2, lado))
        for k, r in enumerate(renglones):
            o.append(_texto(lx + 30, ly + 3 * escala + k * tam * 1.2, r, tam))
        ly += max(alto, len(renglones) * tam * 1.2 + 4)
    # Textos de la derecha.
    tx = 1000
    o.append(_linea(tx - 20, 50, tx - 20, H - 20, "#c8bca6", 2))
    bloques = p.get("textos") or []
    ancho_t = W - 18 - tx
    largos = [l for _, lineas in bloques for l in lineas if ancho(l, 15) > ancho_t]
    bloques = list(bloques) + bloque_soluciones(p)
    for escala in (1.0, .93, .87, .8, .73, .66):
        partidos = [(cab, [r for l in lineas for r in partir(l, 15 * escala, ancho_t)]) for cab, lineas in bloques]
        total = sum((24 + 20 * len(r) + 10) * escala for _, r in partidos) - 10 * escala
        if total <= H - 74:
            break
    if largos:
        avisos.append("textos que no caben en un renglón (se parten solos): «%s»%s" % (largos[0], " y %d más" % (len(largos) - 1) if len(largos) > 1 else ""))
    if escala < 1 or total > H - 74:
        avisos.append("los textos no caben a lo alto: salen al %d %% de su tamaño%s" % (round(escala * 100), " y aun así se cortan" if total > H - 74 else ""))
    ty = 60
    for cab, renglones in partidos:
        o.append(_texto(tx, ty, cab, 16 * escala, VERDE))
        ty += 24 * escala
        for r in renglones:
            o.append(_texto(tx, ty, r, 15 * escala))
            ty += 20 * escala
        ty += 10 * escala
    svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" font-family="Arial" font-weight="bold">%s</svg>' % (W, H, W, H, "".join(o))
    return svg, avisos


# ------------------------------------------------------------------------------------------------ comprobar

def cargar_tanda(tanda):
    if not re.fullmatch(r"[a-z0-9_]+", tanda or ""):
        raise Fallo("El nombre de la tanda solo admite minúsculas, cifras y _ : %r" % tanda)
    p = raiz_conceptos() / tanda / "tanda.json"
    if not p.is_file():
        raise Fallo("No existe %s (créala con: nueva %s \"<título>\")" % (p, tanda))
    d = leer_json(p)
    if not isinstance(d, dict) or not isinstance(d.get("puzles"), list) or not d["puzles"]:
        raise Fallo("%s necesita «titulo» y una lista «puzles» con algo dentro" % p)
    return d


def forma_de(glifos, cat):
    """(para saber si dos soluciones son distintas, la que manda en el hechizo)."""
    conj = sorted({g for g in glifos if cat.get(g) != "tiempo"})
    firma = "+".join(nombre_glifo(g) for g in conj) or "toque"
    for c in ("forma", "lugar"):
        for g in conj:
            if cat.get(g) == c:
                return firma, nombre_glifo(g)
    if any(cat.get(g) == "viaje" for g in conj):
        return firma, "Flecha"
    return firma, nombre_glifo(conj[0]) if conj else "toque"


def comprobar(datos):
    """(errores, avisos)."""
    reg, et = reglas(), etapas()
    errores, avisos = [], []
    if not str(datos.get("titulo", "")).strip():
        errores.append("tanda: falta «titulo»")
    ids, principales, de_tanda = set(), [], []
    for n, p in enumerate(datos["puzles"], 1):
        if not isinstance(p, dict):
            errores.append("puzle %d: no es un objeto" % n)
            continue
        pid = str(p.get("id", ""))
        quien = pid or "puzle %d" % n
        err = lambda m: errores.append("%s: %s" % (quien, m))  # noqa: E731
        avi = lambda m: avisos.append("%s: %s" % (quien, m))  # noqa: E731
        if not re.fullmatch(r"[a-z0-9_]+", pid):
            err("«id» vacío o con otra cosa que minúsculas, cifras y _")
        elif pid in ids:
            err("id repetido")
        elif pid in reg["fuera_ruta"]:
            err("está en la lista «Fuera de la ruta» de DECISIONES_VIGENTES: no se vuelve a poner")
        ids.add(pid)
        if not str(p.get("titulo", "")).strip():
            err("falta «titulo»")
        rec = (p.get("analisis") or {}).get("recomendacion", "")
        if rec not in reg["recomendaciones"]:
            err("el laboratorio no entiende la recomendación «%s» (vale: %s)" % (rec, ", ".join(sorted(reg["recomendaciones"]))))
        if not str(p.get("fallo", "")).strip():
            avi("falta «fallo»: qué enseña fallar")
        # plano
        filas_p = p.get("filas")
        if isinstance(filas_p, list):
            blancos = [(y, x) for y, f in enumerate(filas_p) if isinstance(f, str) for x, ch in enumerate(f) if ch == " "]
            if blancos:
                avi("hueco en blanco en «filas» en %s%s (contando desde 0, como las flechas)" % (
                    ", ".join("fila %d columna %d" % b for b in blancos[:4]), " y %d más" % (len(blancos) - 4) if len(blancos) > 4 else ""))
        dibujable = False
        try:
            ley = leyenda_de(p)
            filas = p.get("filas")
            if not isinstance(filas, list) or not filas or not all(isinstance(f, str) and f for f in filas):
                err("falta «filas» (lista de renglones de letras)")
            else:
                dibujable = True
                if len({len(f) for f in filas}) > 1:
                    err("las filas no miden lo mismo: %s" % ", ".join(str(len(f)) for f in filas))
                sin = sorted({ch for f in filas for ch in f if ch != " " and ch not in ley})
                if sin:
                    err("letras sin leyenda: %s" % " ".join(sin))
                    dibujable = False
                if not any(ley.get(ch, {}).get("icono") == "jugadora" for f in filas for ch in f):
                    err("no hay jugadora en el plano (J)")
                else:
                    for x, y in premios_fuera(filas, ley):
                        avi("al premio de la casilla (%d, %d) no se llega andando ni abriendo nada" % (x, y))
            for f in p.get("flechas") or []:
                color_css(f.get("color", "naranja"), " en una flecha")
                for k in ("de", "a"):
                    c = f.get(k)
                    if not (isinstance(c, list) and len(c) == 2 and dibujable and 0 <= c[1] <= len(filas) - 1 and 0 <= c[0] <= len(filas[int(c[1])]) - 1):
                        err("flecha con «%s» fuera del plano: %r" % (k, c))
                        dibujable = False
        except Fallo as e:
            err(str(e))
            dibujable = False
        bloques = p.get("textos") or []
        if len(bloques) > 4:
            err("hay %d bloques de texto y caben 4" % len(bloques))
        if not all(isinstance(b, list) and len(b) == 2 and isinstance(b[1], list) for b in bloques):
            err("cada bloque de «textos» es [título, [líneas]]")
            dibujable = False
        if dibujable and str(p.get("titulo", "")):
            for m in lamina(p)[1]:
                avi(m)
        # soluciones
        etapa = p.get("etapa")
        if etapa not in et:
            err("etapa «%s» desconocida (%s)" % (etapa, " | ".join(et)))
            continue
        a, d = et[etapa]["entrar"], et[etapa]["durante"]
        sols = p.get("soluciones") or []
        if not sols:
            err("no tiene «soluciones»")
        firmas, comunes, hechizos, con_pasos = [], [], 0, False
        for k, s in enumerate(sols, 1):
            pasos = pasos_de(s)
            if pasos is None:
                err("solución %d: «pasos» es una lista de {sello, glifos, como} o {sin_hechizo, como}" % k)
                continue
            con_pasos = con_pasos or len(pasos) > 1
            formas_paso, mandan, usados, con_hechizo = set(), set(), set(), False
            for j, paso in enumerate(pasos, 1):
                if paso.get("sin_hechizo"):
                    formas_paso.add("sin hechizo")
                    mandan.add("sin hechizo")
                    continue
                con_hechizo = True
                donde = "solución %d" % k + (", paso %d" % j if "pasos" in s else "")
                sello = plano_texto(paso.get("sello", ""))
                glifos = [id_glifo(g) for g in paso.get("glifos") or []]
                if sello not in SELLOS:
                    err("%s: sello «%s» desconocido (o marca «sin_hechizo»)" % (donde, paso.get("sello", "")))
                elif sello not in a["sellos"]:
                    if sello in d["sellos"]:
                        avi("%s usa el sello %s, que se gana dentro de %s: el puzle tiene que ir después" % (donde, sello, etapa))
                    else:
                        notas = [x for x in et[etapa]["notas"] if sello in x]
                        err("%s: el sello %s no se tiene en %s%s" % (donde, sello, etapa, " (%s)" % notas[0] if notas else ""))
                for g in sorted(set(glifos)):
                    if g in reg["fuera_demo"]:
                        err("%s: %s está fuera de la demo (ni barrera ni altura)" % (donde, nombre_glifo(g)))
                    elif g not in NOMBRES_GLIFO:
                        err("%s: glifo «%s» desconocido" % (donde, g))
                    elif g not in a["glifos"]:
                        if g in d["glifos"]:
                            avi("%s usa %s, que se gana dentro de %s: el puzle tiene que ir después del cofre" % (donde, nombre_glifo(g), etapa))
                        else:
                            err("%s: %s no se tiene en %s" % (donde, nombre_glifo(g), etapa))
                formas = sorted({g for g in glifos if reg["categorias"].get(g) == "forma"})
                if len(formas) > 1:
                    err("%s: dos formas en el mismo hechizo (%s); solo cabe una" % (donde, " + ".join(map(nombre_glifo, formas))))
                if len(glifos) > reg["max_glifos"]:
                    err("%s: %d glifos y un hechizo lleva %d como máximo" % (donde, len(glifos), reg["max_glifos"]))
                elif len(glifos) > (d["huecos"] or a["huecos"]):
                    err("%s: %d glifos y en %s hay %d huecos" % (donde, len(glifos), etapa, d["huecos"] or a["huecos"]))
                elif len(glifos) > a["huecos"]:
                    avi("%s necesita %d huecos, y el %dº se gana dentro de %s" % (donde, len(glifos), len(glifos), etapa))
                firma, principal = forma_de(glifos, reg["categorias"])
                formas_paso.add(firma)
                mandan.add(principal)
                usados |= set(glifos)
            hechizos += con_hechizo
            firmas.append(frozenset(formas_paso))
            principales.append(mandan)
            comunes.append(usados)
            de_tanda.append(usados)
        if firmas and len(set(firmas)) < 3:
            avi("solo %d solución(es) realmente distinta(s) (%s); hacen falta 3" % (
                len(set(firmas)), ", ".join(sorted(" y ".join(sorted(f)) for f in set(firmas)))))
        if len(comunes) > 1 and hechizos:
            mismo = set.intersection(*comunes)
            if mismo:
                avi("todas las soluciones llevan %s" % ", ".join(sorted(map(nombre_glifo, mismo))))
        if con_pasos and len(firmas) > 1:
            paso_fijo = set.intersection(*map(set, firmas)) - {"sin hechizo"}
            if paso_fijo:
                avi("todas las soluciones pasan por el mismo paso obligatorio (%s)" % ", ".join(sorted(paso_fijo)))
    if len(principales) >= 3:
        for f in sorted(set().union(*principales)):
            veces = sum(f in m for m in principales)
            if veces * 2 > len(principales):
                avisos.append("tanda: la forma «%s» está en %d de %d soluciones" % (f, veces, len(principales)))
    if len(datos["puzles"]) > 1 and de_tanda:
        mismo = set.intersection(*de_tanda)
        if mismo:
            avisos.append("tanda: todas las soluciones llevan %s" % ", ".join(sorted(map(nombre_glifo, mismo))))
    return errores, avisos


def informe(errores, avisos):
    for e in errores:
        print("ERROR  " + e)
    for a in avisos:
        print("AVISO  " + a)
    print("%d errores, %d avisos" % (len(errores), len(avisos)))


# ------------------------------------------------------------------------------------------------ dibujar

def buscar_edge():
    candidatos = [os.environ.get("MS_EDGE"), shutil.which("msedge")]
    for v in ("ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA"):
        if os.environ.get(v):
            candidatos.append(os.path.join(os.environ[v], "Microsoft", "Edge", "Application", "msedge.exe"))
    for c in candidatos:
        if c and os.path.isfile(c):
            return c
    raise Fallo("No encuentro Microsoft Edge (se puede dar la ruta en MS_EDGE)")


_RECORTAR = r"""param([string]$Lista)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$d = Get-Content -LiteralPath $Lista -Raw -Encoding UTF8 | ConvertFrom-Json
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$par = New-Object Drawing.Imaging.EncoderParameters 1
$par.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]92)
foreach ($hoja in $d.hojas) {
    $png = [Drawing.Bitmap]::FromFile($hoja.png)
    $i = 0
    foreach ($salida in $hoja.salidas) {
        $r = New-Object Drawing.Rectangle 0, ($i * $d.alto), $d.ancho, $d.alto
        if ($r.Bottom -gt $png.Height -or $r.Right -gt $png.Width) { throw "La captura mide $($png.Width)x$($png.Height) y no llega" }
        $trozo = $png.Clone($r, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $trozo.Save($salida, $codec, $par)
        $trozo.Dispose()
        $i++
    }
    $png.Dispose()
}
"""

POR_HOJA = 12


def dibujar(laminas):
    """laminas = [(svg, ruta_jpg)]. Un solo Edge por cada POR_HOJA láminas y un solo PowerShell para recortar."""
    edge = buscar_edge()
    tmp = Path(tempfile.mkdtemp(prefix="tanda_puzles_"))
    try:
        hojas = []
        for h in range(0, len(laminas), POR_HOJA):
            grupo = laminas[h:h + POR_HOJA]
            html = tmp / ("hoja%d.html" % h)
            png = tmp / ("hoja%d.png" % h)
            html.write_text("<!doctype html><meta charset='utf-8'><style>html,body{margin:0;padding:0;background:#fff;overflow:hidden}"
                            "svg{display:block}</style>" + "".join(s for s, _ in grupo), encoding="utf-8")
            orden = [edge, "--headless", "--disable-gpu", "--no-first-run", "--no-default-browser-check", "--disable-extensions",
                     "--hide-scrollbars", "--force-device-scale-factor=1", "--user-data-dir=%s" % (tmp / "perfil"),
                     "--window-size=%d,%d" % (W, H * len(grupo) + 200), "--screenshot=%s" % png, html.as_uri()]
            r = subprocess.run(orden, capture_output=True, timeout=90)
            fin = time.time() + 20
            while not (png.is_file() and png.stat().st_size) and time.time() < fin:
                time.sleep(0.2)
            if not png.is_file():
                raise Fallo("Edge no ha sacado la imagen (código %s): %s" % (r.returncode, r.stderr.decode("utf-8", "replace")[-400:]))
            hojas.append({"png": str(png), "salidas": [str(j) for _, j in grupo]})
        escribir_json(tmp / "lista.json", {"ancho": W, "alto": H, "hojas": hojas})
        (tmp / "recortar.ps1").write_text(_RECORTAR, encoding="utf-8-sig")
        r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(tmp / "recortar.ps1"), str(tmp / "lista.json")],
                           capture_output=True, timeout=90)
        if r.returncode:
            raise Fallo("No se ha podido pasar a JPG: %s" % r.stderr.decode("cp850", "replace")[-600:])
    finally:
        for _ in range(20):          # Edge tarda un momento en soltar su perfil
            shutil.rmtree(tmp, ignore_errors=True)
            if not tmp.exists():
                break
            time.sleep(0.25)


# ------------------------------------------------------------------------------------------------ órdenes

def receta_de(p):
    return " · ".join(textos_de_soluciones(p)) + "."


def salidas_de(p):
    """Lo que va a conceptos.json y analisis.json, con una huella de todo lo que se ve."""
    an = {k: str((p.get("analisis") or {}).get(k, "")) for k in ("existe", "falta", "riesgo", "mejora", "coste", "recomendacion")}
    c = {"id": p["id"], "titulo": p["titulo"], "nivel": str(p.get("nivel", "")), "sala": 0, "receta": p.get("receta") or receta_de(p),
         "objetivo": str(p.get("objetivo", "")), "antes": str(p.get("antes", "")), "solucion": str(p.get("solucion", "")),
         "reutilizacion_y_trabajo_pendiente": p.get("pendiente") or "Qué falta: " + an["falta"]}
    visto = [c, an, p.get("filas"), leyenda_de(p), p.get("textos"), p.get("flechas")]
    if bloque_soluciones(p):
        visto.append(bloque_soluciones(p))
    c["huella"] = hashlib.sha1(json.dumps(visto, ensure_ascii=False, sort_keys=True).encode("utf-8")).hexdigest()[:12]
    return c, an


def decisiones(carpeta):
    p = carpeta / "revision.json"
    return leer_json(p) if p.is_file() else {}


def decididos_que_cambian(carpeta, conceptos, analisis):
    rev = decisiones(carpeta)
    decididos = dict(rev.get("puzles", {}))
    decididos.update(rev.get("puzles_juego", {}))
    if not decididos:
        return []
    viejos, viejo_an = {}, {}
    if (carpeta / "conceptos.json").is_file():
        viejos = {str(x.get("id")): x for x in leer_json(carpeta / "conceptos.json").get("puzzles", [])}
    if (carpeta / "analisis.json").is_file():
        viejo_an = leer_json(carpeta / "analisis.json").get("puzles", {})
    nuevos = {c["id"]: c for c in conceptos}
    salida = []
    for pid, r in decididos.items():
        estaba = "«%s»" % r.get("decision", "")
        if pid not in nuevos:
            salida.append("%s estaba %s y ya no está en la tanda" % (pid, estaba))
            continue
        v, n = viejos.get(pid), nuevos[pid]
        if v is None:
            continue
        if "huella" in v:
            cambia = v["huella"] != n["huella"]
        else:
            cambia = any(v.get(k) != n[k] for k in n if k != "huella") or viejo_an.get(pid) != analisis[pid]
        if cambia:
            salida.append("%s ya estaba %s y ha cambiado: su decisión se queda, pero hay que volver a mirarlo" % (pid, estaba))
    return salida


def escribir_cmd(tanda, titulo):
    carpeta = raiz_conceptos() / tanda
    if os.environ.get("MS_CONCEPTOS"):
        destino = carpeta / ("revisar_conceptos_%s.cmd" % tanda)
        base, argumento, godot = str(raiz()), carpeta.resolve().as_posix(), str(raiz() / "tools" / "Godot_v4.7.2-stable_win64.exe")
        cd = 'cd /d "%s"' % base
        argumento = argumento.replace("%", "%%")
    else:
        destino = raiz() / "tools" / ("revisar_conceptos_%s.cmd" % tanda)
        cd, argumento, godot = 'cd /d "%~dp0.."', "res://docs/conceptos/" + tanda, "%~dp0Godot_v4.7.2-stable_win64.exe"
    corto = unicodedata.normalize("NFD", titulo).encode("ascii", "ignore").decode("ascii")
    corto = re.sub(r"[^A-Za-z0-9 .,:;_-]", "", corto)
    if destino.parent.is_dir():
        lineas = ["@echo off", "rem Tanda de conceptos %s: %s. Laboratorio de revision de conceptos." % (tanda, corto), cd,
                  'start "" "%s" --path . res://laboratorios/LabRevisionConceptos.tscn -- %s' % (godot, argumento), ""]
        destino.write_bytes("\r\n".join(lineas).encode("utf-8" if os.environ.get("MS_CONCEPTOS") else "ascii", "replace"))
    return destino


def orden_generar(tanda):
    datos = cargar_tanda(tanda)
    errores, avisos = comprobar(datos)
    informe(errores, avisos)
    if errores:
        print("No se genera nada.")
        return 1
    carpeta = raiz_conceptos() / tanda
    conceptos, analisis, laminas = [], {}, []
    for p in datos["puzles"]:
        c, an = salidas_de(p)
        conceptos.append(c)
        analisis[p["id"]] = an
        laminas.append((lamina(p)[0], (carpeta / (p["id"] + ".jpg")).resolve()))
    cambiados = decididos_que_cambian(carpeta, conceptos, analisis)
    dibujar(laminas)
    escribir_json(carpeta / "conceptos.json", {"puzzles": conceptos})
    escribir_json(carpeta / "analisis.json", {
        "fecha": str(datos.get("fecha") or datetime.date.today().isoformat()), "autor": "Claude", "titulo": datos["titulo"], "juego": False,
        "etiqueta_recomendacion": "Claude recomienda", "nota": str(datos.get("nota", "")), "puzles": analisis})
    cmd = escribir_cmd(tanda, datos["titulo"])
    for c in cambiados:
        print("OJO    " + c)
    print("%d láminas en %s" % (len(laminas), carpeta))
    print("Revisar: %s" % cmd)
    return 0


def orden_nueva(tanda, titulo):
    if not re.fullmatch(r"[a-z0-9_]+", tanda or ""):
        raise Fallo("El nombre de la tanda solo admite minúsculas, cifras y _ : %r" % tanda)
    carpeta = raiz_conceptos() / tanda
    if (carpeta / "tanda.json").exists() or (carpeta / "conceptos.json").exists():
        raise Fallo("La tanda %s ya existe en %s: no se sobrescribe" % (tanda, carpeta))
    carpeta.mkdir(parents=True, exist_ok=True)
    escribir_json(carpeta / "tanda.json", {
        "titulo": titulo, "nota": "Plano de arriba en casillas; esquema, no el aspecto final. Lo rechazado no se monta.",
        "fecha": datetime.date.today().isoformat(),
        "puzles": [{
            "id": "ejemplo", "titulo": "1 · El brasero tras la sima (ejemplo)", "nivel": "Bosque 01, sitio por elegir", "etapa": "bosque01",
            "filas": ["#########", "####C####", "####P####", "#....._B#", "#.J.R._.#", "#########"],
            "leyenda": {"P": {"color": "#967854", "texto": "puerta: abre con el brasero", "paso": "abrible"}},
            "textos": [["Qué enseña", ["Que el fuego actúa a distancia."]], ["La solución", ["Encender el brasero del otro lado."]]],
            "flechas": [{"de": [2, 4], "a": [7, 3], "color": "naranja", "que": "fuego al brasero"}],
            "objetivo": "Enseñar a apuntar a algo que no se pisa.",
            "antes": "Una puerta cerrada y un brasero apagado al otro lado de una sima.",
            "solucion": "Encender el brasero.",
            "fallo": "Si el fuego se queda corto, se ve caer en la sima: hay que acercarse o alargar.",
            "soluciones": [{"sello": "fuego", "glifos": ["flecha"], "como": "Flecha desde el borde."},
                           {"sello": "fuego", "glifos": ["haz"], "como": "Haz desde el borde."},
                           {"sin_hechizo": True, "como": "Empujar la roca al hueco y pasar a encenderlo."}],
            "analisis": {"existe": "", "falta": "", "riesgo": "", "mejora": "", "coste": "bajo", "recomendacion": "cambiar"},
        }]})
    print("Creada %s" % (carpeta / "tanda.json"))
    return 0


def raices_lectura():
    """[(carpeta, marca)] de donde leen `estado` y `parecidos`: las tandas reales y, con MS_CONCEPTOS, además las de ensayo."""
    reales = raiz() / "docs" / "conceptos"
    if not reales.is_dir():
        raise Fallo("No encuentro la carpeta de tandas %s (¿MS_RAIZ mal puesta?)" % reales)
    lista = [(reales, "")]
    ensayo = os.environ.get("MS_CONCEPTOS")
    if ensayo and Path(ensayo).resolve() != reales.resolve():
        if Path(ensayo).is_dir():
            lista.append((Path(ensayo), " [ensayo]"))
        else:
            print("AVISO  la raíz de ensayo MS_CONCEPTOS no existe: %s (solo salen las tandas reales)" % ensayo)
    return lista


def carpetas_de_tandas(raices):
    return [(c, marca) for base, marca in raices for c in sorted(base.iterdir())
            if c.is_dir() and ((c / "conceptos.json").is_file() or (c / "tanda.json").is_file())]


def id_texto(v):
    return str(int(v)) if isinstance(v, (int, float)) else str(v)


def decisiones_que_mandan(rev):
    """{id: decisión}: lo visto en el juego manda; `en_juego` marca de dónde sale."""
    salida = dict(rev.get("puzles", {}))
    salida.update({i: dict(d, en_juego=True) for i, d in rev.get("puzles_juego", {}).items() if d.get("decision")})
    return salida


def orden_estado(tanda):
    raices = raices_lectura()
    if tanda:
        carpetas = [(base / tanda, marca) for base, marca in raices if (base / tanda).is_dir()]
        if not carpetas:
            raise Fallo("No existe la tanda %s en %s" % (tanda, " ni en ".join(str(b) for b, _ in raices)))
    else:
        carpetas = carpetas_de_tandas(raices)
    print("%-28s %9s %9s %11s %10s" % ("tanda", "aceptados", "a cambiar", "rechazados", "pendientes"))
    detalle = []
    for c, marca in carpetas:
        nombre = c.name + marca
        try:
            if (c / "conceptos.json").is_file():
                ids = [id_texto(p.get("id", 0)) for p in leer_json(c / "conceptos.json").get("puzzles", [])]
                sin_generar = ""
            elif (c / "tanda.json").is_file():
                ids = [str(p.get("id", "")) for p in leer_json(c / "tanda.json").get("puzles", [])]
                sin_generar = "  (sin generar)"
            else:
                print("%-28s sin conceptos.json ni tanda.json" % nombre)
                continue
            rev = decisiones(c)
        except (Fallo, AttributeError) as e:
            print("%-28s no se puede leer: %s" % (nombre, e))
            continue
        n1 = decisiones_que_mandan(rev)
        cuenta = {k: sum(1 for i in ids if n1.get(i, {}).get("decision") == k) for k in ("aceptado", "cambiar", "rechazado")}
        print("%-28s %9d %9d %11d %10d%s" % (nombre, cuenta["aceptado"], cuenta["cambiar"], cuenta["rechazado"], len(ids) - sum(cuenta.values()), sin_generar))
        if tanda:
            for nivel, clave in (("", "puzles"), (" (en el juego)", "puzles_juego")):
                dec = rev.get(clave, {})
                if clave == "puzles_juego" and not dec:
                    continue
                for i in ids:
                    r = dec.get(i, {})
                    detalle.append("  %s%s%s: %s%s" % (i, marca, nivel, {"cambiar": "a cambiar"}.get(r.get("decision", ""), r.get("decision") or "pendiente"),
                                                      " · «%s»" % r["comentario"] if r.get("comentario") else ""))
    if detalle:
        print("")
        print("\n".join(detalle))
    return 0


SINONIMOS = [("haz", "linea_x"), ("muro", "linea_z"), ("carga", "retardo"), ("pulso", "raido")]
DECIDIDO = {"aceptado": "aceptado", "cambiar": "a cambiar", "rechazado": "rechazado", "ajustes": "a ajustar"}


def patron_de(palabra):
    """Un glifo se busca como palabra entera (con sus otros nombres); lo demás, como comienzo de palabra."""
    t = plano_texto(palabra)
    if not t:
        raise Fallo("Palabra vacía")
    grupo = next((g for g in SINONIMOS if t in g), None)
    if grupo or t in {plano_texto(x) for x in list(NOMBRES_GLIFO) + list(NOMBRES_GLIFO.values())}:
        return re.compile(r"(?<![a-z0-9])(?:%s)s?(?![a-z0-9])" % "|".join(map(re.escape, grupo or (t,))))
    return re.compile(r"(?<![a-z0-9])" + re.escape(t))


def sueltos(x):
    """Todos los textos que haya dentro de un dato."""
    if isinstance(x, str):
        yield x
    elif isinstance(x, dict):
        for v in x.values():
            yield from sueltos(v)
    elif isinstance(x, list):
        for v in x:
            yield from sueltos(v)


def en_una_linea(texto, maximo):
    s = " ".join(str(texto).split())
    return s if len(s) <= maximo else s[:maximo - 1].rstrip() + "…"


def del_catalogo():
    salida = {}
    for f in sorted((raiz() / "herramientas" / "generador_mapas" / "catalogo").glob("*.txt")):
        campos, libre = {}, []
        for linea in f.read_text(encoding="utf-8-sig").split("\n"):
            if not linea.startswith(";"):
                continue
            m = re.match(r";\s*(catalogo|titulo|necesita|validacion|nota_playtest|pide)\s+(.*)", linea.rstrip())
            if m:
                campos.setdefault(m.group(1), []).append(m.group(2).strip())
            elif re.match(r";\s{2,}\S", linea):
                libre.append(linea[1:].strip())
        pid = campos.get("catalogo", [f.stem])[0]
        val = (campos.get("validacion", ["pendiente"])[-1].split() or ["pendiente"])[0]
        salida[pid] = {"tanda": "catálogo", "id": pid, "titulo": campos.get("titulo", [pid])[0],
                       "busca": [pid] + [x for k in ("titulo", "necesita", "validacion", "nota_playtest") for x in campos.get(k, [])],
                       "idea": (campos.get("pide") or libre or ["necesita " + ", ".join(campos.get("necesita", ["?"]))])[0],
                       "decision": val if val in DECIDIDO else "", "comentario": " · ".join(campos.get("nota_playtest", []))}
    return salida


def orden_parecidos(palabras):
    patrones = [patron_de(x) for x in palabras]
    catalogo = del_catalogo()
    fichas = []
    for c, marca in carpetas_de_tandas(raices_lectura()):
        try:
            con, datos = {}, {}
            if (c / "conceptos.json").is_file():
                con = {id_texto(p.get("id", 0)): p for p in leer_json(c / "conceptos.json").get("puzzles", [])}
            if (c / "tanda.json").is_file():
                datos = {str(p.get("id", "")): p for p in leer_json(c / "tanda.json").get("puzles", [])}
            mandan = decisiones_que_mandan(decisiones(c))
        except (Fallo, AttributeError) as e:
            print("AVISO  %s%s no se puede leer: %s" % (c.name, marca, e))
            continue
        for pid in dict.fromkeys(list(con) + list(datos)):
            a, b = con.get(pid, {}), datos.get(pid, {})
            busca = [pid]
            for k in ("titulo", "receta", "objetivo", "antes", "solucion", "textos", "soluciones"):
                busca += list(sueltos(a.get(k))) + list(sueltos(b.get(k)))
            if b:
                busca += textos_de_soluciones(b)
            r = mandan.get(pid, {})
            comentario = r.get("comentario", "")
            decision = r.get("decision", "")
            if c.name == "montados" and not marca and pid in catalogo:      # es la misma plantilla: una sola ficha
                f = catalogo[pid]
                f["busca"] += busca
                f["decision"] = f["decision"] or decision
                if comentario and comentario not in f["comentario"]:
                    f["comentario"] = " · ".join(x for x in (f["comentario"], comentario) if x)
                continue
            fichas.append({"tanda": c.name + marca, "id": pid, "titulo": a.get("titulo") or b.get("titulo") or pid, "busca": busca,
                           "idea": a.get("objetivo") or a.get("solucion") or b.get("objetivo") or b.get("solucion") or "",
                           "decision": decision, "comentario": comentario})
    salen = []
    for f in fichas + list(catalogo.values()):
        junto = plano_texto("\n".join(f["busca"]))
        if all(p.search(junto) for p in patrones):
            salen.append(f)
    salen.sort(key=lambda f: (not f["decision"], f["tanda"], f["id"]))
    for f in salen:
        print("[%s] %s · %s · %s" % (DECIDIDO.get(f["decision"], f["decision"] or "pendiente"), f["tanda"], f["id"], en_una_linea(f["titulo"], 90)))
        if f["idea"]:
            print("      idea: " + en_una_linea(f["idea"], 140))
        if f["comentario"]:
            print("      Pablo: «%s»" % en_una_linea(f["comentario"], 260))
    print("%d parecidos a «%s», %d ya decididos" % (len(salen), " ".join(palabras), sum(1 for f in salen if f["decision"])))
    return 0


def main(argv=None):
    for f in (sys.stdout, sys.stderr):
        if hasattr(f, "reconfigure"):
            f.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description="Tandas de conceptos de puzles. El formato de tanda.json está en la cabecera del .py.")
    sub = ap.add_subparsers(dest="orden", required=True)
    s = sub.add_parser("nueva")
    s.add_argument("tanda")
    s.add_argument("titulo")
    sub.add_parser("etapas")
    for nombre in ("comprobar", "generar"):
        sub.add_parser(nombre).add_argument("tanda")
    sub.add_parser("estado").add_argument("tanda", nargs="?")
    sub.add_parser("parecidos").add_argument("palabra", nargs="+")
    a = ap.parse_args(argv)
    try:
        if a.orden == "nueva":
            return orden_nueva(a.tanda, a.titulo)
        if a.orden == "etapas":
            print(texto_etapas(etapas()))
            return 0
        if a.orden == "comprobar":
            errores, avisos = comprobar(cargar_tanda(a.tanda))
            informe(errores, avisos)
            return 1 if errores else 0
        if a.orden == "generar":
            return orden_generar(a.tanda)
        if a.orden == "parecidos":
            return orden_parecidos(a.palabra)
        return orden_estado(a.tanda)
    except Fallo as e:
        print("ERROR  %s" % e)
        return 1


if __name__ == "__main__":
    sys.exit(main())
