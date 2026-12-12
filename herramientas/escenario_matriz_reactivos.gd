extends "res://herramientas/escenario_base.gd"

## MATRIZ DE REACTIVOS (12/12/2026, docs/PLAN_REACTIVOS_2026-12-12.md, fase 2). Carga escenas/PruebaMuestrarioReactivos.tscn (un sello de 7 x 7 por pieza
## reactiva; lo genera herramientas/matriz_reactivos/generar_muestrario.py) y a CADA pieza le hace llegar UN estímulo como lo haría la jugadora:
##   fuego | agua | tierra   una flecha de ese elemento, lanzada desde la casilla `desde` del sello hacia `obj`
##   E                        la jugadora al lado y la tecla de interactuar
##   pulso | pulso_<elem>     un pulso de la jugadora (glifo ᚱ) que nace en la casilla vecina; «pulso» a secas no lleva elemento
## y ANOTA lo que cambia, sin opinar: no es un contrato, es una medida. Por pieza y estímulo:
##   dice        lo que contesta `spell_reacts` (la misma consulta de la previsión del juego): si | no | sin_contrato (no tiene `on_spell_hit`)
##   senales     señales del script de la pieza que saltaron
##   cond        condiciones de `Puzle3D.CONDICIONES` de su tipo que cambiaron («abierta: false → true»)
##   vars        otras variables del script (bool, entero, texto, casilla) que cambiaron
##   mundo       letra de la casilla, estados del suelo, botín en el suelo, bolsa y oro, nodo liberado u oculto, objeto en brazos
## Se mira dos veces: a los T_PRONTO s del estímulo y al final, T_TARDE s después del último (lo que arde despacio o rebrota).
## Un estímulo por ejecución (cada uno con el nivel recién cargado, para que no se pisen):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_matriz_reactivos.gd -- fuego [nombre_de_sello]
## Los cinco seguidos y el volcado a la hoja: python herramientas/matriz_reactivos/volcar_matriz.py
## Salida: output/matriz_reactivos/<estimulo>.json. FALLA solo si: el mapa da avisos, falta el nodo de una pieza o hay un tipo de pieza de
## `Puzle3D.CLAVES` que no está ni en un sello ni en la lista de excluidos (así una pieza nueva obliga a medirla).

const ESCENA: String = "res://escenas/PruebaMuestrarioReactivos.tscn"
const INDICE: String = "res://herramientas/matriz_reactivos/muestrario.json"
const DIR_SALIDA: String = "res://output/matriz_reactivos"
const T_PRONTO: float = 1.5
const T_TARDE: float = 8.0
const RADIO_BOTIN: float = 4.0
const RUNAS: Dictionary = {"fuego": "res://nucleo/fire_rune.tres", "agua": "res://nucleo/water_rune.tres", "tierra": "res://nucleo/earth_rune.tres"}
const ESTADOS_SUELO: Array = ["mojada", "helada", "quemada", "electrificada", "segada"]

var _z: Puzle3D = null
var _por_celda: Dictionary = {}          ## Vector2i -> [nodos con `celda`]
var _senales: Dictionary = {}            ## nombre de sello -> [señales que han saltado]
var _cargador: Node = null


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var estimulo: String = args[0] if args.size() > 0 else "fuego"
	var solo: String = args[1] if args.size() > 1 else ""
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	var sellos: Array = indice["sellos"]
	_cobertura(sellos, indice["excluidos"])
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while _z != null and not _z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("0 el puzle del muestrario está montado", _z != null and _z.listo)
	if _z == null:
		return
	for a in _z.avisos:
		print("AVISO DEL MAPA ", a)
	_ok("0 el mapa no da avisos al montarse", _z.avisos.is_empty(), "%d avisos" % _z.avisos.size())
	await avanzar_s(2.0)
	_indexar(maqueta)
	for c in root.find_children("*", "", true, false):
		if c.has_method("ocupa_manos") and c.has_method("soltar"):
			_cargador = c
			break
	var filas: Array = []
	for s in sellos:
		if solo != "" and String(s["nombre"]) != solo:
			continue
		var fila: Dictionary = await _medir(s, estimulo)
		filas.append(fila)
	print("## fin")
	await avanzar_s(T_TARDE)
	for fila in filas:
		_cerrar(fila)
	_golpes(filas)
	var sin_nodo: Array = []
	for fila in filas:
		if bool(fila["falta_nodo"]):
			sin_nodo.append(fila["nombre"])
		fila.erase("_antes")
		fila.erase("_nodo")
		fila.erase("_tenia_nodo")
	_ok("1 todas las piezas con línea `; pieza` tienen nodo", sin_nodo.is_empty(), str(sin_nodo))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_SALIDA))
	var ruta: String = "%s/%s%s.json" % [DIR_SALIDA, estimulo, ("_" + solo) if solo != "" else ""]
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify({"estimulo": estimulo, "t_pronto": T_PRONTO, "t_tarde": T_TARDE, "filas": filas}, " "))
	f.close()
	var reaccionan: int = 0
	for fila in filas:
		reaccionan += int(String(fila["resultado"]) != "nada")
	print("MATRIZ %s: %d sellos, %d reaccionan -> %s" % [estimulo, filas.size(), reaccionan, ruta])


