extends "res://herramientas/escenario_base.gd"
## PRUEBA del goblin hondero sobre su sala (PtHondero, 28/12/2026): el tiro y su círculo, el daño, los cambios de puesto, la interrupción, la flecha recta, Rebote, Buscar, la llama,
## la aspillera (quemado el seto entra el tiro recto y ella no cabe), la vida y una partida automática por cada solución.
## Los ángulos de Rebote (de dónde salen) los barre `medir_hondero_rebote.gd`; aquí se repite un tiro de verdad por puesto. Grados: 0 = +X, 270 = hacia el fondo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_hondero.gd
## Entera no cabe en un minuto: `-- parte=1` (tiro y círculo) · `parte=2` (daño, puestos, interrumpido) · `parte=3` (recta, Rebote, Buscar) · `parte=4` (llama, vida, quemar, Alt+R)
## y `-- partida=a` (solo Rebote) · `partida=b` (solo Buscar, corriendo) · `partida=c` (quemar el seto y rematar por la aspillera). Se pueden lanzar a la vez.

const RUTA: String = "res://escenas/PruebaPtHondero.tscn"
const PUESTOS: Array[Vector2i] = [Vector2i(4, 3), Vector2i(9, 3), Vector2i(14, 3)]
const Choques = preload("res://nucleo/choques_3d.gd")
const Hondero = preload("res://enemigos/hondero_ia.gd")
const FPS: float = 30.0
## Un tiro de Flecha+Rebote que acierta en cada puesto: casilla y ángulo (el centro de la ventana que mide la herramienta).
const REBOTES: Array = [[Vector2i(3, 5), 232], [Vector2i(5, 5), 321], [Vector2i(15, 5), 307]]

var g: Combate3D = null
var ia: Node = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1600, 900)          # sin ventana el lienzo sale cuadrado y la cámara encuadraría otra cosa
	await _cargar_sala()
	_ok("la pieza `hondero` crea un enemigo con su IA", g != null and g.has_node("HonderoIA") and g.name == "h1")
	if g == null:
		return
	var parte: int = 0
	var partida: String = ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("parte="):
			parte = int(String(a).get_slice("=", 1))
		elif String(a).begins_with("partida="):
			partida = String(a).get_slice("=", 1)
	if partida != "":
		await _partida(partida)
		return
	lanzador.tinta = null
	if parte == 0 or parte == 1:
		await _caso_tiro()
	if parte == 0 or parte == 2:
		await _caso_dano()
		await _caso_puestos()
		await _caso_sin_verla()
		await _caso_interrumpido()
	if parte == 0 or parte == 3:
		await _caso_recta()
		await _caso_rebote()
		await _caso_buscar()
	if parte == 0 or parte == 4:
		await _caso_llama()
		await _caso_vida()
		await _caso_quemar()
		_caso_alt_r()


func _cargar_sala() -> void:
	if maqueta != null:          # fuera la de antes: con dos salas vivas habría dos setos en la misma casilla
		root.remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(3)
	await cargar(RUTA, true)
	g = null
	for n in get_nodes_in_group("combate3d"):
		if not (n as Combate3D).muerto and not n.is_queued_for_deletion() and (n as Node).has_node("HonderoIA"):
			g = n
	if g != null:
		ia = g.get_node("HonderoIA")
	await physics_frame
	await avanzar(30)

# --- 1. El tiro ------------------------------------------------------------------------------------------------------

