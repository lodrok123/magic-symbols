extends RefCounted
## 11/12/2026 · EL ESQUELETO DEL NIVEL (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md §6). Lo que escribe Pablo antes de dibujar nada: solo lo OBLIGATORIO del nivel (lo que trae Mid,
## los hitos en orden y cuánto dura cada tramo entre hitos). De ahí salen el DIAGRAMA DE BLOQUES (`esqueleto_dibujo.gd`, `herramientas/diagrama_esqueleto.gd`), la COMPROBACIÓN previa (sin
## generar nada) y la RECETA (`recetas/<nivel>_esqueleto.json`), que se abre y se retoca como cualquier receta.
##
## FORMATO (herramientas/generador_mapas/esqueletos/<nivel>.txt). Una línea por cosa; todo lo que sigue a un `;` (salvo en las cabeceras de abajo) es comentario:
##   ; esqueleto <nombre>        (opcional: el del archivo)
##   ; estilo cueva|bosque|pantano|ruinas
##   ; trae fuego+flecha         las runas que Mid tiene al entrar (separadas por +, comas o espacios)
##   ; ruta 75                   (opcional, 75 por defecto) la ruta objetivo, en segundos CORRIENDO por el camino principal (la medida de `prueba_cueva_recorrido`)
##   ; solo_aceptados si|no      (opcional, no por defecto) si el mapa se genera con `solo_aceptados`: entonces solo cuentan las plantillas aceptadas
##   inicio  "Título" [a=Nivel:entrada]
##   tramo   <segundos> [<glifo>: <papel> <papel> …]     segundos corriendo hasta el hito siguiente; papel = ensena|practica|combina|examen|respiro
##   lugar   <plantilla> [da=<glifo>[+<glifo>]]          un lugar único del catálogo (el `da` que no se pone se hereda del `; da` de la plantilla)
##   jefe    <plantilla>                                 jefe_golem | jefe_elemental
##   salida  "Título" [a=Nivel:entrada] [llegada=nombre]
##   ramales <n>                 puzles de premio fuera del camino, repartidos por los tramos
## Los errores de lectura llevan su número de línea («línea 7: …»).
##
## LA RECETA que sale (`a_receta`): hitos = nodos `camino: principal` con su `da`; cada tramo = una cadena de nodos principales, uno por papel pedido (filtro `papel` + glifo, en el orden
## pedido y pegados al hito: el primero justo detrás) y RELLENO (puzles de filtro sin papel y, si no llegan, salas de combate) hasta cubrir los segundos del tramo, con ~±15 %. Cada puzle de
## relleno que pide `tipo salida` (y hay plantillas) cierra la unión siguiente con una barrera que él mismo abre. Los ramales cuelgan de nodos del camino principal (`camino: ramal`).
## La semilla del mapa decide QUÉ plantillas rellenan; el esqueleto, no.
## SEGUNDOS DE UN NODO (estimación): travesía de la sala + un pasillo medio, a 3,0 u/s y 2,3 u por casilla. La sala de un puzle = su plantilla + 1 casilla de suelo por lado (lado medio); un combate, 6.

const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

const DIR: String = "res://herramientas/generador_mapas/esqueletos/"
const RUTA_DEFECTO: float = 75.0
const U_POR_CASILLA: float = 2.3
const V_CORRER: float = 3.0
const PASILLO_MEDIO: float = 5.0                 ## casillas
const LADO_COMBATE: float = 6.0                  ## casillas de lado de una sala de combate de relleno
const TOLERANCIA: float = 0.15                   ## fracción de los segundos de un tramo (y de la ruta) que se admite de más o de menos
const CABECERAS: Array[String] = ["esqueleto", "estilo", "trae", "ruta", "solo_aceptados"]
const HITOS: Array[String] = ["inicio", "lugar", "jefe", "salida"]


static func ruta_archivo(nombre: String) -> String:
	return DIR + nombre + ".txt"


## Los esqueletos guardados (sin extensión).
static func lista() -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	var d: DirAccess = DirAccess.open(DIR)
	if d == null:
		return res
	for f in d.get_files():
		if f.ends_with(".txt"):
			res.append(f.get_basename())
	res.sort()
	return res


