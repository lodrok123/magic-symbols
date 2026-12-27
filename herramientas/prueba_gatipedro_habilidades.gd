extends SceneTree
## Gatipedro, segunda tanda (27/12/2026): sal, jaula, somnolencia de Mid, goteo, lengüetazo, estornudo, falsa pesadilla, comer y rastro
## (docs/conceptos/gatipedro/FICHA.md §4 y §5). Sin ventana, sobre una sala vacía de 14×14. No mira cómo se ve nada.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gatipedro_habilidades.gd

const DT: float = 1.0 / 60.0
const LADO: int = 14
const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")

var _mundo: Mundo3D = null
var _jugador: Jugador3D = null
var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	Combate3D.DORMIR_LEJANOS = false
	_sal()
	_gato_y_sal()
	_jaula()
	_somnolencia()
	_goteo()
	_cadena_hasta_capturar()
	_lenguetazo()
	_estornudo()
	_pesadilla()
	_interrupciones()
	_beber()
	_rastro_y_lejanos()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _escena(c: Vector2i = Vector2i(6, 6), cj: Vector2i = Vector2i(12, 12)) -> Gatopedro3D:
	if _mundo != null:
		_mundo.free()
	if _jugador != null:
		_jugador.free()
	var filas: PackedStringArray = []
	var bloq: Dictionary = {}
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			if x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1:
				f += "#"
				bloq[Vector2i(x, y)] = true
			else:
				f += "."
		filas.append(f)
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.estados = EstadosSuelo3D.new()
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	Combate3D.olvidar_fuego()
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_jugador = Jugador3D.new()
	_jugador.mundo = _mundo
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	_jugador.position = _suelo(cj)
	var modelo := Pj3D.new()
	modelo.position = _suelo(c)
	_mundo.add_child(modelo)
	var g: Gatopedro3D = Gatopedro3D.equipar_gatopedro(modelo, _mundo, _jugador, null)
	g.set_physics_process(false)
	return g


func _suelo(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _avanzar(g: Gatopedro3D, segundos: float) -> void:
	for i in range(maxi(1, int(round(segundos / DT)))):
		g._physics_process(DT)
		var s: SomnolenciaMid = SomnolenciaMid.de(_jugador)
		if s != null:
			s.paso(DT)
		var c: GatipedroCopia = g.habilidades.copia
		if c != null and is_instance_valid(c) and not c.is_queued_for_deletion():
			c.avanzar(DT)


func _mid_a(g: Gatopedro3D, u: float) -> void:
	_jugador.position = g.position + Vector3(u, 0.0, 0.0)
	g._pos_mid_prev = Vector3(INF, 0.0, 0.0)


func _sal_en_casilla(c: Vector2i, forma: String = "cuenco") -> SalNivel:
	var s := SalNivel.new()
	s.celda = c
	s.forma = forma
	s.position = _suelo(c)
	_mundo.add_child(s)
	return s


func _sal() -> void:
	_escena()
	var c := Vector2i(8, 6)
	var s: SalNivel = _sal_en_casilla(c)
	_sal_en_casilla(Vector2i(9, 6), "ranura")
	_ok("sal: nace seca y se consulta por casilla", SalNivel.hay_seca(self, c) and not SalNivel.hay_seca(self, Vector2i(2, 2)) and SalNivel.hay_seca(self, Vector2i(9, 6)))
	Terreno3D.estados.aplicar(c, "agua")
	_ok("sal: con la casilla mojada queda diluida", s.diluida and not SalNivel.hay_seca(self, c))
	Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, false)
	_ok("sal: al secarse vuelve a repeler", not s.diluida)
	s.on_spell_hit(load("res://nucleo/water_rune.tres"))
	_ok("sal: un hechizo de agua la diluye", s.diluida)
	s.recibir_fuego(Vector3.ZERO, "prueba")
	_ok("sal: el fuego la evapora y vuelve a ser sal seca", not s.diluida and not Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA))