func _caso_tiro() -> void:
	for i in 3:
		await _reinicio(PUESTOS[i], Vector2i(PUESTOS[i].x, 8))
		var visto: Array = [false, ""]
		var t: Dictionary = await _tiro(func(_m: String) -> void: _circulo_en_pantalla(visto))
		_ok("1. puesto %s: el círculo se ve entero al fijarse" % PUESTOS[i], visto[0], visto[1])
		if not t["salio"]:
			_ok("1. puesto %s: tira" % PUESTOS[i], false, "no sale piedra (en pantalla: %s)" % g._en_pantalla())
			continue
		_ok("1. puesto %s: la piedra sale a su tiempo (2,35 s)" % PUESTOS[i], absf(t["suelta"] - 2.35) < 0.12, "a los %.2f s; fijo a los %.2f; del fijo al impacto %.2f s; vuelo %.2f s" % [t["suelta"], t["fijo"], t["impacto"] - t["fijo"], t["impacto"] - t["suelta"]])
		_ok("1. puesto %s: del círculo fijo al impacto hay al menos 1,0 s" % PUESTOS[i], t["impacto"] - t["fijo"] >= 1.0, "%.2f s" % (t["impacto"] - t["fijo"]))
		# Desde donde sale de verdad la piedra, a toda la zona de la jugadora.
		var mano: Vector3 = (ia.piedra.desde as Vector3) - g.position
		var o: Vector3 = Terreno3D.centro_de(PUESTOS[i], Terreno3D.y_pies(PUESTOS[i])) + mano
		var malas: Array = []
		var n: int = 0
		for y in range(5, 9):
			for x in range(3, 16):
				var h: Vector3 = Terreno3D.centro_de(Vector2i(x, y), Terreno3D.y_pies(Vector2i(x, y)))
				var d: float = Vector2(h.x - o.x, h.z - o.z).length()
				n += 1
				if not Choques.muro_en_vuelo(o, h, Hondero.arco_a(d)).is_empty():
					malas.append(Vector2i(x, y))
		_ok("1. puesto %s: la piedra no choca con su cobertura hacia ninguna casilla" % PUESTOS[i], malas.is_empty(), "%d casillas; chocan %d %s; sale a %.2f u del suelo" % [n, malas.size(), str(malas.slice(0, 6)), mano.y])

	# Y con ella en otras casillas de su zona, con él en un puesto que desde allí se ve.
	for caso in [[Vector2i(3, 5), 0], [Vector2i(15, 5), 2], [Vector2i(6, 7), 1], [Vector2i(9, 8), 0], [Vector2i(9, 8), 2]]:
		await _reinicio(PUESTOS[caso[1]], caso[0])
		var visto: Array = [false, ""]
		await _tiro(func(_m: String) -> void: _circulo_en_pantalla(visto))
		_ok("1. ella en %s y él en %s: el círculo se ve entero" % [caso[0], PUESTOS[caso[1]]], visto[0], visto[1])


## Los puntos del borde del círculo, en la pantalla: visto = [todos dentro, detalle].
func _circulo_en_pantalla(visto: Array) -> void:
	var cam: Camera3D = root.get_camera_3d()
	var lienzo: Vector2 = root.get_visible_rect().size
	var caja := Rect2(cam.unproject_position(ia._hasta) / lienzo, Vector2.ZERO)
	for k in 16:
		var a: float = TAU * k / 16.0
		var p: Vector3 = ia._hasta + Vector3(cos(a), 0.0, sin(a)) * Hondero.RADIO_AVISO
		caja = caja.expand(cam.unproject_position(p) / lienzo)
	visto[0] = Rect2(0, 0, 1, 1).encloses(caja)
	visto[1] = "en pantalla de (%.2f, %.2f) a (%.2f, %.2f)" % [caja.position.x, caja.position.y, caja.end.x, caja.end.y]


# --- 2. El daño ------------------------------------------------------------------------------------------------------

func _caso_dano() -> void:
	var arco: Array = [Hondero.ARCO_BASE, Hondero.ARCO_POR_U]
	for caso in ["quieta", "se aparta", "guardia", "muro"]:
		await _reinicio(PUESTOS[1], Vector2i(9, 7))
		var antes: float = jugador.vida
		var t: Dictionary = await _tiro(func(momento: String) -> void:
			if momento == "fijo":
				if caso == "se aparta":
					jugador.position.x += 1.5
				elif caso == "guardia":
					jugador.mirar_a(g.position) if jugador.has_method("mirar_a") else null
					Input.action_press("guardia")
				elif caso == "muro":
					Hondero.ARCO_BASE = 0.2      # un arco raso: su propio seto queda en medio y lo toca
					Hondero.ARCO_POR_U = 0.0)
		await avanzar(3)
		var quita: float = antes - jugador.vida
		var info: String = "salio %s · quita %.1f" % [t["salio"], quita]
		if caso == "quieta":
			_ok("2. quieta: recibe 12", t["salio"] and is_equal_approx(quita, 12.0), info)
		elif caso == "se aparta":
			_ok("2. se aparta 1,5 u cuando el círculo se fija: 0", t["salio"] and is_zero_approx(quita), info)
		elif caso == "guardia":
			_ok("2. con la guardia alzada: 0, y él no se aturde", t["salio"] and is_zero_approx(quita) and g.stun_timer <= 0.0, info + " · paradas %d" % jugador.guardia.paradas)
			Input.action_release("guardia")
		else:
			_ok("2. con un muro en medio que toca el arco: 0", t["salio"] and is_zero_approx(quita) and not (ia.piedra.choca_en as Dictionary).is_empty(), info + " · choca %s" % not (ia.piedra.choca_en as Dictionary).is_empty())
			Hondero.ARCO_BASE = arco[0]
			Hondero.ARCO_POR_U = arco[1]


# --- 3. Los puestos ---------------------------------------------------------------------------------------------------

