extends RefCounted
## LOTES DE NIVELES (3/12/2026, fase 4 de docs/ANALISIS_GENERADOR_2026-12-02.md, «una sola fuente de verdad»).
## Los niveles generados que importan (bosques, playtest de puzles, cueva y ruinas de revisión, ruinas de los glifos y sus alternativas, la cárcel del recorrido)
## salían de scripts con TABLAS EN CÓDIGO: solo un programador podía tocarlas y volver a lanzar un script pisaba los retoques hechos en la herramienta.
## Ahora cada tabla es un archivo de datos, herramientas/generador_mapas/lotes/<lote>.json, y los scripts son envoltorios finos que llaman a `exportar_lote`.
##
## FORMATO DEL LOTE (JSON):
##   {"lote": "bosque", "descripcion": "…", "script": "herramientas/generar_niveles_bosque.gd",
##    "comun": {parámetros comunes a todos los niveles del lote (se pisan con los de cada nivel)},
##    "niveles": [ NIVEL, … ]}
## NIVEL:
##   "nombre"        el nombre del nivel (mapas/<nombre>.txt y su escena).
##   "parametros"    los parámetros del generador que pone el lote (con "semilla"). Los que no estén salen de `parametros_defecto()` o, si el nivel ya
##                   existe, del `; generador` de su .txt (así los retoques de parámetros hechos en la herramienta que el lote no fija se quedan).
##   "base"          opcional: "prueba" = los parámetros de partida son `Generador.parametros_prueba(nombre, kit, nº de puzles, parametros, puzles)` (los niveles Pt*).
##   "kit"           con "base": "prueba", el kit.
##   "receta_de"     opcional: el nombre de una receta de herramientas/generador_mapas/recetas/ que va en el parámetro `receta` (algoritmo «recorrido»).
##   "desde": "mapa" alternativa a todo lo anterior: el nivel se regenera desde su propio .txt (parámetros, retoques y plano), sin nada del lote.
##   "colocar"       la RECETA de colocación (lo que hacían los scripts para elegir sala a cada puzle): {"modo": "claros" | "en_orden" | "salas", "puzles": [ids en
##                   orden], "muestrarios": [ids], "enemigos_extra": [tipos], "cofre": "comun" | "epico", "avisos_ok": [trozos de aviso aceptados],
##                   "semilla_ini": n, "semillas_max": n}. Los tres modos son código (ver «Colocadores», abajo): son una búsqueda, no datos.
##   "puzles_mano", "anadidos", "apariciones"
##                   el RESULTADO de esa colocación, guardado (sala → puzle; [{que, tipo, premio, c: [x, y], forzar}]; [{cofre, enemigos}]). Es lo que se usa al
##                   regenerar (rápido y estable). Se vuelve a calcular con `recolocar` (o solo si cambia un parámetro de FORMA) y, al escribir, se guarda aquí.
##   "parametros_pieza", "piezas_mano"   ajustes a mano sobre el mapa generado (ver piezas_del_lote).
##   "post_mapa"     [nombres de post-pasos de MAPA registrados en código: "zonas_playtest", "adaptar_huecos"] (ver `_post_mapa`).
##   "post_escena"   [nodos que se añaden a la escena exportada]: {"nombre", "tipo", "script" (ruta del script), "id" (id del ext_resource), "padre" ("." si falta),
##                   "propiedades": {clave: valor}, "propiedades_de": nombre de una función registrada que las calcula del mapa ("destinos_alternativas")}.
##   "config"        (lote o nivel) ruta de un JSON de datos que lee un post-paso ("destinos_alternativas": mundo/datos_nivel/ruinas_alternativas.json).
##
## LOS RETOQUES MANDAN (al regenerar un nivel cuyo .txt existe y lleva la marca del generador):
##   · parámetros = los del .txt con los del lote encima (si uno del lote es distinto del guardado, gana el del lote y se dice en el informe);
##   · capas que el lote no pone (casillas pintadas, enlaces, movidos, plano congelado): las del .txt, tal cual;
##   · capas que el lote pone (puzles a mano, añadidos, apariciones): si la del .txt es distinta de lo que el lote da con los parámetros del .txt, se retocó en la
##     herramienta y manda la del .txt (con `recolocar` manda el lote y la del .txt sale como huérfana en el informe);
##   · si cambia un parámetro de FORMA (CLAVES_FORMA): el plano congelado no vale; lo que va por casilla (pintado, enlaces, movidos) sale como HUÉRFANO y no se
##     aplica; lo que va por sala (puzles a mano, salas fijas/vacías, tiradas, espejos) se lleva a la sala del mismo sitio (`Generador.reanclar`) o sale huérfano;
##     y si el nivel tiene receta de colocación, se vuelve a colocar;
##   · lo que el generador no puede encajar (`huerfanos` del mapa) también va al informe. Nada se tira en silencio: el informe lo lista y lo anterior va a la copia.
##   · un .txt SIN la marca del generador (adoptado como hecho a mano) no se toca nunca: se informa y se salta.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")

const DIR_LOTES: String = "res://herramientas/generador_mapas/lotes/"
const DIR_SALIDA: String = "res://output/"
## Las salas libres más grandes donde se prueba un muestrario (de generar_niveles_cueva_ruinas.gd: cada intento regenera el mapa entero).
const SALAS_MUESTRARIO: int = 10
## Los parámetros que cambian el PLANO. Copia de CLAVES_FORMA + CLAVES_FORMA_AVANZADAS de generador_mapas_ui.gd (3/12: no se carga la interfaz desde aquí; si
## cambia allí, cambiarlo aquí), más `receta`, que con el algoritmo «recorrido» es la forma entera.
const CLAVES_FORMA: Array[String] = ["algoritmo", "semilla", "ancho", "alto", "sala_min", "sala_max", "reparto", "densidad_salas", "puertas", "recto", "callejones",
	"ancho_pasillo", "forma", "relleno", "silueta", "metodo", "octavas", "tamano_sala", "suavizados", "region_min", "agua", "n_salas", "lado_min", "lado_max", "simetria", "pasillos", "bucles",
	"claros", "tamano_claro", "ancho_camino", "sinuosidad", "bucles_claros", "apertura", "hierba_alta", "rio", "ancho_rio", "lados_salida", "paso_tierra", "ancho_precipicio",
	"muros_interiores", "muros_irregulares", "tamano", "rio_sinuoso", "tamano_auto", "receta", "salas_grandes"]
## (11/12: lo que va por SALA y se lleva con `reanclar` si cambia la forma es `Generador.CLAVES_POR_SALA`, y lo lleva `Generador.llevar_por_sala`, el mismo
## código que usa la herramienta: antes aquí faltaban los nombres de sala, los títulos de los claros y los cofres que aparecen al resolver un puzle.)
## Las capas del .txt que pone el lote y su prefijo de línea.
const CAPAS_LOTE: Dictionary = {"puzles": "; puzles ", "anadidos": "; anadidos ", "apariciones": "; apariciones "}


# =====================================================================================================================
#  Leer y escribir lotes
# =====================================================================================================================

static func ruta_lote(nombre: String) -> String:
	return DIR_LOTES + nombre + ".json"


## Los nombres (sin .json) de los lotes, en orden.
static func lotes() -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	for f in DirAccess.get_files_at(DIR_LOTES):
		if String(f).ends_with(".json"):
			res.append(String(f).get_basename())
	res.sort()
	return res