func _gato_y_sal() -> void:
	var g: Gatopedro3D = _escena()
	var c := Vector2i(7, 6)
	var s: SalNivel = _sal_en_casilla(c)
	g.position = _suelo(Vector2i(6, 6)) + Vector3(0.7, 0.0, 0.0)
	g.mirada = Vector3(1, 0, 0)
	g.moviendo = 2
	g.estado = "huye"
	# 27/12 (Pablo): la sal seca es pared también corriendo (antes la cruzaba).
	_ok("gato: corriendo tampoco la cruza", not g._puede_estar_desde(g.position, _suelo(c)))
	g.moviendo = 1
	g.estado = "patrulla"
	g._mirar_sal()                        # Mid está en la otra punta: la sal nueva no la gasta a solas
	_ok("gato: paseando y con Mid lejos no se acerca a probarla", g.arbitro.actual == "" and g.miedo < 0.01)
	_mid_a(g, 4.0)
	g._mirar_sal()
	_ok("gato: andando la ve venir, empieza por el olfateo y aún no se asusta", g.arbitro.actual == "sal" and g.actuacion.fotograma <= 1 and g.miedo < 0.01, "f %d miedo %.1f" % [g.actuacion.fotograma, g.miedo])
	for i in range(24):
		g.actuacion.avanzar(1.0 / 30.0)
		if g.miedo > 0.0:
			break
	_ok("gato: en el sobresalto, +35", absf(g.miedo - 35.0) < 0.01, "%.1f en f %d" % [g.miedo, g.actuacion.fotograma])
	_ok("gato: queda vulnerable y capturable 1 s", g._t_vulnerable > 0.9 and g.puede_capturarse(), "%.2f" % g._t_vulnerable)
	g._mirar_sal()
	_ok("gato: el miedo de la sal no se repite", absf(g.miedo - 35.0) < 0.01)
	g.arbitro.cancelar_todo()
	g.moviendo = 1
	g.estado = "patrulla"
	g._mirar_sal()
	_ok("gato: a la sal que ya conoce no vuelve a probarla", g.arbitro.actual == "")
	g._corriendo_ahora = false
	var desde: Vector3 = _suelo(Vector2i(6, 6))
	_ok("gato: la rodea", not g._puede_estar_desde(desde, _suelo(c)))
	Terreno3D.estados.aplicar(c, "agua")
	_ok("gato: diluida ya la cruza", s.diluida and g._puede_estar_desde(desde, _suelo(c)))


func _jaula() -> void:
	var g: Gatopedro3D = _escena(Vector2i(4, 6))
	g.casa = _suelo(Vector2i(2, 2))
	var j := JaulaGato3D.new()
	j.celda = Vector2i(2, 6)
	j.position = _suelo(j.celda)
	_mundo.add_child(j)
	_ok("jaula: es el refugio si está más cerca que su casa", g.refugio_mas_cercano().distance_to(_suelo(j.celda)) < 0.1)
	_mid_a(g, 3.0)
	g.necesidades.miedo = 95.0
	var cogido: Array = []
	g.capturado.connect(func() -> void: cogido.append(1))
	for i in range(240):
		g._physics_process(DT)
		if g.jaula != null:
			break
	_ok("jaula: en pánico entra y queda capturado", g.jaula == j and j.ocupada and g.muerto and cogido.size() == 1, "%s celda %s" % [g.estado, str(Terreno3D.celda_de(g.position))])
	_avanzar(g, 1.5)
	_ok("jaula: se queda dentro, a la vista", not g.is_queued_for_deletion() and g.actuacion.secuencia == "")
	_ok("jaula: ocupada no se reutiliza", JaulaGato3D.libres(self).is_empty() and not j.cerrar())