func _caso_puestos() -> void:
	# tiros
	await _reinicio(PUESTOS[1], Vector2i(9, 8))
	var n: int = eventos("hondero_cambia").size()
	var lanzadas: int = ia.lanzadas
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > n, 14.0)
	_cambio("tiros", n, "tras %d piedras" % (ia.lanzadas - lanzadas))
	var seg: float = await _esperar(func() -> bool: return ia.fase == Hondero.Fase.ESPERA, 8.0)
	_ok("3. corre hasta el otro puesto", ia.puesto != PUESTOS[1] and Terreno3D.celda_de(g.position) == ia.puesto, "llega a %s en %.2f s (con el aviso)" % [ia.puesto, seg])
	# golpe
	await _reinicio(PUESTOS[1], Vector2i(9, 8))
	n = eventos("hondero_cambia").size()
	await avanzar(20)
	g.golpe(lanzador.hechizo_de(_datos(["flecha"])), Vector3(1, 0, 0))
	var sin_cambiar: bool = eventos("hondero_cambia").size() == n
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > n, 8.0)
	_cambio("golpe", n, "no antes de salir del tambaleo: %s" % sin_cambiar)
	# cobertura
	await _reinicio(PUESTOS[2], Vector2i(12, 8))
	n = eventos("hondero_cambia").size()
	Terreno3D.liberar_celda(Vector2i(14, 4))
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > n, 4.0)
	_cambio("cobertura", n, "a %s" % ia.destino)
	Terreno3D.bloquear_celda(Vector2i(14, 4))
	# cerca
	await _reinicio(PUESTOS[0], Vector2i(4, 5))
	jugador.position.z -= 0.8          # pegada al parapeto
	n = eventos("hondero_cambia").size()
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > n, 4.0)
	_cambio("cerca", n, "a %s (el más lejano es %s)" % [ia.destino, PUESTOS[2]])


func _cambio(motivo: String, antes: int, info: String) -> void:
	var lista: Array = eventos("hondero_cambia")
	_ok("3. cambia de puesto por %s" % motivo, lista.size() > antes and ia.ultimo_motivo == motivo, "%s · motivo «%s»" % [info, ia.ultimo_motivo if lista.size() > antes else "ninguno"])


## Ella en el centro, pegada a los setos: los puestos de los lados le quedan fuera de pantalla. Él no se queda parado: va al más cercano a ella y le tira.
func _caso_sin_verla() -> void:
	var c := Vector2i(9, 6)
	for i in [0, 2]:
		await _reinicio(PUESTOS[i], c)
		ia._visto = false
		ia._conocida = false
		ia._sin_verla = 0.0
		var n: int = eventos("hondero_cambia").size()
		await avanzar(int((Hondero.T_SIN_VERLA + 2.0) * FPS))
		_ok("3b. puesto %s, sin haberla visto nunca: no se mueve" % PUESTOS[i], not g._en_pantalla() and eventos("hondero_cambia").size() == n, "en pantalla: %s" % g._en_pantalla())
		ia._visto = true
		ia._conocida = true
		var lanzadas: int = ia.lanzadas
		var s: float = await _esperar(func() -> bool: return eventos("hondero_cambia").size() > n, 8.0)
		_cambio("sin_verla", n, "a los %.1f s, a %s" % [s, ia.destino])
		_ok("3b. va al puesto del centro, el más cercano a ella", ia.destino == PUESTOS[1], str(ia.destino))
		s = await _esperar(func() -> bool: return ia.lanzadas > lanzadas, 12.0)
		_ok("3b. y desde allí le tira", ia.lanzadas > lanzadas, "a los %.1f s de salir" % s)
	# Viéndola no lo usa: agota sus tiros.
	await _reinicio(PUESTOS[1], Vector2i(9, 8))
	var antes: int = eventos("hondero_cambia").size()
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > antes, 14.0)
	_ok("3b. a la vista no cambia por eso", ia.ultimo_motivo == "tiros", ia.ultimo_motivo)
	# Sin el puesto del centro (setos quemados) tampoco se queda parado.
	await _reinicio(PUESTOS[0], c)
	ia._visto = true
	ia._conocida = true
	Terreno3D.liberar_celda(Vector2i(9, 4))
	antes = eventos("hondero_cambia").size()
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > antes, 8.0)
	_ok("3b. sin el puesto del centro corre al otro extremo", ia.ultimo_motivo == "sin_verla" and ia.destino == PUESTOS[2], "%s a %s" % [ia.ultimo_motivo, ia.destino])
	antes = eventos("hondero_cambia").size()
	await avanzar(int((Hondero.T_SIN_VERLA + 6.0) * FPS))
	_ok("3b. y allí espera: no corre de un extremo a otro sin parar", ia.puesto == PUESTOS[2] and eventos("hondero_cambia").size() == antes, "puesto %s, %d cambios más" % [ia.puesto, eventos("hondero_cambia").size() - antes])
	# El del centro vuelve a valer (el seto de la aspillera ha acabado de arder): vuelve a él, que está más cerca de ella.
	Terreno3D.bloquear_celda(Vector2i(9, 4))
	await _esperar(func() -> bool: return eventos("hondero_cambia").size() > antes, 6.0)
	_ok("3b. cuando el del centro vuelve a valer, va a él", ia.ultimo_motivo == "sin_verla" and ia.destino == PUESTOS[1], "%s a %s" % [ia.ultimo_motivo, ia.destino])


