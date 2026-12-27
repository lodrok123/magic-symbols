extends "res://herramientas/escenario_base.gd"
## 6/12 · REVISIÓN SFX DE PABLO, COMBATE Y JUGADORA (audio/integracion_revision_sfx_2026-12-06.json). Sobre la ArenaCombate (jugadora, goblins y chamán de verdad), sin ventana.
## Llama a las funciones del juego directamente (sin teclas) y mira con `Sfx.REGISTRAR` qué suena y cuántas veces:
##   R01  debilidad: sin «ping_debil»; el MISMO impacto del elemento suena +DB_IMPACTO_DEBIL dB (una voz), y solo en el fotograma del acierto. También de punta a punta: flecha de fuego a un goblin débil al fuego.
##   S19  sin la capa común «lanzar_salida» al disparar (vuelve con CAPA_SALIDA_COMUN).
##   S23  sin la capa rítmica «combate_loop» (vuelve con CAPA_COMBATE_LOOP).
##   R03/R04/R05  aviso por familia: goblin con arma «aviso_arma» (desde él), arquero «aviso_arco», chamán «aviso_naturaleza», magia eléctrica declarada «aviso_rayo»; ninguno suma «aviso_ataque».
##   R02  esquiva perfecta «esquiva_perfecta» (no «sello_ok»).
##   P06/P07  «veneno_entra» solo de sana a envenenada (no por pila ni por más veneno); «veneno_lavado» una vez cuando el lavado quita algo.
##   P01/P03/P04/P05 guardia: sube/baja una vez; perfecta una voz (sin «sello_ok» ni «escudo_golpe»); rota una voz (sin «escudo_roto» ni «aturdido» ni «guardia_baja»);
##        el golpe parado normal sigue con «escudo_golpe» (P02); «infusion_fin» solo al caducar (no al morir ni reiniciar).
##   S06/N12/N11 chamán: ritual de barrera «chaman_barrera» (no «escudo_golpe»), de curar «chaman_cura» una vez; la flecha de veneno «veneno_flecha_sale» al salir.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sfx_revision_combate.gd

const CASILLA_G := Vector2i(14, 11)
var _j: Jugador3D = null
var _gd: Guardia = null


func _limpio() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Sfx3D._ultima.clear()


func _v(k: String) -> int:
	return Sfx.veces(k)


func _enemigo(id: String, c: Vector2i, debil: String = "") -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_" + id, "nombre": id,
		"debil": debil, "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, jugador as Jugador3D, lanzador)
	if g != null:
		g.health = 1.0e6
		g.vida_max = 1.0e6
		g.set_physics_process(false)
		g.set_process(false)
	return g


func _quitar(g: Node) -> void:
	if g is Combate3D and is_instance_valid(g):
		(g as Combate3D)._quitar_aviso()
		(g as Combate3D).retirar()


## El último reproductor 3D que suena con el primer archivo de `clave` (o null).
func _reproductor(clave: String) -> AudioStreamPlayer3D:
	var archivo: String = String(Sfx.archivos_de(Sfx.CATALOGO[clave])[0])
	var r: AudioStreamPlayer3D = null
	for n in root.find_children("*", "AudioStreamPlayer3D", true, false):
		var p: AudioStreamPlayer3D = n as AudioStreamPlayer3D
		if p.stream != null and p.stream.resource_path.get_file() == archivo:
			r = p
	return r


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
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
	_ok("0 la jugadora tiene guardia", _gd != null)
	Sfx.REGISTRAR = true
	for k in ["aviso_arma", "aviso_arco", "aviso_naturaleza", "aviso_rayo", "guardia_sube", "guardia_baja", "guardia_perfecta", "guardia_rota", "infusion_fin", "veneno_entra", "veneno_lavado"]:
		_ok("0 «%s» está en Sfx.CATALOGO y su audio carga" % k, Sfx.CATALOGO.has(k) and load(Sfx.CARPETA + String(Sfx.archivos_de(Sfx.CATALOGO[k])[0])) != null)
	for k in ["esquiva_perfecta", "chaman_barrera", "chaman_cura", "veneno_flecha_sale"]:
		_ok("0 «%s» está en Sfx3D.CATALOGO y su audio carga" % k, Sfx3D.CATALOGO.has(k) and Sfx3D._flujo(String(Sfx.archivos_de(Sfx3D.CATALOGO[k])[0])) != null)
	await _caso_debilidad()
	await _caso_capas()
	await _caso_avisos()
	await _caso_esquiva()
	await _caso_veneno()
	if _gd != null:
		await _caso_guardia()
	await _caso_chaman()
	Sfx.REGISTRAR = false


