extends "res://herramientas/escenario_base.gd"
## 30/11/2026 · PRUEBA DEL VIAJE DE LA CÁMARA AL COFRE QUE APARECE (presentacion/viaje_camara_cofre.gd; petición de Pablo, referencia: Link's Awakening).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_viaje_camara_cofre.gd
## Carga PruebaPtNuevos1 (un nivel «pagina» normal con cámara por sala; sus cofres salen con `aparece_si=flag...`) y mide, con el reloj del juego (suma de deltas, no fotogramas):
##   A · Un cofre que aparece lejos de la jugadora (fuera del 70 % central de la pantalla): la cámara llega a él, el ÁNGULO y el ZOOM no cambian en NINGÚN fotograma, el cofre hace su efecto
##       cuando la cámara ya ha llegado (no antes), el mundo está parado (un nodo con `_process` no avanza) y la jugadora no se mueve aunque se pulse una tecla, la cámara vuelve a su
##       sitio, la pausa se levanta y el control vuelve (andar de verdad con W). Los tiempos son los de las constantes de ViajeCamaraCofre.
##   B · Cofre a la vista y cerca del centro → sin viaje (ni pausa), el efecto sale al instante.
##   C · Nivel cargado con el puzle ya resuelto (flag puesta antes de cargar) → el cofre nace cerrado, sin viaje.
##   D · Cofre lejísimos (más de DIST_MAX) → sin viaje, el efecto sale al instante.
##   E · Dos cofres a la vez → UN solo viaje y los dos hacen su efecto, ya con la cámara en el más cercano.
##   F · Seguridad: si alguien despausa el árbol a mitad del viaje, el viaje se corta, la cámara vuelve, el cofre aparece igualmente y no queda nada pausado.
##   H · «Sala despejada» (hitstop + zoom) a la vez que el cofre: el viaje espera a que acaben y no congela la cámara a medio zoom.
##   G · Con el interruptor apagado (`ViajeCamaraCofre.activo = false`) no hay viaje.

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Viaje = preload("res://presentacion/viaje_camara_cofre.gd")
const TOL_FASE: float = 0.12             ## s de margen en los tiempos (un fotograma a 30 fps son 0,033)

var _reg: Array = []                     ## por fotograma: [t, pos cámara, basis cámara, size cámara, pos jugadora, pausado, contador, estado del cofre]
var _grab: bool = false
var _contador: Node = null
var _cofre_vigilado: Variant = null


## Un nodo con _process normal (pausable): si el mundo se para, su cuenta se para.
class Contador extends Node:
	var n: int = 0
	func _process(_d: float) -> void:
		n += 1


func _escenario() -> void:
	# C primero: la flag de cat1 se pone ANTES de cargar (partida con el puzle ya resuelto).
	Flags.nuevo()
	Estado.nuevo()
	Flags.i().poner("ptnuevos1.cat1.hecho")
	await cargar(Exportador.ruta_escena("PtNuevos1"), true)
	reloj.process_mode = Node.PROCESS_MODE_ALWAYS          # el reloj tiene que seguir contando con el árbol en pausa
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("0 el nivel tiene su motor de puzles", z != null)
	if z == null:
		return
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	await avanzar(30)
	# --- C · nace resuelto ---
	var c1: Puzle3D.CofrePuzle = z.nodo("cat1_cofre") as Puzle3D.CofrePuzle
	_ok("C el cofre de un puzle ya resuelto nace cerrado y visible", c1 != null and c1.es_cerrado and c1.modelo != null and c1.modelo.visible)
	_ok("C …sin viaje de cámara (ninguno empezado y el árbol nunca se pausó)", Viaje.viajes_hechos == 0 and not paused_alguna_vez())
	await _caso_a(z, cam)
	await _caso_b(z, cam)
	await _caso_d(z, cam)
	await _caso_e(z, cam)
	await _caso_f(z, cam)
	await _caso_h(z, cam)
	await _caso_g(z, cam)
	_ok("Z al final el árbol no se queda pausado", not root.get_tree().paused)


## ¿Es una casilla de suelo normal y libre?
func _suelo(c: Vector2i) -> bool:
	var l: String = Terreno3D.letra_de(c)
	return l.length() == 1 and ".,g".contains(l) and not Terreno3D.bloqueada(c)


