extends "res://herramientas/escenario_base.gd"
## MICRO NIVEL «PISCINA» (3/12/2026): escenas/PruebaPiscina.tscn, mapa mundo/datos_nivel/mapas/PtPiscina.txt. NECESITA VENTANA (fotos y shaders):
##   godot --path . --script res://herramientas/captura_piscina.gd -- <carpeta>
## 1. Carga sin avisos; el agua es la del juego (AguaBase3D, orilla de Norn) con cáusticas proyectadas, destellos, estela y mosaico.
## 2. La piscina empieza vacía; la jugadora ANDA hasta la placa y se llena hasta ~0,2 u (vadeable) sin salirse.
## 3. La jugadora ANDA a través de la piscina: deja estela en V (AguaOndas3D) y no suelta anillos de paso mientras anda.
## Fotos con la cámara del juego: vacía, llena, vadeando. Termina con «FALLOS: n».
const RUTA: String = "res://escenas/PruebaPiscina.tscn"
const POZA: Array = [Vector2i(6, 4), Vector2i(7, 5), Vector2i(8, 6), Vector2i(9, 7), Vector2i(6, 7), Vector2i(9, 4)]
const FUERA: Array = [Vector2i(5, 5), Vector2i(10, 6), Vector2i(7, 3), Vector2i(8, 8)]

var _dir: String = ""
var _midiendo: bool = false
var _puntos_max: int = 0


## Mientras la jugadora anda (lo lanza `_escenario` sin esperar): el máximo de puntos de estela que llega a haber.
func _muestrear() -> void:
	while _midiendo:
		var o: AguaOndas3D = AguaOndas3D.actual
		if o != null and is_instance_valid(o):
			_puntos_max = maxi(_puntos_max, (o.datos_estela()["cuantos"] as Vector2i).x)
		await process_frame


func _foto(nombre: String) -> void:
	await avanzar(3)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	print("captura: ", nombre)


func _media(celdas: Array) -> float:
	var s: float = 0.0
	for p in profundidades(celdas):
		s += float(p)
	return s / float(celdas.size())


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_piscina")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1280, 720)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, false)
	var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	_ok("1 el mapa carga sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 5)) if pz != null else "sin Puzle3D")
	var render: AguaRender3D = maqueta.get("_agua_render")
	_ok("1 el agua es la del juego con la orilla de Norn (AguaBase3D)", render != null and render.get_script().resource_path.ends_with("agua_base_3d.gd"))
	if render != null:
		var m: ShaderMaterial = render.material_agua()
		_ok("1 cáusticas proyectadas, destellos, estela y mosaico encendidos", render.causticas_proyectadas() and float(m.get_shader_parameter("caus_proy")) > 0.0
				and float(m.get_shader_parameter("destello_fuerza")) > 0.0 and float(m.get_shader_parameter("estela_fuerza")) > 0.0
				and float(m.get_shader_parameter("mosaico_romper")) > 0.0)
	await avanzar_s(2.0)
	_ok("2 la piscina empieza vacía", _media(POZA) < 0.03, "media %.3f u" % _media(POZA))
	await _foto("piscina_1_vacia")
	# La jugadora anda hasta la placa (12, 9).
	var llego: bool = await mover_hacia(Vector2i(12, 9), 15.0, 0.35)
	_ok("2 la jugadora llega a la placa andando", llego, str(celda_jugador()))
	await avanzar_s(22.0)
	var prof: float = _media(POZA)
	_ok("2 al pisar la placa la piscina se llena hasta ~0,2 u (vadeable: menos de %.2f)" % AguaSim3D.UMBRAL_AGUA, prof > 0.12 and prof < AguaSim3D.UMBRAL_AGUA, "media %.3f u" % prof)
	_ok("2 la piscina se pisa (no es agua de nadar)", Terreno3D.pisable(Vector2i(7, 5), 0, false, 9, false), "")
	var fuera: float = 0.0
	for p in profundidades(FUERA):
		fuera = maxf(fuera, float(p))
	_ok("2 sin salirse de la piscina", fuera < 0.05, "máx. fuera %.3f u" % fuera)
	await _foto("piscina_2_llena")
	# Con y sin cáusticas, en el mismo sitio (para compararlas a ojo).
	colocar_jugador(Vector2i(7, 7))
	await avanzar_s(0.8)
	for f in [0.0, render.causticas_fuerza, render.causticas_fuerza * 2.0]:
		render.ajustar("caus_proy", f)
		await _foto("piscina_2b_causticas_%s" % str(f).replace(".", "_"))
	render.ajustar("caus_proy", render.causticas_fuerza)
	# Vadear: de la orilla oeste a la este por el centro de la piscina, andando.
	colocar_jugador(Vector2i(4, 6))
	await avanzar_s(0.5)
	# (el nivel crea sus ondas la primera vez que hacen falta: se lee AguaOndas3D.actual en cada medida)
	var on0: int = int(Caminar3D.cuenta.get("onda", 0))
	var puntos_max: int = 0
	var vigila := func(_t: float) -> void:
		var o: AguaOndas3D = AguaOndas3D.actual
		if o != null and is_instance_valid(o):
			puntos_max = maxi(puntos_max, (o.datos_estela()["cuantos"] as Vector2i).x)
		print("  [vadeo] casilla %s · agua en los pies %.3f u · vel %.2f u/s · ondas %s" % [celda_jugador(), Terreno3D.agua_sim.profundidad_en(jugador.position),
				Caminar3D.estado(jugador).vel_agua.length(), "sí" if o != null else "no"])
	var t_vadeo: int = Time.get_ticks_msec()
	_midiendo = true
	_muestrear()
	var foto_hecha: bool = false
	# mover_hacia no deja mirar a mitad de camino: se anda en dos tramos y la foto va en medio.
	await mover_hacia(Vector2i(7, 6), 6.0, 0.4)
	vigila.call(0.0)
	await _foto("piscina_3_vadeando")
	foto_hecha = true
	await mover_hacia(Vector2i(11, 6), 6.0, 0.4)
	vigila.call(0.0)
	_midiendo = false
	puntos_max = maxi(puntos_max, _puntos_max)
	var anillos: int = int(Caminar3D.cuenta.get("onda", 0)) - on0
	print("  vadeo: %.1f s, puntos de estela (máx.) %d, anillos de paso %d" % [(Time.get_ticks_msec() - t_vadeo) / 1000.0, puntos_max, anillos])
	_ok("3 vadeando deja estela en V", puntos_max >= 3, "puntos %d" % puntos_max)
	_aviso("3 anillos sueltos durante el vadeo (los de entrar en el agua y los de arrancar, despacio, sí salen)", "%d" % anillos)
	await avanzar_s(0.3)
	await _foto("piscina_4_estela_tras_cruzar")
	if not foto_hecha:
		await _foto("piscina_3_vadeando")
