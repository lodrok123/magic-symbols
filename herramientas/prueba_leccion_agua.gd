extends SceneTree
## 01/01/2027 (MS-1145) · LA LECCIÓN DE AGUA de Marimanta en Monte Sumicio: las tres paradas exteriores.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_leccion_agua.gd
## Entera dura unos 15 minutos; por partes, a la vez: -- solo=apagada|paseo|apagar|llenar|partir|rodeos|cargas|teclas
## 1. Apagada: ni una pieza, la cerca entera y el camino de Gondemunde donde estaba (14,23).
## 2. Marimanta sale de la torre y llega ANDANDO a las tres paradas sin atravesar nada sólido.
## 3. Cada parada, con un «nada» que no la resuelve y con cada solución de su lámina.
## 4. La peña no se rodea ni se salta: Mid empuja de verdad contra la línea de rocas.
## 5. Resolver por adelantado y fuera de orden; cargar con los flags puestos; la conversación del final y el encargo.

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const Probar = preload("res://herramientas/probar_leccion_agua.gd")
const Maqueta = preload("res://escenas/monte_sumicio_maqueta.gd")
const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const CARPETA := "user://partidas_prueba_leccion_agua/"

var _fallos := 0


func _initialize() -> void:
	_correr.call_deferred()


func _ok(texto: String, cond: bool, detalle: String = "") -> void:
	print(("OK    " if cond else "FALLO ") + texto + ((" · " + detalle) if detalle != "" and not cond else ""))
	if not cond:
		_fallos += 1


func _correr() -> void:
	Partida.carpeta = CARPETA
	Partida.AUTOGUARDADO = false
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	var partes := {"apagada": _apagada, "paseo": _paseo, "apagar": _apagar, "llenar": _llenar, "partir": _partir, "rodeos": _rodeos, "cargas": _cargas, "teclas": _teclas_de_la_escena}
	if solo != "" and not partes.has(solo):
		_ok("la parte «%s» existe" % solo, false)
	for p in partes:
		if solo == "" or solo == p:
			await (partes[p] as Callable).call()
	LeccionAgua.activa = false
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# ---- utilidades -------------------------------------------------------------------------------------------------------------------

func _visita() -> Node:
	return current_scene.get_node("Visita")


func _lec() -> Node:
	return current_scene.get_node_or_null("LeccionAguaExterior")


func _lz() -> Lanzador3D:
	return get_first_node_in_group("spellcaster") as Lanzador3D


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _hasta(cond: Callable, maximo: int) -> bool:
	for i in maximo:
		if cond.call():
			return true
		await process_frame
	return cond.call()


## Monta Monte Sumicio de cero. `donde`: la parada de `Probar.preparar_partida` ("torre" = nada resuelto).
func _montar(activa: bool, donde: String = "torre", mas_flags: Array = []) -> void:
	LeccionAgua.activa = activa
	Probar.preparar_partida(donde)
	for f in mas_flags:
		Flags.i().poner(f)
	change_scene_to_file(ESCENA)
	await process_frame
	await _hasta(func() -> bool:
		var v: Node = current_scene.get_node_or_null("Visita") if current_scene != null else null
		return v != null and v.get("_mid") != null and v.is_physics_processing(), 900)
	await _frames(40)
	Probar.poner_paginas(_lz())


func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p), p.z)


func _mid_en(p: Vector3) -> void:
	var mid: Jugador3D = _visita()._mid
	Probar._poner(mid, _suelo(p))
	await _frames(6)


## Lanza desde `desde` hacia `dir` una página compuesta para esto (elemento + glifos; sin glifos = el toque).
func _lanzar(elemento: String, glifos: Array, desde: Vector3, dir: Vector3, espera: int = 45) -> bool:
	await _mid_en(desde)
	var lz := _lz()
	lz.select_page(0)
	lz.clear_sequence()
	lz.place_element(elemento)
	for g in glifos:
		lz.place_sigil(g)
	lz.cooldown_left[0] = 0.0
	lz.tinta.actual = lz.tinta.maxima
	await _frames(20)
	var salio: bool = lz.lanzar_pagina_ya(0, lz.jugador.position, dir)
	await _frames(espera)
	return salio