# --- 4. Interrumpido ---------------------------------------------------------------------------------------------------

func _caso_interrumpido() -> void:
	for caso in [["aturdido antes de fijar", 1.0], ["aturdido con el círculo fijo", 2.15], ["congelado", 1.5]]:
		await _reinicio(PUESTOS[1], Vector2i(9, 8))
		await _esperar(func() -> bool: return ia.fase == Hondero.Fase.TIRA, 6.0)
		await avanzar(int(float(caso[1]) * FPS))
		var con_aviso: int = _circulos()
		var lanzadas: int = ia.lanzadas
		if caso[0] == "congelado":
			g.congelado = 1.0
		else:
			g._aturdir(1.0)
		await avanzar(3)
		var quedan: int = _circulos()
		await avanzar(int(1.5 * FPS))
		_ok("4. %s: ni piedra ni círculo" % caso[0], con_aviso == 1 and quedan == 0 and ia.lanzadas == lanzadas, "círculos antes %d, después %d; piedras %d" % [con_aviso, quedan, ia.lanzadas - lanzadas])


# --- 5. La flecha recta -----------------------------------------------------------------------------------------------

func _caso_recta() -> void:
	var h: Hechizo = lanzador.hechizo_de(_datos(["flecha"]))
	for p in PUESTOS:
		await _reinicio(p, Vector2i(9, 8))
		g.quieto = true
		var dan: Array = []
		var n: int = 0
		for y in range(5, 9):
			for x in range(3, 16):
				var c := Vector2i(x, y)
				colocar_jugador(c)
				var o: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
				var centro: int = roundi(rad_to_deg(atan2(g.position.z - o.z, g.position.x - o.x)))
				for a in range(centro - 8, centro + 9):
					var dir := Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a)))
					n += 1
					if (HechizoVivo.prever(h, lanzador, o + Vector3(0, 0.405, 0), dir)["golpes"] as Array).any(func(z: Dictionary) -> bool: return z["obj"] == g):
						dan.append([c, a])
		var de_verdad: bool = false
		for caso in dan.slice(0, 3):
			de_verdad = de_verdad or await _acierta(p, caso[0], caso[1], ["flecha"])
		_ok("5. puesto %s: la flecha recta desde y=5..8 no le da" % p, dan.is_empty() and not de_verdad, "%d direcciones en la mira, %d dan %s" % [n, dan.size(), str(dan.slice(0, 4))])


# --- 6. Rebote ----------------------------------------------------------------------------------------------------------

func _caso_rebote() -> void:
	for i in 3:
		var da: bool = await _acierta(PUESTOS[i], REBOTES[i][0], REBOTES[i][1], ["flecha", "rebote"])
		_ok("6. puesto %s: Flecha+Rebote desde %s a %d° le da" % [PUESTOS[i], REBOTES[i][0], REBOTES[i][1]], da)


# --- 7. Buscar -----------------------------------------------------------------------------------------------------------

