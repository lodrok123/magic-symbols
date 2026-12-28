extends "res://herramientas/escenario_base.gd"
## 5/12/2026 · LA GUARDIA (decisión de Pablo: cúpula que se sostiene con clic derecho o C, fuera del libro, aguante que se gasta y se rompe, guardia perfecta).
## Sobre la ArenaCombate real (jugadora de verdad, goblins de verdad), con teclas y clic derecho por `Input.parse_input_event` y los golpes por el camino de verdad
## (`Combate3D._conectar` para el cuerpo a cuerpo, `_soltar_flecha` para la flecha, el golpe real del gólem y del guerrero):
##   1 levantar y bajar con C: cúpula visible, `puede_lanzar` falso, diario;
##   2 gasto al sostener (GASTO_SOSTENER/s), espera y recuperación (ESPERA_RECUPERA, RECUPERA);
##   3 con la guardia no se lanza ni se golpea (F), y se anda a VEL_MULT (también con Mayús);
##   4 un golpe del guerrero (20) se para: vida intacta, aguante −20; tres golpes la rompen, el que la rompe no hace daño, queda aturdida ATURDIDA_S s sin poder moverse y el siguiente golpe sí hace daño;
##   5 la flecha del arquero rebota (sin daño, aguante −12);
##   6 guardia perfecta contra el guerrero (lo aturde, +10 de tinta, sin coste) y contra la flecha (vuelve y le hace daño al arquero); levantada 0,4 s antes no es perfecta; una por levantamiento; machacar el botón no da ventana;
##   7 lo imparable (gólem, aviso MORADO) la atraviesa; el aviso del guerrero es rojo;
##   8 ACTIVA = false lo deja como antes; clic derecho: levanta la guardia, y en el modo de apuntar solo cancela el apuntado.
##   11 INFUSIÓN con objetos (5/12): G con la guardia levantada gasta 1 lanzable (bomba_resina, tarro_baba, bomba_humo, odre_rocio), lo da 8 s, aplica su efecto al que pega, se sustituye, no gasta los que no tienen infusión.
##   12 INFUSIÓN y flechas (7/12): con resina la flecha rebota ardiendo y prende el seto donde cae; con odre la flecha ardiendo se apaga en vapor (con controles sin infusión).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_guardia.gd

const CASILLA_G := Vector2i(14, 11)             ## el guerrero, el gólem y el arquero a 6 u: el sur de la arena, lejos de la caja (8,10) y del Mouro (6,7)
const CASILLA_ARQ_LEJOS := Vector2i(22, 11)     ## arquero para el disparo a 12 u (la jugadora queda hacia la casilla 17)
var _j: Jugador3D = null
var _gd: Guardia = null
var _medidas: Dictionary = {}


func _guerrero(id: String, c: Vector2i = CASILLA_G, quieto: bool = false) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_" + id, "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, jugador as Jugador3D, lanzador)
	if g != null:
		g.health = 1.0e6
		g.vida_max = 1.0e6
		if quieto:
			g.set_physics_process(false)                  # no hace nada por su cuenta: el caso le dispara a mano
			g.set_process(false)
	return g


func _quitar(g: Combate3D) -> void:
	if g != null and is_instance_valid(g):
		g._quitar_aviso()
		g.retirar()


func _raton(pulsado: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = pulsado
	ev.button_mask = MOUSE_BUTTON_MASK_RIGHT if pulsado else 0
	ev.position = Vector2(300.0, 300.0)
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _poner(p: Vector3) -> void:
	_j.global_position = Vector3(p.x, _j.global_position.y, p.z)
	_j._empuje = Vector3.ZERO


## Todo a punto para un caso: teclas sueltas, guardia a cero (aguante lleno, sin aturdimiento), vida enorme, sin invulnerabilidad.
func _reset() -> void:
	for k in [KEY_C, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_F, KEY_SPACE, KEY_CTRL]:
		_tecla(k as Key, false)
	_raton(false)
	Guardia.ACTIVA = true
	Engine.time_scale = 1.0
	if lanzador.modo_lanzar:
		lanzador._cancelar_modo()
	_j.bloqueado = false
	_j.vida = 1.0e6
	_j._t_inv = 0.0
	_j._t_golpe = 0.0
	_j._t_roll = 0.0
	_j._roll_cd = 0.0
	_j._empuje = Vector3.ZERO
	_gd.reiniciar()
	_gd.paradas = 0
	_gd.perfectas = 0
	_gd.rotas = 0
	_gd.atravesadas = 0
	_gd.devueltas = 0
	await avanzar(3)


## Pulsa C y espera (como mucho 4 fotogramas) a que `Guardia.paso` la levante: el evento de entrada se aplica en el fotograma siguiente. Al volver, t_arriba ≈ 0.
func _alzar() -> void:
	_tecla(KEY_C, true)
	for _i in range(4):
		await avanzar(1)
		if _gd.levantada:
			break


func _bajar() -> void:
	_tecla(KEY_C, false)
	await avanzar(2)


func _n(tipo: String) -> int:
	return eventos(tipo).size()


func _cupula() -> Node:
	return _j.get_node_or_null("CupulaGuardia")


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	# Nada de la arena interfiere: ni el Mouro (vuelve de su mámoa y ataca), ni la Santa Compaña, ni los goblins que queden.
	for id in ["tumba_arena", "mouro_arena", "compana_arena"]:
		var m: Node = z.nodo(id) if z != null else null
		if m is Combate3D:
			(m as Combate3D).retirar()
		elif m != null:
			m.queue_free()
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n):
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	_j.vida = 1.0e6
	await avanzar(5)
	_gd = _j.guardia
	_ok("0 la jugadora tiene guardia (Guardia) y ACTIVA", _gd != null and Guardia.ACTIVA, "aguante %s" % str(_gd.aguante if _gd != null else -1.0))
	if _gd == null:
		return
	await _caso_levantar_bajar()
	await _caso_gasto_y_recuperacion()
	await _caso_no_lanza_no_pega()
	await _caso_velocidad()
	await _caso_golpes_y_rotura()
	await _caso_flecha_rebota()
	await _caso_perfecta_cuerpo()
	await _caso_perfecta_flecha()
	await _caso_no_perfecta()
	await _caso_imparable()
	await _caso_aviso_guerrero_real()
	await _caso_desactivada()
	await _caso_raton()
	await _caso_bloqueos()
	await _caso_infusion()
	await _caso_infusion_flechas()
	print("VALORES: AGUANTE_MAX %.0f · GASTO_SOSTENER %.1f · RECUPERA %.1f · ESPERA_RECUPERA %.1f · MIN_LEVANTAR %.0f · VEL_MULT %.2f · EMPUJE_MULT %.2f · RADIO %.2f→%.2f · ATURDIDA_S %.1f · AGUANTE_TRAS_ROTURA %.0f · VENTANA_PERFECTA %.2f · ENFRIA_PERFECTA %.1f · TINTA_PERFECTA %.0f · ATURDE_PERFECTA %.1f" % [
		Guardia.AGUANTE_MAX, Guardia.GASTO_SOSTENER, Guardia.RECUPERA, Guardia.ESPERA_RECUPERA, Guardia.MIN_LEVANTAR, Guardia.VEL_MULT, Guardia.EMPUJE_MULT,
		Guardia.RADIO, Guardia.RADIO_MIN, Guardia.ATURDIDA_S, Guardia.AGUANTE_TRAS_ROTURA, Guardia.VENTANA_PERFECTA, Guardia.ENFRIA_PERFECTA, Guardia.TINTA_PERFECTA, Guardia.ATURDE_PERFECTA])
	for k in _medidas:
		print("MEDIDA %s: %s" % [k, str(_medidas[k])])


