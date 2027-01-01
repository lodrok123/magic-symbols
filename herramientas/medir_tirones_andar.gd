extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · QUÉ PARA EL JUEGO AL ANDAR (punto 5 de la optimización). Lleva a la jugadora andando por unas casillas y, en cada fotograma lento,
## dice qué nodos nacieron en él (escena o script) y cuánto tardó:
##   godot [--headless] --path . -s res://herramientas/medir_tirones_andar.gd -- [escena=res://escenas/TerrafinaC.tscn] [ruta=66,8;71,8;78,8;79,5] [umbral=150] [detalle] [calentar_intro]

var _nacidos: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/TerrafinaC.tscn"
	var ruta_txt: String = "64,8;66,8;68,8;70,8;71,8;73,8;75,8;77,8;78,8;79,6;79,5;79,3"
	var umbral: float = 150.0
	var detalle: bool = OS.get_cmdline_user_args().has("detalle")      # además: mallas que cambian de material o se hacen visibles (caro: engorda los fotogramas)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("ruta="):
			ruta_txt = a.substr(5)
		elif a.begins_with("umbral="):
			umbral = float(a.substr(7))
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 99999.0)
	var ruta: Array = []
	for p in ruta_txt.split(";"):
		var xy: PackedStringArray = p.split(",")
		ruta.append(Vector2i(int(xy[0]), int(xy[1])))
	if OS.get_cmdline_user_args().has("calentar_intro"):
		# A/B: los shaders escritos en intro_frontera.gd, calentados como hace CalentadorShaders
		var cm: Dictionary = (load("res://enemigos/intro_frontera.gd") as GDScript).get_script_constant_map()
		for k in ["ROCA", "VINCULO", "FONDO", "ONDA"]:
			if not cm.has(k):
				continue
			var sh := Shader.new()
			sh.code = String(cm[k])
			var q := MeshInstance3D.new()
			q.mesh = QuadMesh.new()
			(q.mesh as QuadMesh).size = Vector2.ONE * 0.02
			var mt := ShaderMaterial.new()
			mt.shader = sh
			q.material_override = mt
			root.get_camera_3d().add_child(q)
			q.position = Vector3(0, 0, -1)
		await avanzar_s(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ocultar="):
			# diagnóstico: oculta todos los nodos de esa clase (o de ese nombre de raíz, con «raiz:Nombre») para ver si el tirón desaparece
			var n_oc: int = 0
			if a.begins_with("ocultar=raiz:"):
				var raiz: Node = maqueta.find_child(a.substr(13), true, false)
				if raiz is Node3D:
					(raiz as Node3D).visible = false
					n_oc = 1
			else:
				for nd in root.find_children("*", a.substr(8), true, false):
					(nd as Node3D).visible = false
					n_oc += 1
			print("@@ANDAR ocultos %d (%s)" % [n_oc, a.substr(8)])
	if OS.get_cmdline_user_args().has("ensayo_sol") or OS.get_cmdline_user_args().has("ensayo_camara"):
		# diagnóstico: durante 4 fotogramas agranda lo que ve el sol (distancia de sombra) o la cámara (tamaño/alcance) y lo deja como estaba
		var sol: DirectionalLight3D = maqueta.get("_sol") as DirectionalLight3D
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		var d0: float = sol.directional_shadow_max_distance if sol != null else 0.0
		var tam0: float = cam.size
		var far0: float = cam.far
		if OS.get_cmdline_user_args().has("ensayo_sol") and sol != null:
			sol.directional_shadow_max_distance = 400.0
		if OS.get_cmdline_user_args().has("ensayo_camara"):
			cam.size = tam0 * 6.0
			cam.far = far0 * 6.0
		print("@@ANDAR ensayo: sol %.1f→%.1f · cámara size %.1f far %.1f (proyección %d)" % [d0, sol.directional_shadow_max_distance if sol != null else 0.0, cam.size, cam.far, cam.projection])
		for i in 4:
			await process_frame
		if sol != null:
			sol.directional_shadow_max_distance = d0
		cam.size = tam0
		cam.far = far0
		await avanzar_s(1.0)
	if OS.get_cmdline_user_args().has("sin_sombras_luces"):
		# diagnóstico: ¿el tirón son las sombras de las luces puntuales? (apaga la sombra de todas)
		var apagadas: int = 0
		for l in root.find_children("*", "Light3D", true, false):
			if (l as Light3D).shadow_enabled and not (l is DirectionalLight3D):
				(l as Light3D).shadow_enabled = false
				apagadas += 1
		print("@@ANDAR luces puntuales con la sombra apagada: %d" % apagadas)
	node_added.connect(func(n: Node): _nacidos.append(n))
	colocar_jugador(ruta[0])
	await avanzar_s(2.0)
	var t_prev: int = Time.get_ticks_usec()
	var tirones: int = 0
	for i in range(1, ruta.size()):
		var meta: Vector3 = Terreno3D.centro_de(ruta[i], 0.0)
		var fin: int = Time.get_ticks_msec() + 5000
		while Time.get_ticks_msec() < fin:
			var a := Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
			if a.length() <= 0.35 * Terreno3D.casilla:
				break
			var paso: float = minf(a.length(), 4.0 / 60.0)
			jugador.position += Vector3(a.x, 0, a.y).normalized() * paso     # anda a ~4 u/s (sin chocar: lo que se mide es lo que se carga)
			_nacidos.clear()
			var pipes_antes: Vector3 = _pipes3()
			var vis_antes: Dictionary = _visibles() if detalle else {}
			var mat_antes: Dictionary = _mats() if detalle else {}
			await process_frame
			var ahora: int = Time.get_ticks_usec()
			var ms: float = (ahora - t_prev) / 1000.0
			t_prev = ahora
			if ms > umbral:
				tirones += 1
				var resumen: Dictionary = {}
				for n in _nacidos:
					if not is_instance_valid(n):
						continue
					var clave: String = n.scene_file_path if n.scene_file_path != "" else ((n.get_script() as Script).resource_path.get_file() if n.get_script() != null else n.get_class())
					resumen[clave] = int(resumen.get(clave, 0)) + 1
				var orden: Array = resumen.keys()
				orden.sort_custom(func(x, y): return resumen[x] > resumen[y])
				var top: Array = []
				for k in orden.slice(0, 10):
					top.append("%s×%d" % [k, resumen[k]])
				var pipes0: Vector3 = _pipes3() - pipes_antes
				await process_frame
				pipes0 = _pipes3() - pipes_antes      # los de este fotograma y el siguiente (el monitor va un fotograma tarde)
				var celda: Vector2i = Terreno3D.celda_de(jugador.position)
				var vis_ahora: Dictionary = _visibles() if detalle else {}
				var padres: Dictionary = {}
				for id in vis_ahora:
					if not vis_antes.has(id):
						var nd: Node = instance_from_id(id) as Node
						var cad: String = str(nd.get_parent().get_path()).get_slice("/", 3) + "/" + str(nd.get_parent().name)
						padres[cad] = int(padres.get(cad, 0)) + 1
				var mat_ahora: Dictionary = _mats() if detalle else {}
				var cambios: Dictionary = {}
				for id in mat_ahora:
					if mat_antes.has(id) and mat_antes[id] != mat_ahora[id]:
						var nd2: Node = instance_from_id(id) as Node
						var cad2: String = str(nd2.get_parent().name) + "/" + nd2.name.left(20)
						cambios[cad2.left(50)] = int(cambios.get(cad2.left(50), 0)) + 1
				if detalle: print("@@MAT %d mallas cambiaron de material: %s" % [cambios.values().reduce(func(a, b): return a + b, 0), str(cambios).left(700)])
				if detalle: print("@@VIS %d mallas nuevas visibles: %s" % [vis_ahora.size() - vis_antes.size(), str(padres).left(600)])
				var n_nac: int = _nacidos.size()
				t_prev = Time.get_ticks_usec()
				print("@@ANDAR %.0f ms en %s · proceso %.1f · física %.1f · pipelines dibujo/superficie/especialización %s · %d nodos nuevos: %s" % [ms, str(celda),
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, str(Vector3i(pipes0)), n_nac, ", ".join(top)])
	print("@@ANDAR %d tirones > %.0f ms" % [tirones, umbral])
	print("FALLOS: %d" % _fallos)


func _pipes() -> float:
	return Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)


func _pipes3() -> Vector3:
	return Vector3(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


func _visibles() -> Dictionary:
	var d: Dictionary = {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if (n as Node3D).is_visible_in_tree():
			d[n.get_instance_id()] = true
	return d


func _mats() -> Dictionary:
	var d: Dictionary = {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var h: Array = [gi.material_override, gi.material_overlay, gi.cast_shadow, gi.transparency]
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			for s in (gi as MeshInstance3D).get_surface_override_material_count():
				h.append((gi as MeshInstance3D).get_surface_override_material(s))
		d[gi.get_instance_id()] = str(h).hash()
	return d
