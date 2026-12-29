extends SceneTree
## BALANCE DEL COMBATE (27/12/2026, `nucleo/balance_combate.gd`; R1, R2, R3 y R5 de docs/REPASO_ENEMIGOS_Y_DANO_2026-12-27.md). Cada regla apagada y encendida.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_balance_combate.gd
## Mundo falso y enemigos `Combate3D` de verdad (con su modelo, para que puedan caer), sin física propia: los relojes del derribo, del sigilo y la IA se avanzan a mano.
## Las zonas de llama sí corren solas cuando se lanza el hechizo por el camino de la jugadora.

const Balance = preload("res://nucleo/balance_combate.gd")

class MundoFalso extends Node3D:
	var estilo := ""
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass

class JugadorFalso extends Jugador3D:
	func recibir_dano(_cantidad: float, _desde: Vector3 = Vector3.ZERO, _atraviesa_guardia: bool = false) -> void:
		pass
	func dano_ambiental(_cantidad: float, _elemento: String = "") -> float:
		return 0.0

const LADO: int = 20
const SALIDA: Vector2i = Vector2i(3, 8)
const DELANTE: Vector2i = Vector2i(6, 8)
const DT: float = 1.0 / 30.0
const VIDA: float = 1000.0

var _fallos: int = 0
var _dichos: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_dichos += 1
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _c(a: float, b: float) -> bool:
	return absf(a - b) < 0.02


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	Estado.nuevo()
	await process_frame
	var antes: Array = Balance.valores()
	Balance.poner_todos(false)
	await _llama()
	_derribo()
	await _huida()
	_agua()
	_asesino()
	_loberno()
	Balance.poner(antes)
	_ok("z los interruptores quedan como estaban", Balance.valores() == antes)
	print("COMPROBACIONES: %d · FALLOS: %d" % [_dichos, _fallos])
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	CoordinadorEncuentro.reiniciar()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	if Terreno3D.estados != null:
		Terreno3D.estados.limpiar()
	Combate3D.olvidar_fuego()
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_jug.position = _centro(SALIDA)
	_jug.pj = Pj3D.new()
	_m.add_child(_jug.pj)
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)


func _centro(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c))


func _enemigo(c: Vector2i = DELANTE, modelo_id: String = "goblin_warrior_chibi") -> Combate3D:
	var modelo := Pj3D.new()
	_m.add_child(modelo)
	modelo.cargar(modelo_id)
	modelo.set_alto(0.85)
	modelo.position = _centro(c)
	var e: Combate3D = Combate3D.equipar(modelo, _m, _jug, _l)
	e.set_physics_process(false)
	e.altura = 0.85
	e.position = _centro(c)
	e.casa = e.position
	e.vida_max = VIDA
	e.health = VIDA
	return e


func _hechizo(elemento: String, glifos: Dictionary = {}) -> Hechizo:
	var runa: RuneData = load("res://nucleo/%s_rune.tres" % elemento) as RuneData
	return Hechizo.construir(runa, glifos)


## Una zona de llama a mano sobre `c`, de un lanzamiento cuya cuenta es `cuenta`; `e` ya recibió el golpe de entrada.
func _zona(e: Combate3D, cuenta: Dictionary) -> Lanzador3D.ZonaV2:
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = _l
	z.rune = load("res://nucleo/fire_rune.tres") as RuneData
	z.elemento = "fuego"
	z.dir = Vector3.RIGHT
	z.origen = _jug.position
	z.dano_periodico = 40.0
	z.intervalo = 0.25
	z.sin_dano_propio = true
	z.celdas[Terreno3D.celda_de(e.position)] = true
	z.tocados[e.get_instance_id()] = true
	z.llama = cuenta
	z.vida = 3.0
	_m.add_child(z)
	return z


func _pulsar(z: Lanzador3D.ZonaV2, veces: int) -> void:
	for i in range(veces):
		HechizoVivo.pulso_plasma(_l, z)


func _quitado(e: Combate3D) -> float:
	return VIDA - e.health


