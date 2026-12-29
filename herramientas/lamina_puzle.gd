extends "res://herramientas/catalogo_jugar.gd"
## 10/12 · LÁMINA DE UN PUZLE DEL CATÁLOGO con la vista REAL del juego (ver `herramientas/generador_mapas/lamina_puzle.gd`, que dice qué lee de la plantilla y qué dibuja).
## Para cada plantilla: el generador la pone en un mapa de prueba (el de «Probar esta plantilla» del editor: antesala + sala con la puerta por el lado de `; entrada`; estilo = el de su `; prueba mapa estilo=`, su `; bioma` o ruinas), se exporta y se carga el nivel temporal, Mid se
## planta en la casilla de entrada mirando al norte (quieta), se esconde la interfaz, la cámara del juego (la misma inclinación, ortogonal) encuadra la plantilla entera con una casilla de margen,
## se espera ~1,5 s a que se asienten antorchas, agua y sombreadores y se fotografía. Después se compone la lámina de 1800 × 720 y se borra el nivel temporal.
## NECESITA VENTANA (no vale --headless: tiene que renderizar):
##   godot --path . --script res://herramientas/lamina_puzle.gd -- tres_brasas el_peso_de_dos        (uno o varios ids del catálogo)
## Escribe docs/laminas_puzles/<id>_juego.png (620 × 620) y docs/laminas_puzles/<id>.png (1800 × 720). El número de la esquina («01 / VISTA CENITAL») es el orden en la línea de órdenes.

const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")
const Dibujo = preload("res://herramientas/generador_mapas/lamina_dibujo.gd")
const LADO_VENTANA: int = 900                      ## se renderiza grande y se reduce a 620 (más limpio)
const ASENTAR_S: float = 1.5
const ALTO_MURO_VISTO: float = 0.0                 ## u: lo que se deja ver de la pared norte (0: se recorta con el encuadre)
const PAREDES_SS = preload("res://presentacion/paredes_stylescape.gd")
const LUZ_RELLENO: float = 6.0
const MARGEN_PIEZAS: float = 0.5                   ## casillas de aire alrededor de las piezas, la ruta y la entrada (sin pasar de la plantilla)
const ZOOM_AJUSTE: float = 0.92                    ## un poco más cerca de lo justo: Mid se lee mejor (se recorta una fracción de casilla del borde)
const ALTO_PARED_SALA: float = 2.2                 ## u: lo que se deja de la pared del fondo en la captura de una sala de enemigos
const INCLINACION_SALA: float = 25.0              ## grados desde la vertical (el juego, 45) en la captura de una sala de enemigos
const FILAS_DESPEJADAS: int = 5                    ## al sur de una sala de enemigos, sin árboles en su captura
const MARGEN: float = 0.12                          ## casillas de margen alrededor de la plantilla


func _escenario() -> void:
	prefijo = "CatLam%d_" % (OS.get_process_id() % 100000)
	_limpiar()
	_barrer_uid()
	var ids: PackedStringArray = PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("estilo="):
			_estilo_pedido = a.substr(7)                # `estilo=cueva|bosque|pantano|ruinas`: fuerza el estilo del mapa de la lámina
		else:
			ids.append(a)
	if ids.is_empty():
		print("uso: godot --path . --script res://herramientas/lamina_puzle.gd -- <id> [<id>…]")
		_ok("se ha dado al menos un id de plantilla", false)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Lamina.DIR))
	root.get_window().size = Vector2i(LADO_VENTANA, LADO_VENTANA)
	root.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await avanzar(3)
	var cat: Dictionary = Catalogo.todos()
	var i: int = 0
	for id in ids:
		i += 1
		if not cat.has(id):
			_ok("%s: la plantilla existe en el catálogo" % id, false)
			continue
		await _una(String(id), i, cat[id])
	_limpiar()
	_barrer_uid()