## El lote con ese nombre ({} si no existe o no es un diccionario JSON).
static func leer_lote(nombre: String) -> Dictionary:
	var ruta: String = ruta_lote(nombre)
	if not FileAccess.file_exists(ruta):
		return {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return j if j is Dictionary else {}


## Guarda el lote (tabuladores, claves en el orden en que están: el archivo lo leen personas).
static func escribir_lote(nombre: String, lote: Dictionary) -> String:
	var f: FileAccess = FileAccess.open(ruta_lote(nombre), FileAccess.WRITE)
	if f == null:
		return "No se pudo escribir %s." % ruta_lote(nombre)
	f.store_string(JSON.stringify(lote, "\t", false) + "\n")
	f.close()
	return ""


## El nivel de ese nombre en algún lote: {"lote": nombre del lote, "entrada": el nivel} o {}.
static func buscar_nivel(nombre: String) -> Dictionary:
	for l in lotes():
		var lote: Dictionary = leer_lote(l)
		for e in lote.get("niveles", []):
			if String((e as Dictionary).get("nombre", "")) == nombre:
				return {"lote": l, "entrada": e}
	return {}


# =====================================================================================================================
#  De la entrada del lote a lo que recibe `generar`
# =====================================================================================================================

## Los parámetros que fija el lote para ese nivel (solo los explícitos: los de serie los pone `generar`), ya con sus tipos.
static func parametros_lote(entrada: Dictionary, lote: Dictionary) -> Dictionary:
	var nombre: String = String(entrada["nombre"])
	var propios: Dictionary = Exportador._tipar(entrada.get("parametros", {}))
	var par: Dictionary = {}
	if String(entrada.get("base", "")) == "prueba":
		# Los niveles Pt* (generar_playtest_puzles.gd): la base común vive en el generador, `parametros_prueba` (con "tamano": "auto" mide el mapa por sus puzles).
		var lista: Array = (entrada.get("colocar", {}) as Dictionary).get("puzles", [])
		par = Generador.parametros_prueba(nombre, String(entrada.get("kit", "demo")), lista.size(), propios, lista)
	else:
		par = Exportador._tipar(lote.get("comun", {}))
		par.merge(propios, true)
	par["nombre"] = nombre
	if String(entrada.get("receta_de", "")) != "":
		par["receta"] = Exportador.leer_receta(String(entrada["receta_de"]))
	return par


## La colocación guardada en el lote: {puzles_mano: {sala: id}, anadidos: [...], apariciones: [...]}, con los tipos de `generar` (Vector2i, int).
static func colocado(entrada: Dictionary) -> Dictionary:
	var pm: Dictionary = {}
	var d: Dictionary = entrada.get("puzles_mano", {})
	for k in d:
		pm[int(String(k))] = String(d[k])
	var an: Array = []
	for a in entrada.get("anadidos", []):
		var b: Dictionary = (a as Dictionary).duplicate(true)
		var c: Array = b.get("c", [0, 0])
		b["c"] = Vector2i(int(c[0]), int(c[1]))
		an.append(b)
	var ap: Array = []
	for x in entrada.get("apariciones", []):
		ap.append({"cofre": String(x["cofre"]), "enemigos": Array(x["enemigos"]).map(func(e: Variant) -> String: return String(e))})
	return {"puzles_mano": pm, "anadidos": an, "apariciones": ap}


## Lo contrario de `colocado`: para guardar en el JSON.
static func colocado_a_json(col: Dictionary) -> Dictionary:
	var pm: Dictionary = {}
	var claves: Array = (col["puzles_mano"] as Dictionary).keys()
	claves.sort()
	for k in claves:
		pm[str(int(k))] = String(col["puzles_mano"][k])
	var an: Array = []
	for a in col["anadidos"]:
		var b: Dictionary = {}
		for k in a:
			b[k] = [int(a[k].x), int(a[k].y)] if a[k] is Vector2i else a[k]
		an.append(b)
	return {"puzles_mano": pm, "anadidos": an, "apariciones": (col["apariciones"] as Array).duplicate(true)}


static func _generar(par: Dictionary, col: Dictionary, retoques: Dictionary = {}, enlaces: Dictionary = {}, movidos: Dictionary = {}, plano: Dictionary = {}) -> Dictionary:
	return Generador.new().generar(par, retoques, enlaces, col.get("puzles_mano", {}), movidos, col.get("anadidos", []), col.get("apariciones", []), plano)


# =====================================================================================================================
#  Colocadores (código: son una BÚSQUEDA, no datos). Sacados sin cambiar nada de los scripts de antes.
# =====================================================================================================================

## Vuelve a colocar los puzles de la receta `colocar` con estos parámetros. {} si no caben (y el porqué en `motivos`); si caben, {puzles_mano, anadidos, apariciones, mapa}.
static func colocar(entrada: Dictionary, par: Dictionary, motivos: PackedStringArray) -> Dictionary:
	var cfg: Dictionary = entrada.get("colocar", {})
	match String(cfg.get("modo", "")):
		"en_orden":
			return _colocar_en_orden(par, cfg, motivos)
		"claros":
			return _colocar_claros(par, cfg, motivos)
		"salas":
			return _colocar_salas(par, cfg, motivos)
	motivos.append("modo de colocación desconocido: «%s»" % String(cfg.get("modo", "")))
	return {}


## Los niveles Pt* (generar_playtest_puzles.gd): `Generador.colocar_en_orden` y, para guardar lo pedido (con `forzar`), los cofres de las plantillas «salida» otra vez.
static func _colocar_en_orden(par: Dictionary, cfg: Dictionary, motivos: PackedStringArray) -> Dictionary:
	var r: Array = Generador.colocar_en_orden(par, cfg.get("puzles", []))
	if r.is_empty():
		motivos.append("sem %d: no caben los puzles en orden" % int(par["semilla"]))
		return {}
	var asign: Dictionary = r[0]
	var cs: Array = _cofres_salida(par, asign, "comun")
	return {"puzles_mano": asign, "anadidos": cs[0], "apariciones": cs[1], "mapa": r[1]}


## Un cofre (común o épico) enlazado a cada puzle de tipo «salida» (no tiene premio propio): dentro de la plantilla (`; cofre_salida`, forzado) o junto al activador.
## Igual que `Generador.colocar_en_orden` y que `_colocar` de generar_niveles_bosque.gd (que además sabía de cofres épicos). [anadidos, apariciones].
static func _cofres_salida(par: Dictionary, asign: Dictionary, tipo: String) -> Array:
	var anadidos: Array = []
	var apariciones: Array = []
	var m0: Dictionary = Generador.new().generar(par, {}, {}, asign)
	var salas: Dictionary = {}
	for s in m0["salas"]:
		salas[int(s["id"])] = s
	for sid in asign:
		if String(Catalogo.todos()[asign[sid]]["tipo"]) == "salida":
			var r: Rect2i = salas[sid]["rect"]
			apariciones.append({"cofre": "a%d" % anadidos.size(), "enemigos": ["pz%d" % int(sid)]})
			var ped: Dictionary = {"que": "cofre", "tipo": tipo, "premio": "fragmento_savia:1+oro:60" if tipo == "epico" else ""}
			var dentro: Vector2i = Generador.cofre_de_plantilla(m0, salas[sid], String(asign[sid]))
			ped["c"] = dentro if dentro.x >= 0 else Generador.junto_al_activador(m0, salas[sid], String(asign[sid]), r)
			if dentro.x >= 0:
				ped["forzar"] = true
			anadidos.append(ped)
	return [anadidos, apariciones]


static func _hay_rol(m: Dictionary, rol: String) -> bool:
	for s in m["salas"]:
		if String(s["rol"]) == rol:
			return true
	return false


## Los bosques (generar_niveles_bosque.gd, `_colocar`): un puzle por claro libre, en orden desde la entrada, dejando al menos un claro sin puzle; con cabaña y
## campamento si los piden; cofre enlazado a los «salida»; sin avisos salvo el del cofre recolocado y los de `avisos_ok`.
static func _colocar_claros(par: Dictionary, cfg: Dictionary, motivos: PackedStringArray) -> Dictionary:
	var lista: Array = cfg.get("puzles", [])
	var base: Dictionary = Generador.new().generar(par)
	var sem: int = int(par["semilla"])
	if not (base["errores"] as Array).is_empty():
		motivos.append("sem %d: errores %s" % [sem, str(base["errores"])])
		return {}
	var libres: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dist"]) < int(b["dist"]))
	if libres.size() < lista.size() + 1:
		motivos.append("sem %d: solo %d claros libres para %d puzles" % [sem, libres.size(), lista.size()])
		return {}
	if String(par.get("cabana", "")) != "" and (base["cabana"] as Dictionary).is_empty():
		motivos.append("sem %d: sin sitio para la cabaña" % sem)
		return {}
	if int(par.get("campamentos", 0)) > 0 and not _hay_rol(base, "campamento"):
		motivos.append("sem %d: sin campamento" % sem)
		return {}
	var asign: Dictionary = {}
	for cid in lista:
		var puesto: bool = false
		for s in libres:
			var sid: int = int(s["id"])
			if asign.has(sid):
				continue
			var prueba: Dictionary = asign.duplicate()
			prueba[sid] = cid
			var m: Dictionary = Generador.new().generar(par, {}, {}, prueba)
			var todos: bool = (m["errores"] as Array).is_empty()
			for k in prueba:
				todos = todos and String((m["puzles"] as Dictionary).get(k, "")) == String(prueba[k])
			if todos and _hay_rol(m, "campamento") == (int(par.get("campamentos", 0)) > 0) and (String(par.get("cabana", "")) == "" or not (m["cabana"] as Dictionary).is_empty()):
				asign = prueba
				puesto = true
				break
		if not puesto:
			motivos.append("sem %d: no cabe %s" % [sem, str(cid)])
			return {}
	var cs: Array = _cofres_salida(par, asign, String(cfg.get("cofre", "comun")))
	var m2: Dictionary = Generador.new().generar(par, {}, {}, asign, {}, cs[0], cs[1])
	for k in asign:
		if String((m2["puzles"] as Dictionary).get(k, "")) != String(asign[k]):
			motivos.append("sem %d: el puzle de la sala %d cambió al añadir los cofres" % [sem, int(k)])
			return {}
	if (m2["anadidos"] as Array).size() != (cs[0] as Array).size() or (m2["apariciones"] as Array).size() != (cs[1] as Array).size() or not (m2["errores"] as Array).is_empty():
		motivos.append("sem %d: los cofres enlazados no caben (%s)" % [sem, str(m2["errores"])])
		return {}
	var malos: Array = []
	for av in m2["avisos"]:
		# El cofre de un puzle «salida» se pide encima de su activador y el generador lo deja en la casilla libre más cercana: es lo esperado.
		var vale: bool = String(av).begins_with("El cofre que ponías en") and String(av).contains("era el sitio válido más cercano")
		for ok in cfg.get("avisos_ok", []):
			vale = vale or String(av).contains(String(ok))
		if not vale:
			malos.append(String(av))
	if not malos.is_empty():
		motivos.append("sem %d: avisos %s" % [sem, str(malos.slice(0, 2))])
		return {}
	return {"puzles_mano": asign, "anadidos": cs[0], "apariciones": cs[1], "mapa": m2}


## La cueva y las ruinas (generar_niveles_cueva_ruinas.gd, `_colocar`; también las ruinas de los glifos y sus alternativas): los muestrarios en las salas grandes
## (de más grande a más pequeña), los puzles de la entrada hacia fuera y un enemigo extra por sala libre que sobre, la más lejana primero.
static func _colocar_salas(par: Dictionary, cfg: Dictionary, motivos: PackedStringArray) -> Dictionary:
	var sem: int = int(par["semilla"])
	var base: Dictionary = Generador.new().generar(par)
	if not (base["errores"] as Array).is_empty():
		motivos.append("sem %d: errores %s" % [sem, str(base["errores"])])
		return {}
	var puzles: Array = cfg.get("puzles", [])
	var muestrarios: Array = cfg.get("muestrarios", [])
	var extra: Array = cfg.get("enemigos_extra", [])
	var libres: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "")
	if libres.size() < puzles.size() + extra.size() + 1:
		motivos.append("sem %d: solo %d salas libres para %d plantillas y %d enemigos" % [sem, libres.size(), puzles.size(), extra.size()])
		return {}
	var asign: Dictionary = {}
	var grandes: Array = (base["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s["rol"]) == "grande")
	if grandes.size() < muestrarios.size():
		motivos.append("sem %d: solo se talló %d sala grande de %d" % [sem, grandes.size(), muestrarios.size()])
		return {}
	grandes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["rect"] as Rect2i).get_area() > (b["rect"] as Rect2i).get_area())
	for cid in muestrarios:
		if not _poner(par, grandes.slice(0, SALAS_MUESTRARIO), asign, String(cid), sem, motivos):
			return {}
	var cerca: Array = libres.duplicate()
	cerca.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dist"]) < int(b["dist"]))
	for cid in puzles:
		if not _poner(par, cerca, asign, String(cid), sem, motivos):
			return {}
	var anadidos: Array = []
	var m0: Dictionary = Generador.new().generar(par, {}, {}, asign)
	var salas: Dictionary = {}
	for s in m0["salas"]:
		salas[int(s["id"])] = s
	var sobran: Array = cerca.filter(func(s: Dictionary) -> bool: return not asign.has(int(s["id"])))
	sobran.reverse()
	var k: int = 0
	for tipo in extra:
		if k >= sobran.size():
			motivos.append("sem %d: no sobra sala para el enemigo %s" % [sem, str(tipo)])
			return {}
		var r: Rect2i = salas[int(sobran[k]["id"])]["rect"]
		anadidos.append({"que": "enemigo", "tipo": String(tipo), "c": r.position + r.size / 2})
		k += 1
	var m2: Dictionary = Generador.new().generar(par, {}, {}, asign, {}, anadidos, [])
	for sid in asign:
		if String((m2["puzles"] as Dictionary).get(sid, "")) != String(asign[sid]):
			motivos.append("sem %d: el puzle de la sala %d cambió al añadir los enemigos" % [sem, int(sid)])
			return {}
	if (m2["anadidos"] as Array).size() != anadidos.size() or not (m2["errores"] as Array).is_empty():
		motivos.append("sem %d: los enemigos añadidos no caben (%s)" % [sem, str(m2["errores"])])
		return {}
	var malos: Array = []
	for av in m2["avisos"]:
		var vale: bool = false
		for ok in cfg.get("avisos_ok", []):
			vale = vale or String(av).contains(String(ok))
		if not vale:
			malos.append(String(av))
	if not malos.is_empty():
		motivos.append("sem %d: avisos %s" % [sem, str(malos.slice(0, 2))])
		return {}
	return {"puzles_mano": asign, "anadidos": anadidos, "apariciones": [], "mapa": m2}


