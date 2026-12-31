extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · CUATRO REGLAS DE ENTREGA DE HECHIZOS, cada una con su interruptor, en el nivel PtPosicion:
## MS-1020 el toque con apoyo (`Hechizo.TOQUE_CON_APOYO`) · MS-1018 Suelo + raya = fila de casillas vivas (`GlifoSuelo.FILA_CON_RAYA`) y Pulso al saltar (`GlifoSuelo.PULSO_AL_SALTAR`) ·
## MS-1021 el muro en un punto mide tantas casillas como rayas (`GeometriaV2.MURO_EN_PUNTO_A_REJILLA`, encendido de serie).
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --script res://herramientas/prueba_entrega_hechizos.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const Geo = preload("res://magia/geometria_hechizo.gd")
const NORTE := Vector3(0, 0, -1)
const OESTE := Vector3(-1, 0, 0)
const YO := Vector2i(8, 26)              ## en medio del claro de abajo
const DELANTE := Vector2i(8, 25)
const PARED_YO := Vector2i(2, 26)        ## (1,25) es pared: la fila de través se corta por el oeste
const PUNTO := Vector2i(8, 24)           ## casilla apuntada (con Posición y muros en un punto)

var nacidos: Array = []                  ## casillas de cada HechizoVivo al nacer
var pulsos: Array = []                   ## {origenes, alcanzadas, elemento} de cada Pulso3D que nace


func _runa(archivo: String) -> RuneData:
	return load("res://nucleo/%s_rune.tres" % archivo) as RuneData


func _h(archivo: String, glifos: Dictionary) -> Hechizo:
	return Hechizo.construir(_runa(archivo), glifos)


## El hechizo de una PÁGINA (por donde se marca el toque): `Lanzador3D.receta_de_ficha`.
func _pagina(archivo: String, sigils: Array) -> Hechizo:
	return Lanzador3D.receta_de_ficha({"element": 0, "components": [{"sigils": sigils}]}, _runa(archivo))["hechizo"] as Hechizo


func _punto(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _lanzar(h: Hechizo, desde: Vector2i, dir: Vector3 = NORTE, apunta: Variant = null) -> int:
	colocar_jugador(desde)
	return lanzador.lanzar_hechizo(h, _punto(apunta as Vector2i) if apunta != null else (jugador as Node3D).position, dir)


func _trampas() -> Array:
	return lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == GlifoSuelo.Caso.TRAMPA)


func _celdas() -> Array:
	return _trampas().map(func(s: Variant) -> Vector2i: return (s as GlifoSuelo).celda)


func _iguales(a: Array, b: Array) -> bool:
	return a.size() == b.size() and b.all(func(c: Variant) -> bool: return a.has(c))


func _zona(elemento: String) -> Lanzador3D.ZonaV2:
	for z in lanzador._zonas_v2:
		if is_instance_valid(z) and not (z as Node).is_queued_for_deletion() and z.elemento == elemento:
			return z
	return null


func _limpiar() -> void:
	await avanzar_s(0.8)
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for s in lanzador._solideces_v2.duplicate():
		if is_instance_valid(s):
			(s as Node).queue_free()
	for z in lanzador._zonas_v2.duplicate():
		if is_instance_valid(z):
			(z as Node).queue_free()
	await avanzar_s(1.5)
	Terreno3D.estados.poner(DELANTE, EstadosSuelo3D.MOJADA, false)
	nacidos.clear()
	pulsos.clear()


func _goblin(c: Vector2i) -> Array:
	var p: Vector3 = _punto(c)
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	if modelo == null:
		return []
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	return [g, modelo]


func _quitar(par: Array) -> void:
	for n in par:
		(n as Node).queue_free()
	await avanzar(5)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(20)
	_ok("I0 de serie: toque con apoyo y fila con raya ENCENDIDOS (31/12); pulso al saltar APAGADO; muro en punto ENCENDIDO",
		Hechizo.TOQUE_CON_APOYO and GlifoSuelo.FILA_CON_RAYA and not GlifoSuelo.PULSO_AL_SALTAR and Geo.MURO_EN_PUNTO_A_REJILLA)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	lanzador.hechizo_vivo_creado.connect(func(v: HechizoVivo) -> void: nacidos.append(v._celdas_volumen.duplicate()))
	lanzador.mundo.child_entered_tree.connect(func(n: Node) -> void:
		if n is Pulso3D:
			var p: Pulso3D = n as Pulso3D
			pulsos.append({"origenes": p.origenes.duplicate(), "alcanzadas": p.alcanzadas.duplicate(), "elemento": p.elemento}))
	colocar_jugador(YO)
	await avanzar(5)
	await _toque()
	await _sueltos()
	await _fila()
	await _pulso_trampa()
	await _muro()
	await _carga_en_zona()
	await _muro_que_viaja()
	Hechizo.TOQUE_CON_APOYO = true
	GlifoSuelo.FILA_CON_RAYA = true
	GlifoSuelo.PULSO_AL_SALTAR = false
	Geo.MURO_EN_PUNTO_A_REJILLA = true
	_ok("I9 interruptores como de serie", Hechizo.TOQUE_CON_APOYO and GlifoSuelo.FILA_CON_RAYA and not GlifoSuelo.PULSO_AL_SALTAR and Geo.MURO_EN_PUNTO_A_REJILLA)


# ----------------------------------------------------------------------------------------------------------- 1 · toque

## Lanza `h` desde YO con un enemigo en la casilla de delante y devuelve lo medido.
func _medir(h: Hechizo) -> Dictionary:
	var r: Dictionary = {"celdas": [], "entrada": 0.0, "total": 0.0, "vida_zona": -1.0, "agua": 0.0, "jugadora": 0.0, "antes_de_tiempo": false, "pulsos": []}
	colocar_jugador(YO)
	await avanzar(3)
	jugador.set("vida", jugador.get("vida_max") if jugador.get("vida_max") != null else jugador.get("vida"))
	var vj: float = float(jugador.get("vida"))
	var par: Array = _goblin(DELANTE)
	await avanzar(3)
	var g: Combate3D = par[0]
	var v0: float = g.health
	# el agua del caso anterior tiene que haberse absorbido, o se cuenta como de este
	for k in range(120):
		if Terreno3D.agua_sim.profundidad_casilla(DELANTE) < 0.001:
			break
		await avanzar_s(0.25)
	r["agua_antes"] = Terreno3D.agua_sim.profundidad_casilla(DELANTE)
	lanzador.lanzar_hechizo(h.copiar(), (jugador as Node3D).position, NORTE)
	if h.retardo > 0.0:
		await avanzar_s(h.retardo * 0.5)
		r["antes_de_tiempo"] = not is_equal_approx(g.health, v0) or _zona("fuego") != null
		await avanzar_s(h.retardo * 0.5)
	await avanzar(2)
	r["entrada"] = v0 - g.health
	var z: Lanzador3D.ZonaV2 = _zona(h.elemento)
	if z != null:
		r["vida_zona"] = z.vida
	for k in range(24):
		await avanzar_s(0.1)
		r["agua"] = maxf(float(r["agua"]), Terreno3D.agua_sim.profundidad_casilla(DELANTE))
	r["total"] = v0 - g.health
	r["celdas"] = nacidos[0] if not nacidos.is_empty() else []
	r["jugadora"] = vj - float(jugador.get("vida"))
	r["pulsos"] = pulsos.duplicate()
	await _quitar(par)
	await _limpiar()
	await avanzar_s(3.0)
	return r


