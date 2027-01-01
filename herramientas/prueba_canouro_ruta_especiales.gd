extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · LOS ATAQUES ESPECIALES DEL CANOURO EN LA CUEVA DE LA RUTA: el mando existe y no trae nada del lab, cada ataque de cada fase empieza y termina, la pausa los
## para, morir y reaparecer deja un solo mando limpio, vencer no saca el libro del lab, con el jefe vencido no hay mando y `ESPECIALES = false` los apaga.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_canouro_ruta_especiales.gd

const Guion = preload("res://escenas/canouro_encuentro.gd")
const Ruta = preload("res://escenas/canouro_ruta.gd")
const Mando = preload("res://escenas/canouro_ruta_especiales.gd")
const ESCENA: String = "res://escenas/CuevaCanouro.tscn"
const CARPETA_LAB: String = "user://canouro_vfx/"
const P = Guion.Paso
const ATAQUES: Dictionary = {
	1: ["escudo", "cerco", "robo", "vinculos", "salto"],
	2: ["aliento", "manada", "aullido"],
	3: ["sombra", "cargas", "circulo", "escudo"],
}

var g: Node = null
var c: Combate3D = null
var lab: Node = null


func _escenario() -> void:
	kit_de_pruebas = false
	seed(31)
	Partida.carpeta = "user://fraga_canouro_esp_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	await _caso_sin_lab()
	await _caso_ataques()
	await _caso_morir()
	await _caso_vencer()
	await _caso_ventana()
	await _caso_motivos()
	await _caso_final()
	await _caso_vencido_y_apagado()
	# Solo los de ESTE proceso (el lab pone el número de proceso en el nombre): otra prueba a la vez puede estar escribiendo los suyos.
	var propios: Array = Array(DirAccess.get_files_at(CARPETA_LAB)).filter(func(n: String) -> bool: return n.contains("_%d_" % OS.get_process_id()))
	_ok("a no escribe archivos en %s" % CARPETA_LAB, propios.is_empty(), str(propios))
	_caso_registro()


# ---------------------------------------------------------------------------------------------------------------- utilidades
func _nueva(flags: Dictionary = {}) -> void:
	Flags.nuevo()
	Estado.nuevo()
	for k in flags:
		Flags.i().poner(String(k), flags[k])
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.free()
		maqueta = null
		await avanzar(3)
	await cargar(ESCENA, false)
	current_scene = maqueta
	_enganchar()


func _enganchar() -> void:
	g = maqueta.get_node("CanouroJefe")
	c = g.get("jefe") as Combate3D
	lab = maqueta.get_node_or_null("CanouroEspeciales")
	jugador.set("vida", 9999.0)


func _mandos() -> Array:
	return maqueta.get_children().filter(func(n: Node) -> bool: return n.get_script() == Mando and not n.is_queued_for_deletion())


## Espera a que haya jefe con la entrada acabada y el mando cargado.
func _esperar_jefe(max_fotogramas: int = 900) -> bool:
	var n: int = 0
	while n < max_fotogramas and (g.get("jefe") == null or g.guarida.entrada):
		await avanzar(1)
		n += 1
	await avanzar(5)
	_enganchar()
	return c != null and lab != null and bool(lab.get("loaded"))


func _esperar_recarga(vieja: Node, max_fotogramas: int = 1500) -> bool:
	var n: int = 0
	while n < max_fotogramas and (current_scene == null or current_scene == vieja):
		await process_frame
		n += 1
	while n < max_fotogramas and (current_scene == null or current_scene.get("_velo") != null or get_first_node_in_group("spellcaster") == null):
		await process_frame
		n += 1
	if current_scene == null or current_scene == vieja:
		return false
	maqueta = current_scene
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador
	var pared: int = Time.get_ticks_msec()
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - pared < 30000:
		await process_frame
	await avanzar(20)
	_enganchar()
	return true


func _matar_a_ella() -> void:
	jugador.set("vida", 5.0)
	(jugador as Jugador3D).recibir_dano(9999.0, jugador.position + Vector3.RIGHT)


func _reaparecer() -> void:
	var n: int = 0
	while n < 120 and not bool(jugador.get("muerto")):
		await process_frame
		n += 1
	await avanzar(10)
	if bool(jugador.get("muerto")):
		(jugador as Jugador3D).reaparecer()


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await avanzar(3)
	_tecla(tecla, false)
	await avanzar(3)


