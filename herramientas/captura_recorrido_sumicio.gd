extends SceneTree
## 11/12 · Revisión de Monte Sumicio: fotos con la CÁMARA DEL JUEGO (la que sigue a Mid) en varios puntos del recorrido.
## Necesita ventana:
##   E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_recorrido_sumicio.gd

const DIR := "res://docs/capturas/revision_sumicio_2026-12-11"


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var escena: Node = (load("res://escenas/PruebaMonteSumicio.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	for i in 90:
		await process_frame
	var maq := escena.get_node("Maqueta")
	var mid: Jugador3D = null
	for n in escena.get_children():
		if n is Jugador3D:
			mid = n
	var ini: Vector3 = maq.inicio.global_position
	var gua: Vector3 = maq.guardia.global_position
	var tor: Vector3 = maq.torre.global_position
	var casas: Array = maq.casas()
	var puntos := {
		"01_inicio_fraga": ini,
		"02_subida_tercio": ini.lerp(gua, 0.33),
		"03_subida_dos_tercios": ini.lerp(gua, 0.66),
		"04_porton": gua + Vector3(0, 0, 1.5),
		"05_plaza": gua.lerp(tor, 0.5),
		"06_ante_torre": tor + Vector3(0, 0, 4.0),
		"07_detras_torre": tor + Vector3(0, 0, -5.0),
	}
	for i in casas.size():
		puntos["08_casa_%d" % i] = (casas[i] as Node3D).global_position + Vector3(0, 0, 2.5)
	print("inicio ", ini, " guardia ", gua, " torre ", tor)
	for nombre in puntos:
		var p: Vector3 = puntos[nombre]
		p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
		mid.position = p
		mid.pj.position = p
		mid.vy = 0.0
		for i in 40:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(DIR + "/" + nombre + ".png"))
		print("foto ", nombre, " en ", p)
	quit()
