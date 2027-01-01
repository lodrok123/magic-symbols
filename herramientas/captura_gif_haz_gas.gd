extends "res://herramientas/prueba_haz_tamano.gd"
## 26/12/2026 · FOTOGRAMAS PARA UN GIF DE REVISIÓN DEL HAZ DE GAS (Pablo: «prepara una propuesta y un gif rápido de revisión»). CON VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_gif_haz_gas.gd -- <carpeta> <etiqueta> [elementos: agua,fuego…] [recetas: basico,max]
## En el Bosque 01, con el hechizo REAL contra un muro de tierra a 2 casillas (lo mismo que prueba_haz_tamano): lanza el haz, lo sujeta PASOS_HAZ pasos de
## simulación, lo suelta y sigue PASOS_FIN pasos más. Guarda un PNG cada CADA pasos (cámara del juego, recorte de 900 × 560 reducido a 450 × 280):
##   <carpeta>/<etiqueta>_<elemento>_<receta>_NN.png
## El gif lo monta tools/gif_haz_gas.ps1 (antes arriba, después abajo). No mide ni comprueba nada: solo graba.

const PASOS_HAZ: int = 78
const PASOS_FIN: int = 42
const CADA: int = 3

var _elems: PackedStringArray = ["agua"]
var _recetas: PackedStringArray = ["basico", "max"]
var _objeto: String = "muro"          ## «muro» (de tierra, a 2 casillas) o «goblin» (un enemigo en esa casilla: 5.º argumento)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = "res://output/haz_gas_gif"
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	if a.size() > 1 and a[1] != "":
		_etiqueta = a[1]
	if a.size() > 2 and a[2] != "":
		_elems = a[2].split(",")
	if a.size() > 3 and a[3] != "":
		_recetas = a[3].split(",")
	if a.size() > 4 and a[4] != "":
		_objeto = a[4]
	Flags.nuevo()
	Misiones.nuevo()
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, true)
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE_ELEMENTOS, VfxToyJuego.ELEMENTOS_DEFECTO)
	ProjectSettings.set_setting(HazGasJuego.AJUSTE, true)
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_REACCION, false)      # el choque entero, como en prueba_haz_tamano
	ProjectSettings.set_setting(HazGasJuego.AJUSTE_AGUA, true)
	for e in ["viento", "rayo"]:
		ProjectSettings.set_setting(HazGasJuego.AJUSTES_ELEMENTO[e][0], true)
	FuegoToy.haz_ideas = true
	if RenderingServer.get_rendering_device() == null:
		_aviso("sin RenderingDevice (--headless): esta captura necesita ventana")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	root.get_window().mode = Window.MODE_WINDOWED
	root.get_window().size = Vector2i(1280, 720)
	await cargar(RUTA, true)
	if maqueta == null or jugador == null:
		_ok("carga el Bosque 01", false)
		return
	lanzador.tinta = null
	(jugador as Jugador3D).vida = 100000.0
	lanzador.hechizo_v2.connect(_al_hechizo)
	_ocultar_ui(root)
	_cam_juego(1.6)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	var c: Vector2i = _buscar_claro()
	if c == Vector2i(-1, -1):
		_ok("hay un claro llano en el Bosque 01", false)
		return
	_c = c
	var gob: Array = get_nodes_in_group("combate3d")
	for k in gob.size():
		(gob[k] as Node3D).position = Terreno3D.centro_de(Vector2i(c.x - 3 - k, c.y), Terreno3D.y_pies(Vector2i(c.x - 3 - k, c.y)))
	await avanzar_s(3.0)             # que se vaya el rótulo del nivel
	for elem in _elems:
		for nombre in _recetas:
			var n: int = await _grabar(elem, nombre, BASICO if nombre == "basico" else MAXIMO)
			_ok("%s %s: fotogramas grabados" % [elem, nombre], n > 0, str(n))
	print("fotogramas en ", _dir)