func _somnolencia() -> void:
	_escena()
	var s: SomnolenciaMid = SomnolenciaMid.de(_jugador, true)
	s.sumar(20.0)
	_ok("mid: 20 no hace nada", s.bostezos == 0 and SomnolenciaMid.mult_vel(_jugador) == 1.0 and s.parpados() == 0.0)
	s.sumar(10.0)
	_ok("mid: a los 25 bosteza", s.bostezos == 1)
	s.sumar(20.0)
	_ok("mid: a los 50 anda a 0,75", is_equal_approx(SomnolenciaMid.mult_vel(_jugador), 0.75) and s.parpados() == 0.0)
	s.sumar(25.0)
	_ok("mid: a los 75 le pesan los párpados", s.parpados() > 0.0)
	for i in range(75):
		s.paso(DT)
	_ok("mid: fuera del goteo decae 10/s", s.valor > 63.0 and s.valor < 69.0, "%.1f" % s.valor)
	_jugador.en_suelo = true
	var podia: bool = _jugador.puede_lanzar()
	s.sumar(100.0)
	_ok("mid: a 100 se duerme y no lanza", podia and SomnolenciaMid.duerme(_jugador) and SomnolenciaMid.impide_lanzar(_jugador) and not _jugador.puede_lanzar(), "antes podía: %s" % str(podia))
	for i in range(115):
		s.paso(DT)
	_ok("mid: sigue dormida a 1,9 s", SomnolenciaMid.duerme(_jugador))
	for i in range(8):
		s.paso(DT)
	_ok("mid: a los 2 s despierta en 40", not SomnolenciaMid.duerme(_jugador) and s.valor > 38.0 and s.valor <= 40.0, "%.1f" % s.valor)
	SomnolenciaMid.ACTIVA = false
	s.sumar(100.0)
	_ok("mid: con el interruptor apagado no le afecta", not SomnolenciaMid.duerme(_jugador) and SomnolenciaMid.mult_vel(_jugador) == 1.0)
	SomnolenciaMid.ACTIVA = true
	s.reiniciar()
	_ok("mid: se reinicia", s.valor == 0.0)


func _gato_goteador() -> Gatopedro3D:
	var g: Gatopedro3D = _escena()
	_mid_a(g, 2.0)
	g.hambre = 70.0
	g.agua = 100.0
	g._physics_process(DT)
	return g


func _goteo() -> void:
	var g: Gatopedro3D = _gato_goteador()
	_ok("goteo: con hambre, agua, calma y Mid a 2 u, gotea", g.arbitro.actual == "goteo", "%s miedo %.1f" % [g.arbitro.actual, g.miedo])
	var tiempos: Array = []
	var antes: int = 0
	var dur: float = 0.0
	var tope: float = 0.0
	var agua0: float = g.agua
	while g.arbitro.actual == "goteo" and dur < 8.0:
		_avanzar(g, DT)
		dur += DT
		if g.habilidades.gotas_formadas > antes:
			antes = g.habilidades.gotas_formadas
			tiempos.append(snappedf(dur, 0.01))
		var sm: SomnolenciaMid = SomnolenciaMid.de(_jugador)
		if sm != null:
			tope = maxf(tope, sm.valor)
	var seguidas: bool = tiempos.size() >= 4
	for i in range(1, tiempos.size()):
		seguidas = seguidas and absf(float(tiempos[i]) - float(tiempos[i - 1]) - 1.0) < 0.1
	_ok("goteo: una gota por segundo", seguidas, str(tiempos))
	_ok("goteo: cada gota cuesta 8 de agua", absf((agua0 - g.agua) - 8.0 * antes) < 1.5, "%d gotas, %.1f de agua" % [antes, agua0 - g.agua])
	_ok("goteo: +20 por gota dentro del radio", g.habilidades.impactos_mid == antes and tope >= minf(99.0, 20.0 * antes), "%d impactos, tope %.0f" % [g.habilidades.impactos_mid, tope])
	_ok("goteo: no pasa de 6 s", dur <= 6.1, "%.2f s" % dur)
	_ok("goteo: recarga de 8 s y sin gota ni anillo sueltos", float(g._recarga.get("goteo", 0.0)) > 7.5 and g.habilidades.gota == null and g.habilidades.anillo == null and not g.intentar_goteo())
	g = _gato_goteador()
	_avanzar(g, 1.2)
	_mid_a(g, 3.6)
	_avanzar(g, 0.8)
	var sigue: bool = g.arbitro.actual == "goteo"
	_avanzar(g, 0.4)
	_ok("goteo: fuera del radio aguanta 1 s y se corta", sigue and g.arbitro.actual != "goteo" and g.habilidades.anillo == null)
	g = _gato_goteador()
	_avanzar(g, 1.2)
	g.necesidades.miedo = 45.0
	_avanzar(g, DT * 2.0)
	_ok("goteo: si sube la banda de miedo se corta", g.arbitro.actual != "goteo", g.arbitro.actual)
	g = _escena()
	_mid_a(g, 2.0)
	g.hambre = 70.0
	g.agua = 5.0
	g._physics_process(DT)
	_ok("goteo: sin agua no", g.arbitro.actual != "goteo")
	Gatopedro3D.TRAVESURAS = false
	g = _gato_goteador()
	_ok("TRAVESURAS apagado: conducta base", g.arbitro.actual != "goteo" and not g.intentar_goteo() and not g.intentar_pesadilla() and not g.alimentarse(), g.arbitro.actual)
	Gatopedro3D.TRAVESURAS = true


