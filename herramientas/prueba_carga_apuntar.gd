extends "res://herramientas/escenario_base.gd"
## PRUEBA (7/12, Pablo: «integra la carga del fuego mientras apuntas»; «sí, agua y tierra»): la carga del lab de VFX (brillo y chispas en la mano, se llena y respira)
## empieza al ENTRAR a apuntar, con fuego, agua y tierra (VfxToyJuego.CARGA_AL_APUNTAR). Para cada uno:
##   A  entrar a apuntar con elemento + flecha crea UN toy cargando, en la mano, que se llena en CARGA_APUNTAR_S s reales (el apuntado va a cámara lenta) y respira lleno
##   B  al soltar el conjuro NO crea otra carga: la misma bola sale volando (soltar) y no se crea otro toy
##   C  cancelar el apuntado la apaga (se encoge y se libera)
##   E  haz de fuego (fuego + ᛁ horizontal): al nacer el haz la carga se suelta con su destello en la boca del haz (FuegoToy.estallar_carga) y se borra
##   D  hielo (fuera de la lista): no carga al apuntar y carga como antes en la fase «forma»
##   godot --headless --path . --script res://herramientas/prueba_carga_apuntar.gd

const DESDE := Vector2i(6, 24)
const ELEMENTOS: Array = ["fuego", "agua", "tierra"]

var tj: VfxToyJuego = null


func _escenario() -> void:
	await cargar()
	colocar_jugador(DESDE)
	await avanzar(5)
	tj = maqueta.get_node_or_null("VfxToyJuego") as VfxToyJuego
	_ok("0 el nivel tiene VfxToyJuego", tj != null)
	if tj == null:
		return
	_ok("0 la lista de serie es fuego, agua y tierra", Array(VfxToyJuego.CARGA_AL_APUNTAR) == ELEMENTOS, str(VfxToyJuego.CARGA_AL_APUNTAR))
	for el in ELEMENTOS:
		_ok("0 %s: lo dibuja el toy" % el, VfxToyJuego.usa_toy(String(el)) and not VfxToyJuego.usa_cast_propio(String(el)))
		await _un_elemento(String(el))

	# --- E · haz de fuego (7/12, vídeo de Pablo): la carga del apuntado se suelta con su destello en la boca del haz, no se encoge sin más ni sale volando ---
	await _esperar_cooldown()
	var est0: int = tj.cargas_estalladas
	_preparar("fuego", "linea_x")
	lanzador.cast_page(0)
	await avanzar(2)
	var th: Node3D = tj._carga
	_ok("E el haz conserva su aro de carga", lanzador.has_node("AroCarga"))
	_ok("E haz de fuego: apuntando hay carga en la mano", th != null and bool(th.call("esta_cargando")))
	await avanzar_s(0.6)
	var datos_h: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	lanzador.lanzar_ahora(datos_h, jugador.position, Vector3.RIGHT, true)
	var tz: float = 0.0
	var visto_destello: bool = false
	while tj.cargas_estalladas == est0 and tz < 3.0:
		tz += await avanzar_s(0.02)
	if th != null and is_instance_valid(th):
		visto_destello = th.get_node_or_null("Destello") != null
	_ok("E haz de fuego: al nacer el haz la carga ESTALLA (destello) en vez de encogerse", tj.cargas_estalladas == est0 + 1 and visto_destello and not bool(th.get("proyectil")), "estalladas %d · destello %s" % [tj.cargas_estalladas - est0, visto_destello])
	await avanzar_s(0.6)
	_ok("E haz de fuego: luego se borra sola", th == null or not is_instance_valid(th))
	await avanzar_s(1.5)

	# --- D · hielo: como antes ---
	await _esperar_cooldown()
	var ag0: int = tj.cargas_al_apuntar
	_preparar("hielo")
	lanzador.cast_page(0)
	await avanzar(3)
	_ok("D hielo: apuntando, sin carga en la mano", lanzador.modo_lanzar and tj.cargas_al_apuntar == ag0 and tj._carga == null)
	var datos_a: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var c0: int = tj.cargas
	lanzador.lanzar_ahora(datos_a, jugador.position, Vector3.RIGHT, true)
	var tw: float = 0.0
	while lanzador.conjurando and tw < 3.0:
		tw += await avanzar_s(0.05)
	_ok("D hielo: carga como antes, en la fase «forma»", tj.cargas == c0 + 1, "%d" % (tj.cargas - c0))
	await avanzar_s(1.0)


