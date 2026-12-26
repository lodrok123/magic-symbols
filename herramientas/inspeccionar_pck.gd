extends SceneTree
## 26/12/2026 (Fase 9): mira DENTRO de un .pck exportado desde un proyecto vacío, para que nada del repo tape lo que falta. Lo usa preparar_demo.py (`auditar`), que copia
## este guion a una carpeta temporal:  godot --headless --path <vacío> --script res://inspeccionar_pck.gd -- <pck> <lista.txt> <salida.json>
## La lista son rutas res:// que tienen que estar; de las escenas y recursos se siguen además sus dependencias.

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 3 or not ProjectSettings.load_resource_pack(args[0], false):
		quit(2)
		return
	var pendientes: Array = []                   # [ruta, quién la pide]
	for r in FileAccess.get_file_as_string(args[1]).split("\n", false):
		pendientes.append([r.strip_edges(), "lista"])
	var vistos: Dictionary = {}
	var faltan: Dictionary = {}
	while not pendientes.is_empty():
		var par: Array = pendientes.pop_back()
		var ruta: String = par[0]
		if vistos.has(ruta):
			continue
		vistos[ruta] = true
		var real: String = _remapeada(ruta)
		if not FileAccess.file_exists(real) and not FileAccess.file_exists(ruta + ".import") and not ResourceLoader.exists(ruta):
			faltan[ruta] = par[1]
			continue
		if real.get_extension() not in ["tscn", "scn", "tres", "res"]:
			continue
		for dep in ResourceLoader.get_dependencies(real):
			var t: PackedStringArray = dep.split("::")
			var d: String = t[t.size() - 1] if t[0].begins_with("uid://") else t[0]
			if d.begins_with("res://"):
				pendientes.append([d, ruta])
	var archivos: PackedStringArray = []
	_listar("res://", archivos)
	var f := FileAccess.open(args[2], FileAccess.WRITE)
	f.store_string(JSON.stringify({"archivos": archivos, "faltan": faltan, "consultados": vistos.size()}))
	f.close()
	quit(0)


## Al exportar, `x.tres` pasa a ser `x.tres.remap`, que dice dónde está de verdad.
func _remapeada(ruta: String) -> String:
	if FileAccess.file_exists(ruta + ".remap"):
		var c := ConfigFile.new()
		if c.load(ruta + ".remap") == OK:
			return String(c.get_value("remap", "path", ruta))
	return ruta


func _listar(carpeta: String, res: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(carpeta):
		if d != ".godot":
			_listar(carpeta.path_join(d), res)
	for n in DirAccess.get_files_at(carpeta):
		if not (carpeta == "res://" and n in ["project.godot", "inspeccionar_pck.gd", "inspeccionar_pck.gd.uid"]):
			res.append(carpeta.path_join(n))
