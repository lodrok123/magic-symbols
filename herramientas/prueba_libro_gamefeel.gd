extends "res://herramientas/escenario_base.gd"
## GAMEFEEL DEL LIBRO DE HECHIZOS Y PÁGINAS (29/12/2026, Pablo: «quiero que mejores el gamefeel del libro de hechizos»). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_libro_gamefeel.gd
## Va sobre el libro real de la demo (`LibroRojo` verde, montado por el `Lanzador3D` en `PruebaPtNuevos1`, con su kit de demo) y comprueba lo que NO se ve ni se oye sin
## ventana, es decir, la lógica de las seis ideas:
##   R  RELLENO INTELIGENTE: abrir apunta a lo que falta; tras el sello se pasa solo al primer hueco; un glifo dibujado con el núcleo elegido cae en el primer hueco libre;
##      un sello dibujado con un hueco elegido va al núcleo solo si está vacío (y con el interruptor, también lo sustituye); página llena = rechazo con aviso; borrar un
##      glifo deja el destino en ese hueco; con el interruptor apagado, el libro de antes
##   S  SONIDO: la pluma suena mientras se arrastra y calla al soltar; la runa aceptada suena a pluma (`pluma_escribe`) y no a tiza; borrar un glifo suena a `borrar`
##   T  TINTA: el trazo se afina al correr y en la punta, no se inventa puntos fuera de sitio; lo dibujado vuela a su destino y destella al llegar
##   C  COLOR: cada sello tiene su tinta, legible sobre el pergamino; los glifos siguen en negro; el interruptor lo apaga
##   P  PÁGINAS: 16 de tope y 3 sin progresión; la tecla 4; capítulos de 4 (teclas, HUD y pestaña del libro) con más de 4 páginas; la ruta de la demo da la cuarta
##      página en MonteSumicio y una hoja de grimorio no la adelanta; al volver atrás no desaparece si está escrita; una página alta escrita se guarda y, vacía, no se arrastra

const ESCENA_DEMO: String = "res://escenas/PruebaPtNuevos1.tscn"
const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
var _lr: LibroRojo = null


func _trazos(nombre: String, escala: float = 120.0) -> Array:
	var c: Vector2 = _lr.zona_trazado()["centro"]
	var salida: Array = []
	for poli in LibroRojo.polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(c + (q as Vector2) * escala)
		var denso := PackedVector2Array([pts[0]])
		for j in range(1, pts.size()):
			for k in range(1, 9):
				denso.append(pts[j - 1].lerp(pts[j], float(k) / 8.0))
		salida.append(denso)
	return salida


func _pulsar_tecla(k: Key) -> void:
	_tecla(k, true)
	await avanzar(2)
	_tecla(k, false)
	await avanzar(2)


## Con el libro abierto el juego está en PAUSA y el reloj de `avanzar_s` no corre: aquí se cuentan fotogramas (30 por segundo, `--fixed-fps 30`).
func _esperar(segundos: float) -> void:
	await avanzar(int(ceil(segundos * 30.0)))


func _ficha() -> Dictionary:
	return lanzador.pages[lanzador.page]


func _sello() -> String:
	return lanzador._gesture_name_of(_ficha()["element"])


func _glifo_en(i: int) -> String:
	for g in _lr.glifos_en_huecos():
		if int(g["i"]) == i:
			return String(g["nombre"])
	return ""


