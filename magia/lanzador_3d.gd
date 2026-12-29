class_name Lanzador3D
extends "res://magia/lanzador/lanzador_apuntado.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (26/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el ciclo de vida del nodo (`_ready`, `_process`, `_unhandled_input`)
## y es el que se instancia (`class_name Lanzador3D`).
##   magia/lanzador/lanzador_datos.gd   datos: constantes, señales, variables y static vars del Lanzador.
##   magia/lanzador/lanzador_clases.gd   clases internas (Receta3D, Burbuja, MuroFuego, ZonaV2, SolidezV2, BarreraFuego...).
##   magia/lanzador/lanzador_terreno.gd   terreno: reenvíos estáticos de celda, altura, hielo, presos, agua y huellas.
##   magia/lanzador/lanzador_progresion.gd   progresión: kits, progresion_de, aplicar_progresion.
##   magia/lanzador/lanzador_interfaz.gd   interfaz: HUD, avisos, libro abierto o bloqueado, aviso_* y notas_*.
##   magia/lanzador/lanzador_construccion.gd   construcción: tierra, piedra, losas, plataformas, suelos, columnas, puede_construir_en, rechazos y caducidades.
##   magia/lanzador/lanzador_trazado.gd   trazado: trazar, solidez, barreras, golpes y burbuja.
##   magia/lanzador/lanzador_disparo.gd   disparo: lanzar_ahora, conjuro, cast point y lanzar_hechizo.
##   magia/lanzador/lanzador_haz.gd   haz sostenido y sobrecarga.
##   magia/lanzador/lanzador_apuntado.gd   apuntado: modo lanzar, marcadores, previsualización, páginas y buffer.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## lee las constantes con `ConstantesGuion.de(script)` (nucleo/constantes_guion.gd), que recorre `get_base_script()`.
## ---------------------------------------------------------------------------------------------------------------------

## LANZADOR DE HECHIZOS EN 3D (Test 3). Dueño: Juego.
##
## Sustituyó a spellcaster.gd en la maqueta 3D. Desde M4 (13/10) HEREDA de Grimorio (magia/grimorio.gd, un Node3D; spellcaster.gd era Node2D). El grimorio, el reconocedor $P, las tres páginas,
## la recarga y el aviso de fallos son los mismos, y cambia solo dos cosas:
##   1. Las REGLAS DEL LIBRO: un glifo por sector (el segundo se rechaza con aviso) y una receta por página
##      (con ratón, todos los glifos de la página se funden en un hechizo). `pilar` y `retardo` no están activos.
##   2. QUÉ SALE al lanzar: ya no hay Area2D ni Spell; la receta (`Receta3D` → `Hechizo`) se lee en CASILLAS y se
##      materializa en 3D con el modo lanzar (4.1b), la tierra y el hielo que caducan (4.1c) y la altura (4.4).
##
## CONTRATO on_spell_hit (publicado en docs/DIARIO.md, 2026-10-06):
##
##   func on_spell_hit(rune_data: RuneData, direccion: Vector3, hechizo: Hechizo = null) -> void
##
## Lo implementa cualquier nodo que quiera reaccionar a un hechizo: un Area3D en la capa CAPA_REACTIVO. Se decide por
## las etiquetas de `rune_data.tags`, nunca por `rune_type`. `direccion` es horizontal y unitaria (y = 0), o ZERO si el
## hechizo está quieto. Opcionales (si faltan se asume lo de siempre):
##   spell_reacts(rune_data, direccion, hechizo = null) -> bool     ¿cambia algo de verdad? (falta = sí)
##   (H6) `hechizo` es el Hechizo que golpea, cuando el lanzador lo tiene: sus propiedades físicas (temperatura, humedad, conductividad, empuje…) mandan sobre las etiquetas (ver `Materia`).
##   Es OPCIONAL: `_golpear` solo lo pasa a los métodos que declaran el tercer argumento (`_admite_hechizo`); los que siguen con dos no cambian.
##   spell_passes_through() -> bool                 superficie: reacciona pero no detiene
##   spell_flies_over(rune_data, cargado) -> bool   deja pasar a algunos (el agua al viento)
##   carried_element() -> RuneData                  lo que el viento puede llevarse (una llama)
##   bloquea_proyectiles(proyectil) -> bool         (zona en CAPA_BLOQUEO) ¿para a este proyectil?
##   refleja_a(proyectil) -> bool                   (zona en CAPA_BLOQUEO) ¿lo devuelve?
##   push(direccion: Vector3, fuerza: float)        viento y atracción empujan a quien lo tenga
##   nivel_altura() -> int                          niveles que ocupa. Falta = 1 (un objeto de pie). 0 = a ras (fogata, charco,
##                                                  placa, puente): reacciona a lo que pasa POR ENCIMA o lo toca, pero no lo detiene;
##                                                  lo que vuela a un nivel más alto que el objeto (levitación) lo salta.
##
## DÓNDE ESTÁ EL SUELO: no es un Area3D. Cada hechizo marca el suelo llamando a Vfx3D.lanzar(elemento, origen, destino)
## UNA vez por casilla; el impacto del Vfx3D llega a PruebaTest2._al_impactar (ESTADOS_SUELO.md). Por eso aquí NO se
## llama nunca a _al_impactar a mano: un impacto repetido aplicaría dos veces su transición de estado.

func _ready() -> void:
	super._ready()
	process_mode = Node.PROCESS_MODE_ALWAYS      # para deshacer la pausa del libro (5.2)
	add_to_group("player")      # el libro busca ahí un nodo 2D desde el que sonar (Sfx)
	Repertoire.aim_with_mouse = true
	aplicar_progresion(progresion_de(mundo))
	cargar_paginas()      # Grimorio._ready ya las leyó, pero ANTES de la progresión: con otro libro los huecos no coincidían
	if agua_con_fisica and mundo != null:
		montar_agua_sim()
	_precalentar_apuntado.call_deferred()

