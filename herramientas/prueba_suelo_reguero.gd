extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · EL SUELO POR PROPIEDADES Y EL REGUERO (magia/glifo_suelo.gd), en el nivel PtPosicion; la fila del agua se mira además en el Bosque (PtPosicion no tiene).
## La tabla de Suelo sale de `Materia` y da lo mismo que daba por nombre; fuego o agua + suelo + flecha deja una fila de trampas hacia delante.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_suelo_reguero.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
const OESTE := Vector3(-1, 0, 0)
const YO := Vector2i(8, 26)          ## en medio del claro de abajo

## La tabla ESPERADA, escrita a mano: elemento → [en suelo firme, sobre el vacío, sobre el agua]
const ESPERADA: Dictionary = {
	"fire": ["fuego", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA],
	"water": ["agua", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA],
	"earth": ["tierra", GlifoSuelo.Caso.CAPA_TIERRA, GlifoSuelo.Caso.PLATAFORMA_TIERRA, GlifoSuelo.Caso.NADA],
	"ice": ["hielo", GlifoSuelo.Caso.CAPA_HIELO, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.PLATAFORMA_HIELO],
	"wind": ["viento", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA],
	"lightning": ["rayo", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA],
	"magma": ["magma", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA],
	"naturaleza": ["naturaleza", GlifoSuelo.Caso.TRAMPA, GlifoSuelo.Caso.NADA, GlifoSuelo.Caso.NADA]}


func _runa(archivo: String) -> RuneData:
	return load("res://nucleo/%s_rune.tres" % archivo) as RuneData


func _h(archivo: String, glifos: Dictionary = {"suelo": 1, "flecha": 1}) -> Hechizo:
	return Hechizo.construir(_runa(archivo), glifos)


func _lanzar(h: Hechizo, desde: Vector2i, dir: Vector3) -> int:
	colocar_jugador(desde)
	return lanzador.lanzar_hechizo(h, jugador.position, dir)


func _trampas() -> Array:
	return lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == GlifoSuelo.Caso.TRAMPA)


func _celdas() -> Array:
	return _trampas().map(func(s: Variant) -> Vector2i: return (s as GlifoSuelo).celda)


func _en(c: Vector2i) -> GlifoSuelo:
	for s in _trampas():
		if (s as GlifoSuelo).celda == c:
			return s as GlifoSuelo
	return null


func _limpiar() -> void:
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	await avanzar_s(1.5)


## Las tres clases de casilla del nivel cargado: [firme, vacío, agua] (null la que no haya).
func _clases() -> Array:
	var r: Array = [null, null, null]
	for y in range(0, 80):
		for x in range(0, 80):
			var c := Vector2i(x, y)
			if not Terreno3D.en_mapa(c):
				continue
			if r[2] == null and Terreno3D.es_agua(c):
				r[2] = c
			elif r[1] == null and Terreno3D.es_vacio(c):
				r[1] = c
			elif r[0] == null and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_hueco_cauce(c) and not Terreno3D.bloqueada(c):
				r[0] = c
	return r


func _tabla(nivel: String) -> void:
	var clases: Array = _clases()
	var nombres: Array = ["firme", "vacío", "agua"]
	for i in 3:
		if clases[i] == null:
			_aviso("R1 %s no tiene casilla de %s: esa columna no se mira aquí" % [nivel, nombres[i]])
			continue
		var c: Vector2i = clases[i]
		var mal: Array = []
		for archivo in ESPERADA:
			var e: Array = ESPERADA[archivo]
			var quiere: int = e[i + 1]
			var por_materia: int = GlifoSuelo.decidir_materia(Materia.de(_runa(archivo)), c)
			var por_nombre: int = GlifoSuelo.decidir(String(e[0]), c)
			var por_hechizo: int = GlifoSuelo.decidir_materia(Materia.de(_h(archivo, {"suelo": 1})), c)
			var con_flecha: int = GlifoSuelo.decidir_materia(Materia.de(_h(archivo)), c)
			if por_materia != quiere or por_nombre != quiere or por_hechizo != quiere or con_flecha != quiere:
				mal.append([archivo, quiere, por_materia, por_nombre, por_hechizo, con_flecha])
		_ok("R1 %s · %s %s: las 8 runas dan la tabla esperada (runa, nombre y hechizo)" % [nivel, nombres[i], c], mal.is_empty(), str(mal) if not mal.is_empty() else "")
	if clases[0] != null:
		_ok("R1 %s · un nombre desconocido cae en «lo demás»" % nivel, GlifoSuelo.decidir("nada_de_esto", clases[0]) == GlifoSuelo.Caso.TRAMPA)


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (el reguero quieto): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(20)
	colocar_jugador(YO)
	await avanzar(5)
	_tabla("PtPosicion")
	_largos()
	await _crece_y_cuenta()
	await _enemigo()
	await _se_corta()
	await _apagado()
	await _con_posicion()
	_lo_demas()
	await _tope()
	await _sobre_escalon()
	await _panel()
	await _bosque()
	GlifoSuelo.REGUERO = true
	GlifoSuelo.SUELO_AVANZA = avanza_antes


