"""VALIDACIÓN EN PLAYTEST DE LOS PUZLES DEL CATÁLOGO (24/11/2026) entre la hoja maestra y las plantillas del generador.

La hoja maestra (docs/BD_INTERACTUABLES.xlsx, pestaña Puzzles) es donde Pablo decide; el generador lee el estado de cada plantilla
(herramientas/generador_mapas/catalogo/<id>.txt, línea `; validacion`). Este script los mantiene iguales.

  python tools/validacion_puzles.py alta
      Da de alta (o pone al día) una fila `cat_<id>` por plantilla del catálogo, más las salas del jefe y el campamento: nombre, estado,
      propuesta (en qué nivel de playtest y sala está), elementos necesarios, ubicación. NO toca decision_pablo ni nota_pablo.
  python tools/validacion_puzles.py sincronizar
      Lleva lo que Pablo ha puesto en la hoja a las plantillas:
        decision_pablo Aceptar / Aplicada  -> `; validacion aceptado`
        decision_pablo Rechazar            -> `; validacion rechazado`
        nota_pablo con texto y sin aceptar -> `; validacion ajustes` + `; nota_playtest <nota>`
        lo demás                           -> `; validacion pendiente`
      3/12: y, si Pablo las ha rellenado, las columnas `dificultad` (1-5) y `bioma` (bosque, cueva, pantano, ruinas o varios; se pueden poner varios
      separados por comas; «varios» = los cuatro) pasan a `; dificultad N` y `; bioma …` (se cambia la línea si está o se añade tras `; validacion` y sus
      notas). Con la celda vacía la plantilla se queda como esté: nada más del archivo se toca.
  python tools/validacion_puzles.py proponer
      3/12: crea (si faltan) las columnas `dificultad`, `bioma` (las decide Pablo; doradas), `dificultad_propuesta` y `bioma_propuesto` (las rellena Claude) y
      escribe las propuestas razonadas de cada fila `cat_<id>`. En `bioma` solo copia el `; bioma` que ya trae el .txt (si la celda está vacía); `dificultad`
      no la toca nunca.
  python tools/validacion_puzles.py importar
      8/12: pasa a la hoja las revisiones que Pablo hace en el juego con Intro (panel Aceptado / A cambiar / Rechazado + comentario), guardadas en
      %APPDATA%/Godot/app_userdata/Magic_Symbols/playtest_logs/revisiones.jsonl. Por puzle gana la última revisión nueva:
        aceptado  -> decision_pablo Aceptar,  nota_pablo = comentario
        rechazado -> decision_pablo Rechazar, nota_pablo = comentario
        cambiar   -> decision_pablo vacía,    nota_pablo = comentario
      y verificado = «Pablo (visto)». Si la nota tenía otro texto, lo imprime («nota anterior»). Las ya importadas se anotan (fecha|puzle) en
      `revisiones_importadas.txt`, junto al jsonl; luego llama a `sincronizar`. Al final lista las «A cambiar» con su captura.
  Opciones para probar sobre una copia: `--hoja <ruta.xlsx>`, `--catalogo <carpeta>` y `--revisiones <ruta.jsonl>` (por defecto, la hoja maestra, el catálogo
  y las revisiones de verdad).
Con la hoja abierta en Excel no se puede guardar: ciérrala antes.
"""
import os, re, sys
import openpyxl
from copy import copy

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOJA = os.path.join(RAIZ, "docs", "BD_INTERACTUABLES.xlsx")
CATALOGO = os.path.join(RAIZ, "herramientas", "generador_mapas", "catalogo")
MAPAS = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas")
RUNAS_DEMO = {"fuego", "agua", "tierra", "flecha", "linea", "barrera", "altura", "raido", "suelo"}
EXTRA = {  # salas de enemigos que se piden como un puzle más
	"jefe_golem": ("Sala del jefe: gólem (cueva)", "PtJefeCueva"),
	"jefe_elemental": ("Sala del jefe: elemental del bosque", "PtJefeBosque"),
	"campamento": ("Campamento goblin (sala de enemigos)", "PtJefeCueva, PtJefeBosque"),
}


