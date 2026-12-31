class_name LibroRojo
extends "res://presentacion/ui/libro_rojo/libro_rojo_mandos.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el ciclo de vida y la entrada del nodo (`_ready`, `_input`, `_gui_input`, `_process`,
## `_draw`) y es el que se instancia (`class_name LibroRojo`).
##   presentacion/ui/libro_rojo/libro_rojo_datos.gd       datos: señales, constantes (medidas de la lámina, colores, familias), static vars y variables de estado.
##   presentacion/ui/libro_rojo/libro_rojo_pagina.gd      la página y sus runas: catálogo y fichas, sellos, huecos, anidación, destino elegido y orden de los glifos.
##   presentacion/ui/libro_rojo/libro_rojo_geometria.gd   geometría y piezas de dibujo: rectángulos del libro, posiciones de huecos y sellos, hojas, texto, botones y guía animada.
##   presentacion/ui/libro_rojo/libro_rojo_trazos.gd      lectura de trazos: rectificar, reconocer, cierre al soltar, rayas y candidatos vivos de las notas.
##   presentacion/ui/libro_rojo/libro_rojo_tinta.gd       la tinta: vuelo y escritura del símbolo, letra de la jugadora, huecos y alojamientos encendidos.
##   presentacion/ui/libro_rojo/libro_rojo_gesto.gd       el gesto: cerrar lo dibujado, aceptar o rechazar (con la explicación del tramo malo) y el modo grabación de muestras.
##   presentacion/ui/libro_rojo/libro_rojo_esquema.gd     esquema bajo la rueda: vista previa de lo que cambiaría, casillas que toca el hechizo y coste de tinta.
##   presentacion/ui/libro_rojo/libro_rojo_cuaderno.gd    notas del personaje, cuaderno de runas con práctica y «Tus hechizos» (recetas de guía).
##   presentacion/ui/libro_rojo/libro_rojo_paginas.gd     dibujo de las dos páginas: trazado, conjuro, anidación, pestañas, botones y pie.
##   presentacion/ui/libro_rojo/libro_rojo_mandos.gd      mandos: abrir y cerrar, renombrar, pasar de página, cintas, clics y botones, y la runa a la mano.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## usa `ConstantesGuion.de(script)` / `ConstantesGuion.fuente(script)` (nucleo/constantes_guion.gd), que recorren toda la cadena.
## ---------------------------------------------------------------------------------------------------------------------