## Un haz SOSTENIDO desde `desde`, con la punta del ratón yendo de `de` a `hasta` durante `fotogramas` (el barrido; quieto si son el mismo punto).
func _haz(elemento: String, desde: Vector3, de: Vector3, hasta: Vector3, fotogramas: int = 90) -> void:
	await _mid_en(desde)
	var lz := _lz()
	lz.select_page(0)
	lz.clear_sequence()
	lz.place_element(elemento)
	lz.place_sigil("linea_x")
	lz.cooldown_left[0] = 0.0
	lz.tinta.actual = lz.tinta.maxima
	await _frames(20)
	var meta := [de]
	var cam := root.get_camera_3d()
	lz.puntero_externo = func() -> Variant: return cam.unproject_position(meta[0])
	lz.cast_page(0)
	var datos: Dictionary = lz._preparado
	datos["haz_sostenible"] = true
	lz._salir_modo(true)
	lz._preparado = {}
	var dir := Vector3(de.x - desde.x, 0.0, de.z - desde.z).normalized()
	if lz.lanzar_ahora(datos, lz.jugador.position, dir, false):
		await _hasta(func() -> bool: return not lz._haz_sost.is_empty(), 120)
		if lz._empezar_haz_sostenido():
			for i in fotogramas:
				meta[0] = de.lerp(hasta, float(i) / float(fotogramas - 1))
				await process_frame
			lz._terminar_haz_sostenido("suelta")
	lz.puntero_externo = Callable()
	await _frames(30)


func _encendidas() -> int:
	var n := 0
	for l in _lec().lumbres:
		if l.is_lit:
			n += 1
	return n


func _rearmar_lumbres() -> void:
	Flags.i().quitar(LeccionAgua.APAGAR)
	for l in _lec().lumbres:
		l.solo_mecha = false
		if not l.is_lit:
			l._encender(false)
	_lec().comentados.erase(LeccionAgua.APAGAR)
	await _frames(10)


func _vaciar() -> void:
	Flags.i().quitar(LeccionAgua.LLENAR)
	var a: Node = _lec().abrevadero
	a.nivel = 0.0
	a.lleno = false
	await _frames(40)


# ---- 1 · apagada ------------------------------------------------------------------------------------------------------------------

func _apagada() -> void:
	await _montar(false)
	var maq: Node = current_scene.get_node("Maqueta")
	_ok("1.1 apagada, no hay lección", _lec() == null and current_scene.find_child("Abrevadero", true, false) == null and current_scene.find_child("Pena", true, false) == null
		and current_scene.find_child("LineaGranito", true, false) == null and current_scene.find_child("MarimantaFuera", true, false) == null)
	_ok("1.2 apagada, la salida sigue en (14,23): %s" % maq.celda_gondemunde, maq.celda_gondemunde == Vector2i(14, 23) and maq.salida_gondemunde != null
		and (maq.salida_gondemunde.celdas as Array).has(Vector2i(14, 23)))
	_ok("1.3 apagada, el lado sur del corral tiene sus tres tramos", _tramos_sur() == 3, str(_tramos_sur()))


func _tramos_sur() -> int:
	var n := 0
	for h in current_scene.get_node("Corrales/CorralGrande").get_children():
		if h is Node3D and not (h is StaticBody3D) and absf((h as Node3D).global_position.z - 40.4) < 0.4 and not String(h.name).begins_with("Jabali"):
			n += 1
	return n


# ---- 2 · el paseo de Marimanta ----------------------------------------------------------------------------------------------------

