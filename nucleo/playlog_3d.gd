class_name PlayLog3D
extends Node

## MEDICIONES DEL TEST 3 (4.5). Dueño: Juego.
##
## Qué mide, sin tocar PlayLog (el del 2D, que se usa tal cual: volcado a user://playtest_logs):
##   - gestos reconocidos / rechazados / confundidos (los cuenta Lanzador3D al entrar por add_gesture y add_sigil)
##   - manifestaciones por hechizo y las vivas a la vez (máximo)
##   - milisegundos por fotograma (media, p95 y peor de los últimos 300), VRAM, llamadas de dibujo
##   - casillas vivas (estado del suelo + tierra + hielo) y nodos
##   - errores y avisos de la consola (se capturan con un Logger y se apuntan en el diario)
##
## Panel F12: lo enseña y lo esconde. Al cerrar el juego escribe una línea "resumen_3d" en el diario, que es
## lo que se pega en la tabla de medición de DISENO_FUTURO.md §0.
##
## Se usa desde cualquier sitio con las funciones estáticas:  PlayLog3D.gesto("rechazado", "hueco ocupado")

const VENTANA: int = 300
const MAX_ERRORES_VISTOS: int = 6

static var gestos: Dictionary = {"reconocido": 0, "rechazado": 0, "confundido": 0}
static var detalle_gestos: Dictionary = {}          ## "clase|texto" -> veces
static var lanzamientos: int = 0
static var manifestaciones_total: int = 0
static var manifestaciones_max: int = 0
static var por_forma: Dictionary = {}               ## forma -> veces
static var por_elemento: Dictionary = {}            ## elemento -> veces
static var errores_total: int = 0
static var avisos_total: int = 0
static var instancia: PlayLog3D = null

var lanz: Node = null            ## Lanzador3D (para las manifestaciones vivas y las casillas)
var mundo: Node = null           ## PruebaTest2

var _ms: PackedFloat32Array = PackedFloat32Array()
var _i: int = 0
var _panel: Label = null
var _capa: CanvasLayer = null
var _captura: Captura = null
var _t_panel: float = 0.0
var _t_vivas: float = 0.0
var _vivas_max: int = 0
var _vram_max: float = 0.0
var _resumen_hecho: bool = false
var _colisiones_visibles: bool = false
var _t_colisiones: float = 0.0
var _pool_col: Array[MeshInstance3D] = []
var _caja_col: BoxMesh = null
var _mat_col: Dictionary = {}
var _pool_forma: Array[MeshInstance3D] = []      ## 20/10: las formas REALES de lo que bloquea (cajas y cilindros planos), no la casilla
var _malla_caja: BoxMesh = null
var _malla_cil: CylinderMesh = null


## --- Registro (estático) ---

static func gesto(clase: String, texto: String = "") -> void:
	gestos[clase] = int(gestos.get(clase, 0)) + 1
	var k: String = "%s|%s" % [clase, texto.left(60)]
	detalle_gestos[k] = int(detalle_gestos.get(k, 0)) + 1
	PlayLog.event("gesto_3d", {"clase": clase, "detalle": texto.left(80)})


static var por_forma_interna: Dictionary = {}

static func forma_jugada(glifos: Variant) -> String:
	var g: Array = []
	for id in glifos:
		g.append({"linea_x": "haz", "linea": "haz", "linea_z": "muro"}.get(id, id))
	if g.has("muro") and g.count("muro") >= g.count("haz") and not g.has("suelo"):
		return "muro"
	if g.has("haz") and not g.has("flecha"):
		return "haz"
	for id in ["suelo", "rebote", "buscar", "perforar", "retorno", "flecha", "raido"]:
		if g.has(id):
			return String(id)
	return "toque" if g.is_empty() else String(g[0])


static func manifestaciones(n: int, forma: String, elemento: String, glifos: Variant = null) -> void:
	por_forma_interna[forma] = int(por_forma_interna.get(forma, 0)) + 1
	if glifos != null:
		forma = forma_jugada(glifos)
	lanzamientos += 1
	manifestaciones_total += n
	manifestaciones_max = maxi(manifestaciones_max, n)
	por_forma[forma] = int(por_forma.get(forma, 0)) + 1
	por_elemento[elemento] = int(por_elemento.get(elemento, 0)) + 1


