extends SceneTree

## HOJAS DE CONTACTO (2/12/2026) de un pack generado con herramientas/generar_piezas_pack_ue.gd: todas sus piezas sobre un suelo neutro,
## con su nombre, agrupadas por carpeta del pack y por tamaño, para verlas de un vistazo y decidir qué se usa. No toca nada del juego.
## En cada hoja hay una cápsula roja de 1 u (la altura de la jugadora) y un cuadrado blanco de 2,3 u (una casilla).
## NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_muestrario_pack_ue.gd -- fantasy_env
##   godot --path . --script res://herramientas/captura_muestrario_pack_ue.gd -- stylescape_hd
## Fotos en docs/capturas/packs_2026-12-02/<pack>/ y un hojas.json con qué pieza sale en cada foto.

const DIR: String = "res://docs/capturas/packs_2026-12-02/"
const TAM := Vector2i(1920, 1080)
## Clases de tamaño (por la mayor medida, en u): así una hoja no mezcla una moneda con un árbol.
const CLASES: Array = [["pequenas", 0.0, 1.2], ["medianas", 1.2, 5.0], ["grandes", 5.0, 20.0], ["enormes", 20.0, 1.0e9]]
const POR_HOJA: int = 24
const INCLINACION: float = 35.0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		print("FALLO  di qué pack")
		quit(1)
		return
	_hacer(args[0])


func _hacer(pack: String) -> void:
	var raiz: String = "res://arte/%s/" % pack
	if not FileAccess.file_exists(raiz + "indice.json"):
		print("FALLO  no hay %sindice.json: antes, generar_piezas_pack_ue.gd" % raiz)
		quit(1)
		return
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raiz + "indice.json"))
	var dir: String = DIR + pack
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	await process_frame          # en _initialize la ventana todavía no está en el árbol
	root.size = TAM
	var mundo := Node3D.new()
	root.add_child(mundo)
	_decorado(mundo)
	# grupos: carpeta del pack x clase de tamaño
	var grupos: Dictionary = {}
	for id in indice:
		var d: Dictionary = indice[id]
		var c: Array = d["caja"]
		var mayor: float = maxf(float(c[3]), maxf(float(c[4]), float(c[5])))
		var clase: String = "pequenas"
		for cl in CLASES:
			if mayor >= float(cl[1]) and mayor < float(cl[2]):
				clase = String(cl[0])
		var carpeta: String = String(d["carpeta"]).replace("/", "_").to_lower()
		var k: String = carpeta + "__" + clase
		if not grupos.has(k):
			grupos[k] = []
		(grupos[k] as Array).append(id)
	var hojas: Dictionary = {}
	var claves: Array = grupos.keys()
	claves.sort()
	for k in claves:
		var ids: Array = grupos[k]
		ids.sort()
		var parte: int = 0
		while parte * POR_HOJA < ids.size():
			var trozo: Array = ids.slice(parte * POR_HOJA, (parte + 1) * POR_HOJA)
			var nombre: String = String(k) + ("" if ids.size() <= POR_HOJA else "_%d" % (parte + 1))
			await _hoja(mundo, raiz, indice, trozo, "%s/%s.png" % [dir, nombre])
			hojas[nombre + ".png"] = trozo
			parte += 1
	var f := FileAccess.open(dir + "/hojas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(hojas, " "))
	f.close()
	print("RESULTADO %s hojas=%d piezas=%d" % [pack, hojas.size(), indice.size()])
	quit(0)


func _decorado(mundo: Node3D) -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sol.light_energy = 1.3
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 400.0
	mundo.add_child(sol)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.62, 0.70, 0.78)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.75, 0.80, 0.88)
	amb.ambient_light_energy = 0.55
	amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = amb
	mundo.add_child(we)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(4000, 4000)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.36, 0.38, 0.34)
	ms.roughness = 1.0
	suelo.material_override = ms
	suelo.position.y = -0.002
	mundo.add_child(suelo)


func _hoja(mundo: Node3D, raiz: String, indice: Dictionary, ids: Array, ruta_foto: String) -> void:
	var nodo := Node3D.new()
	mundo.add_child(nodo)
	# anchos y reparto en filas: se llena una fila hasta un ancho objetivo (para que la hoja salga apaisada)
	var total: float = 0.0
	var mayor_alto: float = 0.0
	for id in ids:
		var c: Array = indice[id]["caja"]
		total += maxf(float(c[3]), 0.6) + 0.5
		mayor_alto = maxf(mayor_alto, float(c[4]))
	var margen: float = clampf(mayor_alto * 0.12, 0.35, 6.0)
	var ancho_fila: float = maxf(sqrt(total * (maxf(mayor_alto, 1.0) + margen) * 2.6), 6.0)
	# la referencia de escala, lo primero de la hoja
	var ref: Array = _referencia(nodo)
	var caja_total := AABB(Vector3(0, 0, -1.2), Vector3(3.4, 1.0, 2.4))
	# 1.º repartir en filas (la primera empieza después de la referencia)
	var filas: Array = [[]]
	var x: float = 3.4 + margen
	for id in ids:
		var ancho_p: float = maxf(float(indice[id]["caja"][3]), 0.6)
		if x + ancho_p > ancho_fila and not (filas[-1] as Array).is_empty():
			filas.append([])
			x = 0.0
		(filas[-1] as Array).append(id)
		x += ancho_p + margen
	# 2.º colocar: cada fila se separa de la anterior lo que haga falta para que sus piezas, vistas desde la cámara inclinada,
	# no tapen la fila de detrás (una altura h ocupa en pantalla lo mismo que h / tan(inclinación) de fondo)
	var por_altura: float = 1.0 / tan(deg_to_rad(INCLINACION))
	var z: float = 0.0
	var fondo_anterior: float = 2.4
	for nf in range(filas.size()):
		var fila: Array = filas[nf]
		var alto_fila: float = 1.0 if nf == 0 else 0.0
		var fondo_fila: float = 0.0
		for id in fila:
			alto_fila = maxf(alto_fila, float(indice[id]["caja"][4]))
			fondo_fila = maxf(fondo_fila, maxf(float(indice[id]["caja"][5]), 0.6))
		if nf > 0:
			z += fondo_anterior * 0.5 + 0.9 + alto_fila * por_altura + fondo_fila * 0.5
		fondo_anterior = fondo_fila
		x = (3.4 + margen) if nf == 0 else 0.0
		for id in fila:
			x = _colocar(nodo, raiz, indice, String(id), x, z, margen, caja_total)
			caja_total = nodo.get_meta("caja_total")
	_encuadrar(nodo, caja_total, ref, ruta_foto)
	for i in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ruta_foto)
	print("captura: %s (%d piezas)" % [ruta_foto, ids.size()])
	nodo.queue_free()
	await process_frame
	await process_frame