## Lanza una flecha de fuego de verdad (o una ráfaga de `copias`) y espera a que la llama se apague. Devuelve lo que quitó.
func _flecha_de_verdad(copias: int = 1, lanzamientos: int = 1) -> float:
	_montar()
	var e: Combate3D = _enemigo()
	e.enraizado = 999.0                                  # no se mueve: queda dentro de la llama
	await physics_frame
	await physics_frame
	for i in range(lanzamientos):
		var h: Hechizo = _hechizo("fire", {"flecha": 1})
		if copias > 1:
			h.rafaga = true
			h.copias = copias
			h.intervalo_copias = 0.2
		_l.lanzar_hechizo(h, _jug.position + Vector3(0.0, 0.8, 0.0), Vector3.RIGHT)
		for f in range(150):
			await physics_frame
	return _quitado(e)


func _llama() -> void:
	_montar()
	var e: Combate3D = _enemigo()
	_pulsar(_zona(e, {}), 12)
	_ok("R1 apagado: 12 pulsos de 10 quitan 120", _c(_quitado(e), 120.0), "%.2f" % _quitado(e))
	Balance.LLAMA_CON_TOPE = true
	_montar()
	e = _enemigo()
	var cuenta: Dictionary = {}
	_pulsar(_zona(e, cuenta), 12)
	_ok("R1 encendido: una zona quita justo 12", _c(_quitado(e), 12.0), "%.2f" % _quitado(e))
	_pulsar(_zona(e, cuenta), 8)
	_ok("R1 otra zona del mismo lanzamiento no suma", _c(_quitado(e), 12.0), "%.2f" % _quitado(e))
	_pulsar(_zona(e, {}), 8)
	_ok("R1 otro lanzamiento suma otros 12", _c(_quitado(e), 24.0), "%.2f" % _quitado(e))
	var e2: Combate3D = _enemigo(Vector2i(8, 8))
	_pulsar(_zona(e2, cuenta), 8)
	_ok("R1 cada enemigo lleva su cuenta", _c(_quitado(e2), 12.0), "%.2f" % _quitado(e2))
	_montar()
	e = _enemigo()
	e.elemental = true
	_pulsar(_zona(e, {}), 8)
	_ok("R1 el elemental no tiene tope", not e.llama_con_tope() and _quitado(e) > 50.0, "%.2f" % _quitado(e))
	_montar()
	e = _enemigo()
	e._cv2 = CanouroV2.nuevo(e)
	e.vida_max = VIDA
	e.health = VIDA
	_pulsar(_zona(e, {}), 8)
	_ok("R1 el Canouro no tiene tope", not e.llama_con_tope() and _quitado(e) > 30.0, "%.2f" % _quitado(e))

	# por el camino de la jugadora
	Balance.LLAMA_CON_TOPE = false
	var sin: float = await _flecha_de_verdad()
	Balance.LLAMA_CON_TOPE = true
	var con: float = await _flecha_de_verdad()
	_montar()
	var impacto: float = _dano_de(_enemigo(), _hechizo("fire", {"flecha": 1}))
	_ok("R1 flecha lanzada: sin tope la llama quita 30 (tres pulsos); con tope, 12", _c(sin, impacto + 30.0) and _c(con, impacto + 12.0), "impacto %.1f · sin %.1f · con %.1f" % [impacto, sin, con])
	var dos: float = await _flecha_de_verdad(1, 2)
	_ok("R1 dos flechas lanzadas: dos impactos y dos topes", _c(dos, con * 2.0), "%.1f" % dos)
	var rafaga: float = await _flecha_de_verdad(2)
	_ok("R1 ráfaga de 2 copias: un solo tope", _c(rafaga, impacto * 2.0 + 12.0), "%.1f (impacto %.1f)" % [rafaga, impacto])
	Balance.LLAMA_CON_TOPE = false


