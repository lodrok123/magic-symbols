extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · FONDO CON IMÁGENES EN TODOS LOS BOSQUES (Pablo: «enciende el fondo con imágenes en todos los bosques»). Carga un nivel, cuenta los
## árboles del fondo que son modelo y los que son imagen, y mide el tiempo medio y el peor fotograma con el fondo de imágenes y sin él (el mismo
## fondo rehecho con `fondo_imagenes = false`). Deja una foto de cada modo. CON VENTANA.
##   godot --path . --resolution 1600x900 -s res://herramientas/censo_fondo_imagenes.gd -- <escena.tscn>
## Líneas `@@FONDO`.

const ARTE := preload("res://presentacion/arte_bosque.gd")
const MEDIR_S: float = 3.0


func _contar() -> Vector2i:
	var fondo: Node = maqueta.get_node_or_null("ArteFondoBosque")
	var r := Vector2i.ZERO
	if fondo == null:
		return r
	for n in fondo.get_children():
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			if String(n.name).begins_with("Imagenes_"):
				r.y += (n as MultiMeshInstance3D).multimesh.instance_count
			else:
				r.x += (n as MultiMeshInstance3D).multimesh.instance_count
	return r


func _medir() -> Vector2:
	await avanzar(30)
	var suma: float = 0.0
	var peor: float = 0.0
	var n: int = 0
	var t: int = Time.get_ticks_usec()
	var fin: int = Time.get_ticks_msec() + int(MEDIR_S * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		var ms: float = float(ahora - t) / 1000.0
		t = ahora
		suma += ms
		peor = maxf(peor, ms)
		n += 1
	return Vector2(suma / maxf(1.0, float(n)), peor)


func _foto_normal(ruta: String) -> void:
	await avanzar(4)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(ruta), 0.88)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var escena: String = a[0] if a.size() > 0 else "res://escenas/PruebaBosquePiloto01.tscn"
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(escena, false, 4800)
	if maqueta == null:
		print("@@FONDO %s · no carga" % escena)
		return
	if jugador != null:
		jugador.set("vida", 9999.0)
	await avanzar_s(2.0)
	var nombre: String = escena.get_file().get_basename()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/fondo_imagenes"))
	var c: Vector2i = _contar()
	print("@@FONDO %s · interruptor del nivel: %s · de serie: %d de modelo, %d de imagen" % [nombre, str(maqueta.get("fondo_imagenes")), c.x, c.y])
	if c == Vector2i.ZERO:
		print("@@FONDO %s · sin fondo de árboles" % nombre)
		return
	var con: Vector2 = await _medir()
	await _foto_normal("res://output/fondo_imagenes/%s_imagenes.jpg" % nombre)
	maqueta.set("fondo_imagenes", false)
	ARTE._montar_fondo(maqueta)
	var c2: Vector2i = _contar()
	var sin: Vector2 = await _medir()
	await _foto_normal("res://output/fondo_imagenes/%s_modelos.jpg" % nombre)
	print("@@FONDO %s · con imágenes %.1f ms de media (peor %.1f) · solo modelos (%d) %.1f ms (peor %.1f)" % [nombre, con.x, con.y, c2.x, sin.x, sin.y])
	_ok("%s: de serie con imágenes" % nombre, c.y > 0)
