extends 'res://herramientas/escenario_base.gd'
## 2/1/2027 · RECORRIDO DE UN NIVEL DE LA DEMO CORRIENDO: bajones de fps y cosas que aparecen de golpe. NECESITA VENTANA y GPU real; mide a tiempo real
## (nunca con fotogramas fijos ni sin ventana).
##   godot --path . --resolution 1920x1080 --script res://herramientas/medir_recorrido_demo.gd -- escena=res://escenas/TerrafinaC.tscn modo=fps dir=C:/ruta/de/salida
## Con el lanzador (de una en una):
##   tools\gd_claude.ps1 medir_recorrido_demo -Ventana -ALaVez 1 -Segundos 900 -Extra "escena=... modo=fps dir=..."
## El `extends` va con comillas simples A PROPÓSITO: el lanzador pone 30 fps fijos a todo lo que hereda de escenario_base con comillas dobles, y aquí
## eso falsearía la medida.
##
## Argumentos (tras `--`):
##   escena=res://….tscn   (obligatorio)
##   dir=<carpeta absoluta> (obligatorio; fuera de git)
##   modo=fps|popin        (de serie fps)
##   nombre=<texto>        (prefijo de los archivos; de serie, el de la escena)
##   metas=6  max_casillas=450  paradas=14  tope_s=600 (segundos de pared de recorrido como mucho)
##   ensayo_popin=1        DIAGNÓSTICO (solo modo popin): a mitad del recorrido oculta de golpe durante 1 s los 3 grupos de mallas que más pantalla ocupan.
##                         Tiene que salir un sospechoso con esos grupos en `cambios`. Sirve para comprobar que el detector detecta.
##
##   espia=1               (modo fps) en cada congelación de más de 0,4 s dice qué nodos entraron y si se acaba de guardar la partida.
##   quitar=hierba|pintura|las_dos|rayo  DIAGNÓSTICO (modo fps): esa siembra (o el rayo que acerca la cámara a una pared) se para tras cargar; comparado
##                         con la pasada normal dice si los parones son suyos. `cam` en los fotogramas lentos: 1 = cámara a su distancia; menos, acercada.
##
## fps: <dir>/<nombre>_fps.json (un resumen por segundo y cada fotograma de más de 20 ms).
## popin: <dir>/<nombre>_popin.json y <dir>/<nombre>_popin/ (antes y después de cada sospechoso, y una foto por parada).
## La partida se guarda en una carpeta propia (user://medir_recorrido_…): no pisa la de nadie.

const UMBRAL_LENTO_MS: float = 20.0
## popin: el bloque que más cambia tiene que llegar a esto (diferencia media de gris, 0–255) para ser sospechoso…
const POPIN_DMAX_MIN: float = 6.0
## …y además ser al menos estas veces la mediana de los últimos fotogramas andando.
const POPIN_FACTOR: float = 3.0
const POPIN_VENTANA_MEDIANA: int = 40
const POPIN_MUESTRAS_MIN: int = 10        ## sin tantas muestras andando no hay mediana de la que fiarse
const POPIN_TRAS_CORTE: int = 8           ## fotogramas que no cuentan después de un salto o de una parada
const POPIN_ESPERA_S: float = 0.4         ## sin marcar otro después de uno (guardar frena)
const POPIN_TOPE: int = 150
const POPIN_CADA_FOTO: int = 10           ## cada cuántos fotogramas se apunta qué mallas se ven
const REJILLA_X: int = 12
const REJILLA_Y: int = 7
const FASES: Array[String] = ["base", "andar", "salto", "apuntar", "lanzar", "parada", "escena"]
const F_BASE: int = 0
const F_ANDAR: int = 1
const F_SALTO: int = 2
const F_APUNTAR: int = 3
const F_LANZAR: int = 4
const F_PARADA: int = 5
const F_ESCENA: int = 6                   ## la jugadora bloqueada por una cinemática o un diálogo: se espera, no cuenta como andar
const TECLAS: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]

var _escena: String = ""
var _modo: String = "fps"
var _dir: String = ""
var _nombre: String = ""
var _metas: int = 6
var _max_casillas: int = 450
var _paradas: int = 14
var _tope_s: float = 600.0
var _ensayo: bool = false
var _quitar: String = ""                  ## DIAGNÓSTICO: «hierba», «pintura» o «las_dos»: no siembran al andar; «rayo»: la cámara no se acerca
var _nacen_hierba: int = 0                ## bloques de hierba nacidos desde el fotograma anterior…
var _nacen_pintura: int = 0               ## …y sectores de la pintura del bosque
var _nh := PackedInt32Array()
var _np := PackedInt32Array()
var _espia: bool = false                  ## `espia=1`: en cada congelación de más de 0,4 s dice qué nodos entraron y si se guardó la partida
var _nuevos := PackedStringArray()
var _marcas: Array = []
var _crono: bool = false
var _cam := PackedFloat32Array()
var _choques: Dictionary = {}             ## con qué choca el rayo de la cámara -> primera casilla

var _vp: RID
var _fase: int = F_BASE
var _t_prev: int = 0
var _pipes_prev: int = 0
var _inicio_us: int = 0
var _ultima_vida_ms: int = 0
var _ultima_celda := Vector2i.ZERO
var _saltos: int = 0
var _atascos: Array = []
var _casillas_gira: int = 0

# fps: un elemento por fotograma
var _t := PackedFloat32Array()
var _ms := PackedFloat32Array()
var _gpu := PackedFloat32Array()
var _cpu := PackedFloat32Array()
var _proc := PackedFloat32Array()
var _fis := PackedFloat32Array()
var _pip := PackedInt32Array()
var _draw := PackedInt32Array()
var _fas := PackedByteArray()
var _cx := PackedInt32Array()
var _cy := PackedInt32Array()
var _tras := PackedByteArray()
var _quedan_tras_salto: int = 0
var _andando: int = 0                     ## fotogramas de «andar»…
var _corriendo: int = 0                   ## …y en cuántos iba corriendo de verdad
var _no_corre: Dictionary = {}            ## por qué no corría en los demás