## Derriba a `e` con una flecha ligera y avanza su reloj hasta que está de pie.
func _derribar_y_levantar(e: Combate3D) -> void:
	e.golpe(_hechizo("fire", {"flecha": 1}), Vector3.RIGHT)
	var i: int = 0
	while e.en_empujado() and i < 600:
		e._avanzar_empujado(DT)
		i += 1
	e._empuje = Vector3.ZERO
	e.interrupcion = 0.0
	e.quemando = 0.0
	e._hitstop = 0.0
	e.position = _centro(DELANTE)


func _atacando(e: Combate3D) -> void:
	e._ataque = 1.0
	e._golpe_pendiente = true


func _derribo() -> void:
	var ligero: Hechizo = _hechizo("fire", {"flecha": 1})
	var medio: Hechizo = _hechizo("fire", {"flecha": 1, "retardo": 2})
	_ok("R2 la flecha es ligera y con dos Cargas, media", ligero.nivel_dano == Dano.LIGERA and medio.nivel_dano == Dano.MEDIA, "%d %d" % [ligero.nivel_dano, medio.nivel_dano])

	_montar()
	var e: Combate3D = _enemigo()
	_derribar_y_levantar(e)
	_atacando(e)
	e.golpe(ligero, Vector3.RIGHT)
	_ok("R2 apagado: el segundo golpe ligero lo tumba y le corta el ataque", e.en_empujado() and e._ataque <= 0.0 and e.interrupcion > 0.0 and e._t_firme <= 0.0)

	Balance.DERRIBO_FIRME = true
	_montar()
	e = _enemigo()
	e.golpe(ligero, Vector3.RIGHT)
	_ok("R2 el primer golpe tumba como hoy", e.en_empujado())
	while e.en_empujado():
		e._avanzar_empujado(DT)
	_ok("R2 al levantarse queda firme %.0f s" % Balance.FIRME_S, _c(e._t_firme, Balance.FIRME_S), "%.2f" % e._t_firme)
	e._empuje = Vector3.ZERO
	e.interrupcion = 0.0
	e.quemando = 0.0
	e.anim_orden = ""
	_atacando(e)
	var vida: float = e.health
	e.golpe(ligero, Vector3.RIGHT)
	_ok("R2 firme: un golpe ligero hiere, prende y empuja, sin tumbar ni cortar",
		e.health < vida and e.quemando > 0.0 and e._empuje.length() > 0.1 and not e.en_empujado() and e._ataque > 0.0 and e._golpe_pendiente and e.interrupcion <= 0.0,
		"vida -%.1f · empuje %.2f · interrupción %.2f · ataque %.2f" % [vida - e.health, e._empuje.length(), e.interrupcion, e._ataque])
	_ok("R2 firme y atacando: sin clip «hit»", e.anim_orden != "hit")
	e.golpe(medio, Vector3.RIGHT)
	_ok("R2 firme: un golpe de nivel medio sí tumba y corta", e.en_empujado() and e._ataque <= 0.0 and e.interrupcion > 0.0)

	_montar()
	e = _enemigo()
	_derribar_y_levantar(e)
	_atacando(e)
	e.recibir_golpe_cuerpo(Vector3.RIGHT, 5.0, 12.0)
	_ok("R2 firme: el golpe F tumba y corta", e.en_empujado() and e._ataque <= 0.0 and e.interrupcion > 0.0)

	_montar()
	e = _enemigo()
	_derribar_y_levantar(e)
	_atacando(e)
	e.golpe(_hechizo("lightning", {"flecha": 1}), Vector3.RIGHT)
	_ok("R2 firme: un golpe ligero que aturde corta como siempre", e.stun_timer > 0.0 and e.interrupcion > 0.0)

	_montar()
	e = _enemigo()
	_derribar_y_levantar(e)
	for i in range(int((Balance.FIRME_S + 0.2) / DT)):
		e._avanzar_empujado(DT)
	e.golpe(ligero, Vector3.RIGHT)
	_ok("R2 pasados los %.0f s vuelve a caer" % Balance.FIRME_S, e.en_empujado())
	Balance.DERRIBO_FIRME = false