## Deja que ande hasta que esté en la parada de `paso`, con Mid pegado a ella (a su lado, sin estorbar), y comprueba que no cruza nada sólido.
func _andar_a(paso: String) -> bool:
	var lec := _lec()
	var meta: Vector3 = lec.PARADAS[paso]
	var choques := 0
	var donde := ""
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.12
	forma.collision_mask = Terreno3D.CAPA_SOLIDO
	for i in 3600:
		var m: Node3D = lec.marimanta
		if m == null:
			return false
		if lec.destino == paso and Vector2(m.global_position.x - meta.x, m.global_position.z - meta.z).length() < 0.9 and lec.camino.is_empty():
			_ok("2.%s sin atravesar nada sólido" % paso.get_extension(), choques == 0, "%d fotogramas, p. ej. en %s" % [choques, donde])
			return true
		if i % 5 == 0:
			var p: Vector3 = m.global_position
			_visita()._mid.position = p
			_visita()._mid.pj.position = p
		await process_frame
		forma.transform = Transform3D(Basis.IDENTITY, lec.marimanta.global_position + Vector3(0.0, 0.62, 0.0)) if lec.marimanta != null else forma.transform
		var dentro: Array = root.world_3d.direct_space_state.intersect_shape(forma).filter(
			func(x: Dictionary) -> bool: return not _visita()._mid.is_ancestor_of(x.collider) and x.collider != _visita()._mid)
		if not dentro.is_empty():
			choques += 1
			donde = "%s %s" % [lec.marimanta.global_position, dentro[0].collider.get_path()]
	print("   Marimanta en %s, destino %s, quedan %d puntos" % [lec.marimanta.global_position, lec.destino, lec.camino.size()])
	return false


func _paseo() -> void:
	await _montar(true)
	var lec := _lec()
	_ok("2.0 encendida: hay tres lumbres, abrevadero, peña y línea", lec != null and lec.lumbres.size() == 3 and lec.abrevadero != null and lec.pena != null and lec.linea != null)
	var maq: Node = current_scene.get_node("Maqueta")
	var puerta: Vector3 = (maq.torre as Node3D).to_global(_visita()._hueco_puerta(maq.torre) + Vector3.BACK * 0.76)
	_ok("2.0c la puerta de la torre queda libre: se llega desde la cancela y allí se puede lanzar", not Terreno3D.bloqueada(Terreno3D.celda_de(puerta))
		and maq._alcanzables(Terreno3D.celda_de(maq.porton.global_position + Vector3(0, 0, -2.0))).has(Terreno3D.celda_de(puerta)), str(Terreno3D.celda_de(puerta)))
	_ok("2.0b el corral pierde el tramo del abrevadero (2 de 3)", _tramos_sur() == 2, str(_tramos_sur()))
	await _hasta(func() -> bool: return lec.marimanta != null, 120)
	_ok("2.1 Marimanta sale de la torre con Mid", lec.marimanta != null and lec.fuera())
	await _frames(3)
	var despacho := current_scene.get_node("Interiores/TorreVerde").find_child("Marimanta", true, false) as Node3D
	_ok("2.2 la del despacho queda escondida", despacho != null and not despacho.visible)
	_ok("2.3 la plaquita acompaña: «%s»" % _visita()._objetivo.text, _visita()._objetivo.text == "Apaga las tres lumbres.")
	_ok("2.4 llega a la parada de las lumbres", await _andar_a(LeccionAgua.APAGAR))
	await _frames(20)
	_ok("2.5 y dice la frase de apagar: «%s»" % _visita()._dialogo.text, String(_visita()._dialogo.text) == lec.FRASE_APAGAR)
	# Nada obliga a seguirla: si Mid se queda atrás, espera.
	await _lanzar_tres()
	await _frames(150)
	await _mid_en(Vector3(24.2, 0.0, 17.5))
	await _frames(240)
	var quieta: Vector3 = lec.marimanta.global_position
	await _frames(60)
	_ok("2.6 con Mid lejos y atrás, espera", quieta.distance_to(lec.marimanta.global_position) < 0.05 and quieta.distance_to(_visita()._mid.position) < 14.0,
		"%s → %s" % [quieta, lec.marimanta.global_position])
	_ok("2.7 llega a la parada del corral", await _andar_a(LeccionAgua.LLENAR))
	await _frames(30)
	_ok("2.8 dice que llevan sin agua: «%s»" % _visita()._dialogo.text, String(_visita()._dialogo.text) == lec.FRASE_LLENAR)
	_ok("2.9 la plaquita: «%s»" % _visita()._objetivo.text, _visita()._objetivo.text == "Da de beber a los animales del corral.")
	lec.abrevadero.llenar_chorro(9.0, "agua")
	await _frames(150)
	_ok("2.10 llega a la peña", await _andar_a(LeccionAgua.PARTIR))
	await _frames(30)
	_ok("2.11 dice la frase de partir: «%s»" % _visita()._dialogo.text, String(_visita()._dialogo.text) == lec.FRASE_PARTIR)
	_ok("2.12 la plaquita: «%s»" % _visita()._objetivo.text, _visita()._objetivo.text == "Abre el camino de Gondemunde.")
	# El final: se parte, comenta, da el encargo con E y vuelve a su despacho.
	await _mid_en(Vector3(32.0, 0.0, 54.05))
	lec.pena.calentar()
	lec.pena.romper()
	await _frames(240)
	_ok("2.13 al partirla lo comenta: «%s»" % _visita()._dialogo.text, String(_visita()._dialogo.text) == lec.FRASE_PARTIDA and not EncargoMarimanta.recibido())
	_ok("2.14 E pasa a la primera frase del encargo", _visita()._interactuar() and String(_visita()._dialogo.text) == _visita().ENCARGO[2])
	_ok("2.15 E pasa a la del cuaderno", _visita()._interactuar() and String(_visita()._dialogo.text) == _visita().ENCARGO[3] and not EncargoMarimanta.recibido())
	_ok("2.16 la última E da el encargo", _visita()._interactuar() and EncargoMarimanta.recibido())
	_ok("2.17 vuelve a la torre y desaparece", await _hasta(func() -> bool: return lec.marimanta == null, 2400), str(lec.marimanta.global_position if lec.marimanta != null else Vector3.ZERO))
	_ok("2.18 sin lección pendiente, la plaquita vuelve a la de siempre: «%s»" % _visita()._objetivo_libre(), lec.objetivo() == "" and _visita()._objetivo_libre().contains("Gondemunde"))