static func reiniciar() -> void:
	gestos = {"reconocido": 0, "rechazado": 0, "confundido": 0}
	detalle_gestos.clear()
	lanzamientos = 0
	manifestaciones_total = 0
	manifestaciones_max = 0
	por_forma.clear()
	por_forma_interna.clear()
	por_elemento.clear()
	errores_total = 0
	avisos_total = 0


## Pone el medidor en el árbol. Lo llama Jugador3D.montar().
static func montar(p_mundo: Node, p_lanz: Node) -> PlayLog3D:
	reiniciar()
	var p := PlayLog3D.new()
	p.name = "PlayLog3D"
	p.mundo = p_mundo
	p.lanz = p_lanz
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p_mundo.add_child(p)
	return p


func _ready() -> void:
	instancia = self
	_ms.resize(VENTANA)
	_captura = Captura.new()
	OS.add_logger(_captura)
	_capa = CanvasLayer.new()
	_capa.layer = 30
	add_child(_capa)
	_panel = Label.new()
	_panel.position = Vector2(12.0, 150.0)
	_panel.add_theme_font_size_override("font_size", 14)
	_panel.add_theme_color_override("font_outline_color", Color.BLACK)
	_panel.add_theme_constant_override("outline_size", 6)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_panel)
	get_tree().set_auto_accept_quit(false)
	PlayLog.event("medicion_3d_activa", {"ventana": VENTANA})
	_metricas_inicio()


## --- 17/12/2026 · MÉTRICAS DE JUEGO (Pablo: «añade métricas en el nivel para ver mis acciones») ---
## Lo que no dice el chat: con qué entra en cada nivel, qué consigue y cuándo (flags: cofres, puzles, jefes), y por dónde anda (posición cada
## PASO_RECORRIDO s). Lo resume herramientas/metricas_partida.py. Las acciones (hechizos, golpes, daños) ya las apuntaban los demás.
const PASO_RECORRIDO: float = 2.0
var _t_recorrido: float = 0.0


func _metricas_inicio() -> void:
	PlayLog.event("nivel_info", {"nivel": String(mundo.get("nivel")) if mundo != null and mundo.get("nivel") != null else "",
		"kit": Lanzador3D.progresion_de(mundo), "sellos": Array(Repertoire.active_elements()), "glifos": Array(Repertoire.active_sigils()),
		"huecos": Repertoire.max_sigils_per_page, "paginas": Repertoire.max_pages,      # la vida va en cada «pos» (aquí la jugadora aún no está)
		"version": version_juego(), "prueba": es_prueba(get_tree())}.merged(cofres_al_entrar(String(mundo.get("nivel")) if mundo != null and mundo.get("nivel") != null else "")))
	if not Flags.i().flag_cambio.is_connected(_al_cambiar_flag):
		Flags.i().flag_cambio.connect(_al_cambiar_flag)


## 30/12/2026 (I-7): niveles con cofres que pone su guion y no el mapa: de ellos no se apunta nada (el resumen dice «no se sabe» en vez de un total corto).
const NIVELES_COFRES_DE_GUION: PackedStringArray = ["MonteSumicio"]
const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/%s.txt"      # la de Zonas3D, repetida: el núcleo no depende de presentación
static var _version: Variant = null