func _largos() -> void:
	_ok("R2 fuego + suelo + flecha = 2", GlifoSuelo.largo_reguero(_h("fire")) == 2)
	_ok("R2 con 1 raya = 3", GlifoSuelo.largo_reguero(_h("fire", {"suelo": 1, "flecha": 1, "linea_x": 1})) == 3)
	_ok("R2 con 9 rayas = %d (tope)" % GlifoSuelo.REGUERO_MAX_CAS, GlifoSuelo.largo_reguero(_h("fire", {"suelo": 1, "flecha": 1, "linea_x": 9})) == GlifoSuelo.REGUERO_MAX_CAS)


func _crece_y_cuenta() -> void:
	for par in [["fire", "R3/R4 fuego"], ["water", "R5 agua"]]:
		var n: String = par[1]
		var c1: Vector2i = YO + Vector2i(0, -1)
		var c2: Vector2i = YO + Vector2i(0, -2)
		var puestas: int = _lanzar(_h(par[0]), YO, NORTE)
		_ok("%s: al lanzar (2 casillas) solo existe la primera" % n, puestas == 2 and _celdas() == [c1], "%d %s" % [puestas, _celdas()])
		await avanzar_s(0.6)
		var a: GlifoSuelo = _en(c1)
		var b: GlifoSuelo = _en(c2)
		_ok("%s: pasado el tiempo, 2 trampas en las dos de delante y ninguna en la suya" % n, _trampas().size() == 2 and a != null and b != null and _en(YO) == null, str(_celdas()))
		_ok("%s: mismo grupo ≠ 0 y cuentan como UN suelo" % n, a != null and b != null and a.grupo != 0 and a.grupo == b.grupo and lanzador._suelos_contados() == 1,
			"grupos %s %s, contados %d" % [a.grupo if a != null else -1, b.grupo if b != null else -1, lanzador._suelos_contados()])
		await _limpiar()


func _enemigo() -> void:
	var c1: Vector2i = YO + Vector2i(0, -1)
	var c2: Vector2i = YO + Vector2i(0, -2)
	_lanzar(_h("fire"), YO, NORTE)
	await avanzar_s(0.6)
	var a: GlifoSuelo = _en(c1)
	var b: GlifoSuelo = _en(c2)
	var p: Vector3 = Terreno3D.centro_de(Vector2i(4, 25), Terreno3D.y_pies(Vector2i(4, 25)))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar(3)
	g.position = Terreno3D.centro_de(c2, Terreno3D.y_pies(c2))
	await avanzar(2)
	_ok("R6 un enemigo en la SEGUNDA casilla hace saltar solo esa; la primera sigue activa", a != null and b != null and b.disparada and a.activo and not a.disparada)
	g.queue_free()
	modelo.queue_free()
	await _limpiar()


func _se_corta() -> void:
	# pared al oeste: (1,25) es pared
	var h: Hechizo = _h("fire", {"suelo": 1, "flecha": 1, "linea_x": 2})
	_lanzar(h, Vector2i(3, 25), OESTE)
	await avanzar_s(0.8)
	_ok("R7 pared: de 4 casillas solo sale la que hay antes de la pared", _celdas() == [Vector2i(2, 25)], str(_celdas()))
	await _limpiar()
	colocar_jugador(Vector2i(2, 25))
	var motivo: String = GlifoSuelo.rechazo(lanzador, h, jugador.position, OESTE)
	_ok("R7 pegada a la pared: se rechaza antes de cobrar", motivo != "", "«%s»" % motivo)
	_ok("R7 …y no planta nada", lanzador.lanzar_hechizo(h, jugador.position, OESTE) == 0 and _trampas().is_empty())
	# hueco: desde (5,9) hacia el norte, (5,8) es suelo y (5,7) es sima
	_lanzar(h, Vector2i(5, 9), NORTE)
	await avanzar_s(0.8)
	_ok("R7 hueco: el reguero no pasa de la orilla", Terreno3D.es_vacio(Vector2i(5, 7)) and _celdas() == [Vector2i(5, 8)], str(_celdas()))
	await _limpiar()


