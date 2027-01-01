extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · BLOQUEO CON ESCUDO (madera y metal; Escudo3D «BLOQUEO POR MATERIAL») con el goblin real (GLB con esqueleto).
## Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bloqueo_escudos.gd
##   1. Los cuatro clips existen en el guerrero y en el espadachín, los bucles cierran y los golpes acaban donde toca; los nombres no chocan con los roles de Pj3D.
##   2. Golpe: cada material pide el suyo.
##   3. Aguanta: empieza con `calentar` de frente, el goblin queda plantado y se suelta al dejar de llegar; por la espalda o el costado no.
##   4. BLOQUEO_NUEVO = false: el parry de antes, sin aguante.
##   5. El metal no prende; la madera que prende aguantando pasa al brazo ardiendo.
##   6. Con hechizos DE VERDAD (PtEscudos, teclas, ratón y lanzador): flecha de fuego, haz de fuego suelto, haz de fuego sostenido y haz de agua sostenido, contra madera y contra metal.

const DT: float = 1.0 / 30.0
const S: float = 2.3
var _mundo: Mundo3D = null
var _jugador: Jugador3D = null


func _escenario() -> void:
	var filas: PackedStringArray = []
	for _y in range(12):
		filas.append("............")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_jugador = Jugador3D.new()
	_jugador.position = Vector3(1.5 * S, Terreno3D.alto_suelo, 9.5 * S)
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	# 30/12: AVANZA_CUBIERTO y el chorro mantenido vienen de serie; aquí se mide el goblin PLANTADO que aguanta y el haz suelto de antes (lo nuevo: `prueba_escudo_avanza` y `prueba_haz_mantenido`).
	var avanza_antes: bool = Escudo3D.AVANZA_CUBIERTO
	var mantenido_antes: bool = Hechizo.HAZ_MANTENIDO
	Escudo3D.AVANZA_CUBIERTO = false
	Hechizo.HAZ_MANTENIDO = false
	await _clips()
	await _golpes()
	await _aguanta()
	await _de_antes()
	await _fuego()
	_mundo.queue_free()
	_jugador.free()
	await process_frame
	await _de_verdad()
	Escudo3D.AVANZA_CUBIERTO = avanza_antes
	Hechizo.HAZ_MANTENIDO = mantenido_antes
	if _dichos < 60:
		_ok("la prueba ha llegado al final", false, "solo %d comprobaciones" % _dichos)


func _goblin(cx: int, cz: int, material: String, id: String = "goblin_warrior_chibi") -> Combate3D:
	var p := Vector3((cx + 0.5) * S, Terreno3D.y_pies(Vector2i(cx, cz)), (cz + 0.5) * S)
	var modelo := Pj3D.new()
	_mundo.add_child(modelo)
	modelo.cargar(id)
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, _mundo, _jugador, null)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.casa = p
	g.mirada = Vector3(0, 0, 1)
	g.health = 100000.0
	g.vida_max = 100000.0
	Escudo3D.equipar(g, true, material)
	return g


func _pasos(segundos: float) -> void:
	for _i in range(int(ceil(segundos / DT))):
		await process_frame


## `segundos` de chorro sobre `g`, como el haz sostenido: `calentar` en cada fotograma.
func _chorro(g: Combate3D, segundos: float, elemento: String = "agua") -> void:
	for _i in range(int(ceil(segundos / DT))):
		g.calentar(DT, elemento)
		await process_frame


func _rune(a: String) -> RuneData:
	return load("res://nucleo/%s_rune.tres" % a)


func _golpe(g: Combate3D, a: String, dir: Vector3 = Vector3(0, 0, -1)) -> void:
	g.on_spell_hit(_rune(a), dir, Hechizo.construir(_rune(a), {}))


## El mayor desajuste entre la primera y la última clave de cada pista (radianes o unidades).
func _cierre(a: Animation) -> float:
	var peor: float = 0.0
	for i in range(a.get_track_count()):
		var n: int = a.track_get_key_count(i)
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			var q0: Quaternion = a.track_get_key_value(i, 0)
			var q1: Quaternion = a.track_get_key_value(i, n - 1)
			peor = maxf(peor, q0.angle_to(q1))
		else:
			peor = maxf(peor, (a.track_get_key_value(i, 0) as Vector3).distance_to(a.track_get_key_value(i, n - 1)))
	return peor


