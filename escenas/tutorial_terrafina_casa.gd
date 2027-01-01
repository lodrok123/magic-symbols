extends "res://escenas/terra_fina_casa_mid.gd"
## TUTORIAL, LA CASA DE MID (provisional): quién es Mid, dibujar fuego y flecha en el libro, y el gatipedro que le quita las bayas.
## Pasos: intro1 → intro2 → mesa → sello → glifo → lanzar → robo → puerta (sale a la plaza del tutorial).
## Escena: escenas/TutorialTerraFinaCasa.tscn. La casa de antes (PrototipoTerraFinaCasaMid) no cambia.

const Tut := preload("res://escenas/tutorial_terrafina.gd")
## Por dónde entra y sale el gatipedro (metros de la sala: x, z, salto).
const RUTA_GATO: Array = [
	Vector3(0.9, 2.2, 0.0), Vector3(2.0, 1.5, 0.0),          # llega a la mesa
	Vector3(0.8, 2.6, 0.0), Vector3(0.0, 3.8, 0.0), Vector3(0.0, 4.9, 0.0),   # y se va por la puerta
]
const GATO_DESDE := Vector2(0.0, 4.4)
## La mesa, para abrir el libro: hasta dónde llega la mano (metros de la sala).
const MESA := Vector4(2.17, 0.88, 5.18, 2.12)
const ALCANCE_MESA := 0.9
const BAYAS_EN := Vector2(2.7, 1.5)

var tutorial: Tut
var calco: Tut.Calco
var _pagina_en_blanco := false
var gato: Tut.Gato
var bayas: Node3D


func _ready() -> void:
	tutorial = Tut.crear(self)
	super._ready()
	Tut.registrar_niveles()
	for nombre: String in ["PuertaCalle"]:
		var n := get_node_or_null(nombre)
		if n != null:
			remove_child(n)
			n.queue_free()
	bayas = Tut.bayas()
	add_child(bayas)
	bayas.position = punto_maqueta(BAYAS_EN.x, BAYAS_EN.y) + Vector3.UP * (1.02 * ESCALA)
	add_child(tutorial)
	tutorial.cambiar("intro1")


## Lo llama el tutorial cada fotograma.
func paso_tutorial(_delta: float) -> void:
	var jug := Tut.jugador_de(self)
	if jug == null or get("_velo") != null:
		return
	_quitar_salida_de_serie()
	match tutorial.paso:
		"intro1":
			_parada(jug, "Mid vive en Terra Fina, la ciudad de los mouros, bajo la montaña.", "Mid")
			if tutorial.pulsa_interactuar():
				tutorial.cambiar("intro2")
		"intro2":
			_parada(jug, "Hoy va a escribir su primer hechizo en el libro.", "Mid")
			if tutorial.pulsa_interactuar():
				jug.bloquear(false)
				tutorial.cambiar("mesa")
		"mesa":
			tutorial.aviso("Acércate a la mesa y pulsa %s para abrir el libro." % Tut.tecla("interactuar"))
			if _junto_a_la_mesa(jug):
				tutorial.mostrar_pista("Abrir el libro")
				if tutorial.pulsa_interactuar():
					_abrir_libro(jug)
			else:
				tutorial.ocultar_pista()
		"sello":
			if not _libro_abierto():
				_dejar_el_libro(jug)
			else:
				tutorial.aviso("1 de 2 · Sello (elemento): fuego. Sigue los puntos (%s: solo)." % Tut.tecla("interactuar"))
		"glifo":
			if not _libro_abierto():
				_dejar_el_libro(jug)
			else:
				tutorial.aviso("2 de 2 · Glifo (forma): flecha. Sigue los puntos (%s: solo)." % Tut.tecla("interactuar"))
		"lanzar":
			var texto := "Ya está escrito. Fuera de la ciudad lo lanzarás así: mantén la tecla %s, apunta con el ratón y suelta." % Tut.tecla("pagina_1")
			if _libro_abierto():
				tutorial.aviso(texto, "", "[%s] seguir" % Tut.tecla("interactuar"))
			else:
				_parada(jug, texto, "Mid")
				if tutorial.pulsa_interactuar():
					_cerrar_libro()
					_empezar_robo()
		"robo":
			_parada(jug, "¡Un gatipedro!", "", false)
		"puerta":
			jug.bloquear(false)
			tutorial.aviso("¡Se lleva las bayas! Sal por la puerta y síguelo.")
			if _en_la_puerta(jug.position):
				Tut.escribir_pagina(Tut.lanzador_de(self))
				if Niveles.ir_a(self, Tut.NIVEL_PLAZA + ":casa_mid"):
					tutorial.cambiar("fuera")
					Comun.sin_resumen()


