extends "res://herramientas/escenario_base.gd"
## EL LIBRO DICE LA VERDAD (27/12/2026, MS-1041; presentacion/ui/casillas_hechizo.gd): las notas y las casillas del esquema no prometen lo que el juego no hace. La primera parte no carga nivel;
## la segunda (notas de Carga y Permanencia) lanza en PruebaBosque y compara con lo que el juego deja de verdad:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_libro_veraz.gd

const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")

var _runas: Dictionary = {}


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	for e in ["fire", "water", "earth"]:
		_runas[e] = load("res://nucleo/%s_rune.tres" % e) as RuneData
	Casillas.VERAZ = true
	for e in ["fire", "water", "earth"]:
		_rebote(e)
		_buscar(e)
		_pulso(e)
		_listas(e)
		_posicion(e)
		_fila_quieta(e)
	_apagado()
	Casillas.VERAZ = true
	_notas_tiempo()
	await _contra_el_juego()


## El hechizo de `receta` (ids de glifo en orden de dibujo) con la runa `e`.
func _h(e: String, receta: Array) -> Hechizo:
	var cuenta: Dictionary = {}
	for g in receta:
		cuenta[g] = int(cuenta.get(g, 0)) + 1
	var h: Hechizo = Hechizo.construir(_runas[e] as RuneData, cuenta, 1.0, false, receta)
	h.haz_de_jugadora = true
	if Hechizo.es_toque_con_apoyo(h.elemento, h.glifos):
		h.como_toque()                                   # 27/12/2026 (MS-1041): como lo arma la receta del libro
	return h


func _nombre(e: String, receta: Array) -> String:
	return "%s + %s" % [e, " ".join(receta)]


## ¿Se clasifica `h` en una de las ramas `ramas`? Si no, AVISO y el caso no se fuerza.
func _en_rama(e: String, receta: Array, ramas: Array) -> bool:
	var rama: String = Casillas.rama_de(_h(e, receta))
	if ramas.has(rama):
		return true
	_aviso("%s: se esperaba la rama %s y el juego lo clasifica como «%s»; no se comprueba" % [_nombre(e, receta), str(ramas), rama])
	return false


func _rebote(e: String) -> void:
	for caso in [[["flecha", "rebote"], ["proyectil"]], [["flecha", "linea_z", "rebote"], ["volumen"]], [["linea_x", "rebote"], ["haz"]], [["flecha", "suelo", "rebote"], ["suelo"]]]:      # 29/12: el haz hereda los glifos · 31/12: el suelo que avanza rebota
		var receta: Array = caso[0]
		if not _en_rama(e, receta, caso[1]):
			continue
		var nota: String = String(Casillas.calcular(_h(e, receta))["nota"])
		_ok("rebote %s: promete rebotar" % _nombre(e, receta), nota.contains("rebota") and not nota.contains(Casillas.NOTA_REBOTE_NADA), nota)
	for receta in [["linea_z", "rebote"], ["suelo", "rebote"], ["rebote"]]:
		var h: Hechizo = _h(e, receta)
		if h.proyectil and not h.suelo or h.volumen_viaja and not h.suelo:
			_aviso("%s: el juego lo hace viajar (rama «%s»); no se comprueba como «no hace nada»" % [_nombre(e, receta), Casillas.rama_de(h)])
			continue
		var nota: String = String(Casillas.calcular(h)["nota"])
		_ok("rebote %s: aquí no hace nada" % _nombre(e, receta), nota.contains(Casillas.NOTA_REBOTE_NADA) and not nota.contains("rebota "), "rama %s · rebotes %d · %s" % [Casillas.rama_de(h), h.rebotes, nota])