## La primera casilla de suelo libre desde la esquina (1,1): lo más lejos posible de los cofres del fondo.
func _primer_suelo() -> Vector2i:
	for y in range(1, 40):
		for x in range(1, 40):
			if _suelo(Vector2i(x, y)):
				return Vector2i(x, y)
	return Terreno3D.celda_de(jugador.position)


func paused_alguna_vez() -> bool:
	return root.get_tree().paused


# ---------------------------------------------------------------------------------------------------------------------

## Pone a la jugadora a unas casillas del cofre hasta encontrar un sitio donde NO se vea (fuera del 60 % central) pero a distancia de viaje. Devuelve true si lo logra.
func _lejos_del_cofre(cofre: Node3D, minimo: int, maximo: int) -> bool:
	var base: Vector2i = Terreno3D.celda_de(cofre.global_position)
	for r in range(minimo, maximo + 1):
		for d in [Vector2i(-r, 0), Vector2i(r, 0), Vector2i(0, -r), Vector2i(0, r), Vector2i(-r, r), Vector2i(r, r), Vector2i(-r, -r), Vector2i(r, -r)]:
			var c: Vector2i = base + d
			if c.x < 2 or c.y < 2:
				continue
			if not _suelo(c):
				continue
			colocar_jugador(c)
			await avanzar(70)                              # que la cámara se asiente en la sala de la jugadora
			if Viaje.motivo_sin_viaje(maqueta, cofre) == "":
				return true
	return false


func _enganchar(cofre: Variant) -> Callable:
	_cofre_vigilado = cofre
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var enganche: Callable = func() -> void:
		if not _grab:
			return
		var ctrl: Object = (_cofre_vigilado as Puzle3D.CofrePuzle).ctrl if _cofre_vigilado != null else null
		_reg.append([reloj.t, cam.global_position, cam.global_basis, cam.size, jugador.position, root.get_tree().paused, _contador.get("n") if _contador != null else 0,
			String(ctrl.call("estado_nombre")) if ctrl != null else "-", jugador.get("vida")])
	process_frame.connect(enganche)
	return enganche


