@abstract
# Lanzador3D, capa 5 de 10: interfaz: HUD, avisos, libro abierto o bloqueado, aviso_* y notas_*.
extends "res://magia/lanzador/lanzador_progresion.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _entrar_modo_lanzar(rapido: bool = false, pagina: int = -1) -> void
@abstract func _preparar_pagina(indice: int, rapida: bool = false) -> bool

## No se puede elegir una página que aún no tienes.
func select_page(indice: int) -> void:
	if indice >= Repertoire.pages_available(PAGES):
		return
	super.select_page(indice)

## El libro y las pestañas de página, en una capa propia. Lo llama Jugador3D.montar() tras poner `mundo`.
func construir_interfaz() -> void:
	capa_ui = CanvasLayer.new()
	capa_ui.layer = 10
	capa_ui.name = "InterfazLanzador"
	add_child(capa_ui)

	var paginas := Control.new()
	paginas.set_script(load("res://presentacion/ui/page_hud.gd"))
	_page_hud = paginas
	capa_ui.add_child(paginas)
	paginas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# La paleta de pruebas (F1 la esconde): glifos y elementos con un clic, sin dibujar. En 3D no estaba montada; la usan
	# las pruebas de la Fase 8 mientras Pablo no tenga todos los gestos grabados (8.3).
	if PALETA_RUNAS:
		var paleta := PanelContainer.new()
		paleta.set_script(load("res://presentacion/ui/rune_palette.gd"))
		paleta.visible = false      # arranca OCULTA (no tapa los niveles con el kit real); F1 la muestra
		capa_ui.add_child(paleta)

	# 24/10: el MENÚ CON PESTAÑAS (I = Inventario, J = Misiones) sustituye a la mochila-bolsa (`BolsaUI`, ya no se monta) y al diario suelto (`DiarioMisiones`,
	# del que el menú reutiliza la lista y la ficha). Pausa el árbol; el lanzador es ALWAYS. La línea de la misión seguida sigue en el HUD.
	menu = MenuPestanas.new()
	capa_ui.add_child(menu)
	# 1/11 (gamefeel Pa): el menú de pausa (Escape con nada abierto). Detrás del menú con pestañas para que, con la mochila abierta, Escape la cierre a ella.
	pausa = MenuPausa.new()
	capa_ui.add_child(pausa)
	capa_ui.add_child(MisionHud.new())
	capa_ui.add_child(MarcadorMision.new())      # tercera tanda C1: la flecha dorada al borde hacia el objetivo de la misión seguida
	capa_ui.add_child(IconoGuardado.new())      # tercera tanda A2: el círculo que gira al autoguardar

	libro = Control.new()
	libro.process_mode = Node.PROCESS_MODE_ALWAYS
	libro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	libro.set_script(load("res://presentacion/ui/spellbook.gd"))
	capa_ui.add_child(libro)
	libro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 30/11: en los kits con `libro_ui` (los de demo) el libro que se abre con la tecla del libro es el NUEVO (`LibroRojo`), en su propia capa por encima de todo. El de siempre
	# queda montado (`libro`: mucho código y pruebas lo usan) pero `spellbook.gd` se aparta mientras exista este (`tiene_libro_nuevo`). El lab del libro rojo lo monta él mismo (L).
	if libro_ui_del_kit != "":
		var capa_libro := CanvasLayer.new()
		capa_libro.name = "CapaLibroNuevo"
		capa_libro.layer = 20
		capa_libro.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(capa_libro)
		libro_rojo = LibroRojo.new()
		libro_rojo.name = "LibroRojo"
		libro_rojo.estilo = libro_ui_del_kit
		libro_rojo.modo_demo = Repertoire.kit_de_demo
		libro_rojo.accion_abrir = "libro"
		capa_libro.add_child(libro_rojo)

	_aviso = Label.new()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 24)
	_aviso.add_theme_color_override("font_outline_color", AVISO_BORDE)
	_aviso.add_theme_constant_override("outline_size", 6)
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.modulate.a = 0.0
	capa_ui.add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_aviso.offset_top = 90.0
	_aviso.offset_bottom = 130.0

	_guia = Label.new()
	_guia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guia.add_theme_font_size_override("font_size", 18)
	_guia.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_guia.add_theme_constant_override("outline_size", 5)
	_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guia.visible = false
	capa_ui.add_child(_guia)
	_guia.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_guia.offset_top = -152.0                  # 22/12: por encima de los nombres de las páginas, que ocupan hasta dos líneas
	_guia.offset_bottom = -122.0
	_guia.offset_left = -420.0
	_guia.offset_right = 420.0