# popin
var _carpeta_popin: String = ""
var _actual: Image = null
var _anterior: Image = null
var _red_anterior := PackedByteArray()
var _desde_corte: int = 0
var _recientes: Array[float] = []
var _filas_popin: Dictionary = {"t": [], "celda": [], "fase": [], "dmax": [], "dmedia": [], "ms": []}
var _sospechosos: Array = []
var _fotos_parada: Array = []
var _ultimo_sospechoso_s: float = -10.0
var _n_fotogramas: int = 0
var _mallas: Array = []                   ## ids de las GeometryInstance3D del árbol
var _mallas_sucias: bool = true
var _grupo_de: Dictionary = {}            ## id -> «hijo de la maqueta / nombre sin dígitos»
var _foto_estado: Dictionary = {}         ## id -> bits de visibilidad
var _foto_copias: Dictionary = {}         ## id -> visible_instance_count (lotes)
var _ensayo_estado: int = 0               ## 0 sin hacer · 1 ocultado · 2 devuelto
var _ensayo_nodos: Array = []
var _ensayo_fin_s: float = 0.0
var _ensayo_datos: Dictionary = {}
var _ensayo_marca: String = ""


func _escenario() -> void:
	if not _leer_argumentos():
		return
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	# Con ventana el juego autoguarda: a una carpeta propia.
	Partida.carpeta = "user://medir_recorrido_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	DirAccess.make_dir_recursive_absolute(_dir)
	_vp = root.get_viewport_rid()

	var paquete: PackedScene = load(_escena) as PackedScene
	if paquete == null:
		_ok("la escena carga", false, _escena)
		return
	# `cargar` fuerza `usar_escena`: se le pasa el que ya trae la escena, para medir lo que ve quien juega.
	var muestra: Node = paquete.instantiate()
	var usar: bool = bool(muestra.get("usar_escena")) if "usar_escena" in muestra else false
	muestra.free()

	var t_carga: int = Time.get_ticks_msec()
	await cargar(_escena, usar, 4800)
	if maqueta == null or jugador == null:
		return
	while jugador != null and not jugador.puede_lanzar() and Time.get_ticks_msec() - t_carga < 180000:
		await process_frame
	var carga_s: float = float(Time.get_ticks_msec() - t_carga) / 1000.0
	print("@@%s %s: carga %.1f s (usar_escena=%s)" % [_etiqueta(), _escena.get_file(), carga_s, str(usar)])
	_curar(true)
	Repertoire.unlock_sigil("flecha")

	if _modo == "popin":
		await _preparar_popin()
	else:
		RenderingServer.viewport_set_measure_render_time(_vp, true)
	await avanzar_s(3.0)
	_ultima_celda = celda_jugador()
	_inicio_us = Time.get_ticks_usec()
	if _modo == "fps":
		_reanudar()
		_fase = F_BASE
		await _medir_s(3.0)

	_vigilar_siembras()
	await _recorrer()

	for k in TECLAS:
		_tecla(k, false)
	Input.action_release("correr")
	if _modo == "popin":
		_volver_ensayo()
		_escribir_popin()
	else:
		_escribir_fps(carga_s)


## Los archivos de la partida y hace cuántos segundos se escribió el último.
func _guardados() -> String:
	var ultimo: int = 0
	var cual: String = "-"
	for a in DirAccess.get_files_at(Partida.carpeta):
		var m: int = FileAccess.get_modified_time(Partida.carpeta + a)
		if m > ultimo:
			ultimo = m
			cual = a
	return "%s hace %d s" % [cual, int(Time.get_unix_time_from_system()) - ultimo]


## `espia=2`: llama ella a cada `_process` del juego para cronometrarlos uno a uno y nombra los que pasan de 100 ms. Solo para buscar una
## congelación: un nodo que se apague a sí mismo mientras tanto sigue recibiendo llamadas.
class Cronometro extends Node:
	var lista: Array[Node] = []
	var nuevos: Array[Node] = []

	func apuntar(n: Node) -> void:
		nuevos.append(n)

	func recorrer(n: Node) -> void:
		nuevos.append(n)
		for h in n.get_children():
			recorrer(h)

	func _process(dt: float) -> void:
		for n in nuevos:
			if is_instance_valid(n) and n != self and n.get_script() != null and n.has_method("_process"):
				lista.append(n)
		nuevos.clear()
		var quedan: Array[Node] = []
		for n in lista:
			if not is_instance_valid(n) or not n.is_inside_tree():
				continue
			quedan.append(n)
			if n.is_processing():
				n.set_process(false)
				n.set_meta("espia", true)
			if not n.has_meta("espia") or not n.can_process():
				continue
			var t0: int = Time.get_ticks_usec()
			n.call("_process", dt)
			var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			if ms > 100.0 and is_instance_valid(n):
				print("@@ESPIA proceso %.0f ms · %s · %s" % [ms, (n.get_script() as Script).resource_path, str(n.get_path())])
		lista = quedan


func _marca(que: String) -> void:
	_marcas.append([que, Time.get_ticks_usec()])
	if _marcas.size() > 40:
		_marcas = _marcas.slice(-20)


## Los últimos pasos del fotograma y lo que pasó entre cada uno y el siguiente (ms).
func _tramos() -> String:
	var t := PackedStringArray()
	for i in range(maxi(0, _marcas.size() - 16), _marcas.size()):
		var hasta: int = _marcas[i + 1][1] if i + 1 < _marcas.size() else Time.get_ticks_usec()
		t.append("%s %.0f" % [_marcas[i][0], float(hasta - int(_marcas[i][1])) / 1000.0])
	return " > ".join(t)


func _apuntar_nuevo(n: Node) -> void:
	var de: String = "-"
	var p: Node = n
	while p != null and de == "-":
		if p.get_script() != null:
			de = "%s en %s" % [(p.get_script() as Script).resource_path.get_file(), p.name]
		p = p.get_parent()
	var texto: String = str(n.get("text")) if "text" in n else ""
	_nuevos.append("%s%s de %s" % [n.get_class(), " «%s»" % texto if texto != "" else "", de])


## Con qué choca el rayo de la cámara cuando se acerca (el mismo rayo que `camara_perspectiva_3d.gd`).
func _apuntar_choque() -> void:
	var cabeza: Vector3 = jugador.position + Vector3(0.0, 1.6 * jugador.scale.y, 0.0)
	var camara: Camera3D = root.get_camera_3d()
	var fuera: Vector3 = cabeza + (camara.global_position - cabeza).normalized() * 14.0
	var q := PhysicsRayQueryParameters3D.create(cabeza, fuera, 1 | Lanzador3D.CAPA_SOLIDO)
	var g: Dictionary = jugador.get_world_3d().direct_space_state.intersect_ray(q)
	if g.is_empty():
		return
	var n: Node = g["collider"] as Node
	var clave: String = "%s (forma %d) en %s" % [str(maqueta.get_path_to(n)) if n != null else "?", int(g["shape"]), str(Terreno3D.celda_de(g["position"]))]
	if not _choques.has(clave):
		_choques[clave] = true
		print("@@CHOQUE cámara %.2f · ella en %s · %s · y %.2f" % [_cam[-1], str(celda_jugador()), clave, (g["position"] as Vector3).y])