func _toque() -> void:
	for archivo in ["fire", "water"]:
		# --- el toque sin glifos es el mismo apagado y encendido ---
		var fotos: Array = []
		var base: Dictionary = {}
		for on in [false, true]:
			Hechizo.TOQUE_CON_APOYO = on
			var h0: Hechizo = _pagina(archivo, [])
			fotos.append([h0.toque, h0.semieje_x, h0.semieje_y, h0.semieje_z, h0.coste_tinta, h0.persiste, h0.permanencia, h0.potencia, h0.dano])
			base = await _medir(h0)
		_ok("T0 %s sin glifos: idéntico apagado y encendido (toque, semiejes, tinta, duración, daño)" % archivo, fotos[0] == fotos[1] and fotos[0][0] and is_equal_approx(fotos[0][1], 0.15) and is_equal_approx(fotos[0][4], 4.0), str(fotos))
		_ok("T0 %s sin glifos: en la casilla de delante" % archivo, base["celdas"] == [DELANTE], str(base["celdas"]))
		print("  T0 %s sin glifos: entrada %.2f, total %.2f, vida zona %.2f, agua %.4f" % [archivo, base["entrada"], base["total"], base["vida_zona"], base["agua"]])
		var medidas: Dictionary = {}
		for glifo in ["retardo", "permanencia", "raido", "rebote"]:
			var n: String = "%s + %s" % [archivo, glifo]
			Hechizo.TOQUE_CON_APOYO = false
			var h_off: Hechizo = _pagina(archivo, [glifo])
			var tinta_receta: float = h_off.coste_tinta
			var off: Dictionary = await _medir(h_off)
			_ok("T1 %s APAGADO: no es toque y sale en la casilla de la jugadora" % n, not h_off.toque and off["celdas"] == [YO], "toque %s, %s" % [h_off.toque, off["celdas"]])
			Hechizo.TOQUE_CON_APOYO = true
			var h: Hechizo = _pagina(archivo, [glifo])
			var on: Dictionary = await _medir(h)
			medidas[glifo] = on
			_ok("T1 %s ENCENDIDO: toque en la casilla de delante" % n, h.toque and on["celdas"] == [DELANTE], "toque %s, %s" % [h.toque, on["celdas"]])
			_ok("T1 %s: la tinta es la de la receta, no 4" % n, is_equal_approx(h.coste_tinta, tinta_receta) and h.coste_tinta > Dano.TINTA_TOQUE, "%.2f (receta %.2f)" % [h.coste_tinta, tinta_receta])
			_ok("T1 %s: la jugadora no pierde vida" % n, is_zero_approx(float(on["jugadora"])), "%.2f" % float(on["jugadora"]))
			print("  T1 %s · apagado: celdas %s, entrada %.2f, total %.2f, agua delante %.4f, daño a la jugadora %.2f · encendido: entrada %.2f, total %.2f, vida zona %.2f, agua %.4f, semieje %.3f, dura %.2f" % [n,
				off["celdas"], off["entrada"], off["total"], off["agua"], off["jugadora"], on["entrada"], on["total"], on["vida_zona"], on["agua"], h.semieje_x, h.persiste + h.permanencia])
			if glifo == "retardo":
				_ok("T2 %s: espera su retardo (nada a mitad de la carga)" % n, h.retardo > 0.0 and not bool(on["antes_de_tiempo"]), "retardo %.2f" % h.retardo)
				_ok("T2 %s: tamaño = toque × lo que la Carga agranda" % n, is_equal_approx(h.semieje_x, Hechizo.TOQUE_SEMIEJE_CAS * h_off.semieje_x / Sigils.RADIO_BASE_V2) and h.semieje_x > Hechizo.TOQUE_SEMIEJE_CAS and h.semieje_x < 0.5, "%.3f" % h.semieje_x)
				_ok("T2 %s: pega más que el toque sin glifos (golpe de entrada)" % n, float(on["entrada"]) > float(base["entrada"]) and float(base["entrada"]) > 0.0, "%.2f frente a %.2f" % [on["entrada"], base["entrada"]])
				if archivo == "water":
					if float(on["agua_antes"]) < 0.001 and float(base["agua_antes"]) < 0.001:
						_ok("T2 %s: echa más agua que el toque sin glifos" % n, float(on["agua"]) > float(base["agua"]) * 1.05, "%.4f frente a %.4f (potencia %.2f)" % [on["agua"], base["agua"], h.potencia])
					else:
						_aviso("T2 %s: agua" % n, "la casilla no se secó antes de medir (%.4f, %.4f): no comprobado" % [on["agua_antes"], base["agua_antes"]])
			if glifo == "permanencia":
				if archivo == "water":
					_aviso("T3 %s: en el mundo" % n, "solo se comprueban los campos del hechizo: el agua de la simulación no tiene duración que alargar")
				_ok("T3 %s: el hechizo dura más que el toque sin glifos" % n, h.persiste + h.permanencia > float(fotos[0][5]) + float(fotos[0][6]), "%.2f frente a %.2f" % [h.persiste + h.permanencia, float(fotos[0][5]) + float(fotos[0][6])])
				if archivo == "fire":
					_ok("T3 %s: la zona vive más" % n, float(on["vida_zona"]) > float(base["vida_zona"]) and float(base["vida_zona"]) > 0.0, "%.2f frente a %.2f" % [on["vida_zona"], base["vida_zona"]])
			if glifo == "raido":
				var ps: Array = on["pulsos"]
				_ok("T4 %s: suelta su onda desde la casilla de delante" % n, not ps.is_empty() and ps.all(func(p: Dictionary) -> bool: return p["origenes"] == [DELANTE]), "%d pulsos, %s" % [ps.size(), str(ps[0]["origenes"]) if not ps.is_empty() else "-"])
		# `buscar` se mira aparte (bloque B): aquí solo que es toque
		Hechizo.TOQUE_CON_APOYO = true
		_ok("T5 %s + buscar: es toque" % archivo, _pagina(archivo, ["buscar"]).toque)
		for malo in ["suelo", "posicion", "flecha", "altura"]:
			_ok("T6 %s + %s (y con la Carga): NO es toque" % [archivo, malo], not _pagina(archivo, [malo]).toque and not _pagina(archivo, ["retardo", malo]).toque)
	Hechizo.TOQUE_CON_APOYO = false


# ----------------------------------------------------------------------------------------- 1b · toque con Buscar (bola imantada) y con Rebote (31/12)

var toques: Array = []                   ## de cada toque que estalla: {celdas, t}
var linajes: Array = []                  ## el linaje de cada hechizo lanzado

func _apuntar_toque(_estado: String, _elemento: String, volumen: Dictionary, _origen: Vector3, _dir: Vector3, _props: Dictionary) -> void:
	toques.append({"celdas": (volumen["celdas"] as Array).duplicate(), "t": reloj.t})


func _apuntar_linaje(v: HechizoVivo) -> void:
	linajes.append(v.linaje)


func _donde(h: Hechizo, dir: Vector3 = NORTE) -> Array:
	colocar_jugador(YO)
	return lanzador.recorrido_de_toque(h, (jugador as Node3D).position, dir).map(func(t: Dictionary) -> Vector2i: return t["celda"])