static func leer(nombre: String) -> Dictionary:
	var ruta: String = ruta_archivo(nombre)
	if not FileAccess.file_exists(ruta):
		var r: Dictionary = parsear("", nombre)
		(r["errores"] as PackedStringArray).append("No existe %s." % ruta)
		return r
	return parsear(FileAccess.get_file_as_string(ruta), nombre)


# =====================================================================================================================
#  1 · El lector
# =====================================================================================================================

## Trozos de una línea: lo entrecomillado es un trozo; lo demás, separado por espacios. Corta en el primer `;`.
static func _trozos(linea: String) -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	var cur: String = ""
	var en_comillas: bool = false
	var hay: bool = false
	for i in range(linea.length()):
		var c: String = linea[i]
		if c == "\"":
			en_comillas = not en_comillas
			hay = true
		elif c == ";" and not en_comillas:
			break
		elif (c == " " or c == "\t") and not en_comillas:
			if hay:
				res.append(cur)
				cur = ""
				hay = false
		else:
			cur += c
			hay = true
	if hay:
		res.append(cur)
	return res


static func _glifos(t: String) -> Array:
	var res: Array = []
	for g in t.replace("+", " ").replace(",", " ").split(" ", false):
		if not res.has(String(g)):
			res.append(String(g))
	return res