## La llama a sus pies: ¿echa a correr?
func _huida() -> void:
	for encendido in [false, true]:
		Balance.DERRIBO_FIRME = encendido
		_montar()
		var e: Combate3D = _enemigo()
		var z: Lanzador3D.ZonaV2 = _zona(e, {})
		_l._zonas_v2.append(z)
		await physics_frame
		e.interrupcion = 0.0
		var teme: bool = e.teme_fuego()
		_pulsar(z, 1)
		var corte: float = e.interrupcion
		e._ia(DT)
		e._ia(DT)
		if encendido:
			_ok("R2 encendido: el pulso no lo interrumpe y huye de la llama", teme and corte <= 0.0 and e._huida > 0.0 and not e._dano_continuo, "interrupción %.2f · huida %.2f" % [corte, e._huida])
		else:
			_ok("R2 apagado: el pulso lo interrumpe y no huye", teme and corte > 0.0 and e._huida <= 0.0, "interrupción %.2f · huida %.2f" % [corte, e._huida])
		_montar()
		e = _enemigo()
		e.health = 5.0
		_pulsar(_zona(e, {}), 1)
		_ok("R2 (%s): la marca de continuo queda quitada aunque muera" % ("encendido" if encendido else "apagado"), e.muerto and not e._dano_continuo)
	_montar()
	var g: Combate3D = _enemigo()
	_ok("R2 la llama es continua para un goblin", g.llama_continua())
	Balance.DERRIBO_FIRME = false


func _dano_de(e: Combate3D, h: Hechizo) -> float:
	return float(e.decidir_golpe(h)["dano"])


func _agua() -> void:
	_montar()
	var e: Combate3D = _enemigo()
	var agua: float = _dano_de(e, _hechizo("water", {"flecha": 1}))
	e.mojado = 3.0
	var fuego_mojado: float = _dano_de(e, _hechizo("fire", {"flecha": 1}))
	e.mojado = 0.0
	var fuego: float = _dano_de(e, _hechizo("fire", {"flecha": 1}))
	e.quemando = 3.0
	var agua_ardiendo: float = _dano_de(e, _hechizo("water", {"flecha": 1}))
	_ok("R3 apagado: agua %.1f (7,6), sin vapor" % agua, _c(agua, 7.6) and _c(fuego_mojado, fuego) and _c(agua_ardiendo, agua), "fuego sobre mojado %.1f · agua sobre ardiendo %.1f" % [fuego_mojado, agua_ardiendo])

	Balance.AGUA_VALE = true
	e.quemando = 0.0
	var agua2: float = _dano_de(e, _hechizo("water", {"flecha": 1}))
	_ok("R3 encendido: agua 11,2 contra defensa 2", _c(agua2, 11.2) and _c(e.defensa, 2.0), "%.2f" % agua2)
	e.mojado = 3.0
	var v1: float = _dano_de(e, _hechizo("fire", {"flecha": 1}))
	e.mojado = 0.0
	e.quemando = 3.0
	var v2: float = _dano_de(e, _hechizo("water", {"flecha": 1}))
	_ok("R3 vapor en los dos sentidos: +12 tras la defensa", _c(v1, fuego + 12.0) and _c(v2, agua2 + 12.0), "%.2f %.2f" % [v1, v2])
	var antes: float = e.health
	e.golpe(_hechizo("water", {"flecha": 1}), Vector3.RIGHT)
	_ok("R3 el golpe aplica lo que dice la decisión", _c(antes - e.health, v2), "%.2f" % (antes - e.health))
	e.quemando = 3.0
	var previsto: float = float(e.prever_golpe(_hechizo("water", {"flecha": 1}), Vector3.RIGHT)["dano"])
	_ok("R3 la previsión enseña el vapor", _c(previsto, v2), "%.2f" % previsto)
	e.elemental = true
	e.mojado = 3.0
	e.quemando = 0.0
	var jefe: float = _dano_de(e, _hechizo("fire", {"flecha": 1}))
	Balance.AGUA_VALE = false
	var jefe_apagado: float = _dano_de(e, _hechizo("fire", {"flecha": 1}))
	Balance.AGUA_VALE = true
	_ok("R3 sin vapor contra el elemental", _c(jefe, jefe_apagado), "%.2f %.2f" % [jefe, jefe_apagado])

	for encendido in [false, true]:
		Balance.AGUA_VALE = encendido
		_montar()
		var limo: Limo3D = Limo3D.crear(_m, _centro(DELANTE), "fuego")
		limo.set_physics_process(false)
		var r: float = limo.multiplicador("agua")
		if encendido:
			_ok("R3 encendido: el limo de fuego es débil al agua (×2)", _c(r, 2.0), "%.2f" % r)
		else:
			_ok("R3 apagado: el limo de fuego recibe el agua como antes", _c(r, 1.0), "%.2f" % r)
	Balance.AGUA_VALE = false