func _nacidos() -> Array:
	var r: Array = []
	for t in toques:
		r.append((t["celdas"] as Array)[0] if (t["celdas"] as Array).size() == 1 else t["celdas"])
	return r


func _bolas() -> Array:
	return get_nodes_in_group("bola_imantada")


## Planta goblins en `celdas`, lanza `h` desde YO, espera `s` y devuelve {celdas, guia, danos, jugadora, tiempos, pulsos}.
func _tirar(h: Hechizo, celdas: Array, dir: Vector3 = NORTE, s: float = 3.8) -> Dictionary:
	colocar_jugador(YO)
	await avanzar(3)
	var pares: Array = []
	for c in celdas:
		pares.append(_goblin(c as Vector2i))
	await avanzar(3)
	var vidas: Array = pares.map(func(p: Array) -> float: return (p[0] as Combate3D).health)
	var vj: float = float(jugador.get("vida"))
	var guia: Array = _donde(h, dir)
	toques.clear()
	pulsos.clear()
	lanzador.lanzar_hechizo(h.copiar(), (jugador as Node3D).position, dir)
	var t0: float = reloj.t
	await avanzar_s(s)
	var danos: Array = []
	for i in pares.size():
		danos.append(float(vidas[i]) - (pares[i][0] as Combate3D).health)
	var r: Dictionary = {"celdas": _nacidos(), "guia": guia, "danos": danos, "jugadora": vj - float(jugador.get("vida")),
		"tiempos": toques.map(func(t: Dictionary) -> float: return float(t["t"]) - t0), "pulsos": pulsos.duplicate()}
	for p in pares:
		await _quitar(p)
	await _limpiar()
	return r


func _t1(r: Dictionary) -> float:
	return float(r["tiempos"][0]) if not (r["tiempos"] as Array).is_empty() else -1.0


func _brasero(c: Vector2i) -> Reactivo3D:
	var b := Reactivo3D.new()
	b.preparar("brasero", c, "", lanzador.fx, null)
	b.position = _punto(c)
	lanzador.mundo.add_child(b)
	Lanzador3D.bloquear_celda(c)          # como en un nivel: el brasero ocupa su casilla
	return b


