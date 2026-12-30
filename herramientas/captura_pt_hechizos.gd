extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · Fotos del nivel PtHechizos: una al llegar a cada prueba y otra con su hechizo principal hecho. CON VENTANA; la carpeta va detrás de `--`:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_pt_hechizos.gd -- salida=C:/carpeta
## 30/12/2026: `solo=toque_buscar,toque_rebote` (lo filtra la propia revisión) fotografía solo esas. De las dos salas del toque salen la llegada y dos fotos, a los 0,15 s y a los 0,6 s de lanzar.

const ESCENA: String = "res://escenas/PruebaPtHechizos.tscn"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
## Por prueba: [hechizo (0-2), dirección, casilla apuntada o null, segundos hasta la foto]
const PRINCIPAL: Dictionary = {
	"escalera": [0, NORTE, null, 1.5], "cornisa": [0, NORTE, Vector2i(8, 64), 1.5], "libro": [-1, ESTE, null, 1.5], "toque": [2, ESTE, null, 0.8],
	"toque_buscar": [0, NORTE, null, 0.15], "toque_rebote": [1, NORTE, null, 0.15],
	"fila": [0, NORTE, null, 1.2], "pulso": [0, NORTE, null, 1.2], "muro": [1, NORTE, Vector2i(9, 6), 1.5]}
const DOS_FOTOS: PackedStringArray = ["toque_buscar", "toque_rebote"]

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
	for i in rev.piezas.size():
		rev.ir_a(i)
		await avanzar_s(2.0)
		var id: String = String(rev.piezas[i]["id"])
		var n_foto: int = i + 1
		await _foto("%d_%s_llegada" % [n_foto, id])
		var p: Array = PRINCIPAL[id]
		if int(p[0]) < 0:
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 60:
				await process_frame
			await _foto("%d_%s_libro" % [n_foto, id])
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 30:
				await process_frame
			continue
		rev.piezas[i]["demo_sitio"] = [p[2], (p[1] as Vector3).normalized()]
		_ok("hechizo de %s" % id, rev.demostrar("receta:%d" % int(p[0])))
		await avanzar_s(float(p[3]))
		if DOS_FOTOS.has(id):
			await _foto("%d_%s_015" % [n_foto, id])
			await avanzar_s(0.45)
			await _foto("%d_%s_060" % [n_foto, id])
		else:
			await _foto("%d_%s_hecho" % [n_foto, id])
		if id == "fila" or id == "pulso":
			if id == "pulso":
				colocar_jugador(Vector2i(9, 23))
			var n: int = lanzador.suelos_vivos().size()
			var t: float = 0.0
			while t < 14.0 and lanzador.suelos_vivos().filter(func(s: GlifoSuelo) -> bool: return not s.disparada).size() >= n:
				await process_frame
				t += 1.0 / 30.0
			await avanzar_s(0.25)
			await _foto("%d_%s_pisada" % [n_foto, id])
		for s in lanzador.suelos_vivos():
			(s as GlifoSuelo).retirar("foto")