# ---------------------------------------------------------------------------------------------------------------------
#  R01 · debilidad = el mismo impacto, +3 dB
# ---------------------------------------------------------------------------------------------------------------------

func _caso_debilidad() -> void:
	var g: Combate3D = _enemigo("goblin_warrior_chibi", CASILLA_G, "fuego")
	_ok("R01 el goblin de prueba existe", g != null)
	if g == null:
		return
	var db0: float = Sfx.db_de("fuego_impacto")
	_limpio()
	Sensacion3D.ping_debil(g)
	lanzador._sonar_fase_v2("impacto", "fuego", "", g.global_position)
	_ok("R01 acertar la debilidad ya no suena «ping_debil»", _v("ping_debil") == 0, str(Sfx.CONTEO))
	_ok("R01 suena UN impacto de fuego", _v("fuego_impacto") == 1, str(Sfx.CONTEO))
	var ult: Dictionary = Sfx.ULTIMOS.back() if not Sfx.ULTIMOS.is_empty() else {}
	_ok("R01 el impacto va %+.1f dB sobre su nivel (%.1f → %.1f)" % [Sensacion3D.DB_IMPACTO_DEBIL, db0, float(ult.get("db", 0.0))],
		String(ult.get("nombre", "")) == "fuego_impacto" and is_equal_approx(float(ult.get("db", 0.0)), db0 + Sensacion3D.DB_IMPACTO_DEBIL), str(ult))
	_ok("R01 el ajuste temporal del volumen no se queda puesto", not Sfx.AJUSTES.has("fuego_impacto") and is_equal_approx(Sfx.db_de("fuego_impacto"), db0))
	_limpio()
	lanzador._sonar_fase_v2("impacto", "fuego", "", g.global_position)
	ult = Sfx.ULTIMOS.back() if not Sfx.ULTIMOS.is_empty() else {}
	_ok("R01 la marca se gasta: el impacto siguiente suena a su nivel", _v("fuego_impacto") == 1 and is_equal_approx(float(ult.get("db", 0.0)), db0), str(ult))
	_limpio()
	Sensacion3D.ping_debil(g)
	await avanzar(2)
	lanzador._sonar_fase_v2("impacto", "fuego", "", g.global_position)
	ult = Sfx.ULTIMOS.back() if not Sfx.ULTIMOS.is_empty() else {}
	_ok("R01 una debilidad de otro fotograma no refuerza este impacto", is_equal_approx(float(ult.get("db", 0.0)), db0), str(ult))
	# De punta a punta: una flecha de fuego de verdad contra el goblin débil al fuego.
	var c: Vector2i = CASILLA_G + Vector2i(-1, 0)       # a una casilla: la flecha de fuego del kit llega a ~4,7 u
	colocar_jugador(c)
	await avanzar(3)
	# Las reacciones fuertes (prendido…) suenan «ping_debil» con otro tono (`FeedbackReaccion3D.SONIDO`, otro caso de la revisión, no R01): se apagan aquí, como en prueba_ping_debil.
	var feedback_antes: bool = FeedbackReaccion3D.ACTIVO
	FeedbackReaccion3D.ACTIVO = false
	_limpio()
	var pings0: int = int(Sensacion3D.cuenta["ping_debil"])
	var vida0: float = g.health
	var dir: Vector3 = g.global_position - _j.global_position
	dir.y = 0.0
	var salio: bool = await lanzar("fuego", ["flecha"], dir.normalized())
	var t: float = 0.0
	while t < 3.0 and _v("fuego_impacto") == 0:
		t += await avanzar_s(1.0 / 30.0)
	var impactos: Array = Sfx.ULTIMOS.filter(func(e): return String(e["nombre"]) == "fuego_impacto")
	await avanzar(2)
	FeedbackReaccion3D.ACTIVO = feedback_antes
	_ok("R01 juego: la flecha de fuego sale y da al goblin débil", salio and impactos.size() == 1 and int(Sensacion3D.cuenta["ping_debil"]) > pings0,
		"sale %s · debilidad acertada %d · daño %.1f · debil «%s» · CONTEO %s" % [str(salio), int(Sensacion3D.cuenta["ping_debil"]) - pings0, vida0 - g.health, str(g.get("debil")), str(Sfx.CONTEO)])
	if impactos.size() == 1:
		_ok("R01 juego: su impacto suena reforzado y sin ping", is_equal_approx(float(impactos[0]["db"]), db0 + Sensacion3D.DB_IMPACTO_DEBIL) and _v("ping_debil") == 0, "%s · CONTEO %s" % [str(impactos[0]), str(Sfx.CONTEO)])
	_ok("R01 juego: S19, sin la capa común de salida", _v("lanzar_salida") == 0, str(Sfx.CONTEO))
	_quitar(g)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  S19 · S23 · capas retiradas
