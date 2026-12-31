extends "res://herramientas/escenario_base.gd"
## CAPTURAS Y MEDIDAS de la copia de la Cueva de Terra Fina (30/12/2026): tono de la piedra del túnel frente a la roca, y arcos contra los muros. NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_cueva_concepto.gd -- <carpeta> [solo=vena,rostro] [sin_fotos] [tonos=0.44:0.40:0.35,…]
## Por cada sitio salen <sitio>.png (cámara del juego) y <sitio>_cerca.png (cámara propia, de frente al fondo). Escribe:
##   ARCO …       cada arco de los packs que hay de verdad en la escena, y qué parte de su superficie queda dentro de cada muro o columna del kit y de la roca maciza;
##   SUPUESTO …   lo mismo con los arcos que el mapa declara y la escena no pone (solo lee el vestido): se instancian para medirlos y se quitan;
##   TONO …       color medio en pantalla de la roca maciza y de la piedra del kit en la misma foto (se separan con una segunda foto de colores planos).
## `tonos=`: además, cada sitio con la piedra del kit llevada a cada color medio (sRGB) sin tocar la textura, para elegir antes de rehacer la hoja.
const NIVEL: String = "CuevaTerrafinaConcepto01"
const SITIOS: Array = [["entrada", Vector2i(21, 112)], ["tunel", Vector2i(27, 81)], ["vena", Vector2i(19, 71)], ["vena_este", Vector2i(23, 71)],
	["cruce", Vector2i(14, 59)], ["rostro", Vector2i(27, 46)], ["rostro_oeste", Vector2i(25, 46)], ["arena", Vector2i(16, 27)]]
const ARCOS: Array = ["lost_minearch", "lost_shrinearch", "lost_largearch", "lost_arch"]
const SALAS: Dictionary = {"vena recta": Rect2i(13, 68, 14, 8), "Giamonios": Rect2i(23, 43, 10, 6)}
const PLANO_ROCA: Color = Color(0, 1, 0)
const PLANO_KIT: Color = Color(1, 0, 1)
const PIEDRA_LISA: float = 0.625                     ## parte de arriba de tunel_color.png que es piedra lisa

var _dir: String = ""
var _tonos: Array = []
var _del_kit: Array = []                 ## [material, su color de partida]
var _media_kit: Color = Color.WHITE
var _planos: Dictionary = {}


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_cueva_concepto")
	var solo: PackedStringArray = []
	for arg in a:
		if String(arg).begins_with("solo="):
			solo = String(arg).substr(5).split(",")
		elif String(arg).begins_with("tonos="):
			for v in String(arg).substr(6).split(","):
				var q: PackedStringArray = v.split(":")
				_tonos.append(Color(float(q[0]), float(q[1]), float(q[2])))
	DirAccess.make_dir_recursive_absolute(_dir)
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/Prueba%s.tscn" % NIVEL, false, 2400)
	Partida.carpeta = "user://partidas_captura_cueva_concepto"
	if maqueta == null:
		return
	var t0: int = Time.get_ticks_msec()
	while not bool(maqueta.get("v4_listo")) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	_ok("el vestido de la cueva está listo", bool(maqueta.get("v4_listo")))
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_arcos()
	if "sin_fotos" in a:
		return
	for s in SITIOS:
		if not solo.is_empty() and not solo.has(String(s[0])):
			continue
		colocar_jugador(s[1])
		await avanzar(50)
		await _foto(String(s[0]))
		await _tono(String(s[0]))
		for i in _tonos.size():
			_pintar_kit(_tonos[i])
			await avanzar(3)
			await _foto("%s_t%d" % [s[0], i + 1])
			await _tono("%s_t%d" % [s[0], i + 1])
		if not _tonos.is_empty():
			_pintar_kit(null)
		var de_antes: Camera3D = root.get_viewport().get_camera_3d()
		var cam := Camera3D.new()
		cam.fov = 50.0
		maqueta.add_child(cam)
		var c: Vector3 = Terreno3D.centro_de(s[1], Terreno3D.alto_suelo)
		cam.global_position = c + Vector3(0.0, 3.4, 4.6)
		cam.look_at(c + Vector3(0.0, 0.9, -3.2))
		cam.make_current()
		await avanzar(6)
		await _foto("%s_cerca" % s[0])
		de_antes.make_current()
		cam.queue_free()
		await avanzar(2)
	print("Capturas en ", _dir)


func _imagen() -> Image:
	for cl in root.find_children("*", "CanvasLayer", true, false):        # el rótulo de la sala vuelve a encenderse al entrar
		(cl as CanvasLayer).visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()


func _foto(nombre: String) -> void:
	(await _imagen()).save_png(_dir.path_join(nombre + ".png"))


# --- tono ---

static func _pieza_de(nd: Node) -> String:
	return String(nd.scene_file_path).get_file().get_basename()


func _es_piedra_kit(nd: Node) -> bool:
	return _pieza_de(nd).begins_with("tc_") and _pieza_de(nd) not in ["tc_engranaje", "tc_caldero"]