func _cadena_hasta_capturar() -> void:
	var g: Gatopedro3D = _gato_goteador()
	g.necesidades.onirica = 20.0
	var comio: bool = false
	var cadena: Array = []
	for i in range(int(40.0 / DT)):
		_avanzar(g, DT)
		if cadena.is_empty() or cadena[-1] != g.arbitro.actual:
			cadena.append(g.arbitro.actual)
		comio = comio or g.habilidades.comiendo > 0.0
		if g.esta_dormido():
			break
		if g.arbitro.actual == "ronroneo":
			g.necesidades.somnolencia = maxf(g.somnolencia, 68.0)     # acortar la espera del sueño
	_ok("comer: cuando Mid se duerme se acerca y come", comio and g.hambre < F.HAMBRE_SACIADO and g.onirica >= 65.0, "hambre %.0f onírica %.0f %s" % [g.hambre, g.onirica, str(cadena)])
	_ok("comer: luego ronronea y se duerme", cadena.has("ronroneo") and g.esta_dormido(), str(cadena))
	_mid_a(g, 1.6)
	g._physics_process(DT)
	_ok("comer: dormido se captura", g.capturar())


func _lanzador(g: Gatopedro3D) -> Lanzador3D:
	var l := Lanzador3D.new()
	l.jugador = _jugador
	_jugador.pj.add_child(l)
	l.set_process(false)
	l.set_physics_process(false)
	g.lanz = l
	_conjurar(l)
	return l


func _conjurar(l: Lanzador3D) -> void:
	l.conjurando = true
	l._conjuro_pago = {"indice": -1, "elemento": "fuego"}


func _gato_lengua(u: float = 1.6) -> Gatopedro3D:
	var g: Gatopedro3D = _escena()
	g.necesidades.miedo = 55.0
	_mid_a(g, u)
	return g


func _lenguetazo() -> void:
	var g: Gatopedro3D = _gato_lengua()
	var l: Lanzador3D = _lanzador(g)
	_avanzar(g, DT)
	_ok("lengua: Mid preparando a 1,6 u y miedo de defensa: ataca", g.arbitro.actual == "lenguetazo", g.arbitro.actual)
	var f_corte: int = -1
	for i in range(40):
		_avanzar(g, DT)
		if not l.conjurando and f_corte < 0:
			f_corte = g.actuacion.fotograma
	_ok("lengua: corta el conjuro en 11-12", f_corte >= 11 and f_corte <= 12 and g.habilidades.lametazos_dados == 1, "f %d, %d" % [f_corte, g.habilidades.lametazos_dados])
	_ok("lengua: deja sin lanzar 0,4 s", SomnolenciaMid.impide_lanzar(_jugador))
	_avanzar(g, 0.6)
	_ok("lengua: y después se puede", not SomnolenciaMid.impide_lanzar(_jugador))
	_conjurar(l)
	g.necesidades.miedo = 55.0
	_ok("lengua: recarga de 4 s", not g.intentar_lenguetazo() and float(g._recarga.get("lenguetazo", 0.0)) > 2.5)
	g = _gato_lengua()
	l = _lanzador(g)
	_avanzar(g, 8.0 / 30.0)
	_jugador.position += Vector3(0, 0, 0.8)
	_avanzar(g, 0.6)
	_ok("lengua: de lado se esquiva (la dirección quedó fijada)", l.conjurando and g.habilidades.lametazos_dados == 0)
	g = _gato_lengua(2.0)
	g.position += Vector3(0.6, 0, 0)
	_mid_a(g, 1.9)
	Terreno3D.bloquear_celda(Vector2i(7, 6))
	l = _lanzador(g)
	_avanzar(g, 0.8)
	_ok("lengua: un obstáculo antes la corta", l.conjurando and g.habilidades.lametazos_dados == 0, g.arbitro.actual)
	g = _gato_lengua()
	l = _lanzador(g)
	_sal_en_casilla(Vector2i(7, 6))
	g.position += Vector3(0.5, 0, 0)
	_mid_a(g, 1.6)
	_avanzar(g, 0.6)
	_ok("lengua: si toca sal, se la lleva él", g.arbitro.actual == "sal" and l.conjurando, g.arbitro.actual)