func _sueltos() -> void:
	Hechizo.TOQUE_CON_APOYO = true
	lanzador.hechizo_v2.connect(_apuntar_toque)
	lanzador.hechizo_vivo_creado.connect(_apuntar_linaje)
	var buscar: Hechizo = _pagina("fire", ["buscar"])
	var rebote: Hechizo = _pagina("fire", ["rebote"])
	var rebote2: Hechizo = _pagina("fire", ["rebote", "rebote"])
	var cuatro: Hechizo = _pagina("fire", [])
	var carga: Hechizo = _pagina("fire", ["retardo"])
	var dos := Vector2i(8, 24)            ## a 1 casilla de la bola, que nace en DELANTE
	var lejos := Vector2i(8, 23)          ## a 2
	var libres: Array = [DELANTE, dos, lejos, Vector2i(9, 25), Vector2i(10, 25), Vector2i(11, 25), Vector2i(10, 24), Vector2i(10, 26), Vector2i(9, 24), Vector2i(9, 26), Vector2i(10, 23)]
	_ok("B0 las casillas de estas pruebas son suelo libre y a la misma altura", libres.all(func(c: Vector2i) -> bool: return not Terreno3D.bloqueada(c) and not Terreno3D.es_vacio(c) and Terreno3D.altura_en(c) == 0), str(libres))
	_ok("B0 toque con Buscar y con Rebote; espera 3 s y va a 5 casillas/s", buscar.toque and buscar.busca > 0.0 and rebote.toque and rebote.rebotes == 1 and rebote2.rebotes == 2
		and is_equal_approx(Hechizo.TOQUE_ESPERA_S, 3.0) and is_equal_approx(Hechizo.TOQUE_IMAN_CAS_S, 5.0), "%.1f %d %d" % [buscar.busca, rebote.rebotes, rebote2.rebotes])

	# --- la bola nace delante y espera
	colocar_jugador(YO)
	await avanzar(3)
	toques.clear()
	linajes.clear()
	var vida_j: float = float(jugador.get("vida"))
	lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(1.0)
	var bs: Array = _bolas()
	var toy: Node3D = bs[0].bola if bs.size() == 1 else null
	_ok("B1 al lanzar no estalla: una bola esperando en la casilla de delante", bs.size() == 1 and bs[0].celda == DELANTE and toques.is_empty(), "%d bolas, %d toques" % [bs.size(), toques.size()])
	_ok("B1 y se ve: un FuegoToy sobre esa casilla", toy is FuegoToy and toy.is_visible_in_tree() and Terreno3D.celda_de(toy.global_position) == DELANTE, str(toy))
	await avanzar_s(3.0)
	_ok("B1 sin nadie estalla delante a los 3 s", _nacidos() == [DELANTE], str(_nacidos()))
	await avanzar_s(1.5)
	_ok("B1 después no queda bola, ni su dibujo, ni hechizo vivo en el linaje", _bolas().is_empty() and not is_instance_valid(toy) and linajes.size() == 1 and (linajes[0] as HechizoVivo.Linaje).vivos == 0,
		"%d bolas, linaje %s" % [_bolas().size(), str(linajes.map(func(l: Variant) -> int: return l.vivos))])
	_ok("B1 la jugadora no pierde vida", is_equal_approx(float(jugador.get("vida")), vida_j))
	await _limpiar()
	var r: Dictionary = await _tirar(buscar, [])
	_ok("B1 a los 3,0 s (±0,1)", r["celdas"] == [DELANTE] and r["guia"] == [DELANTE] and absf(_t1(r) - 3.0) < 0.1, "%.2f s %s" % [_t1(r), r])

	# --- ya hay alguien cerca: sale enseguida, en cualquier dirección
	r = await _tirar(buscar, [DELANTE])
	_ok("B2 con el goblin en la casilla de delante estalla ahí en el acto", r["celdas"] == [DELANTE] and float(r["danos"][0]) > 0.0 and _t1(r) < 0.2, "%.2f s %s" % [_t1(r), r])
	r = await _tirar(buscar, [lejos])
	_ok("B2 a 2 casillas de la bola: sale enseguida y llega en 0,4 s", r["celdas"] == [lejos] and float(r["danos"][0]) > 0.0 and absf(_t1(r) - 0.4) < 0.12, "%.2f s %s" % [_t1(r), r])
	_ok("B2 la guía pinta la de delante y la del blanco", r["guia"] == [DELANTE, lejos], str(r["guia"]))
	r = await _tirar(buscar, [Vector2i(10, 26)])
	_ok("B2 también hacia atrás y de lado, en (2,1)", r["celdas"] == [Vector2i(10, 26)] and float(r["danos"][0]) > 0.0, str(r))
	r = await _tirar(buscar, [lejos, Vector2i(9, 25)])
	_ok("B2 entre dos, el más cercano a la bola", r["celdas"] == [Vector2i(9, 25)] and float(r["danos"][1]) > 0.0 and is_zero_approx(float(r["danos"][0])), str(r))
	r = await _tirar(buscar, [YO])
	_ok("B2 un blanco en tu casilla: le da a él y tú no pierdes vida", r["celdas"] == [YO] and float(r["danos"][0]) > 0.0 and is_zero_approx(float(r["jugadora"])), str(r))
	for fuera in [Vector2i(11, 25), Vector2i(10, 23)]:
		r = await _tirar(buscar, [fuera])
		_ok("B3 %s queda fuera de alcance: estalla delante a los 3 s" % [fuera], r["celdas"] == [DELANTE] and is_zero_approx(float(r["danos"][0])) and _t1(r) > 2.8 and r["guia"] == [DELANTE], str(r))

	# --- el que ENTRA en el alcance después de lanzar, y el que se mueve
	colocar_jugador(YO)
	var par: Array = _goblin(Vector2i(10, 23))
	await avanzar(3)
	var vida0: float = (par[0] as Combate3D).health
	toques.clear()
	lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(1.2)
	_ok("B4 lejos, la bola sigue esperando", toques.is_empty() and _bolas().size() == 1, str(_nacidos()))
	(par[0] as Node3D).position = _punto(Vector2i(9, 24))
	await avanzar_s(0.8)
	_ok("B4 al entrar en el alcance va y le da", _nacidos() == [Vector2i(9, 24)] and (par[0] as Combate3D).health < vida0 and _bolas().is_empty(), "%s, daño %.2f" % [_nacidos(), vida0 - (par[0] as Combate3D).health])
	(par[0] as Node3D).position = _punto(lejos)
	await avanzar_s(0.5)
	vida0 = (par[0] as Combate3D).health
	toques.clear()
	lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(0.15)
	bs = _bolas()
	var a_medias: Vector3 = bs[0].bola.global_position if bs.size() == 1 else Vector3.ZERO
	_ok("B5 la bola que se ve se ha movido hacia él", bs.size() == 1 and a_medias.z < _punto(DELANTE).z - 0.5 and a_medias.z > _punto(lejos).z, "z %.2f (delante %.2f, blanco %.2f)" % [a_medias.z, _punto(DELANTE).z, _punto(lejos).z])
	(par[0] as Node3D).position = _punto(Vector2i(10, 24))
	await avanzar_s(1.0)
	_ok("B5 si se mueve, lo sigue hasta donde está", _nacidos() == [Vector2i(10, 24)] and (par[0] as Combate3D).health < vida0, str(_nacidos()))
	await _quitar(par)
	await _limpiar()

	# --- paredes, esquinas y alturas
	Lanzador3D.bloquear_celda(dos)
	r = await _tirar(buscar, [lejos])
	_ok("B6 con pared en medio no", r["celdas"] == [DELANTE] and is_zero_approx(float(r["danos"][0])) and _t1(r) > 2.8, str(r))
	# en diagonal, con las dos casillas de la esquina tapadas, la línea pasa por el vértice: tampoco
	Lanzador3D.bloquear_celda(Vector2i(9, 25))
	r = await _tirar(buscar, [Vector2i(9, 24)])
	_ok("B6 ni por el vértice de una esquina cerrada", r["celdas"] == [DELANTE] and is_zero_approx(float(r["danos"][0])), str(r))
	Lanzador3D.liberar_celda(Vector2i(9, 25))
	r = await _tirar(buscar, [Vector2i(9, 24)])
	_ok("B6 con la esquina abierta sí", r["celdas"] == [Vector2i(9, 24)] and float(r["danos"][0]) > 0.0, str(r))
	Lanzador3D.liberar_celda(dos)
	colocar_jugador(YO)
	par = _goblin(lejos)
	await avanzar(3)
	vida0 = (par[0] as Combate3D).health
	toques.clear()
	lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(0.05)
	Lanzador3D.bloquear_celda(dos)
	await avanzar_s(0.4)
	_ok("B6 si se le cruza una pared en el camino, hace el toque donde está", _nacidos() == [DELANTE] and is_equal_approx((par[0] as Combate3D).health, vida0) and _bolas().is_empty(), str(_nacidos()))
	Lanzador3D.liberar_celda(dos)
	await _quitar(par)
	await _limpiar()
	Terreno3D.fijar_altura(lejos, 1)
	r = await _tirar(buscar, [])
	par = _goblin(lejos)
	await avanzar(3)
	_ok("B7 a otra altura no", _donde(buscar) == [DELANTE], str(_donde(buscar)))
	toques.clear()
	lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(3.5)
	_ok("B7 …y el lanzamiento tampoco sube", _nacidos() == [DELANTE], str(_nacidos()))
	await _quitar(par)
	await _limpiar()
	Terreno3D.fijar_altura(lejos, 0)

	# --- braseros
	var sitio := Vector2i(10, 25)
	var b: Reactivo3D = _brasero(sitio)
	await avanzar(5)
	var agua: Hechizo = _pagina("water", ["buscar"])
	_ok("B8 brasero apagado: el fuego lo busca y el agua no", _donde(buscar) == [DELANTE, sitio] and _donde(agua) == [DELANTE], "fuego %s, agua %s" % [_donde(buscar), _donde(agua)])
	r = await _tirar(agua, [])
	_ok("B8 el agua estalla delante", r["celdas"] == [DELANTE] and not b.is_lit, str(r))
	r = await _tirar(buscar, [])
	_ok("B8 el fuego va y lo enciende", r["celdas"] == [sitio] and b.is_lit and _t1(r) < 1.0, str(r))
	_ok("B8 encendido ya no atrae", _donde(buscar) == [DELANTE], str(_donde(buscar)))
	b.queue_free()
	Lanzador3D.liberar_celda(sitio)
	await avanzar(10)

	# --- Permanencia, Carga, agua y Pulso
	var perma: Hechizo = _pagina("fire", ["buscar", "permanencia"])
	r = await _tirar(perma, [], NORTE, 3.0 + perma.permanencia + 0.8)
	_ok("B9 con Permanencia espera lo que suma el glifo", perma.permanencia > cuatro.permanencia and absf(_t1(r) - (3.0 + perma.permanencia)) < 0.1, "%.2f s, permanencia %.2f (toque solo %.2f)" % [_t1(r), perma.permanencia, cuatro.permanencia])
	var cb: Hechizo = _pagina("fire", ["buscar", "retardo"])
	r = await _tirar(cb, [lejos], NORTE, cb.retardo + 1.0)
	_ok("B10 Carga + Buscar: primero la carga y luego va", r["celdas"] == [lejos] and float(r["danos"][0]) > 0.0 and absf(_t1(r) - (cb.retardo + 0.4)) < 0.15, "%.2f s, carga %.2f" % [_t1(r), cb.retardo])
	r = await _tirar(cb, [], NORTE, cb.retardo + 3.8)
	_ok("B10 sin nadie, la carga y los 3 s", r["celdas"] == [DELANTE] and absf(_t1(r) - (cb.retardo + 3.0)) < 0.12, "%.2f s" % _t1(r))
	for k in range(120):
		if Terreno3D.agua_sim.profundidad_casilla(lejos) < 0.001:
			break
		await avanzar_s(0.25)
	colocar_jugador(YO)
	par = _goblin(lejos)
	await avanzar(3)
	toques.clear()
	var agua_antes: float = Terreno3D.agua_sim.profundidad_casilla(lejos)
	lanzador.lanzar_hechizo(agua.copiar(), (jugador as Node3D).position, NORTE)
	await avanzar_s(0.1)
	bs = _bolas()
	_ok("B11 con agua la bola es de agua", bs.size() == 1 and bs[0].bola is AguaToy, str(bs.size()))
	var agua_max: float = 0.0
	for k in range(24):
		await avanzar_s(0.1)
		agua_max = maxf(agua_max, Terreno3D.agua_sim.profundidad_casilla(lejos))
	_ok("B11 y va a por él y echa allí su agua", _nacidos() == [lejos] and agua_antes < 0.001 and agua_max > 0.001, "%s, agua %.4f → %.4f" % [_nacidos(), agua_antes, agua_max])
	await _quitar(par)
	await _limpiar()
	r = await _tirar(_pagina("fire", ["buscar", "raido"]), [lejos])
	var origenes: Array = (r["pulsos"] as Array).map(func(p: Dictionary) -> Variant: return p["origenes"])
	_ok("B12 el Pulso suena donde estalla", r["celdas"] == [lejos] and origenes == [[lejos]], str(origenes))

	# --- la previsión, y la misma bola de la mano
	colocar_jugador(YO)
	par = _goblin(lejos)
	await avanzar(3)
	var previstos: Array = (HechizoVivo.prever(buscar, lanzador, (jugador as Node3D).position, NORTE)["golpes"] as Array).map(func(gp: Dictionary) -> Object: return gp["obj"])
	_ok("B13 la previsión da el golpe en el que hay al alcance", previstos.has(par[0]), str(previstos.size()))
	await _quitar(par)
	await _limpiar()
	var vfx: VfxToyJuego = lanzador.mundo.get_node_or_null("VfxToyJuego") as VfxToyJuego
	if vfx == null:
		_ok("B14 el nivel tiene VfxToyJuego", false)
	else:
		colocar_jugador(YO)
		vfx._empezar_carga("fuego", (jugador as Node3D).position + Vector3(0, 1, 0))
		var en_mano: Node3D = vfx._carga
		lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
		bs = _bolas()
		_ok("B14 la bola que flota es la misma que se cargaba en la mano", en_mano != null and bs.size() == 1 and bs[0].bola == en_mano and vfx._carga == null)
		await avanzar_s(0.5)
		_ok("B14 …y acaba en su casilla", Terreno3D.celda_de(en_mano.global_position) == DELANTE, str(Terreno3D.celda_de(en_mano.global_position)))
		await avanzar_s(3.5)
		await _limpiar()

	# --- limpieza: muerta, otro nivel, lanzamiento borrado
	for caso in ["muerta", "nivel", "borrado"]:
		colocar_jugador(YO)
		await avanzar(3)
		toques.clear()
		var mundo_antes: Node3D = Terreno3D.mundo_s
		var otro_mundo := Node3D.new()
		lanzador.lanzar_hechizo(buscar.copiar(), (jugador as Node3D).position, NORTE)
		await avanzar_s(0.5)
		bs = _bolas()
		var suyo: Node3D = bs[0].bola if bs.size() == 1 else null
		var tenia: bool = suyo != null            # una vez liberada, comparar con null ya no sirve
		if caso == "muerta":
			jugador.set("_t_muerte", 30.0)          # sin esto reaparece en el primer fotograma de física
			jugador.set("muerto", true)
		elif caso == "nivel":
			Terreno3D.mundo_s = otro_mundo
		else:
			(bs[0].vivo as Node).queue_free()
		await avanzar(3)
		var quedaban: int = _bolas().size()
		jugador.set("muerto", false)
		Terreno3D.mundo_s = mundo_antes
		otro_mundo.free()
		await avanzar_s(3.5)
		_ok("B15 %s: la bola se apaga sin golpe y no queda nada" % caso, tenia and quedaban == 0 and not is_instance_valid(suyo) and _bolas().is_empty() and toques.is_empty(),
			"había %s, a los 3 fotogramas %d, al final %d bolas y %d toques %s" % [tenia, quedaban, _bolas().size(), toques.size(), _nacidos()])

	# --- Rebote: no hace nada en el toque
	var solo: Dictionary = await _tirar(cuatro, [DELANTE, lejos], NORTE, 1.6)
	for caso in [["×1", rebote], ["×2", rebote2], ["de agua", _pagina("water", ["rebote"])]]:
		r = await _tirar(caso[1], [DELANTE, lejos], NORTE, 1.6)
		_ok("R1 Rebote %s: un solo toque, delante" % caso[0], r["celdas"] == [DELANTE] and r["guia"] == [DELANTE] and is_zero_approx(float(r["danos"][1])), str(r))
		if caso[0] != "de agua":
			_ok("R2 Rebote %s: el mismo golpe que sin él" % caso[0], float(solo["danos"][0]) > 0.0 and absf(float(r["danos"][0]) - float(solo["danos"][0])) < 0.01, "%.2f / %.2f" % [r["danos"][0], solo["danos"][0]])
	var br: Reactivo3D = _brasero(dos)
	await avanzar(5)
	r = await _tirar(rebote, [DELANTE], NORTE, 1.6)
	_ok("R3 no salta a un brasero apagado", r["celdas"] == [DELANTE] and not br.is_lit, str(r))
	br.queue_free()
	Lanzador3D.liberar_celda(dos)
	await avanzar(10)
	r = await _tirar(_pagina("fire", ["buscar", "rebote"]), [Vector2i(9, 25), Vector2i(9, 23)])
	_ok("J1 Buscar + Rebote: va al más cercano y ahí se queda", r["celdas"] == [Vector2i(9, 25)] and r["guia"] == [DELANTE, Vector2i(9, 25)], str(r))
	var cr: Hechizo = _pagina("fire", ["rebote", "retardo"])
	r = await _tirar(cr, [DELANTE, lejos], NORTE, cr.retardo + 1.2)
	_ok("J3 Carga + Rebote: un solo toque, tras la carga", r["celdas"] == [DELANTE] and float(r["danos"][0]) > 0.0 and is_zero_approx(float(r["danos"][1])), str(r))
	r = await _tirar(_pagina("fire", ["raido", "rebote"]), [DELANTE, lejos], NORTE, 1.6)
	origenes = (r["pulsos"] as Array).map(func(p: Dictionary) -> Variant: return p["origenes"])
	_ok("J4 Pulso + Rebote: una sola onda", r["celdas"] == [DELANTE] and origenes == [[DELANTE]], str(origenes))

	# --- notas, libro y nombre
	var casillas: GDScript = load("res://presentacion/ui/casillas_hechizo.gd")
	_ok("N1 en el toque Rebote no tiene efecto y Buscar sí", casillas.sin_efecto(rebote) == PackedStringArray(["rebote"]) and casillas.sin_efecto(buscar).is_empty(), "%s / %s" % [casillas.sin_efecto(rebote), casillas.sin_efecto(buscar)])
	var nr: String = casillas.calcular(rebote)["nota"]
	var nb: String = casillas.calcular(buscar)["nota"]
	_ok("N2 notas cortas del libro", nr.contains(casillas.NOTA_REBOTE_NADA) and not nr.contains("salta") and nb.contains("espera en bola · va al que se acerque"), "%s / %s" % [nr, nb])
	_ok("N3 la Carga del toque dice que pega ×1,5", String(casillas.calcular(carga)["nota"]).contains("pega ×1,5"), casillas.calcular(carga)["nota"])
	_ok("N4 notas del lanzador", Lanzador3D.notas_de(buscar).has("Toque: la bola espera delante y va al que se acerque a 2 casillas") and Lanzador3D.notas_de(rebote) == Lanzador3D.notas_de(cuatro),
		"%s %s" % [Lanzador3D.notas_de(buscar), Lanzador3D.notas_de(rebote)])
	_ok("N5 se llama «Toque de fuego…», sin prometer rebote", NombreHechizo.automatico(buscar) == "Toque de fuego que busca" and NombreHechizo.automatico(rebote) == "Toque de fuego" and NombreHechizo.automatico(carga).begins_with("Toque de fuego"),
		"%s / %s / %s" % [NombreHechizo.automatico(buscar), NombreHechizo.automatico(rebote), NombreHechizo.automatico(carga)])

	# --- medidas: tinta y golpe de cada uno frente al toque sin glifos
	for caso in [["toque", cuatro], ["buscar", buscar], ["rebote", rebote], ["carga", carga]]:
		var hm: Hechizo = caso[1]
		var m: Dictionary = await _tirar(hm, [DELANTE], NORTE, hm.retardo + 3.0)
		print("  MEDIDA fuego %s: tinta %.2f, daño a un goblin delante %.2f" % [caso[0], hm.coste_tinta, m["danos"][0]])

	# --- apagado: como antes
	Hechizo.TOQUE_CON_APOYO = false
	for glifo in ["rebote", "buscar"]:
		var off: Hechizo = _pagina("fire", [glifo])
		_ok("A1 APAGADO fuego + %s: no es toque y el recorrido no cambia nada" % glifo, not off.toque and _donde(off) == [YO], str(_donde(off)))
	lanzador.hechizo_v2.disconnect(_apuntar_toque)
	lanzador.hechizo_vivo_creado.disconnect(_apuntar_linaje)