func _esperar_paso(paso: int, segundos: float) -> bool:
	var fin: float = reloj.t + segundos
	while reloj.t < fin and not g.terminada and g.paso != paso:
		await avanzar(1)
	return g.paso == paso


## Pide el ataque (como `prueba_canouro_circular_vfx.gd`) y espera a que empiece.
func _forzar(op: String) -> bool:
	lab.forced = op
	for i in 300:
		if lab.action == op:
			return true
		jugador.set("vida", 9999.0)
		await avanzar(1)
	return false


func _especial(fase: int, op: String) -> void:
	var empieza: bool = await _forzar(op)
	_ok("b fase %d empieza %s" % [fase, op], empieza, str([g.fase, g.paso, lab.action]))
	if not empieza:
		lab.forced = ""
		return
	await avanzar_s(0.9)
	if op == "circulo" and not lab.rastro.is_empty():
		var p: Vector3 = lab.rastro.back().p
		lab.trace(p, p, false)
	for i in 500:
		if lab.action == "":
			break
		jugador.set("vida", 9999.0)
		await avanzar(1)
	_ok("b fase %d termina %s" % [fase, op], lab.action == "", lab.action)
	await avanzar_s(0.1)


## Nada del ataque en pantalla.
func _limpio(mando: Node) -> bool:
	return mando.visuals.get_child_count() == 0 and mando.fx.get_child_count() == 0 and mando.wisps.is_empty() and mando.rastro.is_empty()


# ---------------------------------------------------------------------------------------------------------------- a y c
func _caso_sin_lab() -> void:
	await _nueva({HiloDemo.F_VISTO: true})
	var libro: Array = lanzador.pages.map(func(p) -> int: return p.components.size())
	_ok("a el mando existe y el jefe está en marcha", await _esperar_jefe())
	if lab == null:
		return
	_ok("a versión D: level == 3 y un solo mando", lab.level == 3 and lab.ver == "D" and _mandos().size() == 1)
	_ok("a es el meta que busca la magia", Engine.has_meta("can_lab") and is_same(Engine.get_meta("can_lab"), lab))
	_ok("a sin CanvasLayer del lab ni texto visible", lab.find_children("*", "CanvasLayer", true, false).is_empty() and not lab.hud.is_visible_in_tree())
	_ok("a el libro es el de quien juega (no se escribe nada)", lanzador.pages.map(func(p) -> int: return p.components.size()) == libro, str(libro))
	# Como en la ruta: sin esto F9 sola es de la maqueta y hornearía el nivel en el repo.
	var kit_antes: bool = Repertoire.kit_de_demo
	Repertoire.kit_de_demo = true
	var vieja: Node = maqueta
	for t in [KEY_F2, KEY_F5, KEY_F8, KEY_F9]:
		await _pulsar(t)
		_ok("a %s no fuerza ataques ni recarga" % OS.get_keycode_string(t), current_scene == vieja and is_instance_valid(lab) and lab.forced == "" and not lab.extra.has("prueba") and not lab.changing and not lab.ended)
	Repertoire.kit_de_demo = kit_antes
	# c · pausa
	c.position = g._pos(g.CENTRO)
	var empieza: bool = await _forzar("escudo")
	_ok("c empieza el ataque que se va a pausar", empieza, lab.action)
	await avanzar_s(0.3)
	var edad: float = lab.age
	paused = true
	await avanzar(45)
	_ok("c en pausa el mando no procesa y `age` no avanza", not lab.can_process() and lab.age == edad and lab.action == "escudo", str([edad, lab.age]))
	paused = false
	await avanzar_s(0.3)
	_ok("c al quitar la pausa sigue", lab.age > edad, str([edad, lab.age]))


# ---------------------------------------------------------------------------------------------------------------- b
func _caso_ataques() -> void:
	await _nueva({HiloDemo.F_VISTO: true})
	if not await _esperar_jefe():
		_ok("b fase 1 lista", false)
		return
	for op in ATAQUES[1]:
		g._velo()
		c.position = g._pos(g.CENTRO)
		for r in g.antorchas:
			r.encender_llama()
		if op == "salto":
			colocar_jugador(g.CENTRO + Vector2i(0, 2))
		await _especial(1, op)
	# Fase 2 por la vida, como en la partida.
	g._exponer(2.0)
	c.receive_damage(9999.0)
	await avanzar_s(0.2)
	_ok("b pasa a la fase 2 sin ataque de la fase 1", g.fase == 2 and lab.action == "", str([g.fase, lab.action]))
	_ok("b la orilla", await _esperar_paso(P.PATRULLA, 6.0))
	for op in ATAQUES[2]:
		if c.stun_timer > 0:
			await avanzar_s(c.stun_timer + 0.1)
		g._reloj = 0.0
		await _especial(2, op)
	g._exponer(2.0)
	c.receive_damage(9999.0)
	await avanzar_s(0.2)
	_ok("b pasa a la fase 3 sin ataque de la fase 2", g.fase == 3 and lab.action == "", str([g.fase, lab.action]))
	_ok("b acaba la rotura de antorchas", await _esperar_paso(P.DISTANCIA, 25.0))
	for op in ATAQUES[3]:
		if c.stun_timer > 0:
			await avanzar_s(c.stun_timer + 0.1)
		g._alejar()
		await _especial(3, op)