## Lee el texto de un esqueleto. {nombre, estilo, trae: [runas], ruta, ruta_dada, solo_aceptados, bloques: [{tipo, linea, …}], ramales, errores: PackedStringArray («línea N: …»)}.
## Bloques: inicio {titulo, a} · tramo {segundos, glifo, papeles: []} · lugar {plantilla, da: [], da_dado: bool} · jefe {plantilla} · salida {titulo, a, llegada}.
static func parsear(texto: String, nombre_defecto: String = "") -> Dictionary:
	var esq: Dictionary = {"nombre": nombre_defecto, "estilo": "cueva", "trae": [], "ruta": RUTA_DEFECTO, "ruta_dada": false, "solo_aceptados": false, "bloques": [], "ramales": 0,
		"errores": PackedStringArray(), "linea_ramales": 0}
	var err: PackedStringArray = esq["errores"]
	var cat: Dictionary = Catalogo.todos()
	var bloques: Array = esq["bloques"]
	var n: int = 0
	for linea in texto.split("\n"):
		n += 1
		var l: String = String(linea).replace("\r", "").strip_edges()
		if l == "":
			continue
		if l.begins_with(";"):
			var cuerpo: String = l.substr(1).strip_edges()
			var corte: int = cuerpo.find(";")
			if corte >= 0:
				cuerpo = cuerpo.substr(0, corte).strip_edges()
			var pal: PackedStringArray = cuerpo.split(" ", false)
			if pal.is_empty() or not CABECERAS.has(pal[0]):
				continue                                                   # un comentario
			var resto: String = cuerpo.substr(pal[0].length()).strip_edges()
			match pal[0]:
				"esqueleto":
					if resto != "":
						esq["nombre"] = resto
				"estilo":
					if Catalogo.ESTILOS.has(resto):
						esq["estilo"] = resto
					else:
						err.append("línea %d: `; estilo %s` no existe (valen: %s)." % [n, resto, ", ".join(PackedStringArray(Catalogo.ESTILOS))])
				"trae":
					for g in _glifos(resto):
						if not Catalogo.es_runa(String(g)):
							err.append("línea %d: `; trae`: «%s» no es una runa del libro." % [n, g])
						elif not (esq["trae"] as Array).has(String(g)):
							(esq["trae"] as Array).append(String(g))
				"ruta":
					if resto.is_valid_float() and resto.to_float() > 0.0:
						esq["ruta"] = resto.to_float()
						esq["ruta_dada"] = true
					else:
						err.append("línea %d: `; ruta %s`: tienen que ser segundos (un número mayor que 0)." % [n, resto])
				"solo_aceptados":
					if resto == "si" or resto == "no":
						esq["solo_aceptados"] = resto == "si"
					else:
						err.append("línea %d: `; solo_aceptados %s`: vale si o no." % [n, resto])
			continue
		var t: PackedStringArray = _trozos(l)
		if t.is_empty():
			continue
		match t[0]:
			"inicio", "salida":
				var b: Dictionary = {"tipo": t[0], "linea": n, "titulo": "", "a": "", "llegada": ""}
				if t.size() < 2 or t[1].contains("="):
					err.append("línea %d: `%s` lleva un título entre comillas (p. ej. %s \"Boca de la cueva\")." % [n, t[0], t[0]])
				else:
					b["titulo"] = t[1]
				for k in range(2, t.size()):
					var kv: PackedStringArray = t[k].split("=", true, 1)
					if kv.size() == 2 and (kv[0] == "a" or (kv[0] == "llegada" and t[0] == "salida")):
						b[kv[0]] = kv[1]
					else:
						err.append("línea %d: «%s» sobra en `%s` (valen a=Nivel:entrada%s)." % [n, t[k], t[0], " y llegada=nombre" if t[0] == "salida" else ""])
				bloques.append(b)
			"tramo":
				var b2: Dictionary = {"tipo": "tramo", "linea": n, "segundos": 0.0, "glifo": "", "papeles": []}
				if t.size() < 2 or not t[1].is_valid_float() or t[1].to_float() <= 0.0:
					err.append("línea %d: `tramo` lleva los segundos corriendo (un número mayor que 0)." % n)
				else:
					b2["segundos"] = t[1].to_float()
				var k2: int = 2
				if t.size() > 2:
					if not t[2].ends_with(":"):
						err.append("línea %d: después de los segundos va «<glifo>: <papeles…>» (el glifo acaba en «:»), no «%s»." % [n, t[2]])
						k2 = t.size()
					else:
						var g2: String = t[2].left(t[2].length() - 1)
						if not Catalogo.es_runa(g2):
							err.append("línea %d: «%s» no es un glifo conocido (una runa del libro o %s)." % [n, g2, ", ".join(PackedStringArray(Catalogo.GLIFOS_EXTRA))])
						b2["glifo"] = g2
						k2 = 3
				while k2 < t.size():
					if Catalogo.PAPELES.has(t[k2]):
						(b2["papeles"] as Array).append(t[k2])
					else:
						err.append("línea %d: «%s» no es un papel (valen: %s)." % [n, t[k2], ", ".join(PackedStringArray(Catalogo.PAPELES))])
					k2 += 1
				if String(b2["glifo"]) != "" and (b2["papeles"] as Array).is_empty():
					err.append("línea %d: el tramo nombra el glifo «%s» pero no dice ningún papel." % [n, b2["glifo"]])
				bloques.append(b2)
			"lugar":
				var b3: Dictionary = {"tipo": "lugar", "linea": n, "plantilla": "", "da": [], "da_dado": false}
				if t.size() < 2 or t[1].contains("="):
					err.append("línea %d: `lugar` lleva el id de una plantilla de tipo lugar." % n)
				else:
					b3["plantilla"] = t[1]
					if not cat.has(t[1]):
						err.append("línea %d: la plantilla «%s» no está en el catálogo." % [n, t[1]])
					elif not Catalogo.es_lugar(cat[t[1]]):
						err.append("línea %d: la plantilla «%s» no es de tipo lugar (`; tipo lugar`)." % [n, t[1]])
					else:
						b3["da"] = (cat[t[1]].get("da", []) as Array).duplicate()
				for k3 in range(2, t.size()):
					var kv3: PackedStringArray = t[k3].split("=", true, 1)
					if kv3.size() == 2 and kv3[0] == "da":
						b3["da_dado"] = true
						b3["da"] = []
						for g3 in _glifos(kv3[1]):
							if not Catalogo.es_runa(String(g3)):
								err.append("línea %d: `da=`: «%s» no es una runa del libro." % [n, g3])
							(b3["da"] as Array).append(String(g3))
					else:
						err.append("línea %d: «%s» sobra en `lugar` (vale da=<glifo>)." % [n, t[k3]])
				bloques.append(b3)
			"jefe":
				var b4: Dictionary = {"tipo": "jefe", "linea": n, "plantilla": ""}
				if t.size() < 2 or not Generador.JEFES.has(t[1]):
					err.append("línea %d: `jefe` lleva un jefe que existe (%s)." % [n, ", ".join(PackedStringArray(Generador.JEFES.keys()))])
				else:
					b4["plantilla"] = t[1]
				bloques.append(b4)
			"ramales":
				if t.size() < 2 or not t[1].is_valid_int() or t[1].to_int() < 0:
					err.append("línea %d: `ramales` lleva cuántos (un entero, 0 o más)." % n)
				else:
					esq["ramales"] = t[1].to_int()
					esq["linea_ramales"] = n
			_:
				err.append("línea %d: «%s» no es una línea del esqueleto (inicio, tramo, lugar, jefe, salida o ramales)." % [n, t[0]])
	_estructura(esq)
	return esq