## Todo tipo de pieza del lector de mapas tiene que estar en un sello o en la lista de excluidos.
func _cobertura(sellos: Array, excluidos: Dictionary) -> void:
	var medidos: Dictionary = {}
	for s in sellos:
		medidos[String(s["tipo"])] = true
	var faltan: Array = []
	for t in Puzle3D.CLAVES:
		if not medidos.has(t) and not excluidos.has(t):
			faltan.append(t)
	_ok("0 cada tipo de pieza de Puzle3D.CLAVES está en un sello o excluido con motivo", faltan.is_empty(), "sin medir: %s" % str(faltan))


func _indexar(n: Node) -> void:
	for h in n.get_children():
		if h is Node3D and h.get_script() != null and "celda" in h and h.get("celda") is Vector2i:
			var c: Vector2i = h.get("celda")
			if not _por_celda.has(c):
				_por_celda[c] = []
			(_por_celda[c] as Array).append(h)
		_indexar(h)


func _nodo_de(s: Dictionary) -> Node:
	var obj := Vector2i(int(s["obj"][0]), int(s["obj"][1]))
	if not bool(s["sin_pieza"]):
		var nd: Node = _z.nodo(String(s["nombre"]))
		if nd != null:
			return nd
	var mejor: Node = null
	for nd in _por_celda.get(obj, []):
		if not is_instance_valid(nd):
			continue
		if mejor == null or (nd.has_method("on_spell_hit") and not mejor.has_method("on_spell_hit")):
			mejor = nd
	return mejor


# ---------------------------------------------------------------------------------------------------------------------
#  Medir un sello
# ---------------------------------------------------------------------------------------------------------------------

func _medir(s: Dictionary, estimulo: String) -> Dictionary:
	var nombre: String = String(s["nombre"])
	var obj := Vector2i(int(s["obj"][0]), int(s["obj"][1]))
	var desde := Vector2i(int(s["desde"][0]), int(s["desde"][1]))
	var nodo: Node = _nodo_de(s)
	var fila: Dictionary = {"nombre": nombre, "tipo": s["tipo"], "params": s["params"], "obj": [obj.x, obj.y], "clase": _clase(nodo),
		"falta_nodo": nodo == null and not bool(s["sin_pieza"]), "dice": "", "salio": true, "pronto": {}, "tarde": {}, "resultado": "nada",
		"golpes": [], "_nodo": nodo, "_tenia_nodo": nodo != null, "_antes": {}}
	_senales[nombre] = []
	_conectar(nodo, nombre)
	print("## %s" % nombre)
	jugador.set("vida", 9999.0)
	fila["_antes"] = _foto(fila, obj)
	if RUNAS.has(estimulo):
		fila["dice"] = _dice(nodo, estimulo, Terreno3D.centro_de(obj, 0.0) - Terreno3D.centro_de(desde, 0.0))
	fila["salio"] = await _estimular(estimulo, obj, desde)
	await avanzar_s(T_PRONTO)
	fila["pronto"] = _cambios(fila["_antes"], _foto(fila, obj), nombre)
	if _cargador != null and bool(_cargador.call("ocupa_manos")):
		(fila["pronto"] as Dictionary)["en_brazos"] = true
		_cargador.call("soltar")
		await avanzar_s(0.5)
	return fila