func _clips() -> void:
	for id in ["goblin_warrior_chibi", "goblin_espadachin"]:
		var g := _goblin(2 if id == "goblin_warrior_chibi" else 4, 2, "metal" if id == "goblin_espadachin" else "madera", id)
		var ap: AnimationPlayer = g.pj._ap
		for m in ["madera", "metal"]:
			var golpe: String = String(Escudo3D.ANIM_GOLPE[m])
			var bucle: String = String(Escudo3D.ANIM_AGUANTA[m])
			var bien: bool = ap.has_animation(golpe) and ap.has_animation(bucle)
			_ok("1 %s · %s: tiene golpe y aguante" % [id, m], bien)
			if not bien:
				continue
			var a: Animation = ap.get_animation(bucle)
			_ok("1 %s · %s: el bucle cierra (primera y última pose iguales)" % [id, m], a.loop_mode == Animation.LOOP_LINEAR and _cierre(a) < 0.01, "desajuste %.4f, %.2f s" % [_cierre(a), a.length])
			var b: Animation = ap.get_animation(golpe)
			_ok("1 %s · %s: el golpe es de una vez" % [id, m], b.loop_mode == Animation.LOOP_NONE and b.length > 0.5 and b.length < 1.0, "%.2f s" % b.length)
	var t: Pj3D = _goblin(8, 2, "metal", "goblin_tapadero").pj      # 28/12: el de la tapadera, con GLB propio
	for m in ["madera", "metal"]:
		_ok("1 goblin_tapadero · %s: tiene golpe y aguante" % m, t._ap.has_animation(String(Escudo3D.ANIM_GOLPE[m])) and t._ap.has_animation(String(Escudo3D.ANIM_AGUANTA[m])))
	_ok("1 el de la tapadera alinea los brazos como el guerrero y usa sus golpes", ClipsFamilia.alinear_de("goblin_tapadero") == ClipsFamilia.alinear_de("goblin_warrior_chibi") and t.clip_de("hit") == "kim_golpe" and t.clip_de("walk") == "Walking", "%s · %s" % [t.clip_de("hit"), t.clip_de("walk")])
	var pj: Pj3D = _goblin(6, 2, "madera").pj
	var nombres: Array = [Escudo3D.CLIP_PARA, Escudo3D.CLIP_GUARDIA, Escudo3D.CLIP_AGAZAPA] + Escudo3D.ANIM_GOLPE.values() + Escudo3D.ANIM_AGUANTA.values()
	var choques: Array = []
	for n in nombres:
		for rol in Pj3D.SINONIMOS:
			for c in Pj3D.SINONIMOS[rol]:
				if String(n).to_lower().contains(String(c).to_lower()):
					choques.append("%s ⊃ %s (rol %s)" % [n, c, rol])
	_ok("1 ningún nombre de clip contiene una clave de Pj3D.SINONIMOS", choques.is_empty(), str(choques))
	_ok("1 el reposo, el golpe recibido y el andar siguen siendo los de antes", pj.clip_de("hit") == "kim_golpe" and pj.clip_de("idle") == "Idle" and pj.clip_de("walk") == "Walking", "%s · %s · %s" % [pj.clip_de("hit"), pj.clip_de("idle"), pj.clip_de("walk")])
	_ok("1 el espadachín usa el alineado de brazos del guerrero (mismo GLB)", Pj3D.glb_de("goblin_espadachin") == "goblin_warrior_chibi" and not ClipsFamilia.alinear_de("goblin_warrior_chibi").is_empty())


