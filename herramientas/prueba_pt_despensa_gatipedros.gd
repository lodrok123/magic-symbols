extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · LA DESPENSA DE LOS GATIPEDROS (nivel PtDespensaGatipedros): las cuatro capturas de docs/conceptos/gatipedros_terrafina/tanda.json.
##   godot --headless --fixed-fps 60 --path . --script res://herramientas/prueba_pt_despensa_gatipedros.gd
## Con la escena de verdad y el kit del principio de la cueva: Mid anda con las teclas (con sus colisiones), atrapa con E y lanza con el hechizo
## tal cual sale en el juego (sin quitarle la gravedad). Cada caso recarga la sala.
## Va a 60 fps (los de la física): a 30, andar parece correr para el gato (avanza 2 ticks de una vez) y el dormilón se despierta. Ver informe del 31/12.

const ESCENA: String = "res://escenas/PruebaPtDespensaGatipedros.tscn"
const VEL_FLECHA: float = 4.0          ## u/s de la flecha de fuego, medida: 11,5 u en 2,9 s

var sala: Node = null
var gatos: Dictionary = {}
var _w: Vector2 = Vector2.ZERO          ## hacia dónde empujan W y D (se miden en cada carga)
var _d: Vector2 = Vector2.ZERO


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = "user://prueba_pt_despensa_gatipedros/"
	await _montaje_y_nada()
	await _dormilon_andando()
	await _dormilon_despierto("corriendo")
	await _dormilon_despierto("corriendo y para")
	await _dormilon_despierto("flecha")
	await _dormilon_despierto("toque")
	await _bocas_por_la_libre()
	await _bocas_por_la_sal()
	await _bocas_sin_sal()
	await _muretes()
	await _canal()
	for borde in [0.0, -1.0]:
		await _orilla_tiro(1, Vector2i(22, 9), borde, 0.0)
	await _orilla_tiro(2, Vector2i(22, 9), 0.0, 0.0)
	await _orilla_tiro(2, Vector2i(22, 9), -1.0, 0.0)
	await _orilla_tiro(2, Vector2i(23, 9), 0.0, 0.0)
	for espera in [4.0, 8.0, 13.0]:
		await _orilla_tiro(2, Vector2i(22, 9), 0.0, espera)
	await _orilla_medidas()
	await _aguador_brasero()
	await _aguador_sin_gastar()
	await _aguador_de_frente()

# ---------------------------------------------------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------------------------------------------------
func _sala() -> void:
	if maqueta != null:
		maqueta.free()
		await avanzar(5)
	await cargar(ESCENA, true)
	await avanzar(10)
	sala = maqueta.get_node("Gatipedro")
	gatos.clear()
	for g in sala.gatos():
		gatos[g.apodo] = g
	_w = await _empuje(KEY_W)
	_d = await _empuje(KEY_D)


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _donde(n: Node3D) -> String:
	return "(%.2f, %.2f)" % [n.position.x / Terreno3D.casilla, n.position.z / Terreno3D.casilla]


## Un fotograma de teclas hacia `p` (andando; `corre` con Mayús).
func _hacia(p: Vector3, corre: bool = false) -> void:
	var a := Vector2(p.x - jugador.position.x, p.z - jugador.position.z)
	var l: float = a.length()
	var vale: bool = l > 0.15
	_tecla(KEY_SHIFT, corre and vale)
	_tecla(KEY_W, vale and a.dot(_w) > 0.3 * l)
	_tecla(KEY_S, vale and a.dot(_w) < -0.3 * l)
	_tecla(KEY_D, vale and a.dot(_d) > 0.3 * l)
	_tecla(KEY_A, vale and a.dot(_d) < -0.3 * l)


func _soltar() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_E]:
		_tecla(k, false)


## Anda por el centro de las casillas dadas. false si alguna no se alcanza.
func _ruta(celdas: Array, max_s: float = 30.0) -> bool:
	for c in celdas:
		var meta: Vector3 = _centro(c)
		var t0: float = reloj.t
		while _plano(jugador.position, meta) > 0.3:
			if reloj.t - t0 > max_s:
				_soltar()
				return false
			_hacia(meta)
			await process_frame
	_soltar()
	return true


