extends "res://herramientas/escenario_base.gd"
## CAPTURAS DEL GAMEFEEL DEL LIBRO (29/12/2026, «elegir mirando»): la tinta, el color de los sellos, el relleno automático y las pestañas con más de cuatro páginas. CON ventana:
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_libro_gamefeel.gd -- <carpeta>
## (sin tarjeta gráfica: xvfb-run -a godot --rendering-driver opengl3 …). Los trazos son de «mano»: lentos en las esquinas, rápidos en los tramos y con algo de temblor,
## para que se vea lo que hace la tinta con un ratón de verdad y no con una plantilla perfecta. Con `-- <carpeta> antes` apaga los interruptores nuevos (el libro del 28/12).

const ESCENA: String = "res://escenas/PruebaPtNuevos1.tscn"
const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
var _dir: String = ""
var _rng := RandomNumberGenerator.new()


## Sin tarjeta gráfica casi todo el tiempo se va en pintar fotogramas que nadie guarda: mientras se espera no se pinta (`_espera`) y antes de cada foto se pintan cinco.
## Necesita `--fixed-fps`. Si el libro llegara a usar partículas de GPU o TIME de shader, quitar el interruptor: solo avanzan en los fotogramas pintados.
func _espera(fotogramas: int) -> void:
	RenderingServer.render_loop_enabled = false
	await avanzar(fotogramas)
	RenderingServer.render_loop_enabled = true


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("CAPTURA ", nombre)


## Un gesto como lo deja una mano: pasos de 4 px junto a las esquinas y de hasta 26 px en mitad de cada tramo, con ±1,3 px de temblor.
func _mano(lr: LibroRojo, nombre: String, escala: float = 150.0) -> Array:
	var c: Vector2 = lr.zona_trazado()["centro"]
	var salida: Array = []
	for poli in LibroRojo.polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(c + (q as Vector2) * escala)
		var t := PackedVector2Array([pts[0]])
		for j in range(1, pts.size()):
			var largo: float = pts[j - 1].distance_to(pts[j])
			var s: float = 0.0
			while s < largo:
				var k: float = s / largo
				s += lerpf(4.0, 26.0, sin(PI * k))
				var q2: Vector2 = pts[j - 1].lerp(pts[j], minf(s / largo, 1.0))
				if s < largo:
					q2 += Vector2(_rng.randf_range(-1.3, 1.3), _rng.randf_range(-1.3, 1.3))
				t.append(q2)
		salida.append(t)
	return salida


