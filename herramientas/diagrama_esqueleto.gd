extends SceneTree
## 11/12 · DIAGRAMA DE BLOQUES de un esqueleto de nivel, como imagen (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md §6). NECESITA VENTANA (no vale --headless: tiene que renderizar el texto):
##   godot --path . --script res://herramientas/diagrama_esqueleto.gd -- CuevaTerrafina [otro_nivel …]
## Lee herramientas/generador_mapas/esqueletos/<nivel>.txt, lo comprueba y guarda docs/esqueletos/<nivel>.png (el dibujo es `esqueleto_dibujo.gd`, el mismo del editor del recorrido).
## Con `-- --receta` además escribe recetas/<nivel>_esqueleto.json.

const Esqueleto = preload("res://herramientas/generador_mapas/esqueleto.gd")
const Dibujo = preload("res://herramientas/generador_mapas/esqueleto_dibujo.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const DIR_SALIDA: String = "res://docs/esqueletos/"

var _fallos: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var con_receta: bool = args.has("--receta")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_SALIDA))
	for a in args:
		if a.begins_with("--"):
			continue
		await _uno(String(a), con_receta)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _uno(nombre: String, con_receta: bool) -> void:
	var esq: Dictionary = Esqueleto.leer(nombre)
	for e in (esq["errores"] as PackedStringArray):
		print("ERROR %s: %s" % [nombre, e])
	if not (esq["errores"] as PackedStringArray).is_empty():
		_fallos += 1
		return
	var comp: Dictionary = Esqueleto.comprobar(esq)
	for t in (comp["textos"] as PackedStringArray):
		print("AVISO %s: %s" % [nombre, t])
	var sv: SubViewport = SubViewport.new()
	sv.disable_3d = true
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var d: Dibujo = Dibujo.new()
	sv.add_child(d)
	d.preparar(esq, comp)
	sv.size = Vector2i(d.size)
	for i in range(4):
		await process_frame
	var img: Image = sv.get_texture().get_image()
	var ruta: String = ProjectSettings.globalize_path(DIR_SALIDA + nombre + ".png")
	if img.save_png(ruta) == OK:
		print("OK %s: %s (%d × %d)" % [nombre, DIR_SALIDA + nombre + ".png", img.get_width(), img.get_height()])
	else:
		_fallos += 1
		print("FALLO %s: no se ha podido guardar %s" % [nombre, ruta])
	sv.queue_free()
	if con_receta:
		var r: Dictionary = Esqueleto.a_receta(esq)
		for t in (r["avisos"] as PackedStringArray):
			print("AVISO receta %s: %s" % [nombre, t])
		var mal: String = Exportador.escribir_receta(nombre + "_esqueleto", r["receta"])
		if mal != "":
			_fallos += 1
			print("FALLO receta: " + mal)
		else:
			print("OK receta: recetas/%s_esqueleto.json" % nombre)