## LIBRO ROJO · LIBRO DE PRUEBA (22/11, sesión HECHIZOS; docs/PROPUESTA_LIBRO_ROJO_Y_TRANSICIONES_2026-11-22.md, §17 y PLAN_HECHIZOS §6.5).
## Pablo: «implementa un libro de prueba para probar». Es un libro SEPARADO: no sustituye a `spellbook.gd` ni toca los libros «bosque» y «avanzado». Se abre con L en
## `laboratorios/LabLibroRojo.tscn` y escribe en las MISMAS páginas del lanzador (`Grimorio`): el reconocimiento (`add_gesture`), el guardado y lo que se lanza con 1/2/3 son
## los de siempre, el mismo `Hechizo`.
##   · Página IZQUIERDA: una sola zona para trazar. Dice qué círculo y qué hueco se rellena, enseña la GUÍA tenue de la familia que se espera y, si se elige un símbolo
##     en el catálogo, su gesto animado para practicar (sin inscribirlo).
##   · Página DERECHA: el conjuro entero. Doble contorno = una manifestación. A: un sello y su corona (3 → 6 huecos). B: dos sellos en el MISMO contorno (la combinación del
##     libro avanzado: `element2`, `CombosSellos`), con su transición de ~0,75 s. C (anidación, H12): principal e hijo con contornos propios y una condición; EDITABLE
##     (sello y glifos del hijo, condición, 6 glifos en total, mover glifos de un círculo a otro), pero el hijo NO se lanza todavía (H12 es para después de la demo).
##   · Elegir un hueco → dibujar a la izquierda → la tinta lo escribe trazo a trazo. Si no se reconoce, el trazo SE QUEDA para corregirlo (clic derecho lo borra).
##   · El trazo se RECTIFICA a la escala de la zona antes de reconocerlo (`GestureRectify`, como el libro de siempre con su círculo): sin eso, una runa dibujada pequeña
##     en esta zona grande se reconocía 12 de 72 veces; rectificada, 72 de 72 (medido el 22/11). Cada intento se apunta en `PlayLog` («libro_rojo_trazo»).
##   · Catálogo en una pestaña (no tapa el conjuro) con la CAPACIDAD a la vista. Orden de los glifos «dibujo» u «huecos» (H4, §17.1). Nombre (H16) y coste (H9).

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k: Key = (ev as InputEventKey).keycode
		if renombrando():
			if k == KEY_ESCAPE:
				terminar_renombrar(false)        # Escape deja el nombre como estaba y NO cierra el libro
				get_viewport().set_input_as_handled()
			return                               # el resto de teclas son del campo de texto (T, 1/2/3 y G no hacen lo suyo)
		var es_abrir: bool = ev.is_action(accion_abrir) if en_juego() else k == KEY_L
		if es_abrir and not abierto and en_juego() and get_tree().paused:
			return                     # 2/12 (interfaz, tanda 3): con la bolsa o las páginas del libro abiertas, T es de ellas (la cinta Glifos): no se traga aquí
		if es_abrir:
			if abierto:
				cerrar(true)
			else:
				abrir()
			get_viewport().set_input_as_handled()
		elif abierto and k == KEY_ESCAPE:
			cerrar()
			get_viewport().set_input_as_handled()
		elif abierto and not _dibujando and not catalogo_abierto and k == TECLA_GRABAR and grabacion_disponible():
			_alternar_grabacion()
			get_viewport().set_input_as_handled()
		elif abierto and grabando and not _dibujando and _tecla_de_grabacion(ev, k):
			get_viewport().set_input_as_handled()
		elif abierto and not _dibujando and not grabando:
			# 6/12/2026 (Pablo: «con el libro nuevo, el verde, han dejado de funcionar las páginas 1/2/3»): con el libro ABIERTO, 1/2/3 pasan página, como en el
			# libro de siempre (`Spellbook`: «fuera lanza la página 2, dentro te lleva a ella»). Antes solo se podía cambiar con la pestaña del lateral.
			# 29/12/2026: con más de cuatro páginas 1-4 son las del CAPÍTULO abierto y Q / E pasan de página en página, con vuelta.
			var lz: Grimorio = caster()
			var tecla: int = Controles.tecla_pagina_de(ev)
			if tecla >= 0:
				if lz != null and ir_a_pagina(lz.pagina_de_tecla(tecla)):
					Sfx.play_ui("pagina")
				get_viewport().set_input_as_handled()
			elif lz != null and not catalogo_abierto and (ev.is_action("pestana_anterior") or ev.is_action("pestana_siguiente")):
				if pasar_pagina(-1 if ev.is_action("pestana_anterior") else 1):
					Sfx.play_ui("pagina")
				get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------------------------------------------------