## Si el juego ofrece «Atrapar», pulsa E. Devuelve true si el gato queda atrapado.
func _intentar_atrapar(g: Gatopedro3D) -> bool:
	if g.muerto:
		return true
	if g.accion_pista() != "Atrapar":
		return false
	_soltar()
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(1)
	return g.muerto


## Un hechizo como sale en el juego: página 1, con su gravedad de verdad.
func _lanzar_real(glifos: int, punto: Vector3) -> bool:
	_soltar()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for i in range(glifos):
		lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	var a: Vector3 = punto - jugador.position
	a.y = 0.0
	return lanzador.lanzar_pagina_ya(0, jugador.position, a.normalized())


## Dónde estará el gato cuando llegue la flecha: como apunta quien lo ve pasear.
func _adelantado(g: Gatopedro3D) -> Vector3:
	var p0: Vector3 = g.position
	await avanzar(12)
	var vel: Vector3 = (g.position - p0) * (60.0 / 12.0)
	return g.position + vel * (_plano(jugador.position, g.position) / VEL_FLECHA)


func _brasero() -> Reactivo3D:
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero":
			return r
	return null


func _capturados() -> Array:
	return gatos.keys().filter(func(k: Variant) -> bool: return (gatos[k] as Gatopedro3D).muerto)


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje y «sin hacer nada»
# ---------------------------------------------------------------------------------------------------------------------
func _montaje_y_nada() -> void:
	await _sala()
	var avisos: Variant = maqueta.get_node("Puzles").get("avisos")
	_ok("0 el mapa se lee sin avisos de piezas", avisos is Array and (avisos as Array).is_empty(), str(avisos))
	_ok("0 están los cuatro gatos", gatos.size() == 4 and gatos.has("dormilon") and gatos.has("paseante") and gatos.has("lejano") and gatos.has("aguador"), str(gatos.keys()))
	var sales: Array = get_nodes_in_group(SalNivel.GRUPO)
	_ok("0 las tres sales, secas", sales.size() == 3 and [Vector2i(9, 9), Vector2i(13, 7), Vector2i(34, 7)].all(func(c: Vector2i) -> bool: return SalNivel.hay_seca(self, c)), "%d" % sales.size())
	var jaulas: Array = JaulaGato3D.libres(self)
	_ok("0 la jaula, libre, en 23,3 junto al gato", jaulas.size() == 1 and (jaulas[0] as JaulaGato3D).celda == Vector2i(23, 3) and (jaulas[0] as JaulaGato3D).dir_txt == "o")
	var br: Reactivo3D = _brasero()
	_ok("0 el brasero, apagado, en 32,8", br != null and br.celda == Vector2i(32, 8) and not br.is_lit)
	var sellos: PackedStringArray = Repertoire.active_elements()
	var glifos: PackedStringArray = Repertoire.active_sigils()
	_ok("0 Mid lleva fuego y Flecha, 2 huecos y nada más", sellos == PackedStringArray(["fuego"]) and glifos == PackedStringArray(["flecha"]) and Repertoire.max_sigils_per_page == 2,
		"sellos %s, glifos %s, huecos %d" % [sellos, glifos, Repertoire.max_sigils_per_page])
	_ok("0 Mid empieza en 1,9", celda_jugador() == Vector2i(1, 9), str(celda_jugador()))
	await avanzar_s(20.0)
	_ok("nada: 20 s quieta en el inicio y ningún gato atrapado", _capturados().is_empty() and (jaulas.is_empty() or not (jaulas[0] as JaulaGato3D).ocupada), str(_capturados()))


# ---------------------------------------------------------------------------------------------------------------------
#  1 · El dormilón
# ---------------------------------------------------------------------------------------------------------------------
func _dormilon_andando() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["dormilon"]
	_ok("1a empieza dormido", g.esta_dormido())
	var t0: float = reloj.t
	var desperto: bool = false
	while reloj.t - t0 < 25.0 and not g.muerto:
		_hacia(g.position)
		await process_frame
		desperto = desperto or (not g.muerto and not g.esta_dormido())
		await _intentar_atrapar(g)
	_soltar()
	_ok("1a andando no se despierta y se le atrapa dormido", g.muerto and not desperto, "%.1f s, despertó %s, orejas %d" % [reloj.t - t0, desperto, g.orejas_movidas])