## 30/12/2026 (I-7): los cofres del mapa (su flag `abierto=`) y los que ya estaban abiertos al entrar, para no contar como ignorados los de otra sesión. {} = no se sabe.
static func cofres_al_entrar(nivel: String) -> Dictionary:
	var ruta: String = RUTA_MAPA % nivel
	if nivel in NIVELES_COFRES_DE_GUION or not FileAccess.file_exists(ruta):
		return {}
	var todos: Array = []
	for bruta in FileAccess.get_file_as_string(ruta).split("\n"):
		var p: PackedStringArray = bruta.strip_edges().split(" ", false)
		if p.size() < 4 or p[0] != ";" or p[1] != "pieza" or p[3] != "cofre":
			continue
		for campo in p:
			if campo.begins_with("abierto="):
				todos.append(campo.trim_prefix("abierto="))
	# Al continuar, este evento sale antes de `Partida.aplicar_continuar`: lo abierto es lo del archivo que se va a cargar, no lo que hay en memoria.
	var guardadas: Variant = null
	if Partida.continuar:
		var d: Dictionary = Partida.leer(Partida.ranura_a_cargar if Partida.ranura_a_cargar >= 0 else Partida.ranura_actual)
		if d.get("flags") is Dictionary:
			guardadas = d["flags"]
	var abiertos: Array = todos.filter(func(f: String) -> bool: return (guardadas as Dictionary).has(f) if guardadas != null else Flags.i().tiene(f))
	return {"cofres": todos, "cofres_total": todos.size(), "cofres_abiertos": abiertos}


## 30/12/2026 (I-7): con qué código se jugó. En el editor, el hash corto leído de .git (sin lanzar git); exportado, la versión del proyecto. "" = no se sabe.
static func version_juego() -> String:
	if _version == null:
		_version = hash_git(ProjectSettings.globalize_path("res://")) if OS.has_feature("editor") \
				else String(ProjectSettings.get_setting("application/config/version", ""))
	return _version


## 30/12/2026 (I-7): true si la partida la lleva una prueba y no una persona, para que el resumen no la tome por la última jugada. Los `herramientas/jugar_*.gd` también
## arrancan con su propio árbol, pero son para que juegue Pablo.
static func es_prueba(arbol: SceneTree) -> bool:
	var guion: Script = arbol.get_script()
	return guion != null and not guion.resource_path.get_file().begins_with("jugar_")


static func hash_git(raiz: String) -> String:
	var git: String = raiz.path_join(".git")
	if FileAccess.file_exists(git):                # copia de trabajo aparte (worktree): `.git` es un archivo que dice dónde está
		git = FileAccess.get_file_as_string(git).strip_edges().trim_prefix("gitdir: ")
		if git.is_relative_path():
			git = raiz.path_join(git)
	var cabeza: String = FileAccess.get_file_as_string(git.path_join("HEAD")).strip_edges()
	if not cabeza.begins_with("ref: "):
		return cabeza.left(9)
	var ref: String = cabeza.trim_prefix("ref: ")
	var comun: String = git
	if FileAccess.file_exists(git.path_join("commondir")):
		comun = git.path_join(FileAccess.get_file_as_string(git.path_join("commondir")).strip_edges()).simplify_path()
	if FileAccess.file_exists(comun.path_join(ref)):
		return FileAccess.get_file_as_string(comun.path_join(ref)).strip_edges().left(9)
	for linea in FileAccess.get_file_as_string(comun.path_join("packed-refs")).split("\n"):
		if linea.strip_edges().ends_with(" " + ref):
			return linea.left(9)
	return ""


## 30/12/2026 (I-7): lo que aún está contando al irse (libro abierto y zona en curso). Cada cosa se apunta una sola vez.
func _cerrar_cuentas() -> void:
	Estadisticas.libro_cerrado()
	if is_inside_tree():
		get_tree().call_group("zonas_diario", "cerrar_zona")


func _al_cambiar_flag(nombre: String, valor: Variant) -> void:
	PlayLog.event("flag", {"nombre": nombre, "valor": valor, "celda": _celda_jugadora()})


func _recorrido(delta: float) -> void:
	_t_recorrido += delta
	if _t_recorrido < PASO_RECORRIDO:
		return
	_t_recorrido = 0.0
	var c: Array = _celda_jugadora()
	if not c.is_empty():
		PlayLog.event("pos", {"celda": c, "vida": _vida_jugadora()})


func _jugadora() -> Node3D:
	if mundo == null:
		return null
	var j: Variant = mundo.get("_jugador")
	return j as Node3D if j is Node3D and is_instance_valid(j) else null


func _celda_jugadora() -> Array:
	var j: Node3D = _jugadora()
	if j == null:
		return []
	var c: Vector2i = Terreno3D.celda_de(j.position)
	return [c.x, c.y]