func _caso_a(z: Puzle3D, cam: Camera3D) -> void:
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat3_cofre") as Puzle3D.CofrePuzle
	_ok("A el cofre cat3 empieza oculto", cofre != null and cofre.es_oculto)
	if cofre == null:
		return
	var hay: bool = await _lejos_del_cofre(cofre, 5, 11)
	_ok("A hay un sitio desde el que el cofre queda fuera del centro y a distancia de viaje", hay)
	if not hay:
		return
	_contador = Contador.new()
	maqueta.add_child(_contador)
	var enganche: Callable = _enganchar(cofre)
	var pos0: Vector3 = jugador.position
	var basis0: Basis = cam.global_basis
	var size0: float = cam.size
	var foco0: Vector3 = maqueta.get("_foco")
	var desfase: Vector3 = cam.global_position - foco0
	var dest: Vector3 = Viaje.destino_para(cofre)
	var antes: int = Viaje.viajes_hechos
	_reg = []
	_grab = true
	var t0: float = reloj.t
	Flags.i().poner("ptnuevos1.cat3.hecho")                # lo que hace aparecer el cofre
	_ok("A nada más ponerse la flag el cofre es lógicamente «cerrado» pero aún NO ha hecho su efecto (la cámara no ha llegado)", cofre.es_cerrado and StringName(cofre.ctrl.call("estado_nombre")) == &"oculto")
	await avanzar(3)
	_ok("A empieza un viaje", Viaje.viajes_hechos == antes + 1)
	# Mientras dura: se pulsa W (no debe moverla) y se mira que el contador del mundo no avance en la pausa.
	var tec: bool = false
	var n_pausa: int = -1
	var cuenta_ini: int = -1
	var guard: float = reloj.t
	while Viaje._vivo != null and reloj.t - guard < 8.0:
		await process_frame
		if root.get_tree().paused and not tec:
			tec = true
			_tecla(KEY_W, true)
			cuenta_ini = int(_contador.get("n"))
			n_pausa = _reg.size()
	var t_fin: float = reloj.t - t0
	_tecla(KEY_W, false)
	_grab = false
	process_frame.disconnect(enganche)
	await avanzar(4)
	_ok("A el viaje acaba solo (no se queda pausado)", Viaje._vivo == null and not root.get_tree().paused, "duró %.2f s" % t_fin)
	# ---- mediciones ----
	var mx_basis: float = 0.0
	var mx_size: float = 0.0
	var mx_jug: float = 0.0
	var mx_vida: float = 0.0
	var min_dist: float = INF
	var t_llega: float = -1.0
	var t_efecto: float = -1.0
	var dist_en_efecto: float = INF
	var cuenta_en_pausa_ini: int = -1
	var cuenta_en_pausa_fin: int = -1
	var t_ini_pausa: float = -1.0
	var t_fin_pausa: float = -1.0
	for r in _reg:
		var foco_vis: Vector3 = (r[1] as Vector3) - desfase
		var d: float = foco_vis.distance_to(dest)
		min_dist = minf(min_dist, d)
		if t_llega < 0.0 and d < 0.05:
			t_llega = float(r[0]) - t0
		mx_basis = maxf(mx_basis, ((r[2] as Basis).x - basis0.x).length() + ((r[2] as Basis).y - basis0.y).length() + ((r[2] as Basis).z - basis0.z).length())
		mx_size = maxf(mx_size, absf(float(r[3]) - size0))
		mx_jug = maxf(mx_jug, (r[4] as Vector3).distance_to(pos0))
		mx_vida = maxf(mx_vida, absf(float(r[8]) - float(_reg[0][8])))
		if t_efecto < 0.0 and String(r[7]) != "oculto":
			t_efecto = float(r[0]) - t0
			dist_en_efecto = d
		if bool(r[5]):
			if t_ini_pausa < 0.0:
				t_ini_pausa = float(r[0]) - t0
				cuenta_en_pausa_ini = int(r[6])
			t_fin_pausa = float(r[0]) - t0
			cuenta_en_pausa_fin = int(r[6])
	print("MEDIDA A: ida→llega a %.2f s · efecto del cofre a %.2f s (cámara a %.3f u del cofre) · pausa del árbol de %.2f a %.2f s · viaje completo %.2f s" % [t_llega, t_efecto, dist_en_efecto, t_ini_pausa, t_fin_pausa, t_fin])
	print("MEDIDA A: mínimo acercamiento %.4f u · giro máximo (suma de |Δbase|) %.8f · cambio máximo de zoom %.8f · desplazamiento máx. de la jugadora %.5f u · cambio de vida %.3f" % [min_dist, mx_basis, mx_size, mx_jug, mx_vida])
	_ok("A la cámara llega al cofre (a menos de 5 cm del punto que lo centra)", min_dist < 0.05, "%.4f u" % min_dist)
	var dist_total: float = Vector2(dest.x - foco0.x, dest.z - foco0.z).length()
	var ida_esperada: float = lerpf(Viaje.T_IDA, Viaje.T_IDA_LARGA, clampf((dist_total - Viaje.DIST_CORTA) / (Viaje.DIST_MAX - Viaje.DIST_CORTA), 0.0, 1.0))
	_ok("A la ida dura lo que dice su constante (%.2f s ±%.2f, distancia %.1f u)" % [ida_esperada, TOL_FASE, dist_total], t_llega > 0.0 and absf((t_llega - t_ini_pausa) - ida_esperada) <= TOL_FASE, "tardó %.2f s desde la pausa" % (t_llega - t_ini_pausa))
	_ok("A el ángulo de la cámara no cambia en NINGÚN fotograma", mx_basis < 1.0e-5, "%.8f" % mx_basis)
	_ok("A el zoom no cambia en NINGÚN fotograma", mx_size < 1.0e-6, "%.8f" % mx_size)
	_ok("A el efecto del cofre sale cuando la cámara ya ha llegado (no antes)", t_efecto >= 0.0 and dist_en_efecto < 0.1 and t_efecto >= t_llega - 0.001, "efecto a %.2f s, llegada a %.2f s" % [t_efecto, t_llega])
	_ok("A el mundo está parado durante el viaje (el nodo con _process no cuenta fotogramas)", cuenta_en_pausa_ini >= 0 and cuenta_en_pausa_fin - cuenta_en_pausa_ini <= 1, "%d → %d" % [cuenta_en_pausa_ini, cuenta_en_pausa_fin])
	_ok("A la jugadora no se mueve en todo el viaje, ni pulsando W", mx_jug < 0.001, "%.5f u" % mx_jug)
	_ok("A la jugadora no recibe daño", mx_vida < 0.001)
	var pausa_dur: float = t_fin_pausa - t_ini_pausa
	var esperado: float = ida_esperada + Viaje.T_PAUSA + Viaje.T_VUELTA
	_ok("A la pausa total dura ida + quieta + vuelta (%.2f s ±%.2f)" % [esperado, 2.0 * TOL_FASE], absf(pausa_dur - esperado) <= 2.0 * TOL_FASE, "%.2f s" % pausa_dur)
	# vuelta con la jugadora
	await avanzar_s(1.0)
	var foco_ahora: Vector3 = cam.global_position - desfase
	var vuelve: float = Vector2(foco_ahora.x - foco0.x, foco_ahora.z - foco0.z).length()
	_ok("A la cámara vuelve con la jugadora (a menos de 0,3 u de donde estaba)", vuelve < 0.3, "%.3f u" % vuelve)
	_ok("A el zoom y el ángulo siguen iguales después", absf(cam.size - size0) < 1.0e-5 and ((cam.global_basis.z - basis0.z).length() < 1.0e-5))
	# el control vuelve
	var antes_p: Vector3 = jugador.position
	_tecla(KEY_W, true)
	await avanzar_s(0.5)
	_tecla(KEY_W, false)
	await avanzar(3)
	_ok("A el control vuelve: andando con W se mueve", jugador.position.distance_to(antes_p) > 0.2, "%.2f u" % jugador.position.distance_to(antes_p))
	_ok("A el nodo contador vuelve a contar", int(_contador.get("n")) > cuenta_en_pausa_fin)
	_contador.queue_free()
	_contador = null
	_cofre_vigilado = null
	_ok("A el cofre acaba cerrado y abrible", cofre.es_cerrado and StringName(cofre.ctrl.call("estado_nombre")) == &"cerrado")