func _golpes() -> void:
	for m in ["madera", "metal"]:
		var g := _goblin(1, 4 if m == "madera" else 5, m)
		await _pasos(0.2)
		_golpe(g, "earth")
		await _pasos(0.1)
		var arbol: ArbolAnimPj = g.pj.arbol()
		_ok("2 %s: la flecha de frente pide su clip de golpe" % m, g.pj.animacion_actual == Escudo3D.ESTADO_BLOQUEO and arbol.clip_actual() == String(Escudo3D.ANIM_GOLPE[m]), "%s · %s" % [g.pj.animacion_actual, arbol.clip_actual()])
		await _pasos(1.2)
		_ok("2 %s: acabado el golpe vuelve a lo normal" % m, g.pj.animacion_actual != Escudo3D.ESTADO_BLOQUEO, g.pj.animacion_actual)


func _aguanta() -> void:
	for m in ["madera", "metal"]:
		var g := _goblin(1, 3 if m == "madera" else 6, m)
		var e: Escudo3D = g.escudo
		await _pasos(0.2)
		_golpe(g, "water" if m == "madera" else "fire")          # el primer contacto del haz es un golpe
		await _chorro(g, 0.15)
		_ok("3 %s: al principio del chorro aún se ve el golpe" % m, e.esta_aguantando() and g.pj.animacion_actual == Escudo3D.ESTADO_BLOQUEO, g.pj.animacion_actual)
		await _chorro(g, 0.5)
		var arbol: ArbolAnimPj = g.pj.arbol()
		_ok("3 %s: si el chorro sigue, pasa al bucle de aguante de su material" % m, g.pj.animacion_actual == Escudo3D.ESTADO_AGUANTA and arbol.clip_actual() == String(Escudo3D.ANIM_AGUANTA[m]), "%s · %s" % [g.pj.animacion_actual, arbol.clip_actual()])
		_ok("3 %s: plantado mientras aguanta (ocupa al goblin)" % m, e.ocupa_al_goblin())
		await _chorro(g, 3.0)
		_ok("3 %s: a los 3 s sigue en el bucle (no vuelve al reposo)" % m, g.pj.animacion_actual == Escudo3D.ESTADO_AGUANTA and arbol.estado_real() == Escudo3D.ESTADO_AGUANTA, "%s · %s" % [g.pj.animacion_actual, arbol.estado_real()])
		await _pasos(0.15)
		_ok("3 %s: 0,15 s sin contacto todavía aguanta" % m, e.esta_aguantando())
		await _pasos(0.3)
		_ok("3 %s: a los 0,25 s sin contacto lo suelta y vuelve a la animación normal" % m, not e.esta_aguantando() and not e.ocupa_al_goblin() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA, g.pj.animacion_actual)
		var dentro: Vector3 = _jugador.position
		for sitio in [Vector3(1.5 * S, dentro.y, 0.5 * S), g.position + Vector3(3.0 * S, 0.0, 0.0)]:
			_jugador.position = sitio
			await _chorro(g, 0.5)
			_ok("3 %s: por la espalda o el costado no aguanta" % m, not e.esta_aguantando() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA, "%s desde %s" % [g.pj.animacion_actual, sitio])
		_jugador.position = dentro


func _de_antes() -> void:
	Escudo3D.BLOQUEO_NUEVO = false
	for m in ["madera", "metal"]:
		var g := _goblin(1, 7 if m == "madera" else 8, m)
		await _pasos(0.2)
		_golpe(g, "earth")
		await _pasos(0.1)
		var arbol: ArbolAnimPj = g.pj.arbol()
		var d: Dictionary = arbol.definicion(Escudo3D.ESTADO_BLOQUEO)
		_ok("4 %s con el interruptor apagado: el parry de antes a su velocidad" % m, arbol.clip_actual() == "SwordParryBackward002" and is_equal_approx(arbol.vel_estado, Escudo3D.VEL_BLOQUEO), "%s · vel %.2f" % [d.get("clip", ""), arbol.vel_estado])
		await _chorro(g, 1.5)
		_ok("4 %s: y el chorro no planta guardia" % m, not (g.escudo as Escudo3D).esta_aguantando() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA)
	Escudo3D.BLOQUEO_NUEVO = true