func _vida_jugadora() -> float:
	var j: Node3D = _jugadora()
	return snappedf(float(j.get("vida")), 0.1) if j != null and j.get("vida") != null else -1.0


func _exit_tree() -> void:
	Estadisticas.libro_cerrado()      # 30/12/2026: viajar, salir al menú o cargar con el libro abierto; la zona la cierra Zonas3D al salir del árbol
	if Flags.i().flag_cambio.is_connected(_al_cambiar_flag):
		Flags.i().flag_cambio.disconnect(_al_cambiar_flag)
	if _captura != null:
		OS.remove_logger(_captura)
		_captura = null
	if instancia == self:
		instancia = null
		# 22/12/2026: `_ready` apaga el cierre automático para guardar antes de salir. Fuera de un nivel (el menú principal) nadie atiende la X de
		# la ventana, así que se devuelve a su valor de siempre; si entra un nivel nuevo, su propio `_ready` vuelve a apagarlo.
		if is_inside_tree():
			get_tree().set_auto_accept_quit(true)


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		cerrar_juego(get_tree())


## 22/12/2026: UNA sola salida para «Salir» de la pausa y la X de la ventana. Guarda en la ranura «auto» (`Partida.guardar_al_cerrar`: no durante un viaje ni con
## la jugadora en el aire, nadando o en pleno combate de jefe), escribe el resumen de métricas y cierra. Antes ninguna de las dos guardaba y un cuelgue o un cierre
## en la cueva (donde aún no hay ranura) lo perdía todo.
static func cerrar_juego(arbol: SceneTree) -> void:
	if arbol == null:
		return
	Partida.guardar_al_cerrar(arbol)
	if instancia != null and is_instance_valid(instancia):
		instancia.escribir_resumen()
	arbol.quit()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F12:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F10 and Repertoire.teclas_de_prueba():      # 22/12/2026: ver colisiones es de laboratorio; F12 se queda
		_colisiones_visibles = not _colisiones_visibles
		if _colisiones_visibles:
			_t_colisiones = 99.0       # redibuja ya
		else:
			_borrar_colisiones()
		PlayLog.event("ver_colisiones", {"activo": _colisiones_visibles})
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Milisegundos de RELOJ por fotograma (no de juego): con el modo lanzar a 0,7 el delta ya viene escalado.
	var real: float = delta / maxf(Engine.time_scale, 0.01) * 1000.0
	_ms[_i % VENTANA] = real
	_i += 1
	if not get_tree().paused:
		_recorrido(delta)
	_t_vivas += delta
	if _t_vivas >= 0.5:
		_t_vivas = 0.0
		_vivas_max = maxi(_vivas_max, casillas_vivas())
		_vram_max = maxf(_vram_max, float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0)
		_volcar_errores()
	if _colisiones_visibles:
		_t_colisiones += delta
		if _t_colisiones >= 0.3:
			_t_colisiones = 0.0
			_pintar_colisiones()
	_t_panel += delta
	if _panel.visible and _t_panel >= 0.25:
		_t_panel = 0.0
		_panel.text = texto_panel()


## --- F10: dibuja lo que BLOQUEA el paso del jugador, alrededor de él ---
## rojo = casilla bloqueada del mapa (objeto, pared, arbusto) · naranja = hierba crecida (sólida) ·
## violeta = tierra/columna (nivel ≥ 1; se sube saltando) · azul = agua (se nada) · cian = hielo (se pisa).
## 20/10 (Pablo: colisiones cercanas al modelo y no a la cuadrícula): una casilla bloqueada cuya forma real se conoce («parcial») ya NO se pinta entera en
## rojo: se dibuja la forma que choca de verdad (verde: caja, cilindro o círculo de huella), que es lo que rozan el jugador y los goblins. El rojo queda
## solo para lo que sigue siendo la casilla entera (muros, telaraña, lo creado jugando, agua/borde). El cuerpo del jugador añade 0,3 u alrededor de la forma.
const RADIO_COLISIONES: int = 7

func _material_col(clave: String, color: Color) -> StandardMaterial3D:
	if not _mat_col.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		_mat_col[clave] = m
	return _mat_col[clave]


