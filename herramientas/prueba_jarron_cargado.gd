extends "res://herramientas/escenario_base.gd"
## PRUEBA DE LOS JARRONES CARGADOS (6/12/2026; objetos/jarron_cargado.gd, objetos/rompible_3d.gd, jugador/cargar_objeto_3d.gd). Sin ventana, a 30 fps fijos:
##     godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_jarron_cargado.gd
## Escena de verdad (PruebaBosque, jugadora, goblins); la E es un EVENTO DE TECLA. Mide:
##   A · la tabla (CONTENIDOS), la sintaxis del mapa (`contenido=`) y que un contenido que no existe se rechaza
##   B · la marca visible (sin deformar el modelo) y la pista «Coger (resina)» / «Lanzar (resina)»
##   C · cada contenido (resina, baba, humo, agua) al romperse por las tres causas: golpe (hechizo, explosión, empujón), lanzado (E de verdad) y en brazos (golpe recibido). Efecto UNA vez,
##       en el punto donde rompe, con su evento «jarron_cargado», sin botín; el agua rompe la costra de brasa de verdad
##   D · una sola vez, nace roto (flag) = nada, un jarrón sin contenido idéntico a antes, el interruptor
##   E · lo lanzado aturde (ATURDE_LANZADO) e interrumpe el ataque del guerrero y el disparo del arquero; gólem y elemental no se aturden; el escudo de frente tampoco
##   F · la guardia con las manos ocupadas

const CLARO_X: Vector2i = Vector2i(-3, 6)
const CLARO_Y: int = 3

var j: Jugador3D = null
var c: CargarObjeto3D = null
var claro: Vector2i = Vector2i.ZERO
var _creados: Array = []


func _escenario() -> void:
	Flags.nuevo()
	Misiones.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null:
		return
	j = jugador as Jugador3D
	c = j.carga
	_ok("0 la jugadora trae CargarObjeto3D y los interruptores nuevos están a true", c != null and JarronCargado.ACTIVO and CargarObjeto3D.ATURDE_ACTIVO)
	if c == null:
		return
	lanzador.tinta = null
	j.vida = 100000.0
	_claro()
	_tabla()
	await _marca_y_pista()
	await _causas("golpe")
	await _causas("lanzado")
	await _causas("en_brazos")
	await _resina_en_brazos()
	await _una_sola_vez()
	await _sin_contenido()
	await _nace_roto()
	await _interruptor()
	await _aturdimiento()
	await _guardia()


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------------------------------------------------------

func _claro() -> void:
	var ancho: int = int(maqueta.get("_ancho"))
	var alto: int = int(maqueta.get("_alto"))
	var desde: Vector2i = celda_jugador()
	var mejor: Vector2i = Vector2i(-1, -1)
	var dmejor: float = INF
	for y in range(CLARO_Y + 1, alto - CLARO_Y - 1):
		for x in range(-CLARO_X.x + 1, ancho - CLARO_X.y - 1):
			var cc := Vector2i(x, y)
			var n0: int = Terreno3D.altura_en(cc)
			var bien: bool = true
			for dy in range(-CLARO_Y, CLARO_Y + 1):
				for dx in range(CLARO_X.x, CLARO_X.y + 1):
					var v := cc + Vector2i(dx, dy)
					if Terreno3D.es_agua(v) or Terreno3D.bloqueada(v) or Terreno3D.altura_en(v) != n0:
						bien = false
						break
				if not bien:
					break
			if bien and Vector2(cc - desde).length() < dmejor:
				dmejor = Vector2(cc - desde).length()
				mejor = cc
	_ok("1 hay un claro llano de %d×%d casillas" % [CLARO_X.y - CLARO_X.x + 1, CLARO_Y * 2 + 1], mejor.x >= 0, str(mejor))
	claro = mejor
	for g in get_nodes_in_group("combate3d"):
		(g as Combate3D).quieto = true
		(g as Combate3D).position = Vector3(-500.0, 0.0, -500.0)


## Un jarrón (cargado si `contenido` != ""). El contenido se pone ANTES de entrar en el árbol (como hace Puzle3D).
func _cargado(cel: Vector2i, id: String, contenido: String, botin: String = "nada", cant: int = 0) -> Rompible3D:
	var r := Rompible3D.new()
	r.name = id
	r.contenido = contenido
	r.preparar(cel, "jarron", botin, cant, false, "", maqueta)
	maqueta.add_child(r)
	return r


func _goblin(pos: Vector3, vida: float = 500.0) -> Combate3D:
	var modelo := Pj3D.new()
	maqueta.add_child(modelo)
	modelo.cargar("goblin_warrior_chibi")
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = pos
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, j, lanzador)
	g.altura = 0.85
	g.quieto = true
	g.position = pos
	g.casa = pos
	g.mirada = Vector3(-1, 0, 0)
	g.health = vida
	g.vida_max = vida
	_creados.append(g)
	_creados.append(modelo)
	return g


## Un enemigo con IA (sin `quieto`) de verdad, por el modelo de la maqueta (como prueba_ataques_avisados).
func _enemigo(ids: Array, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = maqueta.call("_personaje", ids, pos)
	if modelo == null:
		return null
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, j, lanzador)
	g.position = pos
	g.casa = pos
	g.health = 100000.0
	g.vida_max = 100000.0
	_creados.append(g)
	_creados.append(modelo)
	return g


func _limpiar() -> void:
	var lista: Variant = maqueta.get("_goblins")
	for n in _creados:
		if is_instance_valid(n):
			if n is Combate3D:
				(n as Combate3D)._quitar_aviso()
			if lista is Array and n is Pj3D:
				(lista as Array).erase(n)                 # la maqueta recorre sus modelos cada fotograma (es un Array tipado de Pj3D)
			(n as Node).queue_free()
	_creados.clear()
	for a in get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(a as AvisoAtaque3D).cancelar()


func _pulsar(tecla: Key, frames: int = 2) -> void:
	_tecla(tecla, true)
	await avanzar(frames)
	_tecla(tecla, false)
	await avanzar(1)


func _hasta(cond: Callable, max_s: float = 3.0) -> float:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if bool(cond.call()):
			return reloj.t - t0
		await process_frame
	return -1.0


