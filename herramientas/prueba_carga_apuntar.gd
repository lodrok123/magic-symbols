extends "res://herramientas/escenario_base.gd"
## PRUEBA (7/12, Pablo: «integra la carga del fuego mientras apuntas»): la carga del lab de VFX (brillo y chispas en la mano, se llena y respira) empieza al ENTRAR a apuntar.
##   A  entrar a apuntar con fuego + flecha crea UN FuegoToy cargando, en la mano, que sigue cargando mientras se apunta (a cámara lenta) y respira lleno
##   B  al soltar el conjuro NO crea otra carga: la misma bola sale volando (soltar) y el toy es el mismo
##   C  cancelar el apuntado la apaga (se encoge y se libera)
##   D  agua: no carga al apuntar (solo el fuego está en la lista) y carga como antes en la fase «forma»
##   godot --headless --path . --script res://herramientas/prueba_carga_apuntar.gd

const DESDE := Vector2i(6, 24)


func _escenario() -> void:
	await cargar()
	colocar_jugador(DESDE)
	await avanzar(5)
	var tj: VfxToyJuego = maqueta.get_node_or_null("VfxToyJuego") as VfxToyJuego
	_ok("0 el nivel tiene VfxToyJuego y el toy de fuego está encendido", tj != null and VfxToyJuego.usa_toy("fuego"))
	if tj == null:
		return

	# --- A · entrar a apuntar ---
	var antes: int = tj.cargas_al_apuntar
	var creados0: int = int(tj.creados["fuego"])
	_preparar("fuego")
	lanzador.cast_page(0)
	await avanzar(2)
	_ok("A el lanzador está apuntando", lanzador.modo_lanzar)
	var t: Node3D = tj._carga
	_ok("A al entrar a apuntar empieza UNA carga de fuego", tj.cargas_al_apuntar == antes + 1 and t is FuegoToy and int(tj.creados["fuego"]) == creados0 + 1, "cargas %d · creados %d" % [tj.cargas_al_apuntar - antes, int(tj.creados["fuego"]) - creados0])
	if not t is FuegoToy:
		return
	var ft := t as FuegoToy
	_ok("A está cargando, en la mano", ft.esta_cargando() and ft.global_position.distance_to(lanzador._pos_mano()) < 0.05, "dist %.3f" % ft.global_position.distance_to(lanzador._pos_mano()))
	var ts: float = Engine.time_scale
	var t_real: float = 0.0
	var p_ini: float = ft.progreso_carga()
	var p_medio: float = -1.0
	var t_medio: float = 0.0
	while t_real < VfxToyJuego.CARGA_APUNTAR_S + 0.4:
		var d: float = await avanzar_s(0.05)
		t_real += d / maxf(Engine.time_scale, 0.05)
		if p_medio < 0.0 and t_real >= VfxToyJuego.CARGA_APUNTAR_S * 0.4:
			p_medio = ft.progreso_carga()
			t_medio = t_real
		if OS.get_cmdline_user_args().has("traza"):
			print("traza t_real %.3f d %.4f ts %.3f p %.3f" % [t_real, d, Engine.time_scale, ft.progreso_carga()])
	# el apuntado va a cámara lenta: la carga debe llenarse en CARGA_APUNTAR_S s REALES (pendiente ≈ 1 / CARGA_APUNTAR_S por s real)
	var llena_en: float = t_medio / maxf(p_medio - p_ini, 0.001)
	_ok("A se llena en ≈ %.1f s reales aunque el apuntado vaya a ×%.2f" % [VfxToyJuego.CARGA_APUNTAR_S, ts], absf(llena_en - VfxToyJuego.CARGA_APUNTAR_S) < 0.2, "%.2f s" % llena_en)
	_ok("A llena y sostenida: sigue cargando (respira), sin soltarse", ft.esta_cargando() and ft.progreso_carga() >= 0.999 and is_instance_valid(ft), "%.2f" % ft.progreso_carga())
	_ok("A sigue en la mano", ft.global_position.distance_to(lanzador._pos_mano()) < 0.05)

	# --- B · soltar: el conjuro sigue con la misma carga y la suelta ---
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT, true)
	await avanzar(3)
	_ok("B tras soltar la carga es la misma (no se rehace en «runa»)", tj._carga == ft and is_instance_valid(ft) and ft.esta_cargando())
	var tf: float = 0.0
	while lanzador.conjurando and tf < 3.0:
		tf += await avanzar_s(0.05)
	await avanzar(3)
	_ok("B el disparo suelta ESA bola (no crea otro toy de fuego)", is_instance_valid(ft) and ft.proyectil and int(tj.creados["fuego"]) == creados0 + 1, "creados %d · proyectil %s" % [int(tj.creados["fuego"]) - creados0, str(ft.proyectil if is_instance_valid(ft) else null)])
	await avanzar_s(2.5)

	# --- C · cancelar ---
	await _esperar_cooldown()
	_preparar("fuego")
	lanzador.cast_page(0)
	await avanzar(3)
	var tc: Node3D = tj._carga
	_ok("C apuntando otra vez hay carga", tc is FuegoToy and (tc as FuegoToy).esta_cargando())
	lanzador._cancelar_modo()
	await avanzar_s(0.8)
	_ok("C al cancelar la carga se apaga y se libera", tj._carga == null and (tc == null or not is_instance_valid(tc)))

	# --- D · agua: como antes ---
	await _esperar_cooldown()
	var ag0: int = tj.cargas_al_apuntar
	_preparar("agua")
	lanzador.cast_page(0)
	await avanzar(3)
	_ok("D con agua no hay carga al apuntar", tj.cargas_al_apuntar == ag0 and tj._carga == null)
	var datos_a: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var c0: int = tj.cargas
	lanzador.lanzar_ahora(datos_a, jugador.position, Vector3.RIGHT, true)
	var tw: float = 0.0
	while lanzador.conjurando and tw < 3.0:
		tw += await avanzar_s(0.05)
	_ok("D el agua carga como antes, en la fase «forma»", tj.cargas == c0 + 1, "%d" % (tj.cargas - c0))
	await avanzar_s(1.0)


func _preparar(elemento: String) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("flecha")
	jugador.tinta.actual = 100.0
	lanzador.cooldown_left[0] = 0.0


func _esperar_cooldown() -> void:
	lanzador.cooldown_left[0] = 0.0
	if jugador.tinta != null:
		jugador.tinta.actual = 100.0
	var t: float = 0.0
	while lanzador.conjurando and t < 4.0:
		t += await avanzar_s(0.1)
	await avanzar(2)