# ----------------------------------------------------------------------------------------------------------- 2 · fila

func _planta(h: Hechizo, desde: Vector2i, dir: Vector3 = NORTE, apunta: Variant = null) -> Array:
	var n: int = _lanzar(h, desde, dir, apunta)
	await avanzar_s(1.0)
	var r: Array = _celdas()
	if n != r.size():
		print("  (plantar dijo %d y hay %s)" % [n, r])
	await _limpiar()
	return r


func _fila() -> void:
	var avanzaba: bool = GlifoSuelo.SUELO_AVANZA      # manda sobre la fila: estas reglas se miden con él apagado
	GlifoSuelo.SUELO_AVANZA = false
	GlifoSuelo.FILA_CON_RAYA = false
	for par in [["muro", {"suelo": 1, "linea_z": 1}], ["haz", {"suelo": 1, "linea_x": 1}]]:
		var r: Array = await _planta(_h("fire", par[1]), YO)
		_ok("F1 APAGADO suelo + %s: una sola trampa a los pies, como antes" % par[0], r == [YO] and not GlifoSuelo.es_reguero(_h("fire", par[1])), str(r))
	var con_flecha_off: Array = await _planta(_h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1}), YO)
	GlifoSuelo.FILA_CON_RAYA = true
	var haz: Array = await _planta(_h("fire", {"suelo": 1, "linea_x": 1}), YO)
	_ok("F2 suelo + haz: 3 casillas hacia delante", haz == [DELANTE, DELANTE + Vector2i(0, -1), DELANTE + Vector2i(0, -2)], str(haz))
	var tres: Array = await _planta(_h("fire", {"suelo": 1, "linea_z": 1}), YO)
	_ok("F3 suelo + muro: 3 de través centradas en la de delante, creciendo desde el centro", tres.size() == 3 and tres[0] == DELANTE and _iguales(tres, [Vector2i(7, 25), DELANTE, Vector2i(9, 25)]), str(tres))
	var h4: Hechizo = _h("fire", {"suelo": 1, "linea_z": 2})
	var cuatro: Array = await _planta(h4, YO)
	_ok("F4 suelo + muro ×2: 4 de través; en el centro exacto, la de más al este", _iguales(cuatro, [Vector2i(7, 25), DELANTE, Vector2i(9, 25), Vector2i(10, 25)]), str(cuatro))
	colocar_jugador(YO)
	(jugador as Node3D).position.x -= 0.25 * Terreno3D.casilla
	lanzador.lanzar_hechizo(h4, (jugador as Node3D).position, NORTE)
	await avanzar_s(1.0)
	_ok("F4 …y pegada al lado oeste de su casilla, la de más al oeste", _iguales(_celdas(), [Vector2i(6, 25), Vector2i(7, 25), DELANTE, Vector2i(9, 25)]), str(_celdas()))
	await _limpiar()
	_ok("F5 nota: «Fila de través: 4 casillas»", Lanzador3D.notas_de(h4).has("Fila de través: 4 casillas"), str(Lanzador3D.notas_de(h4)))
	var cortada3: Array = await _planta(_h("fire", {"suelo": 1, "linea_z": 1}), PARED_YO)
	_ok("F6 con pared al oeste, 3: se corta ese lado y sigue el otro", _iguales(cortada3, [Vector2i(2, 25), Vector2i(3, 25)]), str(cortada3))
	var cortada4: Array = await _planta(h4, PARED_YO)
	_ok("F6 con pared al oeste, 4", _iguales(cortada4, [Vector2i(2, 25), Vector2i(3, 25), Vector2i(4, 25)]), str(cortada4))
	colocar_jugador(Vector2i(2, 25))
	var motivo: String = GlifoSuelo.rechazo(lanzador, h4, (jugador as Node3D).position, OESTE)
	_ok("F7 la central es pared: se rechaza con su motivo y no planta nada", motivo != "" and lanzador.lanzar_hechizo(h4, (jugador as Node3D).position, OESTE) == 0 and _trampas().is_empty(), "«%s»" % motivo)
	# algo ocupa una casilla mientras la fila crece: se corta solo ese lado
	_lanzar(h4, YO)
	Lanzador3D.bloquear_celda(Vector2i(9, 25))
	await avanzar_s(1.0)
	_ok("F8 (9,25) se ocupa mientras crece: se corta el este y el oeste sigue", _iguales(_celdas(), [Vector2i(7, 25), DELANTE]), str(_celdas()))
	Lanzador3D.liberar_celda(Vector2i(9, 25))
	await _limpiar()
	var con_pos: Array = await _planta(_h("fire", {"suelo": 1, "linea_z": 1, "posicion": 1}), YO, NORTE, PUNTO)
	_ok("F9 con Posición: 3 de través centradas en la apuntada", _iguales(con_pos, [Vector2i(7, 24), PUNTO, Vector2i(9, 24)]), str(con_pos))
	var con_flecha: Array = await _planta(_h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1}), YO)
	_ok("F10 flecha + raya + suelo: como siempre, hacia delante", con_flecha == con_flecha_off and con_flecha == [DELANTE, DELANTE + Vector2i(0, -1), DELANTE + Vector2i(0, -2)], "%s / apagado %s" % [con_flecha, con_flecha_off])
	_ok("F11 tierra y hielo siguen sin ser reguero", not GlifoSuelo.es_reguero(_h("earth", {"suelo": 1, "linea_z": 1})) and not GlifoSuelo.es_reguero(_h("ice", {"suelo": 1, "linea_z": 1})))
	GlifoSuelo.FILA_CON_RAYA = false
	GlifoSuelo.SUELO_AVANZA = avanzaba