## Cuenta lo que siembran la hierba y la pintura al andar y, con `quitar`, las para.
func _vigilar_siembras() -> void:
	var hierba: Node = maqueta.get("_hierba") as Node
	if hierba != null:
		hierba.child_entered_tree.connect(func(_n: Node) -> void: _nacen_hierba += 1)
		if _quitar in ["hierba", "las_dos"]:
			maqueta.set("hierba_completa", true)
	# El que siembra es un hijo de «Pintura» (bosque.gd), no el nodo «Pintura».
	var pintura: Node = null
	for n in maqueta.find_children("*", "", true, false):
		var guion: Script = n.get_script() as Script
		if guion != null and guion.resource_path == "res://presentacion/acabado_bosque/pintado/bosque.gd":
			pintura = n
	if pintura != null:
		pintura.child_entered_tree.connect(func(_n: Node) -> void: _nacen_pintura += 1)
		if _quitar in ["pintura", "las_dos"]:
			pintura.set_process(false)
	if _quitar == "rayo":
		maqueta.set("anti_pared", false)
	print("@@%s siembras: hierba=%s pintura=%s quitar=%s" % [_etiqueta(), str(hierba != null), str(pintura != null), _quitar])


func _leer_argumentos() -> bool:
	for a in OS.get_cmdline_user_args():
		var par: PackedStringArray = a.split("=", true, 1)
		var v: String = par[1] if par.size() > 1 else ""
		match par[0]:
			"escena": _escena = v
			"modo": _modo = v
			"dir": _dir = v
			"nombre": _nombre = v
			"metas": _metas = int(v)
			"max_casillas": _max_casillas = int(v)
			"paradas": _paradas = int(v)
			"tope_s": _tope_s = float(v)
			"ensayo_popin": _ensayo = v != "0"
			"quitar": _quitar = v
			"espia":
				_espia = v != "0"
				_crono = v == "2"
				if _espia:
					root.get_tree().node_added.connect(_apuntar_nuevo)
					physics_frame.connect(_marca.bind("física"))
					process_frame.connect(_marca.bind("lógica"))
					RenderingServer.frame_pre_draw.connect(_marca.bind("dibujo"))
					RenderingServer.frame_post_draw.connect(_marca.bind("fin dibujo"))
			_: _aviso("argumento desconocido: %s" % a)
	if _escena == "" or _dir == "" or not _modo in ["fps", "popin"]:
		_ok("argumentos: escena=, dir= y modo=fps|popin", false, str(OS.get_cmdline_user_args()))
		return false
	_dir = _dir.replace("\\", "/").trim_suffix("/")
	if _nombre == "":
		_nombre = _escena.get_file().get_basename()
	return true


func _etiqueta() -> String:
	return "POPIN" if _modo == "popin" else "RECORRIDO"


## Que no muera: cada segundo. En popin, además, los enemigos que nazcan se paran.
func _curar(ya: bool = false) -> void:
	var ahora: int = Time.get_ticks_msec()
	if not ya and ahora - _ultima_vida_ms < 1000:
		return
	_ultima_vida_ms = ahora
	if jugador != null and is_instance_valid(jugador):
		jugador.set("vida", 99999.0)
	if _modo == "popin":
		for e in get_nodes_in_group("combate3d"):
			e.process_mode = Node.PROCESS_MODE_DISABLED


func _vivo() -> bool:
	return jugador != null and is_instance_valid(jugador) and lanzador != null and is_instance_valid(lanzador)


func _segundos() -> float:
	return float(Time.get_ticks_usec() - _inicio_us) / 1000000.0


# ---------------------------------------------------------------------------------------------------------------------
#  La gira
# ---------------------------------------------------------------------------------------------------------------------

func _casillas_de_salida() -> Dictionary:
	var salidas: Dictionary = {}              # no se pisan: llevarían a otro nivel
	for s in root.get_tree().get_nodes_in_group("salida_nivel"):
		for c0 in (s.get("celdas") as Array):
			var cs: Vector2i = c0 as Vector2i
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					salidas[cs + Vector2i(dx, dy)] = true
	return salidas


func _vecinas(c: Vector2i, salidas: Dictionary) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if not Terreno3D.en_mapa(n) or salidas.has(n):
			continue
		if Terreno3D.es_vacio(n) or Terreno3D.es_agua(n) or Terreno3D.letra_de(n) == "#" or absi(Terreno3D.altura_en(n) - Terreno3D.altura_en(c)) > 1:
			continue
		r.append(n)
	return r


## BFS de varias fuentes: {casilla: [distancia, previa]}; `orden` recibe las casillas de la más cercana a la más lejana.
func _bfs(fuentes: Array, salidas: Dictionary, orden: Array) -> Dictionary:
	var res: Dictionary = {}
	for f: Vector2i in fuentes:
		if not res.has(f):
			res[f] = [0, f]
			orden.append(f)
	var i: int = 0
	while i < orden.size():
		var c: Vector2i = orden[i]
		i += 1
		for n in _vecinas(c, salidas):
			if not res.has(n):
				res[n] = [int(res[c][0]) + 1, c]
				orden.append(n)
	return res


## Gira que cubre el nivel: `metas` veces se va a la casilla más lejana de todo lo ya recorrido. Devuelve los puntos de paso.
func _gira(desde: Vector2i) -> Array:
	var salidas: Dictionary = _casillas_de_salida()
	var gira: Array = []
	var hechas: Dictionary = {desde: true}
	var aqui: Vector2i = desde
	var metas: Array = []
	for _m in _metas:
		if gira.size() >= _max_casillas:
			break
		var orden: Array = []
		var lejos: Dictionary = _bfs(hechas.keys(), salidas, orden)
		var meta: Vector2i = orden[-1]
		if int(lejos[meta][0]) == 0:
			break
		var orden2: Array = []
		var camino_bfs: Dictionary = _bfs([aqui], salidas, orden2)
		if not camino_bfs.has(meta):
			break
		var camino: Array = []
		var c: Vector2i = meta
		while c != aqui:
			camino.push_front(c)
			c = camino_bfs[c][1]
		for x: Vector2i in camino:
			gira.append(x)
			hechas[x] = true
		aqui = meta
		metas.append(meta)
	if gira.size() > _max_casillas:
		gira.resize(_max_casillas)
	_casillas_gira = gira.size()
	print("@@%s gira: %d casillas, metas %s" % [_etiqueta(), gira.size(), str(metas)])
	var puntos: Array = []
	for i in range(1, gira.size(), 2):
		puntos.append(gira[i])
	if not gira.is_empty() and (puntos.is_empty() or puntos[-1] != gira[-1]):
		puntos.append(gira[-1])
	return puntos