# ---------------------------------------------------------------------------------------------------------------- d
func _caso_morir() -> void:
	for fase in [2, 3]:
		await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: fase})
		var listo: bool = await _esperar_jefe()
		_ok("d fase %d lista" % fase, listo and g.fase >= 2, str(g.fase))
		if not listo:
			continue
		if fase == 3:
			_ok("d fase 3 acaba la rotura", await _esperar_paso(P.DISTANCIA, 25.0))
			g._alejar()
		else:
			_ok("d fase 2 en la orilla", await _esperar_paso(P.PATRULLA, 8.0))
			g._reloj = 0.0
		var op: String = "aliento" if fase == 2 else "cargas"
		_ok("d fase %d empieza %s" % [fase, op], await _forzar(op), str([g.fase, g.paso, lab.action]))
		await avanzar_s(0.5)
		var vieja: Node = maqueta
		var mando_viejo: Node = lab
		_matar_a_ella()
		await avanzar(4)
		_ok("d fase %d al morir ella durante el ataque no queda nada en pantalla" % fase, is_instance_valid(mando_viejo) and mando_viejo.ended and mando_viejo.action == "" and _limpio(mando_viejo))
		await _reaparecer()
		var recargo: bool = await _esperar_recarga(vieja)
		_ok("d fase %d morir recarga la cueva" % fase, recargo)
		if not recargo:
			continue
		# Vigilar la reaparición: ningún ataque de otra fase ni un salto a medias.
		var ajenos: Array = []
		var limite: float = reloj.t + 6.0
		while reloj.t < limite:
			_enganchar()
			if lab != null and lab.action != "" and not (g.fase == fase and ATAQUES[fase].has(lab.action)):
				ajenos.append([g.fase, lab.action])
			await avanzar(1)
		_enganchar()
		_ok("d fase %d reaparece en la fase %d" % [fase, fase], g.fase == fase, str(g.fase))
		_ok("d fase %d un solo mando y es el meta" % fase, _mandos().size() == 1 and lab != null and not lab.ended and Engine.has_meta("can_lab") and is_same(Engine.get_meta("can_lab"), lab))
		_ok("d fase %d sin ataques de otra fase al reaparecer" % fase, ajenos.is_empty() and c.get("_salto_y") != null and (g.paso == P.SALTO or absf(float(c._salto_y)) < 0.01), str(ajenos))


# ---------------------------------------------------------------------------------------------------------------- e
func _caso_vencer() -> void:
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 3})
	if not await _esperar_jefe():
		_ok("e fase 3 lista", false)
		return
	_ok("e acaba la rotura", await _esperar_paso(P.DISTANCIA, 25.0))
	g._alejar()
	_ok("e hay un ataque en curso al vencer", await _forzar("sombra"), lab.action)
	await avanzar_s(0.5)
	var mando: Node = lab
	(c as Guion.Bestia).minimo = 0.0
	g._exponer(6.0)
	g._estado(P.CAIDO, 6.0)
	c.receive_damage(9999.0)
	await avanzar(6)
	_ok("e el jefe cae y la victoria queda escrita", c.muerto and Flags.i().tiene(HiloDemo.F_VENCIDO))
	_ok("e el mando acaba sin nada en pantalla y suelta el meta", mando.ended and mando.action == "" and _limpio(mando) and not Engine.has_meta("can_lab"))
	var t0: float = reloj.t
	while reloj.t - t0 < 8.0 and g.get("desenlace") == null:
		await avanzar(1)
	_ok("e arranca el desenlace de la ruta", g.get("desenlace") != null)
	await avanzar_s(4.5)                              # el lab saca su libro a los 4,05 + 1,82 s de la victoria
	_ok("e no aparece el libro del lab", mando.loot == null and mando.fx.get_child_count() == 0 and maqueta.find_child("MarcaLibro", true, false) == null)