func _estornudo() -> void:
	var g: Gatopedro3D = _escena()
	var c := Vector2i(7, 6)
	var sal: SalNivel = _sal_en_casilla(c)
	var barril := Reactivo3D.new()
	barril.tipo = "seto"                 # con tipo: sin él no tiene papeles y el agua no le hace nada
	barril.fx = Vfx3D.new()              # el vapor al apagarse lo pone el mundo de verdad
	_mundo.add_child(barril.fx)
	_mundo.add_child(barril)
	barril.add_to_group(Reactivo3D.GRUPO_REACTIVO)
	barril.global_position = _suelo(c)
	barril.estado = Reactivo3D.EstadoObj.ARDIENDO
	Combate3D.olvidar_fuego()
	var agua0: float = g.agua
	g._physics_process(DT)
	_ok("estornudo: la llama pequeña primero asusta", g.arbitro.actual == "susto", g.arbitro.actual)
	var hubo: bool = false
	for i in range(240):
		_avanzar(g, DT)
		hubo = hubo or g.arbitro.actual == "estornudo"
		if hubo and g.arbitro.actual != "estornudo":
			break
	_ok("estornudo: y después estornuda hacia ella", hubo)
	_ok("estornudo: apaga la llama", barril.estado != Reactivo3D.EstadoObj.ARDIENDO, str(barril.estado))
	_ok("estornudo: moja el suelo y disuelve la sal", Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) and sal.diluida, str(g.habilidades.celdas_cono))
	_ok("estornudo: cuesta 30 de agua", absf((agua0 - g.agua) - 30.0) < 1.0, "%.1f" % (agua0 - g.agua))
	_ok("estornudo: recarga de 6 s", float(g._recarga.get("estornudo", 0.0)) > 3.0)


func _gato_pesadilla() -> Gatopedro3D:
	var g: Gatopedro3D = _escena()
	_mid_a(g, 3.0)
	g.necesidades.miedo = 75.0
	g.necesidades.onirica = 80.0
	return g


func _pesadilla() -> void:
	var g: Gatopedro3D = _gato_pesadilla()
	g.necesidades.onirica = 40.0
	_ok("pesadilla: sin 50 de onírica no", not g.intentar_pesadilla())
	g.necesidades.onirica = 80.0
	g.necesidades.miedo = 90.0
	_ok("pesadilla: en pánico no", not g.intentar_pesadilla())
	g = _gato_pesadilla()
	_avanzar(g, DT)
	_ok("pesadilla: huida con onírica y dos rutas: empieza", g.arbitro.actual == "pesadilla", g.arbitro.actual)
	_ok("pesadilla: destinos a 90° o más", g.habilidades.fuga_real.angle_to(g.habilidades.fuga_copia) >= deg_to_rad(89.0))
	_avanzar(g, 36.0 / 30.0)
	var copia: GatipedroCopia = g.habilidades.copia
	_ok("pesadilla: la copia sale en la pose de separarse y cuesta 50", copia != null and absf(g.onirica - 30.0) < 1.5, "%.1f" % g.onirica)
	if copia == null:
		return
	_ok("pesadilla: la copia no cuenta como enemigo ni se captura", not copia.is_in_group("combate3d") and not copia.has_method("capturar") and get_nodes_in_group("combate3d").size() == 1)
	var r: GatipedroRastro3D = GatipedroRastro3D.de(_mundo)
	var h0: int = r.huellas
	var x0: Vector3 = copia.position
	for i in range(60):
		copia.avanzar(DT)
	_ok("pesadilla: la copia huye y no deja huellas", copia.position.distance_to(x0) > 0.8 and r.huellas == h0, "%.2f u" % copia.position.distance_to(x0))
	var p0: Vector3 = g.position
	_avanzar(g, 1.0)
	var d_real: Vector3 = g.position - p0
	var d_copia: Vector3 = copia.position - x0
	_ok("pesadilla: el de verdad huye al otro lado", d_real.length() > 0.5 and d_real.normalized().dot(d_copia.normalized()) < 0.5, "%.2f u, coseno %.2f" % [d_real.length(), d_real.normalized().dot(d_copia.normalized())])
	_avanzar(g, 3.0)
	_ok("pesadilla: la copia dura 4 s", not is_instance_valid(copia) or copia.is_queued_for_deletion())
	_ok("pesadilla: recarga de 15 s", float(g._recarga.get("pesadilla", 0.0)) > 8.0)
	g = _gato_pesadilla()
	_avanzar(g, 40.0 / 30.0)
	copia = g.habilidades.copia
	copia.on_spell_hit(load("res://nucleo/fire_rune.tres"))
	_ok("pesadilla: un hechizo la deshace", copia.deshecha)


