extends "res://herramientas/escenario_base.gd"
## 29/12/2026 · `vaso=sano|rajado` del pulsador de agua: el agua que se ve es el reloj del rearme y la rajada se distingue en seco.
## Sin `vaso`, como antes. Las pilas se ponen sobre PtActivadorAgua solo para la prueba.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pila_rajada.gd

const RUTA: String = "res://escenas/PruebaPtActivadorAgua.tscn"


func _pila(c: Vector2i, vaso: String, rearme: float) -> Pulsador3D:
	var b := Pulsador3D.new()
	b.vaso = vaso
	b.preparar(c, "agua", rearme)
	maqueta.add_child(b)
	return b


## ¿Se ve agua en la boca?
func _agua(b: Pulsador3D) -> bool:
	var l: MeshInstance3D = b.get("_embudo_agua") as MeshInstance3D
	if b.get("_embudo_modelo") != null:
		return l != null and l.mesh != null and l.is_visible_in_tree()
	return (b.get("_mat_lamina") as StandardMaterial3D).albedo_color.a > 0.05


func _mojadas(centro: Vector2i) -> Array:
	var r: Array = []
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c: Vector2i = centro + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(c):
				continue
			if Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) or (Terreno3D.agua_sim != null and Terreno3D.agua_sim.casilla_mojada(c)):
				r.append(c)
	return r


## Tres casillas libres separadas, sin piezas del puzle cerca.
func _sitios() -> Array:
	var puzle: Array = maqueta.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n is Puzle3D)
	var ocupadas: Array = []
	if not puzle.is_empty():
		for pz in (puzle[0] as Puzle3D).piezas():
			ocupadas.append(pz.celda)
	var r: Array = []
	var desde: Vector2i = Terreno3D.celda_de(jugador.global_position)
	for y in range(-20, 21):
		for x in range(-20, 21):
			var c: Vector2i = desde + Vector2i(x, y)
			if r.size() >= 3 or not Terreno3D.en_mapa(c) or not Caminos3D.transitable(c) or Terreno3D.letra_de(c) == "~" or not _mojadas(c).is_empty():
				continue
			if ocupadas.any(func(o: Vector2i) -> bool: return Vector2(o - c).length() < 3.0):
				continue
			if r.any(func(o: Vector2i) -> bool: return Vector2(o - c).length() < 4.0):
				continue
			r.append(c)
	return r