def plantillas():
	res = {}
	for f in sorted(os.listdir(CATALOGO)):
		if not f.endswith(".txt"):
			continue
		e = {"id": f[:-4], "titulo": f[:-4], "tipo": "premio", "necesita": "", "validacion": "pendiente", "ruta": os.path.join(CATALOGO, f)}
		for l in open(e["ruta"], encoding="utf8"):
			m = re.match(r";\s*(catalogo|titulo|tipo|necesita|validacion|solo_mano)\s+(.*)", l.rstrip("\n"))
			if m:
				e[m.group(1) if m.group(1) != "catalogo" else "id"] = m.group(2).strip()
		# Los muestrarios de piezas (`; solo_mano si`) no son puzles: no se validan en playtest.
		if e.get("solo_mano", "") == "si":
			continue
		res[e["id"]] = e
	return res


def donde_playtest():
	"""puzle -> (mapa, orden) leyendo las zonas `nombre=pt_<id> rotulo=<n>._…` de los mapas Pt*."""
	res = {}
	for f in os.listdir(MAPAS):
		if not f.startswith("Pt") or not f.endswith(".txt"):
			continue
		for l in open(os.path.join(MAPAS, f), encoding="utf8"):
			m = re.search(r"nombre=pt_(\w+) rotulo=(\d+)\.", l)
			if m:
				res[m.group(1)] = (f[:-4], int(m.group(2)))
	return res


def se_juega_en_demo(necesita):
	if necesita in ("", "-"):
		return True
	return any(set(r.strip() for r in alt.split("+")) <= RUNAS_DEMO for alt in necesita.split("|"))


def columnas(ws):
	return {str(c.value): i for i, c in enumerate(ws[1]) if c.value is not None}


