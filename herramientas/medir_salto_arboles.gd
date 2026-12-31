extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · EL SALTO DE CALIDAD DE LOS ÁRBOLES (Pablo: «árboles apareciendo de distinta calidad»). Con la cámara quieta y el tiempo parado, cambia solo
## cómo se dibujan los árboles y compara las imágenes; dice también a qué distancia están los trozos que se ven y cuántos cambian al andar.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_salto_arboles -Ventana -ALaVez 1 -Extra "dir=C:/ruta/de/salida"
## Con `camino` recorre el principio del bosque y dice qué cambia o aparece. Con `gpu` mide el coste en la gráfica de lo que hay puesto. Con `hueco` mira solo si faltan árboles en el cambio de cerca a lejos (al cargar y andando). Opcional: radio=N (u hasta donde se usa la copia de cerca), escena=res://… (de serie, el Bosque 01 prototipo). Solo mide: no afirma nada del juego.

const SITIOS: Array = [Vector2i(14, 32), Vector2i(18, 45), Vector2i(24, 72)]
const SITIOS_GPU: Array = [Vector2i(30, 85), Vector2i(31, 53), Vector2i(20, 12)]

var _dir: String = ""
var _nodo: Node = null


func _escenario() -> void:
	var escena: String = "res://escenas/PruebaBosque01Prototipo01.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			_dir = a.trim_prefix("dir=")
		elif a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
	_ok("0 hay carpeta de salida (dir=)", _dir != "")
	if _dir == "":
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	Partida.carpeta = "user://medir_salto_arboles/"
	Flags.nuevo()
	Estado.nuevo()
	root.get_window().size = Vector2i(1600, 900)
	CicloDia3D.DURACION_DIA_S = 0.0
	await cargar(escena, true, 4800)
	if maqueta == null or jugador == null:
		return
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_nodo = maqueta.get_node_or_null("ArbolesPorDistancia")
	_ok("0 el nivel lleva árboles por distancia", _nodo != null)
	if _nodo == null:
		return
	await avanzar_s(2.0)
	_mallas()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("radio="):
			_nodo.radio = float(a.trim_prefix("radio="))
			_nodo.poner(2)
	if OS.get_cmdline_user_args().has("gpu"):
		await _gpu()
		return
	if OS.get_cmdline_user_args().has("camino"):
		await _camino()
		return
	if OS.get_cmdline_user_args().has("hueco"):
		await _hueco()
		return
	for c in SITIOS:
		await _sitio(c)


## El recorrido de Pablo del 31/12 desde la salida. Lleva la cuenta que hace Godot con los márgenes (histéresis) y dice qué trozos A LA VISTA cambian de copia y
## cuáles salen de la nada (ni cerca ni lejos). En cuatro sitios saca la misma foto con todo de cerca y con todo de lejos: lo que cambia ahí es lo que salta.
func _camino() -> void:
	CicloDia3D.HORA = 10.0
	var cam: Camera3D = root.get_camera_3d()
	var trozos: Array = []
	for n in _nodo.cerca:
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			trozos.append([_centro(n), n.global_transform * n.multimesh.get_aabb(), n.multimesh.mesh.resource_name, n.multimesh.instance_count, false, false])
	var margen: float = (_nodo.cerca[0] as GeometryInstance3D).visibility_range_end_margin
	var ruta: Array = [Vector2i(30, 87), Vector2i(31, 83), Vector2i(31, 81), Vector2i(29, 80), Vector2i(29, 75), Vector2i(29, 72), Vector2i(27, 73), Vector2i(26, 70), Vector2i(28, 67)]
	var fotos: Array = [2, 4, 5, 7]
	var cambian: int = 0
	var aparecen: int = 0
	var huecos: int = 0
	var primera: bool = true
	for i in ruta.size() - 1:
		var a: Vector3 = Terreno3D.centro_de(ruta[i], 0.0)
		var b: Vector3 = Terreno3D.centro_de(ruta[i + 1], 0.0)
		var pasos: int = maxi(1, ceili(a.distance_to(b) / 0.4))
		for k in pasos:
			var p: Vector3 = a.lerp(b, float(k + 1) / pasos)
			p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
			jugador.get("pj").position = p
			jugador.position = p
			await avanzar(3)
			var planos: Array = cam.get_frustum()
			for t in trozos:
				var d: float = cam.global_position.distance_to(t[0])
				var antes_c: bool = t[4]
				var antes_l: bool = t[5]
				t[4] = d <= _nodo.radio + (margen if antes_c else -margen)
				t[5] = d >= _nodo.radio + (-margen if antes_l else margen)
				if not _a_la_vista(t[1], planos):
					continue
				if not t[4] and not t[5]:
					huecos += 1
				if primera:
					continue
				if t[4] and antes_l:
					cambian += 1
				elif (t[4] or t[5]) and not antes_c and not antes_l:
					aparecen += t[3]
					print("      APARECE de la nada: %s × %d a %.1f u, con ella en %s" % [t[2], t[3], d, Terreno3D.celda_de(p)])
			primera = false
		if fotos.has(i + 1):
			await _cerca_y_lejos(ruta[i + 1])
	print("      CAMINO: %d trozos a la vista cambian de lejos a cerca · %d árboles salen de la nada · %d veces un trozo a la vista sin dibujar" % [cambian, aparecen, huecos])