# ---------------------------------------------------------------------------------------------------------------------
#  Andar
# ---------------------------------------------------------------------------------------------------------------------

func _recorrer() -> void:
	var ruta: Array = _gira(celda_jugador())
	if ruta.is_empty():
		_ok("hay gira que andar", false, "desde %s" % str(celda_jugador()))
		return
	var cada_parada: int = maxi(1, int(ceil(float(ruta.size()) / float(maxi(_paradas, 1)))))
	print("@@%s %d puntos de paso, parada cada %d" % [_etiqueta(), ruta.size(), cada_parada])
	if _crono:
		var c := Cronometro.new()
		c.process_priority = -1000
		root.add_child(c)
		c.recorrer(root)
		node_added.connect(c.apuntar)
	_reanudar()
	await _esperar_libre()
	var teclas: Array = await _calibrar()
	var w: Vector2 = teclas[0]
	var dd: Vector2 = teclas[1]
	_reanudar()
	var dir := Vector3(0, 0, -1)
	var atascos: int = 0
	var n_parada: int = 0
	var fin_recorrido: int = Time.get_ticks_msec() + int(_tope_s * 1000.0)
	for i in ruta.size():
		if not _vivo():
			print("@@%s el nivel cambió o la jugadora desapareció en el punto %d: hasta aquí" % [_etiqueta(), i])
			return
		if Time.get_ticks_msec() >= fin_recorrido:
			print("@@%s tope de %.0f s en el punto %d de %d: hasta aquí" % [_etiqueta(), _tope_s, i, ruta.size()])
			return
		await _esperar_libre()
		if not _vivo():
			continue
		_fase = F_ANDAR
		Input.action_press("correr")
		var objetivo: Vector2i = ruta[i]
		var antes: Vector3 = jugador.position
		var meta: Vector3 = Terreno3D.centro_de(objetivo, 0.0)
		var llego: bool = false
		var fin: int = Time.get_ticks_msec() + 4000
		while Time.get_ticks_msec() < fin and _vivo():
			var a := Vector2(meta.x - jugador.position.x, meta.z - jugador.position.z)
			if a.length() <= 0.5 * Terreno3D.casilla:
				llego = true
				break
			_tecla(KEY_W, a.dot(w) > 0.15 * a.length())
			_tecla(KEY_S, a.dot(w) < -0.15 * a.length())
			_tecla(KEY_D, a.dot(dd) > 0.15 * a.length())
			_tecla(KEY_A, a.dot(dd) < -0.15 * a.length())
			if _ensayo and _modo == "popin":
				_llevar_ensayo(i >= ruta.size() / 2)
			await _fotograma()
		if not _vivo():
			continue
		if llego:
			atascos = 0
		else:
			_soltar()
			_saltos += 1
			atascos += 1
			_apuntar_atasco(objetivo)
			_fase = F_SALTO
			_desde_corte = 0
			colocar_jugador(objetivo)
			await _medir_s(0.3)
			_quedan_tras_salto = 5
			if atascos >= 3 and _vivo():          # la cámara puede haber girado
				atascos = 0
				var otra: Array = await _calibrar()
				w = otra[0]
				dd = otra[1]
				_reanudar()
				_desde_corte = 0
				_quedan_tras_salto = 5
		if not _vivo():
			continue
		var mov := Vector2(jugador.position.x - antes.x, jugador.position.z - antes.z)
		if mov.length() > 0.1:
			dir = Vector3(mov.x, 0, mov.y).normalized()
		if (i + 1) % cada_parada != 0 and i != ruta.size() - 1:
			continue
		_soltar()
		n_parada += 1
		if _modo == "popin":
			_fase = F_PARADA
			await _medir_s(0.4)
			if _actual != null:
				var c: Vector2i = _ultima_celda
				var archivo: String = "parada_%02d_%d_%d.jpg" % [n_parada, c.x, c.y]
				_actual.save_jpg(_carpeta_popin + "/" + archivo, 0.85)
				_fotos_parada.append({"celda": [c.x, c.y], "archivo": archivo})
			_desde_corte = 0
		else:
			await _medir_s(0.2)
			if not _vivo():
				continue
			_fase = F_APUNTAR
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element("fuego")
			lanzador.place_sigil("flecha")
			lanzador.cooldown_left[0] = 0.0
			lanzador.cast_page(0)
			await _medir_s(0.4)
			if not _vivo():
				continue
			var datos: Dictionary = lanzador._preparado
			lanzador._salir_modo(true)
			lanzador._preparado = {}
			_fase = F_LANZAR
			lanzador.lanzar_ahora(datos, jugador.position, dir, false)
			await _medir_s(1.5)


## Por qué no llegó: para distinguir una piedra en medio de un diálogo, un aturdimiento o el libro abierto.
func _apuntar_atasco(objetivo: Vector2i) -> void:
	var c: Vector2i = celda_jugador()
	var motivo: Dictionary = {"t": snappedf(_segundos(), 0.1), "desde": [c.x, c.y], "hasta": [objetivo.x, objetivo.y], "pausa": paused,
		"bloqueada": bool(jugador.get("bloqueado")), "libro": lanzador.libro_abierto(), "velo": maqueta.get("_velo") != null,
		"aturdida": (jugador as Jugador3D).esta_aturdida(), "velocidad": snappedf(float(jugador.get("_vel_andar")), 0.01)}
	_atascos.append(motivo)
	print("@@%s atasco: %s" % [_etiqueta(), JSON.stringify(motivo)])


