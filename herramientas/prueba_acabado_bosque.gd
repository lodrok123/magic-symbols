extends "res://herramientas/escenario_base.gd"
## ¿Siguen puestas TODAS las capas del acabado de bosque (V1–V15) con el juego en marcha?
## Y V14/V15 de verdad: la jugadora anda y lanza, y quedan huellas y marcas que se borran.
## El laboratorio las veía con el juego en pausa; en el juego hay sistemas que reescriben
## el sol, el ambiente, el viento, la cámara o los materiales (luz por zonas, microclima…).
## Pone al jugador en varios sitios, espera unos segundos en cada uno y lo comprueba todo.
##   set MS_MEDIR_NIVEL=BosqueProto01 & godot --path . --script res://herramientas/prueba_acabado_bosque.gd

const NIVELES := {
	"Bosque_01": "res://escenas/PruebaBosque01.tscn",
	"BosqueProto01": "res://escenas/PruebaBosqueProto01.tscn",
	"BosqueProto02": "res://escenas/PruebaBosqueProto02.tscn",
}


func _escenario() -> void:
	root.get_window().size = Vector2i(1280, 720)
	var nombre := OS.get_environment("MS_MEDIR_NIVEL")
	if not NIVELES.has(nombre):
		nombre = "Bosque_01"
	Flags.nuevo()
	Estado.nuevo()
	await cargar(NIVELES[nombre], true)
	await avanzar(20)
	var a: Node = maqueta.get_node_or_null("AcabadoBosque3D")
	_ok("0 hay acabado", a != null and a.listo)
	if a == null or not a.listo:
		return
	var c0 := celda_jugador()
	var sitios := [c0, c0 + Vector2i(10, 0), c0 + Vector2i(0, 10), c0 + Vector2i(10, 10), c0]
	for i in sitios.size():
		colocar_jugador(sitios[i])
		await avanzar_s(6.0)
		_comprobar(a, "sitio %d %s" % [i, sitios[i]])
	await _jugar(a, c0)


## V14/V15 de verdad: la jugadora anda (teclas) y lanza fuego y agua al suelo.
func _jugar(a: Node, c0: Vector2i) -> void:
	colocar_jugador(c0)
	await avanzar_s(13.0)      # que caduquen las marcas de los saltos de sitio
	a.rastros.limpiar()
	var destino := c0 + Vector2i(4, 0)
	await mover_hacia(destino, 8.0)
	await avanzar(2)
	var pisadas := 0
	for i in a.rastros.cuenta:
		if a.rastros.datos.get_pixel(i, 0).a < 0.5:
			pisadas += 1
	_ok("V14 los pasos dejan huellas", pisadas >= 3, "%d huellas" % pisadas)
	_ok("V14 el suelo las lee", int(maqueta._mat_suelo.get_shader_parameter("cantidad_lab")) > 0)
	var hierba_lee := false
	for mat in [maqueta._hierba._mat_matojo, maqueta._hierba._mat_tarjeta]:
		if mat != null and int(mat.get_shader_parameter("cantidad_lab")) > 0:
			hierba_lee = true
	_ok("V14 la hierba se aplasta donde se pisa", hierba_lee)
	var antes: int = a.rastros.cuenta
	var oidos := []
	maqueta.impacto_suelo.connect(func(el, p): oidos.append("%s %s" % [el, p]))
	var lanzados := 0
	# Flechas de fuego y agua contra el suelo, cerca.
	var aqui := celda_jugador()
	for el in ["fuego", "agua"]:
		if lanzar_a_celda(el, ["flecha"], aqui + Vector2i(0, 3 if el == "fuego" else -3), aqui):
			lanzados += 1
		await avanzar_s(2.0)
	print("impactos oídos: ", oidos)
	var tipos := {}
	for i in a.rastros.cuenta:
		var t := int(a.rastros.datos.get_pixel(i, 0).a)
		if t > 0:
			tipos[t] = true
	_ok("V15 el fuego deja marca en el suelo", tipos.has(2), "lanzados %d, marcas %s, impactos %s" % [lanzados, tipos.keys(), oidos.slice(0, 4)])
	if not tipos.has(1):
		_aviso("V15 la flecha de agua no pasa por _al_impactar", "el suelo mojado que deja lo pinta V15 por el estado del suelo")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://herramientas/acabado_v15_juego.png")
	var tras := []
	maqueta.impacto_suelo.connect(func(el, p): tras.append("%s %s" % [el, p]))
	await avanzar_s(13.0)
	print("impactos en los 13 s siguientes: ", tras.size(), " ", tras.slice(0, 6))
	# Un fuego que sigue ardiendo cerca puede seguir marcando: lo que se comprueba es que las
	# huellas de antes ya no cuentan.
	var vivas := 0
	for i in a.rastros.cuenta:
		var marca: Color = a.rastros.datos.get_pixel(i, 0)
		if marca.a < 0.5 and a.rastros.tiempo - marca.b < 12.0:
			vivas += 1
	_ok("V14 las huellas se borran a los 12 s", vivas == 0, "%d vivas, impactos después %d" % [vivas, tras.size()])