## Pone la pieza `id` con su borde izquierdo en `x` y devuelve la x de la siguiente. Deja la caja acumulada en el meta `caja_total`.
func _colocar(nodo: Node3D, raiz: String, indice: Dictionary, id: String, x: float, z: float, margen: float, caja_total: AABB) -> float:
	nodo.set_meta("caja_total", caja_total)
	var c: Array = indice[id]["caja"]
	var ancho: float = maxf(float(c[3]), 0.6)
	var fondo: float = maxf(float(c[5]), 0.6)
	var ps: PackedScene = load(raiz + "piezas/" + String(id) + ".tscn") as PackedScene
	if ps == null:
		print("sin pieza: ", id)
		return x
	var inst: Node3D = ps.instantiate() as Node3D
	# centrar la caja de la pieza en su hueco (el pivote de muchas piezas no está en el centro)
	var cx: float = float(c[0]) + float(c[3]) * 0.5
	var cz: float = float(c[2]) + float(c[5]) * 0.5
	inst.position = Vector3(x + ancho * 0.5 - cx, -float(c[1]), z - cz)
	nodo.add_child(inst)
	var et := Label3D.new()
	et.text = String(id).substr(String(id).find("_") + 1) + "\n%.1f x %.1f u" % [maxf(float(c[3]), float(c[5])), float(c[4])]
	et.font_size = 32
	et.outline_size = 10
	et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	et.no_depth_test = true
	et.position = Vector3(x + ancho * 0.5, 0.02, z + fondo * 0.5 + 0.3)
	et.set_meta("etiqueta", true)
	nodo.add_child(et)
	nodo.set_meta("caja_total", caja_total.merge(AABB(Vector3(x, 0, z - fondo * 0.5), Vector3(ancho, float(c[4]), fondo + 0.9))))
	return x + ancho + margen


## Cámara ortográfica inclinada que encuadra todo, y etiquetas a un tamaño que se lea igual en una hoja de monedas y en una de árboles.
func _encuadrar(nodo: Node3D, caja_total: AABB, ref: Array, _ruta_foto: String) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	nodo.add_child(cam)
	var a: float = deg_to_rad(INCLINACION)
	var mira := Vector3(0.0, -sin(a), -cos(a))
	var base := Basis.looking_at(mira, Vector3.UP)
	var minimo := Vector2(1.0e9, 1.0e9)
	var maximo := Vector2(-1.0e9, -1.0e9)
	for i in range(8):
		var p: Vector3 = caja_total.get_endpoint(i)
		var v := Vector2(p.dot(base.x), p.dot(base.y))
		minimo = minimo.min(v)
		maximo = maximo.max(v)
	var aspecto: float = float(TAM.x) / float(TAM.y)
	cam.size = maxf(maximo.y - minimo.y, (maximo.x - minimo.x) / aspecto) * 1.12
	var centro: Vector3 = base.x * (minimo.x + maximo.x) * 0.5 + base.y * (minimo.y + maximo.y) * 0.5
	cam.global_transform = Transform3D(base, centro - mira * 1500.0)
	cam.far = 4000.0
	cam.current = true
	for et in nodo.get_children():
		if et is Label3D:
			(et as Label3D).pixel_size = cam.size / 1080.0 * (0.62 if et.has_meta("etiqueta") else 0.7)
	for n in ref:
		(n as Node3D).visible = true


## Cápsula de 1 u (jugadora) dentro de un cuadrado de 2,3 u (una casilla).
func _referencia(nodo: Node3D) -> Array:
	var capsula := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.0
	cm.radius = 0.18
	capsula.mesh = cm
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(0.85, 0.15, 0.12)
	capsula.material_override = rojo
	capsula.position = Vector3(1.55, 0.5, 0.0)
	nodo.add_child(capsula)
	var casilla := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 2.3)
	casilla.mesh = pm
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.92, 0.92, 0.88)
	casilla.material_override = blanco
	casilla.position = Vector3(1.55, 0.004, 0.0)
	nodo.add_child(casilla)
	var et := Label3D.new()
	et.text = "1 u · casilla 2,3 u"
	et.font_size = 32
	et.outline_size = 10
	et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	et.no_depth_test = true
	et.position = Vector3(1.55, 0.02, 1.45)
	nodo.add_child(et)
	return [capsula, casilla]