func _asesino_nuevo() -> Combate3D:
	_montar()
	Mundo3D.apagar_luces()
	var e: Combate3D = _enemigo(DELANTE, "goblin_asesino")
	return e


func _ticks(e: Combate3D, segundos: float) -> void:
	for i in range(int(round(segundos / DT))):
		e._sigilo.tick(DT)


func _asesino() -> void:
	var flecha: Hechizo = _hechizo("fire", {"flecha": 1})
	var piedra: Hechizo = _hechizo("earth", {"flecha": 1})
	var e: Combate3D = _asesino_nuevo()
	_ticks(e, 1.0)
	var base: float = _dano_de(e, piedra)
	_atacando(e)
	_ok("R5 apagado: oculto recibe el golpe entero y no se sorprende", e._sigilo != null and e._sigilo.oculto() and base > 5.0 and not e._sigilo.sorprendido(), "%.2f" % base)

	Balance.ASESINO_SORPRENDIDO = true
	_ok("R5 oculto recibe la mitad", _c(_dano_de(e, piedra), base * 0.5), "%.2f de %.2f" % [_dano_de(e, piedra), base])
	var antes: float = e.health
	e.golpe(piedra, Vector3.RIGHT)
	_ok("R5 un golpe de otro elemento no lo sorprende", _c(antes - e.health, base * 0.5) and not e._sigilo.sorprendido())

	e = _asesino_nuevo()
	_ticks(e, 1.0)
	var f_base: float = _dano_de(e, flecha) * 2.0
	_atacando(e)
	antes = e.health
	e.golpe(flecha, Vector3.RIGHT)
	_ok("R5 el fuego que lo descubre quita la mitad, le corta el ataque y lo sorprende", _c(antes - e.health, f_base * 0.5) and e._sigilo.sorprendido() and e._ataque <= 0.0, "%.2f de %.2f" % [antes - e.health, f_base])
	_ok("R5 sorprendido: ×1,5", _c(_dano_de(e, piedra), base * 1.5), "%.2f" % _dano_de(e, piedra))
	e.interrupcion = 0.0
	e._empuje = Vector3.ZERO
	e._fase_empuje = Combate3D.FASE_NINGUNA
	e.estado = "persigue"
	e.objetivo = _jug
	var sitio: Vector3 = e.position
	e._ia(DT)
	_ok("R5 sorprendido no anda ni ataca", e.moviendo == 0 and e._ataque <= 0.0 and e._carga <= 0.0 and e.position.distance_to(sitio) < 0.01)
	_ticks(e, Balance.ASESINO_SORPRESA_S + 0.2)
	_ok("R5 pasado 1 s se le pasa", not e._sigilo.sorprendido() and _c(_dano_de(e, piedra), base))
	e.golpe(flecha, Vector3.RIGHT)
	_ok("R5 una sola vez: ya revelado, otro fuego no lo sorprende", not e._sigilo.sorprendido())
	e.quemando = 0.0
	_ticks(e, AsesinoSigilo.T_REVELADO + 2.0)
	e.golpe(flecha, Vector3.RIGHT)
	_ok("R5 vuelto a esconder, se le puede sorprender otra vez", e._sigilo.sorprendido())

	e = _asesino_nuevo()
	_ticks(e, 1.0)
	_atacando(e)
	e.quemando = 2.0                     # la luz (él mismo ardiendo) por `tick`
	_ticks(e, DT)
	_ok("R5 revelado por la luz: también se sorprende", e._sigilo.sorprendido() and e._ataque <= 0.0)
	Balance.ASESINO_SORPRENDIDO = false