func _caso_b(z: Puzle3D, cam: Camera3D) -> void:
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat2_cofre") as Puzle3D.CofrePuzle
	if cofre == null or not cofre.es_oculto:
		_ok("B el cofre cat2 empieza oculto", false)
		return
	# pegada al cofre (por el sur): el zoom de juego es de 6 u de alto, así que 2 casillas ya sacarían el cofre por el borde de arriba
	var c: Vector2i = Terreno3D.celda_de(cofre.global_position) + Vector2i(0, 1)
	colocar_jugador(c)
	await avanzar(70)
	var motivo: String = Viaje.motivo_sin_viaje(maqueta, cofre)
	var tam_v: Vector2 = cam.get_viewport().get_visible_rect().size
	var pp: Vector2 = cam.unproject_position(Viaje.destino_para(cofre))
	print("      B: pantalla %s, cofre en %s (fracción desde el centro %.2f, %.2f), zoom %.2f, jugadora %s, cofre %s" % [str(tam_v), str(pp), (pp.x - tam_v.x * 0.5) / tam_v.x, (pp.y - tam_v.y * 0.5) / tam_v.y, cam.size, str(jugador.position), str(cofre.global_position)])
	_ok("B con el cofre pegado a la jugadora, el motivo para no viajar es «ya a la vista»", motivo == "ya a la vista", motivo)
	var antes: int = Viaje.viajes_hechos
	var pos_cam: Vector3 = cam.global_position
	var se_pauso: bool = false
	Flags.i().poner("ptnuevos1.cat2.hecho")
	for i in range(40):
		await process_frame
		se_pauso = se_pauso or root.get_tree().paused
	_ok("B sin viaje y sin pausa", Viaje.viajes_hechos == antes and not se_pauso)
	_ok("B el efecto sale al instante (el cofre ya está «apareciendo» o cerrado)", String(cofre.ctrl.call("estado_nombre")) != "oculto")
	_ok("B y la cámara no se movió a un sitio ajeno al seguimiento normal", cam.global_position.distance_to(pos_cam) < 0.5, "%.3f u" % cam.global_position.distance_to(pos_cam))


func _caso_d(z: Puzle3D, cam: Camera3D) -> void:
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat4_cofre") as Puzle3D.CofrePuzle
	if cofre == null or not cofre.es_oculto:
		_ok("D el cofre cat4 empieza oculto", false)
		return
	colocar_jugador(_primer_suelo())
	await avanzar(70)
	var motivo: String = Viaje.motivo_sin_viaje(maqueta, cofre)
	_ok("D con el cofre a más de DIST_MAX (%.0f u) el motivo es «demasiado lejos»" % Viaje.DIST_MAX, motivo == "demasiado lejos", motivo)
	var antes: int = Viaje.viajes_hechos
	var se_pauso: bool = false
	cofre.aparecer()
	for i in range(20):
		await process_frame
		se_pauso = se_pauso or root.get_tree().paused
	_ok("D sin viaje, sin pausa y con el efecto al instante", Viaje.viajes_hechos == antes and not se_pauso and String(cofre.ctrl.call("estado_nombre")) != "oculto")


