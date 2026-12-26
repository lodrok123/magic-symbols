extends "res://herramientas/escenario_base.gd"

## MATRIZ ELEMENTO × FORMA × PIEZA (21/12/2026, docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md). La matriz de reactivos (`escenario_matriz_reactivos.gd`) mide 147 piezas pero
## SOLO con flecha. Esta mide lo que falta: si la MISMA pieza contesta algo distinto según la FORMA con que le llega el MISMO elemento. No opina: anota lo que cambia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_matriz_formas.gd -- [elemento] [pieza]
## Salida: output/matriz_formas/<elemento>.json y una tabla en la consola. Cada prueba crea su pieza en la casilla de delante, lanza por el camino real, y compara las
## variables del script (y lo que suelta) a T_PRONTO y a T_TARDE. `distintas` = cuántas respuestas distintas da la pieza a ese elemento cambiando solo la forma.

const DIR_SALIDA: String = "res://output/matriz_formas"
const T_PRONTO: float = 0.7
const T_TARDE: float = 5.0
const TRAMO_FIN: float = 1.5            ## s: dos finales (explota, se consume) cuentan como distintos si caen en tramos distintos de este ancho
## Lo que varía por azar o por fotograma: se anota, pero no hace «distinta» una respuesta.
const RUIDO: Array = ["botin", "productos_dados", "envenenadas", "jugadora_alcanzada", "_sin_celda", "en_brazos", "impactos_por_parte"]
const DESDE: Vector2i = Vector2i(9, 6)
const OBJ: Vector2i = Vector2i(10, 6)
const FORMAS: Dictionary = {"toque": [], "flecha": ["flecha"], "haz": ["linea_x"], "haz_sostenido": ["linea_x"], "muro": ["linea_z"], "muro_avanza": ["linea_z", "flecha"], "suelo": ["suelo"], "raido": ["raido"]}
const PIEZAS: Array = ["brasero", "brasero_encendido", "seto", "seto_mojado", "tronco", "cuenco_lleno", "barril", "barril_pequeno", "barril_encendido", "jarron", "caja", "seta", "ramas", "cuerda", "colmena", "nido", "arbol"]
## Relojes y contadores internos que cambian solos y no son una respuesta que se vea.
const IGNORAR: Array = ["_vapor_faltan", "_plegado", "_papeles_vale", "_papeles_tipo", "ultima_parte", "impactos_descartados", "script", "_cogiendo", "causa", "zona", "tabla_usada", "botin_efectivo", "cantidad"]

var _fx: Vfx3D = null


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var elementos: Array = [args[0]] if args.size() > 0 else ["fuego", "agua", "tierra", "viento"]
	var solo: String = args[1] if args.size() > 1 else ""
	await _preparar_banco()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_SALIDA))
	for elemento in elementos:
		var filas: Array = []
		for pieza in PIEZAS:
			if solo != "" and pieza != solo:
				continue
			var respuestas: Dictionary = {}
			for forma in FORMAS:
				respuestas[forma] = await _medir(pieza, elemento, forma)
			var vistas: Dictionary = {}
			for forma in respuestas:
				var r: String = String((respuestas[forma] as Dictionary)["clave"])
				if r != "nada":
					vistas[r] = true
			filas.append({"pieza": pieza, "distintas": vistas.size(), "respuestas": respuestas})
			print("## %s · %s · %d respuestas distintas" % [elemento, pieza, vistas.size()])
			for forma in respuestas:
				print("     %-14s %s" % [forma, (respuestas[forma] as Dictionary)["resumen"]])
		var f: FileAccess = FileAccess.open("%s/%s%s.json" % [DIR_SALIDA, elemento, ("_" + solo) if solo != "" else ""], FileAccess.WRITE)
		f.store_string(JSON.stringify({"elemento": elemento, "filas": filas}, " "))
		f.close()


func _preparar_banco() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	_fx = maqueta.get("_fx") as Vfx3D
	lanzador.lanzamiento_inteligente = false
	lanzador.fichas_combate.clear()
	for g in get_nodes_in_group("combate3d"):
		g.set("quieto", true)
		(g as Node3D).position = Vector3(-500.0, 0.0, -500.0)


func _medir(pieza: String, elemento: String, forma: String) -> Dictionary:
	_limpiar_suelo()
	colocar_jugador(DESDE)
	jugador.set("vida", 9999.0)
	var n: Node3D = _crear(pieza)
	await avanzar(4)
	var antes: Dictionary = _foto(n)
	var n_botin: int = _botines()
	lanzador.tinta.actual = lanzador.tinta.maxima
	var salio: bool = _lanzar_sostenible(elemento) if forma == "haz_sostenido" else lanzar(elemento, FORMAS[forma], Vector3.RIGHT)
	if not salio and forma != "haz_sostenido":
		await avanzar(20)
		lanzador.tinta.actual = lanzador.tinta.maxima
		salio = lanzar(elemento, FORMAS[forma], Vector3.RIGHT)
	if salio and forma == "haz_sostenido":
		var k: int = 0
		while lanzador._haz_sost.is_empty() and k < 30:
			await process_frame
			k += 1
		if lanzador._haz_sost.is_empty():
			salio = false
		else:
			lanzador._empezar_haz_sostenido()
	var pronto: Dictionary = {}
	var tarde: Dictionary = {}
	var t0: float = reloj.t
	var fin_s: float = -1.0
	while reloj.t - t0 < T_PRONTO + T_TARDE:
		await process_frame
		if pronto.is_empty() and reloj.t - t0 >= T_PRONTO:
			pronto = _cambios(antes, _foto(n))
			pronto["_"] = ""
		if fin_s < 0.0 and _acabado(n):
			fin_s = reloj.t - t0
	pronto.erase("_")
	tarde = _cambios(antes, _foto(n))
	if _botines() > n_botin:
		tarde["botin"] = "+%d" % (_botines() - n_botin)
	var resumen: String = "no sale" if not salio else ("nada" if pronto.is_empty() and tarde.is_empty() else "%s | %s" % [_texto(pronto), _texto(tarde)])
	if is_instance_valid(n):
		if n.has_method("romper") and not bool(n.get("roto_ya")):
			Terreno3D.liberar_celda(OBJ)
		n.queue_free()
	Terreno3D.liberar_celda(OBJ)
	await avanzar_s(1.0)
	if fin_s >= 0.0:
		resumen += "  (fin %.1f s)" % fin_s
	return {"pronto": pronto, "tarde": tarde, "fin_s": snappedf(fin_s, 0.1), "resumen": resumen, "clave": _clave(pronto, tarde, fin_s) if salio else "nada"}