func _buscar(e: String) -> void:
	for caso in [[["flecha", "buscar"], ["proyectil"]], [["linea_x", "buscar"], ["haz"]]]:      # 29/12: el haz hereda los glifos
		if not _en_rama(e, caso[0], caso[1]):
			continue
		var si: String = String(Casillas.calcular(_h(e, caso[0]))["nota"])
		_ok("buscar %s: persigue" % _nombre(e, caso[0]), si.contains("persigue") and not si.contains(Casillas.NOTA_BUSCAR_NADA), si)
	# 31/12: el suelo que avanza busca, menos la tierra.
	if _en_rama(e, ["flecha", "suelo", "buscar"], ["suelo"]):
		var avance: String = String(Casillas.calcular(_h(e, ["flecha", "suelo", "buscar"]))["nota"])
		var quiere: bool = avance.contains(Casillas.NOTA_BUSCAR_NADA) and not avance.contains("persigue") if e == "earth" else avance.contains("persigue") and not avance.contains(Casillas.NOTA_BUSCAR_NADA)
		_ok("buscar %s: el suelo que avanza %s" % [_nombre(e, ["flecha", "suelo", "buscar"]), "no busca y lo dice" if e == "earth" else "persigue"], quiere, avance)
	for receta in [["linea_z", "buscar"], ["suelo", "buscar"], ["flecha", "linea_z", "buscar"], ["buscar"]]:
		var h: Hechizo = _h(e, receta)
		var rama: String = Casillas.rama_de(h)
		if rama == "proyectil" or rama == "orbita":
			_aviso("%s: el juego lo clasifica como «%s», donde Buscar sí actúa; no se comprueba" % [_nombre(e, receta), rama])
			continue
		var nota: String = String(Casillas.calcular(h)["nota"])
		if h.toque:          # 31/12: en el toque Buscar es la bola imantada
			_ok("buscar %s: espera y va al que se acerque" % _nombre(e, receta), nota.contains("espera en bola · va al que se acerque") and not nota.contains(Casillas.NOTA_BUSCAR_NADA) and not nota.contains("persigue"), nota)
			continue
		_ok("buscar %s: aquí no hace nada" % _nombre(e, receta), nota.contains(Casillas.NOTA_BUSCAR_NADA) and not nota.contains("persigue"), "rama %s · busca %.2f · %s" % [rama, h.busca, nota])


func _pulso(e: String) -> void:
	for receta in [["flecha", "raido"], ["linea_x", "raido"], ["linea_z", "raido"], ["raido"]]:
		var h: Hechizo = _h(e, receta)
		if Casillas.rama_de(h) == "suelo" or h.resuena <= 0.0:
			_aviso("%s: rama «%s», resuena %.1f; no se comprueba la onda" % [_nombre(e, receta), Casillas.rama_de(h), h.resuena])
			continue
		var r: Dictionary = Casillas.calcular(h)
		_ok("pulso %s: pinta la onda" % _nombre(e, receta), not (r["onda"] as Dictionary).is_empty() and not String(r["nota"]).contains(Casillas.NOTA_PULSO_NADA), "rama %s · %s" % [Casillas.rama_de(h), r["nota"]])
	for receta in [["suelo", "raido"], ["flecha", "suelo", "raido"]]:
		if not _en_rama(e, receta, ["suelo"]):
			continue
		var r: Dictionary = Casillas.calcular(_h(e, receta))
		_ok("pulso %s: sin onda y lo dice" % _nombre(e, receta), (r["onda"] as Dictionary).is_empty() and String(r["nota"]).ends_with(Casillas.NOTA_PULSO_NADA), str(r["nota"]))


func _listas(e: String) -> void:
	var casos: Array = [
		[["flecha", "rebote"], []],
		[["flecha", "buscar"], []],
		[["flecha", "raido"], []],
		[["linea_x", "rebote"], []],
		[["linea_x", "buscar"], []],
		[["suelo", "rebote"], ["rebote"]],
		[["suelo", "raido"], ["raido"]],
		[["flecha", "suelo", "rebote"], []],
		[["flecha", "suelo", "buscar"], ["buscar"] if e == "earth" else []],
		[["linea_x", "rebote", "buscar"], []],
		[["suelo", "buscar", "raido"], ["buscar", "raido"]],
	]
	for caso in casos:
		var h: Hechizo = _h(e, caso[0])
		var sale: Array = Array(Casillas.sin_efecto(h))
		sale.sort()
		_ok("sin_efecto %s = %s" % [_nombre(e, caso[0]), str(caso[1])], sale == caso[1], "rama %s · %s" % [Casillas.rama_de(h), str(sale)])