func _caso_buscar() -> void:
	# Lo que tarda en cruzar cada hueco (antes de los tiros: el suelo que arde lo tumba).
	for i in [[0, 1], [1, 2], [0, 2]]:
		await _reinicio(PUESTOS[i[0]], Vector2i(9, 8))
		ia.destino = PUESTOS[i[1]]
		ia.fase = Hondero.Fase.AVISA
		ia._t = 0.0
		await avanzar(int(Hondero.T_AVISO_CAMBIO * FPS) + 1)
		var s: float = await _esperar(func() -> bool: return ia.fase == Hondero.Fase.ESPERA, 12.0)
		print("    cruza de %s a %s en %.2f s" % [PUESTOS[i[0]], PUESTOS[i[1]], s])
	var buscar: int = 0
	var recta: int = 0
	var quita: Array = []          # lo que se lleva en total cada Buscar que le da corriendo
	var n: int = 0
	# [de, a, hueco (casillas), casilla de tiro]
	for via in [[PUESTOS[0], PUESTOS[1], 7.0, Vector2i(7, 6)], [PUESTOS[1], PUESTOS[2], 12.0, Vector2i(11, 6)]]:
		for espera in [0.0, 0.4, 0.8, 1.2]:
			n += 1
			for glifos in [["flecha", "buscar"], ["flecha"]]:
				await _reinicio(via[0], via[3])
				ia.destino = via[1]
				ia.fase = Hondero.Fase.AVISA
				ia._t = 0.0
				await avanzar(int((Hondero.T_AVISO_CAMBIO + float(espera)) * FPS))
				var meta := Vector3(float(via[2]) * Terreno3D.casilla, 0.0, 3.5 * Terreno3D.casilla) if glifos.size() == 2 else g.position
				var a: float = rad_to_deg(atan2(meta.z - jugador.position.z, meta.x - jugador.position.x))
				if await _disparar(a, glifos):
					if glifos.size() == 2:
						buscar += 1
						await avanzar(int(4.0 * FPS))
						quita.append(snappedf(Hondero.VIDA - g.health, 0.1) if is_instance_valid(g) and not g.muerto else 999.0)
						if not is_instance_valid(g) or g.muerto:
							_ok("7. un solo Buscar no lo mata", false, str(quita))
							return
					else:
						recta += 1
	_ok("7. corriendo, un Buscar le quita como mucho la mitad", not quita.is_empty() and quita.max() <= Hondero.VIDA * 0.5, str(quita))
	_ok("7. corriendo por un hueco, Flecha+Buscar le da (más que la recta)", buscar > 0 and buscar > recta, "Buscar %d de %d · recta apuntada a donde está %d de %d" % [buscar, n, recta, n])


# --- 9. La vida ----------------------------------------------------------------------------------------------------------

func _caso_vida() -> void:
	await _reinicio(PUESTOS[0], REBOTES[0][0])
	var totales: Array = []
	var tras_dos: bool = false
	for i in 3:
		if not is_instance_valid(g) or g.muerto:
			break
		var antes: float = g.health
		g.position = Terreno3D.centro_de(PUESTOS[0], Terreno3D.y_pies(PUESTOS[0]))
		g.quemando = 0.0
		g.interrupcion = 0.0
		g.stun_timer = 0.0
		lanzador._zonas_v2.clear()
		g.quieto = true
		await avanzar(2)
		await _disparar(REBOTES[0][1], ["flecha", "rebote"])
		g.quieto = false
		var vida: float = g.health
		for k in int(4.0 * FPS):                 # toda la llama
			await process_frame
			jugador.vida = 100.0
			if is_instance_valid(g):
				vida = g.health
		totales.append(snappedf(antes - vida, 0.1))
		if i == 1:
			tras_dos = is_instance_valid(g) and not g.muerto
	var muerto: bool = not is_instance_valid(g) or g.muerto
	_ok("9. dos flechas no lo matan", tras_dos, "quita %s; vida %.0f" % [str(totales), Hondero.VIDA])
	_ok("9. tres flechas lo matan", muerto and totales.size() == 3, "quita %s" % str(totales))
	await avanzar(10)
	_ok("9. muerto no deja círculos", get_nodes_in_group(AvisoAtaque3D.GRUPO).filter(func(a: Node) -> bool: return not a.get("cancelado") and not a.is_queued_for_deletion()).is_empty())

# --- 8. Quemar ------------------------------------------------------------------------------------------------------------

func _caso_quemar() -> void:
	if not is_instance_valid(g) or g.muerto:
		await _cargar_sala()
		lanzador.tinta = null
	var hueco := Vector2i(9, 4)
	await _reinicio(PUESTOS[1], Vector2i(9, 7))
	_ok("8. con el seto, la aspillera está tapada", Terreno3D.bloqueada(hueco) and Terreno3D.celda_solida(hueco, 0))
	await _disparar(270.0, ["flecha"])
	jugador.vida = 100000.0
	var s: float = await _esperar(func() -> bool: return not Terreno3D.celda_solida(hueco, 0), 30.0)
	_ok("8. una flecha consume el seto", s < 30.0, "%.1f s" % s)
	await avanzar(int(3.0 * FPS))
	_ok("8. queda la rendija: cierra el paso y deja pasar los hechizos", Terreno3D.bloqueada(hueco) and not Terreno3D.celda_solida(hueco, 0))
	_ok("8. el puesto del centro sigue valiendo", ia.cubierto(PUESTOS[1]))
	for c in [Vector2i(9, 6), Vector2i(9, 5)]:
		_ok("8. por la aspillera, la flecha recta desde %s le da" % c, await _acierta(PUESTOS[1], c, 270, ["flecha"]))
	for i in [0, 2]:
		await _reinicio(PUESTOS[i], Vector2i(9, 5))
		g.quieto = true
		_ok("8. en el puesto %s no se le da por ella" % PUESTOS[i], not await _disparar(rad_to_deg(atan2(g.position.z - jugador.position.z, g.position.x - jugador.position.x)), ["flecha"]))
	# Ella no cabe: ni andando recto ni por ninguna otra casilla.
	g.quieto = true
	for dx in [-0.45, -0.3, -0.1, 0.0, 0.1, 0.3, 0.45]:
		colocar_jugador(Vector2i(9, 5))
		jugador.position.x += float(dx) * Terreno3D.casilla
		await avanzar(2)
		var lejos: float = INF
		for lado in [KEY_A, KEY_D]:              # empuja hacia el fondo y, a la vez, hacia cada lado: que no resbale por la rendija
			_tecla(KEY_W, true)
			await avanzar(int(1.0 * FPS))
			_tecla(lado, true)
			await avanzar(int(0.6 * FPS))
			_tecla(lado, false)
			_tecla(KEY_W, false)
			lejos = minf(lejos, jugador.position.z / Terreno3D.casilla)
		_ok("8. empujando contra la aspillera desde %.2f no pasa" % float(dx), lejos > 4.0, "llega a la fila %.2f" % lejos)
	var vistas: Dictionary = {Vector2i(9, 8): true}
	var cola: Array = [Vector2i(9, 8)]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if Terreno3D.en_mapa(c + d) and not vistas.has(c + d) and not Terreno3D.bloqueada(c + d) and Terreno3D.letra_de(c + d) != "#":
				vistas[c + d] = true
				cola.append(c + d)
	_ok("8. no hay camino hasta su pasillo", not vistas.has(PUESTOS[1]), "llega a %d casillas" % vistas.size())