func _poner(cel: Vector2i, mira: Vector3 = Vector3.RIGHT) -> void:
	colocar_jugador(cel)
	j.mirar_hacia(mira)
	(j.pj as Pj3D).mirar(mira, 1.0)


func _poner_mirada(mira: Vector3) -> void:
	j.mirar_hacia(mira)
	(j.pj as Pj3D).mirar(mira, 1.0)


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _cuenta(contenido: String, causa: String) -> int:
	return eventos("jarron_cargado").filter(func(e: Variant) -> bool: return String((e as Dictionary).get("contenido", "")) == contenido and String((e as Dictionary).get("causa", "")) == causa).size()


func _cuenta_total() -> int:
	return eventos("jarron_cargado").size()


func _agua_en(cel: Vector2i) -> float:
	var t: float = 0.0
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		t += float(Terreno3D.agua_sim.profundidad_casilla(cel + (d as Vector2i)))
	return t


## Coge el jarrón `jr` con la E de verdad (la jugadora en `claro`, mirando a +X) y espera a tenerlo en brazos.
func _coger(jr: Rompible3D) -> bool:
	await _pulsar(KEY_E)
	await _hasta(func() -> bool: return c.estado == CargarObjeto3D.Estado.CARGANDO, 2.5)
	return c.estado == CargarObjeto3D.Estado.CARGANDO and jr.en_brazos


# ---------------------------------------------------------------------------------------------------------------------
#  A · la tabla y la sintaxis
# ---------------------------------------------------------------------------------------------------------------------

func _tabla() -> void:
	print("--- A · la tabla y la sintaxis del mapa")
	var quiere: Dictionary = {"resina": "fuego", "baba": "baba", "humo": "humo", "agua": ""}
	var ok_tabla: bool = JarronCargado.CONTENIDOS.size() == 4
	for k in quiere:
		var fila: Dictionary = JarronCargado.CONTENIDOS.get(k, {})
		var obj: String = String(fila.get("objeto", ""))
		var bien: bool = JarronCargado.valido(k) and fila.has("nombre") and fila.has("color") and fila["color"] is Color
		if k != "agua":
			bien = bien and Objetos.existe(obj) and Lanzables.efecto(obj) == String(quiere[k])
		ok_tabla = ok_tabla and bien
		_ok("A1 «%s»: nombre, color y objeto (%s → lanza=%s)" % [k, obj, Lanzables.efecto(obj) if obj != "" else "derrame"], bien)
	_ok("A2 la tabla tiene exactamente resina, agua, baba y humo", ok_tabla and not JarronCargado.valido("pimienta") and not JarronCargado.valido(""))
	_ok("A3 resina = bomba_resina, baba = tarro_baba, humo = bomba_humo", JarronCargado.CONTENIDOS["resina"]["objeto"] == "bomba_resina" and JarronCargado.CONTENIDOS["baba"]["objeto"] == "tarro_baba" and JarronCargado.CONTENIDOS["humo"]["objeto"] == "bomba_humo")
	var r1: Dictionary = Puzle3D.parsear("; pieza jj jarron 3 3 contenido=resina")
	_ok("A4 `; pieza jj jarron 3 3 contenido=resina` lo lee el juego sin avisos", (r1["avisos"] as Array).is_empty(), str(r1["avisos"]))
	var todos_ok: bool = true
	for k in JarronCargado.CONTENIDOS:
		todos_ok = todos_ok and (Puzle3D.parsear("; pieza jj jarron 3 3 contenido=%s" % k)["avisos"] as Array).is_empty()
	_ok("A5 los cuatro contenidos se leen", todos_ok)
	var r2: Dictionary = Puzle3D.parsear("; pieza jj jarron 3 3 contenido=pimienta")
	_ok("A6 `contenido=pimienta` se rechaza con un aviso", not (r2["avisos"] as Array).is_empty(), str(r2["avisos"]))
	var r3: Dictionary = Puzle3D.parsear("; pieza jj caja 3 3 contenido=resina")
	_ok("A7 una caja no admite `contenido=` (solo el jarrón)", not (r3["avisos"] as Array).is_empty(), str(r3["avisos"]))
	var r4: Dictionary = Puzle3D.parsear("; pieza jj jarron 3 3")
	_ok("A8 sin `contenido=` el jarrón se lee como siempre", (r4["avisos"] as Array).is_empty())
	var catalogo: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/catalogo_puzles.gd")
	_ok("A9 el catálogo conoce el parámetro (ESPEJO_PIEZAS del jarrón)", catalogo.contains("\"jarron\": {\"botin\": \"nada\", \"cantidad\": \"nada\", \"alto\": \"nada\", \"celdas\": \"orden\", \"modelo\": \"nada\", \"contenido\": \"nada\"}"))


# ---------------------------------------------------------------------------------------------------------------------
#  B · la marca y la pista
# ---------------------------------------------------------------------------------------------------------------------

