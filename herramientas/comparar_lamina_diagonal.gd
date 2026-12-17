extends "res://herramientas/escenario_base.gd"
## Franja de arena «deformada» de Bosque_01 (Pablo, 17/12): la lámina del atlas de juntas (joints_atlas.png) se cizalla en rayas donde la frontera
## va en diagonal (u = x o z, mezclados). Compara, en el MISMO arranque y en pausa: actual · A sin lámina · B lámina solo en fronteras rectas.
## Sin --headless. Salida: output/charco_pintado/lamina_<vista>_<variante>.png

const DIR := "res://output/charco_pintado/"
const VISTAS := [["ribera", Vector2i(8, 5)], ["claro", Vector2i(13, 3)], ["entrada", Vector2i(2, 19)], ["linde", Vector2i(9, 5)]]

func _escenario() -> void:
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/Bosque01Pintado.tscn", true)
	var p = maqueta.get_node("Pintura")
	for i in 400:
		if p.listo:
			break
		await avanzar(1)
	p.poner(0)
	var mat: ShaderMaterial = maqueta.get("_mat_suelo")
	var original: Shader = mat.shader
	var recta := Shader.new()
	var viejo := "	return tx.a * step(1.0, ypx) * step(ypx, 127.0);"
	_ok("hay el retorno de lamina_tira", original.code.contains(viejo))
	recta.code = original.code.replace(viejo,
		"	float recta = smoothstep(0.25, 0.6, abs(abs(dir.x) - abs(dir.y)));   // 1 en fronteras rectas, 0 en diagonales\n" +
		"	return tx.a * step(1.0, ypx) * step(ypx, 127.0) * recta;")
	for v in VISTAS:
		colocar_jugador(v[1])
		maqueta._camara_salto = true
		await avanzar(60)
		Engine.time_scale = 0.0
		mat.shader = original
		mat.set_shader_parameter("joints_lamina", 1.0)
		await avanzar(4)
		root.get_texture().get_image().save_png(DIR + "lamina_%s_actual.png" % v[0])
		mat.set_shader_parameter("joints_lamina", 0.0)
		await avanzar(4)
		root.get_texture().get_image().save_png(DIR + "lamina_%s_a.png" % v[0])
		mat.set_shader_parameter("joints_lamina", 1.0)
		mat.shader = recta
		await avanzar(8)
		root.get_texture().get_image().save_png(DIR + "lamina_%s_b.png" % v[0])
		mat.shader = original
		Engine.time_scale = 1.0
	_ok("fotos hechas", true)