# ---------------------------------------------------------------------------------------------------------------- utilidades de h a m
## La cueva en la fase pedida, con el jefe en el paso desde el que se pelea.
func _en_fase(fase: int) -> bool:
	var flags: Dictionary = {HiloDemo.F_VISTO: true}
	if fase > 1:
		flags[HiloDemo.F_FASE] = fase
	await _nueva(flags)
	if not await _esperar_jefe():
		return false
	if fase == 2:
		return await _esperar_paso(P.PATRULLA, 8.0)
	if fase == 3:
		var bien: bool = await _esperar_paso(P.DISTANCIA, 25.0)
		g._alejar()
		return bien
	c.position = g._pos(g.CENTRO)
	return true


func _un_haz() -> Hechizo:
	return Hechizo.construir(load("res://nucleo/fire_rune.tres"), {"linea_x": 1})


func _seguir(segundos: float) -> void:
	var fin: float = reloj.t + segundos
	while reloj.t < fin:
		jugador.set("vida", 9999.0)
		await avanzar(1)


## Avanza hasta que se cumpla (o se acabe el tiempo).
func _hasta(que: Callable, segundos: float) -> bool:
	var fin: float = reloj.t + segundos
	while reloj.t < fin and not bool(que.call()):
		jugador.set("vida", 9999.0)
		await avanzar(1)
	return bool(que.call())


func _fuego_de_ella(glifos: Array, desde: Vector3, hacia: Vector3) -> bool:
	jugador.position = desde
	lanzador.tinta.actual = lanzador.tinta.maxima
	var d: Vector3 = hacia - desde
	d.y = 0.0
	return lanzar("fuego", glifos, d.normalized())


func _zonas_de_fuego() -> Array:
	return lanzador._zonas_v2.filter(func(z) -> bool: return is_instance_valid(z) and not z.is_queued_for_deletion() and z.elemento == "fuego" and z.vida > 0.0)


## Daño enorme en una ventana: lo que la deje el suelo de vida.
func _golpe_enorme() -> void:
	g._exponer(6.0)
	g._estado(P.CAIDO, 6.0)
	c.receive_damage(9999.0)


## Fase 3 con el anillo en marcha y ya con brasas en el suelo.
func _hasta_el_anillo() -> bool:
	if not await _en_fase(3):
		return false
	_golpe_enorme()
	if not await _hasta(func() -> bool: return lab.action == "circulo", 4.0):
		return false
	return await _hasta(func() -> bool: return lab.rastro.size() >= 3, 4.0)


# ---------------------------------------------------------------------------------------------------------------- h
func _caso_ventana() -> void:
	for fase in [1, 2, 3]:
		var listo: bool = await _en_fase(fase)
		_ok("h fase %d lista" % fase, listo, str([g.fase, g.paso]))
		if not listo:
			continue
		var op: String = ["escudo", "aliento", "cargas"][fase - 1]
		if fase == 2:
			g._reloj = 0.0
		_ok("h fase %d empieza el ataque que se va a cortar" % fase, await _forzar(op), str([g.paso, lab.action]))
		await avanzar_s(0.3)
		lab.reward("prueba", 1.6)
		lab.level = 0                                    # que no empiece otro mientras se mide
		_ok("h fase %d ventana de 5 s" % fase, lab.action == "" and c._cv2.expuesto() and absf(float(c._cv2._t_niebla) - 5.0) < 0.2, str(c._cv2._t_niebla))
		if fase == 1:
			jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
			jugador.set("vida", 9999.0)
			var sitio: Vector3 = c.position
			await avanzar_s(4.4)
			_ok("h fase 1 quieto y sin pegar mientras está aturdido", is_equal_approx(float(jugador.get("vida")), 9999.0) and c.position.distance_to(sitio) < 0.05 and c.stun_timer > 0.0,
				str([jugador.get("vida"), c.position.distance_to(sitio), c.stun_timer]))
		else:
			await _seguir(4.4)
		_ok("h fase %d a los 4,7 s sigue expuesto" % fase, c._cv2.expuesto(), str(c._cv2._t_niebla))
		await _seguir(1.2)
		_ok("h fase %d a los 5,9 s ya se ha cerrado" % fase, not c._cv2.expuesto(), str(c._cv2._t_niebla))
		lab.level = 3