func _dormilon_despierto(como: String) -> void:
	await _sala()
	var g: Gatopedro3D = gatos["dormilon"]
	var t0: float = reloj.t
	var sal_antes: int = eventos("gatipedro_sal").size() + eventos("gatipedro_rechaza_sal").size()
	var corre: bool = como.begins_with("corriendo")
	if como == "toque":
		# Un toque llega poco: primero se acerca andando (sin despertarlo) hasta 3 casillas.
		while _plano(jugador.position, g.position) > 3.0 * Terreno3D.casilla and reloj.t - t0 < 20.0:
			_hacia(g.position)
			await process_frame
		_soltar()
		_ok("1b-toque llega andando a 3 casillas sin despertarlo", g.esta_dormido(), "a %.2f casillas" % (_plano(jugador.position, g.position) / Terreno3D.casilla))
		t0 = reloj.t
	if not corre:
		_ok("1b-%s sale el hechizo" % como, _lanzar_real(1 if como == "flecha" else 0, g.position))
	var desperto: float = -1.0
	var cruzo: bool = false
	var por_un_lado: int = 0          ## veces que pasa de estar al este de Mid a estar al oeste (la esquiva)
	var al_oeste: bool = false
	var frenado: float = -1.0
	var mas_este: float = g.position.x
	while reloj.t - t0 < 40.0 and not g.muerto:
		# «y para»: en cuanto se despierta se queda quieta hasta ver qué hace él (20 s como mucho). «corriendo» a secas: va detrás sin parar.
		if como == "corriendo y para" and desperto >= 0.0 and frenado < 0.0 and reloj.t - t0 - desperto < 20.0:
			_soltar()
		else:
			_hacia(g.position, corre and desperto < 0.0)
		await process_frame
		if desperto < 0.0 and not g.esta_dormido():
			desperto = reloj.t - t0
		mas_este = maxf(mas_este, g.position.x)
		cruzo = cruzo or Terreno3D.celda_de(g.position).x >= 9
		var oeste_ahora: bool = g.position.x < jugador.position.x - 0.5
		if oeste_ahora and not al_oeste:
			por_un_lado += 1
		al_oeste = oeste_ahora
		if frenado < 0.0 and eventos("gatipedro_sal").size() + eventos("gatipedro_rechaza_sal").size() > sal_antes:
			frenado = reloj.t - t0
		await _intentar_atrapar(g)
	_soltar()
	var info: String = "despierta %.1f s, sal %.1f s, atrapado %.1f s, se cuela por un lado %d veces, lo más al este %.2f casillas, gato %s, Mid %s" % [
		desperto, frenado, reloj.t - t0 if g.muerto else -1.0, por_un_lado, mas_este / Terreno3D.casilla, _donde(g), _donde(jugador)]
	_ok("1b-%s se despierta" % como, desperto >= 0.0, info)
	_ok("1b-%s no pasa la sal" % como, not cruzo, info)
	_aviso("1b-%s reacción a la sal" % como, "%.1f s" % frenado)
	_ok("1b-%s Mid lo atrapa despierto, acorralado" % como, g.muerto, info)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · El pasillo de dos bocas
# ---------------------------------------------------------------------------------------------------------------------
## Dentro del pasillo de una casilla (entre los dos rincones): fila 7, columnas `desde`..`desde+4`.
func _en_pasillo(n: Node3D, desde: int) -> bool:
	var c: Vector2i = Terreno3D.celda_de(n.position)
	return c.y == 7 and c.x >= desde and c.x <= desde + 4


func _como_esta(g: Gatopedro3D) -> String:
	return "gato %s (%s), miedo %.0f, hambre %.0f, acorralado %s" % [_donde(g), g.actuacion.secuencia, g.miedo, g.hambre, g._acorralado]


func _bocas_por_la_libre() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["paseante"]
	colocar_jugador(Vector2i(18, 9))
	await avanzar(2)
	var t0: float = reloj.t
	var llego: bool = await _ruta([Vector2i(18, 8), Vector2i(18, 7)])
	_ok("2a Mid entra por el rincón este (libre)", llego, _donde(jugador))
	var salio: bool = false
	while reloj.t - t0 < 40.0 and not g.muerto:
		_hacia(g.position)
		await process_frame
		salio = salio or not _en_pasillo(g, 13)
		await _intentar_atrapar(g)
	_soltar()
	_ok("2a queda contra la sal y se le atrapa dentro del pasillo", g.muerto and not salio and Terreno3D.celda_de(g.position).x <= 15,
		"%.1f s, salió del pasillo %s, %s" % [reloj.t - t0, salio, _como_esta(g)])