# ---------------------------------------------------------------------------------------------------------------------

func _caso_capas() -> void:
	_limpio()
	Sensacion3D.disparo(lanzador, "fuego", Vector3.RIGHT, _j.global_position + Vector3(0, 1, 0), false)
	_ok("S19 disparar ya no suena «lanzar_salida»", _v("lanzar_salida") == 0, str(Sfx.CONTEO))
	_limpio()
	Sensacion3D.CAPA_SALIDA_COMUN = true
	Sensacion3D.disparo(lanzador, "fuego", Vector3.RIGHT, _j.global_position + Vector3(0, 1, 0), false)
	_ok("S19 con CAPA_SALIDA_COMUN vuelve (la ruta sigue)", _v("lanzar_salida") == 1, str(Sfx.CONTEO))
	Sensacion3D.CAPA_SALIDA_COMUN = false
	var d := Sensacion3D.DirectorSensacion.new()
	d.name = "DirectorPrueba"
	root.add_child(d)
	d.set_process(false)
	d.volumen = 0.5
	d._musica_paso(0.01)
	_ok("S23 en combate no nace la capa rítmica «combate_loop»", d._musica == null and d.get_node_or_null("MusicaCombate") == null)
	Sensacion3D.CAPA_COMBATE_LOOP = true
	d.volumen = 0.5
	d._musica_paso(0.01)
	_ok("S23 con CAPA_COMBATE_LOOP vuelve (la ruta sigue)", d._musica != null)
	Sensacion3D.CAPA_COMBATE_LOOP = false
	d.queue_free()
	await avanzar(2)


# ---------------------------------------------------------------------------------------------------------------------
#  R03 · R04 · R05 · avisos por familia
# ---------------------------------------------------------------------------------------------------------------------

func _aviso_de(dueno: Node3D) -> AvisoAtaque3D:
	_limpio()
	return AvisoAtaque3D.circulo(maqueta, _j.global_position + Vector3(2, 0, 0), 1.0, 0.6, dueno)


func _caso_avisos() -> void:
	var g: Combate3D = _enemigo("goblin_warrior_chibi", CASILLA_G)
	if g != null:
		var a: AvisoAtaque3D = _aviso_de(g)
		_ok("R03 goblin con arma: «aviso_arma» una vez", _v("aviso_arma") == 1 and _v("aviso_ataque") == 0 and _v("prueba_aviso_goblin") == 0, str(Sfx.CONTEO))
		var p: AudioStreamPlayer3D = _reproductor("aviso_arma")
		_ok("R03 y se oye desde el goblin, no desde el círculo", p != null and p.global_position.distance_to(g.global_position) < 0.05)
		a.queue_free()
		_quitar(g)
	var arq: Combate3D = _enemigo("goblin_archer_chibi", CASILLA_G + Vector2i(0, 2))
	if arq != null:
		var a2: AvisoAtaque3D = _aviso_de(arq)
		_ok("R04 arquero: «aviso_arco» una vez", _v("aviso_arco") == 1 and _v("aviso_ataque") == 0, str(Sfx.CONTEO))
		a2.queue_free()
		_quitar(arq)
	var ch: Chaman3D = Chaman3D.invocar_chaman(maqueta as Node3D, Terreno3D.centro_de(CASILLA_G, Terreno3D.y_pies(CASILLA_G)), _j, lanzador)
	if ch != null:
		ch.set_physics_process(false)
		ch.set_process(false)
		var a3: AvisoAtaque3D = _aviso_de(ch)
		_ok("R05 chamán (magia de naturaleza): «aviso_naturaleza» una vez", _v("aviso_naturaleza") == 1 and _v("aviso_ataque") == 0, str(Sfx.CONTEO))
		a3.queue_free()
		ch.familia_aviso = "rayo"
		var a4: AvisoAtaque3D = _aviso_de(ch)
		_ok("R05 magia eléctrica declarada: «aviso_rayo» una vez", _v("aviso_rayo") == 1 and _v("aviso_naturaleza") == 0 and _v("aviso_ataque") == 0, str(Sfx.CONTEO))
		a4.queue_free()
		_quitar(ch)
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  R02 · esquiva perfecta
# ---------------------------------------------------------------------------------------------------------------------

