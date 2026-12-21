extends SceneTree
## EL MAPA DEL LIBRO, SIN MONTAR NINGÚN NIVEL (22/12/2026). Prepara la cartografía de cada nivel, anda por sus casillas a pie desde la entrada y guarda una foto de la
## página del Mapa: cerrada, en blanco, a medias y casi entera. CON ventana:
##   godot --path E:\magic-symbols --script res://herramientas/captura_mapa_libro.gd -- <carpeta>

const NIVELES: Array = [["BosqueProto02", Vector2i(82, 5)], ["BosqueCabana", Vector2i(49, 63)], ["Bosque01Prototipo01", Vector2i(30, 86)],
	["Cueva_Terrafina", Vector2i(9, 49)]]

var _dir: String = "res://docs/capturas/mapa_natural_2026-12-22/"
var _menu: MenuPestanas


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	root.size = Vector2i(1152, 648)
	Estado.nuevo()
	Flags.nuevo()
	Misiones.nuevo()
	var fondo := ColorRect.new()
	fondo.color = Color("6f9a4a")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fondo)
	_menu = MenuPestanas.new()
	root.add_child(_menu)
	Cartografia.preparar_desde_mapa(Cartografia.NIVEL_ENCARGO)
	await _foto("0_cerrado")
	Flags.i().poner(EncargoMarimanta.RECIBIDO)
	await _foto("1_en_blanco")
	for par in NIVELES:
		var n: String = par[0]
		if not Cartografia.preparar_desde_mapa(n):
			print("SIN MAPA ", n)
			continue
		var camino: Array = _paseo(par[1])
		for parte in [0.12, 0.45, 1.0]:
			for i in range(int(camino.size() * parte)):
				Cartografia.registrar(camino[i])
			await _foto("%s_%d" % [n, int(parte * 100.0)])
	Cartografia.preparar_desde_mapa("Cueva_Terrafina")
	Cartografia.libre = true
	Cartografia.registrar(Vector2i(42, 25))
	await _foto("ruinas_interior")
	Cartografia.libre = false
	print("CAPTURAS HECHAS en ", ProjectSettings.globalize_path(_dir))
	quit(0)


## Un paseo creíble: en anchura se elige el rincón más lejano y se va hasta él; desde allí, al siguiente rincón sin ver. Casillas contiguas, sin saltos.
func _paseo(inicio: Vector2i) -> Array:
	var camino: Array = [inicio]
	var vistas: Dictionary = {inicio: true}
	var yo := inicio
	for _n in range(40):
		var de: Dictionary = {yo: yo}
		var cola: Array = [yo]
		var meta := yo
		var k: int = 0
		while k < cola.size():
			var c: Vector2i = cola[k]
			k += 1
			if not vistas.has(c) and (meta == yo or k < 260):
				meta = c
			for v in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var q: Vector2i = c + v
				if not de.has(q) and Cartografia.cuenta(q) and Cartografia.letra(q) != "~":
					de[q] = c
					cola.append(q)
		if meta == yo:
			break
		var tramo: Array = []
		var c := meta
		while c != yo:
			tramo.push_front(c)
			c = de[c]
		for t in tramo:
			camino.append(t)
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					vistas[t + Vector2i(dx, dy)] = true
		yo = meta
	return camino


func _foto(nombre: String) -> void:
	if _menu.abierta:
		_menu.cerrar()
		await create_timer(0.35, true, false, true).timeout
	var t0 := Time.get_ticks_usec()
	_menu.abrir(MenuPestanas.INDICE_MAPA)
	await RenderingServer.frame_post_draw
	print("%s: abrir y pintar %.1f ms · %d %%" % [nombre, (Time.get_ticks_usec() - t0) / 1000.0, Cartografia.porcentaje()])
	var pag: PaginaMapa = _menu._pag_mapa
	if Cartografia.desbloqueado():
		t0 = Time.get_ticks_usec()
		pag._preparar_tinta()
		var t1 := Time.get_ticks_usec()
		pag._senda()
		print("    casillas al shader %.1f ms · senda %.1f ms · %.1f px por casilla" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0, pag._s])
	await create_timer(0.45, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir + nombre + ".png")