#  Grabación de muestras (ver TECLA_GRABAR)
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not abierto:
		return
	_avanzar_tinta(delta)
	if _cuenta > 0.0:
		_cuenta -= delta
		if _cuenta <= 0.0 and not _dibujando and not _trazos.is_empty() and not _trazo_rechazado:
			cerrar_gesto()
	if _t_rechazo >= 0.0:
		_t_rechazo += delta
		if _t_rechazo >= T_FLASH_RECHAZO:
			_t_rechazo = -1.0
	if not _escritura.is_empty():
		_escritura["t"] = float(_escritura["t"]) + delta
		if float(_escritura["t"]) >= T_ESCRITURA:
			_escritura = {}
	if _t_hueco_nuevo >= 0.0:
		_t_hueco_nuevo += delta
		if _t_hueco_nuevo >= T_HUECO_NUEVO:
			_t_hueco_nuevo = -1.0
	if _t_pagina_nueva >= 0.0:
		_t_pagina_nueva += delta
		if _t_pagina_nueva >= T_HUECO_NUEVO * 2.0:
			_t_pagina_nueva = -1.0
	if _t_combinar >= 0.0:
		_t_combinar += delta
		if _t_combinar >= T_COMBINAR + 0.35:
			_t_combinar = -1.0
	_t_practica = fmod(_t_practica + delta, T_PRACTICA + 0.5)
	if _prac_cuenta > 0.0:
		_prac_cuenta -= delta
		if _prac_cuenta <= 0.0 and not _prac_dibujando and not _prac_trazos.is_empty():
			evaluar_practica()
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  Ratón
# ---------------------------------------------------------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if not abierto:
		return
	if renombrando():
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			terminar_renombrar(true)             # pulsar fuera del campo guarda el nombre (ese clic no hace nada más)
			accept_event()
		return
	if catalogo_abierto:
		_gui_cuaderno(ev)
		return
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _clic(mb.position):
				accept_event()
				return
			# 21/12/2026 (tanda 1): se dibuja en TODA la página izquierda, no solo dentro del círculo guía: empezar un palo por fuera del aro ya no se pierde.
			if not catalogo_abierto and (familia_esperada() != "" or grabando) and pagina_izq().has_point(mb.position):
				if _trazo_rechazado:
					_borrar_trazo()                  # empezar a dibujar tras un rechazo: se corrige desde cero
				if _trazos.is_empty():
					_tintas.clear()
					_tinte = TINTA                   # 29/12/2026: un gesto nuevo empieza en tinta negra
				_dibujando = true
				_trazo = PackedVector2Array([mb.position])
				_pluma_pos = mb.position
				_pluma_pos_prev = mb.position
				_pluma_vel = 0.0
				_tinta = TintaViva.new()
				_tinta.punto(0.0, _reloj)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _dibujando:
			_dibujando = false
			if _trazo.size() >= 2:
				_trazos.append(_trazo)
				if _tinta != null:
					_tinta.levantar()
				_tintas.append(_tinta)
				_trazo = PackedVector2Array()
				if gesto_terminado():
					_cierre = "soltar"
					cerrar_gesto()                   # la espera era para saber si faltaba un trazo: aquí ya no puede faltar
					_cierre = "pausa"
				else:
					_pausa_gesto = _pausa_tras_soltar()
					_cuenta = _pausa_gesto
					if SONIDO_FIN_TRAZO != "":
						Sfx.play_ui(SONIDO_FIN_TRAZO)
			_trazo = PackedVector2Array()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_clic_derecho(mb.position)
			accept_event()
	elif ev is InputEventMouseMotion and not _dibujando:
		_raton = (ev as InputEventMouseMotion).position
	elif ev is InputEventMouseMotion and _dibujando:
		var p: Vector2 = (ev as InputEventMouseMotion).position
		_pluma_pos = p
		if _trazo.is_empty() or _trazo[_trazo.size() - 1].distance_to(p) >= MIN_DIST_PUNTO:
			_trazo.append(p)
			if _tinta != null:
				_tinta.punto(_pluma_vel, _reloj)
		accept_event()

func _draw() -> void:
	if not abierto:
		return
	_sobre = _bajo_el_raton()                    # antes de vaciar los botones: las notas se pintan (y se apuntan) después que el esquema que las lee
	_botones.clear()
	_rect_nombre = Rect2()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.55))
	var b: Rect2 = libro_rect()
	var tex: Texture2D = lamina()
	if tex != null:
		# Sombra suave bajo el libro (la lámina no la trae): capas que se abren hacia abajo y se desvanecen.
		var k: float = b.size.x / LAMINA_TAM.x
		var cuerpo: Rect2 = Rect2(b.position + Vector2(30.0, 20.0) * k, b.size - Vector2(60.0, 30.0) * k)
		for i in range(SOMBRA_CAPAS):
			var abre: float = float(i + 1) * 5.0
			draw_rect(Rect2(cuerpo.position + Vector2(-abre, abre * 0.6 + 6.0), cuerpo.size + Vector2(abre * 2.0, abre * 0.8)), Color(0.0, 0.0, 0.0, 0.07))
		if _con_cintas():
			MenuPestanas.dibujar_cintas(self, b.get_center().x, b.position.y + 6.0 * _k_cintas(), "glifos", _k_cintas())     # 2/12 (tanda 3): las mismas cintas que las páginas del libro
		draw_texture_rect(tex, b, false)
	else:
		# Sin lámina: la tapa de cuero dibujada por código (la 1.ª vuelta).
		draw_rect(b.grow(10.0), CUERO)
		draw_rect(b.grow(10.0), CUERO_CLARO, false, 3.0)
		for esquina in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
			draw_circle(esquina, 9.0, BRONCE)
			draw_circle(esquina, 5.0, _c_acento)
		for pag in [pagina_izq(), pagina_der()]:
			draw_rect((pag as Rect2).grow(6.0), PERGAMINO_SOMBRA)
			draw_rect(pag, PERGAMINO)
	_dibujar_pestanas_pagina()
	_dibujar_trazado()
	if ver_anidacion:
		_dibujar_anidacion()
	else:
		_dibujar_conjuro()
	_dibujar_pestana_catalogo()
	_dibujar_botones()
	_dibujar_notas()                         # 5.ª vuelta: las notas del personaje, a la izquierda del libro
	if catalogo_abierto:
		_dibujar_cuaderno()                  # el cuaderno de runas, a doble página encima
	_dibujar_pie_teclas()