func _bocas_por_la_sal() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["paseante"]
	colocar_jugador(Vector2i(11, 9))
	await avanzar(2)
	var llego: bool = await _ruta([Vector2i(11, 8), Vector2i(11, 7), Vector2i(14, 7)])
	_ok("2b Mid entra por el rincón oeste, cruzando la sal", llego, _donde(jugador))
	var t0: float = reloj.t
	var salio: float = -1.0
	var atrapable: int = 0
	while reloj.t - t0 < 20.0 and not g.muerto:
		# Lo sigue hasta donde vaya sin salir del pasillo (la casilla 17 acaba en 18,0): como quien anda detrás de él.
		# (Antes Mid frenaba en el centro de la casilla 17 y la comprobación salía verde; siguiéndolo hasta el final se le atrapa.)
		_hacia(Vector3(minf(g.position.x, 17.95 * Terreno3D.casilla), 0.0, g.position.z))
		await process_frame
		if salio < 0.0 and Terreno3D.celda_de(g.position).x >= 18:
			salio = reloj.t - t0
		if g.accion_pista() == "Atrapar":
			atrapable += 1
		await _intentar_atrapar(g)
	_soltar()
	var info: String = "sale a los %.1f s, «Atrapar» ofrecido %d fotogramas, atrapado %s, %s, Mid %s" % [salio, atrapable, g.muerto, _como_esta(g), _donde(jugador)]
	_ok("2b no se le atrapa", not g.muerto, info)
	_ok("2b el gato sale del pasillo por el este", salio >= 0.0, info)

# ---------------------------------------------------------------------------------------------------------------------
#  3 · El de la otra orilla
# ---------------------------------------------------------------------------------------------------------------------
## Control de 2a: la misma entrada con la sal de 13,7 quitada al cargar. Si también se le atrapa, la sal no decide nada.
func _bocas_sin_sal() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["paseante"]
	var sal: SalNivel = SalNivel.en(self, Vector2i(13, 7))
	sal.remove_from_group(SalNivel.GRUPO)
	sal.free()
	colocar_jugador(Vector2i(18, 9))
	await avanzar(2)
	var t0: float = reloj.t
	var llego: bool = await _ruta([Vector2i(18, 8), Vector2i(18, 7)])
	_ok("2c (sin la sal) Mid entra por el rincón este", llego, _donde(jugador))
	while reloj.t - t0 < 20.0 and not g.muerto:
		_hacia(g.position)
		await process_frame
		await _intentar_atrapar(g)
	_soltar()
	_ok("2c sin la sal no se le atrapa en 20 s", not g.muerto, "atrapado %s a los %.1f s, Mid %s, a %.2f u, %s" % [g.muerto, reloj.t - t0, _donde(jugador), _plano(jugador.position, g.position), _como_esta(g)])