# ---------------------------------------------------------------------------------------------------------------------
#  1 · levantar y bajar
# ---------------------------------------------------------------------------------------------------------------------

func _caso_levantar_bajar() -> void:
	await _reset()
	_ok("1 de partida: guardia baja, sin cúpula y la barra del HUD oculta", not _gd.levantada and _cupula() == null and not _gd.visible_hud())
	var sube0: int = _n("guardia_sube")
	var baja0: int = _n("guardia_baja")
	await _alzar()
	await avanzar(3)
	_ok("1 C levanta la guardia (levantada, `guardia_alzada()`)", _gd.levantada and _j.guardia_alzada())
	_ok("1 y aparece la cúpula (hija de la jugadora)", _cupula() != null)
	_ok("1 y la barra de aguante del HUD se ve", _gd.visible_hud())
	_ok("1 con ella levantada no se puede lanzar (`puede_lanzar` falso)", not _j.puede_lanzar())
	_ok("1 radio de la cúpula con el aguante casi lleno: %.2f (RADIO %.2f)" % [_gd.radio_actual(), Guardia.RADIO], _gd.radio_actual() > Guardia.RADIO - 0.2 and _gd.radio_actual() <= Guardia.RADIO)
	await avanzar_s(0.4)
	await _bajar()
	await avanzar(8)
	_ok("1 al soltar C baja", not _gd.levantada and not _j.guardia_alzada())
	_ok("1 y la cúpula desaparece", _cupula() == null)
	_ok("1 y se puede volver a lanzar", _j.puede_lanzar())
	_ok("1 el diario anota guardia_sube y guardia_baja (con duración)", _n("guardia_sube") == sube0 + 1 and _n("guardia_baja") == baja0 + 1)
	var bajas: Array = eventos("guardia_baja")
	var dur: float = float((bajas[bajas.size() - 1] as Dictionary).get("dur", -1.0))
	_ok("1 la duración anotada es la sostenida (%.2f s ≈ 0,4)" % dur, dur > 0.3 and dur < 0.75)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · aguante: gasto y recuperación
# ---------------------------------------------------------------------------------------------------------------------

func _caso_gasto_y_recuperacion() -> void:
	await _reset()
	var a0: float = _gd.aguante
	await _alzar()
	var t0: float = reloj.t
	await avanzar_s(2.0)
	var t: float = reloj.t - t0
	var a1: float = _gd.aguante
	var tasa: float = (a0 - a1) / t
	_ok("2 sostenerla gasta GASTO_SOSTENER por segundo: %.2f/s (esperado %.1f) tras %.2f s (aguante %.1f → %.1f)" % [tasa, Guardia.GASTO_SOSTENER, t, a0, a1], absf(tasa - Guardia.GASTO_SOSTENER) < 0.4)
	_medidas["gasto al sostener (aguante/s)"] = snappedf(tasa, 0.01)
	var radio1: float = _gd.radio_actual()
	_ok("2 la cúpula encoge con el aguante: radio %.2f < %.2f" % [radio1, Guardia.RADIO], radio1 < Guardia.RADIO and radio1 > Guardia.RADIO_MIN)
	await avanzar_s(2.5)                         # Deja margen para el pulso del bosque sin alcanzar el tope.
	await _bajar()
	var a2: float = _gd.aguante
	await avanzar_s(0.7)
	_ok("2 en los primeros ≈ 0,8 s con la guardia baja NO recupera (espera %.1f s): %.2f → %.2f" % [Guardia.ESPERA_RECUPERA, a2, _gd.aguante], absf(_gd.aguante - a2) < 0.05)
	await avanzar_s(0.4)                         # ya pasó la espera (≈ 1,1 s desde que la bajó)
	var t1: float = reloj.t
	var a3: float = _gd.aguante
	await avanzar_s(1.0)
	var tr: float = reloj.t - t1
	var rec: float = (_gd.aguante - a3) / tr
	var esperada := Guardia.RECUPERA * (1.15 if Atuendos.puesto(_j.pj) == "atuendo_aventurera" else 1.0)
	_ok("2 pasada la espera recupera el aguante previsto por segundo: %.2f/s (esperado %.1f; aguante %.1f → %.1f en %.2f s)" % [rec, esperada, a3, _gd.aguante, tr], absf(rec - esperada) < 1.2 and a3 < Guardia.AGUANTE_MAX - esperada)
	_medidas["recuperación (aguante/s)"] = snappedf(rec, 0.01)
	await avanzar_s(3.0)
	_ok("2 y se queda en AGUANTE_MAX (%.1f)" % _gd.aguante, absf(_gd.aguante - Guardia.AGUANTE_MAX) < 0.01)
	# sin aguante mínimo no se levanta
	_gd.aguante = Guardia.MIN_LEVANTAR - 1.0
	_gd.t_baja = 0.0                              # que no recupere durante la comprobación (esperaría ESPERA_RECUPERA s)
	await _alzar()
	await avanzar(2)
	_ok("2 con menos de MIN_LEVANTAR (%.0f) de aguante no se levanta" % Guardia.MIN_LEVANTAR, not _gd.levantada)
	await _bajar()
	_gd.aguante = Guardia.MIN_LEVANTAR + 2.0
	await avanzar_s(0.1)
	await _alzar()
	_ok("2 con MIN_LEVANTAR + 2 sí se levanta", _gd.levantada)
	await _bajar()


# ---------------------------------------------------------------------------------------------------------------------
#  3 · no lanza ni pega (F) con la guardia
# ---------------------------------------------------------------------------------------------------------------------

func _caso_no_lanza_no_pega() -> void:
	await _reset()
	await avanzar_s(0.3)
	_tecla(KEY_F, true)
	await avanzar(2)
	var pego_sin: bool = _j.golpeando()
	_tecla(KEY_F, false)
	await avanzar_s(1.0)
	_ok("3 control: sin guardia F inicia el golpe cuerpo a cuerpo", pego_sin)
	await _reset()
	await _alzar()
	await avanzar(3)
	_ok("3 con la guardia no se puede golpear (`puede_golpear_cuerpo` falso)", not _j.puede_golpear_cuerpo())
	_tecla(KEY_F, true)
	await avanzar(3)
	var pego: bool = _j.golpeando()
	_tecla(KEY_F, false)
	_ok("3 y F no hace nada con la guardia levantada", not pego)
	_ok("3 con la guardia no se puede lanzar", not _j.puede_lanzar())
	# saltar y beber
	var y0: float = _j.position.y
	_tecla(KEY_SPACE, true)
	await avanzar(6)
	var y1: float = _j.position.y
	_tecla(KEY_SPACE, false)
	_ok("3 con la guardia no salta (altura %.3f → %.3f)" % [y0, y1], absf(y1 - y0) < 0.05 and _j.en_suelo)
	await _bajar()


# ---------------------------------------------------------------------------------------------------------------------
#  4 · velocidad
# ---------------------------------------------------------------------------------------------------------------------

## Velocidad (u/s) andando con W (y Mayús si `correr`) durante 0,8 s tras 0,4 s de arranque.
func _recorrido(con_guardia: bool, correr: bool) -> float:
	await _reset()
	colocar_jugador(Vector2i(7, 10))
	await avanzar(4)
	if con_guardia:
		await _alzar()
		await avanzar(2)
	if correr:
		_tecla(KEY_SHIFT, true)
	_tecla(KEY_W, true)
	await avanzar_s(0.4)
	var p0: Vector3 = _j.position
	var t0: float = reloj.t
	await avanzar_s(0.8)
	var v: float = Vector2(_j.position.x - p0.x, _j.position.z - p0.z).length() / (reloj.t - t0)
	_tecla(KEY_W, false)
	_tecla(KEY_SHIFT, false)
	await _bajar()
	await avanzar(4)
	return v