## Aviso en pantalla (se apaga solo). Lo usan también Jugador3D y Combate3D.
## `borde`: color del contorno del texto (el de la calidad al coger un material: AvisoObjeto). `duracion`: segundos que se queda antes de apagarse.
func avisar(texto: String, color: Color = Color(1, 0.9, 0.6), borde: Color = AVISO_BORDE, duracion: float = AVISO_DURA) -> void:
	if _aviso == null:
		return
	_aviso.text = texto
	AvisoObjeto.estilo_comun(_aviso)          # respaldo oscuro suave; el de calidad lo pone AvisoObjeto.mostrar_texto después de este aviso
	_aviso.add_theme_color_override("font_color", color)
	_aviso.add_theme_color_override("font_outline_color", borde)
	_aviso.modulate.a = 1.0
	if _tw_aviso != null and _tw_aviso.is_valid():
		_tw_aviso.kill()                      # un aviso nuevo no hereda el apagado del anterior
	_tw_aviso = _aviso.create_tween()
	_tw_aviso.tween_interval(duracion)
	_tw_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.5)

## 7/12 (gamefeel tanda 2, 3.1): UN solo camino para todo «no puedes»: UN sonido de fallo (`sello_no`, el validado), el temblor de la página y el motivo escrito
## en el aviso de la demo (`avisar`) y en `_feedback` (el libro antiguo y las pruebas). `sonar` false = rechazo que solo informa (sin sonido de fallo).
func _negar(indice: int, texto: String, color: Color = COLOR_AVISO_NO, borde: Color = AVISO_BORDE, sonar: bool = true) -> void:
	if sonar:
		Sfx.play(self, "sello_no")
		Sensacion3D.no_puedes(self, indice)
	_feedback(texto)
	avisar(texto, color, borde)


## =====================================================================================================
##  Las reglas del libro (4.1)
## =====================================================================================================

## Un glifo por sector. Va aquí y no en el libro porque por esta función entran los dos caminos ($P y atajo de raya).
func add_sigil(sector: Vector2, sigil_name: String, calidad: float = 1.0) -> void:
	if Repertoire.sigil_active(Sigils.repertorio_de(sigil_name)):
		for c in current_components:
			if (c["direction"] as Vector2).is_equal_approx(sector) and not (c["sigils"] as Array).is_empty():
				Sfx.play(self, "sello_no")
				_feedback("Hueco ocupado: ya hay '%s'" % String((c["sigils"] as Array)[0]))
				avisar(feedback_text, COLOR_AVISO_NO)      # 7/12 (gamefeel tanda 2): el motivo también en el aviso de la demo
				PlayLog.event("fallo", {"tipo": "hueco_ocupado", "nuevo": sigil_name,
					"ocupado": String((c["sigils"] as Array)[0])})
				PlayLog3D.gesto("rechazado", sigil_name)
				return
	super.add_sigil(sector, sigil_name, calidad)

## La paleta de pruebas (F1) pone todos los glifos en el sector de la derecha, y la regla «un glifo por sector» rechazaría
## el segundo. Aquí cada glifo de la paleta va al PRIMER sector libre de los 8 del libro (el mismo reparto que haría
## alguien dibujando), para poder probar recetas de varios glifos (Línea + Altura…) sin grabar los gestos.
func place_sigil(sigil_name: String) -> void:
	var paso: float = TAU / 8.0
	# Láminas con huecos que se desbloquean (libro «bosque»): solo se pone en un hueco ABIERTO, igual que un trazo dibujado.
	var candidatos: Array = []
	if libro != null and libro.has_method("restringe_huecos") and bool(libro.call("restringe_huecos")):
		candidatos = libro.call("sectores_abiertos")
		if candidatos.is_empty():
			_feedback("No hay ningún hueco de glifo abierto")
			return
	else:
		for i in range(8):
			candidatos.append(Vector2(cos(paso * float(i)), sin(paso * float(i))) if i > 0 else Vector2.RIGHT)
	for sector in candidatos:
		var libre: bool = true
		for c in current_components:
			if (c["direction"] as Vector2).is_equal_approx(sector) and not (c["sigils"] as Array).is_empty():
				libre = false
				break
		if libre:
			add_sigil(sector, sigil_name, 1.0)
			return
	_feedback("Los 8 huecos de la página están ocupados")