# ---------------------------------------------------------------------------------------------------------------- l
## Qué elegiría ahora mismo, sin recargas ni «el anterior».
func _elige() -> String:
	lab.cd.clear()
	lab.previous = ""
	return lab.elegir(lab.disponibles())


func _motivo() -> String:
	var v: Array = eventos("canouro_especial").filter(func(e: Dictionary) -> bool: return e.get("suceso") == "elige")
	return "" if v.is_empty() else String(v.back()["datos"]["motivo"])


func _apagar_braseros() -> void:
	for r in g.antorchas + g.exteriores:
		r.apagar_llama()
	Combate3D.olvidar_fuego()


func _elige_por(nombre: String, op: String, motivo: String) -> void:
	var sale: String = _elige()
	_ok("l " + nombre, sale == op and _motivo() == motivo, str([sale, _motivo()]))


func _caso_motivos() -> void:
	# Fase 1
	if not await _en_fase(1):
		_ok("l fase 1 lista", false)
		return
	lab.level = 0
	await _seguir(0.2)
	_apagar_braseros()
	lab.level = 3
	lab._olvidar_hechizos()
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
	_ok("l fase 1 sin motivo no elige nada", _elige() == "", str(lab._motivos()))
	var alguno: Array = [false]
	var fin: float = reloj.t + 2.5
	lab.cd.clear()
	while reloj.t < fin:
		c.position = g._pos(g.CENTRO)
		jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
		jugador.set("vida", 9999.0)
		lab._olvidar_hechizos()
		alguno[0] = alguno[0] or lab.action != ""
		await avanzar(1)
	_ok("l fase 1 sin motivo no ataca", not alguno[0], lab.action)
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(3.0, 0.0, 0.0) * lab.u
	_elige_por("fase 1 salto si está lejos", "salto", "ella_lejos")
	jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
	for i in 2:
		g.antorchas[i].encender_llama()
	_elige_por("fase 1 vínculos con dos braseros", "vinculos", "braseros")
	for r in g.antorchas:
		r.encender_llama()
	_elige_por("fase 1 robo con tres o más", "robo", "braseros")
	_apagar_braseros()
	var h1: Hechizo = Hechizo.new()
	var h2: Hechizo = Hechizo.new()
	lab._olvidar_hechizos()
	lab.impact(c, h1, Vector3.FORWARD)
	lab.impact(c, h1, Vector3.FORWARD)
	lab.impact(c, h2, Vector3.FORWARD)
	_ok("l los tics y copias de un golpe cuentan una vez", lab._recibidos == 1, str(lab._recibidos))
	# Un haz mantenido golpea con hechizos nuevos cada poco: es uno solo. Al soltarlo y volver a lanzarlo, son dos.
	lab._olvidar_hechizos()
	var siguiente: float = lab.next
	lab.next = lab.elapsed + 60.0                     # que no empiece un ataque a mitad: vaciaría la cuenta
	for tanda in 2:
		for i in 8:
			lab.impact(c, _un_haz(), Vector3.FORWARD)
			await _seguir(0.15)
		_ok("l un haz mantenido 1,2 s cuenta como %d" % (tanda + 1), lab._recibidos == tanda + 1, str(lab._recibidos))
		await _seguir(0.5)
	lab.next = siguiente
	lab._olvidar_hechizos()
	lab.impact(c, h1, Vector3.FORWARD)
	await _seguir(0.5)
	_apagar_braseros()
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
	lab.impact(c, Hechizo.new(), Vector3.FORWARD)
	_elige_por("fase 1 escudo si le llueven hechizos", "escudo", "le_llueven_hechizos")
	lab._olvidar_hechizos()
	# un hechizo de verdad también se cuenta
	lab.level = 0
	c.position = g._pos(g.CENTRO)
	_fuego_de_ella(["flecha"], c.position + Vector3(3.0, 0.0, 0.0) * lab.u, c.position)
	await _seguir(0.8)
	_ok("l una flecha de verdad que le llega se cuenta", lab._recibidos >= 1, str(lab._recibidos))
	await _seguir(9.0)
	# salto por fuego en medio: un muro entre los dos
	_apagar_braseros()
	c.position = g._pos(g.CENTRO)
	var lejos: Vector3 = c.position + Vector3(0.0, 0.0, 4.0) * lab.u
	_fuego_de_ella(["linea_z"], c.position + Vector3(0.0, 0.0, 3.0) * lab.u, c.position)
	await _seguir(0.5)
	lab.level = 3
	lab._olvidar_hechizos()
	_apagar_braseros()
	c.position = g._pos(g.CENTRO)
	jugador.position = lejos
	_elige_por("fase 1 salto si hay fuego en medio", "salto", "fuego_en_medio")
	# cerco: tres casillas de fuego pegadas a él
	lab.level = 0
	await _seguir(9.0)
	_apagar_braseros()
	for lado in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		c.position = g._pos(g.CENTRO)
		_fuego_de_ella(["linea_z"], c.position + lado * 2.0 * lab.u, c.position)
		await _seguir(0.35)
	lab.level = 3
	lab._olvidar_hechizos()
	_apagar_braseros()
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(0.0, 0.0, 1.0) * lab.u
	lab.cd.clear()
	lab.previous = ""
	_ok("l fase 1 cerco con fuego alrededor", lab._motivos().any(func(p: Array) -> bool: return p[0] == "cerco"), str([_zonas_de_fuego().size(), lab._motivos()]))
	lab._t_ultimo_ataque = lab.elapsed
	_ok("l no repite el ataque anterior", _despues_de("cerco") != "cerco")
	lab._t_ultimo_ataque = lab.elapsed - Mando.OLVIDO_ANTERIOR_S - 1.0
	_ok("l tras un rato sin atacar sí puede repetirlo", _despues_de("cerco") == "cerco")

	# Fase 2
	if not await _en_fase(2):
		_ok("l fase 2 lista", false)
		return
	lab.level = 0
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(0.0, 0.0, 3.0) * lab.u
	await _seguir(2.4)
	_ok("l cuenta el rato que lleva quieta", lab._t_quieta >= 2.0, str(lab._t_quieta))
	lab.level = 3
	g.exteriores[0].encender_llama()
	_elige_por("fase 2 aullido con una antorcha encendida", "aullido", "antorcha_encendida")
	_apagar_braseros()
	c.position = g._pos(g.CENTRO)
	_elige_por("fase 2 aliento si lleva quieta y cerca", "aliento", "ella_quieta")
	lab._t_quieta = 0.0
	_elige_por("fase 2 manada en otro caso", "manada", "sin_otro_motivo")

	# Fase 3
	if not await _en_fase(3):
		_ok("l fase 3 lista", false)
		return
	lab.level = 0
	await _seguir(0.2)
	lab.level = 3
	lab._olvidar_hechizos()
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
	_elige_por("fase 3 sombra en otro caso", "sombra", "sin_otro_motivo")
	lab.cd.clear()
	lab.previous = ""
	lab.cd["sombra"] = lab.elapsed + 99.0
	_ok("l fase 3 cargas si la sombra no puede", lab.elegir(lab.disponibles()) == "cargas" and _motivo() == "sombra_no_puede", _motivo())
	jugador.position = c.position + Vector3(4.0, 0.0, 0.0) * lab.u
	_elige_por("fase 3 cargas si está lejos", "cargas", "ella_lejos")
	lab._recibidos = 2
	_elige_por("fase 3 escudo por hechizos recibidos", "escudo", "le_llueven_hechizos")
	lab._olvidar_hechizos()
	lab.level = 0
	_fuego_de_ella(["linea_z"], c.position + Vector3(3.0, 0.0, 0.0) * lab.u, c.position)
	await _seguir(0.4)
	lab.level = 3
	lab._olvidar_hechizos()
	c.position = g._pos(g.CENTRO)
	jugador.position = c.position + Vector3(1.0, 0.0, 0.0) * lab.u
	_elige_por("fase 3 cargas si tiene un muro vivo", "cargas", "muro_vivo")