func _marca_y_pista() -> void:
	print("--- B · la marca visible y la pista")
	await avanzar_s(0.5)
	var cj: Vector2i = claro + Vector2i(-1, 0)
	_poner(claro)
	await avanzar_s(0.3)
	var vacio: Rompible3D = _cargado(claro + Vector2i(-1, 2), "jarron_vacio", "", "oro", 5)
	var jr: Rompible3D = _cargado(cj, "jarron_marca", "resina")
	await avanzar(3)
	_ok("B1 el jarrón vacío no lleva marca ni nombre de contenido", vacio.get_node_or_null("marca_contenido") == null and vacio.nombre_contenido() == "" and vacio.contenido == "" and vacio.causa == "golpe")
	var marca: Node3D = jr.get_node_or_null("marca_contenido") as Node3D
	# 8/12 (3.ª pasada de la resina): la marca de resina es una sola película continua («pelicula»), ya no un aro y un tapón sueltos; esta prueba solo exige que haya marca con mallas
	_ok("B2 el jarrón cargado lleva la marca (película de resina: una malla continua)", marca != null and marca.get_child_count() >= 1 and marca.get_child(0) is MeshInstance3D and (marca.get_child(0) as MeshInstance3D).mesh != null)
	var col: Color = JarronCargado.CONTENIDOS["resina"]["color"]
	var mat: Material = (marca.get_child(0) as MeshInstance3D).material_override if marca != null else null
	# 8/12: la resina usa el shader de sustancia (su `color_base` es el color del contenido); el resto, StandardMaterial3D
	var col_mat: Color = Color(0, 0, 0, 0)
	if mat is ShaderMaterial:
		col_mat = (mat as ShaderMaterial).get_shader_parameter("color_base")
	elif mat is StandardMaterial3D:
		col_mat = (mat as StandardMaterial3D).albedo_color
	_ok("B3 y la marca es del color del contenido (resina %s)" % col.to_html(false), mat != null and col_mat.is_equal_approx(col))
	var m_v: Node3D = vacio.get_node_or_null("modelo") as Node3D
	var m_c: Node3D = jr.get_node_or_null("modelo") as Node3D
	_ok("B4 el modelo del cargado es el mismo que el del vacío: misma escala, sin deformar (uniforme)", m_v != null and m_c != null and m_v.scale.is_equal_approx(m_c.scale) \
		and is_equal_approx(m_c.scale.x, m_c.scale.y) and is_equal_approx(m_c.scale.y, m_c.scale.z) and marca != null and marca.scale == Vector3.ONE, "vacío %s · cargado %s" % [m_v.scale if m_v != null else "-", m_c.scale if m_c != null else "-"])
	_ok("B5 el jarrón cargado se nombra «resina» y el vacío no", jr.nombre_contenido() == "resina" and vacio.nombre_contenido() == "")
	_ok("B6 el candidato más cercano es el cargado (a 1 casilla) y la pista dice «Coger (resina)»", c.candidato() == jr and c.accion_pista() == "Coger (resina)", "candidato %s · pista «%s»" % [c.candidato(), c.accion_pista()])
	vacio.queue_free()
	await avanzar(2)
	if await _coger(jr):
		_ok("B7 con él en brazos la pista dice «Lanzar (resina)»", c.accion_pista() == "Lanzar (resina)", c.accion_pista())
		_poner_mirada(Vector3.RIGHT)
		await avanzar(2)
		_tecla(KEY_Q, true)
		await avanzar(1)
		_tecla(KEY_Q, false)
		await _hasta(func() -> bool: return c.estado == CargarObjeto3D.Estado.LIBRE, 2.0)
		_ok("B8 Q lo suelta entero (no se rompe: la resina NO estalla)", not jr.roto_ya and jr.efecto_aplicado == 0 and _cuenta_total() == 0)
		Terreno3D.liberar_celda(jr.celda)        # soltado bloquea su casilla; queue_free no la libera
		jr.queue_free()
		await avanzar(2)
	else:
		_ok("B7 (no se pudo coger: se salta)", false)
	var v2: Rompible3D = _cargado(cj, "jarron_vacio2", "")
	await avanzar_s(0.3)
	_ok("B9 con un jarrón vacío la pista sigue siendo «Coger»", c.accion_pista() == "Coger", c.accion_pista())
	v2.queue_free()
	await avanzar(2)


# ---------------------------------------------------------------------------------------------------------------------
#  C · cada contenido por cada causa
# ---------------------------------------------------------------------------------------------------------------------

## El orden va de lo que no deja rastro a la resina, que va la última (el fuego del suelo no debe romper el jarrón del siguiente caso).
const ORDEN_CONTENIDOS: Array = ["humo", "baba", "agua", "resina"]


func _causas(causa: String) -> void:
	print("--- C · todos los contenidos, causa «%s»" % causa)
	for k in ORDEN_CONTENIDOS:
		await _caso(String(k), causa)
	await avanzar_s(8.0)         # que acabe la baba y el fuego antes del siguiente grupo