# ---- 3a · apagar ------------------------------------------------------------------------------------------------------------------

func _lanzar_tres() -> void:
	for p: Vector3 in _lec().LUMBRES:
		await _lanzar("agua", ["flecha"], Vector3(p.x, 0.0, 17.4), Vector3.FORWARD)


func _apagar() -> void:
	await _montar(true)
	var lec := _lec()
	_ok("3.0 empiezan las tres encendidas", _encendidas() == 3)
	await _lanzar("fuego", ["flecha"], Vector3(26.9, 0.0, 17.4), Vector3.FORWARD)
	_ok("3.1 nada: una flecha de fuego no apaga", _encendidas() == 3)
	await _lanzar("agua", ["flecha"], Vector3(26.9, 0.0, 17.4), Vector3.BACK)
	_ok("3.2 nada: agua hacia el otro lado no apaga", _encendidas() == 3)
	await _lanzar("agua", ["flecha"], Vector3(26.9, 0.0, 17.4), Vector3.FORWARD)
	_ok("3.3 una flecha apaga una y las otras siguen", _encendidas() == 2 and not LeccionAgua.hecho(LeccionAgua.APAGAR), str(_encendidas()))
	await _rearmar_lumbres()
	await _lanzar_tres()
	_ok("3.4 tres flechas, una por lumbre", _encendidas() == 0 and LeccionAgua.hecho(LeccionAgua.APAGAR), "quedan %d" % _encendidas())
	_ok("3.4b …y cuenta como varios lanzamientos", not bool(lec.get_meta("de_una", false)))
	var una: Reactivo3D = lec.lumbres[1]
	await _lanzar("fuego", ["flecha"], Vector3(26.9, 0.0, 17.4), Vector3.FORWARD)
	_ok("3.5 hechas las tres, no vuelven a encenderse", not una.is_lit and _encendidas() == 0)
	await _rearmar_lumbres()
	await _lanzar("agua", ["linea_z", "linea_z", "linea_z"], Vector3(26.9, 0.0, 17.1), Vector3.FORWARD, 90)
	_ok("3.6 un muro ancho apaga las tres de una vez", _encendidas() == 0 and bool(lec.get_meta("de_una", false)), "quedan %d" % _encendidas())
	await _rearmar_lumbres()
	await _haz("agua", Vector3(26.9, 0.0, 17.2), Vector3(23.6, 5.5, 15.0), Vector3(30.2, 5.5, 15.0), 120)
	_ok("3.7 el haz de agua barriendo la fila apaga las tres", _encendidas() == 0, "quedan %d" % _encendidas())
	await _rearmar_lumbres()
	for p: Vector3 in lec.LUMBRES:
		await _lanzar("agua", [], p + Vector3(0.0, 0.0, 1.3), Vector3.FORWARD)
	_ok("3.8 con el toque, una a una", _encendidas() == 0, "quedan %d" % _encendidas())
	# Nunca sin salida: la tinta vuelve sola.
	var tinta: Variant = _lz().tinta
	tinta.actual = 0.0
	tinta.frascos = 0
	await _frames(300)
	_ok("3.9 con la tinta a cero y sin frascos, se recupera sola: %.1f" % tinta.actual, tinta.actual > 5.0)