## Aplica un estímulo a la casilla `obj` con la jugadora en `desde`. false solo si era una flecha y no llegó a salir. Lo usa también la captura de la tanda.
func _estimular(estimulo: String, obj: Vector2i, desde: Vector2i) -> bool:
	if RUNAS.has(estimulo):
		return await _lanzar_seguro(estimulo, obj, desde)
	if estimulo == "reposo":
		colocar_jugador(desde)          # el control: la jugadora llega y no hace nada (lo que cambie aquí lo cambia el tiempo o su presencia, no un estímulo)
	elif estimulo == "E":
		var hacia: Vector3 = (Terreno3D.centro_de(desde, 0.0) - Terreno3D.centro_de(obj, 0.0)).normalized()
		var p: Vector3 = Terreno3D.centro_de(obj, Terreno3D.y_pies(desde)) + hacia * (Terreno3D.casilla * 0.62)
		var pj: Node3D = jugador.get("pj") as Node3D
		if pj != null:
			pj.position = p
		jugador.position = p
		await avanzar_s(0.4)
		_tecla(KEY_E, true)
		await avanzar(2)
		_tecla(KEY_E, false)
	elif estimulo.begins_with("pulso"):
		var paso := Vector2i(signi(desde.x - obj.x), signi(desde.y - obj.y))
		var origen: Vector2i = obj + paso
		colocar_jugador(desde)
		var solo_origen: Callable = func(c: Vector2i) -> bool: return c == origen
		Pulso3D.emitir(maqueta, [origen], estimulo.trim_prefix("pulso").trim_prefix("_"), 2, null, solo_origen, true)
	return true


## Lanza la flecha con la jugadora ya asentada en `desde` (recién teletransportada no está «en el suelo» y el hechizo no sale), con la tinta llena y reintentando.
func _lanzar_seguro(elemento: String, obj: Vector2i, desde: Vector2i) -> bool:
	colocar_jugador(desde)
	var dir: Vector3 = Terreno3D.centro_de(obj, 0.0) - Terreno3D.centro_de(desde, 0.0)
	for intento in 6:
		var n: int = 0
		while not jugador.puede_lanzar() and n < 90:
			await process_frame
			n += 1
		if lanzador.tinta != null:
			lanzador.tinta.actual = lanzador.tinta.maxima
		if lanzar(elemento, ["flecha"], dir):
			return true
		await avanzar_s(0.4)
	return false


func _cerrar(fila: Dictionary) -> void:
	var obj := Vector2i(int(fila["obj"][0]), int(fila["obj"][1]))
	var tarde: Dictionary = _cambios(fila["_antes"], _foto(fila, obj), String(fila["nombre"]))
	fila["tarde"] = tarde
	var pronto: Dictionary = fila["pronto"]
	fila["resultado"] = "nada" if pronto.is_empty() and tarde.is_empty() else "reacciona"


func _clase(n: Node) -> String:
	if n == null:
		return ""
	var sc: Script = n.get_script() as Script
	if sc == null:
		return n.get_class()
	var g: StringName = sc.get_global_name()
	return String(g) if g != &"" else sc.resource_path.get_file()


## Lo que contesta `spell_reacts`, preguntado como lo pregunta el lanzador (y la previsión).
func _dice(nodo: Node, elemento: String, dir: Vector3) -> String:
	if nodo == null or not is_instance_valid(nodo):
		return "sin_nodo"
	var runa: RuneData = load(RUNAS[elemento]) as RuneData
	var hechizo: Hechizo = Hechizo.construir(runa, {})
	var receptores: Array = []
	if nodo.has_method("on_spell_hit"):
		receptores.append(nodo)
	for h in nodo.find_children("*", "", true, false):
		if h.has_method("on_spell_hit"):
			receptores.append(h)
	if receptores.is_empty():
		return "sin_contrato"
	for r in receptores:
		if Lanzador3D.reacciona_a(r, runa, dir.normalized(), hechizo):
			return "si"
	return "no"


func _conectar(nodo: Node, nombre: String) -> void:
	if nodo == null or not is_instance_valid(nodo):
		return
	var sc: Script = nodo.get_script() as Script
	var vistas: Dictionary = {}
	while sc != null:
		for sg in sc.get_script_signal_list():
			var sn: String = String(sg["name"])
			if vistas.has(sn):
				continue
			vistas[sn] = true
			var c: Callable = Callable(self, "_al_senal").bind(nombre, sn)
			var n_args: int = (sg["args"] as Array).size()
			nodo.connect(sn, c.unbind(n_args) if n_args > 0 else c)
		sc = sc.get_base_script()