## `cid` en la primera sala de `orden` (sin nada aún) donde el generador lo acepta. false si en ninguna.
static func _poner(par: Dictionary, orden: Array, asign: Dictionary, cid: String, sem: int, motivos: PackedStringArray) -> bool:
	for s in orden:
		var sid: int = int(s["id"])
		if asign.has(sid):
			continue
		var prueba: Dictionary = asign.duplicate()
		prueba[sid] = cid
		var m: Dictionary = Generador.new().generar(par, {}, {}, prueba)
		var todos: bool = (m["errores"] as Array).is_empty()
		for kk in prueba:
			todos = todos and String((m["puzles"] as Dictionary).get(kk, "")) == String(prueba[kk])
		if todos:
			asign[sid] = cid
			return true
	motivos.append("sem %d: no cabe %s" % [sem, cid])
	return false


# =====================================================================================================================
#  Post-pasos (lo que los scripts hacían DESPUÉS de generar o de exportar)
# =====================================================================================================================

## Post-pasos de MAPA registrados. Se aplican al mapa ya generado (antes de escribir el .txt). Cada uno, por qué es código:
##   "zonas_playtest" (generar_playtest_puzles.gd): una `; zona` con rótulo «n · Título» y nombre `pt_<puzle>` por cada puzle, en orden de cercanía al inicio.
##                    Sale de los rectángulos de las salas y de los títulos del catálogo: no se puede escribir a mano en el lote sin que se desfase.
##   "adaptar_huecos" (generar_ruinas_glifos.gd): las piezas `*_galeria_vacio` / `*_patio_vacio` de las plantillas se vuelven casillas de vacío (letra espacio).
static func _post_mapa(nombre: String, m: Dictionary) -> String:
	match nombre:
		"zonas_playtest":
			_zonas_playtest(m)
		"adaptar_huecos":
			adaptar_huecos(m)
		_:
			return "post-paso de mapa desconocido: «%s»" % nombre
	return ""


static func _zonas_playtest(m: Dictionary) -> void:
	var salas: Dictionary = {}
	for s in m["salas"]:
		salas[int(s["id"])] = s
	var elegido: Dictionary = m.get("puzles_mano", {})
	if elegido.is_empty():
		elegido = m.get("puzles", {})      # 17/12/2026: un lote con receta y sin colocación guardada (PtBosque01Tanda) no trae `puzles_mano`: los puzles de la receta
	var orden: Array = elegido.keys().filter(func(sid: Variant) -> bool: return salas.has(int(sid)))
	orden.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	var n: int = 0
	var lineas = m["lineas"]
	for sid in orden:
		n += 1
		var cid: String = String(elegido[sid])
		var r: Rect2i = salas[sid]["rect"]
		var t: String = "%d._%s" % [n, String(Catalogo.todos()[cid]["titulo"]).replace(":", "").replace("(", "").replace(")", "").replace(",", "").replace(" ", "_")]
		lineas.append("; zona %d,%d..%d,%d %s mezcla=0.5 nombre=pt_%s rotulo=%s" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, String(m["parametros"]["luz"]), cid, t])
	m["lineas"] = lineas