# ---- 3b · llenar ------------------------------------------------------------------------------------------------------------------

func _llenar() -> void:
	await _montar(true, "corral")
	var lec := _lec()
	var a: Node = lec.abrevadero
	var sur := Vector3(42.1, 0.0, 42.6)
	var jabali := current_scene.get_node("Corrales/CorralGrande/JabaliManso") as Node3D
	await _lanzar("fuego", ["flecha"], sur, Vector3.FORWARD)
	_ok("4.1 nada: el fuego no lo llena", a.nivel == 0.0 and not a.lleno)
	await _lanzar("agua", ["flecha"], sur, Vector3.FORWARD)
	_ok("4.2 una flecha de agua lo llena un cuarto: %.2f" % a.nivel, is_equal_approx(a.nivel, 0.25))
	await _frames(90)
	_ok("4.3 y el agua se queda donde está: %.2f" % a.nivel, is_equal_approx(a.nivel, 0.25))
	for i in 3:
		await _lanzar("agua", ["flecha"], sur, Vector3.FORWARD)
	_ok("4.4 cuatro flechas lo llenan", a.lleno and LeccionAgua.hecho(LeccionAgua.LLENAR), "%.2f" % a.nivel)
	await _frames(240)
	_ok("4.5 los dos animales van a beber: jabalí %s, cerdo %s" % [jabali.global_position, current_scene.get_node("Corrales/CorralGrande/Cerdo").global_position],
		jabali.global_position.distance_to(_suelo(lec.BEBEDEROS["JabaliManso"])) < 0.4 and (current_scene.get_node("Corrales/CorralGrande/Cerdo") as Node3D).global_position.distance_to(_suelo(lec.BEBEDEROS["Cerdo"])) < 0.4)
	await _mid_en(sur)
	await _frames(90)
	_ok("4.6 bebiendo, el jabalí no huye de Mid", jabali.global_position.distance_to(_suelo(lec.BEBEDEROS["JabaliManso"])) < 0.4, str(jabali.global_position))
	await _vaciar()
	for i in 4:
		await _lanzar("agua", [], Vector3(42.1, 0.0, 41.5), Vector3.FORWARD)
	_ok("4.7 cuatro toques desde la cerca lo llenan", a.lleno, "%.2f" % a.nivel)
	await _vaciar()
	var mira := Vector3(a.global_position.x, a.global_position.y + 0.3, a.global_position.z)
	await _haz("agua", sur, mira, mira, 75)
	_ok("4.8 el haz mantenido lo llena de una vez", a.lleno, "%.2f" % a.nivel)
	await _vaciar()
	await _lanzar("agua", ["linea_z"], Vector3(42.1, 0.0, 41.8), Vector3.FORWARD, 90)
	_ok("4.9 un muro de agua que lo toque también echa agua: %.2f" % a.nivel, a.nivel >= 0.249)
	await _mid_en(Vector3(42.1, 0.0, 43.0))
	_ok("4.10 el corral sigue cerrado", await _empujar(Vector3(42.1, 0.0, 41.6), Vector3.FORWARD, func(p: Vector3) -> bool: return p.z > 40.3))


# ---- 3c · partir ------------------------------------------------------------------------------------------------------------------

func _golpear_pena(elemento: String, glifos: Array) -> void:
	var desde := Vector3(33.4, 0.0, 54.05) if not glifos.is_empty() else Vector3(34.0, 0.0, 54.05)
	await _lanzar(elemento, glifos, desde, Vector3.RIGHT, 30)


