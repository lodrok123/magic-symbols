extends SceneTree
## 11/12 · Fotos de las cinco plantas de la Torre Verde con la cámara del interior, tal como se ven jugando (HUD incluido). Necesita ventana:
##   E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_torre_plantas.gd
## Partida con la admisión y el uniforme recogido (se ven Marimanta en el aula y los cofres). Dos fotos por planta: Mid en la llegada
## de la escalera y Mid en el centro de la sala.

const DIR := "res://docs/capturas/revision_torre_2026-12-11"
## `-- <sufijo>` se añade al nombre de cada foto (p. ej. `_madera` para comparar con las de antes).
var _sufijo := ""


func _foto(nombre: String) -> void:
	for i in 60:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + "/" + nombre + _sufijo + ".png"))
	print("foto ", nombre)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_sufijo = String(args[0])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1280, 720)
	Flags.nuevo()
	Misiones.nuevo()
	var escena: Node = (load("res://escenas/PruebaMonteSumicio.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	for i in 90:
		await process_frame
	var v: Node = escena.get_node("Visita")
	var maq: Node = escena.get_node("Maqueta")
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	v._fase = v.Fase.LIBRE
	v._entrar(maq.torre, true)
	var sala: Node = v._interior
	await _foto("p0_entrada")
	for n in range(5):
		sala.ir_a_planta(n)
		var centro: Vector3 = sala.global_position
		var llegada: Vector3 = sala.llegada(1) if n > 0 else centro + Vector3(0, 0, 2.3)
		v._colocar_mid(llegada, Vector3.FORWARD)
		await _foto("p%d_llegada" % n)
		# 12/12 (B4): el centro es ahora el hueco de la torre. Mid se pone delante de él (norte) y en la mitad sur de la sala;
		# la cámara la sigue (B5).
		v._colocar_mid(centro + Vector3(0, 0, -1.6), Vector3.FORWARD)
		await _foto("p%d_norte" % n)
		v._colocar_mid(centro + Vector3(1.8, 0, 3.4), Vector3.FORWARD)
		await _foto("p%d_sur" % n)
	print("camara: ", sala.camara.global_position, " fov ", sala.camara.fov, " ortho=", sala.camara.projection == Camera3D.PROJECTION_ORTHOGONAL)
	quit()