func _foto(elem: String, nombre: String, i: int) -> void:
	await RenderingServer.frame_post_draw
	_ocultar_ui(root)
	var fin: Vector3 = (_hz_ultimo.get("hasta", jugador.position + Vector3.RIGHT * 4.0) as Vector3)
	var img: Image = _recorte((jugador.position + fin) * 0.5 + Vector3(0, 0.6, 0), 900, 560)
	img.resize(450, 280, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(_dir.path_join("%s_%s_%s_%02d.png" % [_etiqueta, elem, nombre, i])))


## El reloj con el que HazGasJuego apaga ESTE gas: el de la escena en los haces «simulados» (contacto del bosque o un cuerpo), el real en los demás.
func _reloj(v: VfxToyJuego, e: Dictionary) -> int:
	return int(v.gas._ms_bosque) if bool(e.get("simulado", false)) else Time.get_ticks_msec()


func _grabar(elem: String, nombre: String, glifos: Array) -> int:
	colocar_jugador(_c)
	if _objeto == "goblin" or _objeto == "goblins2" or _objeto == "grande":
		# «goblins2»: dos en fila (casillas +2 y +3); «grande»: uno a escala 2,2 (un cuerpo del tamaño de un enemigo grande)
		var gobs: Array = get_nodes_in_group("combate3d")
		for k in mini(gobs.size(), 2 if _objeto == "goblins2" else 1):
			(gobs[k] as Combate3D).quieto = true
			gobs[k].set("vida_max", 100000.0)
			gobs[k].set("health", 100000.0)
			(gobs[k] as Node3D).position = Terreno3D.centro_de(Vector2i(_c.x + 2 + k, _c.y), Terreno3D.y_pies(Vector2i(_c.x + 2 + k, _c.y)))
			if _objeto == "grande":
				(gobs[k] as Node3D).scale = Vector3.ONE * 2.2
	else:
		_muro(Vector2i(_c.x + 2, _c.y), 2)
	await avanzar_s(0.4)
	var v: VfxToyJuego = _vfx()
	var antes: int = v.gas.creados if v != null and v.gas != null else 0
	_hz_ultimo = {}
	var salio: bool = _lanzar(elem, glifos, Vector3.RIGHT, jugador.position)
	await avanzar(2)
	v = _vfx()
	if not (salio and v != null and v.gas != null and v.gas.vivos() > 0 and v.gas.creados > antes):
		await avanzar_s(4.0)
		return 0
	if nombre == "max" and not _hz_ultimo.is_empty():
		for e0 in v.gas._gases:
			e0["fin_haz"] = _reloj(v, e0)
			e0["fin_todo"] = _reloj(v, e0)
		var tope0: int = 0
		while v.gas.vivos() > 0 and tope0 < 60:
			await avanzar(1)
			tope0 += 1
		var hmax: Hechizo = Hechizo.construir(load("res://nucleo/%s_rune.tres" % RUNAS[elem]) as RuneData, {"linea_x": 2, "permanencia": Hechizo.MAX_GLIFOS - 2})
		if v.gas.haz(hmax, _hz_ultimo, Terreno3D.y_pies(_c), 0.9, elem) == null:
			return 0
	var g: HazGas = v.gas.gases().back()
	var e: Dictionary = v.gas._gases.back()
	e["fin_haz"] = _reloj(v, e) + 600000
	e["fin_todo"] = int(e["fin_haz"]) + 2500
	g.chorro(true)
	var i: int = 0
	var tope: int = 0
	var sig: int = g.frame
	while g.frame < PASOS_HAZ and tope < 2400:
		if g.frame >= sig:
			await _foto(elem, nombre, i)
			i += 1
			sig += CADA
		await avanzar(1)
		tope += 1
	# suelta el chorro: lo que queda se apaga
	e["fin_haz"] = _reloj(v, e)
	e["fin_todo"] = int(e["fin_haz"]) + int(HazGasJuego.APAGADO_S * 1000.0)
	var paso: int = 0
	while paso < PASOS_FIN:
		if paso % CADA == 0:
			await _foto(elem, nombre, i)
			i += 1
		await avanzar(1)
		paso += 1
	tope = 0
	while v.gas.vivos() > 0 and tope < 600:
		await avanzar(1)
		tope += 1
	await avanzar_s(1.5)
	return i