## Mientras una cinemática la tenga quieta no se anda ni se calibra (como mucho 30 s).
func _esperar_libre() -> void:
	var fin: int = Time.get_ticks_msec() + 30000
	var espero: bool = false
	while _vivo() and bool(jugador.get("bloqueado")) and Time.get_ticks_msec() < fin:
		if not espero:
			_soltar()
			espero = true
		_fase = F_ESCENA
		await _fotograma()


## [hacia dónde lleva W, hacia dónde D]. Con la jugadora golpeada o bloqueada sale cero y luego solo anda en un eje: se reintenta.
func _calibrar() -> Array:
	var w := Vector2.ZERO
	var d := Vector2.ZERO
	for _i in 6:
		w = await _empuje(KEY_W)
		d = await _empuje(KEY_D)
		if (w.length() > 0.5 and d.length() > 0.5 and absf(w.dot(d)) < 0.5) or not _vivo():
			break
		await avanzar_s(0.5)
	if w.length() <= 0.5 or d.length() <= 0.5:
		_aviso("calibrar las teclas", "w=%s d=%s: el recorrido saldrá a saltos" % [w, d])
	return [w, d]


func _soltar() -> void:
	for k in TECLAS:
		_tecla(k, false)
	Input.action_release("correr")


## Después de algo que no se apunta (la calibración): que su tiempo no caiga en el primer fotograma.
func _reanudar() -> void:
	_t_prev = Time.get_ticks_usec()
	_pipes_prev = _pipes()
	_anterior = null
	_actual = null
	_red_anterior = PackedByteArray()


func _medir_s(segundos: float) -> void:
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fin:
		await _fotograma()


func _fotograma() -> void:
	await process_frame
	if _modo == "popin":
		await RenderingServer.frame_post_draw
		_mirar_imagen()
	else:
		_apuntar_fps()
	_curar()


# ---------------------------------------------------------------------------------------------------------------------
#  fps
# ---------------------------------------------------------------------------------------------------------------------

func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


func _apuntar_fps() -> void:
	var ahora: int = Time.get_ticks_usec()
	var ms: float = float(ahora - _t_prev) / 1000.0
	_t_prev = ahora
	var pp: int = _pipes()
	if jugador != null and is_instance_valid(jugador):
		_ultima_celda = celda_jugador()
	if _espia:
		if ms > 400.0:
			print("@@ESPIA %.1f s · %.0f ms · %s · guardado: %s · nodos nuevos %d: %s" % [_segundos(), ms, str(_ultima_celda) + " " + FASES[_fase] + " · " + _tramos(), _guardados(), _nuevos.size(), ", ".join(_nuevos.slice(0, 40))])
		_nuevos.clear()
	_t.append(_segundos())
	_ms.append(ms)
	_nh.append(_nacen_hierba)
	_np.append(_nacen_pintura)
	_cam.append(float(maqueta.get("_fraccion_pared")) if "_fraccion_pared" in maqueta else 1.0)
	if _cam[-1] < 0.9:
		_apuntar_choque()
	_nacen_hierba = 0
	_nacen_pintura = 0
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp))
	_proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_fis.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_pip.append(pp - _pipes_prev)
	_pipes_prev = pp
	_draw.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_fas.append(_fase)
	_cx.append(_ultima_celda.x)
	_cy.append(_ultima_celda.y)
	var tras: bool = _fase == F_SALTO or _quedan_tras_salto > 0
	_tras.append(1 if tras else 0)
	if _fase == F_ANDAR and jugador != null and is_instance_valid(jugador):
		_andando += 1
		if bool(jugador.get("corriendo")):
			_corriendo += 1
		else:
			var j: Jugador3D = jugador as Jugador3D
			var por: String = "accion_suelta" if not Input.is_action_pressed("correr") else "bloqueada" if bool(j.get("bloqueado")) else "pausa" if paused \
					else "velo" if maqueta.get("_velo") != null else "libro" if lanzador.libro_abierto() else "aturdida" if j.esta_aturdida() \
					else "guardia" if j.guardia_alzada() else "apuntando" if bool(j.get("apuntando_rapido")) else "carga" if j.lleva_carga() \
					else "golpeada" if float(j.get("_t_golpe")) > 0.0 else "lanzando" if bool(j.get("_lanzando")) else "gesto" if float(j.get("_t_gesto")) > 0.0 \
					else "enraizada" if float(j.get("_t_enraizada")) > 0.0 \
					else "sin_teclas" if Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras") == Vector2.ZERO else "otro"
			_no_corre[por] = int(_no_corre.get(por, 0)) + 1
	if _fase != F_SALTO and _quedan_tras_salto > 0:
		_quedan_tras_salto -= 1


static func _pct(ordenados: Array, p: float) -> float:
	if ordenados.is_empty():
		return 0.0
	return snappedf(float(ordenados[clampi(int(round(float(ordenados.size() - 1) * p)), 0, ordenados.size() - 1)]), 0.01)


static func _orden(valores: Array) -> Array:
	var r: Array = valores.duplicate()
	r.sort()
	return r


func _fila(i: int) -> Dictionary:
	return {"t": snappedf(_t[i], 0.001), "ms": snappedf(_ms[i], 0.01), "gpu": snappedf(_gpu[i], 0.01), "cpu_render": snappedf(_cpu[i], 0.01),
		"proc": snappedf(_proc[i], 0.01), "fis": snappedf(_fis[i], 0.01), "pipes": _pip[i], "draw": _draw[i], "fase": FASES[_fas[i]],
		"celda": [_cx[i], _cy[i]], "tras_salto": _tras[i] == 1, "hierba": _nh[i], "pintura": _np[i], "cam": snappedf(_cam[i], 0.01)}