func _caso_velocidad() -> void:
	var libre: float = await _recorrido(false, false)
	var guardia: float = await _recorrido(true, false)
	var corre: float = await _recorrido(false, true)
	var guardia_corre: float = await _recorrido(true, true)
	var ratio: float = guardia / maxf(libre, 0.001)
	_ok("4 andando libre ≈ %.2f u/s (hay movimiento)" % libre, libre > 1.0)
	_ok("4 con la guardia anda a ×%.2f (%.2f u/s; esperado ×%.2f ± 0,06)" % [ratio, guardia, Guardia.VEL_MULT], absf(ratio - Guardia.VEL_MULT) < 0.06)
	_ok("4 con Mayús libre corre más que andando (%.2f > %.2f)" % [corre, libre], corre > libre * 1.15)
	_ok("4 con Mayús y guardia NO corre: %.2f u/s (como sin Mayús, %.2f)" % [guardia_corre, guardia], absf(guardia_corre - guardia) < 0.15 * maxf(guardia, 0.1))
	_medidas["velocidad libre / con guardia / ratio"] = "%.2f / %.2f / ×%.3f" % [libre, guardia, ratio]
	# voltereta: permitida y baja la guardia
	await _reset()
	colocar_jugador(Vector2i(7, 10))
	await avanzar(4)
	await _alzar()
	await avanzar(3)
	_tecla(KEY_W, true)
	_tecla(KEY_CTRL, true)
	await avanzar(3)
	var roda: bool = _j._t_roll > 0.0
	var baja: bool = not _gd.levantada
	_tecla(KEY_CTRL, false)
	_tecla(KEY_W, false)
	_ok("4 la voltereta está permitida con la guardia y la baja (rueda %s · guardia baja %s)" % [str(roda), str(baja)], roda and baja)
	# no se levanta rodando
	_tecla(KEY_C, false)
	await avanzar(1)
	_j._t_roll = 0.4
	_tecla(KEY_C, true)
	await avanzar(3)
	_ok("4 no se levanta mientras rueda", not _gd.levantada)
	_tecla(KEY_C, false)
	_j._t_roll = 0.0
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · golpes del guerrero: parada, rotura, aturdimiento
# ---------------------------------------------------------------------------------------------------------------------

func _golpe(g: Combate3D) -> void:
	_poner(g.global_position + Vector3(-1.0, 0.0, 0.0))
	_j._t_inv = 0.0
	g.stun_timer = 0.0
	g.interrupcion = 0.0
	# 28/12: el garrote hiere DELANTE de él (CORTE_ARMA): se le encara a ella, como en un ataque de verdad, y su golpe usa la zona de ahora.
	var hacia: Vector3 = _j.position - g.position
	g.mirada = Vector3(hacia.x, 0.0, hacia.z).normalized()
	g._centro_corte = Vector3.INF
	g._conectar()


func _caso_golpes_y_rotura() -> void:
	await _reset()
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G, true)
	if g == null:
		_ok("5 hay guerrero", false)
		return
	await avanzar(2)
	_poner(g.global_position + Vector3(-1.0, 0.0, 0.0))
	await _alzar()
	await avanzar_s(0.5)                         # fuera de la ventana perfecta
	var para0: int = _n("guardia_para")
	var v0: float = _j.vida
	var a0: float = _gd.aguante
	_golpe(g)
	var a1: float = _gd.aguante
	_ok("5 el golpe del guerrero (%.0f) lo para: vida intacta (%.1f → %.1f)" % [Combate3D.DANO_GOLPE, v0, _j.vida], _j.vida == v0)
	_ok("5 y gasta su daño BRUTO de aguante: %.1f → %.1f (−%.1f)" % [a0, a1, a0 - a1], absf((a0 - a1) - Combate3D.DANO_GOLPE) < 0.01)
	_ok("5 contado como parada, no perfecta", _gd.paradas == 1 and _gd.perfectas == 0)
	await avanzar(2)
	_ok("5 el diario anota guardia_para con el daño y quién", _n("guardia_para") == para0 + 1)
	var ult: Array = eventos("guardia_para")
	var ev: Dictionary = ult[ult.size() - 1] as Dictionary
	_ok("5 guardia_para: daño %s, aguante %s, quién «%s»" % [str(ev.get("dano")), str(ev.get("aguante")), str(ev.get("quien"))], absf(float(ev.get("dano", 0.0)) - Combate3D.DANO_GOLPE) < 0.05)
	_j._t_inv = 0.0
	# segundo golpe
	var a2: float = _gd.aguante
	_golpe(g)
	_ok("5 segundo golpe: parado también (aguante −%.1f, vida intacta)" % (a2 - _gd.aguante), _j.vida == v0 and absf((a2 - _gd.aguante) - Combate3D.DANO_GOLPE) < 0.01 and not _gd.t_aturdida > 0.0)
	# tercer golpe: rompe
	var rotas0: int = _n("guardia_rota")
	_golpe(g)
	var t_rotura: float = reloj.t
	_ok("5 el tercer golpe ROMPE la guardia (rotas %d)" % _gd.rotas, _gd.rotas == 1 and not _gd.levantada)
	_ok("5 el golpe que la rompe NO hace daño (vida %.1f = %.1f)" % [_j.vida, v0], _j.vida == v0)
	_ok("5 queda aturdida (%.2f s) y `esta_aturdida()`" % _gd.t_aturdida, _j.esta_aturdida() and absf(_gd.t_aturdida - Guardia.ATURDIDA_S) < 0.05)
	await avanzar(2)
	_ok("5 el diario anota guardia_rota", _n("guardia_rota") == rotas0 + 1)
	# aturdida: no se mueve, no levanta la guardia, no rueda, no pega ni lanza
	var p0: Vector3 = _j.position
	_tecla(KEY_W, true)
	await avanzar_s(0.5)
	var mov: float = Vector2(_j.position.x - p0.x, _j.position.z - p0.z).length()
	_tecla(KEY_W, false)
	_ok("5 aturdida NO se mueve con W (%.3f u en 0,5 s)" % mov, mov < 0.05)
	_tecla(KEY_C, false)
	await avanzar(1)
	_tecla(KEY_C, true)
	await avanzar(2)
	_ok("5 aturdida NO levanta la guardia", not _gd.levantada)
	_tecla(KEY_C, false)
	_tecla(KEY_CTRL, true)
	_tecla(KEY_W, true)
	await avanzar(2)
	var roda: bool = _j._t_roll > 0.0
	_tecla(KEY_CTRL, false)
	_tecla(KEY_W, false)
	_ok("5 aturdida NO rueda", not roda)
	_ok("5 aturdida NO puede lanzar", not _j.puede_lanzar())
	# el siguiente golpe, aturdida, SÍ hace daño
	var restante: float = _gd.t_aturdida
	var vd: float = _j.vida
	_golpe(g)
	var perdido: float = vd - _j.vida
	_ok("5 aturdida es vulnerable: el siguiente golpe hace daño (−%.1f de vida; faltaban %.2f s)" % [perdido, restante], perdido > 0.0 and perdido <= Combate3D.DANO_GOLPE + 0.001)
	_medidas["daño del guerrero sin guardia (tras defensa)"] = snappedf(perdido, 0.01)
	await avanzar_s(maxf(restante, 0.0) + 0.1)
	_ok("5 la aturdida dura ≈ ATURDIDA_S: acabó %.2f s tras romperse (esperado %.1f)" % [reloj.t - t_rotura, Guardia.ATURDIDA_S + 0.1], not _j.esta_aturdida() and _cerca_t(reloj.t - t_rotura, Guardia.ATURDIDA_S, 0.45))
	_ok("5 vuelve con AGUANTE_TRAS_ROTURA (%.1f ≈ %.0f)" % [_gd.aguante, Guardia.AGUANTE_TRAS_ROTURA], absf(_gd.aguante - Guardia.AGUANTE_TRAS_ROTURA) < 1.0)
	_tecla(KEY_C, true)
	await avanzar(2)
	_tecla(KEY_C, false)
	await avanzar(2)
	_quitar(g)
	await avanzar(3)