## El orden de los bloques: empieza en el inicio, acaba en la salida, un tramo lleva un hito detrás y otro delante.
static func _estructura(esq: Dictionary) -> void:
	var err: PackedStringArray = esq["errores"]
	var bl: Array = esq["bloques"]
	if bl.is_empty():
		err.append("El esqueleto no tiene ningún bloque (inicio, tramos, hitos y salida).")
		return
	var n_ini: int = 0
	var n_sal: int = 0
	var n_jefe: int = 0
	for i in range(bl.size()):
		var b: Dictionary = bl[i]
		var tipo: String = String(b["tipo"])
		n_ini += 1 if tipo == "inicio" else 0
		n_sal += 1 if tipo == "salida" else 0
		n_jefe += 1 if tipo == "jefe" else 0
		if tipo == "inicio" and i > 0:
			err.append("línea %d: el `inicio` tiene que ser lo primero." % int(b["linea"]))
		if tipo == "salida" and i < bl.size() - 1:
			err.append("línea %d: la `salida` tiene que ser lo último." % int(b["linea"]))
		if tipo == "tramo":
			if i == 0 or String((bl[i - 1] as Dictionary)["tipo"]) == "tramo":
				err.append("línea %d: un tramo va detrás de un hito (inicio, lugar o jefe), no detrás de otro tramo." % int(b["linea"]))
			if i == bl.size() - 1 or String((bl[i + 1] as Dictionary)["tipo"]) == "tramo":
				err.append("línea %d: un tramo lleva un hito detrás (lugar, jefe o salida)." % int(b["linea"]))
	var l0: int = int((bl[0] as Dictionary)["linea"])
	if n_ini == 0:
		err.append("línea %d: falta el `inicio` (lo primero del esqueleto)." % l0)
	elif n_ini > 1:
		err.append("Hay %d líneas `inicio`: solo puede haber una." % n_ini)
	if n_sal == 0:
		err.append("línea %d: falta la `salida` (lo último del esqueleto)." % int((bl[bl.size() - 1] as Dictionary)["linea"]))
	elif n_sal > 1:
		err.append("Hay %d líneas `salida`: solo puede haber una." % n_sal)
	if n_jefe > 1:
		err.append("Hay %d líneas `jefe`: por ahora solo cabe uno." % n_jefe)


# =====================================================================================================================
#  2 · La comprobación previa
# =====================================================================================================================

static func titulo_bloque(b: Dictionary) -> String:
	match String(b["tipo"]):
		"inicio", "salida":
			return String(b["titulo"])
		"lugar":
			var e: Dictionary = Catalogo.todos().get(String(b["plantilla"]), {})
			return String(e.get("titulo", String(b["plantilla"])))
		"jefe":
			return String(Generador.JEFES.get(String(b["plantilla"]), {}).get("titulo", String(b["plantilla"])))
	return ""


## Las plantillas que valen para un nodo de relleno o de papel: no son lugares ni franjas, valen en el estilo (y no son `solo_mano`), se resuelven con `lleva`, son aceptadas si el mapa lo pide,
## y: con `papel`, ese papel (y ese glifo; el respiro no lleva glifo); sin `papel` (`sin_papel`), no tienen ninguno; `tipo`: premio|paso|salida («» = cualquiera que no sea de combate).
static func candidatas(esq: Dictionary, lleva: Array, papel: String = "", glifo: String = "", tipo: String = "", sin_papel: bool = false) -> Array:
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = []
	for cid in cat:
		var e: Dictionary = cat[cid]
		if Catalogo.es_lugar(e) or String(e["estira"]) != "" or not Catalogo.vale_en_estilo(e, String(esq["estilo"])) or not Catalogo.se_puede(e, lleva):
			continue
		if bool(esq["solo_aceptados"]) and not Catalogo.aceptado(e):
			continue
		if papel != "":
			if String(e.get("papel", "")) != papel or (papel != "respiro" and glifo != "" and Catalogo.glifo_de_papel(e) != glifo):
				continue
		else:
			if sin_papel and String(e.get("papel", "")) != "":
				continue
			if tipo == "" and Catalogo.es_combate(e):
				continue
		if tipo != "" and String(e["tipo"]) != tipo:
			continue
		if tipo == "salida" and not String(e["activa"]).contains("."):
			continue
		ids.append(cid)
	ids.sort()
	return ids