## Los muretes de la fila 8: ni Mid ni el gato los cruzan; y qué hace el gato de detrás cuando ella pasa por el camino.
func _muretes() -> void:
	await _sala()
	var pasan_mid: Array = []
	var pasan_gato: Array = []
	for x in [13, 14, 15, 16, 17, 30, 31, 33, 34]:
		colocar_jugador(Vector2i(x, 9))
		await avanzar(2)
		var minimo: float = jugador.position.z
		var t0: float = reloj.t
		while reloj.t - t0 < 2.0:
			_hacia(_centro(Vector2i(x, 7)), reloj.t - t0 > 1.0)
			await process_frame
			minimo = minf(minimo, jugador.position.z)
		_soltar()
		if minimo < 9.0 * Terreno3D.casilla - 0.05:
			pasan_mid.append("%d (fila %.2f)" % [x, minimo / Terreno3D.casilla])
		var g0: Gatopedro3D = gatos["paseante" if x < 20 else "aguador"]
		if g0._puede_estar_desde(_centro(Vector2i(x, 7)), _centro(Vector2i(x, 8))):
			pasan_gato.append(x)
	_ok("0 Mid no cruza ningún murete (andando ni corriendo)", pasan_mid.is_empty(), str(pasan_mid))
	_ok("0 el gato no puede pisar ningún murete", pasan_gato.is_empty(), str(pasan_gato))
	for caso in [["paseante", 11, 19], ["aguador", 28, 36]]:
		for corre in [false, true]:
			await _sala()
			var g: Gatopedro3D = gatos[caso[0]]
			colocar_jugador(Vector2i(caso[1], 9))
			await avanzar(2)
			var visto: int = 0
			var miedo: float = 0.0
			var estados: Dictionary = {}
			var t1: float = reloj.t
			var meta: Vector3 = _centro(Vector2i(caso[2], 9))
			while _plano(jugador.position, meta) > 0.3 and reloj.t - t1 < 30.0:
				_hacia(meta, corre)
				await process_frame
				if g._ve_ahora:
					visto += 1
				miedo = maxf(miedo, g.miedo)
				estados[g.estado] = true
			_soltar()
			_aviso("muretes: Mid pasa %s ante el %s" % ["corriendo" if corre else "andando", caso[0]], "la ve %d fotogramas, miedo máximo %.0f, estados %s, al final %s" % [visto, miedo, str(estados.keys()), _como_esta(g)])


func _canal() -> void:
	await _sala()
	colocar_jugador(Vector2i(22, 9))
	await avanzar(2)
	var t0: float = reloj.t
	var minimo: float = jugador.position.z
	while reloj.t - t0 < 6.0:
		_hacia(_centro(Vector2i(22, 4)), reloj.t - t0 > 3.0)
		await process_frame
		minimo = minf(minimo, jugador.position.z)
	_soltar()
	_ok("3 Mid no cruza el agua (andando ni corriendo)", Terreno3D.celda_de(Vector3(jugador.position.x, 0.0, minimo)).y == 9, "lo más al norte: fila %.2f" % (minimo / Terreno3D.casilla))


## Pone a Mid en la orilla: `borde` 0 = centro de la casilla; -1 = andando al norte hasta que el agua la para.
func _a_la_orilla(celda: Vector2i, borde: float) -> void:
	colocar_jugador(celda)
	await avanzar(2)
	if borde < 0.0:
		var t0: float = reloj.t
		while reloj.t - t0 < 2.5:
			_hacia(jugador.position + Vector3(0.0, 0.0, -2.0))
			await process_frame
		_soltar()
		await avanzar(3)


## Un tiro desde la orilla. Devuelve {sitio, info, impacto, enjaulado, t}.
func _tirar(glifos: int, celda: Vector2i, borde: float, espera: float) -> Dictionary:
	await _sala()
	var g: Gatopedro3D = gatos["lejano"]
	var libres: Array = JaulaGato3D.libres(self)          # sin jaula no se rompe: la doble falla y la simple se sigue mirando
	var j: JaulaGato3D = null if libres.is_empty() else libres[0] as JaulaGato3D
	await _a_la_orilla(celda, borde)
	if espera > 0.0:
		await avanzar_s(espera)
	var nombre: String = "%s desde %d,%d %s%s" % ["simple" if glifos == 1 else "doble", celda.x, celda.y, "centro" if borde == 0.0 else "borde norte",
		"" if espera <= 0.0 else " tras %.0f s" % espera]
	var sitio: String = "Mid %s, gato %s a %.2f casillas" % [_donde(jugador), _donde(g), _plano(jugador.position, g.position) / Terreno3D.casilla]
	var golpes: int = eventos("gatipedro_impacto").size()
	var punto: Vector3 = await _adelantado(g)
	var t0: float = reloj.t
	var salio: bool = _lanzar_real(glifos, punto)
	var impacto: float = -1.0
	while reloj.t - t0 < 10.0 and not (j != null and j.ocupada):
		await process_frame
		if impacto < 0.0 and eventos("gatipedro_impacto").size() > golpes:
			impacto = reloj.t - t0
	var enjaulado: bool = j != null and j.ocupada and g.muerto
	var t: float = reloj.t - t0
	return {"nombre": nombre, "salio": salio, "impacto": impacto, "enjaulado": enjaulado, "t": t,
		"info": "%s; impacto %.1f s, jaula %.1f s, al final %s" % [sitio, impacto, t if enjaulado else -1.0, _como_esta(g)]}