func _cerca_t(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


# ---------------------------------------------------------------------------------------------------------------------
#  Arquero: la flecha rebota
# ---------------------------------------------------------------------------------------------------------------------

## Un arquero quieto a `dist` u de la jugadora (a su izquierda, -x), con 100 de vida; ella ya colocada.
func _arquero(dist: float) -> Combate3D:
	var g: Combate3D = _guerrero("goblin_archer_chibi", CASILLA_ARQ_LEJOS if dist > 8.0 else CASILLA_G, true)
	if g == null or not g.arquero:
		_ok("hay un arquero", false)
		_quitar(g)
		return null
	g.health = 100.0
	g.vida_max = 100.0
	_poner(Vector3(g.global_position.x - dist, g.global_position.y, g.global_position.z))
	g.estado = "persigue"
	g.objetivo = _j
	return g


func _caso_flecha_rebota() -> void:
	await _reset()
	var g: Combate3D = _arquero(6.0)
	if g == null:
		return
	await avanzar(3)
	await _alzar()
	await avanzar_s(0.45)                           # fuera de la ventana perfecta
	var v0: float = _j.vida
	var a0: float = _gd.aguante
	var t0: float = reloj.t
	var hp0: float = g.health
	g._soltar_flecha()
	await avanzar_s(1.0)
	var t: float = reloj.t - t0
	var gasto: float = a0 - _gd.aguante
	var sost: float = Guardia.GASTO_SOSTENER * t
	_ok("5b la flecha NO hace daño con la guardia (vida %.1f → %.1f)" % [v0, _j.vida], _j.vida == v0)
	_ok("5b la guardia la para (paradas %d) y la flecha cuesta su daño (%.1f de aguante; %.1f del sostener en %.2f s; esperado %.0f)" % [_gd.paradas, gasto, sost, t, Combate3D.DANO_FLECHA],
		_gd.paradas == 1 and absf((gasto - sost) - Combate3D.DANO_FLECHA) < 0.6)
	var ev: Array = eventos("flecha_contacto")
	var acc: String = String((ev[ev.size() - 1] as Dictionary).get("accion", "")) if not ev.is_empty() else ""
	_ok("5b el contacto de la flecha es «rebota» (acción: «%s»)" % acc, acc == "rebota")
	_ok("5b el arquero no sufre nada (vida %.1f)" % g.health, g.health == hp0)
	_ok("5b sin perfecta (no hay devolución)", _gd.perfectas == 0 and _gd.devueltas == 0)
	await _bajar()
	_quitar(g)
	await avanzar(3)
	# control: sin guardia, la misma flecha SÍ da
	await _reset()
	var g2: Combate3D = _arquero(6.0)
	if g2 == null:
		return
	await avanzar(3)
	var vc: float = _j.vida
	g2._soltar_flecha()
	await avanzar_s(1.0)
	_ok("5b control: sin guardia la flecha da %.1f de daño" % (vc - _j.vida), vc - _j.vida > 0.0)
	_medidas["daño de la flecha sin guardia"] = snappedf(vc - _j.vida, 0.01)
	_quitar(g2)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  Perfecta
# ---------------------------------------------------------------------------------------------------------------------

func _caso_perfecta_cuerpo() -> void:
	await _reset()
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G, true)
	if g == null:
		_ok("6 hay guerrero", false)
		return
	await avanzar_s(1.0)                            # guardia baja más de ENFRIA_PERFECTA s
	_poner(g.global_position + Vector3(-1.0, 0.0, 0.0))
	_j.tinta.actual = 5.0
	await _alzar()
	var v0: float = _j.vida
	var a0: float = _gd.aguante
	var tinta0: float = _j.tinta.actual
	var perf0: int = _n("guardia_perfecta")
	var pos0: Vector3 = g.position
	_ok("6 recién levantada con ventana perfecta (t_arriba %.3f s)" % _gd.t_arriba, _gd.levantada and _gd.perfecta_lista and _gd.t_arriba <= Guardia.VENTANA_PERFECTA)
	_golpe(g)
	_ok("6 perfecta: el golpe no hace daño (vida intacta)", _j.vida == v0)
	_ok("6 perfecta: NO gasta aguante (%.2f → %.2f)" % [a0, _gd.aguante], absf(_gd.aguante - a0) < 0.001)
	_ok("6 contada como perfecta (perfectas %d)" % _gd.perfectas, _gd.perfectas == 1)
	_ok("6 da +%.0f de tinta (%.1f → %.1f)" % [Guardia.TINTA_PERFECTA, tinta0, _j.tinta.actual], absf((_j.tinta.actual - tinta0) - Guardia.TINTA_PERFECTA) < 0.01)
	_ok("6 el que pega queda aturdido %.1f s (stun_timer %.2f)" % [Guardia.ATURDE_PERFECTA, g.stun_timer], absf(g.stun_timer - Guardia.ATURDE_PERFECTA) < 0.05)
	_ok("6 y recibe empuje (_empuje %.2f)" % g._empuje.length(), g._empuje.length() > 0.1)
	await avanzar(2)
	_ok("6 el diario anota guardia_perfecta", _n("guardia_perfecta") == perf0 + 1)
	# una sola perfecta por levantamiento: otro golpe inmediato es una parada normal
	_j._t_inv = 0.0
	g.stun_timer = 0.0
	var a1: float = _gd.aguante
	var t_arriba: float = _gd.t_arriba
	_golpe(g)
	_ok("6 solo UNA perfecta por levantamiento: el segundo golpe (t_arriba %.2f) gasta aguante (−%.1f)" % [t_arriba, a1 - _gd.aguante], _gd.perfectas == 1 and _gd.paradas == 2 and (a1 - _gd.aguante) > Combate3D.DANO_GOLPE - 0.01)
	await _bajar()
	# machacar el botón: bajar y volver a levantar antes de ENFRIA_PERFECTA s no da ventana
	await avanzar_s(0.2)
	await _alzar()
	_ok("6 re-levantada a los 0,2 s de bajarla: sin ventana perfecta (%s)" % str(_gd.perfecta_lista), _gd.levantada and not _gd.perfecta_lista)
	var a2: float = _gd.aguante
	var perf1: int = _gd.perfectas
	_golpe(g)
	_ok("6 y el golpe inmediato es parada normal (aguante −%.1f, perfectas %d)" % [a2 - _gd.aguante, _gd.perfectas], _gd.perfectas == perf1 and (a2 - _gd.aguante) > Combate3D.DANO_GOLPE - 0.01)
	await _bajar()
	_quitar(g)
	await avanzar(3)