func _posicion(e: String) -> void:
	var d: int = Casillas.DONDE_APUNTAS
	if _en_rama(e, ["linea_x", "posicion"], ["haz"]) and _en_rama(e, ["linea_x"], ["haz"]):
		var sin: Dictionary = Casillas.calcular(_h(e, ["linea_x"]))
		var con: Dictionary = Casillas.calcular(_h(e, ["linea_x", "posicion"]))
		_ok("posición %s: el haz sale del punto apuntado" % e, _mismas(con["golpe"], _desplazadas(sin["golpe"], d)), "%s frente a %s" % [str((con["golpe"] as Dictionary).keys()), str((sin["golpe"] as Dictionary).keys())])
		_ok("posición %s: el haz dice «donde apuntes»" % e, bool(con["apuntas"]) and String(con["nota"]).contains("donde apuntes"), str(con["nota"]))
	if _en_rama(e, ["flecha", "posicion"], ["proyectil"]) and _en_rama(e, ["flecha"], ["proyectil"]):
		var sin: Dictionary = Casillas.calcular(_h(e, ["flecha"]))
		var con: Dictionary = Casillas.calcular(_h(e, ["flecha", "posicion"]))
		var bien: bool = _mismas(con["golpe"], _desplazadas(sin["golpe"], d)) and _mismas(con["paso"], _desplazadas(sin["paso"], d))
		_ok("posición %s: la flecha sale del punto apuntado" % e, bien and bool(con["apuntas"]), "golpe %s · paso %s" % [str((con["golpe"] as Dictionary).keys()), str((con["paso"] as Dictionary).keys())])
		_ok("posición %s: la casilla de salida de la flecha no se pinta como paso" % e, not (con["paso"] as Dictionary).has(Vector2i(d, 0)), str((con["paso"] as Dictionary).keys()))
	if _en_rama(e, ["flecha", "suelo", "posicion"], ["suelo"]) and _en_rama(e, ["flecha", "suelo"], ["suelo"]):
		# 31/12: el suelo avanza. `golpe` es donde se queda la pieza (4 casillas) y `paso`, por donde pasa; con Posición se cuenta desde el punto apuntado.
		var con: Dictionary = Casillas.calcular(_h(e, ["flecha", "suelo", "posicion"]))
		var sin: Dictionary = Casillas.calcular(_h(e, ["flecha", "suelo"]))
		_ok("posición %s: el suelo que avanza sale del punto apuntado" % e, _mismas(con["golpe"], _conjunto([Vector2i(d + 4, 0)])) and _mismas(con["paso"], _conjunto([Vector2i(d, 0), Vector2i(d + 1, 0), Vector2i(d + 2, 0), Vector2i(d + 3, 0)])),
			"golpe %s · paso %s" % [str((con["golpe"] as Dictionary).keys()), str((con["paso"] as Dictionary).keys())])
		_ok("posición %s: sin Posición avanza de 1 a 3 y se queda en 4" % e, _mismas(sin["golpe"], _conjunto([Vector2i(4, 0)])) and _mismas(sin["paso"], _conjunto([Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)])),
			"golpe %s · paso %s" % [str((sin["golpe"] as Dictionary).keys()), str((sin["paso"] as Dictionary).keys())])


## La regla ANTIGUA de Suelo + Flecha (la fila quieta), a propósito con `SUELO_AVANZA` apagado. Se restaura al acabar.
func _fila_quieta(e: String) -> void:
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	var d: int = Casillas.DONDE_APUNTAS
	var nota: String = String(Casillas.calcular(_h(e, ["flecha", "suelo", "rebote"]))["nota"])
	_ok("quieto %s: flecha suelo rebote aquí no hace nada" % e, nota.contains(Casillas.NOTA_REBOTE_NADA) and not nota.contains("rebota "), nota)
	var esperado: Array = [Vector2i(d + 1, 0), Vector2i(d + 2, 0)] if e == "earth" else [Vector2i(d, 0), Vector2i(d + 1, 0)]
	var con: Dictionary = Casillas.calcular(_h(e, ["flecha", "suelo", "posicion"]))["golpe"]
	var sin: Dictionary = Casillas.calcular(_h(e, ["flecha", "suelo"]))["golpe"]
	_ok("quieto %s: la fila de Suelo sale del punto apuntado" % e, _mismas(con, _conjunto(esperado)), str(con.keys()))
	_ok("quieto %s: sin Posición la fila sigue en 1 y 2" % e, _mismas(sin, _conjunto([Vector2i(1, 0), Vector2i(2, 0)])), str(sin.keys()))
	GlifoSuelo.SUELO_AVANZA = avanza_antes