static func _con(lleva: Array, extra: Array) -> Array:
	var res: Array = lleva.duplicate()
	for g in extra:
		if not res.has(String(g)):
			res.append(String(g))
	return res


## Lo que se lleva antes de cada bloque y después de él: `trae` + el `da` de los hitos anteriores. {antes: [[…]], despues: [[…]]}.
static func que_se_lleva(esq: Dictionary) -> Dictionary:
	var antes: Array = []
	var despues: Array = []
	var ahora: Array = (esq["trae"] as Array).duplicate()
	for b in (esq["bloques"] as Array):
		antes.append(ahora.duplicate())
		if String(b["tipo"]) == "lugar":
			ahora = _con(ahora, b["da"])
		despues.append(ahora.duplicate())
	return {"antes": antes, "despues": despues}


## Segundos corriendo de una sala de `lado` casillas de lado medio, con un pasillo medio.
static func segundos_de_lado(lado: float) -> float:
	return (lado + PASILLO_MEDIO) * U_POR_CASILLA / V_CORRER


## Los segundos estimados de una plantilla de puzle (su plano + 1 casilla de suelo por lado).
static func segundos_de_plantilla(e: Dictionary) -> float:
	return segundos_de_lado((float(e["ancho"]) + 2.0 + float(e["alto"]) + 2.0) * 0.5)


static func _media(ids: Array, defecto: float) -> float:
	if ids.is_empty():
		return defecto
	var cat: Dictionary = Catalogo.todos()
	var s: float = 0.0
	for id in ids:
		s += segundos_de_plantilla(cat[id])
	return s / float(ids.size())


## Comprueba el esqueleto SIN generar nada. {valido, lleva_antes, lleva_despues, tramos: [{bloque, glifo, cuentas: {papel: n}, pide: {papel: n}}], avisos: [{bloque, texto}],
## textos: PackedStringArray, suma, ruta, errores}. Un aviso de bloque -1 es de todo el esqueleto (la ruta).
static func comprobar(esq: Dictionary) -> Dictionary:
	var res: Dictionary = {"valido": (esq["errores"] as PackedStringArray).is_empty(), "lleva_antes": [], "lleva_despues": [], "tramos": [], "avisos": [], "textos": PackedStringArray(),
		"suma": 0.0, "ruta": float(esq["ruta"]), "errores": esq["errores"]}
	var avisos: Array = res["avisos"]
	var bl: Array = esq["bloques"]
	var ll: Dictionary = que_se_lleva(esq)
	res["lleva_antes"] = ll["antes"]
	res["lleva_despues"] = ll["despues"]
	var cat: Dictionary = Catalogo.todos()
	var suma: float = 0.0
	for i in range(bl.size()):
		var b: Dictionary = bl[i]
		var antes: Array = ll["antes"][i]
		match String(b["tipo"]):
			"tramo":
				suma += float(b["segundos"])
				var pide: Dictionary = {}
				for p in (b["papeles"] as Array):
					pide[String(p)] = int(pide.get(String(p), 0)) + 1
				var cuentas: Dictionary = {}
				var sin: PackedStringArray = PackedStringArray()
				var pocas: PackedStringArray = PackedStringArray()
				for p in pide:
					var c: Array = candidatas(esq, antes, String(p), String(b["glifo"]))
					cuentas[p] = c.size()
					if c.size() == 0:
						sin.append(String(p))
					elif c.size() < int(pide[p]):
						pocas.append("%s (%d de %d)" % [String(p), c.size(), int(pide[p])])
				var ident: String = String(b["glifo"]) if String(b["glifo"]) != "" else "tramo"
				var donde: String = "en %s, con %s" % [String(esq["estilo"]), ", ".join(PackedStringArray(antes)) if not antes.is_empty() else "nada"] + (", aceptadas" if bool(esq["solo_aceptados"]) else "")
				if not sin.is_empty():
					avisos.append({"bloque": i, "texto": "%s: 0 plantillas con papel %s (%s)" % [ident, ", ".join(sin), donde]})
				if not pocas.is_empty():
					avisos.append({"bloque": i, "texto": "%s: pocas plantillas con papel %s (%s)" % [ident, ", ".join(pocas), donde]})
				# los papeles pedidos, solos, ya ocupan más que el tramo
				var minimo: float = 0.0
				for p2 in (b["papeles"] as Array):
					minimo += _media(candidatas(esq, antes, String(p2), String(b["glifo"])), segundos_de_lado(5.0))
				if minimo > float(b["segundos"]) * (1.0 + TOLERANCIA):
					avisos.append({"bloque": i, "texto": "los %d papeles pedidos ocupan ~%.0f s y el tramo es de %.0f s" % [(b["papeles"] as Array).size(), minimo, float(b["segundos"])]})
				(res["tramos"] as Array).append({"bloque": i, "glifo": String(b["glifo"]), "cuentas": cuentas, "pide": pide, "minimo": minimo})
			"lugar":
				var pl: String = String(b["plantilla"])
				if cat.has(pl) and Catalogo.es_lugar(cat[pl]):
					var tiene: Array = _con(antes, b["da"])
					if not Catalogo.se_puede(cat[pl], tiene):
						avisos.append({"bloque": i, "texto": "«%s» pide %s, que aún no se lleva" % [pl, ", ".join(PackedStringArray(Generador._runas_que_faltan(cat[pl], tiene)))]})
	res["suma"] = suma
	var ruta: float = float(esq["ruta"])
	if absf(suma - ruta) > ruta * TOLERANCIA:
		avisos.append({"bloque": -1, "texto": "los tramos suman %.0f s y la ruta objetivo es %.0f s (%+.0f %%)" % [suma, ruta, (suma - ruta) / ruta * 100.0]})
	var textos: PackedStringArray = PackedStringArray()
	for a in avisos:
		var b2: int = int(a["bloque"])
		textos.append("%s%s" % ["" if b2 < 0 else "%s (línea %d): " % [_nombre_corto(bl[b2]), int(bl[b2]["linea"])], String(a["texto"])])
	res["textos"] = textos
	return res