func _nodos_del_kit() -> Array:
	return (maqueta.get_node("Reglas").get("atrezo") as Array).filter(func(e: Array) -> bool: return is_instance_valid(e[0]) and String(e[1]).begins_with("tc_")).map(func(e: Array) -> Node: return e[0])


## Lleva la piedra del kit al color medio `objetivo` (null = como está): ganancia por canal en el material, como hace la roca maciza con su TONO.
func _pintar_kit(objetivo: Variant) -> void:
	if _del_kit.is_empty():
		var img: Image = (load("res://arte/tunel_custodios/tunel_color.png") as Texture2D).get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img = img.get_region(Rect2i(0, 0, img.get_width(), int(img.get_height() * PIEDRA_LISA)))
		var suma := Vector3.ZERO
		var n: int = 0
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				var p: Color = img.get_pixel(x, y)
				suma += Vector3(p.r, p.g, p.b)
				n += 1
		_media_kit = Color(suma.x / n, suma.y / n, suma.z / n)
		var vistos: Dictionary = {}
		for nd in _nodos_del_kit():
			if not _es_piedra_kit(nd):
				continue
			for m in nd.find_children("*", "MeshInstance3D", true, false):
				var mat: Material = (m as MeshInstance3D).get_active_material(0)
				if not vistos.has(mat):
					vistos[mat] = true
					_del_kit.append([mat, Ocluso3D.color_de(mat)])
		print("KIT %d materiales, piedra media %s" % [_del_kit.size(), _media_kit])
	for d in _del_kit:
		var c: Color = d[1]
		if objetivo != null:
			c = Color(c.r * objetivo.r / _media_kit.r, c.g * objetivo.g / _media_kit.g, c.b * objetivo.b / _media_kit.b)
		Ocluso3D.poner_color(d[0], c)


## Color medio de la roca maciza y del kit en la foto actual. La máscara es otra foto del mismo fotograma con materiales planos.
func _tono(sitio: String) -> void:
	paused = true
	var luz: Image = await _imagen()
	var antes: Array = []
	for g in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.is_visible_in_tree():
			antes.append([gi, gi.material_override])
			gi.material_override = _plano(Color.BLACK)
	for m in maqueta.get_node("NucleoMuros").find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _plano(PLANO_ROCA)
	for nd in _nodos_del_kit():
		if _es_piedra_kit(nd):
			for m in nd.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = _plano(PLANO_KIT)
	for _i in 3:
		await process_frame
	var plana: Image = await _imagen()
	for d in antes:
		(d[0] as GeometryInstance3D).material_override = d[1]
	paused = false
	var suma: Dictionary = {"roca": Vector3.ZERO, "kit": Vector3.ZERO}
	var n: Dictionary = {"roca": 0, "kit": 0}
	for y in range(0, luz.get_height(), 2):
		for x in range(0, luz.get_width(), 2):
			var p: Color = plana.get_pixel(x, y)
			var cual: String = "roca" if p.g > 0.5 and p.r < 0.35 and p.b < 0.35 else "kit" if p.r > 0.5 and p.b > 0.5 and p.g < 0.35 else ""
			if cual == "":
				continue
			var q: Color = luz.get_pixel(x, y)
			if q.get_luminance() < 0.02:
				continue                                  # lo que se pierde en lo oscuro no dice nada del tono
			suma[cual] += Vector3(q.r, q.g, q.b)
			n[cual] += 1
	for k in ["roca", "kit"]:
		if n[k] < 400:
			print("TONO %s %s sin muestra (%d)" % [sitio, k, n[k]])
			continue
		var m: Vector3 = suma[k] / n[k]
		print("TONO %s %s rgb=%.3f,%.3f,%.3f lum=%.3f r/b=%.2f g/b=%.2f n=%d" % [sitio, k, m.x, m.y, m.z, 0.299 * m.x + 0.587 * m.y + 0.114 * m.z, m.x / m.z, m.y / m.z, n[k]])


func _plano(c: Color) -> StandardMaterial3D:
	if not _planos.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		m.albedo_color = c
		_planos[c] = m
	return _planos[c]


# --- arcos contra muros ---

func _arcos() -> void:
	var hay: int = 0
	for nd in maqueta.find_children("*", "Node3D", true, false):
		if _pieza_de(nd) in ARCOS:
			hay += 1
			_medir_arco("ARCO", _pieza_de(nd), nd)
	var lotes: Dictionary = maqueta.get("_v4_lotes")                                  # los que pone el piloto V5: en lotes, ya sin el nombre de su pieza
	for ruta in lotes:
		if String(ruta).get_file().get_basename() not in ARCOS:
			continue
		for xf in lotes[ruta][0]:
			var suelta: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
			maqueta.add_child(suelta)
			suelta.global_transform = xf
			hay += 1
			_medir_arco("ARCO", String(ruta).get_file().get_basename(), suelta)
			suelta.free()
	print("ARCOS en la escena: %d" % hay)
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % NIVEL).split("\n"):
		var t: PackedStringArray = l.trim_prefix(";").strip_edges().split(" ", false)
		if t.size() < 4 or t[0] != "atrezo" or t[1] not in ARCOS:
			continue
		var d: Dictionary = {}
		for k in t:
			if k.contains("="):
				d[k.get_slice("=", 0)] = float(k.get_slice("=", 1))
		var nd: Node3D = (load("res://arte/lostcave/piezas/%s.tscn" % t[1]) as PackedScene).instantiate() as Node3D
		maqueta.add_child(nd)
		nd.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(d.get("giro", 0.0))).scaled(Vector3.ONE * float(d.get("escala", 1.0))),
			Terreno3D.centro_de(Vector2i(int(t[2]), int(t[3])), Terreno3D.alto_suelo) + Vector3(d.get("dx", 0.0), d.get("dy", 0.0), d.get("dz", 0.0)))
		_medir_arco("SUPUESTO", t[1], nd)
		nd.free()