## Con `VERAZ` apagado, lo de antes.
func _apagado() -> void:
	Casillas.VERAZ = false
	for e in ["fire", "water", "earth"]:
		var reb: String = String(Casillas.calcular(_h(e, ["linea_x", "rebote"]))["nota"])
		_ok("apagado %s: el haz vuelve a decir «rebota 1 vez»" % e, reb.contains("rebota 1 vez") and not reb.contains(Casillas.NOTA_REBOTE_NADA), reb)
		var h: Hechizo = _h(e, ["linea_x", "posicion"])
		var largo: int = int(roundf(h.alcance_haz))
		var esperado: Array = []
		for i in range(1, largo + 1):
			esperado.append(Vector2i(i, 0))
		var golpe: Dictionary = Casillas.calcular(h)["golpe"]
		_ok("apagado %s: el haz con Posición vuelve a 1…alcance" % e, largo > 0 and _mismas(golpe, _conjunto(esperado)), str(golpe.keys()))
		var onda: Dictionary = Casillas.calcular(_h(e, ["suelo", "raido"]))
		_ok("apagado %s: Suelo + Pulso vuelve a tener onda" % e, not (onda["onda"] as Dictionary).is_empty() and not String(onda["nota"]).contains(Casillas.NOTA_PULSO_NADA), str(onda["nota"]))
	Casillas.VERAZ = true


func _desplazadas(casillas: Dictionary, d: int) -> Dictionary:
	var res: Dictionary = {}
	for c in casillas:
		res[(c as Vector2i) + Vector2i(d, 0)] = true
	return res


func _conjunto(casillas: Array) -> Dictionary:
	var res: Dictionary = {}
	for c in casillas:
		res[c] = true
	return res


func _mismas(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(c: Variant) -> bool: return b.has(c))


# -------------------------------------------------------------------------------------------- 27/12/2026 (MS-1041): Carga y Permanencia

const C0 := Vector2i(12, 31)
const OESTE_M := Vector3(-1, 0, 0)
const ANCHO_HUECO: float = 130.0

var _disparo_t: float = -1.0
var _haces: int = 0


func _notas(e: String, receta: Array) -> PackedStringArray:
	return String(Casillas.calcular(_h(e, receta))["nota"]).split(" · ", false)


func _dice(nombre: String, e: String, receta: Array, si: Array, no: Array = []) -> void:
	var n: PackedStringArray = _notas(e, receta)
	_ok("%s %s" % [nombre, _nombre(e, receta)], si.all(func(x: Variant) -> bool: return n.has(x)) and no.all(func(x: Variant) -> bool: return not " · ".join(n).contains(x)), "«%s»" % " · ".join(n))