func _una(cid: String, n: int, e: Dictionary) -> void:
	var montado: bool = await _montar(cid, "L%d" % n, e)
	if not montado or _z == null or _o == Vector2i(-1, -1):
		_ok("%s: la plantilla se monta en un mapa de prueba" % cid, false, _error_caso)
		return
	# la plantilla puesta, la jugadora a la entrada
	var entrada: Vector2i = _c_entrada(e)
	colocar_jugador(entrada)
	var lado: String = Lamina.lado_entrada(e)
	var mira: Vector3 = Vector3(0, 0, -1) if lado == "s" else Vector3(Vector2(-Lamina.DIRS[lado]).x, 0, Vector2(-Lamina.DIRS[lado]).y)
	jugador.call("mirar_hacia", mira)
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.call("mirar", mira, 1.0)
	_esconder_interfaz()
	if Lamina.es_sala(e):
		_encuadrar_sala()
	else:
		_encuadrar(e)
	_dar_luz()
	_quitar_hierba(e)
	await avanzar_s(ASENTAR_S)
	_esconder_interfaz()                          # (por si algo ha creado una capa nueva al asentarse)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	_marcas = []
	if Lamina.es_sala(e):
		var recorte: Rect2i = _recorte_sala(img.get_size())
		_marcar(cid, recorte, img.get_size())
		img = img.get_region(recorte)
		img.resize(Lamina.TAM_JUEGO, roundi(Lamina.TAM_JUEGO * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_LANCZOS)
	else:
		var lado_c: int = mini(img.get_width(), img.get_height())
		img = img.get_region(Rect2i((img.get_width() - lado_c) / 2, (img.get_height() - lado_c) / 2, lado_c, lado_c))
		img.resize(Lamina.TAM_JUEGO, Lamina.TAM_JUEGO, Image.INTERPOLATE_LANCZOS)
	var ruta_j: String = ProjectSettings.globalize_path(Lamina.ruta_juego(cid))
	_ok("%s: captura del juego en %s" % [cid, Lamina.ruta_juego(cid)], img.save_png(ruta_j) == OK)
	# la lámina
	await _componer(cid, n, e, img)
	# se suelta el nivel temporal (el siguiente id monta el suyo)
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	_limpiar()
	_barrer_uid()


## El estilo del mapa de la lámina: el de su línea `; prueba mapa estilo=…`, si no el primer `; bioma`, si no «ruinas» (Pablo pinta sus láminas en ruinas).
## Sin el pack «Stylescape: Ruins» generado en esta máquina (`arte/stylescape/`, no va a git), «ruinas» sale sin muros: se cae a «cueva» y se avisa.
var _estilo_pedido: String = ""

func _estilo_de(e: Dictionary) -> String:
	var est: String = _estilo_pedido
	if est == "":
		var m: Dictionary = e.get("mapa", {})
		var b: Array = e.get("bioma", [])
		est = String(m["estilo"]) if m.has("estilo") else (String(b[0]) if not b.is_empty() else "ruinas")
	if est == "ruinas" and not PAREDES_SS.disponible():
		_aviso("estilo ruinas sin el pack Stylescape en esta máquina (arte/stylescape/piezas): la lámina se hace en «cueva»", "con `estilo=ruinas` se fuerza")
		return "cueva"
	return est


## Monta la plantilla como lo hace «Probar esta plantilla» del editor (`Generador.mapa_de_plantilla`: la antesala con el inicio y la sala de la plantilla, con la puerta por el lado de
## `; entrada`), exporta el nivel temporal, lo carga y deja listos `_z`, `_o`, `_tw` y `_th` (como `_caso` de catalogo_jugar.gd).
func _montar(cid: String, etiqueta: String, e: Dictionary) -> bool:
	Flags.nuevo()
	Estado.nuevo()
	_error_caso = ""
	var nombre: String = prefijo + etiqueta
	_nombres.append(nombre)
	_m = Generador.new().mapa_de_plantilla(cid, {"estilo": _estilo_de(e), "kit": "pruebas"})
	var info: Dictionary = _m.get("plantilla", {})
	if String(info.get("error", "")) != "":
		_error_caso = String(info["error"])
		return false
	_sala_id = int(info.get("sala", -1))
	var par: Dictionary = (_m["parametros"] as Dictionary).duplicate(true)
	par["nombre"] = nombre
	_m["parametros"] = par
	_th = int(e["alto"])
	_tw = int(e["ancho"])
	if String(e["estira"]) == "x":
		for s in _m["salas"]:
			if int(s["id"]) == _sala_id:
				_tw = (s["rect"] as Rect2i).size.x
	_o = _origen_generico(e)
	_abrir_entrada(e)
	if Lamina.es_sala(e):
		_despejar_delante()
	var res: Dictionary = Exportador.exportar(_m, true)
	_ok("%s: se exporta el mapa temporal %s" % [etiqueta, nombre], bool(res.get("ok", false)), str(res.get("error", "")))
	if not bool(res.get("ok", false)):
		_error_caso = "no se exporta el mapa: " + str(res.get("error", ""))
		return false
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar(Exportador.ruta_escena(nombre), true)
	if maqueta == null:
		_error_caso = "no carga la escena"
		return false
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("%s: el nivel monta sus piezas sin avisos" % etiqueta, _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "sin Puzle3D")
	if _z == null:
		_error_caso = "el nivel no trae Puzle3D"
	lanzador.tinta = null
	return _z != null


## La puerta de la lámina: el generador de una plantilla sola abre la puerta por donde le viene (casi siempre el este), pero la lámina enseña la entrada de `; entrada` (de serie el sur):
## desde la casilla de entrada hacia fuera se abre un tramo de dos casillas de pared, como el pasillo de una puerta. Solo cambia el plano del mapa temporal.
func _abrir_entrada(e: Dictionary) -> void:
	var lado: String = Lamina.lado_entrada(e)
	var d: Vector2i = Lamina.DIRS[lado]
	var loc: Vector2i = Lamina.casilla_entrada(e, _tw, _th)
	var c: Vector2i = _c(loc.x, loc.y)
	var filas: PackedStringArray = (_m["filas"] as PackedStringArray).duplicate()
	var abiertas: int = 0
	for _i in range(12):
		if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= filas[c.y].length():
			break
		if filas[c.y][c.x] == "#":
			filas[c.y] = filas[c.y].substr(0, c.x) + "." + filas[c.y].substr(c.x + 1)
			abiertas += 1
			if abiertas >= 2:
				break
		c += d
	_m["filas"] = filas


## 29/12 · En la lámina de una SALA DE ENEMIGOS, la masa de delante (al sur) se deja en suelo llano: sus árboles tapaban las últimas filas de la sala, a la jugadora
## y a quien estuviera cerca de la entrada. Solo cambia el plano del mapa temporal.
func _despejar_delante() -> void:
	var filas: PackedStringArray = (_m["filas"] as PackedStringArray).duplicate()
	for y in range(_o.y + _th, mini(_o.y + _th + FILAS_DESPEJADAS, filas.size() - 1)):      # (el borde del mapa tiene que seguir siendo pared)
		filas[y] = filas[y].substr(0, 1) + filas[y].substr(1, filas[y].length() - 2).replace("#", ".") + filas[y].right(1)
	_m["filas"] = filas


## La casilla del MAPA donde se para Mid: la de entrada de la plantilla; si no se pisa (pared, agua), la pisable más cercana.
func _c_entrada(e: Dictionary) -> Vector2i:
	var loc: Vector2i = Lamina.casilla_entrada(e, _tw, _th)
	var c: Vector2i = _c(loc.x, loc.y)
	if _pisa(c):
		return c
	var mejor: Vector2i = c
	var d_mejor: int = 1 << 30
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var q: Vector2i = c + Vector2i(dx, dy)
			if _pisa(q) and absi(dx) + absi(dy) < d_mejor:
				d_mejor = absi(dx) + absi(dy)
				mejor = q
	return mejor


## Una luz de relleno sobre la plantilla para que la lámina se lea (las salas de cueva y ruinas del juego son oscuras: la luz de verdad es la linterna de la jugadora y los braseros). No toca el entorno.
func _dar_luz() -> void:
	var cs: float = Terreno3D.casilla
	var luz: OmniLight3D = OmniLight3D.new()
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.light_energy = LUZ_RELLENO
	luz.omni_range = float(maxi(_tw, _th) + 6) * cs
	luz.shadow_enabled = false
	maqueta.add_child(luz)
	luz.global_position = Vector3((float(_o.x) + _tw * 0.5) * cs, 9.0, (float(_o.y) + _th * 0.5 + 1.5) * cs)


## La hierba suelta del suelo es decorado puro y tapa piezas (en la cueva, matas enteras sobre el plano): se esconde, salvo que el plano use hierba como pieza (letras de hierba o arbusto).
func _quitar_hierba(e: Dictionary) -> void:
	for f in (e["filas"] as Array):
		for ch in String(f):
			if "gvb,V".contains(ch):
				return
	for nombre in ["Hierba", "Rastrojo"]:
		var nd: Node3D = maqueta.get_node_or_null(nombre) as Node3D
		if nd != null:
			nd.visible = false


## Ninguna capa de interfaz (HUD, libro, vidas, velos): lo único que se ve es el mundo.
func _esconder_interfaz() -> void:
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if cam != null:
		cam.attributes = null                       # sin el desenfoque de inclinación (tilt-shift): la lámina se lee entera
	var cola: Array = [root]
	while not cola.is_empty():
		var nd: Node = cola.pop_back()
		if nd is CanvasLayer:
			(nd as CanvasLayer).visible = false
			continue
		for h in nd.get_children():
			cola.append(h)


## La cámara del juego (ortogonal, 45° desde la vertical, mirando al norte) a lo que pide la lámina: el foco y el zoom los lleva `camara_guion` (la API de la cámara guionizada de la maqueta).
## Se mide como `_encuadrar_tambien`: las esquinas de la plantilla + margen en el suelo, y las de la pared norte a su altura, proyectadas sobre los ejes de la cámara.
func _encuadrar(e: Dictionary) -> void:
	var cs: float = Terreno3D.casilla
	# lo que interesa de la sala: sus piezas, la entrada y la ruta, con un margen (nunca más que la plantilla entera)
	var lo: Vector2 = Vector2(_tw, _th)
	var hi: Vector2 = Vector2.ZERO
	var pts_i: Array = [Lamina.casilla_entrada(e, _tw, _th)]
	for p in Lamina.piezas(e, _tw, _th):
		if String(p["tipo"]) != "secuencia":
			pts_i.append(Vector2i(int(p["x"]), int(p["y"])))
			pts_i.append_array(p["celdas"])
	var filas: Array = Catalogo._filas_estiradas(e, _tw)
	for y in range(filas.size()):
		for x in range(String(filas[y]).length()):
			if String(filas[y])[x] == "T":
				pts_i.append(Vector2i(x, y))
	for tz in Lamina.ruta(e, _tw, _th)["trazos"]:
		pts_i.append(tz["a"])
		pts_i.append(tz["b"])
	for q in pts_i:
		lo = lo.min(Vector2(q))
		hi = hi.max(Vector2(q) + Vector2.ONE)
	lo = (lo - Vector2.ONE * MARGEN_PIEZAS).max(Vector2.ZERO)
	hi = (hi + Vector2.ONE * MARGEN_PIEZAS).min(Vector2(_tw, _th) + Vector2(0.0, 1.0))
	var x0: float = (float(_o.x) + lo.x - MARGEN) * cs
	var x1: float = (float(_o.x) + hi.x + MARGEN) * cs
	var z0: float = (float(_o.y) + lo.y - MARGEN) * cs
	var z1: float = (float(_o.y) + hi.y + MARGEN) * cs
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var b: Basis = cam.global_basis
	var der: Vector3 = b.x
	var arr: Vector3 = b.y
	var pts: Array[Vector3] = []
	for x in [x0, x1]:
		for z in [z0, z1]:
			pts.append(Vector3(x, 0.0, z))
		pts.append(Vector3(x, ALTO_MURO_VISTO + 0.9, z0))      # (un poco de altura al norte: cabezas de braseros y piezas altas)
	var lo2: Vector2 = Vector2(INF, INF)
	var hi2: Vector2 = Vector2(-INF, -INF)
	for p in pts:
		var q: Vector2 = Vector2(p.dot(der), p.dot(arr))
		lo2 = lo2.min(q)
		hi2 = hi2.max(q)
	var zoom: float = maxf(hi2.x - lo2.x, hi2.y - lo2.y) * ZOOM_AJUSTE
	var centro: Vector2 = (lo2 + hi2) * 0.5
	var foco0: Vector3 = Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	var foco: Vector3 = foco0 + der * (centro.x - foco0.dot(der)) + arr * (centro.y - foco0.dot(arr))
	maqueta.call("camara_guion", foco, zoom, 400.0)


## 29/12 · Las ocho esquinas de una SALA DE ENEMIGOS: de muro a muro (medio muro de aire a los lados) y con el alto de la pared del fondo.
func _esquinas_sala() -> Array[Vector3]:
	var cs: float = Terreno3D.casilla
	var pts: Array[Vector3] = []
	for x in [_o.x - 0.25, _o.x + _tw + 0.25]:
		pts.append(Vector3(x * cs, 0.0, _o.y * cs))
		pts.append(Vector3(x * cs, ALTO_PARED_SALA, _o.y * cs))
		pts.append(Vector3(x * cs, 0.0, (_o.y + _th + 0.4) * cs))
	return pts


func _encuadrar_sala() -> void:
	maqueta.set("_incl", INCLINACION_SALA)          # más desde arriba: los árboles de delante no tapan la sala y sale más alta
	maqueta.call("_colocar_camara")
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var der: Vector3 = cam.global_basis.x
	var arr: Vector3 = cam.global_basis.y
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	var medio: Vector3 = Vector3.ZERO
	var pts: Array[Vector3] = _esquinas_sala()
	for p in pts:
		var q: Vector2 = Vector2(p.dot(der), p.dot(arr))
		lo = lo.min(q)
		hi = hi.max(q)
		medio += p / pts.size()
	var centro: Vector2 = (lo + hi) * 0.5
	var foco: Vector3 = medio + der * (centro.x - medio.dot(der)) + arr * (centro.y - medio.dot(arr))
	maqueta.call("camara_guion", foco, maxf(hi.x - lo.x, hi.y - lo.y), 400.0)


## El trozo de la imagen donde está la sala (la ventana es cuadrada y la sala, apaisada: lo de arriba y abajo es bosque).
func _recorte_sala(tam: Vector2i) -> Rect2i:
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var k: Vector2 = Vector2(tam) / root.get_viewport().get_visible_rect().size
	var r: Rect2 = Rect2()
	var primero: bool = true
	for p in _esquinas_sala():
		var q: Vector2 = cam.unproject_position(p) * k
		if primero:
			r = Rect2(q, Vector2.ZERO)
			primero = false
		else:
			r = r.expand(q)
	return Rect2i(r).intersection(Rect2i(Vector2i.ZERO, tam))


## Los personajes de una sala se ven diminutos desde arriba: la lámina señala sobre la captura dónde empieza cada enemigo (fracciones del recorte).
var _marcas: Array = []

func _marcar(cid: String, recorte: Rect2i, tam: Vector2i) -> void:
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var k: Vector2 = Vector2(tam) / root.get_viewport().get_visible_rect().size
	for m in Lamina.enemigos_en(Catalogo.texto_de(cid)):
		var c: Vector2i = _c((m[1] as Vector2i).x, (m[1] as Vector2i).y)
		var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 0.6)
		_marcas.append([m[0], (cam.unproject_position(p) * k - Vector2(recorte.position)) / Vector2(recorte.size)])


## Compone la lámina en un SubViewport de 1800 × 720 y la guarda.
func _componer(cid: String, n: int, e: Dictionary, captura: Image) -> void:
	var sv: SubViewport = SubViewport.new()
	sv.size = Lamina.TAM_LAMINA
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var dib: Dibujo = Dibujo.new()
	sv.add_child(dib)
	dib.preparar(e, n, ImageTexture.create_from_image(captura), _tw)
	dib.marcas = _marcas
	await avanzar(4)
	var lam: Image = sv.get_texture().get_image()
	var ruta: String = ProjectSettings.globalize_path(Lamina.ruta_lamina(cid))
	_ok("%s: lámina %s (%d × %d)" % [cid, Lamina.ruta_lamina(cid), lam.get_width(), lam.get_height()], lam.save_png(ruta) == OK)
	sv.queue_free()
	await avanzar(2)


## Los `.uid` que `Exportador.exportar` deja del nivel temporal.
func _barrer_uid() -> void:
	for carpeta in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS]:
		var d: DirAccess = DirAccess.open(carpeta)
		if d == null:
			continue
		for f in d.get_files():
			if f.contains(prefijo) and f.ends_with(".uid"):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(carpeta + f))
