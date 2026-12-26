extends "res://herramientas/prueba_haz_gas_juego.gd"
## 26/12/2026 · EL HAZ DE GAS CONTRA CADA OBJETO, LOS CUATRO ELEMENTOS (Pablo: «revisa también que el impacto sobre los materiales y distintos objetos sea
## consistente»). CON VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_haz_gas_objetos.gd -- [carpeta] [elementos] [objetos]
## En el Bosque 01, con el hechizo REAL de 2 ᛁ (potencia media) y la REACCIÓN ACOTADA encendida, como en el juego: fuego, agua, viento y rayo contra muro,
## cornisa, roca, bloque, barrera y goblin. De cada cruce guarda <carpeta>/<elemento>_<objeto>.png (cámara del juego, 450 × 280) y saca una fila:
##   si se dibuja con gas · qué objeto ve la reacción y con qué valor · si el dominio tiene tope · cuánto pasa la masa del plano de la cara.
## Comprueba lo mínimo: que sale el haz y que se dibuja con gas. Lo demás es para MIRAR (tools/hoja_haz_gas_objetos.ps1 monta la hoja).

var _elems: PackedStringArray = ["fuego", "agua", "viento", "rayo"]
var _objetos: PackedStringArray = ["muro", "cornisa", "roca", "bloque", "goblin", "barrera"]
var _elem: String = "fuego"
var _filas: Array = []


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = "res://output/haz_gas_objetos"
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	if a.size() > 1 and a[1] != "":
		_elems = a[1].split(",")
	if a.size() > 2 and a[2] != "":
		_objetos = a[2].split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Flags.nuevo()
	Misiones.nuevo()
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, true)
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE_ELEMENTOS, VfxToyJuego.ELEMENTOS_DEFECTO)
	ProjectSettings.set_setting(HazGasJuego.AJUSTE, true)
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, true)       # como en el juego
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_AGUA, true)
	for e in ["viento", "rayo"]:
		ProjectSettings.set_setting(HazGasJuego.AJUSTES_ELEMENTO[e][0], true)
	FuegoToy.haz_ideas = true
	if RenderingServer.get_rendering_device() == null:
		_aviso("sin RenderingDevice (--headless): esta captura necesita ventana")
		return
	await cargar(RUTA, true)
	if maqueta == null or jugador == null:
		_ok("carga el Bosque 01", false)
		return
	lanzador.tinta = null
	(jugador as Jugador3D).vida = 100000.0
	lanzador.hechizo_v2.connect(_al_hechizo_todos)
	_ocultar_ui(root)
	_cam_juego(1.6)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var c: Vector2i = _buscar_claro()
	if c == Vector2i(-1, -1):
		_ok("hay un claro llano en el Bosque 01", false)
		return
	await avanzar_s(3.0)
	for elem in _elems:
		_elem = elem
		for ob in _objetos:
			await _cruce(ob, c)
	print("== OBJETOS (elemento | objeto | gas | objeto que ve la reacción · reacción | dominio | pasa la cara)")
	for f in _filas:
		print("  " + f)
	print("capturas en ", _dir)


func _al_hechizo_todos(_estado: String, _elemento: String, g: Dictionary, _o: Vector3, _d: Vector3, _p: Dictionary) -> void:
	if g.has("haz"):
		_hz_ultimo = g["haz"]


func _lanzar_elem(elem: String, glifos: Array, dir: Vector3, origen: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elem)
	for gl in glifos:
		lanzador.place_sigil(String(gl))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, origen, dir, false)


func _cruce(caso: String, c: Vector2i) -> void:
	_quitar_extras()
	colocar_jugador(c)
	var gob_todos: Array = get_nodes_in_group("combate3d")
	for k in gob_todos.size():
		(gob_todos[k] as Node3D).position = Terreno3D.centro_de(Vector2i(c.x - 3 - k, c.y), Terreno3D.y_pies(Vector2i(c.x - 3 - k, c.y)))
	match caso:
		"muro":
			_muro(Vector2i(c.x + 2, c.y), 2)
		"cornisa":
			_muro(Vector2i(c.x + 2, c.y), 1)
		"roca", "bloque":
			var b := BloqueEmpujable3D.new()
			b.preparar(Vector2i(c.x + 2, c.y), "roca" if caso == "roca" else "piedra", maqueta)
			maqueta.add_child(b)
			_extras.append(b)
		"goblin":
			_goblins([Vector2i(c.x + 2, c.y)])
		"barrera":
			_lanzar(["barrera", "linea_x", "linea_z", "altura"], Vector3.RIGHT, jugador.position + Vector3.RIGHT * Terreno3D.casilla * 2.0)
			await avanzar_s(0.8)
	await avanzar_s(0.4)
	var v: VfxToyJuego = _vfx()
	var antes: int = v.gas.creados if v != null and v.gas != null else 0
	_hz_ultimo = {}
	var salio: bool = _lanzar_elem(_elem, ["linea_x", "linea_x"], Vector3.RIGHT, jugador.position)
	await avanzar(2)
	v = _vfx()
	var hay_gas: bool = salio and v != null and v.gas != null and v.gas.vivos() > 0 and v.gas.creados > antes
	_ok("%s · %s: sale el haz y se dibuja con gas" % [_elem, caso], hay_gas)
	if not hay_gas:
		_filas.append("%-7s| %-8s| SIN GAS" % [_elem, caso])
		await avanzar_s(4.0)
		return
	var g: HazGas = v.gas.gases().back()
	var e: Dictionary = v.gas._gases.back()
	var simulado: bool = bool(e.get("simulado", false))
	var reloj: int = int(v.gas._ms_bosque) if simulado else Time.get_ticks_msec()
	e["fin_haz"] = reloj + 600000
	e["fin_todo"] = int(e["fin_haz"]) + 2500
	g.chorro(true)
	var tope: int = 0
	while g.frame < 42 and tope < 1200:
		await avanzar(1)
		tope += 1
	await RenderingServer.frame_post_draw
	_ocultar_ui(root)
	var fin: Vector3 = jugador.position + Vector3.RIGHT * Terreno3D.casilla * 2.0
	var img: Image = _recorte((jugador.position + fin) * 0.5 + Vector3(0, 0.6, 0), 900, 560)
	img.resize(450, 280, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(_dir.path_join("%s_%s.png" % [_elem, caso])))
	g.pausa = true
	var m: Dictionary = _medidas(g)
	g.pausa = false
	var ob: Dictionary = e.get("objeto", {})
	_filas.append("%-7s| %-8s| gas | %-8s · %.2f | %-5s | pasa la cara %5.1f %%" % [_elem, caso, String(ob.get("tipo", "?")), float(g.reaccion), String(g.haz_der["obstaculo"]),
		float(m["pasa"]) * 100.0])
	reloj = int(v.gas._ms_bosque) if simulado else Time.get_ticks_msec()
	e["fin_haz"] = reloj
	e["fin_todo"] = reloj + 400
	tope = 0
	while v.gas.vivos() > 0 and tope < 600:
		await avanzar(1)
		tope += 1
	await avanzar_s(9.0 if caso == "barrera" else 3.4)             # los muros de tierra caducan a los 3,6 s; la barrera dura mas (si no, el caso siguiente choca con ella)