func _notas_tiempo() -> void:
	Casillas.TIEMPOS = true
	_dice("carga", "water", ["flecha", "retardo"], ["tarda 1 s", "pega ×1,5"], ["dura"])
	_dice("carga", "fire", ["flecha", "retardo"], ["tarda 1 s", "pega ×1,5"])
	_dice("carga sin pega (zona)", "fire", ["linea_z", "retardo"], ["tarda 1 s"], ["pega"])
	_dice("con Carga el puente deja de ser puente: muro, y pega", "earth", ["barrera", "linea_x", "retardo"], ["tarda 1 s", "pega ×1,5"])
	_dice("carga sin pega (losa)", "earth", ["suelo", "retardo"], ["tarda 1 s"], ["pega"])
	_dice("carga en trampa", "fire", ["suelo", "retardo"], ["tarda 1 s", "pega ×1,5"])
	_dice("sin Carga no hay notas", "fire", ["flecha"], [], ["tarda", "pega", "dura", "luego"])
	_dice("dura", "fire", ["permanencia"], ["dura 5 s"])
	_dice("dura", "water", ["permanencia"], ["dura lo mismo"])
	_dice("dura", "water", ["flecha", "permanencia"], ["dura lo mismo"])
	_dice("dura", "earth", ["flecha", "permanencia"], ["dura 10 s"])
	_dice("dura", "earth", ["permanencia"], ["dura 10 s", "te sigue"])
	_dice("dura", "fire", ["suelo", "permanencia"], ["dura 22 s"])
	_dice("dura", "fire", ["linea_x", "permanencia"], ["dura lo mismo"])
	_dice("dura", "water", ["linea_z", "permanencia"], ["dura 8 s"])
	_dice("luego", "fire", ["flecha", "retardo", "linea_x"], ["luego: haz"], ["tarda", "pega"])
	_dice("luego", "fire", ["flecha", "retardo", "linea_z"], ["luego: muro"])
	_dice("luego", "water", ["flecha", "retardo", "flecha"], ["luego: flecha"])
	_dice("sin hijo fuera del proyectil (no nace)", "fire", ["flecha", "suelo", "retardo", "linea_x"], [], ["luego"])
	var orden: PackedStringArray = _notas("fire", ["posicion", "flecha", "permanencia"])
	_ok("«donde apuntes» va lo último", orden.size() >= 2 and orden[orden.size() - 1] == Casillas.NOTA_DONDE and orden[0].begins_with("dura"), str(orden))
	var f: Font = TemaInterfaz.fuente()
	for x in ["tarda 1 s", "tarda 3 s", "pega ×1,5", "pega ×2,3", "pega ×3,4", "dura lo mismo", "dura 22 s", "dura 8,9 s", "dura 16 s", "luego: flecha", "luego: muro", "luego: haz", "espera en bola", "va al que se acerque", Casillas.NOTA_REBOTE_NADA]:
		var w: float = f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_ok("cabe «%s»" % x, w <= ANCHO_HUECO, "%.0f px" % w)
	Casillas.TIEMPOS = false
	for caso in [["fire", ["flecha", "retardo"]], ["water", ["permanencia"]], ["fire", ["flecha", "retardo", "linea_x"]]]:
		_dice("apagado, sin notas nuevas", caso[0], caso[1], [], ["tarda", "pega", "dura", "luego"])
	var antes: PackedStringArray = _notas("fire", ["posicion", "flecha", "rebote", "raido"])
	_ok("apagado: el orden de antes", antes.has(Casillas.NOTA_DONDE), str(antes))
	Casillas.TIEMPOS = true


func _vivas() -> Dictionary:
	var r: Dictionary = {"zonas": lanzador._zonas_v2.size(), "cruce": lanzador.zonas_cruce.size(), "solidez": lanzador._solideces_v2.size(), "plataformas": lanzador._plataformas_tierra.size(),
		"bloques": lanzador._bloques.size(), "suelos": lanzador.suelos_vivos().size(), "piedra": 1 if lanzador.piedra_tierra() != null else 0, "orbes": 0}
	for n in root.find_children("*", "", true, false):
		if n is HechizoVivo and (n as HechizoVivo).orbes.any(func(o: Variant) -> bool: return bool((o as Dictionary).get("activo", false))):
			r["orbes"] += 1
	return r


func _lanza(h: Hechizo) -> void:
	var origen: Vector3 = jugador.position
	var dir: Vector3 = OESTE_M
	if h.toque:
		var t: Dictionary = lanzador.ajustar_toque(h, origen, dir)
		origen = t["centro"]
		dir = t["dir"]
	elif h.en_punto:
		origen += OESTE_M * float(Casillas.DONDE_APUNTAS) * Terreno3D.casilla
	lanzador.lanzar_hechizo(h, origen, dir)


## Lanza y mide cuánto vive cada clase de cosa que aparece: {clase: segundos}.
func _mide(h: Hechizo) -> Dictionary:
	var antes: Dictionary = _vivas()
	_lanza(h)
	var t0: float = reloj.t
	var nace: Dictionary = {}
	var muere: Dictionary = {}
	while reloj.t - t0 < 30.0:
		await process_frame
		var v: Dictionary = _vivas()
		var algo: bool = false
		for k in v:
			if int(v[k]) > int(antes[k]):
				algo = true
				if not nace.has(k):
					nace[k] = reloj.t - t0
				muere[k] = reloj.t - t0
		if not algo and reloj.t - t0 > 4.0:
			break
	var r: Dictionary = {}
	for k in nace:
		r[k] = snappedf(float(muere[k]) - float(nace[k]), 0.01)
	await avanzar_s(1.0)
	return r


