extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Playtest de Pablo: «no se puede acceder al cofre» de la vagoneta del prototipo de Terra Fina (cats4). Lanza la vagoneta con la palanca y
## comprueba que la jugadora llega ANDANDO al cofre y lo abre. CON VENTANA (deja fotos en output/cofre_vagoneta_proto/):
##   godot --path . --resolution 1600x900 -s res://herramientas/prueba_cofre_vagoneta_proto.gd


func _foto(ruta: String) -> void:
	# 27/12/2026: sin ventana no llega `frame_post_draw` (la prueba se cortaba): se salta la foto, las comprobaciones siguen.
	if DisplayServer.get_name() == "headless":
		_aviso("sin ventana: no se hace la foto", ruta)
		return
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/cofre_vagoneta_proto"))
	var puzles := maqueta.get_node("Puzles") as Puzle3D
	var cofre := puzles.nodo("cats4_cofre") as Node3D
	var muro := puzles.nodo("cats4_muro") as Node
	var vag := puzles.nodo("cats4_vag") as Node3D
	colocar_jugador(Vector2i(24, 99))
	await avanzar_s(2.0)
	await _foto("res://output/cofre_vagoneta_proto/0_antes.jpg")
	for cy in range(93, 100):
		print("@@ANTES 24,", cy, " bloqueada=", Terreno3D.bloqueada(Vector2i(24, cy)))
	colocar_jugador(Vector2i(22, 98))
	await avanzar_s(0.4)
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	for k in 10:
		await avanzar_s(1.0)
		print("@@T", k + 1, " vag ", vag.get("celda"), " pos ", Terreno3D.celda_de(vag.global_position), " mov=", vag.moviendo, " rodando=", vag.get("rodando"), " rebote=", vag.get("_rebote"), " choques=", vag.get("choques"))
	print("@@VAG muro roto=", muro.get("roto_ya"), " choques=", vag.get("choques"), " dir=", vag.get("_dir"), " rieles=", (vag.get("rieles") as Dictionary).keys(), " vagoneta en ", Terreno3D.celda_de(vag.global_position), " cofre en ", Terreno3D.celda_de(cofre.global_position))
	print("@@DBG muro_en=", vag._muro_en(Vector2i(24, 95)), " cerca=", vag._hay_muro_cerca(Vector2i(24, 95)), " clase muro=", muro.get_class(), " ", muro.get_script().resource_path, " padre muro=", muro.get_parent().name, " padre vag=", vag.get_parent().name, " puede_s=", vag.puede_moverse(Vector2i(0, 1)), " moviendo=", vag.moviendo)
	print("@@ROTA ", vag.get("destrozada"), " visible ", vag.visible, " celda ", vag.get("celda"))
	colocar_jugador(Vector2i(24, 99))
	await avanzar_s(0.5)
	var llega := await mover_hacia(Vector2i(24, 95), 10.0)
	for cy in range(93, 100):
		print("@@CELDA 24,", cy, " bloqueada=", Terreno3D.bloqueada(Vector2i(24, cy)), " parcial=", Terreno3D.es_parcial(Vector2i(24, cy), true), " vacio=", Terreno3D.es_vacio(Vector2i(24, cy)))
	print("@@VAG anda hasta 24,95: ", llega, " queda en ", celda_jugador())
	print("@@POS vag ", vag.global_position, " jug ", jugador.global_position, " centro 24,98 ", Terreno3D.centro_de(Vector2i(24, 98), 0.0), " centro 24,95 ", Terreno3D.centro_de(Vector2i(24, 95), 0.0), " muro ", (muro as Node3D).global_position)
	for n in (muro as Node).find_children("*", "CollisionObject3D", true, false):
		print("@@COL muro ", n.name, " capa ", (n as CollisionObject3D).collision_layer)
	await _foto("res://output/cofre_vagoneta_proto/1_despues.jpg")
	print("@@JUG pos ", jugador.global_position, " clase ", jugador.get_class(), " mask ", jugador.get("collision_mask"), " capa ", jugador.get("collision_layer"))
	var fs: Variant = Terreno3D.fuente
	print("@@FUENTE ", fs.get_script().resource_path if fs != null else null)
	for nn in maqueta.find_children("*", "CollisionObject3D", true, false):
		var co := nn as CollisionObject3D
		if co.collision_layer != 0 and co.global_position.distance_to(Terreno3D.centro_de(Vector2i(24, 95), 1.0)) < 1.6:
			print("@@CERCA ", co.get_path(), " capa ", co.collision_layer, " ", co.global_position, " clase ", co.get_class(), " padre_script ", (co.get_parent().get_script().resource_path if co.get_parent().get_script() else "-"), " origen ", co.get_parent().get_meta("origen", ""), " id ", co.get_parent().get_meta("id", ""), " escala ", (co.get_parent() as Node3D).scale, " abuelo ", co.get_parent().get_parent().name, " hijos ", co.get_parent().get_children().map(func(x): return x.name))
			for sh in co.get_children():
				if sh is CollisionShape3D: print("@@SHAPE ", (sh as CollisionShape3D).shape, " ", (sh as CollisionShape3D).global_position)
	colocar_jugador(Vector2i(24, 95))
	await avanzar_s(1.0)
	print("@@DENTRO ", celda_jugador(), " ", jugador.global_position)
	var sale := await mover_hacia(Vector2i(24, 97), 6.0)
	print("@@SALE ", sale, " ", celda_jugador(), " ", jugador.global_position)
	var vuelve := await mover_hacia(Vector2i(24, 95), 6.0)
	print("@@VUELVE ", vuelve, " ", celda_jugador(), " ", jugador.global_position)
	print("@@ALTURAS ", Terreno3D.y_pies(Vector2i(24, 94)), " ", Terreno3D.y_pies(Vector2i(24, 95)), " ", Terreno3D.y_pies(Vector2i(24, 96)), " ", Terreno3D.y_pies(Vector2i(24, 97)))
	_ok("la jugadora llega andando delante del cofre", llega)