# --- 10. La llama ----------------------------------------------------------------------------------------------------------

## Le prende de verdad (Flecha+Rebote) con él suelto: se apaga solo, deja de quemarse aunque siga en el mismo sitio, se levanta y echa a correr.
func _caso_llama() -> void:
	await _reinicio(PUESTOS[1], REBOTES[1][0])
	g.quieto = true
	await avanzar(2)
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	lanzador.place_sigil("rebote")
	var a: float = deg_to_rad(float(REBOTES[1][1]))
	g.quieto = false
	lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(cos(a), 0.0, sin(a)))
	await _esperar(func() -> bool: return g.quemando > 0.0, 4.0)
	_ok("10. la flecha le prende", g.quemando > 0.0)
	var k: int = 0
	var apagado: float = -1.0
	var corre: float = -1.0
	var vida_apagado: float = 0.0
	while k < int(5.0 * FPS):
		await process_frame
		k += 1
		jugador.vida = 100.0
		if apagado < 0.0 and g.quemando <= 0.0:
			apagado = k / FPS
			vida_apagado = g.health
		if corre < 0.0 and ia.fase == Hondero.Fase.CORRE:
			corre = k / FPS
	_ok("10. se apaga solo a los %.1f s" % Hondero.T_LLAMA, absf(apagado - Hondero.T_LLAMA) < 0.2, "a los %.2f s" % apagado)
	_ok("10. apagado no le quema más el suelo que pisa", is_equal_approx(g.health, vida_apagado) and g.quemando <= 0.0, "quita en total %.1f" % (Hondero.VIDA - g.health))
	_ok("10. tras el golpe se levanta y echa a correr en menos de 2,5 s", corre > 0.0 and corre < 2.5, "a los %.2f s" % corre)


# --- 11. Alt+R ---------------------------------------------------------------------------------------------------------------

## R a secas es «cambiar de consumible» (el morral del HUD); con Alt no debe entrar ahí.
func _caso_alt_r() -> void:
	var morral: Object = null
	var pila: Array = [root]
	while not pila.is_empty() and morral == null:
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		var m: Variant = n.get("morral")
		if m is Object and (m as Object).has_method("entrada"):
			morral = m
	if morral == null:
		_ok("11. se encuentra el morral del HUD", false)
		return
	var con_alt: bool = false
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_R
		ev.physical_keycode = KEY_R
		ev.alt_pressed = true
		ev.pressed = pulsada
		con_alt = bool(morral.call("entrada", ev)) or con_alt
	_ok("11. Alt+R no llega al cambio de consumible", not con_alt and float(morral.get("tiempo")) < 0.0, "tiempo %s" % str(morral.get("tiempo")))


# --- Las partidas automáticas ---------------------------------------------------------------------------------------------------

var _frames: int = 0
var _hechizos: int = 0
var _tinta_gastada: float = 0.0
var _recibido: float = 0.0


## Un fotograma de partida: cuenta el tiempo y lo que le dan a ella (y la repone: aquí se mide cómo muere él).
func _paso() -> void:
	await process_frame
	_frames += 1
	if jugador.vida < 100.0:
		_recibido += 100.0 - jugador.vida
		jugador.vida = 100.0