func _caso(contenido: String, causa: String) -> void:
	var cj: Vector2i = claro + Vector2i(-1, 0)
	var etiqueta: String = "%s / %s" % [contenido, causa]
	_poner(claro, Vector3.RIGHT)
	j.vida = 100000.0
	j._t_inv = 0.0
	await avanzar_s(0.4)
	if contenido == "resina" and causa == "golpe":
		var cx: Vector2i = claro + Vector2i(1, 0)
		var quien: Array = []
		for ch in maqueta.get_children():
			if ch is Node3D and Terreno3D.celda_de((ch as Node3D).global_position) == cx:
				quien.append("%s(%s)" % [ch.name, ch.get_class()])
		print("      [depuración] antes: bloqueada(claro+1) %s · en esa casilla %s" % [Terreno3D.bloqueada(cx), quien])
	var jr: Rompible3D = _cargado(cj, "j_%s_%s" % [contenido, causa], contenido)
	await avanzar(3)
	var n0: int = _cuenta(contenido, causa)
	var total0: int = _cuenta_total()
	# el que recibe el efecto: delante del punto donde va a romper
	var pos_g: Vector3 = jr.global_position + Vector3(1.0, 0.0, 0.0)
	if causa == "lanzado":
		var cg: Vector2i = claro + Vector2i(3, 0)
		pos_g = Terreno3D.centro_de(cg, Terreno3D.y_pies(cg))
	elif causa == "en_brazos":
		pos_g = j.position + Vector3(1.1, 0.0, 0.0)
	var g: Combate3D = _goblin(pos_g)
	if contenido == "agua":
		CorazaElemento3D.equipar(g, "brasa")
	await avanzar(2)
	var h0: float = g.health
	var cel_agua: Vector2i = Terreno3D.celda_de(pos_g)
	var agua0: float = _agua_en(cel_agua) if contenido == "agua" else 0.0
	match causa:
		"golpe":
			match contenido:
				"resina":
					jr.recibir_explosion(jr.global_position)
				"humo":
					jr.push(Vector3.RIGHT, 5.0)
				"baba":
					jr.on_spell_hit(load("res://nucleo/water_rune.tres") as RuneData)
				"agua":
					jr.on_spell_hit(load("res://nucleo/fire_rune.tres") as RuneData)
		"lanzado":
			if not await _coger(jr):
				_ok("C0 %s: no se pudo coger" % etiqueta, false)
				_limpiar()
				return
			_poner_mirada(Vector3.RIGHT)
			await avanzar(2)
			await _pulsar(KEY_E)
			await _hasta(func() -> bool: return jr.roto_ya, 3.0)
		"en_brazos":
			if not await _coger(jr):
				_ok("C0 %s: no se pudo coger" % etiqueta, false)
				_limpiar()
				return
			_poner_mirada(Vector3.RIGHT)
			await avanzar(2)
			j.recibir_dano(6.0, j.position + Vector3(2.0, 0.0, 0.0))
			await avanzar(2)
	await avanzar(3)
	var r: Dictionary = jr.efecto_ultimo
	print("      %s: efecto %s · punto %s · enemigos %s · vida goblin %.1f → %.1f · stun %.2f" % [etiqueta, r, snappedf(jr.global_position.x, 0.01), r.get("enemigos", "-"), h0, g.health, g.stun_timer])
	if causa == "lanzado":
		var bl: Array = []
		for dx in range(0, 5):
			bl.append("%s:%s" % [dx, Terreno3D.bloqueada(claro + Vector2i(dx, 0))])
		print("      [depuración] claro %s bloqueadas %s casilla %s" % [claro, bl, Terreno3D.casilla])
		print("      [depuración] jugadora %s · goblin %s (pos_g %s) · último %s" % [j.position, g.position, pos_g, c.ultimo])
	_ok("C1 %s: el jarrón se rompe y suelta su contenido UNA vez" % etiqueta, jr.roto_ya and jr.efecto_aplicado == 1 and not r.is_empty())
	_ok("C2 %s: el efecto sabe qué era y por qué se rompió" % etiqueta, String(r.get("contenido", "")) == contenido and String(r.get("causa", "")) == causa)
	_ok("C3 %s: queda UN evento «jarron_cargado» con contenido y causa" % etiqueta, _cuenta(contenido, causa) == n0 + 1 and _cuenta_total() == total0 + 1)
	_ok("C4 %s: no suelta botín (botin = nada)" % etiqueta, jr.soltado.is_empty() and jr.botin == "nada")
	_ok("C5 %s: la marca desaparece con el jarrón" % etiqueta, not (jr.get_node("marca_contenido") as Node3D).visible)
	match contenido:
		"resina":
			_ok("C6 %s: es el efecto de la bomba de resina (fuego en la casilla) y alcanza al goblin de al lado" % etiqueta, String(r.get("efecto", "")) == "fuego" and int(r.get("enemigos", 0)) >= 1 and g.health < h0 - 9.0, "vida %.1f → %.1f" % [h0, g.health])
		"baba":
			var cb: Vector2i = Terreno3D.celda_de(jr.global_position)
			var pegajosas: int = 0
			for dd in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if Terreno3D.estados != null and Terreno3D.estados.tiene(cb + (dd as Vector2i), EstadosSuelo3D.PEGAJOSA):
					pegajosas += 1
			print("      [baba] casilla de rotura %s · bloqueada %s · pegajosas %d de 5 · jugadora en %s · goblin en %s" % [cb, Terreno3D.bloqueada(cb), pegajosas, Terreno3D.celda_de(j.position), Terreno3D.celda_de(g.position)])
			_ok("C6 %s: es el efecto del tarro de baba (la casilla de rotura y sus cuatro vecinas, pegajosas salvo las tapadas)" % etiqueta, String(r.get("efecto", "")) == "baba" and pegajosas == int(r.get("casillas", -1)) and pegajosas >= 4, "casillas %s · pegajosas %d" % [r.get("casillas", "-"), pegajosas])
		"humo":
			_ok("C6 %s: es el efecto de la bomba de humo (el goblin de al lado pierde de vista a la jugadora)" % etiqueta, String(r.get("efecto", "")) == "humo" and int(r.get("enemigos", 0)) >= 1 and g.cegado > 2.0, "cegado %.2f" % g.cegado)
		"agua":
			await avanzar(4)
			_ok("C6 %s: es el derrame sin daño de la tinaja (casillas con agua: %s)" % [etiqueta, r.get("celdas", "-")], String(r.get("efecto", "")) == "derrame" and int(r.get("celdas", 0)) >= 1 and int(r.get("alcanzados", 0)) >= 1)
			_ok("C7 %s: el agua derramada rompe de verdad la costra de brasa del goblin de al lado (%s)" % [etiqueta, g.coraza.estado if g.coraza != null else "sin coraza"], g.coraza != null and g.coraza.estado == "rota")
			_ok("C8 %s: sin daño (el derrame no quita vida; el golpe del jarrón lanzado sí)" % etiqueta, causa == "lanzado" or g.health >= h0 - 0.01, "vida %.1f → %.1f" % [h0, g.health])
			print("      agua: %.3f → %.3f (suma de la casilla y sus vecinas)" % [agua0, _agua_en(cel_agua)])
	if causa == "lanzado":
		_ok("C9 %s: lo lanzado aturde al que acierta (%.2f s)" % [etiqueta, CargarObjeto3D.ATURDE_LANZADO], g.stun_timer > 0.3 and g.stun_timer <= CargarObjeto3D.ATURDE_LANZADO + 0.001, "stun %.2f" % g.stun_timer)
	_limpiar()
	await avanzar(2)