func _borrar_colisiones() -> void:
	for n in _pool_col:
		if is_instance_valid(n):
			n.visible = false
	for n in _pool_forma:
		if is_instance_valid(n):
			n.visible = false


## Una forma plana (alto 0,06) en el suelo: `cil` = círculo de ese radio (r), si no una caja de `tam` (x, z) girada `giro` rad.
func _pintar_forma(usados: int, centro: Vector3, tam: Vector2, giro: float, cil: bool) -> int:
	if _malla_caja == null:
		_malla_caja = BoxMesh.new()
		_malla_caja.size = Vector3.ONE
		_malla_cil = CylinderMesh.new()
		_malla_cil.top_radius = 1.0
		_malla_cil.bottom_radius = 1.0
		_malla_cil.height = 1.0
	var mi: MeshInstance3D
	if usados < _pool_forma.size():
		mi = _pool_forma[usados]
	else:
		mi = MeshInstance3D.new()
		mundo.add_child(mi)
		_pool_forma.append(mi)
	mi.mesh = _malla_cil if cil else _malla_caja
	mi.material_override = _material_col("forma", Color(0.1, 1.0, 0.3, 0.55))
	mi.transform = Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(Vector3(tam.x, 0.06, tam.y)), centro)
	mi.visible = true
	return usados + 1


## Las formas reales de las casillas «parciales» cercanas: huellas (círculos) si la solidez es por casillas, cuerpos de la capa sólida si es por nodos.
func _pintar_formas(c0: Vector2i) -> void:
	var usados: int = 0
	var alcance: float = float(RADIO_COLISIONES) * Terreno3D.casilla
	var y: float = Terreno3D.y_pies(c0) + 0.15
	var por_nodos: bool = Terreno3D.fuente is Terreno3D.FuenteNodos
	for celda in ({} if por_nodos else Terreno3D.huellas):
		var cc: Vector2i = celda
		if absi(cc.x - c0.x) > RADIO_COLISIONES or absi(cc.y - c0.y) > RADIO_COLISIONES or not Terreno3D.es_parcial(cc):
			continue
		for h in (Terreno3D.huellas[cc] as Array):
			var hv: Vector3 = h
			usados = _pintar_forma(usados, Vector3(hv.x, Terreno3D.y_pies(cc) + 0.15, hv.y), Vector2(hv.z, hv.z), 0.0, true)
	# 20/12: los cascos del modelo del decorado (Terreno3D.huellas_poli), como la caja de cada casco en planta (una casilla puede repetir el de una pieza vecina)
	var vistos: Dictionary = {}
	for celda2 in ({} if por_nodos else Terreno3D.huellas_poli):
		var cc2: Vector2i = celda2
		if absi(cc2.x - c0.x) > RADIO_COLISIONES or absi(cc2.y - c0.y) > RADIO_COLISIONES:
			continue
		for poli in (Terreno3D.huellas_poli[cc2] as Array):
			var r2 := Rect2((poli as PackedVector2Array)[0], Vector2.ZERO)
			for v in (poli as PackedVector2Array):
				r2 = r2.expand(v)
			if vistos.has(r2):
				continue
			vistos[r2] = true
			usados = _pintar_forma(usados, Vector3(r2.get_center().x, Terreno3D.y_pies(cc2) + 0.15, r2.get_center().y), r2.size, 0.0, false)
	var centro_j: Vector3 = ((mundo.get("_jugador") as Node3D).position)
	for b in mundo.get_tree().get_nodes_in_group("bloquea"):
		if not (b is CollisionObject3D) or not is_instance_valid(b):
			continue
		var cb: Node3D = b as Node3D
		if Vector2(cb.global_position.x - centro_j.x, cb.global_position.z - centro_j.z).length() > alcance:
			continue
		for h in cb.get_children():
			if not (h is CollisionShape3D) or (h as CollisionShape3D).shape == null:
				continue
			var cs: CollisionShape3D = h as CollisionShape3D
			var g: Transform3D = cs.global_transform
			var giro: float = g.basis.get_euler().y
			var centro := Vector3(g.origin.x, y, g.origin.z)
			if cs.shape is BoxShape3D:
				var sz: Vector3 = (cs.shape as BoxShape3D).size
				usados = _pintar_forma(usados, centro, Vector2(sz.x, sz.z), giro, false)
			elif cs.shape is CylinderShape3D:
				var r: float = (cs.shape as CylinderShape3D).radius
				usados = _pintar_forma(usados, centro, Vector2(r, r), 0.0, true)
	for i in range(usados, _pool_forma.size()):
		_pool_forma[i].visible = false