func _pasos(s: float) -> void:
	for i in int(s * FPS):
		await _paso()


func _andar(c: Vector2i) -> void:
	var antes: int = Engine.get_process_frames()
	await mover_hacia(c, 8.0, 0.25)
	_frames += Engine.get_process_frames() - antes
	if jugador.vida < 100.0:
		_recibido += 100.0 - jugador.vida
		jugador.vida = 100.0


func _lanzar(a: float, glifos: Array) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(s)
	var t: Tinta = lanzador.tinta
	var antes: float = t.actual
	var frascos: int = t.frascos
	for i in int(3.0 * FPS):          # la recarga del lanzador, con sus reglas
		antes = t.actual
		frascos = t.frascos
		if lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a)))):
			_hechizos += 1
			_tinta_gastada += antes - t.actual + (frascos - t.frascos) * t.maxima
			print("    %.1f s · %s desde %s a %d° · él %s (%s) vida %.0f · tinta %.0f fr %d" % [_frames / FPS, glifos, celda_jugador(), roundi(a), Terreno3D.celda_de(g.position), Hondero.Fase.keys()[ia.fase], g.health, t.actual, t.frascos])
			return
		await _paso()


func _vivo() -> bool:
	return is_instance_valid(g) and not g.muerto


func _quieto_en_puesto() -> bool:
	return _vivo() and (ia.fase == Hondero.Fase.ESPERA or ia.fase == Hondero.Fase.TIRA) and g.stun_timer <= 0.0 and g.interrupcion <= 0.0


func _partida(cual: String) -> void:
	_ok("partida %s: la tinta es la del juego" % cual, lanzador.tinta != null, "máxima %.0f, frascos %d" % [lanzador.tinta.maxima, lanzador.tinta.frascos] if lanzador.tinta != null else "")
	if lanzador.tinta == null:
		return
	jugador.vida = 100.0
	var intentos: int = 0
	var quemados: bool = false
	while _vivo() and _frames < int(150.0 * FPS):
		if not _quieto_en_puesto():
			await _paso()
			continue
		var i: int = PUESTOS.find(ia.puesto)
		if cual == "a":
			# Solo Rebote: a la casilla buena del puesto en el que está y tirar.
			await _andar(REBOTES[i][0])
			if _quieto_en_puesto() and PUESTOS.find(ia.puesto) == i:
				await _lanzar(float(REBOTES[i][1]), ["flecha", "rebote"])
				await _pasos(2.0)
			else:
				await _paso()
		elif cual == "b":
			# Solo Buscar y solo cuando corre: esperarle junto a un hueco y, al echar a correr, apuntar al hueco.
			var sitio: Vector2i = [Vector2i(7, 6), Vector2i(8, 6), Vector2i(11, 6)][i]
			await _andar(sitio)
			while _vivo() and ia.fase != Hondero.Fase.AVISA and PUESTOS.find(ia.puesto) == i and _frames < int(150.0 * FPS):
				await _paso()
			if not _vivo():
				break
			if ia.fase != Hondero.Fase.AVISA:
				continue          # ya está en otro puesto: desde aquí quizá no la ve y no se movería
			var de: int = PUESTOS.find(ia.puesto)
			var hasta: int = PUESTOS.find(ia.destino)
			var hueco: float = 7.0 if de + hasta == 1 else (12.0 if de + hasta == 3 else (7.0 if jugador.position.x < 9.5 * Terreno3D.casilla else 12.0))
			await _pasos(Hondero.T_AVISO_CAMBIO + [0.0, 0.4, 0.8, 1.2][intentos % 4])
			intentos += 1
			var meta := Vector3(hueco * Terreno3D.casilla, 0.0, 3.5 * Terreno3D.casilla)
			await _lanzar(rad_to_deg(atan2(meta.z - jugador.position.z, meta.x - jugador.position.x)), ["flecha", "buscar"])
			while _vivo() and ia.fase != Hondero.Fase.ESPERA and _frames < int(150.0 * FPS):
				await _paso()
		else:
			# Quemar el seto y, pegada a la aspillera, esperar a que pare en el puesto del centro.
			if not quemados:
				await _andar(Vector2i(9, 7))
				await _lanzar(270.0, ["flecha"])
				while Terreno3D.celda_solida(Vector2i(9, 4), 0) and _frames < int(150.0 * FPS):
					await _paso()
				quemados = true
				await _andar(Vector2i(9, 6))
				continue
			if i != 1:
				await _paso()
				continue
			await _lanzar(270.0, ["flecha"])
			await _pasos(2.0)
	_ok("partida %s: él muere" % cual, not _vivo(), "%.1f s · %d hechizos · %.1f de tinta · ella recibe %.0f · tinta al final %.0f, frascos %d" % [_frames / FPS, _hechizos, _tinta_gastada, _recibido, lanzador.tinta.actual, lanzador.tinta.frascos])