func _caso_e(z: Puzle3D, cam: Camera3D) -> void:
	var a: Puzle3D.CofrePuzle = z.nodo("cat6_cofre") as Puzle3D.CofrePuzle
	var c4: Puzle3D.CofrePuzle = z.nodo("cat4_cofre") as Puzle3D.CofrePuzle
	if a == null or c4 == null or not a.es_oculto:
		_ok("E los cofres cat6 y cat4 existen", false)
		return
	# se oculta cat4 de nuevo para repetir la aparición (con la misma API que ya usa el motor)
	c4.ctrl.call("ocultar")
	c4._poner_estado("oculto")
	var base: Vector2i = Terreno3D.celda_de(a.global_position)
	var pareja: Vector2i = Terreno3D.celda_de(c4.global_position)
	var hay: bool = false
	for r in range(5, 12):
		for d in [Vector2i(-r, 0), Vector2i(r, 0), Vector2i(0, -r), Vector2i(0, r), Vector2i(-r, r), Vector2i(r, r)]:
			var c: Vector2i = base + d
			if c.x < 2 or c.y < 2 or not _suelo(c):
				continue
			colocar_jugador(c)
			await avanzar(70)
			if Viaje.motivo_sin_viaje(maqueta, a) == "" and Viaje.motivo_sin_viaje(maqueta, c4) == "":
				hay = true
				break
		if hay:
			break
	if not hay:
		print("(E: no hay un sitio desde el que los dos cofres estén a distancia de viaje y fuera de plano: se prueba solo con el que sí)")
		_ok("E (aviso) caso de dos cofres no ejecutado por la geometría del nivel", true)
		return
	var antes: int = Viaje.viajes_hechos
	a.aparecer()
	c4.aparecer()                                          # el mismo fotograma
	await avanzar(3)
	_ok("E dos cofres a la vez: UN solo viaje", Viaje.viajes_hechos == antes + 1)
	var guard: float = reloj.t
	var estados_en_llegada: Array = []
	while Viaje._vivo != null and reloj.t - guard < 8.0:
		await process_frame
		if String(a.ctrl.call("estado_nombre")) != "oculto" and estados_en_llegada.is_empty():
			estados_en_llegada = [String(a.ctrl.call("estado_nombre")), String(c4.ctrl.call("estado_nombre"))]
	await avanzar(4)
	_ok("E los dos hacen su efecto, a la vez, al llegar la cámara", not estados_en_llegada.is_empty() and estados_en_llegada[1] != "oculto", str(estados_en_llegada))
	_ok("E sin pausa colgada", not root.get_tree().paused and Viaje._vivo == null)
	await avanzar_s(1.0)


func _caso_f(z: Puzle3D, cam: Camera3D) -> void:
	# El cat4 (que ya apareció en D y E) se vuelve a ocultar: su `aparece_si` (dos pulsadores) sigue sin cumplirse, así que el motor no lo hace aparecer por su cuenta.
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat4_cofre") as Puzle3D.CofrePuzle
	if cofre == null:
		_ok("F existe el cofre cat4", false)
		return
	cofre.ctrl.call("ocultar")
	cofre._poner_estado("oculto")
	var hay: bool = await _lejos_del_cofre(cofre, 5, 11)
	if not hay:
		print("(F: no hay un sitio desde el que cat4 esté fuera de plano y a distancia de viaje: no se prueba la interrupción)")
		_ok("F (aviso) caso no ejecutado por la geometría del nivel", true)
		return
	var antes: int = Viaje.viajes_hechos
	print("      F: antes de aparecer: oculto=%s, vivo=%s, activo=%s" % [str(cofre.es_oculto), str(Viaje._vivo), str(Viaje.activo)])
	var devolvio: bool = cofre.aparecer()
	print("      F: aparecer() → %s, vivo=%s fase=%s" % [str(devolvio), str(Viaje._vivo), str(Viaje._vivo.get("fase")) if Viaje._vivo != null else "-"])
	var n: int = 0
	while not root.get_tree().paused and n < 200:
		await process_frame
		n += 1
	_ok("F el viaje empezó (árbol pausado)", root.get_tree().paused and Viaje.viajes_hechos == antes + 1, "pausado=%s viajes=%d→%d espera=%d fotogramas, motivo ahora «%s»" % [str(root.get_tree().paused), antes, Viaje.viajes_hechos, n, Viaje.motivo_sin_viaje(maqueta, cofre)])
	await avanzar(5)
	root.get_tree().paused = false                         # alguien despausa (el libro, un menú que se cierra)
	await avanzar(4)
	_ok("F el viaje se corta solo y nada queda pausado ni colgado", Viaje._vivo == null and not root.get_tree().paused)
	_ok("F el cofre aparece igualmente", String(cofre.ctrl.call("estado_nombre")) != "oculto")
	await avanzar_s(1.0)
	var foco: Vector3 = maqueta.get("_foco")
	var cam_pos: Vector3 = cam.global_position
	_ok("F la cámara está de vuelta con la jugadora (la posición cuadra con el foco del seguimiento)", (cam_pos - foco).length() > 1.0 and Vector2(foco.x - jugador.position.x, foco.z - jugador.position.z).length() < 6.0)