## Lanza el haz como el lanzamiento rápido (el único que se puede sostener) sin pasar por el teclado.
func _lanzar_sostenible(elemento: String) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		return false
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	return lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT)


## ¿La pieza ya se consumió, explotó o se rompió?
func _acabado(n: Variant) -> bool:
	if not is_instance_valid(n):
		return true
	return n.get("roto_ya") == true or n.get("rota_ya") == true or (n is Reactivo3D and (n as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO)


## La respuesta sin el ruido: en qué acaba, por qué estados pasó y (si se acabó) si fue pronto o tarde.
func _clave(pronto: Dictionary, tarde: Dictionary, fin_s: float) -> String:
	var p: Dictionary = tarde.duplicate() if fin_s < 0.0 else {}
	for k in RUIDO:
		p.erase(k)
	if fin_s < 0.0 and p.is_empty():
		return "nada" if pronto.is_empty() else "pasa: " + _texto(pronto)
	return ("fin tramo %d · %s" % [int(fin_s / TRAMO_FIN), str(bool(pronto.get("ardiendo", "false") == "true"))]) if fin_s >= 0.0 else _texto(p)


func _crear(pieza: String) -> Node3D:
	var n: Node3D = null
	match pieza:
		"brasero", "brasero_encendido", "seto", "seto_mojado", "tronco", "cuenco_lleno", "arbol":
			var r := Reactivo3D.new()
			var tipo: String = pieza.get_slice("_", 0)
			r.preparar(tipo, OBJ, "", _fx, null)
			r.start_lit = pieza == "brasero_encendido"
			if pieza == "seto_mojado":
				r.papeles = PackedStringArray(["+mojable"])
				r._mojado_s = 60.0
			n = r
		"barril", "barril_pequeno", "barril_encendido":
			var b := Barril3D.new()
			b.preparar(OBJ, pieza == "barril_pequeno")
			n = b
		"jarron", "caja":
			var j := Rompible3D.new()
			j.preparar(OBJ, pieza, "oro", 1, false, "", maqueta)
			n = j
		"seta", "ramas":
			var p := Recolectable3D.new()
			p.preparar(OBJ, "roja", 0.0, maqueta, pieza)
			n = p
		"cuerda":
			var c := Cuerda3D.new()
			c.preparar(OBJ)
			n = c
		"colmena", "nido":
			var s: Node3D = (load("res://objetos/%s_3d.gd" % pieza) as GDScript).new()
			s.call("preparar", OBJ)
			n = s
	n.name = "mf_%s" % pieza
	n.position = Terreno3D.centro_de(OBJ, Terreno3D.y_pies(OBJ))
	maqueta.add_child(n)
	if pieza == "cuenco_lleno":
		(n as Reactivo3D).brotar(true)
	elif pieza == "barril_encendido":
		(n as Barril3D).t_mecha = 6.0
		(n as Barril3D).encender()
	return n


## La llama de un toque o de un muro sigue viva unos segundos en la casilla: sin esto prendería la pieza del caso siguiente.
func _apagar_zonas() -> void:
	for z in lanzador._zonas_v2.duplicate() + lanzador.zonas_cruce.duplicate():
		if is_instance_valid(z):
			(z as Node).free()


func _limpiar_suelo() -> void:
	_apagar_zonas()
	for x in range(6, 19):
		for y in range(3, 10):
			for e in ["mojada", "helada", "quemada", "electrificada"]:
				Terreno3D.estados.poner(Vector2i(x, y), e, false)


func _botines() -> int:
	return root.find_children("*", "BotinObjeto3D", true, false).size()


func _foto(n: Variant) -> Dictionary:
	if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
		return {"existe": false}
	var f: Dictionary = {"existe": true}
	var sc: Script = (n as Node).get_script() as Script
	while sc != null:
		for p in sc.get_script_property_list():
			var pn: String = String(p["name"])
			if int(p["type"]) in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_VECTOR2I] and not IGNORAR.has(pn):
				f[pn] = str((n as Node).get(pn))
		sc = sc.get_base_script()
	return f


func _cambios(a: Dictionary, b: Dictionary) -> Dictionary:
	if not bool(b["existe"]):
		return {"existe": "no"}
	var c: Dictionary = {}
	for k in b:
		if str(a.get(k)) != str(b[k]):
			c[k] = str(b[k])
	return c


func _texto(c: Dictionary) -> String:
	if c.is_empty():
		return "-"
	var l: PackedStringArray = PackedStringArray()
	for k in c:
		l.append("%s=%s" % [k, c[k]])
	l.sort()
	return ", ".join(l)
