extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · Fotos del nivel PtHechizos: una al llegar a cada prueba y otra con su hechizo principal hecho. CON VENTANA; la carpeta va detrás de `--`:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_pt_hechizos.gd -- salida=C:/carpeta

const ESCENA: String = "res://escenas/PruebaPtHechizos.tscn"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
## Por prueba: [hechizo (0-2), dirección, casilla apuntada o null, segundos hasta la foto]
const PRINCIPAL: Array = [[0, NORTE, null, 1.5], [0, NORTE, Vector2i(8, 64), 1.5], [-1, ESTE, null, 1.5], [2, ESTE, null, 0.8], [0, NORTE, null, 1.2], [0, NORTE, null, 1.2], [1, NORTE, Vector2i(9, 6), 1.5]]

var salida: String = ""


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(salida.path_join(nombre + ".png"))
	print("OK    foto " + nombre)


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salida="):
			salida = a.trim_prefix("salida=")
	if salida == "":
		_ok("falta -- salida=<carpeta>", false)
		return
	DirAccess.make_dir_recursive_absolute(salida)
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1600, 900)
	var guion: GDScript = load("res://escenas/revision_hechizos.gd")
	guion.set("ruta_de_prueba", "user://captura_pt_hechizos.json")
	await cargar(ESCENA)
	var rev: Node = maqueta.get_node_or_null("RevisionHechizos") if maqueta != null else null
	if rev == null:
		return
	while not rev._listo:
		await process_frame
	for i in 7:
		rev.ir_a(i)
		await avanzar_s(2.0)
		var id: String = String(rev.piezas[i]["id"])
		await _foto("%d_%s_llegada" % [i + 1, id])
		var p: Array = PRINCIPAL[i]
		if int(p[0]) < 0:
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 60:
				await process_frame
			await _foto("%d_%s_libro" % [i + 1, id])
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 30:
				await process_frame
			continue
		rev.piezas[i]["demo_sitio"] = [p[2], p[1]]
		_ok("hechizo de %s" % id, rev.demostrar("receta:%d" % int(p[0])))
		await avanzar_s(float(p[3]))
		await _foto("%d_%s_hecho" % [i + 1, id])
		if id == "fila" or id == "pulso":
			if id == "pulso":
				colocar_jugador(Vector2i(9, 23))
			var n: int = lanzador.suelos_vivos().size()
			var t: float = 0.0
			while t < 14.0 and lanzador.suelos_vivos().filter(func(s: GlifoSuelo) -> bool: return not s.disparada).size() >= n:
				await process_frame
				t += 1.0 / 30.0
			await avanzar_s(0.25)
			await _foto("%d_%s_pisada" % [i + 1, id])
		for s in lanzador.suelos_vivos():
			(s as GlifoSuelo).retirar("foto")