func _despues_de(anterior: String) -> String:
	lab.cd.clear()
	lab.previous = anterior
	return lab.elegir(lab.disponibles())


# ---------------------------------------------------------------------------------------------------------------- i, j, k y m
func _caso_final() -> void:
	# i y m · el suelo de vida, el rugido y los restos
	if not await _en_fase(3):
		_ok("i fase 3 lista", false)
		return
	lab.level = 0
	var centro: Vector3 = g._pos(g.CENTRO)
	for lado in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)]:
		_fuego_de_ella(["linea_z"], centro + lado * 1.2 * lab.u, centro + lado * 4.0 * lab.u)
		await _seguir(0.25)
	lab.level = 3
	lab.poner_tramo(centro + Vector3(0.0, 0.0, -2.15) * lab.u)
	lab.prender(lab.rastro.size() - 1)
	var viejas: int = _zonas_de_fuego().size()
	_ok("m hay restos de fuego antes del rugido", viejas > 0, str(viejas))
	g._alejar()
	_golpe_enorme()
	_ok("i con daño enorme no baja de 16", not c.muerto and is_equal_approx(c.health, Mando.SUELO_LLAMA), str(c.health))
	var ruge: bool = await _hasta(func() -> bool: return lab._remate == Mando.Remate.RUGE, 1.0)
	_ok("i ruge: se cierra la ventana y se le va el aturdimiento", ruge and not c._cv2.expuesto() and c.stun_timer <= 0.0 and g.paso == P.RESUELLO, str([lab._remate, c.stun_timer, g.paso]))
	_ok("i el rugido apaga el fuego de ella", _zonas_de_fuego().is_empty() and lab.rastro.is_empty(), str([_zonas_de_fuego().size(), lab.rastro.size()]))
	_ok("i y después corre el anillo", await _hasta(func() -> bool: return lab.action == "circulo", 3.0), str([lab._remate, lab.action]))
	await _seguir(2.0)
	var encendidos: int = lab.rastro.filter(func(tr: Dictionary) -> bool: return tr.fuego >= 0).size()
	_ok("m los restos de antes no prenden el anillo", lab.action == "circulo" and not lab.hits.has("anillo") and encendidos == 0 and lab.rastro.size() >= 3, str([lab.action, encendidos, lab.rastro.size()]))

	# j · sin prenderlo
	var acaba: bool = await _hasta(func() -> bool: return lab._remate == Mando.Remate.CARGA, 9.0)
	_ok("j sin prenderlo acaba la vuelta", acaba and not c.muerto, str([lab._remate, lab.action]))
	var corrio: Array = [false]
	var otra: bool = await _hasta(func() -> bool:
		corrio[0] = corrio[0] or g.paso == P.CORRE
		return lab.action == "circulo", 20.0)
	_ok("j hace una carga y repite el anillo", otra and corrio[0], str([lab._remate, lab.action, corrio[0], g.paso]))
	_ok("j el jefe sigue vivo, en el suelo de vida", not c.muerto and c.health > 0.0 and is_equal_approx(c.health, Mando.SUELO_LLAMA), str(c.health))
	# Si entre medias queda sin velo (muro, mota o estela), no hay ventana vacía: pasa al anillo.
	await _hasta(func() -> bool: return lab._remate == Mando.Remate.CARGA, 9.0)
	await _hasta(func() -> bool: return g.paso == P.CORRE, 12.0)
	await _hasta(func() -> bool: return g.paso == P.DISTANCIA or g.paso == P.APUNTA, 12.0)
	if lab._remate == Mando.Remate.CARGA:
		g._exponer(6.0)
		g._estado(P.ATURDIDO, 6.0)
	_ok("j expuesto en el suelo de vida pasa al anillo sin esperar", await _hasta(func() -> bool: return lab.action == "circulo", 2.0) and not c._cv2.expuesto(), str([lab._remate, lab.action]))

	# k · con una flecha de verdad
	if not await _hasta_el_anillo():
		_ok("k anillo en marcha", false, str([lab._remate, lab.action]))
		return
	for i in 4:
		if lab.hits.has("anillo"):
			break
		var p: Vector3 = _brasa_del_anillo()
		_fuego_de_ella(["flecha", "flecha"], g._pos(g.CENTRO), p)
		await _seguir(0.7)
	_ok("k una flecha de verdad prende el anillo", lab.hits.has("anillo") or lab._remate >= Mando.Remate.PRENDIDO, str([lab._remate, lab.action]))
	await _muere_por_el_anillo("flecha")

	# k · con un muro de fuego de verdad
	if not await _hasta_el_anillo():
		_ok("k anillo en marcha (muro)", false, str([lab._remate, lab.action]))
		return
	# El muro nace a un paso de ella: si el primero cae al lado de la brasa, se corrige lo que haya fallado, como haría quien juega.
	var yerro: Vector3 = Vector3.ZERO
	for i in 4:
		if lab.hits.has("anillo"):
			break
		var p: Vector3 = _brasa_del_anillo()
		var fuera: Vector3 = p - g._pos(g.CENTRO)
		fuera.y = 0.0
		fuera = fuera.normalized()
		var antes: Array = _zonas_de_fuego()
		_fuego_de_ella(["linea_z"], p - fuera * lab.u + yerro, p + yerro)
		await _seguir(0.4)
		for z in _zonas_de_fuego():
			if not antes.has(z):
				var dif: Vector3 = p - z.muro.centro
				dif.y = 0.0
				yerro += dif
	_ok("k un muro de fuego de verdad prende el anillo", lab.hits.has("anillo") or lab._remate >= Mando.Remate.PRENDIDO, str([lab._remate, lab.action]))
	await _muere_por_el_anillo("muro")

	# Ella muere en el respiro, con el anillo ya prendido: caen los dos y la victoria vale.
	if not await _hasta_el_anillo():
		_ok("k anillo en marcha (mueren los dos)", false, str([lab._remate, lab.action]))
		return
	_fuego_de_ella(["flecha", "flecha"], g._pos(g.CENTRO), _brasa_del_anillo())
	_ok("k prende antes de que ella caiga", await _hasta(func() -> bool: return lab._remate == Mando.Remate.PRENDIDO, 4.0), str(lab._remate))
	_matar_a_ella()
	await avanzar(6)
	_ok("k si ella muere en el respiro, él también y la victoria vale", c.muerto and Flags.i().tiene(HiloDemo.F_VENCIDO), str([c.muerto, c.health]))