func _interrupciones() -> void:
	var g: Gatopedro3D = _gato_goteador()
	_avanzar(g, 1.4)
	g.interrupcion = 0.2
	_avanzar(g, DT)
	_ok("cortar: un golpe quita gota y anillo", g.arbitro.actual != "goteo" and g.habilidades.gota == null and g.habilidades.anillo == null)
	g = _gato_pesadilla()
	_avanzar(g, 40.0 / 30.0)
	var copia: GatipedroCopia = g.habilidades.copia
	g.interrupcion = 0.2
	_avanzar(g, DT)
	_ok("cortar: la pesadilla a medias no deja copia viva", copia != null and copia.deshecha)
	g = _gato_lengua()
	_lanzador(g)
	_avanzar(g, 9.0 / 30.0)
	g.stun_timer = 0.3
	_avanzar(g, DT)
	_ok("cortar: el lengüetazo cortado no llega a dar", g.arbitro.actual != "lenguetazo" and g.habilidades.lametazos_dados == 0)
	g = _escena()
	g.arbitro.pedir("susto", g._iniciar_susto, g._limpiar.bind("susto"))
	_avanzar(g, 15.0 / 30.0)
	var f0: int = g.actuacion.fotograma
	g.golpe(Hechizo.construir(load("res://nucleo/fire_rune.tres"), {}), Vector3.ZERO)
	_avanzar(g, 6.0 / 30.0)
	_ok("susto: un golpe en el aire no retrasa el salto", g.actuacion.secuencia != "susto" or g.actuacion.fotograma >= f0 + 5, "de %d a %d (%s)" % [f0, g.actuacion.fotograma, g.actuacion.secuencia])


func _beber() -> void:
	var g: Gatopedro3D = _escena()
	var c := Vector2i(8, 6)
	Terreno3D.estados.mantener(c, EstadosSuelo3D.MOJADA)
	g.agua = 10.0
	var bebio: bool = false
	for i in range(int(12.0 / DT)):
		_avanzar(g, DT)
		bebio = bebio or (g.estado == "bebe" and Terreno3D.celda_de(g.position) == c)
		if bebio and g.arbitro.actual != "alimentacion":
			break
	_ok("beber: con poca agua va al charco y recarga", bebio and g.agua >= F.AGUA_HARTO - 1.0, "agua %.0f, casilla %s" % [g.agua, str(Terreno3D.celda_de(g.position))])


func _rastro_y_lejanos() -> void:
	var g: Gatopedro3D = _escena()
	_avanzar(g, 4.0)
	var r: GatipedroRastro3D = GatipedroRastro3D.de(_mundo)
	_ok("rastro: andando deja huellas y la marca de la lengua", r.huellas >= 4 and r.lenguas >= 1 and r.mojadas == 0, "%d huellas, %d lenguas" % [r.huellas, r.lenguas])
	Terreno3D.estados.aplicar(Terreno3D.celda_de(g.position), "agua")
	g.dejar_huella()
	_ok("rastro: saliendo del agua, huellas mojadas (una a cada lado por apoyo)", r.mojadas == 2, str(r.mojadas))
	g = _escena()
	g.necesidades.miedo = 80.0
	g._recarga["goteo"] = 8.0
	g._t_sin_actualizar = 10.0
	g._ponerse_al_dia()
	_ok("lejos: al volver se ponen al día los valores y las recargas (10 s a 5/s: de 80 a 30)", absf(g.miedo - 30.0) < 0.5 and float(g._recarga["goteo"]) < 0.01, "miedo %.1f" % g.miedo)
