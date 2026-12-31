extends "res://herramientas/prueba_ejecucion_combinaciones.gd"
## MEDICIÓN DE LAS COMBINACIONES DE HECHIZOS (MS-1024; la auditoría del 26 y 27/12/2026, pasada al repo el 31/12/2026). No afirma nada sobre las reglas: lanza cada receta en un mundo falso
## llano y escribe un JSON con lo que pasa y con lo que el libro anuncia (`casillas_hechizo.gd` y `Lanzador3D.notas_de`). Lo resume `analizar_combinaciones.py`.
##
## Qué mide: fuego, agua y tierra; todas las recetas de 0 a `glifos` glifos (más unas cuantas en un orden concreto) en ocho escenas: frente, lateral, pared, vacío, cerca, agua, hueco y cornisa.
## Qué NO mide: enemigos que se mueven (los de aquí están quietos: los empujes y persecuciones no se ven), recetas de 4 a 6 glifos, el haz sostenido y los reactivos reales. Tampoco respeta
## lo que el libro no deja juntar (Haz y Muro en la misma página): se miden igual.
## Glifos: los de la demo, filtrados con lo que el juego dice hoy que existe, se puede dibujar y se entrega (la barrera y la altura están fuera). El haz sale como el de la jugadora (`Hechizo.HAZ_CORTO`).
##
## Cuánto tarda: la primera versión (26/12, 936 recetas en 5 escenas) tardó 462 s. Con las 8 escenas, ESTIMADO unos 12 a 15 minutos (no medido). Una muestra de pocas recetas, menos de un minuto.
##
## Una orden (mide y resume):      tools\medir_combinaciones.cmd [opciones]
## Solo la medición, sin ventana:  godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_combinaciones.gd -- [opciones]
## Desde una sesión:               tools\gd_claude.ps1 medir_combinaciones -Segundos 1800 -Extra "muestra=6"
## Opciones (todas clave=valor):
##   elemento=<fuego|agua|tierra>   solo ese elemento (sin ella, los tres)
##   glifos=<máximo>                glifos por receta como mucho (3)
##   muestra=<n>                    solo las n primeras recetas
##   lista=<a,b,c>                  otros glifos en vez de los de la demo
##   escenas=<a,b,c>                solo esas escenas (el resumen compara las que haya)
##   extras=no                      sin las recetas en orden concreto
##   salida=<ruta>                  archivo .json o carpeta. Sin ella: user://medir_combinaciones/medicion.json (fuera del repo)

const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")
const GLIFOS_DEMO: Array = ["flecha", "linea_x", "linea_z", "rebote", "buscar", "raido", "suelo", "retardo", "permanencia", "posicion"]
const RUNAS_AUD: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth"}
const P: Vector2i = Vector2i(6, 10)
const FPS: float = 30.0
const T_MAX: float = 9.0
const MAX_GLIFOS_DEFECTO: int = 3
const SIN_AVANCE_MAX_S: float = 120.0          ## s reales sin acabar una escena: la medición se ha quedado colgada
const CARPETA_SALIDA: String = "user://medir_combinaciones"
const NOMBRE_SALIDA: String = "medicion.json"
const CLAVES: Array = ["elemento", "glifos", "muestra", "lista", "escenas", "extras", "salida", "modo"]
const ESCENAS_TODAS: Array = ["frente", "lateral", "pared", "vacio", "cerca", "agua", "hueco", "cornisa"]
const APUNTA: Dictionary = {"frente": Vector2i(9, 10), "lateral": Vector2i(9, 10), "pared": Vector2i(8, 10), "vacio": Vector2i(9, 10), "cerca": Vector2i(7, 10),
	"agua": Vector2i(9, 10), "hueco": Vector2i(9, 10), "cornisa": Vector2i(9, 10)}
const ENEMIGOS: Dictionary = {"frente": [Vector2i(9, 10), Vector2i(11, 10)], "lateral": [Vector2i(10, 8)], "pared": [Vector2i(3, 10)], "vacio": [], "cerca": [Vector2i(6, 10), Vector2i(7, 10)],
	"agua": [Vector2i(11, 10)], "hueco": [Vector2i(11, 10)], "cornisa": [Vector2i(9, 10)]}