# --- Utilidades ------------------------------------------------------------------------------------------------------------

## Deja al hondero entero y parado en `p`, sin nada a medias, y a la jugadora en `c`.
func _reinicio(p: Vector2i, c: Vector2i) -> void:
	Input.action_release("guardia")
	ia._quitar_aviso()
	ia.fase = Hondero.Fase.ESPERA
	ia._t = 0.3
	ia.tiros = 0
	ia._golpeado = false
	ia.puesto = p
	ia.anterior = Vector2i(-99, -99)
	ia.destino = p
	g.position = Terreno3D.centro_de(p, Terreno3D.y_pies(p))
	g.health = Hondero.VIDA
	ia._vida_antes = Hondero.VIDA
	g.quemando = 0.0
	g.congelado = 0.0
	g.interrupcion = 0.0
	g.stun_timer = 0.0
	g._empuje = Vector3.ZERO
	g._t_anim = 0.0
	g.quieto = true
	_quitar_fuegos()
	colocar_jugador(c)
	await avanzar(int(1.6 * FPS))          # que caiga lo que volaba y se vaya la invulnerabilidad
	_quitar_fuegos()             # la llama de un tiro anterior que caiga tarde
	g.health = Hondero.VIDA
	ia._vida_antes = Hondero.VIDA
	g.quemando = 0.0
	g.interrupcion = 0.0
	g.stun_timer = 0.0
	colocar_jugador(c)
	jugador.vida = 100.0
	g.quieto = false


## Apaga de verdad los fuegos del suelo. Vaciar solo la lista los dejaba vivos y pulsando, y él no podía encontrar el que tiene que pisar.
func _quitar_fuegos() -> void:
	for z in lanzador._zonas_v2 + lanzador.zonas_cruce:
		if is_instance_valid(z):
			z.queue_free()
	lanzador._zonas_v2.clear()
	lanzador.zonas_cruce.clear()


## Deja que tire una vez y cronometra (s desde que empieza el clip). `al` recibe "fijo" en el fotograma en que el círculo se queda quieto.
func _tiro(al: Callable = Callable()) -> Dictionary:
	var sale: Dictionary = {"salio": false, "fijo": -1.0, "suelta": -1.0, "impacto": -1.0}
	await _esperar(func() -> bool: return ia.fase == Hondero.Fase.TIRA, 8.0)
	if ia.fase != Hondero.Fase.TIRA:
		return sale
	var lanzadas: int = ia.lanzadas
	var k: int = 0
	var llego: Array = [false]
	while k < int(6.0 * FPS):
		await process_frame
		k += 1
		if sale["fijo"] < 0.0 and ia._hasta != Vector3.INF:
			sale["fijo"] = k / FPS
			if al.is_valid():
				al.call("fijo")
		if not sale["salio"] and ia.lanzadas > lanzadas:
			sale["salio"] = true
			sale["suelta"] = k / FPS
			ia.piedra.toca.connect(func(_p: Vector3) -> void: llego[0] = true, CONNECT_ONE_SHOT)
		if llego[0]:
			sale["impacto"] = k / FPS
			break
	g.quieto = true
	return sale


func _esperar(que: Callable, max_s: float) -> float:
	var k: int = 0
	while k < int(max_s * FPS) and not que.call():
		await process_frame
		k += 1
	return k / FPS


func _circulos() -> int:
	var n: int = 0
	for a in get_nodes_in_group(AvisoAtaque3D.GRUPO):
		if a is AvisoAtaque3D and not a.cancelado and not a.is_queued_for_deletion() and a.dueno == g:
			n += 1
	return n


## Un tiro de verdad desde `c` contra él, parado en `p`.
func _acierta(p: Vector2i, c: Vector2i, a: float, glifos: Array) -> bool:
	await _reinicio(p, c)
	g.quieto = true
	return await _disparar(a, glifos)


## Lanza hacia `a` grados y espera: true si le hace daño.
func _disparar(a: float, glifos: Array) -> bool:
	var dir := Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a)))
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(s)
	if not lanzador.lanzar_pagina_ya(0, jugador.position, dir):
		_ok("el lanzamiento sale (%s)" % str(glifos), false)
		return false
	var v: Variant = lanzador._vivo_reciente
	var antes: float = g.health
	for k in int(6.0 * FPS):
		await process_frame
		if g.health < antes - 0.001:
			return true
		if v == null or not is_instance_valid(v) or not v.activo:
			break
	await avanzar(4)
	return g.health < antes - 0.001


func _datos(sellos: Array) -> Dictionary:
	var runa: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var calidades: Array = []
	for i in range(sellos.size()):
		calidades.append(1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d