func _apagado() -> void:
	GlifoSuelo.REGUERO = false
	var h: Hechizo = _h("fire")
	var n: int = _lanzar(h, YO, NORTE)
	await avanzar_s(0.6)
	_ok("R8 con REGUERO apagado: una sola trampa, a los pies y sin grupo", n == 1 and _celdas() == [YO] and _en(YO).grupo == 0 and not GlifoSuelo.es_fila(h), str(_celdas()))
	GlifoSuelo.REGUERO = true
	await _limpiar()


## Con Posición la casilla apuntada es la PRIMERA del reguero (sin ella, la de la jugadora no se planta).
func _con_posicion() -> void:
	colocar_jugador(YO)
	var c0: Vector2i = YO + Vector2i(2, -1)
	var h: Hechizo = _h("fire", {"suelo": 1, "flecha": 1, "posicion": 1})
	var n: int = lanzador.lanzar_hechizo(h, Terreno3D.centro_de(c0, Terreno3D.y_pies(c0)), NORTE)
	await avanzar_s(0.6)
	_ok("R12 con Posición: 2 casillas y la apuntada es la primera", n == 2 and _celdas() == [c0, c0 + Vector2i(0, -1)], "%d %s" % [n, _celdas()])
	_ok("R12 …y la nota lo dice", Lanzador3D.notas_de(h).has("Empieza en la casilla apuntada"), str(Lanzador3D.notas_de(h)))
	await _limpiar()


## Un escalón de tierra en la segunda casilla: el reguero se queda en la primera (no planta encima de lo construido).
## Va la ÚLTIMA de PtPosicion: el escalón tarda en bajar y estorbaría a las que miran esas mismas casillas.
func _sobre_escalon() -> void:
	colocar_jugador(YO)
	var c2: Vector2i = YO + Vector2i(0, -2)
	var puesto: int = lanzador.lanzar_hechizo(_h("earth", {"suelo": 1, "posicion": 1}), Terreno3D.centro_de(c2, Terreno3D.y_pies(c2)), NORTE)
	await avanzar_s(1.5)
	var plan: Dictionary = GlifoSuelo.plan_reguero(lanzador, _h("fire"), jugador.position, NORTE)
	var pasos: Array = (plan["pasos"] as Array).map(func(p: Dictionary) -> Vector2i: return p["c"])
	_ok("R13 con un escalón de tierra en la segunda casilla, el reguero se queda en la primera", puesto == 1 and pasos == [YO + Vector2i(0, -1)], "puesto %d, %s" % [puesto, pasos])
	await _limpiar()


func _lo_demas() -> void:
	colocar_jugador(YO)
	var t: Hechizo = _h("earth")
	var plan: Array = (GlifoSuelo.plan_tramo(lanzador, t, jugador.position, NORTE)["pasos"] as Array).map(func(p: Dictionary) -> Vector2i: return p["c"])
	_ok("R9 tierra + suelo + flecha sigue siendo tramo, con sus casillas", GlifoSuelo.es_tramo(t) and not GlifoSuelo.es_reguero(t) and plan == [YO + Vector2i(0, -1), YO + Vector2i(0, -2)], str(plan))
	_ok("R9 hielo + suelo + flecha no es reguero ni fila", not GlifoSuelo.es_reguero(_h("ice")) and not GlifoSuelo.es_fila(_h("ice")))
	_ok("R9 sin flecha, o sin suelo, no hay reguero", not GlifoSuelo.es_reguero(_h("fire", {"suelo": 1})) and not GlifoSuelo.es_reguero(_h("fire", {"flecha": 1})))
	var f: Hechizo = _h("fire", {"suelo": 1, "flecha": 1, "linea_x": 1})
	_ok("R9 la rejilla del libro pinta 3 casillas hacia delante", (Casillas.calcular(f)["golpe"] as Dictionary).size() == 3)
	var notas: Array[String] = Lanzador3D.notas_de(f)
	_ok("R9 las notas dicen el reguero y ya no «a tus pies»", notas.has("Reguero: 3 casillas hacia donde apuntas") and not notas.has("Se planta a tus pies"), str(notas))