func _orilla_tiro(glifos: int, celda: Vector2i, borde: float, espera: float) -> void:
	var r: Dictionary = await _tirar(glifos, celda, borde, espera)
	_ok("3 %s: sale" % r.nombre, r.salio)
	if glifos == 1:
		_ok("3 %s NO le da ni lo enjaula" % r.nombre, r.impacto < 0.0 and not r.enjaulado, r.info)
	else:
		_ok("3 %s le da y lo mete en la jaula en menos de 8 s" % r.nombre, r.enjaulado and r.t < 8.0, r.info)


## Sin aserción: la doble desde más lejos y hasta dónde lo aleja su paseo.
func _orilla_medidas() -> void:
	for celda in [Vector2i(24, 9), Vector2i(25, 9), Vector2i(22, 10)]:
		var r: Dictionary = await _tirar(2, celda, 0.0, 0.0)
		_aviso("3 medida: %s" % r.nombre, r.info)
	await _sala()
	var g: Gatopedro3D = gatos["lejano"]
	colocar_jugador(Vector2i(22, 9))
	await avanzar(2)
	var x0: float = INF
	var x1: float = -INF
	var dmax: float = 0.0
	var t0: float = reloj.t
	while reloj.t - t0 < 30.0:
		await process_frame
		x0 = minf(x0, g.position.x)
		x1 = maxf(x1, g.position.x)
		dmax = maxf(dmax, _plano(jugador.position, g.position))
	_aviso("3 medida: paseo en 30 s", "x de %.2f a %.2f casillas; lo más lejos de 22,9: %.2f casillas" % [x0 / Terreno3D.casilla, x1 / Terreno3D.casilla, dmax / Terreno3D.casilla])

# ---------------------------------------------------------------------------------------------------------------------
#  4 · El aguador
# ---------------------------------------------------------------------------------------------------------------------
func _aguador_brasero() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["aguador"]
	var br: Reactivo3D = _brasero()
	var sal: SalNivel = SalNivel.en(self, Vector2i(34, 7))
	colocar_jugador(Vector2i(32, 9))
	await avanzar_s(1.0)
	var aguas: Array = []
	for n in [1, 2]:
		var dist: float = _plano(g.position, _centro(br.celda))
		var agua0: float = g.agua
		_ok("4a toque %d: sale" % n, _lanzar_real(0, _centro(br.celda)))
		var t0: float = reloj.t
		var encendido: float = -1.0
		var apagado: float = -1.0
		var estornudo: float = -1.0
		while reloj.t - t0 < 9.0:
			await process_frame
			if encendido < 0.0 and br.is_lit:
				encendido = reloj.t - t0
			if encendido >= 0.0 and apagado < 0.0 and not br.is_lit:
				apagado = reloj.t - t0
			if estornudo < 0.0 and g.actuacion.secuencia == "estornudo":
				estornudo = reloj.t - t0
		aguas.append(roundi(g.agua))
		_ok("4a toque %d: el gato estornuda y apaga el brasero" % n, encendido >= 0.0 and estornudo >= 0.0 and apagado >= 0.0 and not br.is_lit,
			"gato a %.2f casillas; encendido %.1f, estornudo %.1f, apagado %.1f s; agua %.0f -> %.0f, miedo %.0f, gato %s" % [dist / Terreno3D.casilla, encendido, estornudo, apagado, agua0, g.agua, g.miedo, _donde(g)])
	_ok("4a sin agua para otro estornudo", g.agua < 30.0, "agua tras cada toque %s, ahora %.1f" % [str(aguas), g.agua])
	var t1: float = reloj.t
	var llego: bool = await _ruta([Vector2i(28, 9), Vector2i(28, 8), Vector2i(28, 7)])
	_ok("4a Mid entra por el rincón oeste", llego, _donde(jugador))
	var estornudo_sal: bool = false
	while reloj.t - t1 < 45.0 and not g.muerto:
		_hacia(g.position)
		await process_frame
		estornudo_sal = estornudo_sal or g.actuacion.secuencia == "estornudo"
		await _intentar_atrapar(g)
	_soltar()
	_ok("4a sin agua queda contra la sal y se le atrapa", g.muerto and not sal.diluida and _en_pasillo(g, 30) and Terreno3D.celda_de(g.position).x >= 32,
		"%.1f s, estornudó %s, sal diluida %s, agua tras cada toque %s, agua %.0f, %s" % [reloj.t - t1, estornudo_sal, sal.diluida, str(aguas), g.agua, _como_esta(g)])