func _mayor(d: Dictionary, sin_cruce: bool) -> float:
	var m: float = 0.0
	for k in d:
		if not (sin_cruce and k == "cruce"):
			m = maxf(m, float(d[k]))
	return m


## La nota «dura» de la receta + Permanencia frente a lo que dura en el juego, con y sin el glifo.
func _dura(e: String, receta: Array) -> void:
	var con: Array = receta.duplicate()
	con.append("permanencia")
	var h: Hechizo = _h(e, con)
	var nota: String = ""
	for x in _notas(e, con):
		if x.begins_with("dura"):
			nota = x
	var a: Dictionary = await _mide(_h(e, receta))
	var b: Dictionary = await _mide(h)
	var nombre: String = "dura %s: «%s»" % [_nombre(e, con), nota]
	var info: String = "sin %s · con %s" % [str(a), str(b)]
	if nota == Casillas.NOTA_DURA_IGUAL:
		if b.is_empty():
			_aviso(nombre, "no deja nada que se pueda medir: " + info)
		else:
			_ok(nombre, absf(_mayor(a, false) - _mayor(b, false)) < 0.3, info)
		return
	var dicho: float = float(nota.trim_prefix("dura ").trim_suffix(" s").replace(",", "."))
	var medido: float = _mayor(b, h.solidez > 0.0)
	if h.volumen_viaja:
		medido -= h.distancia_max / (h.velocidad if h.velocidad > 0.0 else Hechizo.VELOCIDAD_VIAJE_DEFECTO)      # la nota cuenta desde que llega
	_ok(nombre, absf(medido - dicho) < 0.6 and _mayor(b, h.solidez > 0.0) > _mayor(a, h.solidez > 0.0) + 1.0, "medido %.2f s · %s" % [medido, info])


## ¿Le hace más daño a un enemigo con la Carga? Tiene que coincidir con que la nota diga «pega ×».
func _pega_de_verdad(e: String, receta: Array, casilla: Vector2i) -> void:
	var con: Array = receta.duplicate()
	con.append("retardo")
	var golpes: Array = []
	for r in [receta, con]:
		var p: Vector3 = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
		var trampa: bool = (r as Array).has("suelo")
		var lejos: Vector3 = Terreno3D.centro_de(Vector2i(4, 25), Terreno3D.y_pies(Vector2i(4, 25)))
		var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], lejos if trampa else p)
		var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
		g.quieto = true
		g.position = lejos if trampa else p
		g.casa = g.position
		g.health = 100000.0
		g.vida_max = 100000.0
		await avanzar(3)
		var v0: float = g.health
		_lanza(_h(e, r))
		if trampa:
			await avanzar_s(0.5)
			g.position = p
		var primero: float = 0.0
		var t0: float = reloj.t
		while reloj.t - t0 < 5.0 and primero == 0.0:
			await process_frame
			g.position = p
			if g.health < v0:
				primero = v0 - g.health
		golpes.append(primero)
		g.queue_free()
		modelo.queue_free()
		for s in lanzador.suelos_vivos():
			(s as GlifoSuelo).retirar("prueba")
		await avanzar_s(10.0)
	var promete: bool = " · ".join(_notas(e, con)).contains("pega")
	var nombre: String = "pega %s: la nota %s" % [_nombre(e, con), "lo promete" if promete else "no lo promete"]
	if float(golpes[0]) <= 0.0 or float(golpes[1]) <= 0.0:
		_aviso(nombre, "no le ha llegado el golpe: %s" % str(golpes))
	else:
		_ok(nombre, (float(golpes[1]) > float(golpes[0]) * 1.2) == promete, "primer golpe sin %.1f · con %.1f" % [golpes[0], golpes[1]])


## Segundos desde que se suelta hasta que sale, por el camino del juego (con conjuro).
func _sale_a_los(e: String, receta: Array) -> float:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(String({"fire": "fuego", "water": "agua", "earth": "tierra"}[e]))
	for g in receta:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	_disparo_t = -1.0
	var t0: float = reloj.t
	lanzador.lanzar_pagina_ya(0, jugador.position, OESTE_M, true)
	while _disparo_t < 0.0 and reloj.t - t0 < 10.0:
		await process_frame
	var t: float = _disparo_t - t0 if _disparo_t >= 0.0 else -1.0
	await avanzar_s(2.0)
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	await avanzar_s(8.0)
	return t