func _caso_esquiva() -> void:
	var a: AvisoAtaque3D = AvisoAtaque3D.circulo(maqueta, _j.global_position, 1.5, 0.3, null)
	_limpio()
	_j._esquiva_con_premio()
	_ok("R02 la esquiva perfecta suena «esquiva_perfecta» una vez y no «sello_ok»", _v("esquiva_perfecta") == 1 and _v("sello_ok") == 0, str(Sfx.CONTEO))
	TiempoBruja.terminar(lanzador)
	Engine.time_scale = 1.0
	if is_instance_valid(a):
		a.queue_free()
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  P06 · P07 · veneno
# ---------------------------------------------------------------------------------------------------------------------

func _caso_veneno() -> void:
	_j.lavar_veneno()
	_limpio()
	_j.envenenar_pila()
	_ok("P06 de sana a envenenada (pila): «veneno_entra» una vez", _v("veneno_entra") == 1, str(Sfx.CONTEO))
	_limpio()
	_j.envenenar_pila()
	_j.envenenar(1.0, 3.0)
	_ok("P06 otra pila o más veneno ya envenenada: no vuelve a sonar", _v("veneno_entra") == 0, str(Sfx.CONTEO))
	await avanzar_s(0.7)
	_ok("P06 los tics del veneno no lo suenan", _v("veneno_entra") == 0, str(Sfx.CONTEO))
	_limpio()
	var lavo: bool = _j.lavar_veneno()
	var lavo2: bool = _j.lavar_veneno()
	_ok("P07 el agua que lava suena «veneno_lavado» una vez (y no si no hay nada que lavar)", lavo and not lavo2 and _v("veneno_lavado") == 1, str(Sfx.CONTEO))
	_limpio()
	_j.envenenar(1.0, 3.0)
	_ok("P06 de sana a envenenada (ambiente): «veneno_entra» una vez", _v("veneno_entra") == 1, str(Sfx.CONTEO))
	_j.lavar_veneno()
	_j.vida = 1.0e6


# ---------------------------------------------------------------------------------------------------------------------
#  P01 · P02 · P03 · P04 · P05 · guardia
# ---------------------------------------------------------------------------------------------------------------------