func _escribir_fps(carga_s: float) -> void:
	var n: int = _ms.size()
	var base: Array = []
	var andar: Array = []
	var gpu_andar: Array = []
	var lentos: Array = []
	var por_segundo: Dictionary = {}
	var segundos_en_orden: Array = []
	for i in n:
		if _fas[i] == F_BASE:
			base.append(_ms[i])
		elif _fas[i] == F_ANDAR and _tras[i] == 0:
			andar.append(_ms[i])
			gpu_andar.append(_gpu[i])
		if _ms[i] > UMBRAL_LENTO_MS:
			lentos.append(_fila(i))
		var s: int = int(_t[i])
		if not por_segundo.has(s):
			por_segundo[s] = []
			segundos_en_orden.append(s)
		(por_segundo[s] as Array).append(i)
	var segundos: Array = []
	for s: int in segundos_en_orden:
		var ms: Array = []
		var gpu: Array = []
		var draw: Array = []
		var cuantas: Dictionary = {}
		var proc: float = 0.0
		var fis: float = 0.0
		for i: int in por_segundo[s]:
			ms.append(_ms[i])
			gpu.append(_gpu[i])
			draw.append(_draw[i])
			cuantas[_fas[i]] = int(cuantas.get(_fas[i], 0)) + 1
			proc = maxf(proc, _proc[i])
			fis = maxf(fis, _fis[i])
		ms.sort()
		gpu.sort()
		draw.sort()
		var dominante: int = cuantas.keys()[0]
		for k: int in cuantas:
			if int(cuantas[k]) > int(cuantas[dominante]):
				dominante = k
		var ultimo: int = (por_segundo[s] as Array)[-1]
		segundos.append({"t": s, "celda": [_cx[ultimo], _cy[ultimo]], "fase": FASES[dominante], "fotogramas": ms.size(), "ms_mediana": _pct(ms, 0.5),
			"ms_max": _pct(ms, 1.0), "gpu_mediana": _pct(gpu, 0.5), "proc_max": snappedf(proc, 0.01), "fis_max": snappedf(fis, 0.01), "draw_mediana": int(_pct(draw, 0.5))})
	var oa: Array = _orden(andar)
	var og: Array = _orden(gpu_andar)
	var datos: Dictionary = {
		"escena": _escena, "resolucion": [root.size.x, root.size.y], "carga_s": snappedf(carga_s, 0.1), "casillas_gira": _casillas_gira, "saltos": _saltos,
		"atascos": _atascos, "no_corre": _no_corre, "corriendo_pct":snappedf(100.0 * float(_corriendo) / float(maxi(_andando, 1)), 0.1), "fotogramas": n, "duracion_s": snappedf(_t[n - 1] if n > 0 else 0.0, 0.1), "base":{"ms_mediana": _pct(_orden(base), 0.5)},
		"global": {"fotogramas": oa.size(), "ms_mediana": _pct(oa, 0.5), "ms_p95": _pct(oa, 0.95), "ms_p99": _pct(oa, 0.99), "ms_max": _pct(oa, 1.0),
			"gpu_mediana": _pct(og, 0.5), "gpu_p95": _pct(og, 0.95)},
		"segundos": segundos, "lentos": lentos,
	}
	_guardar_json(_dir + "/" + _nombre + "_fps.json", datos)
	var mediana: float = _pct(oa, 0.5)
	var mas: Array = [0, 0, 0]
	for f: Dictionary in lentos:
		if bool(f["tras_salto"]):
			continue
		for k in 3:
			if float(f["ms"]) > [25.0, 50.0, 100.0][k]:
				mas[k] += 1
	print("@@RECORRIDO %s: %d fotogramas, %.1f s, %d saltos · base %.2f ms · andando %.1f fps de mediana, p99 %.2f ms · >25 ms: %d · >50 ms: %d · >100 ms: %d (sin contar los de salto)"
		% [_nombre, n, float(datos["duracion_s"]), _saltos, float(datos["base"]["ms_mediana"]), 1000.0 / mediana if mediana > 0.0 else 0.0, _pct(oa, 0.99), mas[0], mas[1], mas[2]])
	var peores: Array = lentos.filter(func(f: Dictionary) -> bool: return not bool(f["tras_salto"]))
	peores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ms"]) > float(b["ms"]))
	for f: Dictionary in peores.slice(0, 10):
		print("@@RECORRIDO   %.0f ms en %s casilla %s (t %.1f s) · GPU %.1f · pipelines %d" % [f["ms"], f["fase"], str(f["celda"]), f["t"], f["gpu"], f["pipes"]])


func _guardar_json(ruta: String, datos: Dictionary) -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	_ok("escribe %s" % ruta, f != null)
	if f != null:
		f.store_string(JSON.stringify(datos))
		f.close()


# ---------------------------------------------------------------------------------------------------------------------
#  popin
# ---------------------------------------------------------------------------------------------------------------------

func _preparar_popin() -> void:
	_carpeta_popin = _dir + "/" + _nombre + "_popin"
	DirAccess.make_dir_recursive_absolute(_carpeta_popin)
	for viejo in DirAccess.get_files_at(_carpeta_popin):          # las imágenes de una pasada anterior confunden
		if viejo.ends_with(".jpg"):
			DirAccess.remove_absolute(_carpeta_popin + "/" + viejo)
	node_added.connect(_ensuciar)
	node_removed.connect(_ensuciar)
	# Sin interfaz: no se dibuja NADA de 2D en la ventana. Esconder cada CanvasLayer dejaba asomar los que nacen o se vuelven a enseñar (salía como sospechoso).
	root.canvas_cull_mask = 0
	_curar(true)
	await avanzar(3)


func _ensuciar(n: Node) -> void:
	if n is GeometryInstance3D:
		_mallas_sucias = true


func _reducir(img: Image) -> PackedByteArray:
	var r: Image = img.duplicate() as Image
	if r.get_format() != Image.FORMAT_RGB8 and r.get_format() != Image.FORMAT_RGBA8:
		r.convert(Image.FORMAT_RGB8)
	for _i in 4:
		r.shrink_x2()
	r.convert(Image.FORMAT_RGB8)
	var ancho: int = r.get_width()
	var alto: int = r.get_height()
	var datos: PackedByteArray = r.get_data()
	# Los dos primeros valores son el tamaño de la reducida.
	datos.append(ancho)
	datos.append(alto)
	return datos


## [dmax, columna, fila, dmedia]
func _comparar(a: PackedByteArray, b: PackedByteArray) -> Array:
	var ancho: int = a[a.size() - 2]
	var alto: int = a[a.size() - 1]
	var suma := PackedFloat32Array()
	var cuantos := PackedInt32Array()
	suma.resize(REJILLA_X * REJILLA_Y)
	cuantos.resize(REJILLA_X * REJILLA_Y)
	var p: int = 0
	for y in alto:
		var fila: int = y * REJILLA_Y / alto * REJILLA_X
		for x in ancho:
			var k: int = fila + x * REJILLA_X / ancho
			suma[k] += absf(float(a[p] + a[p + 1] + a[p + 2] - b[p] - b[p + 1] - b[p + 2])) / 3.0
			cuantos[k] += 1
			p += 3
	var mayor: float = 0.0
	var cual: int = 0
	var total: float = 0.0
	for k in suma.size():
		var m: float = suma[k] / float(maxi(cuantos[k], 1))
		total += m
		if m > mayor:
			mayor = m
			cual = k
	return [mayor, cual % REJILLA_X, cual / REJILLA_X, total / float(suma.size())]