func _tope() -> void:
	var primero: int = 0
	var lanzados: int = 0
	for i in 7:
		if _lanzar(_h("fire"), Vector2i(2 + 2 * i, 26), NORTE) == 2:
			lanzados += 1
		await avanzar_s(0.5)
		if i == 0:
			primero = (_trampas()[0] as GlifoSuelo).grupo
	var grupos: Dictionary = {}
	for s in _trampas():
		grupos[(s as GlifoSuelo).grupo] = int(grupos.get((s as GlifoSuelo).grupo, 0)) + 1
	_ok("R10 siete regueros: quedan %d grupos y el más viejo se ha ido entero" % GlifoSuelo.MAX_VIVOS,
		lanzados == 7 and grupos.size() == GlifoSuelo.MAX_VIVOS and not grupos.has(primero) and grupos.values().all(func(v: int) -> bool: return v == 2), "%d lanzados, %s" % [lanzados, grupos])
	await _limpiar()


## La X pasa las seis tandas y la L apaga y enciende el reguero (el panel del nivel).
func _panel() -> void:
	var vistas: Array = []
	for i in 6:
		_tecla(KEY_X, true)
		_tecla(KEY_X, false)
		await avanzar(3)
		vistas.append(lanzador.fichas_combate.map(func(f: Dictionary) -> Array: return f["components"][0]["sigils"]))
	_ok("R11 X: trampas → regueros → suelo real → escalera → cornisa → Posición", vistas[0] == [["suelo"], ["suelo"], ["suelo"]] and vistas[1] == [["suelo", "flecha"], ["suelo", "flecha"], ["suelo", "flecha"]]
		and vistas[2] == [["suelo", "flecha"], ["raido"], ["suelo", "flecha"]] and vistas[3] == [["suelo", "flecha", "altura"], ["suelo", "flecha", "altura", "altura"], ["suelo", "flecha", "altura", "altura", "linea_x"]] and vistas[4] == [["posicion"], ["linea_z", "posicion"], ["linea_z", "posicion"]] and vistas[5] == [["suelo"], ["suelo", "posicion"], ["posicion"]], str(vistas))
	_tecla(KEY_L, true)
	_tecla(KEY_L, false)
	await avanzar(3)
	var apagado: bool = not GlifoSuelo.REGUERO
	_tecla(KEY_L, true)
	_tecla(KEY_L, false)
	await avanzar(3)
	_ok("R11 L apaga y enciende el reguero", apagado and GlifoSuelo.REGUERO)


## El agua: PtPosicion no la tiene, así que la columna del agua y el corte del reguero en la orilla se miran en el Bosque.
func _bosque() -> void:
	maqueta.queue_free()
	await avanzar(10)
	Terreno3D.agua_sim = null
	await cargar(RUTA_BOSQUE)
	if lanzador == null:
		return
	_tabla("Bosque")
	var h: Hechizo = _h("fire", {"suelo": 1, "flecha": 1, "linea_x": 3})
	for y in range(1, 79):
		for x in range(1, 79):
			var agua := Vector2i(x, y)
			var orilla: Vector2i = agua + Vector2i(0, 1)
			var yo: Vector2i = agua + Vector2i(0, 2)
			if not Terreno3D.en_mapa(yo) or not Terreno3D.es_agua(agua):
				continue
			var firme: bool = true
			for c in [orilla, yo]:
				firme = firme and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_hueco_cauce(c) and not Terreno3D.bloqueada(c)
			if not firme or not is_equal_approx(Terreno3D.y_pies(orilla), Terreno3D.y_pies(yo)):
				continue
			colocar_jugador(yo)
			var plan: Array = (GlifoSuelo.plan_reguero(lanzador, h, jugador.position, NORTE)["pasos"] as Array).map(func(p: Dictionary) -> Vector2i: return p["c"])
			_ok("R7 agua: el reguero no pasa de la orilla", plan == [orilla], "%s desde %s" % [plan, yo])
			return
	_aviso("R7 el Bosque no tiene una orilla recta donde medir el corte con agua")
