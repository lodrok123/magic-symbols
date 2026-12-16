extends "res://herramientas/escenario_base.gd"
## ¿Siguen puestas TODAS las capas del acabado de bosque (V1–V10) con el juego en marcha?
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
	_ok("V10 desenfoque de la cámara del acabado (%s)" % donde, m._camara.attributes == a.diorama.lente)
	_ok("V10 color, contraste y viñeta del acabado (%s)" % donde, a.diorama.visible)
	_ok("V10 sin tilt-shift encima (%s)" % donde, m._tilt == null or not m._tilt.encendido)