func _hijo_nace(receta: Array) -> bool:
	_haces = 0
	_lanza(_h("fire", receta))
	await avanzar_s(8.0)
	return _haces > 0


func _relativas(celdas: Array) -> Dictionary:
	var r: Dictionary = {}
	for c in celdas:
		r[Vector2i(C0.x - (c as Vector2i).x, (c as Vector2i).y - C0.y)] = true
	return r


func _espejo(a: Dictionary, b: Dictionary) -> bool:
	var e: Dictionary = {}
	for c in a:
		e[Vector2i((c as Vector2i).x, -(c as Vector2i).y)] = true
	return _mismas(a, b) or _mismas(e, b)


func _contra_el_juego() -> void:
	await cargar(RUTA_BOSQUE, false)
	if lanzador == null or jugador == null:
		return
	await avanzar(30)
	colocar_jugador(C0)
	await avanzar(5)
	lanzador.conjuro_fase.connect(func(fase: String, _e: String, _p: Vector3) -> void:
		if fase == "disparo":
			_disparo_t = reloj.t)
	lanzador.hechizo_v2.connect(func(_es: String, _el: String, volumen: Dictionary, _o: Vector3, _d: Vector3, _pr: Dictionary) -> void:
		if volumen.has("haz"):
			_haces += 1)
	# Carga: la espera, por el camino del juego (también en lo que sin conjuro no espera: haz y Suelo)
	for caso in [["fire", ["suelo"]], ["fire", ["linea_x"]], ["water", ["flecha"]]]:
		var sin: float = await _sale_a_los(caso[0], caso[1])
		var con_r: Array = (caso[1] as Array).duplicate()
		con_r.append("retardo")
		var con: float = await _sale_a_los(caso[0], con_r)
		var h: Hechizo = _h(caso[0], con_r)
		var nombre: String = "tarda %s: %s s más" % [_nombre(caso[0], con_r), str(h.retardo)]
		if sin < 0.0 or con < 0.0:
			_aviso(nombre, "no ha salido: sin %.2f · con %.2f" % [sin, con])
		else:
			_ok(nombre, absf((con - sin) - h.retardo) < 0.35, "sin %.2f · con %.2f" % [sin, con])
	_ok("luego: el hijo de la flecha nace", await _hijo_nace(["flecha", "retardo", "linea_x"]))
	_ok("sin «luego» en el muro que viaja: el hijo no nace", not await _hijo_nace(["linea_z", "flecha", "retardo", "linea_x"]))
	Engine.time_scale = 5.0                                 # las duraciones son largas; el reloj de la prueba es el del juego
	await _pega_de_verdad("water", ["flecha"], C0 + Vector2i(-3, 0))
	await _pega_de_verdad("fire", ["flecha"], C0 + Vector2i(-3, 0))
	await _pega_de_verdad("fire", ["posicion"], C0 + Vector2i(-3, 0))
	await _pega_de_verdad("fire", ["linea_z", "posicion"], C0 + Vector2i(-3, 0))
	await _pega_de_verdad("earth", ["posicion"], C0 + Vector2i(-3, 0))
	await _pega_de_verdad("fire", ["suelo", "posicion"], C0 + Vector2i(-3, 0))
	for caso in [["fire", []], ["water", []], ["water", ["linea_z"]], ["earth", ["linea_z"]], ["fire", ["flecha"]], ["earth", ["flecha"]], ["earth", []],
			["fire", ["suelo"]], ["earth", ["suelo"]], ["fire", ["linea_z", "flecha"]], ["water", ["linea_z", "flecha"]], ["earth", ["barrera", "linea_x"]],
			["fire", ["repeticion", "retorno"]], ["fire", ["linea_x"]]]:
		await _dura(caso[0], caso[1])
	Engine.time_scale = 1.0
	_aviso("dura con agua que estalla (water + pulso): la nota dice cuánto aguanta la bola antes de reventar; no se mide", " · ".join(_notas("water", ["pulso", "permanencia"])))
	await _reglas_nuevas()