## Cuenta cada gesto como reconocido, rechazado o confundido para la tabla de PlayLog3D (4.5).
func add_gesture(strokes: Array, sector: Vector2) -> void:
	var antes_sellos: int = sigils_used()
	var antes_elemento: Runes.Type = current_element
	var antes_aviso: int = avisos_dados          # 7/12/2026: el contador de avisos, no `feedback_until` (dos avisos en el mismo ms dejaban la misma marca)
	super.add_gesture(strokes, sector)
	var cambio: bool = sigils_used() != antes_sellos or current_element != antes_elemento
	if cambio:
		PlayLog3D.gesto("reconocido", "elemento" if sector == Vector2.ZERO else "glifo")
		Estadisticas.contar_trazo(true)          # M1 (22/11)
	elif avisos_dados != antes_aviso:
		if feedback_text.contains("se parece a"):
			PlayLog3D.gesto("confundido", feedback_text)
			Estadisticas.contar_trazo(false)
		elif not feedback_text.begins_with("Hueco ocupado"):
			PlayLog3D.gesto("rechazado", feedback_text)
			Estadisticas.contar_trazo(false)


## =====================================================================================================
##  Lanzar una página: modo lanzar (4.1b)
## =====================================================================================================

## Al cerrar el libro se lanza la página en la que estabas. El libro fijó el sitio al abrir; aquí no hace falta:
## el hechizo se apunta DESPUÉS, en el modo lanzar.
func cast_current() -> void:
	_fin_libro_lento()
	if sin_hechizos():
		return              # 01/01/2027: en la ciudad el libro del tutorial se cierra con la T sin pasar a apuntar
	cast_page(page)

## La regla, pura (para probarla sin escena): ¿impide el combate abrir el libro, dados los enemigos que hay en combate?
static func combate_impide_libro(enemigos_en_combate: int) -> bool:
	return not LIBRO_EN_COMBATE and enemigos_en_combate > 0

## ¿Está la jugadora en combate ahora mismo, de modo que el libro no deba abrirse? Solo mira; no avisa.
func hay_combate_que_impide_libro() -> bool:
	if LIBRO_EN_COMBATE or jugador == null or not is_instance_valid(jugador):
		return false
	return combate_impide_libro(Sensacion3D.enemigos_en_combate(jugador).size())

## 31/12/2026 (Pablo): en una ciudad no se lanzan hechizos. El nivel declara `var sin_hechizos := true`; la jugadora no lanza ni abre el libro de
## hechizos, y la interfaz no lo anuncia (`page_hud.gd`, `hud_eow.gd`). Lo que se lance por código (enemigos, piezas, pruebas) no se toca.
func sin_hechizos() -> bool:
	return mundo != null and is_instance_valid(mundo) and mundo.get("sin_hechizos") == true

## La pregunta que hace el libro antes de abrirse: si el combate lo impide, avisa (rechazo + texto en pantalla) y devuelve true.
## En un nivel `sin_hechizos` tampoco se abre, y sin aviso ninguno. Excepción (01/01/2027, tutorial de Terra Fina): con la meta `libro_permitido`
## en el nivel el libro se abre para mirarlo y escribir; lanzar sigue sin poderse.
func libro_bloqueado_por_combate() -> bool:
	if sin_hechizos():
		return not bool(mundo.get_meta("libro_permitido", false))
	if not hay_combate_que_impide_libro():
		return false
	_rechazar_libro_en_combate()
	return true

func _rechazar_libro_en_combate() -> void:
	Estadisticas.contar_intento_libro_en_combate()      # M1 (22/11): muchos intentos = la jugadora quiere adaptarse a mitad de pelea (DIBUJAR §2)
	Sfx.play(self, "sello_no")
	avisar(AVISO_LIBRO_EN_COMBATE)

## Lo llama el libro justo ANTES de abrirse (y de pausar el árbol). 5.2: el libro ya no pausa; el tiempo va al
## TIEMPO_LIBRO y `_process` deshace la pausa que pone spellbook.gd mientras el libro esté abierto.
func remember_aim() -> void:
	if not _libro_lento:
		_libro_lento = true
		_ts_libro = Engine.time_scale
		Engine.time_scale = TIEMPO_LIBRO