func _caso_perfecta_flecha() -> void:
	await _reset()
	var g: Combate3D = _arquero(6.0)
	if g == null:
		return
	await avanzar_s(1.0)
	var v0: float = _j.vida
	var hp0: float = g.health
	var perf0: int = _n("guardia_perfecta")
	var dev0: int = _n("guardia_devuelve")
	g._soltar_flecha()
	var t0: float = reloj.t
	while reloj.t - t0 < 0.2:                        # la flecha llega al borde de la cúpula a ≈ 0,33 s: se levanta a ≈ 0,2 s (llega ≈ 0,1 s después)
		await avanzar(1)
	await _alzar()
	var t_alzar: float = reloj.t - t0
	await avanzar_s(1.5)
	await avanzar(2)
	var sost: float = Guardia.GASTO_SOSTENER * _gd.t_arriba
	_ok("6b la flecha, perfecta: no hace daño a la jugadora (vida %.1f → %.1f)" % [v0, _j.vida], _j.vida == v0)
	_ok("6b es perfecta (perfectas %d; levantada a los %.2f s del disparo)" % [_gd.perfectas, t_alzar], _gd.perfectas == 1 and _n("guardia_perfecta") == perf0 + 1)
	_ok("6b no cuesta aguante (aguante %.2f; solo el sostener %.2f)" % [_gd.aguante, sost], absf((Guardia.AGUANTE_MAX - _gd.aguante) - sost) < 0.6)
	_ok("6b la flecha VUELVE al arquero y le hace daño (vida %.1f → %.1f; −%.1f)" % [hp0, g.health, hp0 - g.health], _gd.devueltas == 1 and g.health < hp0 and _n("guardia_devuelve") == dev0 + 1)
	_medidas["daño de la flecha devuelta"] = snappedf(hp0 - g.health, 0.01)
	await _bajar()
	_quitar(g)
	await avanzar(3)


func _caso_no_perfecta() -> void:
	# melee: levantada 0,4 s antes del golpe → no es perfecta
	await _reset()
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G, true)
	if g == null:
		return
	await avanzar_s(1.0)
	_poner(g.global_position + Vector3(-1.0, 0.0, 0.0))
	await _alzar()
	await avanzar_s(0.4)
	var a0: float = _gd.aguante
	var v0: float = _j.vida
	_golpe(g)
	_ok("6c levantada 0,4 s antes del golpe NO es perfecta: gasta aguante (−%.1f) y no aturde (stun %.2f)" % [a0 - _gd.aguante, g.stun_timer],
		_gd.perfectas == 0 and _gd.paradas == 1 and absf((a0 - _gd.aguante) - Combate3D.DANO_GOLPE) < 0.01 and g.stun_timer <= 0.001 and _j.vida == v0)
	await _bajar()
	_quitar(g)
	await avanzar(3)
	# flecha: archer a 12 u, levantada ≈ 0,4 s antes de que llegue
	await _reset()
	var a: Combate3D = _arquero(12.0)
	if a == null:
		return
	await avanzar_s(1.0)
	var hp0: float = a.health
	a._soltar_flecha()
	var t0: float = reloj.t
	while reloj.t - t0 < 0.3:                        # llega al borde de la cúpula a ≈ 0,76 s
		await avanzar(1)
	await _alzar()
	await avanzar_s(1.2)
	_ok("6c flecha que llega ≈ 0,45 s después de levantarla: parada normal, sin devolución (perfectas %d, paradas %d, devueltas %d, arquero %.1f)" % [_gd.perfectas, _gd.paradas, _gd.devueltas, a.health],
		_gd.perfectas == 0 and _gd.paradas == 1 and _gd.devueltas == 0 and a.health == hp0)
	await _bajar()
	_quitar(a)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  Imparable
# ---------------------------------------------------------------------------------------------------------------------

func _caso_imparable() -> void:
	await _reset()
	var g: Golem3D = Golem3D.invocar_golem(maqueta as Node3D, Terreno3D.centro_de(CASILLA_G, Terreno3D.y_pies(CASILLA_G)), _j, lanzador)
	if g == null:
		_aviso("7 no se pudo crear el gólem: caso imparable saltado")
		return
	g.quieto = false
	g.health = 1.0e6
	g.vida_max = 1.0e6
	await avanzar(2)
	var junto: Vector3 = g.global_position + Vector3(-1.3, 0.0, 0.0)
	_poner(junto)
	await _alzar()
	var v0: float = _j.vida
	var atr0: int = _n("guardia_atravesada")
	var morado: bool = false
	var visto: bool = false
	var t0: float = reloj.t
	var a_antes: float = _gd.aguante
	while reloj.t - t0 < 6.0 and _j.vida == v0:
		_poner(junto)
		if _gd.levantada:
			a_antes = _gd.aguante
		await avanzar(1)
		if not visto and g._aviso != null and is_instance_valid(g._aviso):
			visto = true
			morado = g._aviso.imparable
	_ok("7 el gólem enseña su aviso y es MORADO (imparable)", visto and morado)
	_ok("7 el mazazo ATRAVIESA la guardia: hace daño (−%.1f de vida; DANO %.0f)" % [v0 - _j.vida, Golem3D.DANO], _j.vida < v0)
	_ok("7 y no se contó como parada (paradas %d, atravesadas %d)" % [_gd.paradas, _gd.atravesadas], _gd.paradas == 0 and _gd.atravesadas == 1)
	_ok("7 sin gastar aguante por el golpe (aguante antes %.1f, ahora %.1f: solo el sostener)" % [a_antes, _gd.aguante], _gd.aguante >= a_antes - Guardia.GASTO_SOSTENER * 0.2)
	await avanzar(2)
	_ok("7 el diario anota guardia_atravesada", _n("guardia_atravesada") == atr0 + 1)
	_ok("7 y la guardia baja al ser atravesada", not _gd.levantada)
	_bajar_golem(g)
	await _bajar()
	await avanzar(3)
	# la misma llamada directa
	await _reset()
	await _alzar()
	await avanzar_s(0.5)
	var v1: float = _j.vida
	var a1: float = _gd.aguante
	_j.recibir_dano(25.0, Vector3.ZERO, true)
	_ok("7 `recibir_dano(c, desde, true)` con la guardia levantada hace daño (−%.1f) y no gasta aguante (%.1f → %.1f)" % [v1 - _j.vida, a1, _gd.aguante], _j.vida < v1 and absf(_gd.aguante - a1) < 0.001)
	await _bajar()


func _bajar_golem(g: Golem3D) -> void:
	if g != null and is_instance_valid(g):
		g.quieto = true
		g._quitar_aviso()
		g.retirar()


func _caso_aviso_guerrero_real() -> void:
	await _reset()
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G)
	if g == null:
		_ok("7b hay guerrero", false)
		return
	var junto: Vector3 = g.global_position + Vector3(-Combate3D.RANGO_ATAQUE * 0.7, 0.0, 0.0)
	_poner(junto)
	g.estado = "persigue"
	g.objetivo = _j
	await _alzar()
	var v0: float = _j.vida
	var visto: bool = false
	var imparable: bool = true
	var t0: float = reloj.t
	while reloj.t - t0 < 5.0 and _gd.paradas == 0 and _gd.rotas == 0:
		_poner(junto)
		await avanzar(1)
		if not visto and g._aviso != null and is_instance_valid(g._aviso):
			visto = true
			imparable = g._aviso.imparable
	_ok("7b el aviso del guerrero es ROJO (no imparable): visto %s, imparable %s" % [str(visto), str(imparable)], visto and not imparable)
	_ok("7b su golpe REAL (por el camino de la IA) lo para la guardia: vida intacta (%.1f), paradas %d, a los %.2f s" % [_j.vida, _gd.paradas, reloj.t - t0], _j.vida == v0 and _gd.paradas >= 1)
	await _bajar()
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  ACTIVA = false
# ---------------------------------------------------------------------------------------------------------------------