func _mirar_imagen() -> void:
	var ahora_us: int = Time.get_ticks_usec()
	var ms: float = float(ahora_us - _t_prev) / 1000.0
	_t_prev = ahora_us
	_anterior = _actual
	_actual = root.get_texture().get_image()
	var red: PackedByteArray = _reducir(_actual)
	var d: Array = [0.0, 0, 0, 0.0]
	if _red_anterior.size() == red.size():
		d = _comparar(red, _red_anterior)
	_red_anterior = red
	if jugador != null and is_instance_valid(jugador):
		_ultima_celda = celda_jugador()
	var t: float = _segundos()
	var dmax: float = d[0]
	if _ensayo_marca != "":
		_ensayo_datos["dmax_" + _ensayo_marca] = snappedf(dmax, 0.1)
		_ensayo_datos["mediana_" + _ensayo_marca] = snappedf(_pct(_orden(_recientes), 0.5), 0.1)
		_ensayo_marca = ""
	(_filas_popin["t"] as Array).append(snappedf(t, 0.001))
	(_filas_popin["celda"] as Array).append([_ultima_celda.x, _ultima_celda.y])
	(_filas_popin["fase"] as Array).append(FASES[_fase])
	(_filas_popin["dmax"] as Array).append(snappedf(dmax, 0.1))
	(_filas_popin["dmedia"] as Array).append(snappedf(float(d[3]), 0.01))
	(_filas_popin["ms"] as Array).append(snappedf(ms, 0.01))
	_n_fotogramas += 1
	if _fase == F_ANDAR:
		_desde_corte += 1
	else:
		_desde_corte = 0
	if _fase == F_ANDAR and _desde_corte > POPIN_TRAS_CORTE and _anterior != null:
		var mediana: float = _pct(_orden(_recientes), 0.5)
		if _recientes.size() >= POPIN_MUESTRAS_MIN and dmax >= POPIN_DMAX_MIN and dmax >= POPIN_FACTOR * mediana \
				and t - _ultimo_sospechoso_s >= POPIN_ESPERA_S and _sospechosos.size() < POPIN_TOPE:
			_marcar(t, dmax, float(d[3]), mediana, [d[1], d[2]])
		_recientes.append(dmax)
		if _recientes.size() > POPIN_VENTANA_MEDIANA:
			_recientes.pop_front()
	if _n_fotogramas % POPIN_CADA_FOTO == 1:
		var foto: Array = _fotografiar()
		_foto_estado = foto[0]
		_foto_copias = foto[1]


func _marcar(t: float, dmax: float, dmedia: float, mediana: float, bloque: Array) -> void:
	var num: int = _sospechosos.size() + 1
	var antes: String = "%03d_antes.jpg" % num
	var despues: String = "%03d_despues.jpg" % num
	var cambios: Array = _que_cambio()
	_anterior.save_jpg(_carpeta_popin + "/" + antes, 0.85)
	_actual.save_jpg(_carpeta_popin + "/" + despues, 0.85)
	_ultimo_sospechoso_s = t
	_sospechosos.append({"n": num, "t": snappedf(t, 0.001), "casilla": [_ultima_celda.x, _ultima_celda.y], "dmax": snappedf(dmax, 0.1), "dmedia": snappedf(dmedia, 0.01),
		"mediana": snappedf(mediana, 0.1), "bloque": bloque, "antes": antes, "despues": despues, "cambios": cambios})


func _grupo(n: Node) -> String:
	var hijo: Node = n
	while hijo.get_parent() != null and hijo.get_parent() != maqueta and hijo.get_parent() != root:
		hijo = hijo.get_parent()
	return "%s / %s" % [String(hijo.name).rstrip("0123456789_@"), String(n.name).rstrip("0123456789_@")]


func _lista_mallas() -> Array:
	if _mallas_sucias:
		_mallas_sucias = false
		_mallas = []
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			var id: int = n.get_instance_id()
			_mallas.append(id)
			if not _grupo_de.has(id):
				_grupo_de[id] = _grupo(n)
	return _mallas


static func _centro(gi: GeometryInstance3D) -> Vector3:
	return (gi.global_transform * gi.get_aabb()).get_center()


## [estado por malla (bit 0: visible en el árbol; bit 1: dentro de su rango de visibilidad), instancias visibles por lote]
func _fotografiar() -> Array:
	var estado: Dictionary = {}
	var copias: Dictionary = {}
	var cam: Camera3D = root.get_camera_3d()
	for id: int in _lista_mallas():
		var gi: GeometryInstance3D = instance_from_id(id) as GeometryInstance3D
		if gi == null or not gi.is_inside_tree():
			continue
		var bits: int = 1 if gi.is_visible_in_tree() else 0
		var desde: float = gi.visibility_range_begin
		var hasta: float = gi.visibility_range_end
		if cam != null and (desde > 0.0 or hasta > 0.0):
			var dist: float = cam.global_position.distance_to(_centro(gi))
			if dist >= desde and (hasta <= 0.0 or dist <= hasta):
				bits |= 2
		else:
			bits |= 2
		estado[id] = bits
		if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			copias[id] = (gi as MultiMeshInstance3D).multimesh.visible_instance_count
	return [estado, copias]


func _apuntar_cambio(por: Dictionary, id: int, pasa: String) -> void:
	var grupo: String = _grupo_de.get(id, "?")
	var clave: String = grupo + "|" + pasa
	if not por.has(clave):
		por[clave] = {"grupo": grupo, "pasa": pasa, "nodos": 0, "en_camara": 0}
	por[clave]["nodos"] += 1
	var gi: GeometryInstance3D = (instance_from_id(id) as GeometryInstance3D) if is_instance_id_valid(id) else null
	var cam: Camera3D = root.get_camera_3d()
	if gi != null and gi.is_inside_tree() and cam != null and cam.is_position_in_frustum(_centro(gi)):
		por[clave]["en_camara"] += 1