func _fin_libro_lento() -> void:
	if _libro_lento:
		_libro_lento = false
		Engine.time_scale = 1.0 if _ts_libro <= 0.0 else _ts_libro

func libro_abierto() -> bool:
	return libro != null and bool(libro.get("is_open"))

## 30/11: ¿el nivel usa el libro NUEVO? (entonces `spellbook.gd` no abre ni cierra nada con la tecla del libro) y ¿está abierto? El nuevo pausa el árbol entero, así que no
## entra en `libro_abierto()` (que hace que `_process` despause): las demás pantallas ya se apartan por `get_tree().paused`.
func tiene_libro_nuevo() -> bool:
	return libro_rojo != null and is_instance_valid(libro_rojo)

func libro_nuevo_abierto() -> bool:
	return tiene_libro_nuevo() and libro_rojo.abierto

## C4 (28/10): la escala de tiempo que pide el lanzamiento AHORA (apuntando: la del modo; con el libro abierto: TIEMPO_LIBRO; si no, 1). La usa `TiempoBruja` al acabar,
## para devolver el tiempo que tocaba y no un 1 que sacaría al apuntado de su cámara lenta.
func escala_de_tiempo() -> float:
	if modo_lanzar:
		return TIEMPO_PAGINA if _rapido else RALENTIZADO
	if _libro_lento:
		return TIEMPO_LIBRO
	return 1.0

## H7 (29/10, PLAN_SISTEMA_HECHIZOS §3): la receta de una ficha de página (`{element, element_q, components}`) montada como la monta el lanzamiento: los glifos de todos los sectores fundidos, la calidad
## (la peor de las del elemento y las de los glifos) y el `Hechizo` resultante, con el pigmento de daño si se da `tinta_`. SIN elemento (`rune` null) el hechizo se construye igual (coste, forma y recarga
## no dependen de la runa). Devuelve {receta, rune, calidad, glifos (los nombres, fundidos), hechizo (null si la runa no se puede lanzar)}. Lo usan `_preparar_pagina` y el libro (`Grimorio._actualizar_resumen`).
static func receta_de_ficha(ficha: Dictionary, rune: RuneData, tinta_: Tinta = null) -> Dictionary:
	# Libro avanzado (6/11/2026): con dos sellos la pareja se resuelve AQUÍ, antes de construir, y `Hechizo.construir` recibe un solo RuneData (el derivado).
	# `rune` llega como el sello 1 (o ya como el derivado: resolver dos veces da lo mismo). Si se anulan, `rune` queda null y la receta sale «sin elemento»:
	# quien lanza se niega antes (`_preparar_pagina`), así que esa receta solo la ve el libro para su resumen. Una pareja fuera de la tabla deja el sello 1.
	if Grimorio.es_avanzado():
		var par: Dictionary = CombosSellos.de_ficha(ficha)
		if String(par["estado"]) == CombosSellos.REACCION:
			rune = par["rune"]
		elif String(par["estado"]) == CombosSellos.SE_ANULAN:
			rune = null
	var glifos: Array = []
	var calidades: Array = []
	for c in (ficha["components"] as Array):
		glifos.append_array(c["sigils"])
		calidades.append_array(c.get("quality", []))
	var calidad: float = float(ficha.get("element_q", 1.0))
	for q in calidades:
		calidad = minf(calidad, float(q))
	var receta := Receta3D.new(Vector2.RIGHT)
	for s in glifos:
		receta.apply(s)
	# (Flecha y barrera solo orientan el eje: que la barrera nazca donde apuntas lo decide `Hechizo.en_punto`.)
	receta.calidad = calidad
	var hechizo: Hechizo = receta.hechizo(rune)
	if hechizo != null:
		hechizo.haz_de_jugadora = true              # 27/12: la página es de la jugadora (ver `Hechizo.HAZ_CORTO`)
	if hechizo != null and hechizo.en_punto and bool(ficha.get("origen_explicito", false)) and not glifos.has("posicion"):
		hechizo.con({"en_punto": false})
	if hechizo != null and tinta_ != null and rune != null:
		hechizo.dano *= tinta_.mult_dano(Objetos.elemento_de(rune))
	# 7/12/2026 (Pablo, D02): fuego o agua sin ningún glifo = TOQUE BÁSICO (casilla de delante, tinta `Dano.TINTA_TOQUE`). Se marca AQUÍ, donde se monta la página, para que el cobro, el libro y la
	# previsión lean el mismo hechizo. Las recetas montadas a mano (laboratorios, `prueba_filtro_demo`) no pasan por aquí y siguen siendo el volumen pequeño en la mano.
	# 27/12/2026 (MS-1020): y con glifos solo de apoyo (`Hechizo.es_toque_con_apoyo`, con su interruptor) sigue siendo toque.
	if hechizo != null and rune != null and (Hechizo.es_toque_de(Objetos.elemento_de(rune), glifos.size()) or Hechizo.es_toque_con_apoyo(Objetos.elemento_de(rune), hechizo.glifos)):
		hechizo.como_toque()
		receta.pagina = hechizo                      # MS-1065: la receta dice la misma tinta que se cobra
	return {"receta": receta, "rune": rune, "calidad": calidad, "glifos": glifos, "hechizo": hechizo}      # `rune`: la runa con que se construyó (el derivado, si lo hay)