func _caso_desactivada() -> void:
	await _reset()
	# con la guardia activa, el daño de referencia sin guardia (guerrero y flecha)
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G, true)
	if g == null:
		return
	await avanzar(2)
	var v0: float = _j.vida
	_golpe(g)
	var ref_melee: float = v0 - _j.vida
	await avanzar_s(1.0)
	await _reset()
	Guardia.ACTIVA = false
	await avanzar(2)
	await _alzar()
	await avanzar(3)
	_ok("8 con ACTIVA = false, C no levanta la guardia ni hay cúpula", not _gd.levantada and _cupula() == null and not _j.guardia_alzada())
	_ok("8 y se puede lanzar y golpear como antes", _j.puede_lanzar() and _j.puede_golpear_cuerpo())
	var v1: float = _j.vida
	_golpe(g)
	_ok("8 el golpe del guerrero entra entero: −%.1f (igual que sin guardia, −%.1f)" % [v1 - _j.vida, ref_melee], absf((v1 - _j.vida) - ref_melee) < 0.001 and ref_melee > 0.0)
	_j._t_inv = 0.0
	_j.recibir_dano(10.0, g.position)
	_ok("8 y recibir_dano normal entra", _j.vida < v1 - ref_melee)
	await _bajar()
	_quitar(g)
	await avanzar(3)
	# flecha
	await _reset()
	Guardia.ACTIVA = false
	var a: Combate3D = _arquero(6.0)
	if a == null:
		Guardia.ACTIVA = true
		return
	await avanzar(2)
	await _alzar()
	var va: float = _j.vida
	a._soltar_flecha()
	await avanzar_s(1.0)
	_ok("8 la flecha entra con ACTIVA = false (−%.1f) y no hay paradas (%d)" % [va - _j.vida, _gd.paradas], _j.vida < va and _gd.paradas == 0)
	await _bajar()
	_quitar(a)
	Guardia.ACTIVA = true
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  Clic derecho
# ---------------------------------------------------------------------------------------------------------------------

## Prepara un hechizo (fuego + flecha) y entra en el modo de apuntar por el camino de verdad (`cast_page`).
func _entrar_apuntar() -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	lanzador.cast_page(0)
	await avanzar(3)


func _caso_raton() -> void:
	Repertoire.activate_all()
	await _reset()
	await avanzar_s(0.8)
	_raton(true)
	await avanzar(2)
	_ok("9 el clic derecho levanta la guardia", _gd.levantada)
	_raton(false)
	await avanzar(3)
	_ok("9 y al soltarlo baja", not _gd.levantada)
	await avanzar_s(0.8)
	# modo de apuntar: el clic derecho CANCELA el apuntado y no levanta la guardia en esa pulsación
	await _entrar_apuntar()
	_ok("9 (preparación) en el modo de apuntar", lanzador.modo_lanzar)
	_raton(true)
	await avanzar(3)
	_ok("9 el clic derecho en el modo de apuntar lo CANCELA", not lanzador.modo_lanzar)
	_ok("9 y NO levanta la guardia en esa misma pulsación", not _gd.levantada)
	await avanzar_s(0.5)
	_ok("9 ni siquiera manteniéndolo pulsado", not _gd.levantada)
	_raton(false)
	await avanzar(3)
	_raton(true)
	await avanzar(2)
	_ok("9 soltarlo y volver a pulsar sí la levanta", _gd.levantada)
	_raton(false)
	await avanzar(3)
	# C estando en el modo de apuntar tampoco la levanta
	await _entrar_apuntar()
	_tecla(KEY_C, true)
	await avanzar(3)
	_ok("9 con el modo de apuntar abierto C no levanta la guardia", not _gd.levantada and lanzador.modo_lanzar)
	_tecla(KEY_C, false)
	lanzador._cancelar_modo()
	Engine.time_scale = 1.0
	await avanzar(4)


# ---------------------------------------------------------------------------------------------------------------------
#  Bloqueos: no se levanta tambaleándose, bloqueada...
# ---------------------------------------------------------------------------------------------------------------------

func _caso_bloqueos() -> void:
	await _reset()
	await avanzar_s(0.8)
	_j._t_golpe = 0.4
	_tecla(KEY_C, true)
	await avanzar(2)
	_ok("10 no se levanta tambaleándose (_t_golpe)", not _gd.levantada)
	_tecla(KEY_C, false)
	_j._t_golpe = 0.0
	await avanzar(3)
	_j.bloqueado = true
	_tecla(KEY_C, true)
	await avanzar(3)
	_ok("10 no se levanta con el juego bloqueado (libro abierto, diálogo...)", not _gd.levantada)
	_j.bloqueado = false
	_tecla(KEY_C, false)
	await avanzar(3)
	# muerte: reinicia
	await _alzar()
	_gd.aguante = 10.0
	_j.vida = 1.0e6
	_gd.reiniciar()
	_ok("10 `reiniciar()` (al morir) deja la guardia baja y el aguante lleno", not _gd.levantada and _gd.aguante == Guardia.AGUANTE_MAX)
	await _bajar()


# ---------------------------------------------------------------------------------------------------------------------
#  11 · infusión con objetos (5/12): G con la guardia levantada gasta un lanzable y le da su propiedad 8 s
# ---------------------------------------------------------------------------------------------------------------------

## Mochila y rueda con `n` unidades de `id`, elegido en el hueco 0 (y nada más).
func _dar(id: String, n: int) -> void:
	var e: Estado = Estado.i()
	for item in e.items.keys():
		if item not in Estado.GEMAS:
			e.items.erase(item)
	e.rueda = ["", "", "", "", "", ""]
	e.rueda_vistos = []
	if id != "":
		e.agregar(id, n)
		e.poner_en_rueda(id, 0)
	e.elegir_hueco(0)


func _lanzables_vivos() -> int:
	return maqueta.find_children("*", "Lanzable3D", true, false).size()


## Pulsa G de verdad (acción `lanzar_objeto`) y espera a que la procese.
func _pulsar_g() -> void:
	_tecla(KEY_G, true)
	await avanzar(2)
	_tecla(KEY_G, false)
	await avanzar(1)


## Levanta la guardia (fuera de la ventana perfecta), infunde `id` con G y devuelve al guerrero quieto ya colocado junto a la jugadora.
func _infundido(id: String) -> Combate3D:
	await _reset()
	var g: Combate3D = _guerrero("goblin_warrior_chibi", CASILLA_G, true)
	await avanzar(2)
	_poner(g.global_position + Vector3(-1.0, 0.0, 0.0))
	_dar(id, 2)
	await _alzar()
	await avanzar_s(0.5)
	await _pulsar_g()
	return g


