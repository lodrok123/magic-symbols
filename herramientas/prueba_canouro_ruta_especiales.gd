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
	var archivos_antes: PackedStringArray = DirAccess.get_files_at(CARPETA_LAB)
	await _caso_sin_lab()
	await _caso_ataques()
	await _caso_morir()
	await _caso_vencer()
	await _caso_vencido_y_apagado()
	_ok("a no aparecen archivos nuevos en %s" % CARPETA_LAB, DirAccess.get_files_at(CARPETA_LAB) == archivos_antes)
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