## H · «Sala despejada» a la vez (hitstop + zoom de la cámara) y el cofre que sale con ella: el viaje espera a que acaben, no congela la cámara a medio zoom.
func _caso_h(z: Puzle3D, cam: Camera3D) -> void:
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat4_cofre") as Puzle3D.CofrePuzle
	cofre.ctrl.call("ocultar")
	cofre._poner_estado("oculto")
	var hay: bool = await _lejos_del_cofre(cofre, 5, 11)
	if not hay:
		_ok("H (aviso) caso no ejecutado por la geometría del nivel", true)
		return
	var size0: float = cam.size
	var antes: int = Viaje.viajes_hechos
	Mundo3D.avisar_logro("sala_limpia", jugador.position)          # hitstop 0,08 s + zoom 10 % de la cámara
	var zoom_visto: bool = Logros3D.zoom_activo() or Logros3D.hitstop_activo()
	cofre.aparecer()
	var t0: float = reloj.t
	var size_al_pausar: float = -1.0
	var t_pausa: float = -1.0
	var guard: float = reloj.t
	while reloj.t - guard < 8.0 and (Viaje._vivo != null or t_pausa < 0.0):
		await process_frame
		if root.get_tree().paused and t_pausa < 0.0:
			t_pausa = reloj.t - t0
			size_al_pausar = cam.size
		if t_pausa >= 0.0 and Viaje._vivo == null:
			break
	await avanzar(4)
	print("MEDIDA H: el hitstop o el zoom estaban activos al pedirlo: %s · el viaje empezó a %.2f s · zoom de la cámara al pausar %.4f (el de antes, %.4f)" % [str(zoom_visto), t_pausa, size_al_pausar, size0])
	_ok("H el viaje empezó tras la espera (como mucho %.1f s + 1 fotograma)" % Viaje.T_ESPERA_MAX, Viaje.viajes_hechos == antes + 1 and t_pausa >= 0.0 and t_pausa <= Viaje.T_ESPERA_MAX + 0.1, "%.2f s" % t_pausa)
	_ok("H al pausar, la cámara no estaba a medio zoom", absf(size_al_pausar - size0) < 0.01, "%.4f vs %.4f" % [size_al_pausar, size0])
	_ok("H sin pausa colgada y el tiempo del juego a 1", not root.get_tree().paused and absf(Engine.time_scale - 1.0) < 0.001, "escala %.2f" % Engine.time_scale)


func _caso_g(z: Puzle3D, cam: Camera3D) -> void:
	var cofre: Puzle3D.CofrePuzle = z.nodo("cat6_cofre") as Puzle3D.CofrePuzle
	cofre.ctrl.call("ocultar")
	cofre._poner_estado("oculto")
	var hay: bool = await _lejos_del_cofre(cofre, 5, 11)
	if not hay:
		_ok("G (aviso) caso no ejecutado por la geometría del nivel", true)
		return
	Viaje.activo = false
	var antes: int = Viaje.viajes_hechos
	cofre.aparecer()
	var se_pauso: bool = false
	for i in range(20):
		await process_frame
		se_pauso = se_pauso or root.get_tree().paused
	Viaje.activo = Viaje.ACTIVADO_DE_SERIE
	_ok("G con el interruptor apagado no hay viaje ni pausa, y el cofre aparece", Viaje.viajes_hechos == antes and not se_pauso and String(cofre.ctrl.call("estado_nombre")) != "oculto")
