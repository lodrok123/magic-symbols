extends "res://herramientas/escenario_base.gd"
## DIBUJAR CON GUSTO (21/12/2026; docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md, las tres tandas), sin ventana y con eventos de ratón de verdad sobre el libro verde:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_dibujo_satisfactorio.gd
## T1: flecha de un gancho y fuego redondeado; cierre al soltar (y cuándo NO); salto del sello al primer hueco; toda la página izquierda vale; la calidad no resta.
## T2: la tinta no mueve los puntos; el vuelo no bloquea; el tramo malo se señala; la letra se queda en el hueco y sobrevive a guardar y cargar.
## T3: las casillas del esquema son las del hechizo; lo que aporta un glifo antes de dibujarlo no toca la página; la runa vuela a la mano al cerrar.
## NO comprueba cómo se ve ni si da gusto: eso son las capturas (`captura_dibujo_satisfactorio.gd`) y el playtest.

const ESCENA: String = "res://escenas/PruebaPtNuevos1.tscn"
const Tinta2 = preload("res://presentacion/ui/tinta_viva.gd")
const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")

var _lr: LibroRojo = null


## De una plantilla («DR,U|D») a trazos de ratón centrados en `centro`, con un punto cada 6 px.
func _de_texto(texto: String, centro: Vector2, lado: float = 60.0) -> Array:
	var salida: Array = []
	for sec in TrazosRectos.texto_a_gesto(texto):
		var v: Array = [Vector2.ZERO]
		for d in sec:
			v.append((v[v.size() - 1] as Vector2) + TrazosRectos.vector_de(int(d)) * lado)
		salida.append(_denso(v, centro))
	return salida


func _denso(v: Array, centro: Vector2) -> PackedVector2Array:
	var caja := Rect2(v[0], Vector2.ZERO)
	for p in v:
		caja = caja.expand(p)
	var pts := PackedVector2Array([centro + (v[0] as Vector2) - caja.get_center()])
	for i in range(1, v.size()):
		var n: int = maxi(int((v[i] as Vector2).distance_to(v[i - 1]) / 6.0), 1)
		for k in range(1, n + 1):
			pts.append(centro + (v[i - 1] as Vector2).lerp(v[i], float(k) / float(n)) - caja.get_center())
	return pts


