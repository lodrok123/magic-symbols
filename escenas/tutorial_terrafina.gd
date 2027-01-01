extends Node
## TUTORIAL DE TERRA FINA (01/01/2027, primera versión, PROVISIONAL): lo común de las dos escenas (tutorial_terrafina_casa.gd y _plaza.gd).
## Avisos en pantalla, el gatipedro que se persigue (sin IA: anda por una lista de puntos), la guía sobre el libro verde, la página escrita
## y la carpeta de partidas. Cada escena cuelga uno de estos como hijo; corre también con el árbol en pausa (bolsa y libro pausan).
## Se abre con tools\probar_tutorial_terrafina.cmd (con «plaza» empieza en la plaza). No está en la ruta ni en «Nueva partida».

const Comun := preload("res://escenas/terra_fina_comun.gd")
const ESCENA_CASA := "res://escenas/TutorialTerraFinaCasa.tscn"
const ESCENA_PLAZA := "res://escenas/TutorialTerraFinaPlaza.tscn"
const NIVEL_CASA := "TutorialTFCasa"
const NIVEL_PLAZA := "TutorialTFPlaza"
const DESTINO_CUEVA := "Cueva_Terrafina:inicio"
## La casilla de la entrada a la cueva (el Túnel de los custodios). El arco, los bloques y el final de la persecución salen de aquí.
const ENTRADA_CUEVA := Vector2i(10, 8)
## Con `-- partidas=aparte` (el .cmd de prueba), al llegar a la cueva se guarda aquí y no en las partidas de verdad.
const PARTIDAS_PRUEBA := "user://partidas_tutorial_terrafina/"
const VEL_GATO := 3.2

signal paso_cambiado(paso: String)

var mundo: Node3D
var paso := ""
var t_paso := 0.0
var carpeta_antes := ""
var va_a_la_cueva := false
var caja: CajaArriba
var pista: PistaInteraccion
var _capa: CanvasLayer


## Antes del `super._ready()` de la escena: se apunta la carpeta de partidas para devolverla al salir.
static func crear(p_mundo: Node3D) -> Node:
	var t: Node = load("res://escenas/tutorial_terrafina.gd").new()
	t.name = "Tutorial"
	t.mundo = p_mundo
	t.carpeta_antes = Partida.carpeta
	return t


static func registrar_niveles() -> void:
	Niveles.registrar(NIVEL_CASA, ESCENA_CASA)
	Niveles.registrar(NIVEL_PLAZA, ESCENA_PLAZA)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	caja = CajaArriba.new()
	add_child(caja)
	_capa = CanvasLayer.new()
	_capa.layer = 12
	add_child(_capa)
	pista = PistaInteraccion.new()
	_capa.add_child(pista)


func _exit_tree() -> void:
	if carpeta_antes == "":
		return
	Partida.carpeta = PARTIDAS_PRUEBA if va_a_la_cueva and OS.get_cmdline_user_args().has("partidas=aparte") else carpeta_antes


func _process(delta: float) -> void:
	if mundo == null or Niveles.en_curso:
		return
	t_paso += delta
	mundo.call("paso_tutorial", delta)


func cambiar(nuevo: String) -> void:
	paso = nuevo
	t_paso = 0.0
	ocultar_pista()
	caja.decir("", "")
	paso_cambiado.emit(nuevo)


## Con el libro verde abierto la caja pasa por delante de él, pegada al borde de arriba.
func en_libro(si: bool) -> void:
	caja.layer = 22 if si else 11
	caja.arriba = 4.0 if si else 74.0
	caja.recolocar()


## La guía sobre el libro, en una capa por encima de él (la suya es la 20).
func poner_calco(libro: LibroRojo) -> Calco:
	var capa := CanvasLayer.new()
	capa.layer = 21
	add_child(capa)
	var calco := Calco.new()
	capa.add_child(calco)
	calco.preparar(libro)
	return calco


## La línea fija del paso. "" la quita.
func aviso(texto: String, nombre: String = "", tecla_seguir: String = "") -> void:
	caja.tecla = tecla_seguir
	caja.decir(nombre, texto)


func mostrar_pista(accion: String) -> void:
	var tecla := Controles.texto_teclas("interactuar")
	if not pista.visible or pista.texto_accion() != accion:
		pista.mostrar(tecla, accion)


func ocultar_pista() -> void:
	if pista != null and pista.visible:
		pista.ocultar()


func pulsa_interactuar() -> bool:
	return not get_tree().paused and t_paso > 0.15 and Input.is_action_just_pressed("interactuar")


static func tecla(accion: String) -> String:
	return Controles.texto_teclas(accion).get_slice(" / ", 0).replace("Space", "Espacio")      # solo la tecla principal


static func jugador_de(p_mundo: Node) -> Jugador3D:
	var lz := p_mundo.get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	return lz.jugador as Jugador3D if lz != null else null


static func lanzador_de(p_mundo: Node) -> Lanzador3D:
	return p_mundo.get_tree().get_first_node_in_group("spellcaster") as Lanzador3D