## 18/12/2026 (tirón al apuntar, medir_apuntar_desglose.gd): la PRIMERA vez que se apunta en un nivel, `_crear_marcadores` costaba ~80 ms (Apuntado3D, la
## previsión de reacciones, los discos y la imagen del cursor estrenándose). Se estrenan aquí, mientras carga el nivel: se crean y se quitan en el mismo
## fotograma, sin llegar a verse ni a tocar el cursor (`_poner_cursor` no se llama). Tampoco deja nada en el registro de partida.
func _precalentar_apuntado() -> void:
	if mundo == null or not is_instance_valid(mundo) or not mundo.is_inside_tree() or modo_lanzar or not PRECALENTAR_APUNTADO:
		return
	var prep: Dictionary = _preparado
	var cursor_antes: String = cursor_puesto
	_preparado = {}
	var clave_cursor: String = "%s|%s" % [Apuntado3D.color_de("", Color.WHITE).to_html(), false]
	cursor_puesto = clave_cursor                  # que `_crear_marcadores` no cambie el cursor
	_crear_marcadores(Color.WHITE)
	if cursor_puesto != clave_cursor and cursor_antes == "" and DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null)       # (si aun así lo cambió, se devuelve el del sistema)
	cursor_puesto = cursor_antes
	Sensacion3D.toro_carga()
	CASILLAS_POSICION_3D.sombreador()
	for m in [_marca_origen, _marca_flecha, _marca_alcance, _marca_radio_minimo, _apuntado, _vista_reaccion]:
		if m != null and is_instance_valid(m):
			(m as Node3D).visible = false
			(m as Node).queue_free()
	_marca_origen = null
	_marca_flecha = null
	_marca_alcance = null
	_marca_radio_minimo = null
	_apuntado = null
	_vista_reaccion = null
	_preparado = prep

## Interruptor del precalentado (las pruebas que cuentan nodos del mundo pueden apagarlo).
static var PRECALENTAR_APUNTADO: bool = true

func _unhandled_input(ev: InputEvent) -> void:
	if not modo_lanzar:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.is_action("pausa"):
		_cancelar_modo()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancelar_modo()
			var gj: Variant = jugador.get("guardia") if jugador != null else null
			if gj is Guardia:
				(gj as Guardia).ignorar_pulsacion()      # 5/12: este clic derecho cancela el apuntado y NO levanta la guardia (hay que soltarlo y volver a pulsar)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not _rapido:       # A1: en el modo rápido el clic izquierdo no fija origen ni arrastra: apunta el ratón y suelta la tecla
			if mb.pressed:
				_actualizar_puntero(mb.position)
				_fijado = true
				_origen_fijo = _origen_vivo
			elif _fijado:
				_actualizar_puntero(mb.position)
				_soltar()
			get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion and not _rapido:       # en el modo rápido el ratón se lee cada fotograma (`_actualizar_raton_rapido`)
		_actualizar_puntero((ev as InputEventMouseMotion).position)

func _process(delta: float) -> void:
	if Engine.time_scale > 0.0 and delta > 0.0:
		_periodo_imagen = delta / Engine.time_scale
	if libro_abierto() and hay_combate_que_impide_libro():
		# 5/11: empezó el combate con el libro abierto: se cierra sin lanzar la página (el lanzamiento rápido sigue en 1/2/3).
		libro.call("cerrar_sin_lanzar")
		_rechazar_libro_en_combate()
	if libro_abierto():
		if get_tree().paused:
			get_tree().paused = false        # 5.2: el libro de spellbook.gd pausa; aquí solo se ralentiza
	elif _libro_lento:
		_fin_libro_lento()                   # cerrado por otro camino (sin lanzar)
	if get_tree().paused:
		return                               # pausa real (muerte, victoria): nada se mueve
	_vigilar_tecla_sujeta()
	_atender_buffer(delta)
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.paso(delta)                 # avanza en pasos fijos por dentro; con el libro abierto va más lento, como todo
		for cb in Terreno3D.agua_sim.cambios():
			agua_cambio.emit(cb["c"], cb["agua"])
			Terreno3D._avisar(cb["c"], "agua")       # M2: lo mismo, para quien escuche a Mundo3D
		procesar_cambios_hielo()             # 11.13: el hielo que se suelta solo al acabar su tiempo
		vigilar_presos()                     # 11.15: grietas en la costra cuando al hielo le queda poco
	ReaccionesSuelo3D.sincronizar_hierba(mundo)      # 21/10: «quemada» de la hierba que arde (y se quita si el agua la apaga)
	super._process(delta)
	if conjurando:
		_t_conjuro += delta
	_avanzar_caducidades(delta)
	_avanzar_haz_sostenido(delta)
	if modo_lanzar:
		if Time.get_ticks_msec() - _ms_modo > int(TIEMPO_MAX_MODO * 1000.0):
			avisar("Lanzamiento cancelado")
			_cancelar_modo()
			return
		if _rapido:
			_actualizar_raton_rapido()      # A1: ella se mueve aunque el ratón esté quieto: origen y previsualización se recalculan cada fotograma
			_avanzar_sobrecarga(delta)      # C1
			if not modo_lanzar:
				return                      # 28/12: el chorro ha salido solo (`HAZ_MANTENIDO`)
		_pintar_marcadores()
		if jugador != null:
			jugador.call("mirar_hacia", _direccion_actual())