## Medida: entrar y andar derecha hacia él sin tocar el brasero, pulsando E en cuanto se ofrezca.
func _aguador_de_frente() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["aguador"]
	var sal: SalNivel = SalNivel.en(self, Vector2i(34, 7))
	colocar_jugador(Vector2i(28, 9))
	await avanzar(2)
	var t0: float = reloj.t
	await _ruta([Vector2i(28, 8), Vector2i(28, 7)])
	var estornudo: bool = false
	var ofrecido: int = 0
	while reloj.t - t0 < 30.0 and not g.muerto:
		_hacia(g.position)
		await process_frame
		estornudo = estornudo or g.actuacion.secuencia == "estornudo"
		if g.accion_pista() == "Atrapar":
			ofrecido += 1
		await _intentar_atrapar(g)
	_soltar()
	_aviso("4d derecha a por él con agua", "atrapado %s a los %.1f s, «Atrapar» ofrecido %d fotogramas, estornudó %s, sal diluida %s, agua %.0f, %s" % [g.muerto, reloj.t - t0, ofrecido, estornudo, sal.diluida, g.agua, _como_esta(g)])


func _aguador_sin_gastar() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["aguador"]
	var sal: SalNivel = SalNivel.en(self, Vector2i(34, 7))
	colocar_jugador(Vector2i(28, 9))
	await avanzar(2)
	var t0: float = reloj.t
	var llego: bool = await _ruta([Vector2i(28, 8), Vector2i(28, 7)])
	_ok("4b Mid entra por el rincón oeste", llego, _donde(jugador))
	var acorralado: float = -1.0
	var estornudo: float = -1.0
	var diluida: float = -1.0
	var escapo: float = -1.0
	var ventana: int = 0
	# No pulsa E: se mide lo que el gato hace y cuánto tiempo se le podría haber cogido.
	while reloj.t - t0 < 45.0 and escapo < 0.0:
		_hacia(g.position if _plano(g.position, jugador.position) > 2.2 else jugador.position)
		await process_frame
		if acorralado < 0.0 and g._acorralado:
			acorralado = reloj.t - t0
		if estornudo < 0.0 and g.actuacion.secuencia == "estornudo":
			estornudo = reloj.t - t0
		if diluida < 0.0 and sal.diluida:
			diluida = reloj.t - t0
		if g.accion_pista() == "Atrapar":
			ventana += 1
		if diluida >= 0.0 and Terreno3D.celda_de(g.position).x >= 35:
			escapo = reloj.t - t0
	_soltar()
	var info: String = "acorralado %.1f, estornudo %.1f, sal diluida %.1f, escapa %.1f s; atrapable %.1f s en total; agua %.0f, %s" % [acorralado, estornudo, diluida, escapo, ventana / 60.0, g.agua, _como_esta(g)]
	_ok("4b acorralado, estornuda la sal y la diluye", acorralado >= 0.0 and estornudo >= 0.0 and diluida >= 0.0, info)
	_ok("4b y escapa por el este", escapo >= 0.0 and not g.muerto, info)

	# 4c · el fuego la vuelve a secar, tirando a lo largo del pasillo desde el lado en el que no está el gato.
	var espera: float = reloj.t
	while _plano(g.position, sal.position) < 1.0 * Terreno3D.casilla and reloj.t - espera < 30.0:
		await process_frame
	var gato_este: bool = g.position.x > sal.position.x
	colocar_jugador(Vector2i(31 if gato_este else 36, 7))
	await avanzar_s(1.0)
	var antes: bool = sal.diluida
	var gato_en: String = _donde(g)
	var salio: bool = _lanzar_real(1, _centro(Vector2i(35 if gato_este else 33, 7)))
	await avanzar_s(2.0)
	_ok("4c la flecha de fuego por encima seca la sal diluida", antes and salio and not sal.diluida, "estaba diluida %s, salió %s, queda diluida %s, Mid %s, gato al lanzar en %s" % [antes, salio, sal.diluida, _donde(jugador), gato_en])