func _partir() -> void:
	var pares := [["flecha y flecha", ["flecha"], ["flecha"]], ["haz y haz", ["linea_x"], ["linea_x"]], ["haz y flecha", ["linea_x"], ["flecha"]],
		["toque y toque", [], []], ["muro y muro", ["linea_z"], ["linea_z"]]]
	await _montar(true, "camino")
	var pena: MuroAgrietado3D = _lec().pena
	await _golpear_pena("agua", ["flecha"])
	_ok("5.1 nada: el agua sola no la parte", not pena.roto_ya and not pena.caliente)
	await _golpear_pena("fuego", ["flecha"])
	_ok("5.2 el fuego solo la pone al rojo y no la parte", pena.caliente and not pena.roto_ya)
	await _frames(270)
	_ok("5.3 a los 8 s se enfría", not pena.caliente and not pena.roto_ya)
	await _golpear_pena("agua", ["flecha"])
	_ok("5.4 nada: agua ya fría, no", not pena.roto_ya)
	for i in pares.size():
		if i > 0:
			await _montar(true, "camino")
			pena = _lec().pena
		await _golpear_pena("fuego", pares[i][1])
		var roja := pena.caliente
		await _golpear_pena("agua", pares[i][2])
		_ok("5.%d %s la parten" % [5 + i, pares[i][0]], roja and pena.roto_ya and LeccionAgua.hecho(LeccionAgua.PARTIR), "al rojo %s, rota %s" % [roja, pena.roto_ya])
	var maq: Node = current_scene.get_node("Maqueta")
	_ok("5.10 la salida está detrás, en (17,23), y enseña el final", maq.celda_gondemunde == Vector2i(17, 23) and maq.salida_gondemunde != null
		and maq.salida_gondemunde.get_script() == FinDemo.FinSalida, str(maq.celda_gondemunde))
	await _mid_en(Vector3(33.0, 0.0, 54.05))
	var paso := await _empujar(Vector3(33.0, 0.0, 54.05), Vector3.RIGHT, func(p: Vector3) -> bool: return p.x > 38.0 and maq.salida_gondemunde.veces > 0, 300)
	_ok("5.11 partida, Mid pasa andando y pisa la salida", maq.salida_gondemunde.veces > 0 or paso, str(_visita()._mid.position))


# ---- 4 · no se rodea --------------------------------------------------------------------------------------------------------------

## Pone a Mid en `desde` y mantiene la tecla hacia `dir`. Devuelve si `bien` sigue siendo cierto en todos los fotogramas (o si llega a serlo, con `hasta_que` = true).
func _empujar(desde: Vector3, dir: Vector3, bien: Callable, llegar: int = 0) -> bool:
	await _mid_en(desde)
	var mid: Jugador3D = _visita()._mid
	var res := true
	_teclas(dir)
	for i in (llegar if llegar > 0 else 75):
		await process_frame
		if llegar > 0 and bien.call(mid.position):
			_teclas(Vector3.ZERO)
			return true
		if llegar == 0 and not bien.call(mid.position):
			res = false
			break
	_teclas(Vector3.ZERO)
	await _frames(4)
	return res and llegar == 0


func _teclas(d: Vector3) -> void:
	for t in [[KEY_W, d.z < -0.2], [KEY_S, d.z > 0.2], [KEY_A, d.x < -0.2], [KEY_D, d.x > 0.2]]:
		var k := InputEventKey.new()
		k.keycode = t[0]
		k.physical_keycode = t[0]
		k.pressed = t[1]
		Input.parse_input_event(k)