func _parada(jug: Jugador3D, texto: String, nombre: String, seguir: bool = true) -> void:
	if not jug.bloqueado:
		jug.bloquear(true)
	tutorial.aviso(texto, nombre, "[%s] seguir" % Tut.tecla("interactuar") if seguir else "")


## La salida de la pieza del mapa (E en la puerta) llevaría a la plaza de siempre: fuera.
func _quitar_salida_de_serie() -> void:
	var s := find_child("a_plaza", true, false)
	if s != null:
		s.get_parent().remove_child(s)
		s.queue_free()


func _junto_a_la_mesa(jug: Jugador3D) -> bool:
	var m := Vector2((jug.position.x - ORIGEN.x) / ESCALA, (jug.position.z - ORIGEN.z) / ESCALA)
	var cerca := m.clamp(Vector2(MESA.x, MESA.y), Vector2(MESA.z, MESA.w))
	return m.distance_to(cerca) <= ALCANCE_MESA


func _en_la_puerta(p: Vector3) -> bool:
	var m := Vector2((p.x - ORIGEN.x) / ESCALA, (p.z - ORIGEN.z) / ESCALA)
	return absf(m.x) < PUERTA_ANCHO and m.y > PUERTA_Z


## EL LIBRO VERDE DE VERDAD, con la guía encima. En la ciudad no se abre: la meta lo permite mientras dura (lanzar sigue sin poderse).
func _abrir_libro(jug: Jugador3D) -> void:
	var lz := Tut.lanzador_de(self)
	if lz == null or lz.libro_rojo == null:
		return
	if not _pagina_en_blanco:
		_pagina_en_blanco = true
		lz.select_page(0)
		lz.clear_sequence()
	set_meta("libro_permitido", true)
	lz.libro_rojo.ir_a_pagina(0)
	lz.libro_rojo.abrir()
	if not lz.libro_rojo.abierto:
		remove_meta("libro_permitido")
		return
	jug.bloquear(true)
	calco = tutorial.poner_calco(lz.libro_rojo)
	calco.hecha.connect(_runa_escrita, CONNECT_DEFERRED)
	calco.seguir.connect(_seguir, CONNECT_DEFERRED)
	tutorial.en_libro(true)
	_siguiente_runa()


func _siguiente_runa() -> void:
	calco.pedir("fuego", true, Color(0.86, 0.33, 0.05))
	if not calco.escrito():
		tutorial.cambiar("sello")
		return
	calco.pedir("flecha", false, Color(0.86, 0.33, 0.05))
	if not calco.escrito():
		tutorial.cambiar("glifo")
		return
	calco.pedir("", false, Color.WHITE)
	tutorial.cambiar("lanzar")


func _runa_escrita() -> void:
	if calco != null and is_instance_valid(calco):
		_siguiente_runa()


func _seguir() -> void:
	if tutorial.paso == "lanzar":
		_cerrar_libro()
		_empezar_robo()


func _libro_abierto() -> bool:
	return calco != null and is_instance_valid(calco) and calco.libro.abierto


## Cerró el libro a medias (con su tecla o Esc): lo escrito se queda y se vuelve a la mesa.
func _dejar_el_libro(jug: Jugador3D) -> void:
	_cerrar_libro()
	jug.bloquear(false)
	tutorial.cambiar("mesa")


func _cerrar_libro() -> void:
	if calco != null and is_instance_valid(calco):
		if calco.libro.abierto:
			calco.libro.cerrar(false)
		calco.get_parent().queue_free()
		if has_meta("libro_permitido"):
			remove_meta("libro_permitido")
		tutorial.en_libro(false)
	calco = null


func _empezar_robo() -> void:
	tutorial.cambiar("robo")
	gato = Tut.Gato.new()
	add_child(gato)
	if not gato.montar(self, punto_maqueta(GATO_DESDE.x, GATO_DESDE.y)):
		tutorial.cambiar("puerta")
		return
	gato.ir(_puntos(0, 2))
	gato.llegado.connect(_en_la_mesa, CONNECT_ONE_SHOT)


func _puntos(desde: int, hasta: int) -> Array:
	var r: Array = []
	for i in range(desde, hasta):
		var v: Vector3 = RUTA_GATO[i]
		r.append([punto_maqueta(v.x, v.y), v.z])
	return r


func _en_la_mesa() -> void:
	remove_child(bayas)
	gato.llevar(bayas)
	gato.ir(_puntos(2, RUTA_GATO.size()))
	gato.llegado.connect(_se_ha_ido, CONNECT_ONE_SHOT)


func _se_ha_ido() -> void:
	gato.pj.visible = false
	bayas.visible = false
	tutorial.cambiar("puerta")