## H7: los textos de rechazo/aviso de una página, UNA vez cada uno, para que el libro (antes de lanzar) y `_preparar_pagina` (al lanzar) no puedan decir cosas distintas. Cada uno es "" si no procede.
static func aviso_altura(hechizo: Hechizo, rune: RuneData) -> String:
	return GeometriaV2.aviso_materia(hechizo.geo(), rune)

static func aviso_sin_uso(ignorados: PackedStringArray) -> String:
	return "" if ignorados.is_empty() else "Aún sin uso: %s" % ", ".join(ignorados)

## Lo que cuesta de verdad el hechizo: `coste_tinta` con la rebaja del pigmento (E1) si hay tinta.
static func tinta_prevista(hechizo: Hechizo, rune: RuneData, tinta_: Tinta = null) -> float:
	if tinta_ == null:
		return hechizo.coste_tinta
	return tinta_.coste_efectivo(hechizo.coste_tinta, Objetos.elemento_de(rune))

static func aviso_tinta(hechizo: Hechizo, rune: RuneData, tinta_: Tinta = null) -> String:
	if tinta_ == null:
		return ""
	var coste: float = tinta_prevista(hechizo, rune, tinta_)
	if tinta_.puede_pagar(hechizo.forma, coste):
		return ""
	return "Tinta insuficiente (%d / %d)" % [int(ceil(tinta_.actual)), int(ceil(coste))]

## Los avisos de una página, en el orden en que los daría `_preparar_pagina`: altura rechazada, glifos sin uso, tinta insuficiente. La recarga no entra (depende del reloj) ni la falta de elemento o de glifos
## (eso lo dice quien mira la ficha). `tinta_` null = sin tinta (pruebas y laboratorios): no hay aviso de tinta.
static func avisos_de(hechizo: Hechizo, rune: RuneData, ignorados: PackedStringArray, tinta_: Tinta = null) -> Array[String]:
	var salida: Array[String] = []
	if hechizo == null:
		return salida
	for aviso in [aviso_altura(hechizo, rune), aviso_sin_uso(ignorados), aviso_tinta(hechizo, rune, tinta_)]:
		if String(aviso) != "":
			salida.append(String(aviso))
	return salida