## La brasa más antigua que está sobre la circunferencia (las del camino hasta ella no cuentan para el anillo).
func _brasa_del_anillo() -> Vector3:
	for tr in lab.rastro:
		if absf(lab.dist(tr.p, lab.target) - 2.15 * lab.u) < 0.4 * lab.u:
			return tr.p
	return lab.rastro.back().p


func _muere_por_el_anillo(como: String) -> void:
	var mando: Node = lab
	var prendido: bool = await _hasta(func() -> bool: return mando._remate >= Mando.Remate.PRENDIDO, 4.0)
	_ok("k %s: prendido entero, respira antes de morir" % como, prendido and (mando._remate == Mando.Remate.HECHO or not c.muerto), str(mando._remate))
	var muere: bool = await _hasta(func() -> bool: return c.muerto, 3.0)
	_ok("k %s: muere y la victoria queda escrita" % como, muere and Flags.i().tiene(HiloDemo.F_VENCIDO), str([c.health, mando._remate]))
	await avanzar(3)
	_ok("k %s: el anillo sigue ardiendo al morir" % como, mando.ended and mando.rastro.size() > 0 and not Engine.has_meta("can_lab"), str(mando.rastro.size()))
	_ok("k %s: arranca el desenlace" % como, await _hasta(func() -> bool: return g.get("desenlace") != null, 8.0))
	await _seguir(4.5)
	_ok("k %s: un rato después no queda nada del mando" % como, _limpio(mando) and mando.action == "" and mando.loot == null, str([mando.rastro.size(), mando.fx.get_child_count(), mando.visuals.get_child_count()]))