func _a_la_vista(caja: AABB, planos: Array) -> bool:
	for pl: Plane in planos:
		if pl.distance_to(caja.get_support(-pl.normal)) > 0.0:
			return false
	return true


func _cerca_y_lejos(c: Vector2i) -> void:
	await avanzar_s(0.6)
	Engine.time_scale = 0.0
	var radio: float = _nodo.radio
	var serie: Image = await _foto(c, "camino_serie")
	_margenes(0.0)
	_nodo.radio = 200.0
	_nodo.poner(2)
	var cerca: Image = await _foto(c, "camino_cerca")
	_nodo.radio = 0.1
	_nodo.poner(2)
	var lejos: Image = await _foto(c, "camino_lejos")
	_nodo.radio = radio
	_nodo.poner(2)
	var sin_margen: Image = await _foto(c, "camino_sin_margen")
	Engine.time_scale = 1.0
	print("      %s todo cerca frente a todo lejos: %.2f %% · serie frente a cerca: %.2f %% · serie frente a sin margen: %.2f %%" % [c, _distintos(cerca, lejos), _distintos(serie, cerca), _distintos(serie, sin_margen)])


func _margenes(m: float) -> void:
	for n in _nodo.cerca:
		n.visibility_range_end_margin = m
	for n in _nodo.lejos:
		n.visibility_range_begin_margin = m


## Coste en la gráfica de lo que hay puesto, sin cambiar nada en caliente (quitar y poner sombras encarece la escena: una versión por arranque).
func _gpu() -> void:
	CicloDia3D.HORA = 10.0
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	# Sin margen: tras un teletransporte, los árboles del anillo de 16,5 a 19,5 u no se dibujarían.
	for n in _nodo.cerca:
		n.visibility_range_end_margin = 0.0
	for n in _nodo.lejos:
		n.visibility_range_begin_margin = 0.0
	var primitivas: int = RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	for c in SITIOS + SITIOS_GPU:
		colocar_jugador(c)
		maqueta.set("_camara_salto", true)
		await avanzar_s(1.5)
		var ms := PackedFloat64Array()
		for i in 150:
			await process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		ms.sort()
		print("      GPU %s p10 %.2f ms · mediana %.2f ms · p90 %.2f ms · triángulos a la vista %d · en sombra %d" % [c, ms[15], ms[75], ms[135],
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, primitivas),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, primitivas)])
		await _foto(c, "gpu")


## ¿Hay árboles que no se dibujan ni de cerca ni de lejos? Nada más cargar, SIN teletransporte; después, andando 7 u hacia delante.
func _hueco() -> void:
	CicloDia3D.HORA = 10.0
	var rotulo: Node = root.get_node_or_null("RotuloZona")
	if rotulo != null:
		rotulo.set("visible", false)
	var c: Vector2i = celda_jugador()
	var cam: Camera3D = root.get_camera_3d()
	var anillo: int = 0
	for n in _nodo.cerca:
		var d: float = cam.global_position.distance_to(_centro(n))
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and absf(d - _nodo.radio) < 1.5:
			anillo += n.multimesh.instance_count
	print("      SALIDA %s · árboles en el anillo de 16,5 a 19,5 u: %d" % [c, anillo])
	var pasos: int = 10
	var previa: Image = null
	for i in pasos + 1:
		if i > 0:
			_tecla(KEY_W, true)
			await avanzar_s(0.5)
			_tecla(KEY_W, false)
			await avanzar(4)
		previa = await _foto(Vector2i(i, 0), "anda")
		if i == 0 or i == pasos:
			Engine.time_scale = 0.0
			for n in _nodo.cerca:
				n.visibility_range_end_margin = 0.0
			for n in _nodo.lejos:
				n.visibility_range_begin_margin = 0.0
			var sin_margen: Image = await _foto(Vector2i(i, 0), "sin_margen")
			print("      paso %d: con margen frente a sin margen, píxeles que cambian: %.2f %%" % [i, _distintos(previa, sin_margen)])
			for n in _nodo.cerca:
				n.visibility_range_end_margin = 1.5
			for n in _nodo.lejos:
				n.visibility_range_begin_margin = 1.5
			Engine.time_scale = 1.0
	print("      anda de %s a %s" % [c, celda_jugador()])