func _un_elemento(el: String) -> void:
	# --- A · entrar a apuntar ---
	await _esperar_cooldown()
	var antes: int = tj.cargas_al_apuntar
	var creados0: int = int(tj.creados[el])
	_preparar(el)
	lanzador.cast_page(0)
	await avanzar(2)
	_ok("A %s: el lanzador está apuntando" % el, lanzador.modo_lanzar)
	var t: Node3D = tj._carga
	_ok("A %s: al entrar a apuntar empieza UNA carga" % el, tj.cargas_al_apuntar == antes + 1 and t != null and int(tj.creados[el]) == creados0 + 1, "cargas %d · creados %d" % [tj.cargas_al_apuntar - antes, int(tj.creados[el]) - creados0])
	if t == null:
		lanzador._cancelar_modo()
		return
	_ok("A %s: está cargando, en la mano" % el, bool(t.call("esta_cargando")) and t.global_position.distance_to(lanzador._pos_mano()) < 0.05, "dist %.3f" % t.global_position.distance_to(lanzador._pos_mano()))
	if el == "fuego":
		var visual := t.get_node("Carga/Convergencia")
		_ok("A fuego: solo chispas en la mano", visual.has_node("Chispas") and visual.get_child_count() == 1 and not lanzador.has_node("AroCarga"))
		var tinta := maqueta.find_child("TintaConjuro3D", true, false) as TintaConjuro3D
		_ok("A fuego: sin círculo de glifos sobre el libro", tinta != null and not tinta.glifos_visibles())
	var ts: float = Engine.time_scale
	var t_real: float = 0.0
	var p_ini: float = float(t.call("progreso_carga"))
	var p_medio: float = -1.0
	var t_medio: float = 0.0
	while t_real < VfxToyJuego.CARGA_APUNTAR_S + 0.4:
		var d: float = await avanzar_s(0.05)
		t_real += d / maxf(Engine.time_scale, 0.05)
		if p_medio < 0.0 and t_real >= VfxToyJuego.CARGA_APUNTAR_S * 0.4:
			p_medio = float(t.call("progreso_carga"))
			t_medio = t_real
	var llena_en: float = t_medio / maxf(p_medio - p_ini, 0.001)
	_ok("A %s: se llena en ≈ %.1f s reales aunque el apuntado vaya a ×%.2f" % [el, VfxToyJuego.CARGA_APUNTAR_S, ts], absf(llena_en - VfxToyJuego.CARGA_APUNTAR_S) < 0.2, "%.2f s" % llena_en)
	_ok("A %s: llena y sostenida, sigue cargando (respira) en la mano" % el, is_instance_valid(t) and bool(t.call("esta_cargando")) and float(t.call("progreso_carga")) >= 0.999 and t.global_position.distance_to(lanzador._pos_mano()) < 0.05)

	# --- B · soltar: el conjuro sigue con la misma carga y la suelta ---
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT, true)
	await avanzar(3)
	_ok("B %s: tras soltar la carga es la misma (no se rehace en «runa»)" % el, tj._carga == t and is_instance_valid(t) and bool(t.call("esta_cargando")))
	var tf: float = 0.0
	while lanzador.conjurando and tf < 3.0:
		tf += await avanzar_s(0.05)
	await avanzar(3)
	_ok("B %s: el disparo suelta ESA bola (no crea otro toy)" % el, is_instance_valid(t) and bool(t.get("proyectil")) and int(tj.creados[el]) == creados0 + 1, "creados %d" % (int(tj.creados[el]) - creados0))
	await avanzar_s(2.5)

	# --- C · cancelar ---
	await _esperar_cooldown()
	_preparar(el)
	lanzador.cast_page(0)
	await avanzar(3)
	var tc: Node3D = tj._carga
	_ok("C %s: apuntando otra vez hay carga" % el, tc != null and bool(tc.call("esta_cargando")))
	lanzador._cancelar_modo()
	await avanzar_s(0.8)
	_ok("C %s: al cancelar la carga se apaga y se libera" % el, tj._carga == null and (tc == null or not is_instance_valid(tc)))


func _preparar(elemento: String, sigilo: String = "flecha") -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil(sigilo)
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