## Qué parte de la superficie del arco `nd` queda dentro de cada pieza del kit y de la roca maciza.
func _medir_arco(rotulo: String, id: String, nd: Node3D) -> void:
	var macizos: RefCounted = maqueta.get("muros_macizos")
	var suyas: Array = _mallas(nd)
	if suyas.is_empty():
		print("%s %s sin malla visible" % [rotulo, id])
		return
	var caja: AABB = suyas[0][2]
	for m in suyas:
		caja = caja.merge(m[2])
	var celda: Vector2i = Terreno3D.celda_de(nd.global_position)
	var sala: String = "otra"
	for k in SALAS:
		if (SALAS[k] as Rect2i).has_point(celda):
			sala = k
	var puntos: PackedVector3Array = _puntos(suyas, 1500)
	var choques: PackedStringArray = []
	var dentro_kit: Dictionary = {}
	for otra in _nodos_del_kit():
		if _pieza_de(otra).begins_with("tc_suelo"):
			continue
		var ot: Array = _mallas(otra)
		if not ot.any(func(m: Array) -> bool: return (m[2] as AABB).intersects(caja)):
			continue
		var n: int = 0
		for i in puntos.size():
			if _dentro(puntos[i], ot):
				n += 1
				dentro_kit[i] = true
		if n > 0:
			choques.append("%s en %s: %.0f %%" % [_pieza_de(otra), Terreno3D.celda_de((otra as Node3D).global_position), 100.0 * n / puntos.size()])
	var en_roca: int = 0
	for p in puntos:
		var c: Vector2i = Terreno3D.celda_de(p)
		if macizos.solido(c) and p.y > Terreno3D.alto_suelo:
			var arriba: Variant = macizos.rayo(Vector3(p.x, 30.0, p.z), Vector3.DOWN, c)
			if arriba != null and (arriba as Vector3).y > p.y:
				en_roca += 1
	print("%s %s sala=%s celda=%s caja=%s tam=%s | en la roca: %.0f %% | en el kit: %.0f %% (%s)" % [rotulo, id, sala, celda, caja.position.snappedf(0.01), caja.size.snappedf(0.01),
		100.0 * en_roca / puntos.size(), 100.0 * dentro_kit.size() / puntos.size(), "no lo toca" if choques.is_empty() else "; ".join(choques)])


## Mallas de un nodo: [malla de triángulos, transformación al mundo, caja en el mundo, malla].
func _mallas(nd: Node) -> Array:
	var res: Array = []
	for m in nd.find_children("*", "MeshInstance3D", true, false) + ([nd] if nd is MeshInstance3D else []):
		var mi := m as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree():
			res.append([mi.mesh.generate_triangle_mesh(), mi.global_transform, mi.global_transform * mi.get_aabb(), mi.mesh])
	return res


## Puntos repartidos por la superficie de la pieza (en el mundo), según el área de cada triángulo.
func _puntos(mallas: Array, n: int) -> PackedVector3Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = 30
	var res: PackedVector3Array = []
	var tris: PackedVector3Array = []
	for m in mallas:
		for v in (m[3] as Mesh).get_faces():
			tris.append((m[1] as Transform3D) * v)
	var acumulada: PackedFloat32Array = []
	var total: float = 0.0
	for i in range(0, tris.size(), 3):
		total += (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i]).length() * 0.5
		acumulada.append(total)
	for _i in n:
		var t: int = mini(acumulada.bsearch(azar.randf() * total), acumulada.size() - 1) * 3
		var u: float = sqrt(azar.randf())
		var v: float = azar.randf()
		res.append(tris[t] * (1.0 - u) + tris[t + 1] * (u * (1.0 - v)) + tris[t + 2] * (u * v))
	return res


## ¿Está el punto metido en la pieza? Tiene superficie a los dos lados en los tres ejes.
func _dentro(p: Vector3, mallas: Array) -> bool:
	for m in mallas:
		if not (m[2] as AABB).has_point(p):
			continue
		var q: Vector3 = (m[1] as Transform3D).affine_inverse() * p
		var todos: bool = true
		for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			if (m[0] as TriangleMesh).intersect_ray(q, d).is_empty():
				todos = false
				break
		if todos:
			return true
	return false