func _raton(pos: Vector2, boton: MouseButton, pulsado: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.button_index = boton
	ev.pressed = pulsado
	_lr._gui_input(ev)


func _mover(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	_lr._gui_input(ev)


## Dibuja con el ratón los trazos de `gesto` (un fotograma por punto) sin esperar al final.
func _arrastrar(gesto: Array) -> void:
	for t in gesto:
		var pts: PackedVector2Array = t
		_raton(pts[0], MOUSE_BUTTON_LEFT, true)
		for j in range(1, pts.size()):
			_mover(pts[j])
			await avanzar(1)
		_raton(pts[pts.size() - 1], MOUSE_BUTTON_LEFT, false)
		await avanzar(2)


## La tinta de un trazo recorrido a `velocidad` px/s, curvada como la pinta el libro.
func _curvar(pts: PackedVector2Array, velocidad: float, terminado: bool) -> Dictionary:
	var t := TintaViva.new()
	for i in range(pts.size()):
		t.punto(velocidad, 0.0)
	return TintaViva.curvar(pts, t.anchos, t.tiempos, terminado)


func _sono(nombre: String) -> int:
	return int(Sfx.CONTEO.get(nombre, 0))


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(ESCENA_DEMO, false)
	if lanzador == null:
		return
	_lr = lanzador.libro_rojo
	_ok("0 el lanzador monta el libro verde de la demo", _lr != null and _lr.modo_demo)
	if _lr == null:
		return
	Sfx.REGISTRAR = true
	var huecos: int = Grimorio.huecos_abiertos()
	_ok("0 el kit trae fuego, agua, flecha y rebote, y al menos 2 huecos", Repertoire.element_active("fuego") and Repertoire.element_active("agua")
		and Repertoire.sigil_active("flecha") and Repertoire.sigil_active("rebote") and huecos >= 2, "huecos %d" % huecos)
	lanzador.select_page(0)
	lanzador.clear_sequence()

	# ------------------------------------------------------------------ R · relleno inteligente
	await _pulsar_tecla(KEY_T)
	_ok("R1 página vacía: el libro se abre apuntando al núcleo", _lr.abierto and _lr.destino == "nucleo", _lr.destino)
	_ok("R1 y la cabecera dice qué hacer", _lr.titulo_trazado() == "Dibuja el sello", _lr.titulo_trazado())
	Sfx.vaciar_registro()
	var ok_fuego: bool = _lr.cerrar_gesto(_trazos("fuego"))
	_ok("R2 el sello entra y el destino pasa SOLO al primer hueco", ok_fuego and _sello() == "fuego" and _lr.destino == "hueco:0", "%s · %s" % [_sello(), _lr.destino])
	_ok("R2 la cabecera pide ya un glifo", _lr.titulo_trazado().begins_with("Dibuja un glifo · hueco 1"), _lr.titulo_trazado())
	_ok("S1 la runa aceptada suena a pluma y no a tiza", _sono("pluma_escribe") == 1 and _sono("trazo") == 0, str(Sfx.CONTEO))
	await _esperar(0.3)
	var ok_flecha: bool = _lr.cerrar_gesto(_trazos("flecha"))
	_ok("R3 el glifo entra en el hueco 1 y el destino pasa al 2", ok_flecha and _glifo_en(0) == "flecha" and _lr.destino == "hueco:1", "%s · %s" % [_glifo_en(0), _lr.destino])
	# Un glifo dibujado con el NÚCLEO elegido: no sustituye al sello ni se rechaza; cae en el primer hueco libre.
	_lr.elegir_destino("nucleo")
	var ok_rebote: bool = _lr.cerrar_gesto(_trazos("rebote"))
	_ok("R4 un glifo dibujado con el núcleo elegido cae en el primer hueco libre", ok_rebote and _glifo_en(1) == "rebote" and _sello() == "fuego", "%s · sello %s · %s" % [_glifo_en(1), _sello(), lanzador.feedback_text])
	_ok("R4 y queda apuntado que se desvió desde el núcleo", _lr.desviado_de == "nucleo" and String(_lr.ultimo_intento.get("destino", "")) == "hueco:1", "%s · %s" % [_lr.desviado_de, str(_lr.ultimo_intento.get("destino"))])
	# Un sello dibujado con un HUECO elegido y el núcleo ya escrito: no cambia el elemento (las familias comparten formas).
	# 31/12: el que se dibuja en el hueco es FUEGO: el agua (ᛚ «U,DR») hoy se lee también como la flecha y en un hueco manda el glifo.
	_lr.elegir_destino("nucleo")
	_lr.cerrar_gesto(_trazos("agua"))
	await _esperar(0.3)
	_lr.elegir_destino("hueco:%d" % (huecos - 1))
	_lr.cerrar_gesto(_trazos("fuego"))
	_ok("R5 un sello dibujado en un hueco NO sustituye al sello ya escrito", _sello() == "agua" and _lr.desviado_de == "", _sello())
	LibroRojo.SELLO_SUSTITUYE_DESDE_HUECO = true
	_lr.elegir_destino("hueco:%d" % (huecos - 1))
	var ok_cambio: bool = _lr.cerrar_gesto(_trazos("fuego"))
	LibroRojo.SELLO_SUSTITUYE_DESDE_HUECO = false
	_ok("R5 con SELLO_SUSTITUYE_DESDE_HUECO, sí", ok_cambio and _sello() == "fuego", "%s · %s" % [_sello(), lanzador.feedback_text])
	# Borrar un glifo: suena el raspador, el destino pasa a ese hueco y el glifo se va desvaneciéndose.
	Sfx.vaciar_registro()
	await _esperar(0.3)
	var borrado: bool = _lr.borrar_glifo(0)
	_ok("R6 borrar el glifo del hueco 1 lo quita y deja el destino en ese hueco", borrado and _glifo_en(0) == "" and _lr.destino == "hueco:0", "%s · %s" % [_glifo_en(0), _lr.destino])
	_ok("S2 borrar un glifo suena al raspador (`borrar`) y no a la hoja", _sono("borrar") == 1 and _sono("pagina") == 0, str(Sfx.CONTEO))
	_ok("T1 el glifo borrado se va animado", not _lr._borrado.is_empty() and String(_lr._borrado.get("nombre", "")) == "flecha")
	await _esperar(LibroRojo.T_BORRADO + 0.2)
	_ok("T1 y la animación termina", _lr._borrado.is_empty())
	_ok("R6 borrar un hueco vacío no hace nada", not _lr.borrar_glifo(0))
	# Página vacía con un HUECO elegido: el sello va al núcleo y después se vuelve a los huecos.
	lanzador.clear_sequence()
	_lr.elegir_destino("hueco:1")
	var ok_f2: bool = _lr.cerrar_gesto(_trazos("fuego"))
	_ok("R7 con el núcleo vacío, un sello dibujado en un hueco va al núcleo", ok_f2 and _sello() == "fuego" and _lr.desviado_de == "hueco:1" and _glifo_en(1) == "", "%s · %s" % [_sello(), _lr.desviado_de])
	_ok("R7 y el destino vuelve al primer hueco libre", _lr.destino == "hueco:0", _lr.destino)
	# Página llena.
	for i in range(huecos):
		_lr.elegir_destino("hueco:%d" % i)
		_lr.cerrar_gesto(_trazos("flecha" if i % 2 == 0 else "rebote"))
		await _esperar(0.2)
	_ok("R8 (preparación) todos los huecos escritos", _lr.primer_hueco_libre() == -1, str(_lr.glifos_en_huecos()))
	_ok("R8 con la página completa lo que toca es el núcleo", _lr.destino_natural() == "nucleo")
	_lr.elegir_destino("nucleo")
	var entra_lleno: bool = _lr.cerrar_gesto(_trazos("flecha"))
	_ok("R8 un glifo más con la página llena se rechaza con su aviso y no toca el sello", not entra_lleno and _lr.aviso.begins_with("Página llena") and _sello() == "fuego", _lr.aviso)
	# Cerrar y abrir: se abre en lo que falta.
	_lr.borrar_glifo(1)
	await _pulsar_tecla(KEY_ESCAPE)
	await _pulsar_tecla(KEY_T)
	_ok("R9 al abrir una página con sello y un hueco libre, el destino es ESE hueco", _lr.abierto and _lr.destino == "hueco:1", _lr.destino)
	# Una raya suelta en DIAGONAL con el núcleo elegido es un sello mal hecho, no un Haz.
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	var cz: Vector2 = _lr.zona_trazado()["centro"]
	var diagonal := PackedVector2Array()
	for i in range(21):
		diagonal.append(cz + Vector2(-60.0, -60.0) + Vector2(6.0, 6.0) * float(i))
	_ok("R11 (preparación) como glifo, esa diagonal se conocería", _lr._es_glifo_conocido([diagonal]))
	var entra_diag: bool = _lr.cerrar_gesto([diagonal])
	_ok("R11 una raya en diagonal con el núcleo elegido NO se desvía a un hueco", not entra_diag and _lr.desviado_de == "" and _lr.destino == "nucleo" and _glifo_en(0) == "", "%s · %s · %s" % [_lr.desviado_de, _lr.destino, _glifo_en(0)])
	# Un glifo desviado en una página sin sello: entra, y el destino vuelve al núcleo.
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	var ok_sin: bool = _lr.cerrar_gesto(_trazos("flecha"))
	_ok("R12 un glifo desviado sin sello entra en el hueco y el destino vuelve al núcleo", ok_sin and _glifo_en(0) == "flecha" and _sello() == "" and _lr.destino == "nucleo", "%s · %s · %s" % [_glifo_en(0), _lr.destino, lanzador.feedback_text])
	# Cerrar el libro durante la espera con un glifo dibujado en el núcleo: se escribe.
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	_lr.cerrar_gesto(_trazos("fuego"))
	await _esperar(0.6)
	_lr.elegir_destino("nucleo")
	await _arrastrar(_trazos("rebote"))
	_ok("R13 (preparación) el glifo dibujado en el núcleo está esperando la pausa", _lr._cuenta > 0.0 and _glifo_en(0) == "", "%.2f · %s" % [_lr._cuenta, _glifo_en(0)])
	await _pulsar_tecla(KEY_ESCAPE)
	_ok("R13 cerrar el libro durante la espera lo escribe en el primer hueco", not _lr.abierto and _glifo_en(0) == "rebote" and _sello() == "fuego", "%s · %s" % [_glifo_en(0), _sello()])
	await _pulsar_tecla(KEY_T)
	# El interruptor apagado deja el libro de antes (el salto al primer hueco tras el sello es de `SALTO_A_GLIFOS` y sigue).
	LibroRojo.RELLENO_INTELIGENTE = false
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	_lr.cerrar_gesto(_trazos("fuego"))
	_ok("R10 RELLENO_INTELIGENTE = false: tras el sello salta como antes y el título es el antiguo", _lr.destino == "hueco:0" and _lr.titulo_trazado() == "hueco 1 · dibuja un glifo", "%s · %s" % [_lr.destino, _lr.titulo_trazado()])
	_lr.elegir_destino("nucleo")
	var entra_viejo: bool = _lr.cerrar_gesto(_trazos("rebote"))
	_ok("R10 y un glifo dibujado en el núcleo ya no se desvía", not entra_viejo and _lr.desviado_de == "" and _glifo_en(0) == "" and _sello() == "fuego", "%s · %s" % [_glifo_en(0), _sello()])
	LibroRojo.RELLENO_INTELIGENTE = true

	# ------------------------------------------------------------------ S · la pluma mientras se arrastra, T · la tinta
	lanzador.clear_sequence()
	_lr.elegir_destino("nucleo")
	Sfx.vaciar_registro()
	var gesto: Array = _trazos("fuego")
	var sono_arrastrando: bool = false
	var hubo_tinte: bool = false
	LibroRojo.CIERRE_AL_SOLTAR = false               # para ver la tinta en la espera: con el cierre al soltar el fuego entra en el acto
	for t in gesto:
		var pts: PackedVector2Array = t
		_raton(pts[0], MOUSE_BUTTON_LEFT, true)
		for j in range(1, pts.size()):
			_mover(pts[j])
			await avanzar(1)
			sono_arrastrando = sono_arrastrando or _lr._pluma != null
		_raton(pts[pts.size() - 1], MOUSE_BUTTON_LEFT, false)
		await avanzar(2)
		hubo_tinte = hubo_tinte or _lr._tinta_en_vivo() != LibroRojo.TINTA
	_ok("S3 la pluma suena MIENTRAS se arrastra (bucle `pluma_bucle`)", sono_arrastrando and _sono("pluma_bucle") >= 1, str(Sfx.CONTEO))
	_ok("S3 y calla al levantar la pluma", _lr._pluma == null)
	_ok("S3 soltar el trazo ya no da el golpe de tiza", _sono("trazo") == 0, str(Sfx.CONTEO))
	_ok("C1 en cuanto el reconocedor ve el sello, lo dibujado toma su tinta", hubo_tinte and _lr._tinta_en_vivo() == _lr.color_de_sello("fuego"), str(_lr.candidato_lider()))
	_ok("T2 los trazos recién soltados están húmedos (se secan después)", _lr._trazos.size() == gesto.size() and _lr._tintas.size() == gesto.size()
		and _lr._reloj - _lr._tintas[gesto.size() - 1].tiempos[_lr._tintas[gesto.size() - 1].tiempos.size() - 1] < TintaViva.T_SECADO, "%d trazos" % _lr._trazos.size())
	var espera: int = 0
	while not _lr.escribiendo() and espera < 60:      # el gesto se cierra solo a los PAUSA_GESTO de soltar el último trazo
		await avanzar(1)
		espera += 1
	LibroRojo.CIERRE_AL_SOLTAR = true
	_ok("T3 el gesto se cierra solo, entra, y lo dibujado VUELA a su sitio", _sello() == "fuego" and _lr._vuelos.size() == 1 and String(_lr._vuelos[0]["destino"]) == "nucleo", "%s · %d" % [_sello(), _lr._vuelos.size()])
	espera = 0
	while _lr.escribiendo() and espera < 60:
		await avanzar(1)
		espera += 1
	_ok("T4 al llegar, el destello en el núcleo", not _lr.escribiendo() and _lr._vuelos.is_empty() and _lr._destellos.size() == 1 and String(_lr._destellos[0]["destino"]) == "nucleo", str(_lr._destellos))
	_ok("T4 y queda la letra de la jugadora en el núcleo", _lr.tiene_letra("nucleo"))
	await _esperar(LibroRojo.T_DESTELLO + 0.2)
	_ok("T4 y el destello se apaga", _lr._destellos.is_empty())
	# Borrar lo dibujado con clic derecho en la zona también se oye (más bajo).
	_raton(gesto[0][0], MOUSE_BUTTON_LEFT, true)
	_mover(gesto[0][4])
	_mover(gesto[0][8])
	_raton(gesto[0][8], MOUSE_BUTTON_LEFT, false)
	Sfx.vaciar_registro()
	await _esperar(0.3)
	_raton(_lr.zona_trazado()["centro"], MOUSE_BUTTON_RIGHT, true)
	_ok("S4 clic derecho en la zona borra lo dibujado y suena el raspador", _lr._trazos.is_empty() and _sono("borrar") == 1, str(Sfx.CONTEO))
	await _esperar(LibroRojo.PAUSA_GESTO + 0.1)
	_ok("S4 y no se cierra ningún gesto después", _lr.aviso == "", _lr.aviso)

	# La tinta de un trazo (solo dibujo): más fina al correr y en la punta; sin puntos fuera de sitio.
	var lento := PackedVector2Array()
	var rapido := PackedVector2Array()
	for i in range(40):
		lento.append(Vector2(100.0 + 4.0 * float(i), 100.0))
	for i in range(8):
		rapido.append(Vector2(100.0 + 32.0 * float(i), 100.0))
	var tl: Dictionary = _curvar(lento, 120.0, true)
	var tr: Dictionary = _curvar(rapido, 960.0, true)
	var medio_l: float = (tl["anchos"] as PackedFloat32Array)[(tl["anchos"] as PackedFloat32Array).size() / 2]
	var medio_r: float = (tr["anchos"] as PackedFloat32Array)[(tr["anchos"] as PackedFloat32Array).size() / 2]
	var fin_l: float = (tl["anchos"] as PackedFloat32Array)[(tl["anchos"] as PackedFloat32Array).size() - 1]
	_ok("T5 la mano lenta deja más tinta que la rápida", medio_l > medio_r * 1.5, "%.2f frente a %.2f" % [medio_l, medio_r])
	_ok("T5 el trazo terminado acaba en punta", fin_l < medio_l * 0.5, "%.2f frente a %.2f" % [fin_l, medio_l])
	var en_curso: Dictionary = _curvar(lento, 120.0, false)
	_ok("T5 el trazo en curso todavía no (la punta la lleva la pluma)", (en_curso["anchos"] as PackedFloat32Array)[(en_curso["anchos"] as PackedFloat32Array).size() - 1] > medio_l * 0.8)
	var pr: PackedVector2Array = tr["puntos"]
	var recto: bool = true
	for q in pr:
		recto = recto and absf(q.y - 100.0) < 0.01 and q.x >= 99.99 and q.x <= 324.01
	_ok("T5 un trazo rápido se rellena de puntos (curva suave) sin salirse de la línea", pr.size() > rapido.size() * 3 and recto and pr[0] == rapido[0] and pr[pr.size() - 1] == rapido[rapido.size() - 1], "%d puntos" % pr.size())
	var esquina := PackedVector2Array()
	for i in range(6):
		esquina.append(Vector2(100.0 + 30.0 * float(i), 100.0))
	for i in range(1, 6):
		esquina.append(Vector2(250.0, 100.0 + 30.0 * float(i)))
	var pe: PackedVector2Array = _curvar(esquina, 900.0, true)["puntos"]
	var cerca: float = 1e9
	for q in pe:
		cerca = minf(cerca, q.distance_to(Vector2(250.0, 100.0)))
	_ok("T5 un trazo rápido conserva sus esquinas (la runa no se redondea)", cerca < 1.0, "a %.2f px de la esquina" % cerca)
	_ok("T5 un punto suelto y un trazo vacío no rompen nada", (_curvar(PackedVector2Array([Vector2(5, 5)]), 0.0, false)["puntos"] as PackedVector2Array).size() == 1
		and (_curvar(PackedVector2Array(), 0.0, true)["puntos"] as PackedVector2Array).is_empty())

	# ------------------------------------------------------------------ C · color del elemento
	var tintas: Dictionary = {}
	var legibles: bool = true
	var distintas: bool = true
	for s in LibroRojo.FAMILIA_SELLOS:
		var c: Color = _lr.color_de_sello(String(s))
		legibles = legibles and c != LibroRojo.TINTA and c == LibroRojo.COLOR_SELLO[s] and c.get_luminance() <= 0.62 and c.a == 1.0
		for otro in tintas:
			var o: Color = tintas[otro]
			distintas = distintas and Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length() > 0.12
		tintas[s] = c
	_ok("C2 los seis sellos tienen tinta propia, oscura para leerse en el pergamino", legibles, str(tintas))
	_ok("C2 y distinta de las demás", distintas, str(tintas))
	_ok("C3 los glifos siguen en tinta negra", _lr.color_de_sello("flecha") == LibroRojo.TINTA and _lr.color_de_sello("rebote") == LibroRojo.TINTA)
	LibroRojo.COLOR_ELEMENTO = false
	_ok("C4 COLOR_ELEMENTO = false: todo en tinta negra, como antes", _lr.color_de_sello("fuego") == LibroRojo.TINTA and _lr._tinta_en_vivo() == LibroRojo.TINTA)
	LibroRojo.COLOR_ELEMENTO = true

	# ------------------------------------------------------------------ P · páginas
	_ok("P1 el libro admite 16 páginas y hay 4 teclas de página (y `Controles` dice lo mismo)", Grimorio.PAGES == 16 and Grimorio.TECLAS_PAGINA == 4 and Controles.TECLAS_PAGINA == Grimorio.TECLAS_PAGINA
		and lanzador.pages.size() == Grimorio.PAGES and InputMap.has_action("pagina_4"))
	var max_antes: int = Repertoire.max_pages
	var tope_antes: int = Repertoire.tope_paginas
	Repertoire.tope_paginas = 0
	Repertoire.max_pages = 0
	_ok("P1 sin progresión siguen siendo 3", Repertoire.pages_available(Grimorio.PAGES) == 3)
	Repertoire.max_pages = 3
	await _pulsar_tecla(KEY_4)
	_ok("P2 con 3 páginas, la tecla 4 no lleva a ninguna parte", _lr.abierto and lanzador.page != 3, "página %d" % (lanzador.page + 1))
	Repertoire.max_pages = 4
	await _pulsar_tecla(KEY_4)
	_ok("P2 con 4 páginas, la tecla 4 abre la cuarta (libro abierto)", lanzador.page == 3 and _lr.paginas_en_uso() == 4, "página %d" % (lanzador.page + 1))
	_ok("P2 una página nueva y vacía apunta al núcleo", _lr.destino == "nucleo")
	await avanzar(2)
	_ok("P2 la pestaña del libro enseña las 4, sin flechas de capítulo", _lr._botones.has("pagina:3") and not _lr._botones.has("capitulo:1"), str(_lr._botones.keys()))
	await _pulsar_tecla(KEY_E)
	_ok("P3 E pasa a la página siguiente, con vuelta (de la 4 a la 1)", lanzador.page == 0, "página %d" % (lanzador.page + 1))
	await _pulsar_tecla(KEY_Q)
	_ok("P3 y Q a la anterior (de la 1 a la 4)", lanzador.page == 3, "página %d" % (lanzador.page + 1))
	# Capítulos: 10 páginas.
	Repertoire.max_pages = 10
	_ok("P4 con 10 páginas hay 3 capítulos", Grimorio.capitulos() == 3)
	await _pulsar_tecla(KEY_E)
	_ok("P4 E cruza de capítulo: de la página 4 a la 5", lanzador.page == 4 and lanzador.capitulo() == 1, "página %d" % (lanzador.page + 1))
	_ok("P4 en el capítulo 2 las teclas 1-4 son las páginas 5-8", lanzador.pagina_de_tecla(0) == 4 and lanzador.pagina_de_tecla(3) == 7 and lanzador.tecla_de_pagina(6) == 2 and lanzador.tecla_de_pagina(1) == -1)
	await _pulsar_tecla(KEY_3)
	_ok("P4 con el libro abierto, la tecla 3 lleva a la página 7", lanzador.page == 6, "página %d" % (lanzador.page + 1))
	await avanzar(2)
	_ok("P4 la pestaña enseña solo las 4 del capítulo, entre dos flechas", _lr._botones.has("pagina:4") and _lr._botones.has("pagina:7") and not _lr._botones.has("pagina:3")
		and not _lr._botones.has("pagina:8") and _lr._botones.has("capitulo:-1") and _lr._botones.has("capitulo:1"), str(_lr._botones.keys()))
	_ok("P4 la flecha de abajo pasa al capítulo 3 (página 9)", _lr.pasar_capitulo(1) and lanzador.page == 8, "página %d" % (lanzador.page + 1))
	_ok("P4 en el último capítulo solo hay 2 páginas: las teclas 3 y 4 no lanzan nada", lanzador.pagina_de_tecla(1) == 9 and lanzador.pagina_de_tecla(2) == -1 and lanzador.pagina_de_tecla(3) == -1)
	_ok("P4 y otra vez abajo da la vuelta al capítulo 1", _lr.pasar_capitulo(1) and lanzador.page == 0)
	# Una página alta escrita se guarda; vacía, no se arrastra en la partida.
	_lr.ir_a_pagina(5)
	_lr.cerrar_gesto(_trazos("agua"))
	_ok("P5 un sello escrito en la página 6 se guarda con la partida", Repertoire.paginas.size() == 6 and String((Repertoire.paginas[5] as Dictionary).get("elemento", "")) == "agua", "%d páginas guardadas" % Repertoire.paginas.size())
	lanzador.clear_sequence()
	lanzador.volcar_paginas()
	_ok("P5 vaciada, la partida vuelve a guardar las de siempre", Repertoire.paginas.size() == Repertoire.PAGINAS_SIN_PROGRESION, "%d páginas guardadas" % Repertoire.paginas.size())
	# Con el libro cerrado: el HUD enseña el capítulo de la página abierta y las teclas lanzan sus páginas.
	_lr.ir_a_pagina(5)
	await _pulsar_tecla(KEY_ESCAPE)
	await avanzar(3)
	var hud: Control = lanzador._page_hud
	_ok("P6 el HUD enseña las cuatro páginas del capítulo abierto (5-8)", hud != null and hud.get("ultimas_paginas") == [4, 5, 6, 7], str(hud.get("ultimas_paginas")) if hud != null else "sin HUD")
	_ok("P6 y la guía de lanzar nombra la tecla del capítulo, no el número de página", lanzador.texto_tecla_de_pagina(5) == Controles.texto_teclas("pagina_2") and lanzador.texto_tecla_de_pagina(0) == "")
	lanzador.select_page(0)
	Repertoire.max_pages = max_antes
	Repertoire.tope_paginas = tope_antes

	# La ruta de la demo: 3 páginas; la cuarta es el premio del encargo de Marimanta (31/12). Una hoja de grimorio no la adelanta.
	var paginas_ruta: Array = []
	for t in [Niveles.RUTA_DEMO[0][0]] + Niveles.RUTA_DEMO.map(func(tramo: Variant) -> String: return String(tramo[2]).get_slice(Niveles.SEPARADOR, 0)):
		paginas_ruta.append(int(Lanzador3D.progresion(Lanzador3D.PREFIJO_RUTA + String(t))["paginas"]))
	_ok("P7 la ruta de la demo da 3 páginas en todos sus niveles", paginas_ruta.all(func(n: int) -> bool: return n == 3), str(paginas_ruta))
	var subniveles: Array = Niveles.SUBNIVELES.keys().map(func(n: Variant) -> int: return int(Lanzador3D.progresion(Lanzador3D.PREFIJO_RUTA + String(n))["paginas"]))
	_ok("P7 y 3 en los subniveles de Gondemunde", subniveles.size() > 0 and subniveles.all(func(n: int) -> bool: return n == 3), str(subniveles))
	# Al volver atrás, una cuarta página ya escrita no desaparece.
	Repertoire.max_pages = 4
	Repertoire.tope_paginas = 0
	_lr.ir_a_pagina(3)
	_lr.cerrar_gesto(_trazos("agua"))
	_ok("P7 (preparación) la cuarta página está escrita", Repertoire.paginas.size() == 4, "%d páginas guardadas" % Repertoire.paginas.size())
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "BosqueProto02")
	_ok("P7 volviendo al Bosque 02 con la cuarta escrita sigue habiendo 4", Repertoire.pages_available(Grimorio.PAGES) == 4, "%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	lanzador.select_page(3)
	lanzador.clear_sequence()
	lanzador.volcar_paginas()
	lanzador.select_page(0)
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "BosqueProto02")
	_ok("P7 y con ella vacía, 3", Repertoire.pages_available(Grimorio.PAGES) == 3, "%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	var sellos_antes: PackedStringArray = Repertoire.active_elements()
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "CuevaCanouro")
	Repertoire.max_pages += 1                    # lo que hace una hoja de grimorio (`Mejoras._sumar("max_pages")`)
	_ok("P7 en la ruta, una hoja de grimorio no adelanta la cuarta página", Repertoire.pages_available(Grimorio.PAGES) == 3, "%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "MonteSumicio")
	_ok("P7 en Monte Sumicio sin el encargo hay 3", Repertoire.pages_available(Grimorio.PAGES) == 3, "%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	Flags.i().poner(EncargoMarimanta.CUARTA_PAGINA)
	for nivel in ["MonteSumicio", "BosqueProto02", "Ruinas_01", "GondCasas"]:
		Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + nivel)
		_ok("P7 con el encargo entregado hay 4 en " + nivel, Repertoire.pages_available(Grimorio.PAGES) == 4, "%d páginas" % Repertoire.pages_available(Grimorio.PAGES))
	Flags.i().quitar(EncargoMarimanta.CUARTA_PAGINA)
	Lanzador3D.aplicar_progresion("todo")
	Repertoire.max_pages = 9
	_ok("P7 fuera de la ruta las hojas suman hasta el tope del libro", Repertoire.tope_paginas == 0 and Repertoire.pages_available(Grimorio.PAGES) == 9)
	Repertoire.max_pages = max_antes
	Repertoire.tope_paginas = tope_antes
	Sfx.REGISTRAR = false
	if sellos_antes.is_empty():
		_aviso("el kit de la escena no tenía sellos activos al empezar")