const VIDA_ENEMIGO: float = 100000.0
const EXTRA_ORDENADAS: Array = [["flecha", "retardo", "linea_x"], ["flecha", "retardo", "linea_z"], ["flecha", "retardo", "flecha"],
	["flecha", "linea_z", "rebote"], ["flecha", "linea_z", "buscar"], ["flecha", "linea_z", "raido"], ["flecha", "suelo", "linea_x"],
	["flecha", "rebote", "buscar"], ["flecha", "rebote", "raido"], ["flecha", "buscar", "raido"], ["flecha", "retardo", "raido"], ["flecha", "posicion", "rebote"], ["flecha", "posicion", "buscar"],
	["linea_x", "posicion", "raido"], ["linea_z", "posicion", "raido"], ["suelo", "posicion", "raido"], ["suelo", "posicion", "permanencia"], ["flecha", "suelo", "posicion"],
	["linea_z", "linea_z", "flecha"], ["linea_x", "linea_x", "retardo"], ["linea_z", "rebote", "permanencia"], ["flecha", "permanencia", "raido"],
	["raido", "flecha"], ["raido", "linea_x"], ["raido", "linea_z"], ["retardo", "flecha"], ["suelo", "flecha"], ["posicion", "flecha"], ["rebote", "flecha"], ["buscar", "flecha"], ["linea_x", "flecha"],
	["linea_z", "linea_x"], ["permanencia", "flecha"], ["raido", "retardo"], ["retardo", "raido", "flecha"], ["linea_x", "flecha", "retardo"]]

var _glifos: Array = []
var _escenas: Array = []
var _opciones: Dictionary = {}
var _avance_ms: int = 0
var _midiendo: bool = false