## El detalle del jarrón de resina que se le cae a la jugadora de los brazos: dónde estalla y qué le pasa a ella.
func _resina_en_brazos() -> void:
	print("--- C · la resina en brazos: ¿alcanza a la jugadora?")
	await avanzar_s(6.0)
	_poner(claro, Vector3.RIGHT)
	j.vida = 100000.0
	j._t_inv = 0.0
	await avanzar_s(0.4)
	var cj: Vector2i = claro + Vector2i(-1, 0)
	var jr: Rompible3D = _cargado(cj, "j_resina_pies", "resina")
	await avanzar(3)
	if not await _coger(jr):
		_ok("C10 no se pudo coger", false)
		return
	_poner_mirada(Vector3.RIGHT)
	await avanzar(2)
	var cel_j: Vector2i = Terreno3D.celda_de(j.position)
	var vida0: float = j.vida
	j.recibir_dano(6.0, j.position + Vector3(2.0, 0.0, 0.0))
	await avanzar(2)
	var d: float = _plano(jr.global_position, j.position)
	var vida1: float = j.vida
	await avanzar_s(2.0)
	var vida2: float = j.vida
	var quemada: bool = Terreno3D.estados != null and Terreno3D.estados.tiene(cel_j, EstadosSuelo3D.QUEMADA)
	var arde: bool = j.has_method("esta_ardiendo") and bool(j.call("esta_ardiendo"))
	print("      en brazos: estalla a %.2f u de la jugadora · su casilla %s, la del estallido %s · vida %.1f → %.1f (golpe) → %.1f (2 s después) · casilla quemada %s · ardiendo %s" % [d, cel_j, Terreno3D.celda_de(jr.global_position), vida0, vida1, vida2, quemada, arde])
	_ok("C10 resina en brazos: estalla a sus pies (≤ 1 u de ella, en su casilla o la vecina)", d <= 1.0 and jr.efecto_aplicado == 1 and String(jr.efecto_ultimo.get("causa", "")) == "en_brazos", "%.2f u" % d)
	_ok("C11 la casilla del estallido es la suya o una vecina", Vector2(Terreno3D.celda_de(jr.global_position) - cel_j).length() <= 1.5)
	_ok("C12 resina en brazos (comportamiento actual, definido): el golpe le quita 6 y la bomba NO le hace daño propio (el fuego lanzable solo daña a enemigos; medido: quemada %s · ardiendo %s · vida %.1f)" % [quemada, arde, vida2], vida1 <= vida0 - 5.9 and vida1 >= vida0 - 6.1 and vida2 >= vida1 - 0.01 and not arde)
	await avanzar_s(9.0)


# ---------------------------------------------------------------------------------------------------------------------
#  D · una sola vez, nace roto, sin contenido, interruptor
# ---------------------------------------------------------------------------------------------------------------------

func _una_sola_vez() -> void:
	print("--- D · el efecto se aplica una sola vez")
	await avanzar_s(0.5)
	var cj: Vector2i = claro + Vector2i(-1, 0)
	var jr: Rompible3D = _cargado(cj, "j_unica", "baba")
	await avanzar(3)
	var t0: int = _cuenta_total()
	jr.golpear()
	await avanzar(2)
	_ok("D1 el primer golpe suelta la baba", jr.roto_ya and jr.efecto_aplicado == 1 and _cuenta_total() == t0 + 1)
	var rune: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	jr.romper()
	jr.golpear()
	jr.on_spell_hit(rune)
	jr.recibir_explosion(Vector3.ZERO)
	jr.push(Vector3.RIGHT, 5.0)
	jr.receive_damage(5.0)
	jr.romper_lanzado(jr.global_position)
	await avanzar(2)
	_ok("D2 romperlo otra vez (golpe, hechizo, explosión, empujón, daño, romper_lanzado) no repite el efecto ni el evento", jr.efecto_aplicado == 1 and _cuenta_total() == t0 + 1)
	jr.queue_free()
	await avanzar(2)


func _sin_contenido() -> void:
	print("--- D · un jarrón sin contenido es el de siempre")
	await avanzar_s(0.5)
	_poner(claro, Vector3.RIGHT)
	await avanzar_s(0.3)
	var cj: Vector2i = claro + Vector2i(-1, 0)
	var t0: int = _cuenta_total()
	# golpeado en su sitio
	var a: Rompible3D = _cargado(cj, "j_vacio_a", "", "oro", 7)
	await avanzar(3)
	_ok("D3 el jarrón sin contenido trae los valores de siempre (contenido «», causa «golpe», sin efecto)", a.contenido == "" and a.causa == "golpe" and a.efecto_aplicado == 0 and a.efecto_ultimo.is_empty() and a.get_node_or_null("marca_contenido") == null)
	a.golpear()
	await avanzar(2)
	_ok("D4 golpeado: se rompe, suelta su botín (7 de oro) y NO hay efecto ni evento", a.roto_ya and a.soltado.size() == 1 and int((a.soltado[0] as Dictionary)["n"]) == 7 and a.efecto_aplicado == 0 and _cuenta_total() == t0)
	await avanzar_s(0.5)
	# lanzado
	var b: Rompible3D = _cargado(cj, "j_vacio_b", "", "oro", 3)
	await avanzar(3)
	var ok_coger: bool = await _coger(b)
	if ok_coger:
		_poner_mirada(Vector3.RIGHT)
		await avanzar(2)
		await _pulsar(KEY_E)
		await _hasta(func() -> bool: return b.roto_ya, 3.0)
		await avanzar(2)
		_ok("D5 lanzado: se rompe con su botín (3 de oro), igual que antes, y no hay efecto ni evento", b.roto_ya and b.soltado.size() == 1 and int((b.soltado[0] as Dictionary)["n"]) == 3 and b.efecto_aplicado == 0 and _cuenta_total() == t0 and bool(c.ultimo.get("rompio", false)))
	else:
		_ok("D5 (no se pudo coger)", false)
	await avanzar_s(0.5)
	# un contenido que no existe cuenta como vacío
	var d: Rompible3D = _cargado(cj, "j_pimienta", "pimienta", "oro", 2)
	await avanzar(3)
	_ok("D6 un contenido que no existe se ignora (sin marca, sin nombre) y rompe como un jarrón vacío", d.contenido == "" and d.get_node_or_null("marca_contenido") == null and d.nombre_contenido() == "")
	d.golpear()
	await avanzar(2)
	_ok("D7 …y no hace nada al romperse", d.roto_ya and d.efecto_aplicado == 0 and _cuenta_total() == t0)


func _nace_roto() -> void:
	print("--- D · un jarrón que nace roto no hace nada")
	var cel: Vector2i = claro + Vector2i(0, 2)
	Flags.i().poner(Rompible3D.flag_de("pruebaJ", "j_roto"))
	var t0: int = _cuenta_total()
	var r := Rompible3D.new()
	r.name = "j_roto"
	r.contenido = "resina"
	r.preparar(cel, "jarron", "nada", 0, false, "pruebaJ", maqueta)
	maqueta.add_child(r)
	await avanzar(4)
	_ok("D8 con su flag puesta nace roto (solo restos)", r.roto_ya and r.n_restos() > 0)
	_ok("D9 …sin marca, sin efecto y sin evento", r.get_node_or_null("marca_contenido") == null and r.efecto_aplicado == 0 and r.efecto_ultimo.is_empty() and _cuenta_total() == t0)
	r.golpear()
	r.romper()
	await avanzar(2)
	_ok("D10 …y romperlo después tampoco hace nada", r.efecto_aplicado == 0 and _cuenta_total() == t0)
	r.queue_free()