## 27/12/2026 · Lo que el generador no sabe poner y el lote escribe a mano, encima del mapa generado:
##   "parametros_pieza"  {"x,y": "clave=valor …"}   se añaden a la línea ; pieza de esa casilla (los gatos de la galería de la cueva);
##   "piezas_mano"       ["pieza <id> <tipo> x y …"]  líneas enteras (la sal y la jaula).
## Devuelve los avisos: un parámetro cuya casilla ya no tiene pieza no se pierde en silencio.
static func piezas_del_lote(entrada: Dictionary, m: Dictionary) -> PackedStringArray:
	var avisos := PackedStringArray()
	var params: Dictionary = entrada.get("parametros_pieza", {})
	var sueltas: Array = entrada.get("piezas_mano", [])
	if params.is_empty() and sueltas.is_empty():
		return avisos
	var lineas = m["lineas"]
	for donde in params:
		var xy: PackedStringArray = String(donde).split(",")
		var puesto: bool = false
		for i in range(lineas.size()):
			var t: PackedStringArray = String(lineas[i]).split(" ", false)
			if t.size() >= 6 and t[1] == "pieza" and t[4] == xy[0] and t[5] == xy[1]:
				lineas[i] = String(lineas[i]) + " " + String(params[donde])
				puesto = true
				break
		if not puesto:
			avisos.append("parametros_pieza: no hay pieza en (%s); «%s» no se ha puesto" % [donde, String(params[donde])])
	for linea in sueltas:
		lineas.append("; " + String(linea))
	m["lineas"] = lineas
	return avisos


## Los espacios de una plantilla significan «no tocar»: se reserva el hueco como cuenca y se convierte DESPUÉS de colocar las salas, antes de exportar.
## (De generar_ruinas_glifos.gd, sin cambios; lo usan también captura_ruinas_glifos.gd y prueba_ruinas_glifos.gd a través de ese script.)
static func adaptar_huecos(m: Dictionary) -> void:
	var quitar: Array = []
	var huecos: Array = []
	for linea in m["lineas"]:
		var t: PackedStringArray = String(linea).split(" ", false)
		if t.size() < 7 or t[1] != "pieza" or not (t[2].ends_with("_galeria_vacio") or t[2].ends_with("_patio_vacio")): continue
		quitar.append(linea)
		for parte in t:
			if not parte.begins_with("celdas="): continue
			for xy in parte.substr(7).split("+", false):
				var par: PackedStringArray = xy.split(",")
				var c := Vector2i(int(par[0]), int(par[1]))
				var fila: String = m["filas"][c.y]
				m["filas"][c.y] = fila.substr(0, c.x) + " " + fila.substr(c.x + 1)
				huecos.append(c)
	for linea in quitar: m["lineas"].erase(linea)
	m["precipicio"] = huecos
	if not String(m.get("letras_extra", "")).contains(" "): m["letras_extra"] = String(m.get("letras_extra", "")) + " "


## Los nodos de `post_escena` con sus propiedades ya calculadas (el formato que entiende `Exportador.exportar`, opción "nodos_escena").
static func nodos_escena(entrada: Dictionary, lote: Dictionary, m: Dictionary) -> Array:
	var res: Array = []
	for n in entrada.get("post_escena", []):
		var d: Dictionary = (n as Dictionary).duplicate(true)
		var props: Dictionary = d.get("propiedades", {})
		match String(d.get("propiedades_de", "")):
			"":
				pass
			"destinos_alternativas":
				props["destinos"] = _destinos_alternativas(String(entrada.get("config", lote.get("config", ""))), String(entrada["nombre"]), m)
			_:
				push_error("post-paso de escena desconocido: «%s»" % String(d["propiedades_de"]))
		d["propiedades"] = props
		d.erase("propiedades_de")
		res.append(d)
	return res


## «destinos_alternativas» (generar_ruinas_alternativas.gd): por cada sala del ala (mundo/datos_nivel/ruinas_alternativas.json, lo escribe
## tools/preparar_ruinas_variantes.py), la casilla de su entrada en ESTE mapa. Es código porque sale de dónde cayó cada plantilla.
static func _destinos_alternativas(config: String, nombre: String, mapa: Dictionary) -> Array:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(config)) if config != "" and FileAccess.file_exists(config) else null
	var destinos: Array = []
	if not datos is Dictionary:
		push_error("destinos_alternativas: no se puede leer %s" % config)
		return destinos
	for ala in datos["alas"]:
		if String(ala["nombre"]) != nombre:
			continue
		for datos_sala in ala["salas"]:
			for sala in mapa["salas"]:
				if String(sala.get("catalogo", "")) != String(datos_sala["id"]): continue
				var entrada: Vector2i = _entrada_de_sala(mapa, sala, datos_sala)
				destinos.append({"numero": int(datos_sala["numero"]), "titulo": datos_sala["titulo"], "id": datos_sala["id"], "celda": entrada})
	return destinos


static func _entrada_de_sala(mapa: Dictionary, sala: Dictionary, datos: Dictionary) -> Vector2i:
	var origen: Vector2i = Vector2i.ZERO
	var plantilla: Dictionary = Catalogo.todos()[String(datos["id"])]
	for linea in plantilla["lineas"]:
		var t: PackedStringArray = String(linea).split(" ", false)
		if t.size() < 6 or t[1] != "pieza" or not t[4].is_valid_int() or not t[5].is_valid_int(): continue
		var ancla: String = String(sala["inst"]) + "_" + t[2]
		for global in mapa["lineas"]:
			var g: PackedStringArray = String(global).split(" ", false)
			if g.size() >= 6 and g[1] == "pieza" and g[2] == ancla:
				origen = Vector2i(int(g[4]) - int(t[4]), int(g[5]) - int(t[5]))
		break
	var x: int = int(datos["entrada"][0])
	if x < 0:
		var ancho: int = int(sala["rect"].size.x)
		x = int((ancho - 1) / 2) if x == -1 else ancho - 1
	var celda: Vector2i = origen + Vector2i(x, int(datos["entrada"][1]))
	# 3/12 (salas a medida, algoritmo «recorrido»): la plantilla puede ir girada o en espejo y el desplazamiento de `entrada` caer en el muro.
	# Entonces, la casilla de suelo de la sala más cercana a la calculada.
	var filas: PackedStringArray = mapa["filas"]
	var ocupadas: Dictionary = {}          # casillas con una pieza encima (una columna, un pedestal…): ahí no se puede aparecer
	for global in mapa["lineas"]:
		var g: PackedStringArray = String(global).split(" ", false)
		if g.size() >= 6 and g[1] == "pieza" and g[4].is_valid_int() and g[5].is_valid_int():
			ocupadas[Vector2i(int(g[4]), int(g[5]))] = true
	var es_suelo := func(q: Vector2i) -> bool: return q.y >= 0 and q.y < filas.size() and q.x >= 0 and q.x < filas[q.y].length() and filas[q.y][q.x] != "#" and filas[q.y][q.x] != " " and filas[q.y][q.x] != "~" and not ocupadas.has(q)
	if es_suelo.call(celda):
		return celda
	var r: Rect2i = sala["rect"]
	var mejor: Vector2i = celda
	var dmin: float = INF
	for yy in range(r.position.y, r.end.y):
		for xx in range(r.position.x, r.end.x):
			var q := Vector2i(xx, yy)
			if es_suelo.call(q) and Vector2(q - celda).length() < dmin:
				dmin = Vector2(q - celda).length()
				mejor = q
	return mejor


# =====================================================================================================================
#  Construir un nivel (en memoria): el lote como base y el .txt encima
# =====================================================================================================================