func _rodeos() -> void:
	await _montar(true, "camino")
	var x: float = _lec().X_LINEA
	var al_oeste := func(p: Vector3) -> bool: return p.x < x + 0.4
	# Control: la tecla mueve a Mid de verdad (si no, «no pasa» no diría nada).
	await _mid_en(Vector3(31.0, 0.0, 57.5))
	var antes: float = _visita()._mid.position.x
	await _empujar(Vector3(31.0, 0.0, 57.5), Vector3.RIGHT, al_oeste)
	_ok("6.0 control: empujando a la derecha la tecla mueve a Mid (%.1f → %.1f)" % [antes, _visita()._mid.position.x], _visita()._mid.position.x > antes + 1.5)
	var colados := []
	var llegan := []
	var z := 50.0
	while z <= 70.8:
		for dir: Vector3 in [Vector3.RIGHT, Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.0, -1.0)]:
			if not await _empujar(Vector3(x - 1.5, 0.0, z), dir, al_oeste):
				colados.append("%.1f %s → %s" % [z, dir, _visita()._mid.position])
			if dir == Vector3.RIGHT:
				llegan.append(snappedf(_visita()._mid.position.x, 0.1))
		z += 1.15
	_ok("6.1 empujando a lo largo de toda la línea (recto y en diagonal) no se cruza", colados.is_empty(), "; ".join(colados.slice(0, 6)))
	print("   hasta dónde llega empujando en recto, cada 1,15 u desde z 50: ", llegan)
	var pegada := llegan.filter(func(v: float) -> bool: return v > x - 1.25).size()
	_ok("6.1b en casi toda la línea Mid llega a tocar las rocas (%d de %d)" % [pegada, llegan.size()], pegada >= llegan.size() / 2)
	var colados2 := []
	for z2 in [52.9, 53.05, 55.05, 55.2]:
		for dir: Vector3 in [Vector3.RIGHT, Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.0, -1.0)]:
			if not await _empujar(Vector3(x - 1.5, 0.0, z2), dir, al_oeste):
				colados2.append("%.2f %s → %s" % [z2, dir, _visita()._mid.position])
	_ok("6.2 ni por las juntas con la peña", colados2.is_empty(), "; ".join(colados2.slice(0, 6)))
	for i in 2:
		var px := x - 1.6 - i * 2.0
		var colado := not await _empujar(Vector3(px, 0.0, 50.0), Vector3(1.0, 0.0, -0.6), al_oeste)
		_ok("6.%d ni pegada a la empalizada (desde x %.1f)" % [3 + i, px], not colado, str(_visita()._mid.position))
	var maq: Node = current_scene.get_node("Maqueta")
	# El rodeo por detrás del castro, por fuera de la empalizada (01/01/2027): cerrado al norte, también pegada al borde del mapa.
	var xn: float = maq._anillo.centro.x
	var al_oeste_norte := func(p: Vector3) -> bool: return p.x < xn + 0.4
	await _empujar(Vector3(xn - 5.0, 0.0, 1.2), Vector3.RIGHT, al_oeste_norte)
	_ok("6.5a control: por detrás del castro se anda hasta las rocas (x %.1f)" % _visita()._mid.position.x, _visita()._mid.position.x > xn - 3.5)
	var colados3 := []
	var z3 := 0.3
	while z3 < maq._anillo.centro.z - maq._anillo.radio - 0.3:
		for dir: Vector3 in [Vector3.RIGHT, Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.0, -1.0)]:
			if not await _empujar(Vector3(xn - 1.5, 0.0, z3), dir, al_oeste_norte):
				colados3.append("%.1f %s → %s" % [z3, dir, _visita()._mid.position])
		z3 += 0.5
	_ok("6.5b y no se pasa al otro lado", colados3.is_empty(), "; ".join(colados3.slice(0, 6)))
	_ok("6.5 la salida existe y queda al otro lado de la línea", maq.salida_gondemunde != null and (maq.celda_gondemunde.x + 0.5) * Terreno3D.casilla > x + 1.0)
	var entrada := current_scene.get_node(HiloDemo.ENTRADA_DESDE_GONDEMUNDE) as Node3D
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.3
	forma.transform.origin = entrada.global_position + Vector3(0.0, 0.7, 0.0)
	var choques: Array = root.world_3d.direct_space_state.intersect_shape(forma).filter(func(h: Dictionary) -> bool: return not _visita()._mid.is_ancestor_of(h.collider) and h.collider != _visita()._mid)
	_ok("6.6 la entrada desde_gondemunde deja a Mid en un sitio libre", choques.is_empty() and entrada.global_position.x < x, str(choques))


# ---- 5 · por adelantado, fuera de orden y al cargar -------------------------------------------------------------------------------

