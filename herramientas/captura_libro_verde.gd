extends "res://herramientas/escenario_base.gd"
## CAPTURAS DEL LIBRO VERDE (30/11, Pablo: «mete en el kit el grimorio nv 1»): el grimorio de nivel 1 que llevan los kits de demo. CON ventana:
##   godot --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/captura_libro_verde.gd -- <carpeta> [<escena>]
## 1) la jugadora de espaldas con el libro azul (antes) a la izquierda y el verde (ahora) a la derecha; 2) un nivel con kit de demo: la vista de juego y el libro NUEVO
## (verde, abierto con la T): vacío con el núcleo elegido (hoja Sellos), con fuego y un hueco elegido (hoja Glifos), a medio dibujar un glifo, y con fuego + flecha.

const ESCENA: String = "res://escenas/PruebaPtNuevos1.tscn"
const VISTAS: Array = [["espalda", 180.0], ["tres_cuartos_atras", 140.0]]

var _dir: String = ""


func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/libro_verde_2026-11-30")
	var escena: String = args[1] if args.size() > 1 else ESCENA
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	await _retrato()
	kit_de_pruebas = false          # el kit REAL de la escena (de demo), no el de pruebas
	await cargar(escena, false)
	_ok("1 el nivel monta el grimorio de nivel 1", Equipo3D.nivel_grimorio == 1, "nivel %d, kit %s" % [Equipo3D.nivel_grimorio, str(maqueta.get("kit"))])
	await avanzar(20)
	await foto("03_juego_libro_al_cinto")
	lanzador.select_page(0)
	lanzador.clear_sequence()
	# 30/11: el libro que abre la T en los niveles de demo es el NUEVO (`LibroRojo`, verde): se abre con la tecla de verdad.
	_tecla(KEY_T, true)
	await avanzar(2)
	_tecla(KEY_T, false)
	await avanzar(10)
	var lr: LibroRojo = lanzador.libro_rojo
	_ok("2 la T abre el libro nuevo verde", lr != null and lr.abierto and lr.estilo == "verde")
	lr.elegir_destino("nucleo")
	await avanzar(4)
	await foto("04_libro_verde_vacio_nucleo_hoja_sellos")
	_escribir(lr, "fuego")
	await avanzar(24)
	lr.elegir_destino("hueco:0")
	await avanzar(4)
	await foto("05_fuego_escrito_hueco_elegido_hoja_glifos")
	var flecha: Array = _trazos(lr, "flecha")
	var medio := PackedVector2Array()
	for j in range(int((flecha[0] as PackedVector2Array).size() * 0.6)):
		medio.append(flecha[0][j])
	lr._trazos = [medio]
	await avanzar(4)
	await foto("06_glifo_a_medio_dibujar")
	lr._trazos.clear()
	lr.cerrar_gesto(flecha)
	await avanzar(24)
	await foto("07_fuego_y_flecha_escritos")
	lr.elegir_destino("nucleo")
	lr._pulsar("tabc:glifos")
	await avanzar(4)
	await foto("08_cuaderno_abierto_por_glifos")
	lr._pulsar("cerrar_cuaderno")
	lr.cerrar()


## Los trazos de un símbolo como los dibujaría la jugadora, en la zona de trazado del libro.
func _trazos(lr: LibroRojo, nombre: String, escala: float = 120.0) -> Array:
	var c: Vector2 = lr.zona_trazado()["centro"]
	var salida: Array = []
	for poli in LibroRojo.polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(c + (q as Vector2) * escala)
		var denso := PackedVector2Array([pts[0]])
		for j in range(1, pts.size()):
			for k in range(1, 9):
				denso.append(pts[j - 1].lerp(pts[j], float(k) / 8.0))
		salida.append(denso)
	return salida


func _escribir(lr: LibroRojo, nombre: String) -> void:
	lr.cerrar_gesto(_trazos(lr, nombre))


## Dos jugadoras de espaldas sobre un fondo liso: la del libro azul (nivel 2, el de antes) y la del verde (nivel 1).
func _retrato() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.81, 0.91, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.1
	raiz.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	raiz.add_child(cam)
	cam.current = true
	var pjs: Array = []
	for i in 2:
		Equipo3D.nivel_grimorio = 2 if i == 0 else 1
		var pj := Pj3D.new()
		pj.position = Vector3((float(i) - 0.5) * 0.8, 0, 0)
		raiz.add_child(pj)
		pj.cargar("jugadora_base")
		pj.set_alto(1.0)
		pjs.append(pj)
	await avanzar(20)
	var dir := Vector3(0.0, -sin(deg_to_rad(8.0)), -cos(deg_to_rad(8.0)))
	cam.size = 1.3
	cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(0, 0.5, 0) - dir * 20.0)
	for n in VISTAS.size():
		for pj in pjs:
			(pj as Node3D).rotation_degrees.y = float(VISTAS[n][1])
		await avanzar(4)
		await foto("0%d_azul_antes_verde_ahora_%s" % [n + 1, VISTAS[n][0]])
	raiz.free()
	await avanzar(2)