# ----------------------------------------------------------------------------------------------------------- 3 · pulso

## Planta un reguero de 3 con Pulso, mete un enemigo en la casilla `salta` y devuelve los pulsos que nacen.
func _saltar(archivo: String, salta: Vector2i) -> Array:
	_lanzar(_h(archivo, {"suelo": 1, "flecha": 1, "linea_x": 1, "raido": 1}), YO)
	await avanzar_s(1.0)
	var antes: int = pulsos.size()
	var par: Array = _goblin(salta)
	await avanzar(6)
	var r: Array = pulsos.slice(antes)
	await _quitar(par)
	return r


func _pulso_trampa() -> void:
	var c1: Vector2i = DELANTE
	var c3: Vector2i = DELANTE + Vector2i(0, -2)
	var avanzaba: bool = GlifoSuelo.SUELO_AVANZA      # la trampa del reguero de antes (suelo + flecha quieto)
	GlifoSuelo.SUELO_AVANZA = false
	GlifoSuelo.PULSO_AL_SALTAR = false
	var off: Array = await _saltar("water", c1)
	_ok("P1 APAGADO: la trampa salta y no suelta onda", off.is_empty() and _trampas().size() == 2, "%d pulsos, quedan %s" % [off.size(), _celdas()])
	await _limpiar()
	GlifoSuelo.PULSO_AL_SALTAR = true
	for par in [[c1, c3], [c3, c1]]:
		var on: Array = await _saltar("water", par[0])
		var p: Dictionary = on[0] if not on.is_empty() else {}
		_ok("P2 agua: salta %s, la onda nace ahí y llega a la otra punta %s" % [par[0], par[1]], on.size() == 1 and p["origenes"] == [par[0]] and (p["alcanzadas"] as Dictionary).has(par[1]) and p["elemento"] == "agua", "%d pulsos %s" % [on.size(), str(p.get("alcanzadas", {}))])
		await _limpiar()
	var f: Array = await _saltar("fire", c1)
	_ok("P3 fuego: la trampa también suelta la suya, con su elemento", f.size() == 1 and f[0]["elemento"] == "fuego" and f[0]["origenes"] == [c1], str(f.size()))
	await _limpiar()
	_ok("P4 sin saltar no hay onda (ni al plantar ni al retirarse)", pulsos.is_empty())
	GlifoSuelo.PULSO_AL_SALTAR = false
	GlifoSuelo.SUELO_AVANZA = avanzaba