## Lo que hay en disco para ese nivel. `opciones` puede traer "texto_txt" / "texto_escena" (en memoria, para las pruebas: "" = no existe).
static func _destino(nombre: String, opciones: Dictionary) -> Dictionary:
	var est: Dictionary = Exportador.estado_destino(nombre)
	var d: Dictionary = {"txt": "", "escena": "", "horneado": String(est["horneado"]),
		"ruta_txt": String(est["mapa"]) if String(est["mapa"]) != "" else Exportador.ruta_mapa(nombre),
		"ruta_escena": String(est["escena"]) if String(est["escena"]) != "" else Exportador.ruta_escena(nombre)}
	d["txt"] = String(opciones["texto_txt"]) if opciones.has("texto_txt") else (FileAccess.get_file_as_string(String(est["mapa"])) if String(est["mapa"]) != "" else "")
	d["escena"] = String(opciones["texto_escena"]) if opciones.has("texto_escena") else (FileAccess.get_file_as_string(String(est["escena"])) if String(est["escena"]) != "" else "")
	if opciones.has("texto_txt") or opciones.has("texto_escena"):
		d["horneado"] = ""
	return d


## Las líneas de las capas del lote (`; puzles`, `; anadidos`, `; apariciones`) de un texto de mapa: {capa: línea o ""}.
static func _capas(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for c in CAPAS_LOTE:
		res[c] = ""
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		for c in CAPAS_LOTE:
			if l.begins_with(String(CAPAS_LOTE[c])):
				res[c] = l
	return res


static func _igual(a: Variant, b: Variant) -> bool:
	return var_to_str(a) == var_to_str(b)


## EL NÚCLEO. El mapa de un nivel del lote, en memoria, con los retoques de su .txt encima. Devuelve el INFORME del nivel:
##   {nombre, lote, estado: "igual" | "cambia" | "huerfanos" | "nuevo" | "a_mano" | "error", error, mapa, texto (el .txt nuevo), escena (la .tscn nueva),
##    escena_segura, avisos, retoques (capas que vienen del .txt), parametros_cambiados ([{clave, txt, lote}]), huerfanos ([{tipo, clave, motivo, …}]),
##    resumen (PackedStringArray: qué cambia), recolocado (bool), colocacion (la usada, para guardarla), ruta_txt, ruta_escena, nodos (post_escena resueltos)}
## `opciones`: "recolocar" (bool) vuelve a colocar con la receta `colocar`; "buscar" (bool) además busca semilla desde `semilla_ini`;
## "texto_txt" / "texto_escena" (String) sustituyen lo que hay en disco (pruebas).
static func construir(entrada: Dictionary, lote: Dictionary, opciones: Dictionary = {}) -> Dictionary:
	var nombre: String = String(entrada.get("nombre", ""))
	var inf: Dictionary = {"nombre": nombre, "lote": String(lote.get("lote", "")), "estado": "", "error": "", "mapa": {}, "texto": "", "escena": "", "escena_segura": true,
		"avisos": [], "retoques": [], "parametros_cambiados": [], "huerfanos": [], "resumen": [], "recolocado": false,
		"colocacion": {}, "ruta_txt": "", "ruta_escena": "", "nodos": []}
	var mal: String = Exportador.nombre_valido(nombre)
	if mal != "":
		return _error(inf, mal)
	var d: Dictionary = _destino(nombre, opciones)
	inf["ruta_txt"] = d["ruta_txt"]
	inf["ruta_escena"] = d["ruta_escena"]
	var txt: String = d["txt"]
	if txt != "" and not txt.contains(Exportador.MARCA):
		inf["estado"] = "a_mano"
		inf["resumen"].append("%s no lleva la marca del generador (adoptado como nivel hecho a mano): no se toca." % String(d["ruta_txt"]).get_file())
		return inf
	if String(d["escena"]) != "" and not String(d["escena"]).contains(Exportador.MARCA_ESCENA):
		return _error(inf, "%s no la generó la herramienta: no se pisa." % String(d["ruta_escena"]).get_file())
	if String(d["horneado"]) != "":
		return _error(inf, "Existe %s (nivel horneado): la maqueta cargaría ese y no el mapa." % String(d["horneado"]).get_file())
	var m: Dictionary = {}
	if String(entrada.get("desde", "")) == "mapa":
		if txt == "":
			return _error(inf, "«desde: mapa» pero no hay %s." % String(d["ruta_txt"]).get_file())
		m = Exportador.generar_desde_texto(txt)
		if m.is_empty():
			return _error(inf, "%s no tiene la línea `; generador`." % String(d["ruta_txt"]).get_file())
		inf["huerfanos"].append_array(m.get("huerfanos", []))
	else:
		var par_lote: Dictionary = parametros_lote(entrada, lote)
		var col: Dictionary = colocado(entrada)
		var recolocar: bool = bool(opciones.get("recolocar", false)) or bool(opciones.get("buscar", false)) or ((col["puzles_mano"] as Dictionary).is_empty() and entrada.has("colocar") and not (entrada.get("colocar", {}).get("puzles", []) as Array).is_empty() and not entrada.has("puzles_mano"))
		if txt == "":
			if recolocar and entrada.has("colocar"):
				var c: Dictionary = _recolocar(entrada, par_lote, opciones, inf)
				if c.is_empty():
					return inf
				col = c
				par_lote["semilla"] = int(c.get("semilla", par_lote["semilla"]))
			m = _generar(par_lote, col)
			inf["colocacion"] = col
			inf["huerfanos"].append_array(m.get("huerfanos", []))
		else:
			m = _fusionar(entrada, par_lote, col, txt, recolocar, opciones, inf)
			if m.is_empty():
				return inf
	for pp in entrada.get("post_mapa", []):
		var e: String = _post_mapa(String(pp), m)
		if e != "":
			return _error(inf, e)
	for aviso in piezas_del_lote(entrada, m):
		inf["avisos"].append(aviso)
	var errores: PackedStringArray = Exportador.validar(m)
	if not errores.is_empty():
		return _error(inf, "El mapa no pasa la validación: " + errores[0])
	inf["mapa"] = m
	inf["texto"] = Exportador.texto_mapa(m)
	inf["nodos"] = nodos_escena(entrada, lote, m)
	var fe: Dictionary = Exportador.escena_final(m, inf["nodos"], String(d["escena"]))
	inf["escena"] = fe["texto"]
	inf["escena_segura"] = fe["seguro"]
	for a in fe["avisos"]:
		inf["avisos"].append(String(a))
	if not (fe["conservados"] as PackedStringArray).is_empty():
		inf["resumen"].append("escena: se conservan los nodos añadidos a mano %s" % ", ".join(fe["conservados"]))
	# Estado.
	if txt == "":
		inf["estado"] = "nuevo"
	else:
		var igual_t: bool = Exportador._sin_fecha(String(inf["texto"])) == Exportador._sin_fecha(txt)
		var igual_e: bool = String(inf["escena"]) == String(d["escena"])
		if not igual_t:
			inf["resumen"].append_array(resumen_cambios(txt, String(inf["texto"]), m))
		if not igual_e:
			inf["resumen"].append("escena %s: %s" % [String(d["ruta_escena"]).get_file(), _resumen_escena(String(d["escena"]), String(inf["escena"]))])
		inf["estado"] = "igual" if igual_t and igual_e else "cambia"
	if not (inf["huerfanos"] as Array).is_empty():
		inf["estado"] = "huerfanos"
	if not bool(inf["escena_segura"]):
		inf["avisos"].append("La escena no se reescribiría (tiene cosas hechas a mano que no se saben conservar).")
	return inf


static func _error(inf: Dictionary, texto: String) -> Dictionary:
	inf["estado"] = "error"
	inf["error"] = texto
	return inf


## Vuelve a colocar (y con "buscar", busca semilla). {} si no cabe (con el error ya en `inf`); si cabe, la colocación con su "semilla".
static func _recolocar(entrada: Dictionary, par: Dictionary, opciones: Dictionary, inf: Dictionary) -> Dictionary:
	var cfg: Dictionary = entrada.get("colocar", {})
	var semillas: Array = [int(par["semilla"])]
	if bool(opciones.get("buscar", false)):
		semillas = range(int(cfg.get("semilla_ini", 1)), int(cfg.get("semilla_ini", 1)) + int(cfg.get("semillas_max", 60)))
	var motivos: PackedStringArray = PackedStringArray()
	for s in semillas:
		var p2: Dictionary = par.duplicate(true)
		p2["semilla"] = int(s)
		var c: Dictionary = colocar(entrada, p2, motivos)
		if not c.is_empty():
			c.erase("mapa")
			c["semilla"] = int(s)
			inf["recolocado"] = true
			inf["resumen"].append("se recoloca con la receta `colocar` (semilla %d)" % int(s))
			return c
	_error(inf, "Los puzles de la receta no caben: " + " · ".join(motivos.slice(maxi(0, motivos.size() - 3))))
	return {}


## El lote con el .txt encima (ver «LOS RETOQUES MANDAN» arriba). Devuelve el mapa ({} si error, ya apuntado en `inf`).
static func _fusionar(entrada: Dictionary, par_lote: Dictionary, col_lote: Dictionary, txt: String, recolocar: bool, opciones: Dictionary, inf: Dictionary) -> Dictionary:
	var par_txt: Dictionary = Exportador._tipar(Exportador.parametros_de(txt))
	if par_txt.is_empty():
		_error(inf, "El .txt tiene la marca pero no la línea `; generador`: no se sabe regenerar.")
		return {}
	# 1 · Parámetros: los del .txt con los del lote encima.
	var forma: PackedStringArray = PackedStringArray()
	for k in par_lote:
		if String(k) == "nombre":
			continue
		if not par_txt.has(k) or not _igual(par_txt[k], par_lote[k]):
			(inf["parametros_cambiados"] as Array).append({"clave": String(k), "txt": par_txt.get(k, null), "lote": par_lote[k]})
			if CLAVES_FORMA.has(String(k)):
				forma.append(String(k))
	var par: Dictionary = par_txt.duplicate(true)
	par.merge(par_lote, true)
	for pc in inf["parametros_cambiados"]:
		inf["resumen"].append("parámetro «%s»: en el .txt %s, en el lote %s (gana el lote)" % [String(pc["clave"]), var_to_str(pc["txt"]), var_to_str(pc["lote"])])
	# 2 · ¿La colocación del lote vale? Si cambia la forma y hay receta, se vuelve a colocar.
	var col: Dictionary = col_lote
	if (recolocar or not forma.is_empty()) and entrada.has("colocar"):
		var c: Dictionary = _recolocar(entrada, par, opciones, inf)
		if c.is_empty():
			return {}
		par["semilla"] = int(c.get("semilla", par["semilla"]))
		col = c
		recolocar = true
	elif not forma.is_empty() and not (col["puzles_mano"] as Dictionary).is_empty():
		inf["avisos"].append("Cambia la forma (%s) y el nivel no tiene receta `colocar`: los puzles guardados en el lote pueden no caer donde se pensó." % ", ".join(forma))
	# 3 · Capas que pone el lote: ¿las retocó la herramienta? Se compara el .txt con lo que el lote da con los parámetros del .txt.
	var m_ref: Dictionary = _generar(par_txt, col_lote)
	var capas_ref: Dictionary = _capas(Exportador.texto_mapa(m_ref))
	var capas_txt: Dictionary = _capas(txt)
	var usar: Dictionary = {"puzles_mano": col["puzles_mano"], "anadidos": col["anadidos"], "apariciones": col["apariciones"]}
	var del_txt: Dictionary = {"puzles": Exportador.puzles_de(txt), "anadidos": Exportador.anadidos_de(txt), "apariciones": Exportador.apariciones_de(txt)}
	var clave_col: Dictionary = {"puzles": "puzles_mano", "anadidos": "anadidos", "apariciones": "apariciones"}
	var pz_retocados: bool = false
	for capa in CAPAS_LOTE:
		if String(capas_txt[capa]) == String(capas_ref[capa]):
			continue
		if recolocar:
			(inf["huerfanos"] as Array).append({"tipo": "capa", "clave": capa, "valor": String(capas_txt[capa]), "motivo": "retocada en el .txt, pero se ha vuelto a colocar con la receta del lote"})
		else:
			usar[clave_col[capa]] = del_txt[capa]
			inf["retoques"].append(capa)
			pz_retocados = pz_retocados or capa == "puzles"
	# 4 · Capas que solo pone la herramienta.
	var ret: Dictionary = Exportador.retoques_de(txt)
	var enl: Dictionary = Exportador.enlaces_de(txt)
	var mov: Dictionary = Exportador.movidos_de(txt)
	var plano: Dictionary = Exportador.plano_de(txt)
	for k in Generador.CLAVES_POR_SALA:
		if par_txt.has(k) and not par_lote.has(k):
			inf["retoques"].append(k)
	if forma.is_empty():
		for pareja in [["casillas", ret], ["enlaces", enl], ["movidos", mov], ["plano", plano]]:
			if not (pareja[1] as Dictionary).is_empty():
				inf["retoques"].append(String(pareja[0]))
	else:
		var por_que: String = "la forma del mapa cambia (%s)" % ", ".join(forma)
		for pareja in [["casillas", ret], ["enlaces", enl], ["movidos", mov]]:
			if not (pareja[1] as Dictionary).is_empty():
				(inf["huerfanos"] as Array).append({"tipo": String(pareja[0]), "clave": "", "valor": _texto_capa(pareja[1]), "motivo": por_que})
		if not plano.is_empty():
			inf["avisos"].append("El plano congelado del .txt no vale: %s." % por_que)
		ret = {}
		enl = {}
		mov = {}
		plano = {}
		# Lo que va por sala se lleva a la sala del mismo sitio (11/12: con `Generador.llevar_por_sala`, como la herramienta).
		var par_s: Dictionary = {}
		for k in Generador.CLAVES_POR_SALA:
			if par_txt.has(k) and not par_lote.has(k):
				par_s[k] = par_txt[k]
		var ap_retocadas: bool = (inf["retoques"] as Array).has("apariciones")
		if pz_retocados or ap_retocadas or not par_s.is_empty():
			var viejo: Dictionary = Exportador.generar_desde_texto(txt)
			var nuevo0: Dictionary = _generar(par, {})
			var pares: Dictionary = Generador.reanclar(viejo.get("salas", []), nuevo0["salas"])["pares"]
			var r: Dictionary = Generador.llevar_por_sala(par_s, usar["puzles_mano"] if pz_retocados else {}, usar["apariciones"] if ap_retocadas else [], pares)
			for k in par_s:
				if (r["par"] as Dictionary).has(k):
					par[k] = r["par"][k]
				else:
					par.erase(k)
			if pz_retocados:
				usar["puzles_mano"] = r["puzles"]
			if ap_retocadas:
				usar["apariciones"] = r["apariciones"]
			for h in r["sin"]:
				(inf["huerfanos"] as Array).append({"tipo": String(h["tipo"]), "clave": str(h.get("sala", "")), "valor": var_to_str(h["valor"]), "motivo": String(h["motivo"])})
	inf["colocacion"] = {"puzles_mano": col["puzles_mano"], "anadidos": col["anadidos"], "apariciones": col["apariciones"], "semilla": int(par["semilla"])}
	var m: Dictionary = _generar(par, usar, ret, enl, mov, plano)
	for h in m.get("huerfanos", []):
		var h2: Dictionary = (h as Dictionary).duplicate()
		h2["motivo"] = String(h2.get("motivo", "")) + " (lo dice el generador)"
		(inf["huerfanos"] as Array).append(h2)
	return m


static func _texto_capa(d: Dictionary) -> String:
	var t: PackedStringArray = PackedStringArray()
	for k in d:
		var a: String = "%d,%d" % [k.x, k.y] if k is Vector2i else String(k)
		var b: String = "%d,%d" % [d[k].x, d[k].y] if d[k] is Vector2i else String(d[k])
		t.append(a + ">" + b)
	return " ".join(t)


# =====================================================================================================================
#  Resumen de qué cambia
# =====================================================================================================================

## El plano de letras de un texto de mapa (las filas antes de la primera línea `;`).
static func _filas(texto: String) -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	for linea in texto.split("\n"):
		var l: String = String(linea).replace("\r", "")
		if l.begins_with(";"):
			break
		res.append(l)
	return res


static func _ids_piezas(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for linea in texto.split("\n"):
		var t: PackedStringArray = String(linea).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == ";" and t[1] == "pieza":
			res[t[2]] = true
	return res


## Unas líneas cortas de qué cambia entre el .txt de disco y el nuevo: casillas distintas, piezas que aparecen o desaparecen, puzles que cambian de sala, otras líneas.
static func resumen_cambios(viejo: String, nuevo: String, m_nuevo: Dictionary) -> Array:
	var r: Array = []
	var fa: PackedStringArray = _filas(viejo)
	var fb: PackedStringArray = _filas(nuevo)
	if fa.size() != fb.size() or (fa.size() > 0 and fa[0].length() != fb[0].length()):
		r.append("el plano cambia de tamaño: %d × %d → %d × %d" % [fa[0].length() if fa.size() > 0 else 0, fa.size(), fb[0].length() if fb.size() > 0 else 0, fb.size()])
	else:
		var n: int = 0
		for y in range(fa.size()):
			for x in range(mini(fa[y].length(), fb[y].length())):
				if fa[y][x] != fb[y][x]:
					n += 1
		if n > 0:
			r.append("%d casillas distintas en el plano" % n)
	var pa: Dictionary = _ids_piezas(viejo)
	var pb: Dictionary = _ids_piezas(nuevo)
	var salen: Array = pa.keys().filter(func(k: Variant) -> bool: return not pb.has(k))
	var entran: Array = pb.keys().filter(func(k: Variant) -> bool: return not pa.has(k))
	if not entran.is_empty():
		r.append("aparecen %d piezas: %s%s" % [entran.size(), ", ".join(PackedStringArray(entran.slice(0, 6))), "…" if entran.size() > 6 else ""])
	if not salen.is_empty():
		r.append("desaparecen %d piezas: %s%s" % [salen.size(), ", ".join(PackedStringArray(salen.slice(0, 6))), "…" if salen.size() > 6 else ""])
	# Puzles: el reparto del mapa de disco (leído con el código de hoy) contra el nuevo, por id de puzle.
	var m_viejo: Dictionary = Exportador.generar_desde_texto(viejo)
	if not m_viejo.is_empty():
		var sv: Dictionary = {}
		for sid in m_viejo["puzles"]:
			sv[String(m_viejo["puzles"][sid])] = int(sid)
		var sn: Dictionary = {}
		for sid in m_nuevo["puzles"]:
			sn[String(m_nuevo["puzles"][sid])] = int(sid)
		var cambios: PackedStringArray = PackedStringArray()
		for cid in sv:
			if not sn.has(cid):
				cambios.append("%s sale (estaba en la sala %d)" % [cid, int(sv[cid])])
			elif int(sn[cid]) != int(sv[cid]):
				cambios.append("%s: sala %d → %d" % [cid, int(sv[cid]), int(sn[cid])])
		for cid in sn:
			if not sv.has(cid):
				cambios.append("%s entra (sala %d)" % [cid, int(sn[cid])])
		if not cambios.is_empty():
			r.append("puzles: " + "; ".join(cambios))
	# Las demás líneas (parámetros, zonas, piezas que se mueven…).
	var la: PackedStringArray = Exportador._sin_fecha(viejo).split("\n")
	var lb: PackedStringArray = Exportador._sin_fecha(nuevo).split("\n")
	var otras: int = 0
	var ejemplo: String = ""
	var cuenta: Dictionary = {}
	for l in la:
		if not String(l).begins_with(";"):
			continue
		cuenta[l] = int(cuenta.get(l, 0)) + 1
	for l in lb:
		if not String(l).begins_with(";"):
			continue
		if int(cuenta.get(l, 0)) > 0:
			cuenta[l] = int(cuenta[l]) - 1
		else:
			otras += 1
			if ejemplo == "":
				ejemplo = String(l).substr(0, 110)
	var pva: Dictionary = Exportador.parametros_de(viejo)
	var pvb: Dictionary = Exportador.parametros_de(nuevo)
	var claves: PackedStringArray = PackedStringArray()
	for k in pvb:
		if not pva.has(k) or not _igual(pva[k], pvb[k]):
			claves.append(String(k))
	for k in pva:
		if not pvb.has(k):
			claves.append(String(k) + " (quitado)")
	if not claves.is_empty():
		r.append("línea `; generador`: %s" % ", ".join(claves))
	if otras > 0:
		r.append("%d líneas `;` nuevas o distintas (p. ej. «%s»)" % [otras, ejemplo])
	if r.is_empty():
		r.append("solo cambia el formato")
	return r


static func _resumen_escena(vieja: String, nueva: String) -> String:
	var a: PackedStringArray = vieja.replace("\r", "").split("\n", false)
	var b: PackedStringArray = nueva.replace("\r", "").split("\n", false)
	var solo_a: PackedStringArray = PackedStringArray()
	var solo_b: PackedStringArray = PackedStringArray()
	for l in a:
		if not b.has(l):
			solo_a.append(l)
	for l in b:
		if not a.has(l):
			solo_b.append(l)
	var t: PackedStringArray = PackedStringArray()
	if not solo_b.is_empty():
		t.append("entra «%s»" % "», «".join(solo_b.slice(0, 4)))
	if not solo_a.is_empty():
		t.append("sale «%s»" % "», «".join(solo_a.slice(0, 4)))
	return "; ".join(t) if not t.is_empty() else "solo cambian líneas en blanco"


# =====================================================================================================================
#  Exportar un lote · Regenerar todos
# =====================================================================================================================

## La carpeta de copias de hoy (con .gdignore: el editor no importa las escenas copiadas ni salen en el menú «Abrir»).
static func dir_copias() -> String:
	return Exportador.dir_copias_hoy()


## Escribe un nivel ya construido (solo si `estado` es nuevo, cambia o huerfanos). Las copias de lo anterior van a `dir_copias()`. {ok, error, escritos, avisos}.
static func escribir_nivel(inf: Dictionary) -> Dictionary:
	if not ["nuevo", "cambia", "huerfanos"].has(String(inf["estado"])):
		return {"ok": true, "error": "", "escritos": [], "avisos": []}
	return Exportador.exportar(inf["mapa"], false, {"nodos_escena": inf["nodos"], "dir_copias": dir_copias()})


## 17/12/2026 (Pablo, tras quedarse encerrado en el corro de la laxe del Bosque 01: «diseña una prueba al hornear el nivel de que el camino sea transitable de
## principio al final»). Lanza `herramientas/prueba_camino_transitable.gd` sobre el nivel recién escrito en otro Godot sin ventana (necesita la escena de verdad
## cargada) y espera. Devuelve {ok, fallos, texto (las líneas FALLO / AVISO / «se corta junto a»), ms}. Sin ejecutable o sin salida legible, ok con aviso.
static func comprobar_camino(nivel: String) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var salida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "30", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://herramientas/prueba_camino_transitable.gd", "--", nivel]
	var codigo: int = OS.execute(OS.get_executable_path(), args, salida, true)
	var texto: String = "\n".join(PackedStringArray(salida))
	var lineas: PackedStringArray = []
	var fallos: int = -1
	for l in texto.split("\n"):
		var s: String = String(l).strip_edges()
		if s.begins_with("FALLO ") or s.begins_with("AVISO ") or s.begins_with("se corta"):
			lineas.append(s)
		if s.begins_with("FALLOS:"):
			fallos = s.substr(7).strip_edges().to_int()
	var res: Dictionary = {"ok": fallos == 0, "fallos": fallos, "texto": " | ".join(lineas), "ms": Time.get_ticks_msec() - t0}
	if fallos < 0:
		res["ok"] = true
		res["texto"] = "AVISO: no se pudo comprobar el camino (código %d)" % codigo
	print("  camino transitable %s: %s (%d ms) %s" % [nivel, "OK" if bool(res["ok"]) else "FALLO", int(res["ms"]), String(res["texto"])])
	return res


## EXPORTA UN LOTE. `opciones`: "escribir" (bool, true de serie), "solo" (nombre de un nivel), "recolocar", "buscar" (ver `construir`),
## "sin_camino" (17/12: no lanzar la prueba del camino transitable tras escribir; de serie se lanza en cada nivel escrito).
## Con "escribir", si se ha recolocado, la colocación nueva se guarda en el lote. Devuelve {ok, lote, niveles: [informes], escritos: [rutas], errores: [textos]}.
static func exportar_lote(nombre: String, opciones: Dictionary = {}) -> Dictionary:
	var res: Dictionary = {"ok": true, "lote": nombre, "niveles": [], "escritos": [], "errores": []}
	var lote: Dictionary = leer_lote(nombre)
	if lote.is_empty():
		res["ok"] = false
		(res["errores"] as Array).append("No existe el lote %s." % ruta_lote(nombre))
		return res
	Catalogo.recargar()
	var escribir: bool = bool(opciones.get("escribir", true))
	var lote_cambiado: bool = false
	for e in lote.get("niveles", []):
		var entrada: Dictionary = e
		if String(opciones.get("solo", "")) != "" and String(entrada["nombre"]) != String(opciones["solo"]):
			continue
		var inf: Dictionary = construir(entrada, lote, opciones)
		(res["niveles"] as Array).append(inf)
		if String(inf["estado"]) == "error":
			res["ok"] = false
			(res["errores"] as Array).append("%s: %s" % [String(inf["nombre"]), String(inf["error"])])
			continue
		if not escribir:
			continue
		var w: Dictionary = escribir_nivel(inf)
		if not bool(w["ok"]):
			res["ok"] = false
			(res["errores"] as Array).append("%s: %s" % [String(inf["nombre"]), String(w["error"])])
			continue
		(res["escritos"] as Array).append_array(w["escritos"])
		inf["avisos"].append_array(w.get("avisos", []))
		# 17/12/2026 (Pablo): al hornear, que el camino se ande de principio a fin con las colisiones de verdad (prueba_camino_transitable).
		if not (w["escritos"] as Array).is_empty() and not bool(opciones.get("sin_camino", false)):
			var cam: Dictionary = comprobar_camino(String(inf["nombre"]))
			inf["camino"] = cam
			if not bool(cam["ok"]):
				res["ok"] = false
				(res["errores"] as Array).append("%s: el camino no se anda de principio a fin. %s" % [String(inf["nombre"]), String(cam["texto"])])
		if bool(inf["recolocado"]) and not (inf["colocacion"] as Dictionary).is_empty():
			var c: Dictionary = colocado_a_json(inf["colocacion"])
			for k in c:
				entrada[k] = c[k]
			(entrada["parametros"] as Dictionary)["semilla"] = int(inf["colocacion"].get("semilla", (entrada["parametros"] as Dictionary).get("semilla", 1)))
			lote_cambiado = true
	if lote_cambiado:
		var e2: String = escribir_lote(nombre, lote)
		if e2 != "":
			(res["errores"] as Array).append(e2)
	return res


## REGENERAR TODOS. Recorre todos los .txt con la marca del generador (sin las copias `_copia_`) y los niveles de los lotes que aún no tienen .txt; los de un
## lote se construyen con su lote (y su .txt encima), los demás desde su propio .txt («desde: mapa»: parámetros, retoques y plano). Con "lote" en `opciones`,
## solo los de ese lote. "escribir" (false de serie: solo comprueba) escribe los que cambian, con copia de lo anterior en output/copias_niveles/<fecha>/.
## Escribe el informe en output/regenerar_niveles_<fecha>.md (salvo "sin_informe"). Devuelve {niveles: [informes], cuenta: {estado: n}, informe, escritos, errores}.
static func regenerar_todos(opciones: Dictionary = {}) -> Dictionary:
	Catalogo.recargar()
	var escribir: bool = bool(opciones.get("escribir", false))
	var de_lote: Dictionary = {}           # nivel → [entrada, lote]
	for l in lotes():
		if String(opciones.get("lote", "")) != "" and l != String(opciones["lote"]):
			continue
		var lote: Dictionary = leer_lote(l)
		for e in lote.get("niveles", []):
			de_lote[String(e["nombre"])] = [e, lote]
	var nombres: Array = []
	if String(opciones.get("lote", "")) != "":
		nombres = de_lote.keys()
	else:
		for f in DirAccess.get_files_at(Exportador.DIR_MAPAS):
			var fs: String = String(f)
			if not fs.ends_with(".txt") or fs.contains("_copia_"):
				continue
			if FileAccess.get_file_as_string(Exportador.DIR_MAPAS + fs).contains(Exportador.MARCA):
				nombres.append(fs.get_basename())
		for n in de_lote:
			if not nombres.has(n):
				nombres.append(n)
	if not (opciones.get("solo", []) as Array).is_empty():     # 3/12: "solo" = [nombres]: solo esos niveles (`-- --solo=A,B` en regenerar_niveles.gd)
		nombres = nombres.filter(func(x): return (opciones["solo"] as Array).has(String(x)))
	nombres.sort()
	var res: Dictionary = {"niveles": [], "cuenta": {}, "informe": "", "escritos": [], "errores": [], "escribir": escribir}
	for n in nombres:
		var inf: Dictionary = {}
		if de_lote.has(n):
			inf = construir(de_lote[n][0], de_lote[n][1], opciones)
		else:
			inf = construir({"nombre": n, "desde": "mapa"}, {}, opciones)
		inf["mapa"] = inf["mapa"] if escribir else {}         # no hace falta guardar los mapas en modo comprobar
		(res["niveles"] as Array).append(inf)
		res["cuenta"][inf["estado"]] = int(res["cuenta"].get(inf["estado"], 0)) + 1
		if escribir and ["nuevo", "cambia", "huerfanos"].has(String(inf["estado"])):
			var w: Dictionary = escribir_nivel(inf)
			if bool(w["ok"]):
				(res["escritos"] as Array).append_array(w["escritos"])
				inf["avisos"].append_array(w.get("avisos", []))
			else:
				(res["errores"] as Array).append("%s: %s" % [n, String(w["error"])])
			inf["mapa"] = {}
	if not bool(opciones.get("sin_informe", false)):
		res["informe"] = escribir_informe(res)
	return res


## El informe en Markdown (output/regenerar_niveles_<fecha>.md). Devuelve la ruta.
static func escribir_informe(res: Dictionary) -> String:
	var t: PackedStringArray = PackedStringArray()
	var ahora: String = Time.get_datetime_string_from_system()
	t.append("# Regenerar niveles · %s" % ahora.replace("T", " "))
	t.append("")
	t.append("Modo: **%s**. Generado por `herramientas/regenerar_niveles.gd` (herramientas/generador_mapas/lotes.gd, `regenerar_todos`)." % ("escribir" if bool(res.get("escribir", false)) else "solo comprobar (no se ha escrito nada)"))
	t.append("")
	var cuenta: Dictionary = res["cuenta"]
	var partes: PackedStringArray = PackedStringArray()
	for k in ["igual", "cambia", "huerfanos", "nuevo", "a_mano", "error"]:
		if cuenta.has(k):
			partes.append("%s: %d" % [k, int(cuenta[k])])
	t.append("Resumen: " + " · ".join(partes))
	t.append("")
	t.append("| Nivel | Lote | Estado | Qué |")
	t.append("|---|---|---|---|")
	for inf in res["niveles"]:
		var que: Array = []
		if String(inf["error"]) != "":
			que.append(String(inf["error"]))
		que.append_array(inf["resumen"])
		if not (inf["retoques"] as Array).is_empty():
			que.append("retoques del .txt que se conservan: " + ", ".join(PackedStringArray(inf["retoques"])))
		for h in inf["huerfanos"]:
			que.append("HUÉRFANO %s %s: %s" % [String(h.get("tipo", "")), String(h.get("clave", "")), String(h.get("motivo", ""))])
		que.append_array(inf["avisos"])
		t.append("| %s | %s | %s | %s |" % [String(inf["nombre"]), String(inf["lote"]) if String(inf["lote"]) != "" else "—", String(inf["estado"]), "<br>".join(PackedStringArray(que)).replace("|", "/")])
	if not (res["escritos"] as Array).is_empty():
		t.append("")
		t.append("Escritos: " + ", ".join(PackedStringArray(res["escritos"])) + ". Copias de lo anterior en `%s`." % dir_copias())
	if not (res["errores"] as Array).is_empty():
		t.append("")
		t.append("Errores al escribir: " + "; ".join(PackedStringArray(res["errores"])))
	if not DirAccess.dir_exists_absolute(DIR_SALIDA):
		DirAccess.make_dir_recursive_absolute(DIR_SALIDA)
	var ruta: String = DIR_SALIDA + "regenerar_niveles_%s.md" % ahora.substr(0, 10)
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string("\n".join(t) + "\n")
	f.close()
	return ruta