func _pintar_colisiones() -> void:
	if mundo == null:
		return
	var jug: Variant = mundo.get("_jugador")
	if jug == null:
		return
	if _caja_col == null:
		_caja_col = BoxMesh.new()
		_caja_col.size = Vector3(Terreno3D.casilla * 0.94, 0.06, Terreno3D.casilla * 0.94)
	var c0: Vector2i = Terreno3D.celda_de((jug as Node3D).position)
	var hf: Dictionary = mundo.get("_hf")
	var usados: int = 0
	for y in range(c0.y - RADIO_COLISIONES, c0.y + RADIO_COLISIONES + 1):
		for x in range(c0.x - RADIO_COLISIONES, c0.x + RADIO_COLISIONES + 1):
			var c := Vector2i(x, y)
			if not Terreno3D.en_mapa(c):
				continue
			var clave: String = ""
			var l: String = Terreno3D.letra_de(c)
			if l == "~":
				clave = "hielo" if Terreno3D.helada(c) else "agua"
			elif Terreno3D.bloqueada(c):
				if Terreno3D.es_parcial(c):
					continue                                    # su forma real se pinta aparte (_pintar_formas): la casilla entera no es lo que choca
				clave = "rojo"
			elif hf.has(c) and int((hf[c] as Dictionary)["fase"]) == 1 and float((hf[c] as Dictionary)["v"]) > 0.5:
				clave = "naranja"
			elif Terreno3D.altura_en(c) >= 1:
				clave = "violeta"
			if clave == "":
				continue
			var colores: Dictionary = {"rojo": Color(1, 0.1, 0.1, 0.45), "naranja": Color(1, 0.6, 0.0, 0.5),
				"violeta": Color(0.7, 0.2, 1, 0.45), "agua": Color(0.2, 0.4, 1, 0.3), "hielo": Color(0.4, 1, 1, 0.4)}
			var mi: MeshInstance3D
			if usados < _pool_col.size():
				mi = _pool_col[usados]
			else:
				mi = MeshInstance3D.new()
				mi.mesh = _caja_col
				mundo.add_child(mi)
				_pool_col.append(mi)
			mi.material_override = _material_col(clave, colores[clave])
			mi.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 0.12)
			mi.visible = true
			usados += 1
	for i in range(usados, _pool_col.size()):
		_pool_col[i].visible = false
	_pintar_formas(c0)


## --- Lo que se mide ---

func estadisticas_ms() -> Dictionary:
	var n: int = mini(_i, VENTANA)
	if n == 0:
		return {"media": 0.0, "p95": 0.0, "max": 0.0, "fps": 0.0}
	var v: Array = []
	var suma: float = 0.0
	for k in range(n):
		v.append(_ms[k])
		suma += _ms[k]
	v.sort()
	var media: float = suma / float(n)
	return {"media": media, "p95": float(v[mini(int(float(n) * 0.95), n - 1)]), "max": float(v[n - 1]),
		"fps": 1000.0 / maxf(media, 0.001)}


## Casillas que el sistema tiene "vivas": estado del suelo (hierba que cambia, pisadas), tierra, hielo y columnas.
func casillas_vivas() -> int:
	var n: int = 0
	if mundo != null:
		n += (mundo.get("_hf") as Dictionary).size() + (mundo.get("_pisadas") as Dictionary).size()
	if lanz != null:
		n += int(lanz.call("marcas_de_hielo")) + int(lanz.call("bloques_de_tierra"))
	return n


func manifestaciones_vivas() -> int:
	return int(lanz.get("manifestaciones_vivas")) if lanz != null else 0