func _caso_guardia() -> void:
	_gd.reiniciar()
	var lejos: Vector3 = _j.global_position + Vector3(0, 0, 30)     # nadie pega desde ahí (sin atacante al que aturdir)
	# P01: subir y bajar, una vez cada una (sin fotogramas entre medias: `paso` la bajaría al no estar el botón)
	_limpio()
	_gd.subir()
	_ok("P01 subir: «guardia_sube» una vez", _v("guardia_sube") == 1 and _v("guardia_baja") == 0, str(Sfx.CONTEO))
	_gd.bajar("suelta")
	_gd.bajar("suelta")
	_ok("P01 bajar: «guardia_baja» una vez (bajarla ya baja no suena)", _v("guardia_baja") == 1, str(Sfx.CONTEO))
	# P03: perfecta, una sola voz
	_limpio()
	_gd.t_baja = 99.0
	_gd.subir()
	var r: bool = _gd.golpe(10.0, lejos, false)
	_ok("P03 perfecta: «guardia_perfecta» una vez, sin «sello_ok» ni «escudo_golpe»", r and _gd.perfectas >= 1 and _v("guardia_perfecta") == 1 and _v("sello_ok") == 0 and _v("escudo_golpe") == 0, str(Sfx.CONTEO))
	# P02: el golpe parado normal se queda con «escudo_golpe»
	_limpio()
	_gd.golpe(5.0, lejos, false)
	_ok("P02 golpe parado normal: «escudo_golpe» como antes", _v("escudo_golpe") == 1 and _v("guardia_perfecta") == 0, str(Sfx.CONTEO))
	# P04: rota, una sola voz
	_limpio()
	_gd.aguante = 3.0
	_gd.golpe(20.0, lejos, false)
	var aturdida: bool = _gd.t_aturdida > 0.0
	# 27/12/2026: desde el 20/12 (8b55895fa) la guardia cruje primero y el sonido de rotura se reserva hasta 0,16 s.
	await avanzar_s(0.2)
	_ok("P04 rota: «guardia_rota» una vez, sin «escudo_roto», «aturdido» ni «guardia_baja»", aturdida and _v("guardia_rota") == 1 and _v("escudo_roto") == 0 and _v("aturdido") == 0 and _v("guardia_baja") == 0, str(Sfx.CONTEO))
	_gd.reiniciar()
	# P05: la infusión caduca sola → «infusion_fin»; al reiniciar o morir, silencio
	_limpio()
	_gd.infusion = "ardiente"
	_gd.infusion_objeto = "bomba_resina"
	_gd.t_infusion = 0.01
	_gd.paso(0.05)
	_ok("P05 la infusión caduca: «infusion_fin» una vez", _gd.infusion == "" and _v("infusion_fin") == 1, str(Sfx.CONTEO))
	_limpio()
	_gd.infusion = "ardiente"
	_gd.infusion_objeto = "bomba_resina"
	_gd.t_infusion = 5.0
	_gd.reiniciar()
	_gd.infusion = "humeda"
	_gd.infusion_objeto = "odre_rocio"
	_gd.t_infusion = 5.0
	_gd._quitar_infusion("muerte")
	_ok("P05 al reiniciar o morir no suena", _gd.infusion == "" and _v("infusion_fin") == 0, str(Sfx.CONTEO))
	_gd.reiniciar()
	await avanzar(3)


# ---------------------------------------------------------------------------------------------------------------------
#  S06 · N12 · N11 · chamán
# ---------------------------------------------------------------------------------------------------------------------

func _caso_chaman() -> void:
	colocar_jugador(CASILLA_G + Vector2i(-5, 0))
	await avanzar(2)
	var ch: Chaman3D = Chaman3D.invocar_chaman(maqueta as Node3D, Terreno3D.centro_de(CASILLA_G, Terreno3D.y_pies(CASILLA_G)), _j, lanzador)
	_ok("chamán: existe", ch != null)
	if ch == null:
		return
	ch.set_physics_process(false)
	ch.set_process(false)
	await avanzar(2)
	_limpio()
	ch._ritual_cura = false
	ch._on_activado()
	_ok("S06 ritual de barrera: «chaman_barrera» una vez, sin «escudo_golpe»", _v("chaman_barrera") == 1 and _v("escudo_golpe") == 0 and _v("chaman_cura") == 0, str(Sfx.CONTEO))
	_limpio()
	ch._ritual_cura = true
	ch._on_activado()
	ch._curar_onda(ch.global_position, 6.0)
	ch._curar_onda(ch.global_position, 6.5)
	_ok("N12 ritual de curar: «chaman_cura» una vez (la onda no lo repite), sin barrera ni «escudo_golpe»", _v("chaman_cura") == 1 and _v("chaman_barrera") == 0 and _v("escudo_golpe") == 0, str(Sfx.CONTEO))
	_limpio()
	ch.jugador = _j
	ch._soltar_flecha_veneno()
	_ok("N11 la flecha de veneno sale: «veneno_flecha_sale» una vez", _v("veneno_flecha_sale") == 1, str(Sfx.CONTEO))
	if ch.ultima_flecha != null and is_instance_valid(ch.ultima_flecha):
		ch.ultima_flecha.queue_free()
	_quitar(ch)
	await avanzar(3)
	_j.lavar_veneno()