## Deja fuego + flecha escritos en la página 1 (lo que Mid lleva a la cueva). Solo escribe: en la ciudad no se lanza.
static func escribir_pagina(lz: Lanzador3D) -> void:
	if lz == null:
		return
	if pagina_escrita() and (Repertoire.paginas[0] as Dictionary).get("glifos", []).has("flecha"):
		return                  # ya está, con la letra de Mid: no se reescribe
	lz.select_page(0)
	lz.clear_sequence()
	lz.place_element("fuego")
	lz.place_sigil("flecha")


static func pagina_escrita() -> bool:
	return not Repertoire.paginas.is_empty() and String((Repertoire.paginas[0] as Dictionary).get("elemento", "")) == "fuego"


## Un puñado de bayas (lo que roba el gato).
static func bayas() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "BayasRobadas"
	var pieza := load("res://arte/piezas/baya_suelta.tscn") as PackedScene
	for d: Vector3 in [Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.03), Vector3(0.0, 0.07, -0.08)]:
		var b := pieza.instantiate() as Node3D
		b.position = d
		raiz.add_child(b)
	return raiz


## La caja de siempre, arriba: abajo tapaba al gato, la valla y la puerta, que la cámara A deja al sur de Mid.
class CajaArriba extends CajaDialogo:
	var arriba := 74.0

	func recolocar() -> void:
		if is_node_ready():
			_ajustar_alto.call_deferred()

	func _ajustar_alto() -> void:
		# Con el libro abierto, más estrecha: no tapa la vida.
		var mitad := 310.0 if arriba < 20.0 else 360.0
		_panel.offset_left = -mitad
		_panel.offset_right = mitad
		_texto.custom_minimum_size.x = mitad * 2.0 - 40.0
		_panel.anchor_top = 0.0
		_panel.anchor_bottom = 0.0
		_panel.grow_vertical = Control.GROW_DIRECTION_END
		_panel.offset_top = arriba
		_panel.offset_bottom = arriba + _panel.get_combined_minimum_size().y


## EL GATIPEDRO DEL TUTORIAL: sin IA ni combate. Anda por los puntos que le dan, salta donde se le dice y espera.
class Gato extends Node:
	signal llegado
	var pj: Pj3D
	var actuacion: GatipedroActuacion
	var suelo: Callable                  ## Vector3 -> Vector3 con la altura del suelo puesta
	var carga: Node3D                    ## lo que lleva en la boca (null = nada)
	var _puntos: Array = []              ## {p: Vector3, salto: float}
	var _desde := Vector3.ZERO
	var _t := 0.0
	var _dur := 0.0

	func montar(p_mundo: Node3D, pos: Vector3) -> bool:
		pj = p_mundo.call("_personaje", ["gatipedro"], pos) as Pj3D
		if pj == null:
			return false
		pj.name = "GatoTutorial"
		actuacion = GatipedroActuacion.new(pj)
		actuacion.reproducir("alerta")
		return true

	func llevar(cosa: Node3D) -> void:
		carga = cosa
		add_child(cosa)
		_colocar_carga()

	func soltar(pos: Vector3) -> Node3D:
		var c := carga
		carga = null
		if c != null:
			c.global_position = pos
		return c

	## `puntos`: [[Vector3, alto_del_salto], …]
	func ir(puntos: Array) -> void:
		_puntos = puntos.duplicate()
		actuacion.reproducir("marcha")
		_siguiente()

	func andando() -> bool:
		return not _puntos.is_empty() or _dur > 0.0

	func _siguiente() -> void:
		var d: Array = _puntos.pop_front()
		_desde = pj.position
		_desde.y = _suelo_en(pj.position).y
		var hasta: Vector3 = d[0]
		_t = 0.0
		_dur = maxf(0.05, Vector2(hasta.x - _desde.x, hasta.z - _desde.z).length() / VEL_GATO)
		set_meta("hasta", hasta)
		set_meta("salto", float(d[1]))
		var dir := Vector3(hasta.x - _desde.x, 0.0, hasta.z - _desde.z)
		if dir.length() > 0.01:
			pj.mirar(dir.normalized(), 1.0)

	func _suelo_en(p: Vector3) -> Vector3:
		return suelo.call(p) if suelo.is_valid() else p

	func _colocar_carga() -> void:
		if carga != null and pj != null and is_instance_valid(pj):
			var delante := pj.global_transform.basis.z.normalized()
			carga.global_position = pj.global_position + Vector3(0.0, 0.42, 0.0) + delante * 0.28

	func _process(delta: float) -> void:
		if pj == null or not is_instance_valid(pj):
			return
		actuacion.avanzar(delta)
		if _dur > 0.0:
			_t += delta
			var k := clampf(_t / _dur, 0.0, 1.0)
			var hasta: Vector3 = get_meta("hasta")
			var p := _desde.lerp(hasta, k)
			pj.position = _suelo_en(p) + Vector3.UP * sin(k * PI) * float(get_meta("salto"))
			if k >= 1.0:
				_dur = 0.0
				if _puntos.is_empty():
					actuacion.reproducir("alerta")
					llegado.emit()
				else:
					_siguiente()
		_colocar_carga()