# ---------------------------------------------------------------------------------------------------------------- f y g
func _caso_vencido_y_apagado() -> void:
	await _nueva({HiloDemo.F_VISTO: true, HiloDemo.F_FASE: 3, HiloDemo.F_VENCIDO: true})
	await avanzar_s(1.0)
	_ok("f con el jefe vencido no hay mando ni meta", g.get("jefe") == null and _mandos().is_empty() and not Engine.has_meta("can_lab"))
	Ruta.ESPECIALES = false
	await _nueva({HiloDemo.F_VISTO: true})
	var n: int = 0
	while n < 300 and (g.get("jefe") == null or g.guarida.entrada):
		await avanzar(1)
		n += 1
	await avanzar_s(1.0)
	_ok("g con ESPECIALES = false no hay mando ni meta", g.get("jefe") != null and _mandos().is_empty() and not Engine.has_meta("can_lab"))
	Ruta.ESPECIALES = true


# ---------------------------------------------------------------------------------------------------------------- registro
func _caso_registro() -> void:
	var vistos: Array = eventos("canouro_especial")
	var sucesos: Array = vistos.map(func(e: Dictionary) -> String: return String(e.get("suceso", "")))
	_ok("r el registro apunta inicios y finales", sucesos.has("inicia_escudo") and sucesos.has("fin_escudo"), str(vistos.size()))
	_ok("r apunta el daño del salto con su ataque", vistos.any(func(e: Dictionary) -> bool: return e.get("suceso") == "dano_especial" and e.get("ataque") == "salto" and float(e["datos"]["cantidad"]) > 0.0))
	_ok("r sin sucesos de cada fotograma", not sucesos.any(func(s: String) -> bool: return s in ["vida_jefe", "vida_mid", "impacto", "cast", "animacion", "braseros", "modo"]))