func _interruptor() -> void:
	print("--- D · el interruptor")
	var cj: Vector2i = claro + Vector2i(-1, 0)
	var t0: int = _cuenta_total()
	JarronCargado.ACTIVO = false
	var r: Rompible3D = _cargado(cj, "j_apagado", "resina", "oro", 4)
	await avanzar(3)
	_ok("D11 con JarronCargado.ACTIVO = false no hay marca ni nombre", r.get_node_or_null("marca_contenido") == null and r.nombre_contenido() == "")
	r.golpear()
	await avanzar(2)
	_ok("D12 …y se rompe como un jarrón vacío (botín 4 de oro, sin efecto ni evento)", r.roto_ya and r.efecto_aplicado == 0 and _cuenta_total() == t0 and r.soltado.size() == 1)
	JarronCargado.ACTIVO = true


# ---------------------------------------------------------------------------------------------------------------------
#  E · lo lanzado aturde e interrumpe
# ---------------------------------------------------------------------------------------------------------------------

## Hace caer un jarrón (vacío, sin botín) en `punto` como si lo hubieran lanzado en +X: el mismo `_aterrizar` del vuelo de verdad.
func _impacto(punto: Vector3, id: String) -> void:
	var jr: Rompible3D = _cargado(claro + Vector2i(-2, 2), id, "")
	jr.al_coger()
	c._aterrizar({"objeto": jr, "tipo": "jarron", "datos": CargarObjeto3D.COGIBLES["jarron"], "dir": Vector3.RIGHT, "origen": punto - Vector3(3.0, 0.0, 0.0)}, punto)


func _aviso_de(dueno: Node) -> AvisoAtaque3D:
	for a in get_nodes_in_group(AvisoAtaque3D.GRUPO):
		if (a as AvisoAtaque3D).dueno == dueno and not (a as AvisoAtaque3D).cancelado:
			return a as AvisoAtaque3D
	return null


func _esperar_aviso(g: Node, max_s: float = 8.0) -> AvisoAtaque3D:
	var t: float = 0.0
	while t < max_s:
		var a: AvisoAtaque3D = _aviso_de(g)
		if a != null:
			return a
		t += await avanzar_s(1.0 / 30.0)
	return null


func _flechas(g: Combate3D) -> int:
	var n: int = 0
	for h in maqueta.get_children():
		if h is Node3D and (h as Node3D).has_meta("flecha_goblin") and (h as Node3D).get_meta("tirador", null) == g:
			n += 1
	return n


func _pos_celda(cel: Vector2i) -> Vector3:
	return Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))