func _comprobar(a: Node, donde: String) -> void:
	var m := maqueta
	# V1–V4: suelo y hierba con el shader del acabado y los interruptores puestos.
	var suelo_ok: bool = m._mat_suelo != null and m._mat_suelo.shader.code.contains("lab_mapa") \
		and m._mat_suelo.get_shader_parameter("lab_activo") == Vector3.ONE and m._mat_suelo.get_shader_parameter("lab_v4") == 1.0
	_ok("V1-V4 suelo con el acabado (%s)" % donde, suelo_ok)
	var hierba := 0
	for mat in [m._hierba._mat_matojo, m._hierba._mat_tarjeta]:
		if mat != null and mat.shader.code.contains("lab_mapa") and mat.get_shader_parameter("lab_v3") == Vector3.ONE:
			hierba += 1
	_ok("V1-V3 hierba con el acabado (%s)" % donde, hierba >= 1, "%d materiales" % hierba)
	_ok("V2 cantos junto al agua visibles (%s)" % donde, a.cantos.visible and a.cantos.is_inside_tree())
	_ok("V3 talud sumergido (%s)" % donde, a.talud == null or m._orilla_natural.get_surface_override_material(1) == a.talud)
	_ok("V4 sotobosque visible (%s)" % donde, a.vegetacion.visible and a.vegetacion.get_child_count() > 0)
	# V5–V7: el río sigue usando el material adaptado (el agua podría rehacerlo).
	var rio = m._agua_render
	var agua_ok: bool = rio == null or (a.superficies.has(rio.material_override)
		and rio.material_override.get_shader_parameter("efectos_lab") == Vector3.ONE
		and rio.material_override.get_shader_parameter("capas_v7") == Vector3.ONE)
	_ok("V5/V7 agua con el acabado (%s)" % donde, agua_ok, str(rio.material_override) if rio != null else "")
	_ok("V6 orilla redondeada (%s)" % donde, a.costa_curva == null or m._orilla_natural.mesh == a.costa_curva)
	# V8: luz. El sol y el ambiente los puede reescribir la luz por zonas.
	# 27/12/2026: la corrección cuelga de `frame_pre_draw`, que sin ventana no se emite: se comprueba que está enganchada y se llama a mano.
	_ok("V8 la luz se corrige antes de dibujar (%s)" % donde, a.luz.sol == null or RenderingServer.frame_pre_draw.is_connected(a.luz.seguir))
	if DisplayServer.get_name() == "headless":
		a.luz.seguir()
	var tono_esperado: Color = a.luz.tono.lerp(Color(1.0, 0.94, 0.81), 0.60)
	_ok("V8 sol cálido (%s)" % donde, a.luz.sol == null or m._sol.light_color.is_equal_approx(tono_esperado),
		"%s, esperado %s" % [m._sol.light_color, tono_esperado])
	var env: Environment = m.get_world_3d().environment
	var amb_esperado: Color = a.luz.ambiente.lerp(Color(0.75, 0.85, 1.0), 0.65)
	_ok("V8 sombra ambiental fría (%s)" % donde, env.ambient_light_color.is_equal_approx(amb_esperado),
		"%s, esperado %s" % [env.ambient_light_color, amb_esperado])
	_ok("V8 ambiente un 9 %% más bajo (%s)" % donde, is_equal_approx(env.ambient_light_energy, a.luz.energia * 0.91),
		"%.3f, esperado %.3f" % [env.ambient_light_energy, a.luz.energia * 0.91])
	_ok("V8 la luz entre copas sigue al sol (%s)" % donde, a.luz.sol == null or Vector2(m._sol.global_basis.z.x, m._sol.global_basis.z.z).distance_to(a.luz.direccion * maxf(0.1, m._sol.global_basis.z.y)) < 0.05)
	# V9: viento reforzado, hojas y polen.
	var v: Vector4 = Ocluso3D.viento_global()
	_ok("V9 ráfagas reforzadas (%s)" % donde, absf(v.z - a.brisa.inicial.z * 1.65) < 0.01, "racha %.3f, esperada %.3f" % [v.z, a.brisa.inicial.z * 1.65])
	_ok("V9 hojas y polen visibles (%s)" % donde, a.brisa.hojas.visible and a.brisa.motas.visible)
	# V10: diorama.
	# 27/12/2026: con el estilo pintado (de serie desde el 17/12, d6164f911; `bosque_01_pintado.gd`) la cámara lleva la referencia, sin desenfoque.
	var pintura: Node = m.get_node_or_null("Pintura")
	if pintura != null and pintura.listo and pintura.modo != 0:
		_ok("V10 con el estilo pintado, cámara sin el desenfoque (%s)" % donde, m._camara.attributes == a.diorama.referencia)
	else:
		_ok("V10 desenfoque de la cámara del acabado (%s)" % donde, m._camara.attributes == a.diorama.lente)
	_ok("V10 color, contraste y viñeta del acabado (%s)" % donde, a.diorama.visible)
	_ok("V10 sin tilt-shift encima (%s)" % donde, m._tilt == null or not m._tilt.encendido)
	# V11–V13.
	var copas := 0
	for mat in a.luz.copas:
		if mat.get_shader_parameter("copa_v11") == 1.0 and mat.shader.code.contains("variedad_v11"):
			copas += 1
	_ok("V11 copas con giro y matiz (%s)" % donde, a.luz.copas.is_empty() or copas == a.luz.copas.size(), "%d de %d" % [copas, a.luz.copas.size()])
	_ok("V12 musgo y desgaste en el suelo (%s)" % donde, m._mat_suelo.shader.code.contains("musgo12") and int(m._mat_suelo.get_shader_parameter("etapa_lab")) >= 12)
	_ok("V13 bruma y haces (%s)" % donde, a.diorama.visible and a.diorama.acabado.get_shader_parameter("atmosfera") == 1.0)