func _boton(p: Vector2, pulsado: bool, cual: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = cual
	ev.pressed = pulsado
	ev.position = p
	_lr._gui_input(ev)


## Un trazo entero con el ratón: pulsar, mover por los puntos (varios por fotograma) y soltar.
func _dibujar(pts: PackedVector2Array) -> void:
	_boton(pts[0], true)
	for i in range(1, pts.size()):
		var ev := InputEventMouseMotion.new()
		ev.position = pts[i]
		_lr._gui_input(ev)
		if i % 6 == 0:
			await process_frame
	_boton(pts[pts.size() - 1], false)


## El libro pausa el árbol y el reloj de la base se para con él: se espera por fotogramas (30 fps fijos).
func _esperar(segundos: float) -> void:
	await avanzar(int(ceil(segundos * 30.0)))


func _glifo_en(i: int) -> String:
	for g in _lr.glifos_en_huecos():
		if int(g["i"]) == i:
			return String(g["nombre"])
	return ""


func _elemento() -> String:
	return lanzador._gesture_name_of(lanzador.pages[lanzador.page]["element"])


func _pagina_limpia() -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(ESCENA, false)
	_lr = lanzador.libro_rojo if lanzador != null else null
	_ok("0 el nivel monta el libro verde", _lr != null)
	if _lr == null:
		return
	_lr.abrir()
	_ok("0 y se abre", _lr.abierto)
	await _tanda_1()
	if _lr.has_method("tiene_letra"):
		await _tanda_2()
	if _lr.has_method("vista_previa"):
		await _tanda_3()


func _tanda_1() -> void:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	# Las formas nuevas, y que las viejas siguen.
	for par in [["flecha", "UL,D,UL"], ["flecha", "DR,U"], ["flecha", "U,DR"], ["flecha", "UL,D"], ["flecha", "D,UL"]]:
		var r: Dictionary = TrazosRectos.reconocer(_de_texto(String(par[1]), c), TrazosRectos.SELLOS)
		_ok("T1.1 «%s» se lee como %s" % [par[1], par[0]], bool(r["accepted"]) and String(r["name"]) == String(par[0]), str(r["name"]))
	var c_redonda: Array = []
	for i in range(25):
		var a: float = deg_to_rad(lerpf(-105.0, -255.0, float(i) / 24.0))
		c_redonda.append(Vector2(cos(a), sin(a)) * 60.0)
	var r_c: Dictionary = TrazosRectos.reconocer(_lr.preparar_trazos([_denso(c_redonda, c)]), TrazosRectos.ELEMENTOS)
	_ok("T1.2 el fuego dibujado como una «C» es fuego", bool(r_c["accepted"]) and String(r_c["name"]) == "fuego", "%s (%s)" % [r_c["name"], r_c["secuencia"]])

	# Cierre al soltar + salto al hueco.
	_pagina_limpia()
	await _dibujar(_de_texto("DL,DR", c)[0])
	_ok("T1.3 el sello se escribe AL SOLTAR, sin esperar", _elemento() == "fuego" and _lr._cuenta <= 0.0, "%s, cuenta %.2f" % [_elemento(), _lr._cuenta])
	_ok("T1.3 y queda apuntado como «soltar»", String(_lr.ultimo_intento.get("cierre", "")) == "soltar", str(_lr.ultimo_intento.get("cierre")))
	_ok("T1.4 tras el sello, el destino es el primer hueco", _lr.destino == "hueco:0", _lr.destino)
	_ok("T1.4 la animación del sello sigue siendo la del núcleo", _lr.escribiendo())
	await _dibujar(_de_texto("U,DR", c)[0])
	_ok("T1.3 la flecha de un gancho también, y sin tocar la pantalla entre medias", _glifo_en(0) == "flecha", str(_lr.glifos_en_huecos()))

	# Cuándo NO se cierra: si lo dibujado puede ser el principio de otra runa conocida.
	var sabia_buscar: bool = Repertoire.sigil_active("buscar")
	var sabia_muro: bool = Repertoire.sigil_active("muro")
	Repertoire.unlock_sigil("muro")
	Repertoire.unlock_sigil("buscar")
	_pagina_limpia()
	_lr.elegir_destino("hueco:0")
	await _dibujar(_de_texto("D", c, 120.0)[0])
	_ok("T1.3 con ᚨ aprendida, un palo solo ESPERA (puede ser el principio de ᚨ)", _glifo_en(0) == "" and _lr._cuenta > 0.0, "%s, cuenta %.2f" % [_glifo_en(0), _lr._cuenta])
	await _esperar(LibroRojo.PAUSA_GESTO_DUDA + 0.3)          # 22/12/2026: con ᚨ conocida el palo espera la pausa larga (antes PAUSA_GESTO), para dar tiempo a pensar el segundo trazo
	_ok("T1.3 y pasada la pausa es el muro", _glifo_en(0) == "linea_z", str(_lr.glifos_en_huecos()))
	Repertoire.lock_sigil("buscar")
	if not Repertoire.sigil_active("suelo"):
		_pagina_limpia()
		_lr.elegir_destino("hueco:0")
		await _dibujar(_de_texto("D", c, 120.0)[0])
		_ok("T1.3 sin ninguna runa que empiece por un palo, el muro sale al soltar", _glifo_en(0) == "linea_z", str(_lr.glifos_en_huecos()))
	if sabia_buscar:
		Repertoire.unlock_sigil("buscar")
	if not sabia_muro:
		Repertoire.lock_sigil("muro")

	# Toda la página vale, y el clic derecho borra en toda ella.
	_pagina_limpia()
	var pag: Rect2 = _lr.pagina_izq()
	var esquina: Vector2 = pag.position + Vector2(pag.size.x * 0.16, pag.size.y * 0.17)
	_ok("T1.5 (el punto está fuera del círculo guía)", esquina.distance_to(c) > float(_lr.zona_trazado()["radio"]))
	_boton(esquina, true)
	_ok("T1.5 se puede empezar a dibujar fuera del círculo", _lr._dibujando)
	_boton(esquina, false)
	_lr._trazos = [_de_texto("R", c)[0]]
	_boton(esquina, true, MOUSE_BUTTON_RIGHT)
	_ok("T1.5 el clic derecho borra en toda la página", _lr._trazos.is_empty())
	_boton(_lr.pagina_der().get_center() + Vector2(0.0, _lr.pagina_der().size.y * 0.47), true)
	_ok("T1.5 en la página derecha no se dibuja", not _lr._dibujando)

	# La calidad ya no resta.
	var runa: RuneData = load("res://nucleo/earth_rune.tres") as RuneData
	var limpio: Hechizo = Hechizo.construir(runa, {"linea_z": 1, "permanencia": 1}, 1.0)
	var torcido: Hechizo = Hechizo.construir(runa, {"linea_z": 1, "permanencia": 1}, 0.25)
	_ok("T1.6 un trazo torcido dura lo mismo que uno limpio", is_equal_approx(limpio.persiste + limpio.permanencia, torcido.persiste + torcido.permanencia), "%.1f s y %.1f s" % [limpio.persiste + limpio.permanencia, torcido.persiste + torcido.permanencia])


func _tanda_2() -> void:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	# La tinta: ni un punto de más ni de menos, y anchos en paralelo.
	_pagina_limpia()
	_lr.elegir_destino("hueco:0")
	LibroRojo.CIERRE_AL_SOLTAR = false
	var pts: PackedVector2Array = _de_texto("U,DR", c, 80.0)[0]
	await _dibujar(pts)
	_ok("T2.7 la tinta no mueve los puntos del trazo", _lr._trazos.size() == 1 and _lr._trazos[0] == pts, "%d puntos de %d" % [(_lr._trazos[0] as PackedVector2Array).size() if not _lr._trazos.is_empty() else 0, pts.size()])
	_ok("T2.7 un ancho por punto", _lr._tintas.size() == 1 and (_lr._tintas[0].anchos as PackedFloat32Array).size() == pts.size())
	LibroRojo.CIERRE_AL_SOLTAR = true
	_lr.cerrar_gesto()

	# El vuelo no bloquea: se dibuja el siguiente mientras el anterior aún vuela.
	_pagina_limpia()
	await _dibujar(_de_texto("DL,DR", c)[0])
	_ok("T2.8 el sello vuela a su sitio", _lr.escribiendo() and not _lr._vuelos.is_empty())
	await _dibujar(_de_texto("U,DR", c)[0])
	_ok("T2.8 y la flecha ya está escrita con el sello aún volando o recién llegado", _glifo_en(0) == "flecha")
	await _esperar(1.2)
	_ok("T2.8 los vuelos se acaban solos", _lr._vuelos.is_empty() and not _lr.escribiendo())

	# La letra.
	_ok("T2.11 el sello y el glifo guardan la letra de la jugadora", _lr.tiene_letra("nucleo") and _lr.tiene_letra("hueco:0"))
	var guardada: Dictionary = JSON.parse_string(JSON.stringify(Repertoire.a_dic()))
	Repertoire.paginas = []
	Repertoire.desde_dic(guardada)
	lanzador.pages[0].erase("letras")
	lanzador.cargar_paginas()
	_ok("T2.11 y sobrevive a guardar y cargar la partida", _elemento() == "fuego" and _glifo_en(0) == "flecha" and _lr.tiene_letra("nucleo") and _lr.tiene_letra("hueco:0"), str(Repertoire.paginas[0].keys()))
	lanzador.pages[0]["element"] = Grimorio.GESTURE_TO_RUNE["agua"]
	_ok("T2.11 con otro sello en el núcleo NO se pinta la letra vieja", not _lr.tiene_letra("nucleo"))

	# El tramo malo.
	_pagina_limpia()
	_lr.elegir_destino("hueco:0")
	var mala: Array = _de_texto("UL,D,R", c, 70.0)        # una ᛇ con el último gancho torcido
	var entro: bool = _lr.cerrar_gesto(mala)
	var ex: Dictionary = _lr._explicacion
	var malos: int = 0
	for t in ex.get("tramos", []):
		malos += 1 if String(t["estado"]) != "bien" else 0
	_ok("T2.10 una ᛇ con el último gancho torcido se rechaza y se señala UN tramo", not entro and String(ex.get("nombre", "")) == "flecha" and malos == 1, "%s, %d tramos malos" % [str(ex.get("nombre")), malos])
	_ok("T2.10 el aviso dice a qué se acerca y qué pasa", _lr.aviso.begins_with("Casi"), _lr.aviso)
	_ok("T2.10 el trazo se queda", _lr._trazos.size() == 1)
	_lr.elegir_destino("hueco:0")
	_ok("T2.10 al borrar se va la explicación", _lr._explicacion.is_empty())
	# Volver a dibujar el mismo sello no es un error.
	_pagina_limpia()
	_lr.cerrar_gesto(_de_texto("DL,DR", c))
	_lr.elegir_destino("nucleo")
	_ok("T2.11 repetir el sello que ya hay se acepta y se queda la letra nueva", _lr.cerrar_gesto(_de_texto("DL,DR", c, 90.0)) and _elemento() == "fuego" and _lr.aviso == "", _lr.aviso)


func _tanda_3() -> void:
	var fuego: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var tierra: RuneData = load("res://nucleo/earth_rune.tres") as RuneData
	# El esquema dice lo que mide el hechizo.
	var f1: Dictionary = Casillas.calcular(Hechizo.construir(fuego, {"flecha": 1}))
	var f2: Dictionary = Casillas.calcular(Hechizo.construir(fuego, {"flecha": 2}))
	_ok("T3.12 dos flechas llegan más lejos que una", _max_x(f2) > _max_x(f1), "%d y %d casillas" % [_max_x(f1), _max_x(f2)])
	var h_haz: Hechizo = Hechizo.construir(fuego, {"linea_x": 1})
	_ok("T3.12 el haz pinta su alcance entero", (Casillas.calcular(h_haz)["golpe"] as Dictionary).size() == int(h_haz.alcance_haz), "%d de %d" % [(Casillas.calcular(h_haz)["golpe"] as Dictionary).size(), int(h_haz.alcance_haz)])
	for n in [1, 2, 3]:
		var m: Dictionary = Casillas.calcular(Hechizo.construir(fuego, {"linea_z": n}))
		_ok("T3.12 un muro de %d rayas ocupa %d casillas" % [n, n], (m["golpe"] as Dictionary).size() == n, str((m["golpe"] as Dictionary).keys()))
	var tramo: Hechizo = Hechizo.construir(tierra, {"suelo": 1, "flecha": 1})
	# 31/12/2026: el suelo avanza (de serie); el esquema pinta la losa donde se queda, no un tramo de dos.
	var figura: Dictionary = SueloAvanza.figura(tramo)
	var losa: Dictionary = Casillas.calcular(tramo)
	_ok("T3.12 la losa que avanza se pinta entera y donde acaba su alcance", GlifoSuelo.es_avance(tramo) and (losa["golpe"] as Dictionary).size() == int(figura["ancho"]) * int(figura["largo"]) and _max_x(losa) == SueloAvanza.alcance(tramo),
		"golpe %s · alcance %d" % [str((losa["golpe"] as Dictionary).keys()), SueloAvanza.alcance(tramo)])
	_ok("T3.12 nada escrito, nada pintado", (Casillas.calcular(null)["golpe"] as Dictionary).is_empty())
	# Todas las parejas de glifos con los tres sellos: que ninguna reviente ni salga vacía.
	var vacias: PackedStringArray = []
	var gl: Array = ["flecha", "linea_x", "linea_z", "rebote", "buscar", "raido", "suelo", "repeticion", "pulso", "permanencia", "perforar", "retorno", "retardo", "barrera", "altura"]
	for e in ["fire", "water", "earth"]:
		var ru: RuneData = load("res://nucleo/%s_rune.tres" % e) as RuneData
		for i in range(gl.size()):
			for j in range(i, gl.size()):
				var cu: Dictionary = {gl[i]: 1}
				cu[gl[j]] = int(cu.get(gl[j], 0)) + 1
				if (Casillas.calcular(Hechizo.construir(ru, cu))["golpe"] as Dictionary).is_empty():
					vacias.append("%s %s+%s" % [e, gl[i], gl[j]])
	_ok("T3.12 las %d recetas de dos glifos pintan algo" % (3 * gl.size() * (gl.size() + 1) / 2), vacias.is_empty(), str(vacias))

	# Antes de dibujar: qué cambiaría.
	var c: Vector2 = _lr.zona_trazado()["centro"]
	_pagina_limpia()
	await _dibujar(_de_texto("DL,DR", c)[0])
	await _dibujar(_de_texto("U,DR", c)[0])
	var antes: String = str(lanzador.pages[lanzador.page])
	var guardado: String = str(Repertoire.paginas)
	var vp: Dictionary = _lr.vista_previa("nota:flecha")
	_ok("T3.13 pasar por una nota calcula el hechizo con ese glifo", not vp.is_empty() and (vp["h"] as Hechizo).distancia_max > (vp["base"] as Hechizo).distancia_max, str(vp.get("texto", "")))
	_ok("T3.13 y dice casillas nuevas y tinta", not (vp.get("nuevas", {}) as Dictionary).is_empty() and float(vp.get("tinta", 0.0)) >= float(vp.get("tinta_base", 0.0)))
	_ok("T3.13 sin tocar la página ni lo guardado", str(lanzador.pages[lanzador.page]) == antes and str(Repertoire.paginas) == guardado)
	var vh: Dictionary = _lr.vista_previa("hueco:0")
	_ok("T3.13 pasar por un hueco escrito enseña lo que pone ese glifo", not vh.is_empty() and not (vh["nuevas"] as Dictionary).is_empty(), str(vh.get("texto", "")))
	_ok("T3.13 un hueco vacío no enseña nada", _lr.vista_previa("hueco:1").is_empty())

	# La runa va a la mano: no pausa ni recoge el ratón, y se borra sola.
	_lr.cerrar()
	var runa: Control = _lr.get_parent().get_node_or_null("RunaALaMano") as Control
	_ok("T3.14 al cerrar, la runa sale del libro", runa != null and not paused and runa.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	await _esperar(0.8)
	_ok("T3.14 y se borra sola", _lr.get_parent().get_node_or_null("RunaALaMano") == null)
	_pagina_limpia()
	_lr.abrir()
	_lr.cerrar()
	_ok("T3.14 con la página vacía no sale nada", _lr.get_parent().get_node_or_null("RunaALaMano") == null)


func _max_x(r: Dictionary) -> int:
	var m: int = 0
	for grupo in ["golpe", "paso"]:
		for c in (r[grupo] as Dictionary):
			m = maxi(m, (c as Vector2i).x)
	return m
