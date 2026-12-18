extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · ¿CAMBIA LA FLECHA DE FUEGO CON LOS RECURSOS SUJETOS? (Pablo: «¿por qué ha cambiado el vfx de la flecha de fuego a una versión
## antigua?»). Lanza fuego + flecha y saca fotos en vuelo; con `sin_sujetar` se salta `VfxToyJuego._sujetar_recursos` para comparar. CON VENTANA.
##   godot --path . --resolution 1600x900 -s res://herramientas/captura_flecha_fuego.gd -- [sin_sujetar]
## Deja output/flecha_fuego/<modo>_<n>.jpg e imprime qué nodos dibujan la flecha (`@@FLECHA`).


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(ruta), 0.88)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var modo: String = "sin_sujetar" if a.has("sin_sujetar") else "sujetando"
	if modo == "sin_sujetar":
		for el in VfxToyJuego.ELEMENTOS:
			VfxToyJuego._sujetos_de[el] = true
	root.size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	await avanzar_s(2.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/flecha_fuego"))
	var antes: Dictionary = {}
	for n in maqueta.find_children("*", "", true, false):
		antes[n.get_instance_id()] = true
	print("@@FLECHA %s · lanza: %s" % [modo, str(lanzar("fuego", ["flecha"], Vector3(-1, 0, 0)))])
	for i in 6:
		await avanzar(6)
		await _foto("res://output/flecha_fuego/%s_%d.jpg" % [modo, i])
		if i == 1:
			var vt: Node = maqueta.find_child("VfxToyJuego", true, false)
			print("@@FLECHA %s · VfxToyJuego: %s · creados %s · vivos %s" % [modo, str(vt != null), str(vt.get("creados")) if vt else "-", str(vt.call("vivos")) if vt else "-"])
			for t in maqueta.find_children("*", "FuegoToy", true, false):
				print("@@FLECHA %s · FuegoToy %s figura %s viaja %s visible %s" % [modo, t.get_path(), str(t.get("figura")), str(t.get("viaja")), str(t.is_visible_in_tree())])
			var nuevos: Dictionary = {}
			for n in maqueta.find_children("*", "", true, false):
				if not antes.has(n.get_instance_id()) and n.get_parent() != null and antes.has(n.get_parent().get_instance_id()):
					var s: Script = n.get_script()
					var k: String = "%s (%s)" % [n.get_class(), s.resource_path.get_file() if s != null else "-"]
					nuevos[k] = int(nuevos.get(k, 0)) + 1
			for k in nuevos:
				print("@@FLECHA %s · nodo nuevo: %s × %d" % [modo, k, nuevos[k]])