## Lo que ha pasado a verse o a no verse desde la última foto, agrupado. Como mucho 12 grupos.
func _que_cambio() -> Array:
	var foto: Array = _fotografiar()
	var estado: Dictionary = foto[0]
	var copias: Dictionary = foto[1]
	var por: Dictionary = {}
	for id: int in estado:
		var se_ve: bool = int(estado[id]) == 3
		if not _foto_estado.has(id):
			if se_ve:
				_apuntar_cambio(por, id, "nace a la vista")
		elif se_ve != (int(_foto_estado[id]) == 3):
			_apuntar_cambio(por, id, "pasa a verse" if se_ve else "deja de verse")
		elif se_ve and copias.get(id, -1) != _foto_copias.get(id, -1):
			_apuntar_cambio(por, id, "lote: instancias %d -> %d" % [_foto_copias.get(id, -1), copias.get(id, -1)])
	for id: int in _foto_estado:
		if not estado.has(id) and int(_foto_estado[id]) == 3:
			_apuntar_cambio(por, id, "borrado")
	var lista: Array = por.values()
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["nodos"]) > int(b["nodos"]))
	return lista.slice(0, 12)


## DIAGNÓSTICO: esconde 1 s los 3 grupos de mallas a la vista que más pantalla ocupan (sin contar a la jugadora) y los devuelve.
func _llevar_ensayo(toca: bool) -> void:
	if _ensayo_estado == 1 and _segundos() >= _ensayo_fin_s:
		_volver_ensayo()
	if _ensayo_estado != 0 or not toca or _desde_corte <= POPIN_TRAS_CORTE or _recientes.size() < POPIN_MUESTRAS_MIN \
			or _segundos() - _ultimo_sospechoso_s < POPIN_ESPERA_S:
		return
	var cam: Camera3D = root.get_camera_3d()
	if cam == null:
		return
	var pantalla: Rect2 = cam.get_viewport().get_visible_rect()
	var areas: Dictionary = {}
	var nodos: Dictionary = {}
	var estado: Dictionary = _fotografiar()[0]
	for id: int in _lista_mallas():
		var gi: GeometryInstance3D = instance_from_id(id) as GeometryInstance3D
		# Solo mallas que se están dibujando (dentro de su rango de visibilidad): esconder una que no se ve no prueba nada.
		if not (gi is MeshInstance3D or gi is MultiMeshInstance3D) or int(estado.get(id, 0)) != 3 or jugador.is_ancestor_of(gi):
			continue
		var caja: AABB = gi.global_transform * gi.get_aabb()
		var r := Rect2()
		var delante: bool = true
		for k in 8:
			var e: Vector3 = caja.get_endpoint(k)
			if cam.is_position_behind(e):
				delante = false
				break
			var p: Vector2 = cam.unproject_position(e)
			r = Rect2(p, Vector2.ZERO) if k == 0 else r.expand(p)
		if not delante:
			continue
		var area: float = r.intersection(pantalla).get_area()
		if area <= 0.0:
			continue
		var g: String = _grupo_de[id]
		areas[g] = float(areas.get(g, 0.0)) + area
		if not nodos.has(g):
			nodos[g] = []
		(nodos[g] as Array).append(gi)
	var grupos: Array = areas.keys()
	if grupos.is_empty():
		return
	grupos.sort_custom(func(a: String, b: String) -> bool: return float(areas[a]) > float(areas[b]))
	grupos = grupos.slice(0, 3)
	_ensayo_nodos = []
	for g: String in grupos:
		_ensayo_nodos.append_array(nodos[g])
	for n: GeometryInstance3D in _ensayo_nodos:
		n.visible = false
	_ensayo_estado = 1
	_ensayo_marca = "ocultar"
	_ensayo_fin_s = _segundos() + 1.0
	_ensayo_datos = {"t": snappedf(_segundos(), 0.001), "grupos": grupos, "nodos": _ensayo_nodos.size()}
	print("@@POPIN ensayo: oculto 1 s %s (%d mallas) en t %.2f s" % [str(grupos), _ensayo_nodos.size(), _segundos()])


func _volver_ensayo() -> void:
	if _ensayo_estado != 1:
		return
	for n in _ensayo_nodos:
		if is_instance_valid(n):
			(n as GeometryInstance3D).visible = true
	_ensayo_estado = 2
	_ensayo_marca = "volver"


func _escribir_popin() -> void:
	var datos: Dictionary = {"escena": _escena, "resolucion": [root.size.x, root.size.y], "casillas_gira": _casillas_gira, "saltos": _saltos,
		"atascos": _atascos, "fotogramas": _n_fotogramas, "duracion_s": snappedf(_segundos(), 0.1), "sospechosos": _sospechosos, "paradas": _fotos_parada, "por_fotograma": _filas_popin}
	if _ensayo:
		datos["ensayo"] = _ensayo_datos
		_ok("el ensayo de popin se llegó a hacer", not _ensayo_datos.is_empty())
	_guardar_json(_dir + "/" + _nombre + "_popin.json", datos)
	# dmax típico andando sin los sospechosos: para juzgar los umbrales.
	var marcados: Dictionary = {}
	for s: Dictionary in _sospechosos:
		marcados[s["t"]] = true
	var andando: Array = []
	for i in (_filas_popin["t"] as Array).size():
		if _filas_popin["fase"][i] == "andar" and not marcados.has(_filas_popin["t"][i]):
			andando.append(_filas_popin["dmax"][i])
	andando.sort()
	print("@@POPIN %s: %d fotogramas, %.1f s, %d saltos, %d sospechosos, %d paradas · dmax andando sin sospechoso: mediana %.1f, p95 %.1f, p99 %.1f, máx %.1f"
		% [_nombre, _n_fotogramas, _segundos(), _saltos, _sospechosos.size(), _fotos_parada.size(), _pct(andando, 0.5), _pct(andando, 0.95), _pct(andando, 0.99), _pct(andando, 1.0)])
	var peores: Array = _sospechosos.duplicate()
	peores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dmax"]) / maxf(float(a["mediana"]), 0.1) > float(b["dmax"]) / maxf(float(b["mediana"]), 0.1))
	for s: Dictionary in peores.slice(0, 10):
		var principal: String = "sin cambios de visibilidad" if (s["cambios"] as Array).is_empty() else "%s (%s, %d)" % [s["cambios"][0]["grupo"], s["cambios"][0]["pasa"], s["cambios"][0]["nodos"]]
		print("@@POPIN   n.º %d t %.2f s casilla %s · dmax %.1f / mediana %.1f · %s" % [s["n"], s["t"], str(s["casilla"]), s["dmax"], s["mediana"], principal])