func _initialize() -> void:
	await process_frame
	_avance_ms = Time.get_ticks_msec()
	_midiendo = true
	for a in OS.get_cmdline_user_args():
		var texto: String = str(a).trim_prefix("--")
		var igual: int = texto.find("=")
		var clave: String = texto.substr(0, igual) if igual > 0 else texto
		if igual <= 0 or not CLAVES.has(clave):
			_abortar("opción desconocida «%s» (valen %s, como clave=valor)" % [texto, ", ".join(PackedStringArray(CLAVES))])
			return
		_opciones[clave] = texto.substr(igual + 1)
	var salida: String = _ruta_salida(str(_opciones.get("salida", "")))
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	if FileAccess.file_exists(salida):
		DirAccess.remove_absolute(salida)          # que el resumen no lea una medición vieja si esta falla
	Flags.nuevo()
	Estado.nuevo()
	var tope: int = int(str(_opciones.get("glifos", MAX_GLIFOS_DEFECTO)))
	var muestra: int = int(str(_opciones.get("muestra", "0")))
	var solo: String = str(_opciones.get("elemento", ""))
	if solo != "" and not RUNAS_AUD.has(solo):
		_abortar("elemento desconocido «%s» (fuego, agua o tierra)" % solo)
		return
	_glifos = _glifos_a_medir(str(_opciones.get("lista", "")))
	var es: String = str(_opciones.get("escenas", ""))
	_escenas = Array(es.split(",", false)) if es != "" else ESCENAS_TODAS.duplicate()
	for escena in _escenas:
		if not ESCENAS_TODAS.has(escena):
			_abortar("escena desconocida «%s» (%s)" % [escena, ", ".join(PackedStringArray(ESCENAS_TODAS))])
			return
	if _glifos.is_empty() or tope < 0:
		_abortar("no queda ningún glifo que medir o glifos= es negativo")
		return
	_montar_escena(str(_escenas[0]))
	if _m == null or _jug == null or _l == null or not _l.is_inside_tree():
		_abortar("no se pudo montar la escena")
		return
	var combos: Array = []
	_generar(_glifos, tope, 0, [], combos)
	if str(_opciones.get("extras", "si")) == "si":
		for extra in EXTRA_ORDENADAS:
			var cabe: bool = (extra as Array).size() <= tope
			for g in extra:
				cabe = cabe and _glifos.has(g)
			if cabe:
				combos.append(extra)
	var total: int = combos.size() * (1 if solo != "" else RUNAS_AUD.size())
	if muestra > 0:
		total = mini(total, muestra)
	print("MEDICIÓN: %d recetas × %d escenas · glifos %s · HAZ_CORTO %s" % [total, _escenas.size(), ", ".join(PackedStringArray(_glifos)), str(Hechizo.HAZ_CORTO)])
	var filas: Array = []
	var t0: int = Time.get_ticks_msec()
	var n: int = 0
	var lanzados: int = 0
	for elemento in RUNAS_AUD:
		if (solo != "" and solo != elemento) or n >= total:
			continue
		var rune: RuneData = load("res://nucleo/%s_rune.tres" % RUNAS_AUD[elemento])
		if rune == null:
			_abortar("no carga la runa de %s" % elemento)
			return
		for combo in combos:
			if n >= total:
				break
			var fila: Dictionary = _datos(rune, elemento, combo)
			var esc: Dictionary = {}
			for escena in _escenas:
				var huella: Dictionary = await _simular(rune, combo, escena)
				_avance_ms = Time.get_ticks_msec()
				if int(huella.get("manif", 0)) > 0:
					lanzados += 1
				esc[escena] = huella
			fila["escenas"] = esc
			filas.append(fila)
			n += 1
			if n % 20 == 0:
				print("PROGRESO %d de %d recetas · %.0f s" % [n, total, (Time.get_ticks_msec() - t0) * 0.001])
	_midiendo = false
	if n == 0 or lanzados == 0:
		_abortar("no se midió nada (%d recetas, %d lanzamientos con efecto)" % [n, lanzados])
		return
	var f := FileAccess.open(salida, FileAccess.WRITE)
	if f == null:
		_abortar("no se puede escribir %s (error %d)" % [salida, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify({"marca": OS.get_environment("MS_MEDICION_MARCA"), "glifos": _glifos, "escenas": _escenas, "haz_corto": Hechizo.HAZ_CORTO, "recetas": filas,
		"segundos": (Time.get_ticks_msec() - t0) * 0.001}, "\t"))
	f.close()
	print("HECHO %d recetas en %.0f s -> %s" % [n, (Time.get_ticks_msec() - t0) * 0.001, ProjectSettings.globalize_path(salida)])
	print("FALLOS: 0")
	quit(0)


## Un error de script dentro de una corrutina puede dejar la medición esperando para siempre.
func _process(_delta: float) -> bool:
	if _midiendo and Time.get_ticks_msec() - _avance_ms > int(SIN_AVANCE_MAX_S * 1000.0):
		_abortar("la medición lleva %d s sin avanzar (mira los SCRIPT ERROR de arriba)" % int(SIN_AVANCE_MAX_S))
	return false


func _abortar(motivo: String) -> void:
	_midiendo = false
	print("FALLO " + motivo)
	print("FALLOS: 1")
	quit(1)


## Sin `salida=`, user://. Una carpeta recibe `medicion.json`; una ruta relativa cuelga de user://, nunca del repo.
func _ruta_salida(pedida: String) -> String:
	var ruta: String = pedida.replace("\\", "/")
	if ruta == "":
		ruta = CARPETA_SALIDA
	elif not ruta.is_absolute_path():
		ruta = CARPETA_SALIDA.path_join(ruta)
	if ruta.get_extension().to_lower() != "json":
		ruta = ruta.path_join(NOMBRE_SALIDA)
	return ruta


## Los glifos que hoy existen, se pueden dibujar y se entregan. Los dos de ᛁ salen de la raya sola, que no está en `TrazosRectos.SELLOS`.
func _glifos_a_medir(lista: String) -> Array:
	var pedidos: Array = Array(lista.split(",", false)) if lista != "" else GLIFOS_DEMO
	var buenos: Array = []
	for g in pedidos:
		var nombre: String = str(g)
		var motivo: String = ""
		if not Sigils.GLIFOS.has(nombre):
			motivo = "no existe en Sigils.GLIFOS"
		elif Repertoire.GLIFOS_FUERA_DE_DEMO.has(nombre) and lista == "":
			motivo = "está fuera de la demo"
		elif not nombre.begins_with("linea_") and not TrazosRectos.SELLOS.has(nombre) and lista == "":
			motivo = "no tiene trazo que dibujar"
		if motivo == "":
			buenos.append(nombre)
		else:
			print("AVISO glifo «%s» no se mide: %s" % [nombre, motivo])
	return buenos


## El hechizo como sale de una página de la jugadora (`Lanzador3D.receta_de_ficha`): suyo (haz corto) y, si toca, toque.
func _hechizo(rune: RuneData, combo: Array) -> Hechizo:
	var h: Hechizo = Hechizo.construir(rune, _contadores(combo), 1.0, false, combo)
	if h == null:
		return null
	h.haz_de_jugadora = true
	if Hechizo.es_toque_de(h.elemento, combo.size()) or Hechizo.es_toque_con_apoyo(h.elemento, h.glifos):
		h.como_toque()
	return h


func _datos(rune: RuneData, elemento: String, combo: Array) -> Dictionary:
	var h: Hechizo = _hechizo(rune, combo)
	var rama: String = "suelo" if h.suelo else ("toque" if h.toque else ("piedra" if h.es_piedra_tierra() else ("muro_viaja" if h.volumen_viaja else ("muro" if h.muro_geo else _rama_de(h)))))
	var d: Dictionary = {"elemento": elemento, "glifos": combo.duplicate(), "rama": rama, "figura": h.figura(), "tinta": h.coste_tinta, "recarga": h.recarga, "dano": h.dano, "potencia": h.potencia,
		"en_punto": h.en_punto, "distancia": h.distancia_max, "alcance_haz": h.alcance_haz, "solidez": h.solidez, "rebotes": h.rebotes, "busca": h.busca, "resuena": h.resuena,
		"retardo": h.retardo, "permanencia": h.permanencia, "persiste": h.persiste, "semiejes": [snappedf(h.semieje_x, 0.01), snappedf(h.semieje_y, 0.01), snappedf(h.semieje_z, 0.01)],
		"hijo": not h.hijo_siguiente.is_empty(), "momento_raido": h.momento_de("raido") if h.glifos.has("raido") else "", "notas": Lanzador3D.notas_de(h)}
	# Lo que el libro pinta antes de lanzar (jugadora en 0,0 mirando a +x)
	var cas: Dictionary = Casillas.calcular(h)
	var listas: Dictionary = {}
	for clave in ["golpe", "paso", "onda"]:
		var l: Array = []
		for c in (cas.get(clave, {}) as Dictionary):
			l.append("%d,%d" % [(c as Vector2i).x, (c as Vector2i).y])
		l.sort()
		listas[clave] = l
	d["anuncia"] = {"golpe": listas["golpe"], "paso": listas["paso"], "onda": listas["onda"], "apuntas": bool(cas.get("apuntas", false)), "nota": str(cas.get("nota", ""))}
	return d


func _celda_txt(c: Vector2i) -> String:
	return "%d,%d" % [c.x - P.x, c.y - P.y]          # relativas a la jugadora: +x = delante


func _poner_enemigo(c: Vector2i) -> Combate3D:
	var modelo := Pj3D.new()
	modelo.position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	_m.add_child(modelo)
	var e: Combate3D = Combate3D.equipar(modelo, _m, _jug, _l)
	e.set_physics_process(false)
	e.set_process(false)
	e.altura = 0.85
	e.vida_max = VIDA_ENEMIGO
	e.health = VIDA_ENEMIGO
	return e


func _recorrer(n: Node, hondo: int, vistos: Array) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		vistos.append(c)
		if hondo > 0 and not (c is Combate3D) and not (c is Jugador3D):
			_recorrer(c, hondo - 1, vistos)


## El mundo de la base, con el terreno de la escena puesto ANTES de montar la simulación de agua.
func _montar_escena(escena: String) -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			var l: String = "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
			if l == "." and y >= 7 and y <= 13:
				if escena == "pared" and x == 9:
					l = "#"
				elif escena == "agua" and (x == 8 or x == 9):
					l = "~"
				elif escena == "hueco" and (x == 8 or x == 9):
					l = " "
			f += l
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	if escena == "cornisa":
		for y in range(7, 14):
			for x in range(8, 13):
				Terreno3D.alturas[Vector2i(x, y)] = 1
				Terreno3D.permanentes[Vector2i(x, y)] = 1
	_jug = Jugador3D.new()
	root.add_child(_jug)
	_jug.position = Lanzador3D.centro_de(Vector2i(2, 2), 1.0)
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	Lanzador3D.montar_agua_sim()
	_senales.clear()
	_l.hechizo_v2.connect(func(estado: String, el: String, g: Dictionary, o: Vector3, d: Vector3, props: Dictionary) -> void: _senales.append([estado, el, g, o, d, props]))


func _simular(rune: RuneData, combo: Array, escena: String) -> Dictionary:
	_montar_escena(escena)
	_jug.position = Lanzador3D.centro_de(P, Terreno3D.y_pies(P))
	_jug.set_physics_process(false)
	_jug.set_process(false)
	var enemigos: Array = []
	for c in ENEMIGOS[escena]:
		enemigos.append(_poner_enemigo(c))
	var h: Hechizo = _hechizo(rune, combo)
	var apunta: Vector2i = APUNTA[escena]
	var origen: Vector3 = Lanzador3D.centro_de(apunta if h.en_punto else P, Terreno3D.y_pies(apunta if h.en_punto else P))
	var receta := Lanzador3D.Receta3D.new()
	for g in combo:
		receta.apply(g)
	var huella: Dictionary = {"rechazo": "", "manif": 0}
	if escena == "agua" or escena == "hueco" or escena == "cornisa":
		huella["terreno"] = {"agua_8": Terreno3D.es_agua(Vector2i(8, 10)), "vacio_8": Terreno3D.es_vacio(Vector2i(8, 10)), "y_8": snappedf(Terreno3D.y_pies(Vector2i(8, 10)) - Terreno3D.y_pies(P), 0.01)}
	var rechazo: String = _l.rechazo_de_construccion({"hechizo": h, "receta": receta, "rune": rune}, origen, Vector3.RIGHT)
	if rechazo != "":
		huella["rechazo"] = rechazo
		await process_frame
		return huella
	huella["manif"] = _l.lanzar_hechizo(h, origen, Vector3.RIGHT)
	var clases: Dictionary = {}            # clase -> {id: {t0, t1, celdas}}
	var proy: Dictionary = {}              # id -> últimos datos del proyectil
	var plataformas: Dictionary = {}
	var cotas: Dictionary = {}
	var bloques: Dictionary = {}
	var t_plat: float = 0.0
	var vida_e: Array = []
	var golpes_e: Array = []
	var t_golpe_e: Array = []
	var estados_e: Array = []
	var mojadas: Dictionary = {}
	var quemadas: Dictionary = {}
	for e in enemigos:
		vida_e.append(VIDA_ENEMIGO)
		golpes_e.append(0)
		t_golpe_e.append(-1.0)
		estados_e.append({})
	var t: float = 0.0
	var quieto: int = 0
	while t < T_MAX:
		await process_frame
		t += 1.0 / FPS
		var vistos: Array = []
		_recorrer(root, 3, vistos)
		var ahora: int = 0
		for nodo in vistos:
			var clase: String = ""
			var celdas: Array = []
			if nodo is HechizoVivo:
				clase = "vivo"
				var v: HechizoVivo = nodo
				if v.proyectil:
					proy[v.get_instance_id()] = {"fin": str(v.motivo_fin), "celda": _celda_txt(Terreno3D.celda_de(v.p)), "rebotes": int(v.rebotes_usados), "recorrido": snappedf(float(v.recorrido) / Terreno3D.casilla, 0.5)}
				huella["pulsos_vivo"] = maxi(int(huella.get("pulsos_vivo", 0)), v.pulsos_soltados.size())
			elif nodo is Lanzador3D.ZonaV2:
				clase = "zona"
				celdas = (nodo as Lanzador3D.ZonaV2).celdas.keys()
			elif nodo is Lanzador3D.SolidezV2:
				clase = "solidez"
				celdas = (nodo as Lanzador3D.SolidezV2).celdas.keys()
				if (nodo as Lanzador3D.SolidezV2).refleja:
					huella["refleja"] = true
			elif nodo is GlifoSuelo:
				clase = "suelo_" + GlifoSuelo.NOMBRES_CASO[(nodo as GlifoSuelo).caso] + ("_disparada" if (nodo as GlifoSuelo).disparada else "")
				celdas = [(nodo as GlifoSuelo).celda]
			elif nodo is Pulso3D:
				clase = "pulso"
			elif nodo is PiedraTierra:
				clase = "piedra"
			if clase == "":
				continue
			ahora += 1
			if not clases.has(clase):
				clases[clase] = {}
			var id: int = nodo.get_instance_id()
			if not (clases[clase] as Dictionary).has(id):
				(clases[clase] as Dictionary)[id] = {"t0": t, "t1": t, "celdas": {}}
			var reg: Dictionary = (clases[clase] as Dictionary)[id]
			reg["t1"] = t
			for c in celdas:
				(reg["celdas"] as Dictionary)[_celda_txt(c)] = true
		for cb in Terreno3D.alturas_temporales:
			bloques[_celda_txt(cb)] = int(Terreno3D.alturas_temporales[cb])
			ahora += 1
		if not Terreno3D.plataformas_tierra.is_empty():
			ahora += 1
			t_plat = t
			for c in Terreno3D.plataformas_tierra:
				plataformas[_celda_txt(c)] = true
				cotas[_celda_txt(c)] = snappedf(float(Terreno3D.plataformas_tierra[c]) - Terreno3D.y_pies(P), 0.01)
		# el estado del suelo delante de la jugadora (fila y las dos de al lado)
		for dx in range(-1, 8):
			for dy in range(-2, 3):
				var cs: Vector2i = P + Vector2i(dx, dy)
				if Terreno3D.estados.tiene(cs, EstadosSuelo3D.MOJADA):
					mojadas[_celda_txt(cs)] = true
				if Terreno3D.estados.tiene(cs, EstadosSuelo3D.QUEMADA):
					quemadas[_celda_txt(cs)] = true
		for i in range(enemigos.size()):
			var e: Combate3D = enemigos[i]
			if not is_instance_valid(e):
				continue
			if e.health < float(vida_e[i]) - 0.001:
				golpes_e[i] = int(golpes_e[i]) + 1
				if float(t_golpe_e[i]) < 0.0:
					t_golpe_e[i] = snappedf(t, 0.1)
				vida_e[i] = e.health
			for est in ["quemando", "mojado", "lento", "envenenado", "congelado"]:
				if float(e.get(est)) > 0.0:
					(estados_e[i] as Dictionary)[est] = true
		if ahora == 0 and t > 0.6:
			quieto += 1
			if quieto >= 10:
				break
		else:
			quieto = 0
	huella["t_fin"] = snappedf(t, 0.5)
	for clase in clases:
		var regs: Dictionary = clases[clase]
		var celdas_u: Dictionary = {}
		var dura: float = 0.0
		var nace: float = 99.0
		for id in regs:
			for c in (regs[id]["celdas"] as Dictionary):
				celdas_u[c] = true
			dura = maxf(dura, float(regs[id]["t1"]) - float(regs[id]["t0"]))
			nace = minf(nace, float(regs[id]["t0"]))
		var lista: Array = celdas_u.keys()
		lista.sort()
		huella[clase] = {"n": regs.size(), "celdas": lista, "dura": snappedf(dura, 0.5), "nace": snappedf(nace, 0.2)}
	if not plataformas.is_empty():
		var lp: Array = plataformas.keys()
		lp.sort()
		huella["plataformas"] = {"celdas": lp, "hasta": snappedf(t_plat, 0.5), "cotas": cotas}
	if not bloques.is_empty():
		huella["bloques"] = bloques
	var lmo: Array = mojadas.keys()
	lmo.sort()
	var lqu: Array = quemadas.keys()
	lqu.sort()
	if not lmo.is_empty() or not lqu.is_empty():
		huella["suelo_estado"] = {"mojadas": lmo, "quemadas": lqu}
	var lproy: Array = proy.values()
	if not lproy.is_empty():
		huella["proyectiles"] = lproy
	var en: Array = []
	for i in range(enemigos.size()):
		var e: Combate3D = enemigos[i]
		var movido: String = ""
		if is_instance_valid(e):
			var base: Vector3 = Lanzador3D.centro_de(ENEMIGOS[escena][i], 0.0)
			var d: Vector3 = (e.pj as Node3D).global_position - base if e.pj is Node3D else Vector3.ZERO
			movido = "%.1f,%.1f" % [snappedf(d.x / Terreno3D.casilla, 0.5), snappedf(d.z / Terreno3D.casilla, 0.5)]
		var est_l: Array = (estados_e[i] as Dictionary).keys()
		est_l.sort()
		en.append({"dano": snappedf(VIDA_ENEMIGO - float(vida_e[i]), 0.1), "golpes": int(golpes_e[i]), "t": float(t_golpe_e[i]), "estados": est_l, "movido": movido})
	huella["enemigos"] = en
	var marcas: Dictionary = {}
	for m in _m.marcas:
		marcas["%s@%s" % [str(m[0]), _celda_txt(m[1])]] = true
	var lm: Array = marcas.keys()
	lm.sort()
	huella["marcas"] = lm
	huella["n_marcas"] = _m.marcas.size()
	var sen: Array = []
	for s in _senales:
		var vol: Dictionary = s[2]
		sen.append("%s:%d%s" % [str(s[0]), (vol.get("celdas", []) as Array).size(), ":haz" if vol.has("haz") else ""])
	huella["senales"] = sen
	return huella
