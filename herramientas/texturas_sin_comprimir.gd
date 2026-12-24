extends "res://herramientas/escenario_base.gd"
## TEXTURAS QUE UN NIVEL USA EN 3D Y ESTÁN MAL IMPORTADAS (22/12/2026): sin comprimir para la tarjeta (`compress/mode=0`: cuatro veces más memoria) o sin mipmaps
## (parpadean a lo lejos). La norma del proyecto es comprimidas y con mipmaps; los assets nuevos se importan con los valores de una imagen 2D y se escapan.
##
##   godot --headless --fixed-fps 30 --path . -s res://herramientas/texturas_sin_comprimir.gd -- <salida.json> [NivelA,NivelB]      (sin niveles: la ruta de la demo)
##
## Carga cada nivel, recorre los materiales de todas sus mallas y apunta de dónde sale cada textura y en qué ranura del material va (`albedo_texture`, `shader_parameter/...`).

const LADO_MIN: int = 256


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var niveles: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray([Niveles.RUTA_DEMO[0][0]])
	if args.size() <= 1:
		for t in Niveles.RUTA_DEMO:                                        # 24/12: la ruta repite niveles; cada uno una vez
			var n: String = String(t[2]).get_slice(":", 0)
			if not niveles.has(n):
				niveles.append(n)
	var todo: Dictionary = {}
	for nivel in niveles:
		await cargar(Niveles.escena_de(nivel), true)
		if maqueta == null:
			continue
		await avanzar(60)
		var vistas: Dictionary = {}
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			for m in _materiales(n):
				_apuntar(m, vistas)
		for ruta: String in vistas:
			if not todo.has(ruta):
				todo[ruta] = {"ranuras": {}, "niveles": [], "lado": vistas[ruta]["lado"]}
			(todo[ruta]["ranuras"] as Dictionary).merge(vistas[ruta]["ranuras"])
			(todo[ruta]["niveles"] as Array).append(nivel)
		print("TEXTURAS %s: %d con .import" % [nivel, vistas.size()])
		maqueta.queue_free()
		maqueta = null
		lanzador = null
		jugador = null
		await avanzar(10)
	var malas: Dictionary = {}
	for ruta: String in todo:
		var c := ConfigFile.new()
		if c.load(ruta + ".import") != OK or String(c.get_value("remap", "importer", "")) != "texture":
			continue
		var modo: int = int(c.get_value("params", "compress/mode", -1))
		var mip: bool = bool(c.get_value("params", "mipmaps/generate", false))
		if int(todo[ruta]["lado"]) >= LADO_MIN and (modo == 0 or not mip):
			malas[ruta] = {"modo": modo, "mipmaps": mip, "lado": todo[ruta]["lado"], "ranuras": (todo[ruta]["ranuras"] as Dictionary).keys(), "niveles": todo[ruta]["niveles"]}
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(malas, "\t"))
	f.close()
	print("TEXTURAS mal importadas: %d de %d" % [malas.size(), todo.size()])


func _materiales(gi: GeometryInstance3D) -> Array:
	var res: Array = [gi.material_override, gi.material_overlay]
	var malla: Mesh = null
	if gi is MeshInstance3D:
		malla = (gi as MeshInstance3D).mesh
		for k in (gi as MeshInstance3D).get_surface_override_material_count():
			res.append((gi as MeshInstance3D).get_surface_override_material(k))
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
		malla = (gi as MultiMeshInstance3D).multimesh.mesh
	if malla != null:
		for k in malla.get_surface_count():
			res.append(malla.surface_get_material(k))
	return res.filter(func(m: Variant) -> bool: return m != null)


func _apuntar(m0: Material, vistas: Dictionary) -> void:
	var m: Material = m0
	while m != null:
		for pr: Dictionary in m.get_property_list():
			if int(pr["type"]) != TYPE_OBJECT or not m.get(pr["name"]) is Texture2D:
				continue
			var tx: Texture2D = m.get(pr["name"])
			if tx.resource_path == "" or "::" in tx.resource_path:
				continue
			if not vistas.has(tx.resource_path):
				vistas[tx.resource_path] = {"ranuras": {}, "lado": maxi(tx.get_width(), tx.get_height())}
			(vistas[tx.resource_path]["ranuras"] as Dictionary)[String(pr["name"])] = true
		m = m.next_pass