func _loberno_nuevo() -> Combate3D:
	_montar()
	_jug.position = _centro(Vector2i(2, 8))
	var e: Combate3D = _enemigo(DELANTE, "loberno")
	if e._salto == null:
		return e
	e._salto._empezar(_jug)
	return e


func _cortado(e: Combate3D) -> bool:
	return e.interrupcion > 0.0 or e.stun_timer > 0.0 or not e._salto.activo() or e.en_empujado()


func _loberno() -> void:
	var ligero: Hechizo = _hechizo("fire", {"flecha": 1})
	var medio: Hechizo = _hechizo("fire", {"flecha": 1, "retardo": 2})
	var e: Combate3D = _loberno_nuevo()
	_ok("R5 el loberno lleva salto y está agazapado", e._salto != null and e._salto.fase == LobernoSalto.Fase.AGAZAPADO)
	if e._salto == null:
		return
	e.golpe(ligero, Vector3.RIGHT)
	e._ia(DT)
	_ok("R5 apagado: un golpe ligero le corta el salto", e._salto.fase == LobernoSalto.Fase.LIBRE)

	Balance.LOBERNO_VENDIDO = true
	for fase in [LobernoSalto.Fase.AGAZAPADO, LobernoSalto.Fase.VUELO]:
		e = _loberno_nuevo()
		if fase == LobernoSalto.Fase.VUELO:
			e._salto._despegar()
		var vida: float = e.health
		e.golpe(ligero, Vector3.RIGHT)
		var nombre: String = "agazapado" if fase == LobernoSalto.Fase.AGAZAPADO else "en el aire"
		_ok("R5 %s: el golpe ligero hiere y prende sin cortar, mover ni tumbar" % nombre,
			e.health < vida and e.quemando > 0.0 and not _cortado(e) and e._salto.fase == fase and e._empuje.length() < 0.001,
			"vida -%.1f · interrupción %.2f · empuje %.2f" % [vida - e.health, e.interrupcion, e._empuje.length()])
	var i: int = 0
	while e._salto.fase != LobernoSalto.Fase.DESCANSO and i < 120:
		e._hitstop = 0.0
		e._ia(DT)
		i += 1
	_ok("R5 tras el golpe ligero aterriza y da", e._salto.fase == LobernoSalto.Fase.DESCANSO and e._salto.aciertos == 1, "fase %d · aciertos %d" % [e._salto.fase, e._salto.aciertos])
	e.quemando = 0.0
	var v: float = _dano_de(e, ligero)
	Balance.LOBERNO_VENDIDO = false
	var v0: float = _dano_de(e, ligero)
	Balance.LOBERNO_VENDIDO = true
	_ok("R5 vendido tras caer: ×1,5", _c(v, v0 * 1.5), "%.2f de %.2f" % [v, v0])

	e = _loberno_nuevo()
	e.recibir_golpe_cuerpo(Vector3.RIGHT, 5.0, 12.0)
	_ok("R5 el golpe F sí le corta el salto", _cortado(e))
	e = _loberno_nuevo()
	e.golpe(medio, Vector3.RIGHT)
	e._ia(DT)
	_ok("R5 un hechizo de nivel medio sí le corta el salto", e._salto.fase == LobernoSalto.Fase.LIBRE)
	e = _loberno_nuevo()
	e.golpe(_hechizo("lightning", {"flecha": 1}), Vector3.RIGHT)
	e._ia(DT)
	_ok("R5 aturdir le corta el salto", e._salto.fase == LobernoSalto.Fase.LIBRE)
	Balance.LOBERNO_VENDIDO = false