func _al_senal(nombre: String, senal: String) -> void:
	var l: Array = _senales[nombre]
	if not l.has(senal):
		l.append(senal)


## El estado observable de un sello: la pieza (condiciones de su tipo y variables sencillas del script) y su casilla.
func _foto(fila: Dictionary, obj: Vector2i) -> Dictionary:
	var f: Dictionary = {"cond": {}, "vars": {}, "mundo": {}}
	var ref: Variant = fila["_nodo"]          # sin tipo: una pieza consumida (el seto quemado) ya está liberada y no se puede asignar a un `Node`
	var mundo: Dictionary = f["mundo"]
	if bool(fila["_tenia_nodo"]):
		var vivo: bool = is_instance_valid(ref) and (ref as Node).is_inside_tree()
		mundo["pieza_en_el_mundo"] = vivo
		if vivo:
			var nodo: Node = ref as Node
			if nodo is Node3D:
				mundo["pieza_visible"] = (nodo as Node3D).is_visible_in_tree()
			var conds: Dictionary = Puzle3D.CONDICIONES.get(String(fila["tipo"]), {})
			for nombre_c in conds:
				var prop: String = String((conds[nombre_c] as Array)[0])
				var v: Variant = nodo.get(prop)
				if v != null:
					(f["cond"] as Dictionary)[prop] = v
			var sc: Script = nodo.get_script() as Script
			while sc != null:
				for p in sc.get_script_property_list():
					var pn: String = String(p["name"])
					if int(p["type"]) in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2I] and not (f["cond"] as Dictionary).has(pn):
						(f["vars"] as Dictionary)[pn] = nodo.get(pn)
				sc = sc.get_base_script()
	mundo["letra"] = Terreno3D.letra_de(obj)
	mundo["agua"] = Terreno3D.es_agua(obj)
	if Terreno3D.estados != null:
		for e in ESTADOS_SUELO:
			mundo["suelo_" + String(e)] = bool(Terreno3D.estados.tiene(obj, String(e)))
	var centro: Vector3 = Terreno3D.centro_de(obj, 0.0)
	var botines: int = 0
	for b in root.find_children("*", "BotinObjeto3D", true, false):
		var d: Vector3 = (b as Node3D).global_position - centro
		d.y = 0.0
		if d.length() <= RADIO_BOTIN:
			botines += 1
	mundo["botin_en_el_suelo"] = botines
	mundo["oro"] = Estado.i().oro
	mundo["bolsa"] = JSON.stringify(Estado.i().items)
	return f


func _cambios(antes: Dictionary, ahora: Dictionary, nombre: String) -> Dictionary:
	var c: Dictionary = {}
	for grupo in ["cond", "vars", "mundo"]:
		var a: Dictionary = antes[grupo]
		var b: Dictionary = ahora[grupo]
		var dif: Dictionary = {}
		for k in a:
			if b.has(k) and str(a[k]) != str(b[k]):
				dif[k] = "%s → %s" % [str(a[k]), str(b[k])]
		for k in b:
			if not a.has(k):
				dif[k] = "→ %s" % str(b[k])
		for k in a:
			if not b.has(k) and grupo != "vars" and grupo != "cond":
				dif[k] = "%s → (nada)" % str(a[k])
		if not dif.is_empty():
			c[grupo] = dif
	var sen: Array = (_senales.get(nombre, []) as Array).duplicate()
	if not sen.is_empty():
		c["senales"] = sen
	return c


## Los golpes que el lanzador apuntó en el diario (`golpe_objeto`): a qué objeto llegó cada flecha y si reaccionó. Se reparten por la casilla del impacto.
func _golpes(filas: Array) -> void:
	for ev in eventos("golpe_objeto"):
		var p: Array = ev.get("punto", [])
		if p.size() < 3:
			continue
		var c: Vector2i = Terreno3D.celda_de(Vector3(float(p[0]), float(p[1]), float(p[2])))
		for fila in filas:
			if absi(c.x - int(fila["obj"][0])) <= 3 and absi(c.y - int(fila["obj"][1])) <= 3:
				(fila["golpes"] as Array).append({"objeto": ev.get("objeto", ""), "reacciona": ev.get("reacciona", false)})
				break