func _escenario() -> void:
	await cargar(RUTA)
	await avanzar_s(1.0)
	var s: Array = _sitios()
	_ok("0 hay tres casillas libres para las pilas", s.size() == 3, str(s))
	if s.size() < 3:
		return
	var vieja: Pulsador3D = _pila(s[0], "", 8.0)
	var sana: Pulsador3D = _pila(s[1], "sano", 8.0)
	var rajada: Pulsador3D = _pila(s[2], "rajado", 0.6)
	var mojadas_antes: Array = _mojadas(s[2])

	_ok("1 en seco las tres están libres y sin agua", not vieja.activo and not sana.activo and not rajada.activo and not _agua(vieja) and not _agua(sana) and not _agua(rajada))
	_ok("2 la raja solo existe en `rajado`", rajada.find_child("Raja", true, false) != null and sana.find_child("Raja", true, false) == null and vieja.find_child("Raja", true, false) == null
			and sana.find_child("Fuga", true, false) == null and vieja.find_child("Fuga", true, false) == null)

	# --- sin `vaso`: como antes (se llena y se vacía en ~1 s aunque siga activa) ---
	vieja.pulsar()
	await avanzar_s(0.3)
	_ok("3 sin vaso: a los 0,3 s activa y con agua", vieja.activo and _agua(vieja), "nivel %.2f" % float(vieja.get("_nivel_embudo")))
	await avanzar_s(1.2)
	_ok("4 sin vaso: a los 1,5 s sigue activa y ya sin agua (como antes)", vieja.activo and not _agua(vieja), "nivel %.2f" % float(vieja.get("_nivel_embudo")))

	# --- sana: el agua es el reloj ---
	sana.pulsar()
	var n0: float = float(sana.get("_nivel_embudo"))
	_ok("5 sana: se llena de golpe", _agua(sana) and n0 >= 0.99, "nivel %.2f" % n0)
	await avanzar_s(4.0)
	var n4: float = float(sana.get("_nivel_embudo"))
	_ok("6 sana: a los 4 s activa, con agua y más baja", sana.activo and _agua(sana) and n4 < n0 - 0.2 and n4 > 0.3, "nivel %.2f" % n4)
	await avanzar_s(3.6)
	_ok("7 sana: a los 7,6 s todavía activa y con agua", sana.activo and _agua(sana), "nivel %.2f" % float(sana.get("_nivel_embudo")))
	await avanzar_s(0.9)
	_ok("8 sana: a los 8,5 s seca y libre", not sana.activo and not _agua(sana))

	# --- rajada ---
	rajada.pulsar()
	var chorro: MeshInstance3D = rajada.get("_chorro_raja") as MeshInstance3D
	_ok("9 rajada: al mojarla se ve el chorro por la raja", chorro != null and chorro.visible)
	await avanzar_s(0.3)
	_ok("10 rajada: a los 0,3 s activa y con agua", rajada.activo and _agua(rajada), "nivel %.2f" % float(rajada.get("_nivel_embudo")))
	await avanzar_s(0.6)
	_ok("11 rajada: a los 0,9 s seca, libre y sin chorro", not rajada.activo and not _agua(rajada) and not chorro.visible)

	# --- la raja mira siempre a la cámara (+Z), también con el embudo corrido de lado ---
	for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		for corrido in [false, true]:
			var por: Vector3 = Vector3.INF
			if corrido:
				por = rajada.global_position + Vector3(0.3, 0.0, 0.3)
			rajada.orientar_cano(d, por)
			var raja: MeshInstance3D = rajada.find_child("Raja", true, false) as MeshInstance3D
			var modelo: Node3D = rajada.get("_embudo_modelo") as Node3D
			var medio := Vector3.ZERO
			var eje := rajada.global_position
			if raja != null:
				medio = raja.global_transform * raja.mesh.get_aabb().get_center()
			if modelo != null:
				eje = modelo.global_transform * AcueductoMeshy.v3(AcueductoMeshy.m("embudo")["boca_centro"])
			var dif: Vector3 = medio - eje
			_ok("12 caño %s%s: la raja por delante del eje, hacia +Z" % [d, " corrido" if corrido else ""],
					raja != null and dif.z > 0.15 and absf(dif.x) < 0.15, str(dif))
	_ok("13 solo queda una fuga tras reorientar", rajada.find_children("Fuga*", "Node3D", false, false).size() == 1)

	# --- el charquito es solo dibujo ---
	await avanzar_s(3.0)          # que caigan gotas
	var nuevas: Array = _mojadas(s[2]).filter(func(c): return not mojadas_antes.has(c))
	_ok("14 el charquito y las gotas no mojan el terreno", rajada.find_child("Charco", true, false) != null and nuevas.is_empty(), str(nuevas))

	# --- la clave del mapa llega a la pieza ---
	_ok("15 el catálogo admite `vaso=sano|rajado`", String(preload("res://escenas/puzle/puzle_datos.gd").CLAVES["pulsador"].get("vaso", "")) == "s:sano|rajado")
	var puzle: Array = maqueta.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n is Puzle3D)
	if not puzle.is_empty():
		var pz = (puzle[0] as Puzle3D).pieza("cats1_pila")
		pz.p["vaso"] = "rajado"
		var cont := Node3D.new()
		maqueta.add_child(cont)
		(puzle[0] as Puzle3D).call("_crear_pulsador", pz, cont)
		_ok("16 `_crear_pulsador` pasa `vaso` antes de dibujar", (pz.nodo as Pulsador3D).vaso == "rajado" and pz.nodo.find_child("Raja", true, false) != null)

	# --- sin el GLB (embudo de piezas simples) no falla ---
	AcueductoMeshy.usar = false
	var simple: Pulsador3D = _pila(s[0] + Vector2i(1, 0), "rajado", 0.6)
	simple.pulsar()
	await avanzar_s(0.3)
	var con_agua: bool = _agua(simple)
	await avanzar_s(0.6)
	_ok("17 sin GLB: también tiene raja y se seca al rearmarse", simple.find_child("Raja", true, false) != null and con_agua and not _agua(simple) and not simple.activo)
	AcueductoMeshy.usar = true