static func _nombre_corto(b: Dictionary) -> String:
	match String(b["tipo"]):
		"tramo":
			return "tramo de %.0f s" % float(b["segundos"])
		"lugar", "jefe":
			return String(b["plantilla"])
	return String(b["tipo"])


# =====================================================================================================================
#  3 · De esqueleto a receta
# =====================================================================================================================

static func _id_unico(base: String, usados: Dictionary) -> String:
	var id: String = base
	var k: int = 2
	while usados.has(id):
		id = "%s_%d" % [base, k]
		k += 1
	usados[id] = true
	return id


## Traduce el esqueleto en receta. {receta, avisos: PackedStringArray, tramos: [{bloque, pedidos, estimados, nodos: [{id, s}]}]}. Si el esqueleto tiene errores, la receta sale vacía.
static func a_receta(esq: Dictionary) -> Dictionary:
	var res: Dictionary = {"receta": {}, "avisos": PackedStringArray(), "tramos": []}
	if not (esq["errores"] as PackedStringArray).is_empty():
		(res["avisos"] as PackedStringArray).append("El esqueleto tiene errores: no se puede convertir en receta.")
		return res
	var avisos: PackedStringArray = res["avisos"]
	var cat: Dictionary = Catalogo.todos()
	var bl: Array = esq["bloques"]
	var ll: Dictionary = que_se_lleva(esq)
	var nodos: Array = []
	var uniones: Array = []
	var usados: Dictionary = {}
	var cadena: Array = []                    ## los ids del camino principal, en orden
	var puntos: Array = []                    ## los ids de los nodos del camino donde puede colgar un ramal
	var cierre_de: Dictionary = {}            ## id de un nodo de relleno con barrera → true (la unión SIGUIENTE se cierra con ella)
	var pos: int = -1
	for i in range(bl.size()):
		var b: Dictionary = bl[i]
		var antes: Array = ll["antes"][i]
		match String(b["tipo"]):
			"inicio":
				var nd: Dictionary = {"id": _id_unico("boca", usados), "tipo": "inicio", "titulo": String(b["titulo"]), "camino": "principal"}
				if String(b["a"]) != "":
					nd["a"] = String(b["a"])
				nodos.append(nd)
				cadena.append(nd["id"])
			"lugar":
				var pl: String = String(b["plantilla"])
				var nd2: Dictionary = {"id": _id_unico(pl.trim_prefix("lugar_"), usados), "tipo": "lugar", "plantilla": pl, "titulo": titulo_bloque(b), "camino": "principal"}
				if not (b["da"] as Array).is_empty():
					nd2["da"] = "+".join(PackedStringArray(b["da"]))
				nodos.append(nd2)
				cadena.append(nd2["id"])
			"jefe":
				var nd3: Dictionary = {"id": _id_unico("jefe", usados), "tipo": "jefe", "plantilla": String(b["plantilla"]), "titulo": titulo_bloque(b), "camino": "principal"}
				var lado: Vector2i = Generador.JEFES.get(String(b["plantilla"]), {}).get("lado_min", Vector2i(6, 6))
				nd3["tam"] = [lado.x, lado.y]                                ## la arena mínima de ese jefe (el elemental, 10 × 10)
				nodos.append(nd3)
				cadena.append(nd3["id"])
			"salida":
				var nd4: Dictionary = {"id": _id_unico("salida", usados), "tipo": "salida", "titulo": String(b["titulo"]), "a": String(b["a"]), "camino": "principal"}
				if String(b["llegada"]) != "":
					nd4["llegada"] = String(b["llegada"])
				if String(b["a"]) == "":
					avisos.append("línea %d: la salida no dice a dónde lleva (a=Nivel:entrada): la receta no valdrá hasta que lo diga." % int(b["linea"]))
				nodos.append(nd4)
				cadena.append(nd4["id"])
			"tramo":
				var info: Dictionary = _tramo(esq, b, i, antes, nodos, cadena, puntos, cierre_de, usados, avisos)
				(res["tramos"] as Array).append(info)
	# uniones de la cadena (con la barrera de los rellenos que la piden)
	for k in range(cadena.size() - 1):
		var u: Dictionary = {"de": cadena[k], "a": cadena[k + 1]}
		if cierre_de.has(cadena[k]):
			u["cierre"] = "barrera"
			u["abre"] = cadena[k]
		uniones.append(u)
	# ramales
	var m: int = puntos.size()
	var n_ram: int = int(esq["ramales"])
	var por_punto: Dictionary = {}
	for r in range(n_ram):
		var donde: String = String(cadena[0])
		if m > 0:
			donde = String(puntos[mini(int((float(r) + 0.5) * float(m) / float(n_ram)), m - 1)])
		por_punto[donde] = int(por_punto.get(donde, 0)) + 1
		var id_r: String = _id_unico("ramal%d" % (r + 1), usados)
		nodos.append({"id": id_r, "tipo": "puzle", "filtro": {"tipo": "premio", "sin_papel": true}, "titulo": "Ramal %d" % (r + 1), "camino": "ramal"})
		uniones.append({"de": donde, "a": id_r})
	if n_ram > 0 and m == 0:
		avisos.append("los ramales cuelgan de la boca: el camino no tiene ningún puzle donde colgarlos.")
	res["receta"] = {"nodos": nodos, "uniones": uniones}
	return res