# ----------------------------------------------------------------------------------------------- el golpe de la Carga

func _carga_en_zona() -> void:
	Hechizo.TOQUE_CON_APOYO = true
	var h0: Hechizo = _pagina("fire", [])
	var h1: Hechizo = _pagina("fire", ["retardo"])
	var sin: Dictionary = await _medir(h0)
	var con: Dictionary = await _medir(h1)
	var sube: float = float(con["entrada"]) - float(sin["entrada"])
	_ok("C1 toque de fuego + Carga: el golpe antes de la defensa sube ×1,5 en un enemigo", is_equal_approx(h1.potencia, 1.5) and is_equal_approx(h1.dano, h0.dano) and absf(sube - h0.dano * 0.5) < 0.01,
		"golpe %.2f → %.2f; daño del hechizo %.2f × potencia %.2f" % [sin["entrada"], con["entrada"], h1.dano, h1.potencia])
	_ok("C2 …y el daño continuo de la zona es el mismo", absf((float(con["total"]) - float(con["entrada"])) - (float(sin["total"]) - float(sin["entrada"]))) < 0.01,
		"%.2f / %.2f" % [float(sin["total"]) - float(sin["entrada"]), float(con["total"]) - float(con["entrada"])])
	# los volúmenes y muros de fuego no cambian
	for receta in [{"linea_z": 1, "retardo": 1}, {"retardo": 1, "flecha": 1}, {"linea_z": 1}]:
		var fotos: Array = []
		for on in [false, true]:
			Hechizo.TOQUE_CON_APOYO = on
			var m: Dictionary = await _medir(_h("fire", receta))
			fotos.append([m["entrada"], m["total"]])
		if float(fotos[0][1]) <= 0.0:
			_aviso("C3 %s" % [receta], "no alcanza al enemigo de delante: no comprobado")
		else:
			_ok("C3 %s: mismo golpe apagado y encendido" % [receta], absf(float(fotos[0][0]) - float(fotos[1][0])) < 0.01 and absf(float(fotos[0][1]) - float(fotos[1][1])) < 0.5, str(fotos))
	Hechizo.TOQUE_CON_APOYO = false


# ------------------------------------------------------------------------------------------------ el muro que viaja

func _solidas() -> Array:
	return lanzador._solideces_v2.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and s.elemento == "tierra")


## Lanza un muro de tierra que viaja y apunta cuándo mueren la solidez y los bloques de la(s) casilla(s) donde se planta.
func _viaje(glifos: Dictionary, desde: Vector2i, dir: Vector3 = NORTE) -> Dictionary:
	var h: Hechizo = _h("earth", glifos)
	_lanzar(h, desde, dir)
	var t: float = 0.0
	var fin_sol: float = -1.0
	var fin_bloques: float = -1.0
	var ultimas: Array = []
	var niveles_max: int = 0
	var dibujos: int = -1
	while t < 24.0:
		await avanzar_s(0.1)
		t += 0.1
		var s: Array = _solidas()
		if not s.is_empty():
			ultimas = s[0].celdas.keys()
		elif fin_sol < 0.0 and t > 0.3:
			fin_sol = t
		for b in lanzador._bloques:
			niveles_max = maxi(niveles_max, int(b["niveles"]))
		if fin_bloques < 0.0 and t > 0.3 and not ultimas.is_empty() and not _bloques().any(func(c: Vector2i) -> bool: return ultimas.has(c)):
			fin_bloques = t
		if dibujos < 0 and t >= 6.0:
			dibujos = lanzador.mundo.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is TierraToy and (n as TierraToy).is_visible_in_tree() and not n.is_queued_for_deletion()).size()
		if fin_sol >= 0.0 and fin_bloques >= 0.0 and t >= 6.0:
			break
	var r: Dictionary = {"solidez": fin_sol, "bloques": fin_bloques, "celdas": ultimas, "niveles": niveles_max, "dibujos": dibujos, "quedan": _bloques()}
	await _limpiar()
	await avanzar_s(2.0)
	return r