## Triángulos de la malla entera y de su versión lejana, por especie.
func _mallas() -> void:
	var vistas: Dictionary = {}
	for n in _nodo.cerca:
		var m: Mesh = n.multimesh.mesh
		if vistas.has(m):
			vistas[m] += n.multimesh.instance_count
			continue
		vistas[m] = n.multimesh.instance_count
	for m in vistas:
		var texto: String = ""
		for s in m.get_surface_count():
			var d: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), s)
			var ancho: int = 2 if int(d["vertex_count"]) <= 65536 else 4
			var lods: Array = []
			for l in d.get("lods", []):
				lods.append("%d tri (arista %.4f)" % [l["index_data"].size() / ancho / 3, l["edge_length"]])
			texto += " [%d tri → %s]" % [int(d.get("index_count", 0)) / 3, ", ".join(lods) if not lods.is_empty() else "SIN LOD"]
		print("      MALLA %-28s %4d árboles%s" % [m.resource_name, vistas[m], texto])


func _centro(n: MultiMeshInstance3D) -> Vector3:
	return (n.global_transform * n.multimesh.get_aabb()).get_center()


func _sitio(c: Vector2i) -> void:
	CicloDia3D.HORA = 10.0
	colocar_jugador(c)
	maqueta.set("_camara_salto", true)
	await avanzar_s(2.0)
	var rotulo: Node = root.get_node_or_null("RotuloZona")
	if rotulo != null:
		rotulo.set("visible", false)
	var cam: Camera3D = root.get_camera_3d()
	var tramos: Dictionary = {"<12": 0, "12-16": 0, "16-20": 0, "20-26": 0, ">26": 0}
	for n in _nodo.cerca:
		if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not cam.is_position_in_frustum(_centro(n)):
			continue
		var d: float = cam.global_position.distance_to(_centro(n))
		tramos["<12" if d < 12.0 else ("12-16" if d < 16.0 else ("16-20" if d < 20.0 else ("20-26" if d < 26.0 else ">26")))] += 1
	print("      SITIO %s · cámara a %.1f u de la jugadora · trozos de árboles en pantalla por distancia: %s" % [c, cam.global_position.distance_to(jugador.global_position), tramos])
	# Cuántos trozos en pantalla cruzarían el límite al avanzar la cámara hacia delante.
	var adelante: Vector3 = -cam.global_basis.z
	adelante = Vector3(adelante.x, 0.0, adelante.z).normalized()
	var cruces: int = 0
	for n in _nodo.cerca:
		var p: Vector3 = _centro(n)
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and cam.is_position_in_frustum(p) \
				and cam.global_position.distance_to(p) > _nodo.radio and (cam.global_position + adelante * 5.0).distance_to(p) < _nodo.radio:
			cruces += 1
	print("      al andar 5 u hacia delante cambian de calidad %d trozos a la vista" % cruces)
	Engine.time_scale = 0.0
	var radio: float = _nodo.radio
	var fotos: Dictionary = {}
	fotos["serie"] = await _foto(c, "serie")                        # como se juega
	fotos["ruido"] = await _foto(c, "ruido")                        # lo mismo otra vez: cuánto se mueve sola la imagen
	for n in _nodo.lejos:
		n.cast_shadow = _nodo.sombra_original[n] if _nodo.sombra_original[n] != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else n.cast_shadow
	fotos["lejos_con_sombra"] = await _foto(c, "lejos_con_sombra")
	_nodo.poner(2)
	for n in _nodo.lejos:
		n.lod_bias = 100.0
	fotos["lejos_malla_entera"] = await _foto(c, "lejos_malla_entera")
	_nodo.radio = 200.0
	_nodo.poner(2)
	for n in _nodo.cerca:
		n.lod_bias = 100.0
	fotos["todo_cerca"] = await _foto(c, "todo_cerca")              # lo que se vería si nada cambiara nunca
	for n in _nodo.cerca:
		n.lod_bias = 1.0
	_nodo.radio = radio
	_nodo.poner(2)
	Engine.time_scale = 1.0
	for k in ["ruido", "lejos_con_sombra", "lejos_malla_entera", "todo_cerca"]:
		print("      %s serie frente a %-20s píxeles que cambian: %.2f %%" % [c, k, _distintos(fotos["serie"], fotos[k])])
	print("      %s malla entera frente a todo_cerca: %.2f %%" % [c, _distintos(fotos["lejos_malla_entera"], fotos["todo_cerca"])])


func _foto(c: Vector2i, nombre: String) -> Image:
	await avanzar(12)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("%s/%d_%d_%s.png" % [_dir, c.x, c.y, nombre])
	img.resize(800, 450, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	return img


func _distintos(a: Image, b: Image) -> float:
	var x: PackedByteArray = a.get_data()
	var y: PackedByteArray = b.get_data()
	var n: int = 0
	for i in range(0, x.size(), 3):
		if absi(x[i] - y[i]) + absi(x[i + 1] - y[i + 1]) + absi(x[i + 2] - y[i + 2]) > 60:
			n += 1
	return 100.0 * n / (x.size() / 3.0)