func texto_panel() -> String:
	var e: Dictionary = estadisticas_ms()
	var l: String = "MEDICIÓN (F12)\n"
	l += "fotograma: %.1f ms media · %.1f p95 · %.1f peor (%d FPS)\n" % [e["media"], e["p95"], e["max"], int(e["fps"])]
	l += "dibujo: %d llamadas · %d k prim. · VRAM %d MB (máx %d)\n" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		int(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0), int(_vram_max)]
	l += "nodos %d · casillas vivas %d (máx %d) · manifestaciones vivas %d\n" % [
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), casillas_vivas(), _vivas_max,
		manifestaciones_vivas()]
	l += "gestos: %d reconocidos · %d rechazados · %d confundidos\n" % [
		gestos["reconocido"], gestos["rechazado"], gestos["confundido"]]
	l += "hechizos: %d · manifestaciones %d (máx %d en uno)\n" % [lanzamientos, manifestaciones_total,
		manifestaciones_max]
	l += "consola: %d errores · %d avisos" % [errores_total, avisos_total]
	if _captura != null:
		var vistos: Array = _captura.ultimos(MAX_ERRORES_VISTOS)
		for v in vistos:
			l += "\n  ! " + String(v).left(110)
	return l


func resumen() -> Dictionary:
	var e: Dictionary = estadisticas_ms()
	var gtot: int = int(gestos["reconocido"]) + int(gestos["rechazado"]) + int(gestos["confundido"])
	return {
		"ms_media": snappedf(float(e["media"]), 0.01), "ms_p95": snappedf(float(e["p95"]), 0.01),
		"ms_peor": snappedf(float(e["max"]), 0.01), "fps_medio": int(e["fps"]),
		"vram_max_mb": int(_vram_max), "casillas_vivas_max": _vivas_max,
		"gestos": gestos.duplicate(), "gestos_total": gtot,
		"tasa_reconocido": snappedf(float(gestos["reconocido"]) / float(maxi(gtot, 1)), 0.01),
		"hechizos": lanzamientos, "manifestaciones": manifestaciones_total,
		"manifestaciones_max": manifestaciones_max, "por_forma": por_forma.duplicate(), "por_forma_interna": por_forma_interna.duplicate(),
		"por_elemento": por_elemento.duplicate(), "errores": errores_total, "avisos": avisos_total,
	}


## La línea que se pega en la tabla de DISENO_FUTURO.md §0.
func escribir_resumen() -> void:
	if _resumen_hecho:
		return
	_resumen_hecho = true
	_cerrar_cuentas()
	_volcar_errores()
	PlayLog.event("resumen_3d", resumen())
	PlayLog.volcar()


## Lo que la consola dijo desde la última vez, al diario.
func _volcar_errores() -> void:
	if _captura == null:
		return
	for r in _captura.vaciar():
		var d: Dictionary = r
		if bool(d["error"]):
			errores_total += 1
		else:
			avisos_total += 1
		PlayLog.event("consola", {"tipo": "error" if bool(d["error"]) else "aviso", "texto": String(d["texto"]).left(200),
			"donde": String(d["donde"])})


## Captura los errores y avisos del motor y de los scripts (Logger, Godot 4.5+).
class Captura extends Logger:
	var _mutex := Mutex.new()
	var _nuevos: Array = []
	var _historial: Array = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array) -> void:
		var texto: String = rationale if rationale != "" else code
		var es_error: bool = error_type != Logger.ERROR_TYPE_WARNING
		_mutex.lock()
		var reg: Dictionary = {"error": es_error, "texto": texto, "donde": "%s:%d %s" % [file.get_file(), line, function]}
		_nuevos.append(reg)
		_historial.append("%s (%s:%d)" % [texto, file.get_file(), line])
		if _historial.size() > 40:
			_historial.pop_front()
		_mutex.unlock()

	func vaciar() -> Array:
		_mutex.lock()
		var r: Array = _nuevos
		_nuevos = []
		_mutex.unlock()
		return r

	func ultimos(n: int) -> Array:
		_mutex.lock()
		var r: Array = _historial.slice(maxi(0, _historial.size() - n))
		_mutex.unlock()
		return r
