extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Fotos del puente levadizo de dos cuerdas en el prototipo de Terra Fina (sala «El puente de las dos cuerdas», piezas cats7). CON VENTANA.
##   godot --path . --resolution 1600x900 -s res://herramientas/captura_puente_levadizo_proto.gd
## Deja output/puente_levadizo_proto/{0_levantado,1_una_cuerda,2_tendido}.jpg


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(ruta), 0.9)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	await cargar("res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn", false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	Repertoire.unlock_sigil("flecha")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/puente_levadizo_proto"))
	var puzles := maqueta.get_node("Puzles") as Puzle3D
	var a := puzles.nodo("cats7_ca") as Node3D
	var b := puzles.nodo("cats7_cb") as Node3D
	colocar_jugador(Vector2i(32, 95))
	await avanzar_s(2.5)
	await _foto("res://output/puente_levadizo_proto/0_levantado.jpg")
	lanzar_a_celda("fuego", ["flecha"], Terreno3D.celda_de(a.global_position), Vector2i(Terreno3D.celda_de(a.global_position).x, 94))
	await avanzar_s(3.0)
	await _foto("res://output/puente_levadizo_proto/1_una_cuerda.jpg")
	lanzar_a_celda("fuego", ["flecha"], Terreno3D.celda_de(b.global_position), Vector2i(Terreno3D.celda_de(b.global_position).x, 94))
	await avanzar_s(4.0)
	print("@@PUENTE tendido: ", Flags.i().tiene("cuevaterrafinaprototipo01.cats7.puente"), " · cuerdas: ", a.get("rota"), " ", b.get("rota"))
	colocar_jugador(Vector2i(32, 95))
	await avanzar_s(1.5)
	await _foto("res://output/puente_levadizo_proto/2_tendido.jpg")
