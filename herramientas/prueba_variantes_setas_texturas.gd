extends SceneTree
var _fallos: int = 0
var _n: int = 0

func _initialize() -> void:
	call_deferred("_correr")

func _ok(nombre: String,bien: bool) -> void:
	_n+=1
	if not bien:
		_fallos+=1
		print("FALLO: ",nombre)

func _correr() -> void:
	var variantes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://arte/variantes_ingredientes_2026-12-01/setas/variantes.json")) as Array
	_ok("Diez estados",variantes.size()==10)
	var original: Node3D = (load("res://arte/piezas/setas_rojas.tscn") as PackedScene).instantiate()
	root.add_child(original)
	var meshes: Array = original.find_children("*","MeshInstance3D",true,false)
	_ok("La base tiene malla",not meshes.is_empty())
	var base: Mesh = meshes[0].mesh
	var superficies: int = base.get_surface_count()
	for v in variantes:
		var nodo: Node3D = (load(v["ruta_captura"]) as PackedScene).instantiate()
		root.add_child(nodo)
		await process_frame
		var actuales: Array = nodo.get_node("modelo").find_children("*","MeshInstance3D",true,false)
		_ok(v["id"]+": misma malla/UV/índices",actuales.size()==meshes.size() and actuales[0].mesh==base)
		_ok(v["id"]+": mismas superficies",actuales[0].mesh.get_surface_count()==superficies)
		if v.has("textura") and String(v["textura"])!="":
			var mat: Material = actuales[0].get_active_material(0)
			var tex: Texture2D = mat.get_shader_parameter("textura_color") if mat is ShaderMaterial else (mat as StandardMaterial3D).albedo_texture
			_ok(v["id"]+": mapa aplicado",tex!=null and tex.get_width()>0 and tex.get_width()==tex.get_height())
			if bool(v["luz"]==2):
				var centros: PackedVector4Array = mat.get_shader_parameter("centros")
				_ok(v["id"]+": copas identificadas",centros.size()==8 and centros[0].w>0.0)
		if v["id"] in ["esporas","esporas_luminosas"]:
			_ok(v["id"]+": feedback añadido sin cambiar base",nodo.find_children("*","MeshInstance3D",true,false).size()>meshes.size())
		nodo.free()
	original.free()
	print("COMPROBACIONES: ",_n)
	print("TOTAL DE FALLOS: ",_fallos)
	quit(_fallos)