func _fuego() -> void:
	var g := _goblin(2, 3, "metal")
	var e: Escudo3D = g.escudo
	await _pasos(0.2)
	_ok("5 la tapadera es su malla y no es inflamable", e._entero.id == Escudo3D.ID_TAPADERA and e._quemado == null and not e.tiene_papel("inflamable"))
	_golpe(g, "fire")
	await _pasos(0.3)
	g.quemando = 3.0
	await _pasos(0.3)
	_ok("5 ni el fuego ni el goblin ardiendo prenden el metal", e.estado == "entero" and e.arde_t <= 0.0 and not e.prender(), e.estado)
	var g2 := _goblin(0, 3, "madera")
	var e2: Escudo3D = g2.escudo
	await _pasos(0.2)
	await _chorro(g2, 0.6)
	_ok("5 la madera aguantando…", e2.esta_aguantando() and g2.pj.animacion_actual == Escudo3D.ESTADO_AGUANTA, g2.pj.animacion_actual)
	_golpe(g2, "fire")
	await _chorro(g2, 1.0, "fuego")
	_ok("5 …si prende, manda el brazo ardiendo", e2.esta_ardiendo() and not e2.esta_aguantando() and g2.pj.animacion_actual == Escudo3D.ESTADO_BRAZO_ARDIENDO, g2.pj.animacion_actual)


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Con hechizos de verdad, en PtEscudos
# ---------------------------------------------------------------------------------------------------------------------

const RUTA_SALA: String = "res://escenas/PruebaPtEscudos.tscn"
## Una casilla distinta por combinación (y lejos entre sí): el suelo que deja ardiendo una no prende al goblin de la siguiente.
const CASILLAS: Array = [Vector2i(5, 38), Vector2i(9, 38), Vector2i(13, 38), Vector2i(7, 43), Vector2i(5, 27), Vector2i(9, 27), Vector2i(13, 27), Vector2i(7, 17)]


func _raton(meta: Vector3) -> void:
	var p: Vector2 = lanzador.camara.unproject_position(Vector3(meta.x, float(jugador.call("y_pies_actual")), meta.z))
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


## Apunta `elemento` + `glifo` a `meta` y pulsa la tecla 1, como la jugadora. Con `sostener`, la vuelve a mantener en cuanto sale el haz. Devuelve si salió lo pedido.
func _con_teclas(elemento: String, glifo: String, meta: Vector3, sostener: bool, foto: Callable) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil(glifo)
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	_raton(meta)
	await avanzar(2)
	var antes: int = eventos("cast").size()
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	var n: int = 0
	while eventos("cast").size() == antes and n < 120:
		await process_frame
		foto.call()
		n += 1
	if eventos("cast").size() == antes:
		return false
	if not sostener:
		return true
	_tecla(KEY_1, true)
	for _i in range(2):
		await process_frame
		foto.call()
	return not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])


## Un goblin nuevo en la sala, quieto y mirando a la jugadora (que está dos casillas al sur).
func _nuevo_goblin(material: String, casilla: Vector2i) -> Combate3D:
	for n in get_nodes_in_group("combate3d"):
		var viejo: Combate3D = n as Combate3D
		if viejo != null and viejo.pj != null and is_instance_valid(viejo.pj):
			viejo.pj.position = Vector3(0.0, -50.0, 0.0)          # no se libera: la escena sigue mirando su lista de goblins
			viejo.position = viejo.pj.position
			viejo.pj.visible = false
			viejo.process_mode = Node.PROCESS_MODE_DISABLED
			viejo.pj.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(3)
	colocar_jugador(casilla + Vector2i(0, 2))
	var g: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta as Node3D, Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla)), jugador as Jugador3D, lanzador, material)
	g.quieto = true
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar_s(1.0)
	return g