## Un tramo: sus nodos de papel (en orden) y el relleno. Devuelve {bloque, pedidos, estimados, nodos}.
static func _tramo(esq: Dictionary, b: Dictionary, bi: int, lleva: Array, nodos: Array, cadena: Array, puntos: Array, cierre_de: Dictionary, usados: Dictionary, avisos: PackedStringArray) -> Dictionary:
	var cat: Dictionary = Catalogo.todos()
	var t_num: int = 0
	for k in range(bi):
		t_num += 1 if String((esq["bloques"] as Array)[k]["tipo"]) == "tramo" else 0
	t_num += 1
	var objetivo: float = float(b["segundos"])
	var glifo: String = String(b["glifo"])
	var papeles: Array = b["papeles"]
	# nodos de papel y su estimación (la media de las plantillas que valen)
	var papel_nodos: Array = []
	var acum: float = 0.0
	for p in papeles:
		var cands: Array = candidatas(esq, lleva, String(p), glifo)
		var s: float = _media(cands, segundos_de_lado(5.0))
		var id: String = _id_unico("t%d_%s" % [t_num, String(p)], usados)
		var nd: Dictionary = {"id": id, "tipo": "puzle", "filtro": {}, "papel": String(p), "titulo": "%s%s" % [(glifo.capitalize() + ": ") if glifo != "" else "", String(p)], "camino": "principal"}
		if glifo != "" and String(p) != "respiro":
			nd["glifo"] = glifo
		papel_nodos.append({"nd": nd, "s": s})
		acum += s
	# relleno: cuántos puzles y cuántas salas de combate (se busca lo que más se acerque al objetivo)
	var c_puz: Array = candidatas(esq, lleva, "", "", "", true)
	var s_p: float = _media(c_puz, segundos_de_lado(5.0))
	var s_c: float = segundos_de_lado(LADO_COMBATE)
	var falta: float = objetivo - acum
	var mejor_a: int = 0
	var mejor_b: int = 0
	var mejor_d: float = INF
	for a in range(0, 9):
		for c in range(0, 4):
			var d: float = absf(falta - float(a) * s_p - float(c) * s_c) + 0.01 * float(c)
			if d < mejor_d:
				mejor_d = d
				mejor_a = a
				mejor_b = c
	if c_puz.size() < mejor_a:
		avisos.append("tramo de %.0f s (línea %d): hacen falta %d puzles de relleno y solo hay %d plantillas sin papel que valgan." % [objetivo, int(b["linea"]), mejor_a, c_puz.size()])
	var estimado: float = acum + float(mejor_a) * s_p + float(mejor_b) * s_c
	if absf(estimado - objetivo) > objetivo * TOLERANCIA:
		avisos.append("tramo de %.0f s (línea %d): sale de %.0f s (%+.0f %%) con los papeles pedidos y el relleno que cabe." % [objetivo, int(b["linea"]), estimado, (estimado - objetivo) / objetivo * 100.0])
	# el relleno, entrelazado: puzles y, cada tres, una sala de combate
	var rellenos: Array = []
	var n_sal: int = candidatas(esq, lleva, "", "", "salida", true).size()
	var sal_usadas: int = 0
	var a_hechos: int = 0
	var c_hechos: int = 0
	while a_hechos < mejor_a or c_hechos < mejor_b:
		var toca_combate: bool = c_hechos < mejor_b and (a_hechos >= mejor_a or (a_hechos + c_hechos) % 3 == 2)
		if toca_combate:
			rellenos.append({"nd": {"id": _id_unico("t%d_combate%d" % [t_num, c_hechos + 1], usados), "tipo": "combate", "titulo": "Sala de combate", "camino": "principal"}, "s": s_c})
			c_hechos += 1
		else:
			var pide_salida: bool = a_hechos % 2 == 0 and sal_usadas * 2 + 2 <= n_sal
			var filtro: Dictionary = {"sin_papel": true}
			if pide_salida:
				filtro["tipo"] = "salida"
				sal_usadas += 1
			rellenos.append({"nd": {"id": _id_unico("t%d_puzle%d" % [t_num, a_hechos + 1], usados), "tipo": "puzle", "filtro": filtro, "titulo": "Puzle de relleno", "camino": "principal"}, "s": s_p,
				"salida": pide_salida})
			a_hechos += 1
	# a la cadena: primero el primer papel (pegado al hito); el relleno repartido DESPUÉS de cada papel desde el segundo (la última hueco, al final); sin papeles, todo seguido
	var k_p: int = papel_nodos.size()
	var huecos: Array = []
	for g in range(maxi(k_p, 1)):
		huecos.append([])
	for r in range(rellenos.size()):
		(huecos[(r + 1) % huecos.size()] as Array).append(rellenos[r])
	var en_orden: Array = []
	if k_p == 0:
		en_orden.append_array(huecos[0])
	else:
		for g in range(k_p):
			en_orden.append(papel_nodos[g])
			en_orden.append_array(huecos[g])
	var info: Dictionary = {"bloque": bi, "pedidos": objetivo, "estimados": estimado, "nodos": []}
	for x in en_orden:
		var nd5: Dictionary = x["nd"]
		nodos.append(nd5)
		cadena.append(nd5["id"])
		(info["nodos"] as Array).append({"id": nd5["id"], "s": float(x["s"])})
		if String(nd5["tipo"]) == "puzle":
			puntos.append(nd5["id"])
			if bool(x.get("salida", false)):
				cierre_de[nd5["id"]] = true
	return info