func _caso_infusion() -> void:
	# control: con la guardia BAJA, G lanza como siempre (gasta una y crea el proyectil; no infunde)
	await _reset()
	_dar("tarro_baba", 3)
	var viv0: int = _lanzables_vivos()
	await _pulsar_g()
	_ok("11 control: con la guardia baja G lanza (quedan %d de 3, proyectiles +%d) y no infunde" % [Estado.i().cuenta("tarro_baba"), _lanzables_vivos() - viv0], Estado.i().cuenta("tarro_baba") == 2 and _lanzables_vivos() > viv0 and _gd.infusion == "")
	await avanzar_s(1.5)
	# Hasta recibir la recompensa tampoco se puede gastar el lanzable con G.
	await _alzar()
	var antes_gema := Estado.i().cuenta("tarro_baba")
	_ok("11 engarce vacío conserva el tarro", _gd.levantada and not _gd.infundir("tarro_baba") and Estado.i().cuenta("tarro_baba")==antes_gema)
	await _bajar()
	for gema in Estado.GEMAS:
		Estado.i().agregar(gema)
	# la infusión de cada objeto
	var tabla: Array = [["tarro_baba", "pegajosa"], ["bomba_resina", "ardiente"], ["odre_rocio", "humeda"], ["bomba_humo", "velada"]]
	for par in tabla:
		var id: String = par[0]
		var ef: String = par[1]
		var inf0: int = _n("guardia_infusion")
		var viv: int = _lanzables_vivos()
		var g: Combate3D = await _infundido(id)
		if g == null:
			_ok("11 hay guerrero", false)
			return
		_ok("11 %s: G con la guardia levantada consume 1 (quedan %d de 2) y NO lanza nada" % [id, Estado.i().cuenta(id)], Estado.i().cuenta(id) == 1 and _lanzables_vivos() == viv)
		_ok("11 %s: la guardia queda %s %.1f s (INFUSION_S %.0f)" % [id, _gd.infusion, _gd.t_infusion, Guardia.INFUSION_S], _gd.infusion == ef and _gd.t_infusion > Guardia.INFUSION_S - 1.0 and _gd.t_infusion <= Guardia.INFUSION_S)
		var evs: Array = eventos("guardia_infusion")
		var ult: Dictionary = (evs[evs.size() - 1] as Dictionary) if not evs.is_empty() else {}
		_ok("11 %s: el diario anota guardia_infusion {objeto, efecto}" % id, evs.size() == inf0 + 1 and String(ult.get("objeto", "")) == id and String(ult.get("efecto", "")) == ef, str(ult))
		_ok("11 %s: HUD, la barrita se ve con la infusión y el color es el de la tabla" % id, _gd.visible_hud() and _gd.color_infusion() == (Guardia.INFUSIONES[id]["color"] as Color))
		var act0: int = _gd.efectos_infusion
		_golpe(g)
		await avanzar(2)
		match ef:
			"pegajosa":
				_ok("11 pegajosa: quien pega queda ralentizado %.1f s (lento %.2f)" % [Guardia.LENTO_S, g.lento], g.lento >= Guardia.LENTO_S - 0.05)
			"ardiente":
				_ok("11 ardiente: quien pega queda quemado (quemando %.2f; QUEMA_S %.1f)" % [g.quemando, Guardia.QUEMA_S], g.esta_ardiendo() and g.quemando >= Guardia.QUEMA_S - 0.05)
			"humeda":
				_ok("11 húmeda: quien pega queda mojado %.1f s (mojado %.2f)" % [Guardia.HUMEDO_S, g.mojado], g.mojado >= Guardia.HUMEDO_S - 0.05)
			"velada":
				_ok("11 velada: al parar el golpe el guerrero pierde de vista a la jugadora %.1f s (cegado %.2f)" % [Guardia.VELO_S, g.cegado], g.cegado >= Guardia.VELO_S - 0.05)
				_ok("11 velada: suelta una nube de humo visible", _j.mundo != null and (_j.mundo as Node).get_node_or_null("HumoGuardia") != null)
		_ok("11 %s: el golpe sigue parado (vida intacta, 1 parada, 1 acción de la infusión)" % id, _j.vida == 1.0e6 and _gd.paradas == 1 and _gd.efectos_infusion == act0 + 1, "paradas %d · acciones %d (antes %d)" % [_gd.paradas, _gd.efectos_infusion, act0])
		_quitar(g)
		await _bajar()
	# dura 8 s, también con la guardia baja y al volver a subirla
	var g2: Combate3D = await _infundido("tarro_baba")
	_quitar(g2)
	await _bajar()
	await avanzar_s(2.0)
	_ok("11 sigue aunque se baje la guardia (%.1f s de %.0f)" % [_gd.t_infusion, Guardia.INFUSION_S], _gd.infusion == "pegajosa" and absf(_gd.t_infusion - (Guardia.INFUSION_S - 2.5)) < 0.8)
	await _alzar()
	_ok("11 y al volver a subirla (la cúpula sigue con ella)", _gd.levantada and _gd.infusion == "pegajosa")
	var tv: float = _gd.t_infusion
	await avanzar_s(tv - 0.5)
	_ok("11 a %.1f s de acabar sigue puesta" % 0.5, _gd.infusion == "pegajosa")
	await avanzar_s(1.0)
	_ok("11 pasados INFUSION_S s se acaba sola y el HUD deja de pintarla", _gd.infusion == "" and _gd.t_infusion == 0.0)
	await _bajar()
	# una sola a la vez: la nueva sustituye
	await _reset()
	_dar("tarro_baba", 1)
	Estado.i().agregar("bomba_resina", 1)
	Estado.i().poner_en_rueda("bomba_resina", 1)
	await _alzar()
	await avanzar_s(0.3)
	await _pulsar_g()
	await avanzar_s(2.0)
	var t_a: float = _gd.t_infusion                  # ≈ 5,9 s: la baba lleva 2 s puesta
	Estado.i().elegir_hueco(1)
	await _pulsar_g()
	_ok("11 una sola a la vez: la nueva (ardiente) sustituye a la vieja y reinicia los %.0f s (%.1f → %.1f)" % [Guardia.INFUSION_S, t_a, _gd.t_infusion], _gd.infusion == "ardiente" and _gd.t_infusion > t_a + 1.5)
	_ok("11 y gasta las dos (baba 0, resina 0)", Estado.i().cuenta("tarro_baba") == 0 and Estado.i().cuenta("bomba_resina") == 0)
	# un objeto sin infusión no se consume; sin unidades, nada
	await _reset()
	var luz: String = "bulbo_luz"           ## un lanzable que NO está en Guardia.INFUSIONES
	_ok("11 %s es un lanzable sin infusión" % luz, Objetos.es_lanzable(luz) and not Guardia.INFUSIONES.has(luz))
	_dar(luz, 2)
	await _alzar()
	await avanzar_s(0.3)
	var viv2: int = _lanzables_vivos()
	await _pulsar_g()
	_ok("11 un lanzable sin infusión (%s) NO se consume ni se lanza (quedan %d de 2)" % [luz, Estado.i().cuenta(luz)], Estado.i().cuenta(luz) == 2 and _gd.infusion == "" and _lanzables_vivos() == viv2)
	await _bajar()
	await _reset()
	_dar("", 0)
	await _alzar()
	await avanzar_s(0.3)
	await _pulsar_g()
	_ok("11 sin nada elegido en la rueda, G no hace nada", _gd.infusion == "")
	_dar("tarro_baba", 1)
	Estado.i().quitar("tarro_baba")
	await _pulsar_g()
	_ok("11 sin unidades (la rueda lo recuerda pero no quedan) no infunde ni falla", _gd.infusion == "" and Estado.i().cuenta("tarro_baba") == 0)
	await _bajar()
	# al romperse la guardia o morir
	await _reset()
	_dar("bomba_humo", 1)
	await _alzar()
	await avanzar_s(0.3)
	await _pulsar_g()
	_ok("11 (preparación) infundida de humo", _gd.infusion == "velada")
	_gd.reiniciar()
	_ok("11 `reiniciar()` (al morir) quita la infusión", _gd.infusion == "" and _gd.t_infusion == 0.0)
	await _bajar()


# ---------------------------------------------------------------------------------------------------------------------
#  12 · infusión y flechas (7/12): resina = la flecha rebota ARDIENDO y prende al caer; odre = la flecha ardiendo se APAGA en vapor
# ---------------------------------------------------------------------------------------------------------------------

## La flecha que acaba de soltar `g` (la última del mundo que sigue volando).
func _flecha_de(g: Combate3D) -> Node3D:
	var ult: Node3D = null
	for n in (g.mundo as Node).get_children():
		if n is Node3D and n.has_meta("flecha_goblin") and not n.has_meta("parada") and not n.has_meta("vuelta"):
			ult = n as Node3D
	return ult