func _muro_que_viaja() -> void:
	# hacia el este por la fila 26, en llano (hacia el norte el recorrido acaba en la cornisa (8,22), donde nunca hay bloque: ver V6)
	const LLANO := Vector2i(3, 26)
	const ESTE := Vector3(1, 0, 0)
	var casos: Array = [["×1", {"linea_z": 1, "flecha": 1}, LLANO, ESTE], ["×1 + Permanencia", {"linea_z": 1, "flecha": 1, "permanencia": 1}, LLANO, ESTE],
		["×2", {"linea_z": 2, "flecha": 1}, LLANO, ESTE], ["×1 con pared a mitad de camino", {"linea_z": 1, "flecha": 1}, Vector2i(3, 25), OESTE]]
	for caso in casos:
		HechizoVivo.MURO_VIAJA_SE_PLANTA = false
		var off: Dictionary = await _viaje(caso[1], caso[2], caso[3])
		HechizoVivo.MURO_VIAJA_SE_PLANTA = true
		var on: Dictionary = await _viaje(caso[1], caso[2], caso[3])
		print("  V %s · apagado: bloques %.1f s, solidez %.1f s · encendido: bloques %.1f s, solidez %.1f s, casillas %s, niveles %d, TierraToy visibles a los 6 s: %d" % [caso[0], off["bloques"], off["solidez"], on["bloques"], on["solidez"], on["celdas"], on["niveles"], on["dibujos"]])
		_ok("V1 %s APAGADO: los bloques mueren mucho antes que la solidez" % caso[0], float(off["bloques"]) > 0.0 and float(off["solidez"]) - float(off["bloques"]) > 3.0, str(off))
		_ok("V2 %s ENCENDIDO: bloques y solidez de la última casilla mueren a la vez (±0,3 s)" % caso[0], float(on["bloques"]) > 0.0 and absf(float(on["solidez"]) - float(on["bloques"])) <= 0.35, str(on))
		_ok("V3 %s: no apila de más y no queda ningún bloque" % caso[0], int(on["niveles"]) == int(off["niveles"]) and (on["quedan"] as Array).is_empty(), str(on))
		if int(on["dibujos"]) == 0:
			_aviso("V4 %s" % caso[0], "a los 6 s hay bloques con colisión y NINGÚN TierraToy visible: el muro plantado no se dibuja")
	# control de V4: el muro que NO viaja sí se ve a los 6 s (si no, el recuento no vale)
	_lanzar(_h("earth", {"linea_z": 1}), LLANO, ESTE)
	await avanzar_s(6.0)
	var vistos: int = lanzador.mundo.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is TierraToy and (n as TierraToy).is_visible_in_tree()).size()
	_ok("V0 control: el muro que no viaja tiene su TierraToy a los 6 s", vistos > 0, "%d" % vistos)
	await _limpiar()
	await avanzar_s(3.0)
	# la solidez se rompe a golpes con el muro ya plantado
	_lanzar(_h("earth", {"linea_z": 1, "flecha": 1}), LLANO, ESTE)
	await avanzar_s(6.0)
	var antes_golpe: Array = _bloques()
	for s in _solidas():
		s.golpe(1.0e6)
	await avanzar_s(1.0)
	print("  V7 solidez rota a golpes: solidez viva %d, bloques antes %s, después %s" % [_solidas().size(), antes_golpe, _bloques()])
	_ok("V7 al romper la solidez a golpes el bloque SIGUE (no tiene aguante propio)", _solidas().is_empty() and not _bloques().is_empty(), str(_bloques()))
	await _limpiar()
	await avanzar_s(2.0)
	var cornisa: Dictionary = await _viaje({"linea_z": 1, "flecha": 1}, YO)
	if (cornisa["quedan"] as Array).is_empty() and float(cornisa["solidez"]) - float(cornisa["bloques"]) > 3.0:
		_aviso("V6 acabando en la cornisa (8,22)", "no hay bloque donde acaba y la solidez dura %.1f s: ahí SIGUE quedando un muro invisible contra proyectiles" % cornisa["solidez"])
	var vuelve: Dictionary = await _viaje({"linea_z": 1, "flecha": 1, "retorno": 1}, LLANO, ESTE)
	_ok("V5 el que vuelve no deja nada", float(vuelve["solidez"]) > 0.0 and float(vuelve["solidez"]) < 6.0 and (vuelve["quedan"] as Array).is_empty(), str(vuelve))


# ----------------------------------------------------------------------------------------------------------- 4 · muro

func _bloques() -> Array:
	return lanzador._bloques.map(func(b: Dictionary) -> Vector2i: return b["celda"])


func _muro_tierra(glifos: Dictionary) -> Array:
	_lanzar(_h("earth", glifos), YO, NORTE, PUNTO)
	await avanzar_s(0.8)
	var r: Array = _bloques()
	await _limpiar()
	return r


func _muro() -> void:
	var antes: Dictionary = {}
	for on in [false, true]:
		Geo.MURO_EN_PUNTO_A_REJILLA = on
		var t: String = "encendido" if on else "apagado"
		for n in [1, 2, 3]:
			var r: Array = await _muro_tierra({"linea_z": n})
			var quiere: int = n if on or n != 2 else 1
			_ok("M1 %s · muro de tierra ×%d: %d casillas, centradas en la apuntada" % [t, n, quiere], r.size() == quiere and r.has(PUNTO) and r.all(func(c: Vector2i) -> bool: return c.y == PUNTO.y), str(r))
			if not on:
				antes[n] = r
			elif n != 2:
				_ok("M1 ×%d no cambia de casillas" % n, _iguales(r, antes[n]), "%s / %s" % [r, antes[n]])
		var p: Array = await _muro_tierra({"linea_z": 2, "posicion": 1})
		_ok("M2 %s · tierra ×2 con Posición: %d" % [t, 2 if on else 1], p.size() == (2 if on else 1), str(p))
		_lanzar(_h("water", {"linea_z": 2, "posicion": 1}), YO, NORTE, PUNTO)
		await avanzar_s(0.6)
		var cs: Array = []
		for s in lanzador._solideces_v2:
			if is_instance_valid(s) and s.elemento == "agua":
				cs.append_array(s.celdas.keys())
		_ok("M3 %s · agua ×2 con Posición: %d casillas, en la fila apuntada" % [t, 2 if on else 1], cs.size() == (2 if on else 1) and cs.all(func(c: Vector2i) -> bool: return c.y == PUNTO.y), str(cs))
		await _limpiar()
	# el dibujo sobre las casillas: el de fuego (MuroFuego) entre las dos, y los dos bloques de tierra iguales
	var cas: float = Terreno3D.casilla
	_lanzar(_h("fire", {"linea_z": 2, "posicion": 1}), YO, NORTE, PUNTO)
	await avanzar_s(0.2)
	var z: Lanzador3D.ZonaV2 = _zona("fuego")
	if z != null and z.muro != null:
		var medio: Vector3 = (Terreno3D.centro_de(PUNTO) + Terreno3D.centro_de(PUNTO + Vector2i(1, 0))) * 0.5
		var c: Vector3 = z.muro.centro
		_ok("M4 fuego ×2 con Posición: la llama centrada entre sus dos casillas, sin adelantarse", z.celdas.size() == 2 and absf(c.x - medio.x) < 0.01 and absf(c.z - medio.z) < 0.01, "centro (%.2f, %.2f), esperado (%.2f, %.2f), %s" % [c.x, c.z, medio.x, medio.z, z.celdas.keys()])
	else:
		_aviso("M4", "no hay MuroFuego: el centrado de la llama no se ha comprobado")
	await _limpiar()
	var ht: Hechizo = _h("earth", {"linea_z": 2})
	var ctx: Dictionary = {"origen": _punto(PUNTO), "dir": NORTE, "g": ht.geo()}
	var a: Dictionary = HechizoVivo.perfil_solido(PUNTO, ctx)
	var b: Dictionary = HechizoVivo.perfil_solido(PUNTO + Vector2i(1, 0), ctx)
	_ok("M5 tierra ×2: los dos bloques con el mismo perfil, recortados hacia el centro", not a.is_empty() and not b.is_empty() and (a["escala"] as Vector3).is_equal_approx(b["escala"]) and is_equal_approx((a["desplaza"] as Vector3).x, -(b["desplaza"] as Vector3).x) and (a["desplaza"] as Vector3).x > 0.0, "%s / %s (casilla %.2f)" % [a, b, cas])
	_aviso("M6", "el aspecto en pantalla (llama, agua y bloques) no se ve sin ventana")