## Las reglas con interruptor que añadió el otro agente: el libro las lee del juego.
func _reglas_nuevas() -> void:
	var antes: Array = [Hechizo.TOQUE_CON_APOYO, GlifoSuelo.FILA_CON_RAYA, GlifoSuelo.PULSO_AL_SALTAR]
	Hechizo.TOQUE_CON_APOYO = true
	GlifoSuelo.FILA_CON_RAYA = true
	GlifoSuelo.PULSO_AL_SALTAR = true
	for receta in [["retardo"], ["permanencia"], ["raido"]]:
		var h: Hechizo = _h("water", receta)
		var r: Dictionary = Casillas.calcular(h)
		_ok("toque con apoyo %s: sigue delante" % _nombre("water", receta), h.toque and _mismas(r["golpe"], _conjunto([Vector2i(1, 0)])), "%s «%s»" % [str((r["golpe"] as Dictionary).keys()), r["nota"]])
	_ok("toque con Pulso: pinta la onda", not (Casillas.calcular(_h("fire", ["raido"]))["onda"] as Dictionary).is_empty())
	_dice("toque con Carga", "water", ["retardo"], ["tarda 1 s", "pega ×1,5"])
	_dice("toque con Carga (zona)", "fire", ["retardo"], ["tarda 1 s", "pega ×1,5"])      # 30/12: el golpe de entrada del toque cargado sí pega más (`toque_cargado`, prueba_entrega_hechizos C1)
	_dice("toque con Permanencia", "fire", ["permanencia"], ["dura 5 s"])
	for receta in [["suelo", "linea_z"], ["suelo", "linea_z", "linea_z"], ["suelo", "linea_z", "linea_z", "linea_z"], ["suelo", "linea_z", "posicion"], ["suelo", "linea_x"]]:
		for e in ["fire", "water"]:
			var h: Hechizo = _h(e, receta)
			var origen: Vector3 = jugador.position + OESTE_M * (float(Casillas.DONDE_APUNTAS) * Terreno3D.casilla if h.glifos.has("posicion") else 0.0)
			var plan: Array = (GlifoSuelo.plan_reguero(lanzador, h, origen, OESTE_M)["pasos"] as Array).map(func(p: Dictionary) -> Vector2i: return p["c"])
			var libro: Dictionary = Casillas.calcular(h)["golpe"]
			_ok("fila %s: las casillas del juego" % _nombre(e, receta), _espejo(libro, _relativas(plan)), "libro %s · juego %s" % [str(libro.keys()), str(_relativas(plan).keys())])
	for receta in [["suelo", "raido"], ["flecha", "suelo", "raido"]]:
		var r: Dictionary = Casillas.calcular(_h("fire", receta))
		var onda: Dictionary = r["onda"]
		var rodeadas: bool = (r["golpe"] as Dictionary).keys().all(func(c: Vector2i) -> bool: return onda.has(c + Vector2i(0, 1)) and onda.has(c + Vector2i(0, -1)))
		_ok("Pulso al saltar %s: onda alrededor de las trampas y sin «sin onda»" % _nombre("fire", receta), rodeadas and not String(r["nota"]).contains(Casillas.NOTA_PULSO_NADA), "%s «%s»" % [str(onda.keys()), r["nota"]])
	_ok("Pulso al saltar: la losa de tierra sigue sin onda", (Casillas.calcular(_h("earth", ["suelo", "raido"]))["onda"] as Dictionary).is_empty())
	Hechizo.TOQUE_CON_APOYO = antes[0]
	GlifoSuelo.FILA_CON_RAYA = antes[1]
	GlifoSuelo.PULSO_AL_SALTAR = antes[2]
	# El muro de tierra ×2 donde apuntas (`MURO_EN_PUNTO_A_REJILLA`): 2 casillas, las del juego
	var m: Hechizo = _h("earth", ["linea_z", "linea_z"])
	var v: Dictionary = HechizoVivo.prever(m, lanzador, jugador.position + OESTE_M * float(Casillas.DONDE_APUNTAS) * Terreno3D.casilla, OESTE_M, 0.0)
	var reales: Array = []
	for vol in v.get("volumenes", []):
		reales.append_array((vol["volumen"] as Dictionary).get("celdas", []))
	var golpe: Dictionary = Casillas.calcular(m)["golpe"]
	_ok("muro de tierra ×2: las casillas del juego", _espejo(golpe, _relativas(reales)), "libro %s · juego %s" % [str(golpe.keys()), str(_relativas(reales).keys())])
