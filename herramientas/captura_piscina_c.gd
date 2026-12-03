extends "res://herramientas/escenario_base.gd"
## ACABADO C EN AGUA SOMERA (3/12/2026): PruebaPiscina (0,2 u, donde la lámina somera sí se dibuja), A frente a C con la jugadora dentro.
## En PruebaAguaReferencia la piscina de 0,20 u no se dibuja (ni A, ni B, ni C): ver docs/REVISION_AGUA_JUGABLE_2026-12-03.md.
##   godot --path . --script res://herramientas/captura_piscina_c.gd -- <carpeta>
const ModeloRef = preload("res://laboratorios/agua_efecto_referencia/modelo.gd")
const AguaJugable = preload("res://laboratorios/agua_efecto_referencia/agua_jugable.gd")

var _dir: String = ""


func _foto(nombre: String) -> void:
	await avanzar(4)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))


func _poner_c(r: AguaRender3D, si: bool) -> void:
	r.ajustar("c_activo", 1.0 if si else 0.0)
	r.ajustar("c_micro_a", ModeloRef.crear_normal(7541, 256))
	r.ajustar("c_micro_b", ModeloRef.crear_normal(3197, 256))
	r.ajustar("filtro_espec", AguaJugable.C_ESPEC if si else AguaRender3D.FILTRO_ESPECULAR)
	r.ajustar("destello_fuerza", AguaJugable.C_DESTELLOS if si else 1.0)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_piscina_c")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1280, 720)
	await cargar("res://escenas/PruebaPiscina.tscn", false)
	var sim: AguaSim3D = Terreno3D.agua_sim
	for y in range(4, 8):
		for x in range(6, 10):
			sim.llenar_casilla(Vector2i(x, y), sim.superficie_en(Terreno3D.centro_de(Vector2i(x, y), 0.0)) + 0.2)
	await avanzar_s(2.0)
	colocar_jugador(Vector2i(7, 7))
	await avanzar_s(1.0)
	var r: AguaRender3D = maqueta.get("_agua_render")
	for modo in ["A", "C"]:
		_poner_c(r, modo == "C")
		for f in 2:
			await _foto("somera_%s_f%d" % [modo, f])
			await avanzar_s(0.4)
	_ok("1 la piscina tiene ~0,2 u", absf(sim.profundidad_casilla(Vector2i(7, 5)) - 0.2) < 0.05, "%.3f" % sim.profundidad_casilla(Vector2i(7, 5)))