func _de_verdad() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or lanzador == null:
		_ok("6 la sala carga para los hechizos de verdad", false)
		return
	var ataques: Array = [["flecha de fuego", "fuego", "flecha", false], ["haz de fuego suelto", "fuego", "linea_x", false],
		["haz de fuego sostenido", "fuego", "linea_x", true], ["haz de agua sostenido", "agua", "linea_x", true]]
	var n: int = 0
	Escudo3D.METAL_SE_CALIENTA = false          # 27/12: aquí se mira la guardia; con el metal al rojo, 2 s de haz de fuego se la hacen soltar (lo cubre prueba_tapadera_calor)
	for material in ["madera", "metal"]:
		for a in ataques:
			await _combinacion(CASILLAS[n], material, String(a[0]), String(a[1]), String(a[2]), bool(a[3]))
			n += 1
	Escudo3D.METAL_SE_CALIENTA = true


func _combinacion(casilla: Vector2i, material: String, nombre: String, elemento: String, glifo: String, sostener: bool) -> void:
	var g: Combate3D = await _nuevo_goblin(material, casilla)
	_ok("6 %s × %s: el goblin nuevo llega sin arder y con el escudo entero" % [material, nombre], g.escudo.estado == "entero" and g.escudo.bloqueos == 0, g.escudo.estado)
	var e: Escudo3D = g.escudo
	var caso: String = "6 %s × %s:" % [material, nombre]
	var estados: Array = []                     # la secuencia de estados del goblin, sin repetidos
	var gestos: Array = [0, e._t_golpe]         # [cuántas veces se (re)inició el gesto, _t_golpe anterior]
	var foto := func() -> void:
		var s: String = g.pj.animacion_actual
		if s == Escudo3D.ESTADO_BLOQUEO:
			s = "golpe:" + String(g.pj.arbol().clip_actual())
		if estados.is_empty() or estados.back() != s:
			estados.append(s)
		if e._t_golpe < float(gestos[1]) - 0.001:
			gestos[0] = int(gestos[0]) + 1
		gestos[1] = e._t_golpe
	var vida: float = g.health
	var salio: bool = await _con_teclas(elemento, glifo, g.position, sostener, foto)
	var t0: float = reloj.t
	while reloj.t - t0 < (2.0 if sostener else 1.5):
		await process_frame
		foto.call()
	var durante: String = g.pj.animacion_actual
	var aguantaba: bool = e.esta_aguantando()
	if sostener:
		_tecla(KEY_1, false)
	t0 = reloj.t
	while reloj.t - t0 < 1.0:
		await process_frame
		foto.call()
	var golpe: String = "golpe:" + String(Escudo3D.ANIM_GOLPE[material])
	var i: int = estados.find(golpe)
	var sigue: String = String(estados[i + 1]) if i >= 0 and i + 1 < estados.size() else ""
	var arde: bool = material == "madera" and elemento == "fuego"
	var info: String = "%s · gestos %d · bloqueos %d" % [str(estados), int(gestos[0]), e.bloqueos]
	_ok(caso + " sale el hechizo y el escudo lo para sin daño al goblin", salio and e.bloqueos >= 1 and g.health == vida, info)
	_ok(caso + " salta el gesto de golpe de su material, una sola vez", i >= 0 and int(gestos[0]) == 1 and estados.count(golpe) == 1, info)
	if elemento == "agua":
		_ok(caso + " un solo empujón", e.empujes_bloqueo == 1, "empujones %d" % e.empujes_bloqueo)
	if arde:
		_ok(caso + " tras el gesto manda el brazo ardiendo", sigue == Escudo3D.ESTADO_BRAZO_ARDIENDO and e.esta_ardiendo() and not estados.has(Escudo3D.ESTADO_AGUANTA), info)
	elif sostener:
		_ok(caso + " del golpe pasa al bucle de aguantar sin reposo entre medias", sigue == Escudo3D.ESTADO_AGUANTA and aguantaba and durante == Escudo3D.ESTADO_AGUANTA, info)
		_ok(caso + " al cortarse el chorro vuelve a lo normal", not e.esta_aguantando() and g.pj.animacion_actual != Escudo3D.ESTADO_AGUANTA and estados.count(Escudo3D.ESTADO_AGUANTA) == 1, info)
	else:
		_ok(caso + " solo el golpe, sin guardia, y vuelve a lo normal", not estados.has(Escudo3D.ESTADO_AGUANTA) and g.pj.animacion_actual != Escudo3D.ESTADO_BLOQUEO, info)