## Lo que el libro cuenta como información (no es un aviso, no impide nada): de dónde nace el hechizo.
static func notas_de(hechizo: Hechizo) -> Array[String]:
	var salida: Array[String] = []
	if hechizo != null and hechizo.toque:
		if hechizo.busca > 0.0:
			salida.append("Toque: la bola espera delante y va al que se acerque a 2 casillas")      # 31/12/2026 (Pablo)
		else:
			salida.append("Toque: actúa en la casilla de delante")      # 7/12/2026 (Pablo, D02)
	if hechizo != null and hechizo.en_punto:
		salida.append("Nace donde apuntas")
	if hechizo != null and hechizo.suelo:
		if GlifoSuelo.es_avance(hechizo):     # 31/12: el suelo que avanza
			salida.append_array(_notas_de_avance(hechizo))
		elif GlifoSuelo.es_reguero(hechizo):     # 26/12/2026: el reguero no planta la casilla de la jugadora; con Posición empieza en la apuntada
			salida.append("Empieza en la casilla apuntada" if hechizo.glifos.has("posicion") else "Empieza en la casilla de delante")
			# 27/12/2026 (MS-1018): la fila de Suelo + Muro va de través y lo dice
			salida.append(("Fila de través: %d casillas" if GlifoSuelo.es_de_traves(hechizo) else "Reguero: %d casillas hacia donde apuntas") % GlifoSuelo.largo_reguero(hechizo))
		else:
			salida.append(("Se planta donde apuntas o bajo tus pies" if POSICION_BAJO_PIES else "Se planta en el suelo donde apuntas") if hechizo.glifos.has("posicion") else "Se planta a tus pies")
		if GlifoSuelo.es_escalera(hechizo):      # 27/12/2026 (MS-1038)
			var peldanos: int = GlifoSuelo.peldanos_de(hechizo)
			var rellano: int = GlifoSuelo.largo_tramo(hechizo) - peldanos
			salida.append("Escalera: %d %s hacia donde apuntas%s" % [peldanos, "peldaño" if peldanos == 1 else "peldaños", " + %d de rellano" % rellano if rellano > 0 else ""])
		elif GlifoSuelo.es_tramo(hechizo) and GlifoSuelo.es_de_traves(hechizo):      # 31/12
			salida.append("Tiende suelo de través: %d casillas" % GlifoSuelo.largo_tramo(hechizo))
		elif GlifoSuelo.es_tramo(hechizo):
			salida.append("Tiende suelo: %d casillas hacia donde apuntas" % GlifoSuelo.largo_tramo(hechizo))
	if hechizo != null:
		var largo: int = hechizo.longitud_plataforma_tierra()
		if largo > 1:
			salida.append("Puente: hasta %d casillas de suelo firme" % largo)
		if hechizo.es_piedra_tierra():
			salida.append("Piedra escudo: levita a tu lado, te sigue y para flechas y bolas; al acabar cae y golpea")      # 7/12/2026 (Pablo): antes «escalón»
	return salida

## 31/12/2026: lo que dice el libro de Suelo + Flecha.
static func _notas_de_avance(h: Hechizo) -> Array[String]:
	var salida: Array[String] = []
	var tierra: bool = h.elemento == "tierra"
	var lejos: int = SueloAvanza.alcance(h)
	var f: Dictionary = SueloAvanza.figura(h)
	if tierra:
		salida.append("La losa sale %s y avanza %d casillas; si vas encima, te lleva" % ["donde apuntas" if h.glifos.has("posicion") else "bajo tus pies", lejos])
	else:
		salida.append("El suelo avanza %d casillas y se queda esperando" % lejos)
	if int(f["ancho"]) > 1:
		salida.append(("Balsa de %d de ancho" if tierra else "Avanza como una ola de %d de ancho") % int(f["ancho"]))
	elif int(f["largo"]) > 1:
		salida.append("En columna de %d" % int(f["largo"]))
	if h.rebotes > 0:
		salida.append("Contra una pared, da media vuelta")
	if h.busca > 0.0 and not tierra:
		salida.append("Gira hacia el enemigo cercano")
	return salida


## 8.8: ¿se puede lanzar una receta con estos glifos? Devuelve "" si sí, o el aviso. Pensado para que el libro avise ANTES de
## cerrarlo (spellbook.gd es de Pablo: la llamada la pone él; mientras, `cast_page` ya se niega con este mismo aviso).
static func aviso_receta(glifos: Array, rune: RuneData = null) -> String:
	var receta := Receta3D.new(Vector2.RIGHT)
	for gl in glifos:
		receta.apply(String(gl))
	if rune != null:
		return GeometriaV2.aviso_materia(receta.geo(), rune)       # R2: depende del estado del elemento
	return ""

## El modo de siempre (libro / pruebas / mando): valida la página y entra en el modo de apuntar BLOQUEANDO a la jugadora a `RALENTIZADO`. Es lo que llaman los
## escenarios y `lanzar_pagina_ya`. Las teclas 1/2/3 con el libro cerrado NO pasan por aquí: usan `pulsar_pagina` / `soltar_pagina` (A1, lanzamiento rápido).
func cast_page(indice: int) -> void:
	if _preparar_pagina(indice):
		_entrar_modo_lanzar()