func _cargas() -> void:
	# Resolver antes de que llegue, y fuera de orden: el abrevadero primero.
	await _montar(true)
	var lec := _lec()
	lec.abrevadero.llenar_chorro(9.0, "agua")
	_ok("7.1 resolver el abrevadero antes que las lumbres queda apuntado", LeccionAgua.hecho(LeccionAgua.LLENAR) and LeccionAgua.siguiente() == LeccionAgua.APAGAR)
	await _lanzar_tres()
	await _mid_en(Vector3(24.2, 0.0, 16.8))
	await _hasta(func() -> bool: return lec.comentados.has(LeccionAgua.APAGAR), 600)
	_ok("7.2 al llegar comenta lo hecho: «%s»" % _visita()._dialogo.text, String(_visita()._dialogo.text) == lec.FRASE_DE_VARIAS)
	await _hasta(func() -> bool: return lec.destino == LeccionAgua.LLENAR, 300)
	_ok("7.3 llega al corral ya lleno y lo comenta", await _andar_a(LeccionAgua.LLENAR) and await _hasta(func() -> bool: return String(_visita()._dialogo.text) == lec.FRASE_LLENO, 300),
		String(_visita()._dialogo.text))
	# La peña partida antes de tiempo: va derecha al camino.
	await _montar(true)
	lec = _lec()
	await _hasta(func() -> bool: return lec.marimanta != null, 120)
	lec.pena.calentar()
	lec.pena.romper()
	await _hasta(func() -> bool: return lec.destino == LeccionAgua.PARTIR, 120)
	_ok("7.4 con la peña ya partida va al camino", lec.destino == LeccionAgua.PARTIR and lec.objetivo() == "")
	# Cargar con todo puesto.
	await _montar(true, "hoja")
	lec = _lec()
	await _frames(90)
	_ok("7.5 cargando con los tres pasos hechos: sin Marimanta fuera y con la del despacho", lec.marimanta == null and not lec.fuera() and lec.pena == null)
	_ok("7.6 las lumbres apagadas y sin reencenderse, el abrevadero lleno", _encendidas() == 0 and lec.lumbres.all(func(l: Node) -> bool: return l.solo_mecha)
		and lec.abrevadero.lleno and lec.abrevadero.nivel == 1.0)
	var peana: Vector2i = Maqueta.CELDA_PENA
	_ok("7.7 el hueco de la peña está libre", not Terreno3D.bloqueada(peana))
	await _mid_en(Vector3(33.0, 0.0, 54.05))
	_ok("7.8 y se pasa andando", await _empujar(Vector3(33.0, 0.0, 54.05), Vector3.RIGHT, func(p: Vector3) -> bool: return p.x > 37.0, 240), str(_visita()._mid.position))
	var jabali := current_scene.get_node("Corrales/CorralGrande/JabaliManso") as Node3D
	_ok("7.9 los animales están bebiendo", jabali.global_position.distance_to(_suelo(lec.BEBEDEROS["JabaliManso"])) < 0.4, str(jabali.global_position))
	await _montar(true, "camino")
	lec = _lec()
	await _hasta(func() -> bool: return lec.marimanta != null, 120)
	_ok("7.10 cargando a medias sigue por la parada pendiente", _encendidas() == 0 and lec.abrevadero.lleno and lec.pena != null and lec.comentados.size() == 2)


# ---- 6 · la escena que abre tools\probar_leccion_agua.cmd -----------------------------------------------------------------------------

func _pulsar(tecla: Key) -> bool:
	var vieja: Node = current_scene
	var k := InputEventKey.new()
	k.keycode = tecla
	k.physical_keycode = tecla
	k.pressed = true
	get_root().push_input(k)
	return await _hasta(func() -> bool: return current_scene != null and current_scene != vieja and bool(current_scene.get("lista")), 1500)


func _teclas_de_la_escena() -> void:
	Probar.parada = ""
	change_scene_to_file("res://escenas/PruebaLeccionAgua.tscn")
	await process_frame
	_ok("7.1 la escena arranca en la torre", await _hasta(func() -> bool: return current_scene != null and bool(current_scene.get("lista")), 1500) and Probar.parada == "torre")
	Flags.i().poner(LeccionAgua.APAGAR)
	_ok("7.2 F6 reinicia la misma parada, sin nada hecho", await _pulsar(KEY_F6) and Probar.parada == "torre" and LeccionAgua.activa and not LeccionAgua.hecho(LeccionAgua.APAGAR))
	for donde in ["corral", "camino", "hoja", "torre"]:
		_ok("7.3 F7 pasa a «%s»" % donde, await _pulsar(KEY_F7) and Probar.parada == donde and LeccionAgua.activa, Probar.parada)
		if donde == "hoja":
			_ok("7.4 en la hoja, el encargo está listo para entregar", EncargoMarimanta.listo_para_entregar())