def alta():
	wb = openpyxl.load_workbook(HOJA)
	ws = wb["Puzzles"]
	col = columnas(ws)
	filas = {str(ws.cell(r, 1).value): r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
	donde = donde_playtest()
	datos = []
	for cid, e in plantillas().items():
		lugar = donde.get(cid)
		datos.append(("cat_" + cid, e["titulo"], e["necesita"] if e["necesita"] not in ("", "-") else "empujar",
			"Validar en playtest: %s · sala %d (docs/PLAYTEST_PUZLES.md)" % lugar if lugar else "Sin nivel de playtest",
			"escenas/Prueba%s.tscn" % lugar[0] if lugar else "", "si" if se_juega_en_demo(e["necesita"]) else "no",
			"CAT %s (herramientas/generador_mapas/catalogo/%s.txt) · tipo %s" % (cid, cid, e["tipo"])))
	for cid, (titulo, mapa) in EXTRA.items():
		datos.append(("cat_" + cid, titulo, "combate", "Validar en playtest: %s (docs/PLAYTEST_PUZLES.md)" % mapa, "escenas/Prueba%s.tscn" % mapa.split(",")[0],
			"si", "generador_mazmorra.gd (%s)" % ("JEFES" if cid.startswith("jefe") else "CAMPAMENTO")))
	modelo = ws.max_row
	nuevas = 0
	for (fid, nombre, nec, propuesta, ubic, demo, doc) in datos:
		r = filas.get(fid)
		if r is None:
			ws.append([None] * ws.max_column)
			r = ws.max_row
			for c in range(1, ws.max_column + 1):
				ws.cell(r, c)._style = copy(ws.cell(modelo, c)._style)
			ws.cell(r, col["id"] + 1).value = fid
			ws.cell(r, col["estado"] + 1).value = "Prototipo"
			nuevas += 1
		ws.cell(r, col["nombre"] + 1).value = nombre
		ws.cell(r, col["propuesta_claude"] + 1).value = propuesta
		ws.cell(r, col["elementos_necesarios"] + 1).value = nec
		ws.cell(r, col["ubicacion"] + 1).value = ubic
		ws.cell(r, col["en_demo"] + 1).value = demo
		ws.cell(r, col["codigo_doc"] + 1).value = doc
		# verificado: valores del desplegable (No (deducido) · Claude (probado) · Pablo (visto)). Las plantillas las resuelve una prueba en el juego
		# (escenario_catalogo_puzles, escenario_catalogo_nuevos); el playtest de Pablo lo sube a «Pablo (visto)».
		if str(ws.cell(r, col["verificado"] + 1).value or "") in ("", "None") or str(ws.cell(r, col["verificado"] + 1).value).startswith("Prueba"):
			ws.cell(r, col["verificado"] + 1).value = "Claude (probado)"
	wb.save(HOJA)
	print("Puzzles: %d filas cat_* (%d nuevas)" % (len(datos), nuevas))


def sincronizar(solo=None):
	"""`solo`: conjunto de ids de plantilla; si se da, solo se tocan esas (lo usa `importar`, para no pisar plantillas cuyo estado
	no está en la hoja, como las salas combinadas cb_* aceptadas a mano: 8/12)."""
	wb = openpyxl.load_workbook(HOJA, read_only=True)
	ws = wb["Puzzles"]
	filas = list(ws.iter_rows(values_only=True))
	col = {str(v): i for i, v in enumerate(filas[0]) if v is not None}
	cat = plantillas()
	cambios = 0
	for f in filas[1:]:
		fid = str(f[col["id"]] or "")
		if not fid.startswith("cat_") or fid[4:] not in cat:
			continue
		if solo is not None and fid[4:] not in solo:
			continue
		e = cat[fid[4:]]
		decision = str(f[col["decision_pablo"]] or "").strip().lower()
		nota = str(f[col["nota_pablo"]] or "").strip()
		if decision in ("aceptar", "aplicada"):
			estado = "aceptado"
		elif decision == "rechazar":
			estado = "rechazado"
		elif nota:
			estado = "ajustes"
		else:
			estado = "pendiente"
		lineas = open(e["ruta"], encoding="utf8").read().split("\n")
		nuevas = [l for l in lineas if not l.startswith("; nota_playtest")]
		nuevas = ["; validacion " + estado if l.startswith("; validacion") else l for l in nuevas]
		if nota:
			i = next(k for k, l in enumerate(nuevas) if l.startswith("; validacion"))
			for k, trozo in enumerate(nota.splitlines()):
				if trozo.strip():
					nuevas.insert(i + 1 + k, "; nota_playtest " + trozo.strip())
		# 3/12: la dificultad y el bioma que ha decidido Pablo (celda vacía = no se toca).
		extra = []
		if "dificultad" in col:
			dif = dificultad_de_celda(f[col["dificultad"]])
			if dif is None and str(f[col["dificultad"]] or "").strip():
				print("AVISO %s: dificultad «%s» no es un número del 1 al 5: no se pasa" % (fid, f[col["dificultad"]]))
			elif dif is not None:
				nuevas = poner_directiva(nuevas, "dificultad", str(dif))
				extra.append("dificultad %d" % dif)
		if "bioma" in col:
			bio, malos = biomas_de_celda(f[col["bioma"]])
			if malos:
				print("AVISO %s: bioma «%s» no vale (valen: %s): no se pasa" % (fid, ", ".join(malos), ", ".join(ESTILOS + ["varios"])))
			elif bio:
				nuevas = poner_directiva(nuevas, "bioma", " ".join(bio))
				extra.append("bioma " + " ".join(bio))
		if extra:
			print("%s: %s" % (fid[4:], ", ".join(extra)))
		if nuevas != lineas:
			open(e["ruta"], "w", encoding="utf8", newline="\n").write("\n".join(nuevas))
			cambios += 1
			print("%s -> %s%s" % (fid[4:], estado, (" · " + nota) if nota else ""))
	print("%d plantillas cambiadas" % cambios)


# ---------------------------------------------------------------------------------------------------------------------
# 3/12 · DIFICULTAD Y BIOMA (docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md, paso 5): los decide Pablo en la hoja; Claude propone.
# ---------------------------------------------------------------------------------------------------------------------

ESTILOS = ["bosque", "cueva", "pantano", "ruinas"]   # los de catalogo_puzles.gd (ESTILOS): los únicos que entiende `; bioma`
COLUMNAS_NUEVAS = [  # (nombre, ancho, la decide Pablo)
	("dificultad", 11, True),
	("bioma", 14, True),
	("dificultad_propuesta", 34, False),
	("bioma_propuesto", 34, False),
]
LOGICA = {"cofre", "vigia", "contador", "cerrojo", "muestrario", "decorado"}   # piezas que no son algo que la jugadora tenga que resolver
# Para el bioma propuesto: piezas y letras que delatan el estilo (lo que ya tiene cada bioma en el juego).
PISTAS_BIOMA = {
	"cueva": ({"veta", "cristal", "geoda", "lava", "vagoneta", "aguja", "estalagmita", "columna"}, "R", "vetas, cristales, lava o vagonetas de mina"),
	"ruinas": ({"trampa_dragon", "trampa_flechas", "mecanismo", "estatuas", "mural", "secuencia", "pared_hueca", "puerta"}, "", "trampas, mecanismos, rejas o estatuas"),
	"bosque": ({"seto", "bancal", "arbol", "colmena", "nido", "verraco"}, "z", "setos, raíces o jabalí"),
	"pantano": ({"cuenca", "manantial", "balsa", "molino", "compuerta", "nivel"}, "c~", "agua que sube y baja, balsas o compuertas"),
}


def dificultad_de_celda(v):
	"""1-5 o None (vacía o que no vale)."""
	if v is None or str(v).strip() == "":
		return None
	try:
		n = float(str(v).strip().replace(",", "."))
	except ValueError:
		return None
	return int(n) if n == int(n) and 1 <= int(n) <= 5 else None


def biomas_de_celda(v):
	"""(estilos en el orden escritos, sin repetir; «varios» = los cuatro), (palabras que no valen)."""
	res, malos = [], []
	for w in re.split(r"[,;/\s]+", str(v or "").strip().lower()):
		if not w:
			continue
		for x in (ESTILOS if w == "varios" else [w]):
			if x not in ESTILOS:
				malos.append(x)
			elif x not in res:
				res.append(x)
	return res, malos


def poner_directiva(lineas, nombre, valor):
	"""Cambia `; <nombre> …` por `; <nombre> <valor>` (las repetidas se quitan) o la añade tras `; validacion` y sus `; nota_playtest` (si no hay
	`; validacion`, tras `; necesita`, `; tipo`, `; titulo` o `; catalogo`). No toca ninguna otra línea."""
	nueva = "; %s %s" % (nombre, valor)
	es = lambda l: l.rstrip("\r") == "; " + nombre or l.startswith("; %s " % nombre)
	idx = [k for k, l in enumerate(lineas) if es(l)]
	if idx:
		res = list(lineas)
		res[idx[0]] = nueva + ("\r" if lineas[idx[0]].endswith("\r") else "")
		for k in reversed(idx[1:]):
			del res[k]
		return res
	pos = -1
	for previa in (("validacion", "nota_playtest"), ("necesita",), ("tipo",), ("titulo",), ("catalogo",)):
		for k, l in enumerate(lineas):
			if any(l.startswith("; %s " % p) or l.rstrip("\r") == "; " + p for p in previa):
				pos = k
		if pos >= 0:
			break
	res = list(lineas)
	res.insert(pos + 1, nueva)
	return res


def leer_plantilla(ruta):
	"""Lo que hace falta para proponer: piezas, letras del plano, pasos de la solución, runas, bioma y dificultad del .txt."""
	e = {"piezas": [], "letras": "", "pasos": None, "necesita": "", "bioma": [], "dificultad": None, "solo_mano": False}
	for l in open(ruta, encoding="utf8"):
		l = l.rstrip("\n").rstrip("\r")
		if l.startswith(";"):
			t = l[1:].strip().split()
			if not t or t[0] == "cueva":
				continue
			if t[0] == "pieza" and len(t) > 2:
				e["piezas"].append(t[2])
			elif t[0] == "necesita":
				e["necesita"] = " ".join(t[1:])
			elif t[0] == "bioma":
				e["bioma"] += t[1:]
			elif t[0] == "dificultad" and len(t) > 1 and t[1].isdigit():
				e["dificultad"] = int(t[1])
			elif t[0] == "solo_mano":
				e["solo_mano"] = t[1:] == ["si"]
			elif t[0] == "prueba" and len(t) > 1 and t[1].startswith("solucion") and ":" in l:
				n = len([s for s in l.split(":", 1)[1].split("|") if s.strip() and not s.strip().startswith("max")])
				e["pasos"] = n if e["pasos"] is None else min(e["pasos"], n)
		elif l.strip():
			e["letras"] += "".join(ch for ch in l if ch not in "#. ")
	return e


def proponer_dificultad(e):
	"""Puntos = 0,3 × piezas que resolver (sin cofres ni lógica, más braseros, goblins y setos del plano; tope 10) + 0,4 × pasos de la solución más corta
	del comprobador (3 si no tiene `; prueba solucion`) + 0,5 × runas de la manera más barata de `; necesita`. Del 1 al 5 por tramos de un punto desde 2,6."""
	piezas = len([p for p in e["piezas"] if p not in LOGICA]) + sum(1 for ch in e["letras"] if ch in "TWAz")
	pasos = e["pasos"]
	nec = e["necesita"].strip()
	alts = [a.strip() for a in nec.split("|")] if nec not in ("", "-") else ["-"]
	runas = min(0 if a in ("-", "") else len([r for r in a.split("+") if r.strip()]) for a in alts)
	puntos = 0.3 * min(piezas, 10) + 0.4 * (pasos if pasos is not None else 3) + 0.5 * runas
	dif = 1 if puntos < 2.6 else 2 if puntos < 3.6 else 3 if puntos < 4.6 else 4 if puntos < 5.6 else 5
	return dif, "%d (%d piezas, %s, %d runas)" % (dif, piezas, ("%d pasos" % pasos) if pasos is not None else "sin prueba de solución", runas)


def proponer_bioma(e):
	if e["bioma"]:
		return ", ".join(e["bioma"]) + " (lo dice el .txt)"
	puntos = {}
	for estilo, (piezas, letras, _) in PISTAS_BIOMA.items():
		n = len([p for p in e["piezas"] if p in piezas]) + sum(1 for ch in e["letras"] if ch in letras)
		if n:
			puntos[estilo] = n
	if not puntos:
		return "varios (sin piezas de un bioma: braseros, placas, bloques o goblins valen en todos)"
	orden = sorted(puntos, key=lambda k: (-puntos[k], ESTILOS.index(k)))
	if len(orden) > 1 and puntos[orden[0]] == puntos[orden[1]]:
		return "varios (%s a partes iguales)" % " y ".join("%s: %s" % (k, PISTAS_BIOMA[k][2]) for k in orden[:2])
	return "%s (%s)" % (orden[0], PISTAS_BIOMA[orden[0]][2])


def proponer():
	from openpyxl.worksheet.datavalidation import DataValidation
	wb = openpyxl.load_workbook(HOJA)
	ws = wb["Puzzles"]
	col = columnas(ws)
	nuevas = []
	for nombre, ancho, de_pablo in COLUMNAS_NUEVAS:
		if nombre in col:
			continue
		c = ws.max_column + 1
		ref = col["decision_pablo" if de_pablo else "propuesta_claude"] + 1   # dorada como las de revisión
		cab = ws.cell(1, c)
		cab.value = nombre
		cab._style = copy(ws.cell(1, ref)._style)
		ws.column_dimensions[cab.column_letter].width = ancho
		for r in range(2, ws.max_row + 1):
			ws.cell(r, c)._style = copy(ws.cell(r, ref)._style)
		col[nombre] = c - 1
		nuevas.append(nombre)
	letra = lambda n: ws.cell(1, col[n] + 1).column_letter
	if "dificultad" in nuevas:
		dv = DataValidation(type="list", formula1='"1,2,3,4,5"', allow_blank=True)
		dv.add("%s2:%s%d" % (letra("dificultad"), letra("dificultad"), ws.max_row))
		ws.add_data_validation(dv)
	if "bioma" in nuevas:
		# Aviso, no error: se pueden escribir varios separados por comas («ruinas, cueva»).
		dv = DataValidation(type="list", formula1='"bosque,cueva,pantano,ruinas,varios"', allow_blank=True, errorStyle="information")
		dv.add("%s2:%s%d" % (letra("bioma"), letra("bioma"), ws.max_row))
		ws.add_data_validation(dv)
	if nuevas and ws.auto_filter.ref:
		ini, fin = ws.auto_filter.ref.split(":")
		ws.auto_filter.ref = "%s:%s%s" % (ini, ws.cell(1, ws.max_column).column_letter, re.sub(r"^[A-Z]+", "", fin))
	n_prop = n_bioma = 0
	for r in range(2, ws.max_row + 1):
		fid = str(ws.cell(r, 1).value or "")
		ruta = os.path.join(CATALOGO, fid[4:] + ".txt")
		if not fid.startswith("cat_") or not os.path.exists(ruta):
			continue
		e = leer_plantilla(ruta)
		ws.cell(r, col["dificultad_propuesta"] + 1).value = proponer_dificultad(e)[1]
		ws.cell(r, col["bioma_propuesto"] + 1).value = proponer_bioma(e)
		n_prop += 1
		if e["bioma"] and str(ws.cell(r, col["bioma"] + 1).value or "").strip() == "":
			ws.cell(r, col["bioma"] + 1).value = ", ".join(e["bioma"])
			n_bioma += 1
		if e["dificultad"] and str(ws.cell(r, col["dificultad"] + 1).value or "").strip() == "":
			ws.cell(r, col["dificultad"] + 1).value = e["dificultad"]
	wb.save(HOJA)
	print("Puzzles: columnas nuevas %s; %d filas con propuesta; %d biomas copiados del .txt" % (", ".join(nuevas) or "ninguna", n_prop, n_bioma))


REVISIONES = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Magic_Symbols", "playtest_logs", "revisiones.jsonl")
DECISION_DE = {"aceptado": "Aceptar", "rechazado": "Rechazar", "cambiar": ""}


def importar():
	"""8/12 · Pasa las revisiones hechas en el juego (Intro en un nivel de playtest) a la hoja maestra y de ahí a las plantillas."""
	import json
	if not os.path.exists(REVISIONES):
		print("No hay revisiones: no existe %s" % REVISIONES)
		return
	ruta_imp = os.path.join(os.path.dirname(REVISIONES), "revisiones_importadas.txt")
	hechas = set(l.strip() for l in open(ruta_imp, encoding="utf8")) if os.path.exists(ruta_imp) else set()
	nuevas = {}      # puzle -> última revisión nueva
	claves = []      # todas las claves nuevas (también las que pierden contra otra más reciente del mismo puzle)
	for l in open(REVISIONES, encoding="utf8"):
		l = l.strip()
		if not l:
			continue
		try:
			r = json.loads(l)
		except ValueError:
			print("AVISO línea que no es JSON, se salta: %s" % l[:80])
			continue
		clave = "%s|%s" % (r.get("fecha", ""), r.get("puzle", ""))
		if clave in hechas:
			continue
		claves.append(clave)
		nuevas[r["puzle"]] = r
	if not nuevas:
		print("Nada nuevo que importar.")
		return
	# 8/12: el laboratorio de conceptos (tanda «montados») revisa todas las plantillas; si alguna aún no tiene fila cat_* en la hoja, se da de alta antes.
	wb = openpyxl.load_workbook(HOJA, read_only=True)
	ya = set(str(r[0]) for r in wb["Puzzles"].iter_rows(min_row=2, values_only=True) if r and r[0])
	wb.close()
	cat = plantillas()
	if any("cat_" + p not in ya and p in cat for p in nuevas):
		alta()
	wb = openpyxl.load_workbook(HOJA)
	ws = wb["Puzzles"]
	col = columnas(ws)
	filas = {str(ws.cell(r, 1).value): r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
	n_ok = 0
	a_cambiar = []
	tocadas = set()
	for puzle, r in nuevas.items():
		fila = filas.get("cat_" + puzle)
		if fila is None:
			print("AVISO %s: no hay fila cat_%s en la hoja; se salta" % (puzle, puzle))
			continue
		decision = str(r.get("decision", ""))
		if decision not in DECISION_DE:
			print("AVISO %s: decisión «%s» desconocida; se salta" % (puzle, decision))
			continue
		comentario = str(r.get("comentario", "") or "").strip()
		celda_nota = ws.cell(fila, col["nota_pablo"] + 1)
		anterior = str(celda_nota.value or "").strip()
		if anterior and anterior != comentario:
			print("%s · nota anterior: %s" % (puzle, anterior))
		ws.cell(fila, col["decision_pablo"] + 1).value = DECISION_DE[decision] or None
		celda_nota.value = comentario or None
		ws.cell(fila, col["verificado"] + 1).value = "Pablo (visto)"
		n_ok += 1
		tocadas.add(puzle)
		print("%s -> %s%s" % (puzle, decision, (" · " + comentario) if comentario else ""))
		if decision == "cambiar":
			a_cambiar.append((puzle, comentario, str(r.get("captura", "") or "")))
	try:
		wb.save(HOJA)
	except PermissionError:
		print("ERROR: no se puede guardar la hoja. Cierra la hoja en Excel y vuelve a ejecutar; no se ha marcado nada como importado.")
		sys.exit(1)
	with open(ruta_imp, "a", encoding="utf8", newline="\n") as f:
		for c in claves:
			# 8/12: solo se marcan las de puzles aplicados; una saltada (sin fila en la hoja, decisión rara) se queda para la próxima vez.
			if c.split("|", 1)[1] in tocadas:
				f.write(c + "\n")
	sincronizar(solo=tocadas)   # solo las importadas: el resto del catálogo se queda como esté
	print("%d revisiones importadas." % n_ok)
	if a_cambiar:
		print("A cambiar (%d):" % len(a_cambiar))
		for puzle, comentario, captura in a_cambiar:
			print("  - %s: %s · captura: %s" % (puzle, comentario, captura or "(sin captura)"))


def _opciones():
	"""`--hoja <ruta>`, `--catalogo <carpeta>` y `--revisiones <ruta.jsonl>` (para probar sobre una copia). Devuelve la orden."""
	global HOJA, CATALOGO, REVISIONES
	args = sys.argv[1:]
	orden = ""
	k = 0
	while k < len(args):
		if args[k] == "--hoja" and k + 1 < len(args):
			HOJA = os.path.abspath(args[k + 1])
			k += 2
		elif args[k] == "--catalogo" and k + 1 < len(args):
			CATALOGO = os.path.abspath(args[k + 1])
			k += 2
		elif args[k] == "--revisiones" and k + 1 < len(args):
			REVISIONES = os.path.abspath(args[k + 1])
			k += 2
		else:
			orden = orden or args[k]
			k += 1
	return orden


if __name__ == "__main__":
	{"alta": alta, "sincronizar": sincronizar, "proponer": proponer, "importar": importar}.get(_opciones(), lambda: print(__doc__))()