## LA GUÍA SOBRE EL LIBRO VERDE: el libro de verdad (`LibroRojo`), con la runa punteada pintada ENCIMA de su círculo de dibujo, desde una capa propia.
## Se dibuja en el libro como en el juego: lo reconoce y lo escribe él en la página. Un trazo que no reconoce se borra solo y se repite; la tecla de
## interactuar lo escribe sola. Con `simbolo` vacío no hay guía: la tecla de interactuar es «seguir».
class Calco extends Control:
	signal hecha
	signal seguir
	const T_BORRAR := 1.4
	const T_HECHA := 1.2
	var libro: LibroRojo
	var simbolo := ""
	var es_sello := true
	var color := Color.WHITE
	var _borrar := -1.0
	var _t_hecha := -1.0

	func preparar(p_libro: LibroRojo) -> void:
		libro = p_libro
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		libro.rechazado.connect(_rechazado)

	func pedir(id: String, sello: bool, p_color: Color) -> void:
		simbolo = id
		es_sello = sello
		color = p_color
		_t_hecha = -1.0

	## ¿Está ya en la página lo que se pide?
	func escrito() -> bool:
		if es_sello:
			return libro._simbolo_actual_de("nucleo") == simbolo
		return libro.glifos_en_huecos().any(func(g: Dictionary) -> bool: return String(g["nombre"]) == simbolo)

	## Los trazos de la guía, en coordenadas del libro (la misma runa que enseña su catálogo: `TrazosRectos`).
	func trazos() -> Array:
		var zona: Dictionary = libro.zona_trazado()
		var centro: Vector2 = zona["centro"]
		var lado: float = float(zona["radio"]) * 1.45
		var salida: Array = []
		for linea: PackedVector2Array in TrazosRectos.guia_polilineas(TrazosRectos.texto_guia(simbolo, es_sello)):
			var pts := PackedVector2Array()
			for i in range(1, linea.size()):
				var a := centro + (linea[i - 1] - Vector2(0.5, 0.5)) * lado
				var b := centro + (linea[i] - Vector2(0.5, 0.5)) * lado
				var n := maxi(1, ceili(a.distance_to(b) / 9.0))
				for k in n:
					pts.append(a.lerp(b, float(k) / float(n)))
			pts.append(centro + (linea[linea.size() - 1] - Vector2(0.5, 0.5)) * lado)
			salida.append(pts)
		return salida

	## Punto del libro en la pantalla (la guía y las pruebas).
	func en_pantalla(p: Vector2) -> Vector2:
		return libro.get_global_transform_with_canvas() * p

	func escribir_sola() -> void:
		if simbolo == "" or escrito():
			return
		libro._borrar_trazo()
		libro.cerrar_gesto(trazos())

	func _rechazado(_destino: String, _aviso: String) -> void:
		_borrar = 0.0

	func _input(ev: InputEvent) -> void:
		if libro == null or not libro.abierto or ev.is_echo() or not ev.is_action_pressed("interactuar"):
			return
		get_viewport().set_input_as_handled()      # con el libro abierto la E no pasa de página
		if simbolo == "":
			seguir.emit()
		else:
			escribir_sola()

	func _process(delta: float) -> void:
		if libro == null or not libro.abierto:
			return
		if libro.caster().page != 0:
			libro.ir_a_pagina(0)
		if _borrar >= 0.0:
			_borrar += delta
			if libro._dibujando:
				_borrar = -1.0
			elif _borrar >= T_BORRAR:
				_borrar = -1.0
				libro._borrar_trazo()
				libro.queue_redraw()
		if simbolo != "" and escrito():
			_t_hecha = maxf(_t_hecha, 0.0) + delta
			if _t_hecha >= T_HECHA:
				simbolo = ""
				_t_hecha = -1.0
				hecha.emit()
		queue_redraw()

	func _draw() -> void:
		if libro == null or not libro.abierto or simbolo == "" or escrito():
			return
		for linea: PackedVector2Array in trazos():
			var pts := PackedVector2Array()
			for p in linea:
				pts.append(en_pantalla(p))
			var hueco := 0.0
			for i in range(1, pts.size()):
				hueco += pts[i].distance_to(pts[i - 1])
				if hueco >= 14.0:
					hueco = 0.0
					draw_circle(pts[i], 3.5, Color(color, 0.9))
			draw_circle(pts[0], 8.0, color)
			draw_arc(pts[0], 13.0, 0.0, TAU, 32, Color(color, 0.7), 2.0, true)
			var fin := pts[pts.size() - 1]
			var rumbo := (fin - pts[maxi(0, pts.size() - 3)]).normalized()
			draw_colored_polygon(PackedVector2Array([fin + rumbo * 10.0, fin + rumbo.orthogonal() * 7.0, fin - rumbo.orthogonal() * 7.0]), color)