func _aturdimiento() -> void:
	print("--- E · lo lanzado aturde e interrumpe")
	await avanzar_s(0.5)
	_ok("E0 ATURDE_LANZADO = %.2f s (y ATURDE_ACTIVO)" % CargarObjeto3D.ATURDE_LANZADO, CargarObjeto3D.ATURDE_LANZADO > 0.0 and CargarObjeto3D.ATURDE_ACTIVO)
	# --- el guerrero: control (sin impacto, ataca) y con impacto (no ataca) ---
	_poner(claro, Vector3.RIGHT)
	j.vida = 100000.0
	j._t_inv = 0.0
	await avanzar_s(0.3)
	var ctl: Combate3D = _enemigo(["goblin_warrior_chibi"], _pos_celda(claro + Vector2i(1, 0)))
	_ok("E1 hay un guerrero de verdad", ctl != null)
	if ctl != null:
		var a0: AvisoAtaque3D = await _esperar_aviso(ctl)
		var v0: float = j.vida
		var t_d: float = INF
		var t: float = 0.0
		while t < 4.0 and j.vida >= v0:
			t += await avanzar_s(1.0 / 30.0)
		t_d = t if j.vida < v0 else INF
		_ok("E1b CONTROL: el guerrero prepara el golpe y le pega a la jugadora sin que nadie lo interrumpa (aviso %s, daño a los %.2f s)" % [a0 != null, t_d], a0 != null and t_d != INF)
	_limpiar()
	await avanzar_s(0.5)
	j.vida = 100000.0
	var g: Combate3D = _enemigo(["goblin_warrior_chibi"], _pos_celda(claro + Vector2i(1, 0)))
	var a: AvisoAtaque3D = await _esperar_aviso(g)
	_ok("E2 el guerrero prepara su golpe (aviso en el suelo)", a != null)
	var vida_j: float = j.vida
	var id0: int = g._ataque_id
	_impacto(g.global_position, "imp_guerrero")
	await avanzar(1)
	_ok("E3 el jarrón lanzado le corta el aviso y el golpe pendiente", _aviso_de(g) == null and not g._golpe_pendiente and g._ataque_id != id0 and g._carga <= 0.0, "pendiente %s · carga %.2f" % [g._golpe_pendiente, g._carga])
	_ok("E4 y lo deja aturdido %.2f s" % CargarObjeto3D.ATURDE_LANZADO, g.stun_timer > 0.5 and g.stun_timer <= CargarObjeto3D.ATURDE_LANZADO + 0.001, "stun %.2f" % g.stun_timer)
	await avanzar_s(CargarObjeto3D.ATURDE_LANZADO - 0.15)
	_ok("E5 mientras dura no le pega a la jugadora (vida %.1f)" % j.vida, j.vida == vida_j)
	_limpiar()
	await avanzar_s(0.5)
	# --- el arquero: control (suelta una flecha) y con impacto (no suelta nada) ---
	j.vida = 100000.0
	var arq0: Combate3D = _enemigo(["goblin_archer_chibi"], _pos_celda(claro + Vector2i(1, 0)))
	if arq0 == null or not arq0.arquero:
		_aviso("E6 no hay modelo de arquero; casos saltados")
		_limpiar()
	else:
		arq0.fijo = true
		# 22/12: desde el 18/12 el arquero solo tensa si sale en pantalla (`Combate3D._en_pantalla`). Sin ventana la pantalla es cuadrada, y con la de la partida la cámara abarca 5,3 u a cada
		# lado: a dos casillas caía justo en el borde. Se pone la ventana de la partida y el arquero a UNA casilla (es de puesto: no retrocede).
		root.size = Vector2i(1280, 720)
		await avanzar(3)
		_ok("E6a el arquero sale en pantalla (si no, no dispara: 18/12)", arq0._en_pantalla(), str(root.get_visible_rect().size))
		var aa0: AvisoAtaque3D = await _esperar_aviso(arq0)
		var salio: bool = false
		var t2: float = 0.0
		while t2 < 5.0 and not salio:
			t2 += await avanzar_s(1.0 / 30.0)
			salio = _flechas(arq0) > 0 or j.vida < 100000.0
		_ok("E6 CONTROL: el arquero tensa (aviso %s) y suelta su flecha sin que nadie lo interrumpa (a los %.2f s)" % [aa0 != null, t2], aa0 != null and salio)
		_limpiar()
		await avanzar_s(1.0)
		j.vida = 100000.0
		var arq: Combate3D = _enemigo(["goblin_archer_chibi"], _pos_celda(claro + Vector2i(1, 0)))
		arq.fijo = true
		var aa: AvisoAtaque3D = await _esperar_aviso(arq)
		_ok("E7 el arquero tensa el arco (aviso y línea de mira)", aa != null)
		var f0: int = _flechas(arq)
		_impacto(arq.global_position, "imp_arquero")
		await avanzar(3)
		_ok("E8 el jarrón lanzado le corta el aviso, la línea de mira y el disparo pendiente", _aviso_de(arq) == null and arq._linea == null and not arq._golpe_pendiente and not arq._aviso_carga, "pendiente %s · línea %s" % [arq._golpe_pendiente, arq._linea])
		_ok("E9 y lo deja aturdido %.2f s" % CargarObjeto3D.ATURDE_LANZADO, arq.stun_timer > 0.5 and arq.stun_timer <= CargarObjeto3D.ATURDE_LANZADO + 0.001, "stun %.2f" % arq.stun_timer)
		await avanzar_s(CargarObjeto3D.ATURDE_LANZADO - 0.15)
		_ok("E10 mientras dura no suelta ninguna flecha ni toca a la jugadora", _flechas(arq) == f0 and j.vida == 100000.0, "flechas %d → %d" % [f0, _flechas(arq)])
		_limpiar()
	await avanzar_s(0.5)
	# --- quien no debe aturdirse ---
	var golem: Golem3D = Golem3D.invocar_golem(maqueta, _pos_celda(claro + Vector2i(3, 0)), j, lanzador)
	if golem != null:
		_creados.append(golem)
		golem.quieto = true
		await avanzar(2)
		_ok("E11 el gólem no se aturde con un objeto lanzado (puede_aturdir = false)", not CargarObjeto3D.puede_aturdir(golem))
		_impacto(golem.global_position, "imp_golem")
		await avanzar(1)
		_ok("E12 …y tras el impacto su aturdimiento sigue a 0 (su golpe F ya no lo mueve ni lo corta)", golem.stun_timer == 0.0, "stun %.2f" % golem.stun_timer)
	else:
		_aviso("E11 no hay gólem; caso saltado")
	var ele: Combate3D = Combate3D.invocar_elemental(maqueta, j, lanzador, _pos_celda(claro + Vector2i(3, 1)))
	if ele != null:
		_creados.append(ele)
		_creados.append(ele.pj)
		await avanzar(2)
		_ok("E13 el elemental (y el jefe del bosque, que lo es) no se aturde (puede_aturdir = false)", not CargarObjeto3D.puede_aturdir(ele))
		_impacto(ele.global_position, "imp_elemental")
		await avanzar(1)
		_ok("E14 …y tras el impacto su aturdimiento sigue a 0", ele.stun_timer == 0.0, "stun %.2f" % ele.stun_timer)
	else:
		_aviso("E13 no hay elemental; caso saltado")
	_limpiar()
	await avanzar_s(0.5)
	# --- el escudo de frente lo para: sin aturdimiento; por la espalda sí ---
	var esc: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta, _pos_celda(claro + Vector2i(3, -1)), j, lanzador)
	if esc != null:
		_creados.append(esc)
		_creados.append(esc.pj)
		esc.quieto = true
		await avanzar(2)
		esc.mirada = Vector3(-1.0, 0.0, 0.0)
		_impacto(esc.global_position, "imp_escudo_f")
		_ok("E15 el goblin con escudo que mira al que lanza (de frente) para el golpe y NO queda aturdido", esc.stun_timer == 0.0, "stun %.2f · bloqueos %d" % [esc.stun_timer, esc.escudo.bloqueos if esc.escudo != null else -1])
		await avanzar(2)
		esc.mirada = Vector3(1.0, 0.0, 0.0)
		_impacto(esc.global_position, "imp_escudo_e")
		_ok("E16 …y de espaldas sí queda aturdido", esc.stun_timer > 0.5, "stun %.2f" % esc.stun_timer)
	else:
		_aviso("E15 no hay goblin con escudo; caso saltado")
	_limpiar()
	await avanzar_s(0.5)
	# --- interruptor y valor ---
	CargarObjeto3D.ATURDE_ACTIVO = false
	var gi: Combate3D = _goblin(_pos_celda(claro + Vector2i(3, 0)))
	await avanzar(2)
	_impacto(gi.global_position, "imp_apagado")
	await avanzar(1)
	_ok("E17 con ATURDE_ACTIVO = false el objeto lanzado solo da su daño y su empuje (sin aturdir)", gi.stun_timer == 0.0 and gi.health < 500.0, "stun %.2f · vida %.1f" % [gi.stun_timer, gi.health])
	CargarObjeto3D.ATURDE_ACTIVO = true
	_limpiar()
	_ok("E18 las filas de COGIBLES no han cambiado (jarrón 8/4500, caja 6/3500, piedra 12/6000, barril 4/2500)", float(CargarObjeto3D.COGIBLES["jarron"]["dano"]) == 8.0 and float(CargarObjeto3D.COGIBLES["jarron"]["empuje"]) == 4500.0 \
		and float(CargarObjeto3D.COGIBLES["caja"]["dano"]) == 6.0 and float(CargarObjeto3D.COGIBLES["caja"]["empuje"]) == 3500.0 and float(CargarObjeto3D.COGIBLES["piedra"]["dano"]) == 12.0 \
		and float(CargarObjeto3D.COGIBLES["piedra"]["empuje"]) == 6000.0 and float(CargarObjeto3D.COGIBLES["barril_pequeno"]["dano"]) == 4.0 and float(CargarObjeto3D.COGIBLES["barril_pequeno"]["empuje"]) == 2500.0)


