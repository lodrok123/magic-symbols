extends "res://herramientas/captura_salas_montados.gd"
## 25/12/2026 · Fotos de GondCerrojos en sus ESTADOS (cerrado, a medias, suelto). NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_cerrojos.gd      → docs/conceptos/gondemunde_cerrojos/estados/

func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	kit_de_pruebas = true
	DIR = "res://docs/conceptos/gondemunde_cerrojos/estados"
	root.get_window().size = Vector2i(1280, 720)
	await cargar("res://escenas/PruebaGondCerrojos.tscn", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	await _en(Vector2i(6, 10), "1_lenguas_cerradas")
	pz.pieza("cat1_la").nodo.set("blanda", 6.8)
	pz.pieza("cat1_la").nodo.call("_poner_suelta", true)
	await avanzar_s(0.8)
	await _foto_normal("%s/2_pez_blanda.jpg" % DIR)
	await avanzar_s(7.0)
	pz.pieza("cat1_lb").nodo.call("_anadir", 0.9)
	await avanzar_s(0.5)
	await _foto_normal("%s/3a_cuenco_a_medias.jpg" % DIR)
	pz.pieza("cat1_lb").nodo.call("_anadir", 2.9)
	await avanzar_s(0.8)
	await _foto_normal("%s/3_cuenco_lleno.jpg" % DIR)
	await _en(Vector2i(32, 11), "4_tablas_enteras")
	pz.pieza("cat3_tb").nodo.call("_danar", 0.8)
	await avanzar_s(0.6)
	await _foto_normal("%s/5_tablas_vencidas.jpg" % DIR)
	await _en(Vector2i(47, 11), "6_maestro")
	await _en(Vector2i(19, 10), "7_pozo")
	quit(0)


func _en(c: Vector2i, nombre: String) -> void:
	colocar_jugador(c)
	await avanzar_s(3.0)
	_ocultar_paneles()
	await _foto_normal("%s/%s.jpg" % [DIR, nombre])