## Un arquero a 6 u dispara a la jugadora con la guardia alzada (fuera de la ventana perfecta) e infundida con `id` ("" = sin infusión). `arde` = la flecha sale ardiendo (como si cruzara un brasero:
## `Combate3D._encender_flecha`). `setos` = al pararla se ponen dos setos inflamables en los dos sitios donde puede caer el rebote (Contacto._detener elige el lado al azar).
func _flecha_contra_guardia(id: String, arde: bool, setos: bool) -> Dictionary:
	var res: Dictionary = {"ok": false, "inf": "", "visto": false, "acc": "", "ardiendo_al_parar": false, "vapor": false, "vida_intacta": false, "setos_ardiendo": 0, "paradas": 0,
		"flechas_ardiendo": 0, "apagados": 0, "prendidos": 0}
	await _reset()
	var g: Combate3D = _arquero(6.0)
	if g == null:
		return res
	await avanzar(3)
	if id != "":
		_dar(id, 1)
	await _alzar()
	await avanzar_s(0.5)
	if id != "":
		await _pulsar_g()
	res["inf"] = _gd.infusion
	var v0: float = _j.vida
	var fa0: int = _gd.flechas_ardiendo
	var ap0: int = _gd.apagados
	var pr0: int = _gd.prendidos_caida
	g._soltar_flecha()
	var f: Node3D = _flecha_de(g)
	if f == null:
		_quitar(g)
		return res
	res["ok"] = true
	if arde:
		g._encender_flecha(f)
	var puestos: Array = []
	var t0: float = reloj.t
	while reloj.t - t0 < 2.0:
		await avanzar(1)
		if not is_instance_valid(f):
			break
		if f.has_meta("parada"):
			res["visto"] = true
			res["acc"] = String(f.get_meta("contacto", ""))
			res["ardiendo_al_parar"] = f.has_meta("ardiendo")
			res["vapor"] = (_j.mundo as Node).find_child("VaporReaccion", false, false) != null
			if setos:
				var ida: Vector3 = _j.global_position - g.global_position
				ida.y = 0.0
				ida = ida.normalized()
				var lado: Vector3 = Vector3(-ida.z, 0.0, ida.x)
				var fx: Vfx3D = maqueta.get("_fx") as Vfx3D
				for s in [-1.0, 1.0]:
					var q: Vector3 = f.global_position + (-ida * 0.5 + lado * s).normalized() * 1.1
					var c: Vector2i = Terreno3D.celda_de(q)
					var seto := Reactivo3D.new()
					seto.name = "SetoPruebaCaida"
					seto.preparar("seto", c, "", fx, null)
					seto.position = Vector3(q.x, Terreno3D.y_pies(c), q.z)
					maqueta.add_child(seto)
					puestos.append(seto)
			break
	# La flecha que se ve rebotar: con la guardia ardiente es una copia (meta «rebote»); ¿llega al suelo ardiendo?
	var y0: float = f.global_position.y if is_instance_valid(f) else 0.0
	var reb: Node3D = (f.get_meta("rebote") as Node3D) if (is_instance_valid(f) and f.has_meta("rebote")) else null
	res["copia"] = reb != null and is_instance_valid(reb) and reb.visible and not f.visible
	res["copia_ardiendo"] = reb != null and is_instance_valid(reb) and reb.has_meta("ardiendo")
	await avanzar_s(Contacto.T_CAIDA + 0.1)
	res["copia_en_suelo"] = reb != null and is_instance_valid(reb) and reb.global_position.y < y0 - 0.3 and reb.has_meta("ardiendo")
	await avanzar_s(0.7)
	for s in puestos:
		if is_instance_valid(s) and (s as Reactivo3D).estado == Reactivo3D.EstadoObj.ARDIENDO:
			res["setos_ardiendo"] = int(res["setos_ardiendo"]) + 1
	res["vida_intacta"] = _j.vida == v0
	res["paradas"] = _gd.paradas
	res["flechas_ardiendo"] = _gd.flechas_ardiendo - fa0
	res["apagados"] = _gd.apagados - ap0
	res["prendidos"] = _gd.prendidos_caida - pr0
	for s in puestos:
		if is_instance_valid(s):
			(s as Node).queue_free()
	await _bajar()
	_quitar(g)
	await avanzar(3)
	return res


func _caso_infusion_flechas() -> void:
	# 12a · resina: la flecha que rebota sale ARDIENDO y prende lo inflamable donde cae
	var a: Dictionary = await _flecha_contra_guardia("bomba_resina", false, true)
	_ok("12a (preparación) guardia ardiente y flecha disparada", bool(a["ok"]) and String(a["inf"]) == "ardiente", str(a))
	_ok("12a resina: la flecha rebota (contacto «%s») sin daño y la guardia la cuenta como parada" % String(a["acc"]), bool(a["visto"]) and String(a["acc"]) == "rebota" and bool(a["vida_intacta"]) and int(a["paradas"]) == 1, str(a))
	_ok("12a resina: la flecha rebotada sale ARDIENDO (marca «ardiendo»; flechas_ardiendo +%d)" % int(a["flechas_ardiendo"]), bool(a["ardiendo_al_parar"]) and int(a["flechas_ardiendo"]) == 1 and bool(a.get("copia_ardiendo", false)), str(a))
	_ok("12a resina: la que se ve es la copia que rebota (la original queda oculta) y llega al suelo ardiendo", bool(a.get("copia", false)) and bool(a.get("copia_en_suelo", false)), str(a))
	_ok("12a resina: al caer prende el seto donde cae (%d de 2 setos ardiendo; prendidos +%d)" % [int(a["setos_ardiendo"]), int(a["prendidos"])], int(a["setos_ardiendo"]) >= 1 and int(a["prendidos"]) >= 1, str(a))
	# control: sin infusión la misma flecha rebota apagada y no prende nada
	var a0: Dictionary = await _flecha_contra_guardia("", false, true)
	_ok("12a control: sin infusión rebota SIN arder y no prende los setos (%d ardiendo)" % int(a0["setos_ardiendo"]), bool(a0["visto"]) and String(a0["acc"]) == "rebota" and not bool(a0["ardiendo_al_parar"]) and int(a0["setos_ardiendo"]) == 0 and int(a0["flechas_ardiendo"]) == 0, str(a0))
	# 12b · odre: la flecha ARDIENDO que para se apaga en vapor
	var b: Dictionary = await _flecha_contra_guardia("odre_rocio", true, false)
	_ok("12b (preparación) guardia húmeda y flecha ardiendo disparada", bool(b["ok"]) and String(b["inf"]) == "humeda", str(b))
	_ok("12b odre: la flecha ardiendo se APAGA (contacto «%s», sin la marca «ardiendo»; apagados +%d)" % [String(b["acc"]), int(b["apagados"])], bool(b["visto"]) and String(b["acc"]) == "apaga" and not bool(b["ardiendo_al_parar"]) and int(b["apagados"]) == 1, str(b))
	_ok("12b odre: suelta vapor (VaporReaccion en el mundo) y la jugadora no recibe daño", bool(b["vapor"]) and bool(b["vida_intacta"]) and int(b["paradas"]) == 1, str(b))
	# control: sin infusión la flecha ardiendo rebota y sigue ardiendo, sin vapor
	var b0: Dictionary = await _flecha_contra_guardia("", true, false)
	_ok("12b control: sin infusión la flecha ardiendo rebota y SIGUE ardiendo, sin vapor", bool(b0["visto"]) and String(b0["acc"]) == "rebota" and bool(b0["ardiendo_al_parar"]) and not bool(b0["vapor"]) and int(b0["apagados"]) == 0, str(b0))
	# el odre no apaga lo que no arde: una flecha normal rebota como siempre
	var b1: Dictionary = await _flecha_contra_guardia("odre_rocio", false, false)
	_ok("12b odre con una flecha normal: rebota como siempre (no hay nada que apagar)", bool(b1["visto"]) and String(b1["acc"]) == "rebota" and int(b1["apagados"]) == 0, str(b1))