## Deja `gesto` dibujado en la página (con `hasta` < 1, el último trazo a medias), con una `TintaViva` por trazo como si se hubiera hecho con el ratón.
func _poner(lr: LibroRojo, gesto: Array, hasta: float = 1.0) -> void:
	lr._trazos.clear()
	lr._tintas.clear()
	lr._trazo = PackedVector2Array()
	lr._dibujando = false
	for i in range(gesto.size()):
		var t: PackedVector2Array = gesto[i]
		var entero: bool = i < gesto.size() - 1 or hasta >= 1.0
		if not entero:
			t = t.slice(0, maxi(int(float(t.size()) * hasta), 2))
		var tinta := TintaViva.new()
		var hora: float = lr._reloj - (1.0 if i < gesto.size() - 1 else 0.0)
		for j in range(t.size()):
			tinta.punto(t[j].distance_to(t[maxi(j - 1, 0)]) * 30.0, hora)
		if entero:
			tinta.levantar()
			lr._trazos.append(t)
			lr._tintas.append(tinta)
		else:
			lr._trazo = t
			lr._tinta = tinta
			lr._pluma_pos = t[t.size() - 1]
			lr._pluma_pos_prev = lr._pluma_pos
			lr._dibujando = true


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://docs/capturas/libro_gamefeel_2026-12-29")
	var antes: bool = args.size() > 1 and args[1] == "antes"
	DirAccess.make_dir_recursive_absolute(_dir)
	_rng.seed = 29122026
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)
	kit_de_pruebas = false
	RenderingServer.render_loop_enabled = false       # la carga del nivel (40 s de render por software) no se mira
	await cargar(ESCENA, false)
	RenderingServer.render_loop_enabled = true
	if antes:
		TintaViva.TRAZO_BONITO = false
		LibroRojo.COLOR_ELEMENTO = false
		LibroRojo.RELLENO_INTELIGENTE = false
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_tecla(KEY_T, true)
	await avanzar(2)
	_tecla(KEY_T, false)
	await avanzar(10)
	var lr: LibroRojo = lanzador.libro_rojo
	_ok("la T abre el libro verde", lr != null and lr.abierto)
	if lr == null:
		return
	await foto("01_pagina_vacia")
	# El sello a medio dibujar y entero (aquí ya toma la tinta del elemento).
	var fuego: Array = _mano(lr, "fuego")
	_poner(lr, fuego, 0.55)
	await avanzar(3)
	await foto("02_sello_a_medio_dibujar")
	_poner(lr, fuego)
	lr._cuenta = 0.0
	await avanzar(8)
	await foto("03_sello_dibujado_tinta_del_elemento")
	lr.cerrar_gesto()
	await avanzar(4)
	await foto("04_vuelo_al_nucleo")
	await _espera(12)
	await foto("05_la_tinta_escribe_el_sello")
	await _espera(30)
	await foto("06_sello_escrito_destino_en_el_primer_hueco")
	# Un glifo (tinta negra), a medias y entero; después otros dos seguidos sin tocar ningún hueco.
	var flecha: Array = _mano(lr, "flecha")
	_poner(lr, flecha, 0.6)
	await avanzar(3)
	await foto("07_glifo_a_medio_dibujar")
	_poner(lr, flecha)
	lr.cerrar_gesto()
	await _espera(40)
	_poner(lr, _mano(lr, "rebote"))
	await avanzar(3)
	await foto("08_segundo_glifo_dibujado")
	lr.cerrar_gesto()
	await avanzar(5)
	await foto("09_vuelo_al_hueco")
	await _espera(40)
	await foto("10_sello_y_dos_glifos_sin_pulsar_huecos")
	# Borrar un glifo.
	lr.borrar_glifo(0)
	await avanzar(3)
	await foto("11_glifo_borrandose")
	await _espera(20)
	# Un rechazo (para ver que el destello rojo sigue).
	var garabato := PackedVector2Array()
	var cz: Vector2 = lr.zona_trazado()["centro"]
	for i in range(40):
		garabato.append(cz + Vector2(cos(float(i) * 0.5), sin(float(i) * 0.83)) * (30.0 + 2.5 * float(i)))
	lr._trazos = [garabato]
	lr.cerrar_gesto()
	await avanzar(3)
	await foto("12_rechazo")
	lr._trazos.clear()
	lr._trazo_rechazado = false
	lr.aviso = ""
	# Todos los sellos: las seis tintas en las notas y en las pestañas, con diez páginas (capítulos).
	lr.modo_demo = false
	Lanzador3D.aplicar_progresion("todo")
	Repertoire.max_pages = 10
	var sellos: Array = LibroRojo.FAMILIA_SELLOS
	for i in range(sellos.size()):
		lr.ir_a_pagina(i)
		lr.elegir_destino("nucleo")
		lr.cerrar_gesto(_mano(lr, String(sellos[i])))
		await _espera(26)
		if i < 4:
			await foto("13_sello_%s" % String(sellos[i]))
	lr.ir_a_pagina(4)
	lr.elegir_destino("nucleo")
	await avanzar(4)
	await foto("14_diez_paginas_capitulo_2_y_notas_de_sellos")
	lr.ir_a_pagina(1)
	lr.elegir_destino("nucleo")
	await avanzar(4)
	await foto("15_capitulo_1_pestanas_con_color")
	lr.abrir_cuaderno("fuego", "sellos")
	await _espera(20)
	await foto("16_cuaderno_sellos")
	lr.catalogo_abierto = false
	_tecla(KEY_ESCAPE, true)
	await avanzar(2)
	_tecla(KEY_ESCAPE, false)
	lanzador.select_page(5)
	await _espera(20)
	await foto("17_hud_capitulo_2")