# ---------------------------------------------------------------------------------------------------------------------
#  F · la guardia con las manos ocupadas
# ---------------------------------------------------------------------------------------------------------------------

func _guardia() -> void:
	print("--- F · la guardia con las manos ocupadas")
	await avanzar_s(1.0)
	var gd: Guardia = j.guardia
	_ok("F0 la jugadora trae la guardia", gd != null)
	if gd == null:
		return
	var cj: Vector2i = claro + Vector2i(-1, 0)
	_poner(claro, Vector3.RIGHT)
	j.vida = 100000.0
	await avanzar_s(0.3)
	var jr: Rompible3D = _cargado(cj, "j_guardia_a", "")
	await avanzar(3)
	_ok("F1 CONTROL: con las manos libres la guardia (C) se alza", await _alzar_guardia(gd))
	_tecla(KEY_C, false)
	await avanzar(4)
	_ok("F2 …y se baja al soltar la tecla", not gd.levantada)
	# 1 · con el jarrón en brazos no se alza
	_ok("F3 coge el jarrón", await _coger(jr))
	_tecla(KEY_C, true)
	await avanzar(8)
	_ok("F4 con el jarrón en brazos, mantener la guardia NO la alza (lleva_carga)", not gd.levantada and not j.guardia_alzada() and c.estado == CargarObjeto3D.Estado.CARGANDO and jr.en_brazos)
	_ok("F5 …y el jarrón sigue en brazos sin romperse ni errores", not jr.roto_ya)
	_tecla(KEY_C, false)
	await avanzar(3)
	# 2 · guardia alzada y entonces coger: la guardia baja y la jugadora coge
	_poner_mirada(Vector3.RIGHT)
	await avanzar(2)
	await _pulsar(KEY_Q)
	await _hasta(func() -> bool: return c.estado == CargarObjeto3D.Estado.LIBRE, 2.0)
	await avanzar_s(0.5)
	_ok("F6 CONTROL: de nuevo con las manos libres (tras soltarlo con Q)", c.estado == CargarObjeto3D.Estado.LIBRE)
	var celda_sol: Vector2i = jr.celda
	jr.queue_free()
	await avanzar(2)
	Terreno3D.liberar_celda(celda_sol)
	var jr2: Rompible3D = _cargado(cj, "j_guardia_b", "")
	await avanzar(3)
	_poner(claro, Vector3.RIGHT)
	var alzada: bool = await _alzar_guardia(gd)
	_ok("F7 con la guardia alzada…", alzada)
	await _pulsar(KEY_E)
	await avanzar(3)
	_ok("F8 …coger el jarrón (E) la baja: no se puede tener la guardia con las manos ocupadas", not gd.levantada and (c.estado == CargarObjeto3D.Estado.COGIENDO or c.estado == CargarObjeto3D.Estado.CARGANDO), "guardia %s · estado %d" % [gd.levantada, c.estado])
	await _hasta(func() -> bool: return c.estado == CargarObjeto3D.Estado.CARGANDO, 2.5)
	await avanzar(6)
	_ok("F9 …y aunque siga pulsada la tecla, no se vuelve a alzar mientras lo lleva", not gd.levantada and c.estado == CargarObjeto3D.Estado.CARGANDO)
	_poner_mirada(Vector3.RIGHT)
	await avanzar(2)
	await _pulsar(KEY_E)
	await _hasta(func() -> bool: return jr2.roto_ya, 3.0)
	await _hasta(func() -> bool: return c.estado == CargarObjeto3D.Estado.LIBRE, 2.0)
	await avanzar(6)
	_ok("F10 al lanzarlo y quedar las manos libres, si la tecla sigue pulsada la guardia se alza de nuevo (comportamiento actual, definido)", c.estado == CargarObjeto3D.Estado.LIBRE and gd.levantada, "libre %s · guardia %s" % [c.estado == CargarObjeto3D.Estado.LIBRE, gd.levantada])
	_tecla(KEY_C, false)
	await avanzar(4)
	# 3 · con el jarrón en brazos, la acción `guardia` por clic derecho (acción, no tecla)
	var jr3: Rompible3D = _cargado(cj, "j_guardia_c", "")
	await avanzar(3)
	_poner(claro, Vector3.RIGHT)
	await avanzar_s(0.3)
	var coge: bool = await _coger(jr3)
	Input.action_press("guardia")
	await avanzar(8)
	_ok("F11 la ACCIÓN «guardia» (la que usa el clic derecho) tampoco la alza con el jarrón en brazos", coge and not gd.levantada and not j.guardia_alzada())
	Input.action_release("guardia")
	await avanzar(2)
	# el golpe recibido con él en brazos sigue funcionando y deja la guardia baja
	j._t_inv = 0.0
	j.recibir_dano(6.0, j.position + Vector3(2.0, 0.0, 0.0))
	await avanzar(3)
	_ok("F12 un golpe con él en brazos lo rompe y deja las manos libres sin guardia", jr3.roto_ya and c.estado == CargarObjeto3D.Estado.LIBRE and not gd.levantada)


## Pulsa la guardia (C) y espera a que se alce. true si se alzó.
func _alzar_guardia(gd: Guardia) -> bool:
	_tecla(KEY_C, true)
	for _i in range(8):
		await avanzar(1)
		if gd.levantada:
			return true
	return gd.levantada
