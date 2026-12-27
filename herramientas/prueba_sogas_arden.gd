extends "res://herramientas/escenario_base.gd"
## 26/12/2026 (Pablo: arden todas las cuerdas; «si posicionalmente no llegas, no pasa nada»): LAS SOGAS QUE CUELGAN (objetos/soga_arde_3d.gd), con hechizos de verdad.
##   pesos     cesta, cubo y balanza (PtRevisionPeso): el tiro desde el suelo da en la carga y no la quema; a la altura de la soga sí; vuelve a los 6 s y todo funciona.
##   placa     la de la placa a la reja (BosqueProto02, cat13): un tiro la quema; la placa no abre hasta que vuelve.
##   casas     el cubo de GondCasas (cat8_cb)     ·   ladera     el cubo de GondLadera (cats4_cu)
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sogas_arden.gd -- <parte>        Acaba con «FALLOS: n».

const SOGA: GDScript = preload("res://objetos/soga_arde_3d.gd")
const FUEGO: RuneData = preload("res://nucleo/fire_rune.tres")
const AGUA: RuneData = preload("res://nucleo/water_rune.tres")
const LADOS: Array = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]


## Algo que pesa, para la placa.
class Pesa extends Node3D:
	var peso_valor: int = 5


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var parte: String = args[0] if args.size() > 0 else "pesos"
	kit_de_pruebas = true
	await cargar("res://escenas/%s.tscn" % {"pesos": "PruebaPtRevisionPeso", "placa": "PruebaBosqueProto02", "casas": "PruebaGondCasas", "ladera": "PruebaGondLadera"}[parte], true)
	if maqueta == null:
		return
	Repertoire.max_glifos = 0
	Repertoire.unlock_sigil("flecha")
	await avanzar_s(0.5)
	match parte:
		"pesos":
			await _pesos()
		"placa":
			await _placa()
		"casas":
			await _solo_tiros("cat8_cb")
		"ladera":
			await _solo_tiros("cats4_cu")


func _colgante(id: String) -> PesoColgante3D:
	for n in maqueta.find_children("*", "Area3D", true, false):
		if n is PesoColgante3D and String(n.name) == id:
			return n
	return null


func _soga(c: Node) -> Area3D:
	return c.get("_soga")


## Tiros de fuego rectos hacia `c` desde el suelo, por los cuatro lados y a todas las distancias en línea. Devuelve cuántos han salido.
func _tiros(c: Vector2i, antes: Callable) -> int:
	var salidos: int = 0
	for d in LADOS:
		for k in [1, 3]:
			var desde: Vector2i = c + d * k
			var libre: bool = true
			for j in range(1, k + 1):
				libre = libre and not Terreno3D.bloqueada(c + d * j)
			if not libre:
				continue
			lanzador.tinta.actual = lanzador.tinta.maxima
			if lanzar_a_celda("fuego", ["flecha"], c, desde):
				salidos += 1
			await avanzar_s(0.9)
			antes.call()
	return salidos


## Lo que alcanza un trazo de fuego (o agua) recto a la altura `y` (global) que pasa por la vertical de `en`.
func _trazo(en: Vector3, y: float, rune: RuneData) -> void:
	var tr: Dictionary = lanzador.trazar(Vector3(en.x - 1.0, y, en.z), Vector3.RIGHT, 2.0, 0, rune, false, 0, false)
	for t in tr["tramos"]:
		for g in t["golpes"]:
			lanzador._golpear(g["obj"], rune, Vector3.RIGHT, g["punto"], 0, false, en)


func _solo_tiros(id: String) -> void:
	var c: PesoColgante3D = _colgante(id)
	_ok("está %s" % id, c != null)
	if c == null:
		return
	var s: Area3D = _soga(c)
	var tocada: Array = [0]
	s.connect("prendida", func() -> void: tocada[0] += 1)
	var n: int = await _tiros(c.celda, func() -> void: pass)
	_ok("%s en reposo: ningún tiro desde el suelo alcanza la soga" % id, n > 0 and tocada[0] == 0 and not c.rota_ya, "%d tiros" % n)
	c.lastre = c.pide + 1.0
	await avanzar_s(1.5)
	var rj: Node3D = c.get("_objetivos")[0]
	_ok("%s lleno: abre" % id, c.tirando and bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
	s.call("ignite")
	await avanzar_s(1.5)
	_ok("%s con la soga quemada: la reja ya abierta sigue abierta" % id, c.rota_ya and bool(rj.get("abierta")))


func _pesos() -> void:
	for suf in ["cs", "cb", "bz"]:
		var c: PesoColgante3D = null
		for n in maqueta.find_children("*_%s" % suf, "Area3D", true, false):
			if n is PesoColgante3D:
				c = n
		_ok("%s: está" % suf, c != null)
		if c == null:
			continue
		var s: Area3D = _soga(c)
		_ok("%s: lleva soga que arde y su cuerpo no" % suf, s != null and bool(s.call("can_burn")) and not c.can_burn())
		var tocada: Array = [0]
		s.connect("prendida", func() -> void: tocada[0] += 1)
		var n: int = await _tiros(c.celda, func() -> void: pass)
		_ok("%s: los tiros desde el suelo dan en la carga, no en la soga" % suf, n > 0 and tocada[0] == 0 and not c.rota_ya, "%d tiros" % n)
		var arriba: float = c.global_position.y + 2.0
		_trazo(c.global_position, arriba, AGUA)
		_ok("%s: el agua no le hace nada" % suf, not bool(s.get("ardiendo")))
		_trazo(c.global_position, arriba, FUEGO)
		_ok("%s: a su altura, el fuego la prende" % suf, bool(s.get("ardiendo")))
		await avanzar_s(0.4)
		_trazo(c.global_position, arriba, AGUA)
		await avanzar_s(1.2)
		_ok("%s: el agua la salva a tiempo" % suf, not bool(s.get("ardiendo")) and not c.rota_ya)
		# con carga de sobra: abierta, se quema, se cierra y vuelve
		var rj: Node3D = c.get("_objetivos")[0]
		c.lastre = 9.0
		if suf == "bz":
			c.lastre = 0.0
			for r in maqueta.find_children("*", "", true, false):
				if r.is_in_group("peso") and r is Node3D and Terreno3D.celda_de((r as Node3D).global_position) == c.otra:
					(r as Node3D).global_position = Terreno3D.centro_de(c.celda, Terreno3D.y_pies(c.celda))
		await avanzar_s(2.0)
		_ok("%s: con peso baja y abre" % suf, c.tirando and bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
		var veces: Array = [0]
		c.rota.connect(func() -> void: veces[0] += 1)
		_trazo(c.global_position, arriba, FUEGO)
		await avanzar_s(1.8)
		_ok("%s: quemada, la carga está en el suelo y la reja cae" % suf, c.rota_ya and veces[0] == 1 and not c.tirando and not bool(rj.get("abierta")) and c.reja_sube < 0.05)
		_ok("%s: rota ya no recibe fuego" % suf, not bool(s.call("can_burn")) and s.collision_layer == 0)
		await avanzar_s(8.5)
		_ok("%s: la soga vuelve y, con el mismo peso, abre otra vez" % suf, not c.rota_ya and c.tirando and bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
	(SOGA as Object).set("ARDE", false)
	var p := PesoColgante3D.new()
	p.preparar(Vector2i(8, 40), {"tipo": "cesta", "lado": "n"})
	maqueta.add_child(p)
	await avanzar(2)
	_ok("interruptor apagado: no arde", not bool(_soga(p).call("can_burn")) and _soga(p).collision_layer == 0)
	(SOGA as Object).set("ARDE", true)
	var q := PesoColgante3D.new()
	q.preparar(Vector2i(8, 40), {"tipo": "cesta", "lado": "n", "arde": false})
	maqueta.add_child(q)
	await avanzar(2)
	_ok("arde=no: sin soga que arda", _soga(q) == null and not q.can_burn())


func _placa() -> void:
	var pz: Node = null
	for x in maqueta.find_children("*", "Puzle3D", true, false):
		if x.call("nodo", "cat13_placa") != null:
			pz = x
	_ok("está la placa", pz != null)
	if pz == null:
		return
	var pl: Pulsador3D = pz.call("nodo", "cat13_placa")
	var rj: Node3D = pz.call("nodo", "cat13_verja")
	var est: Node3D = null
	for n in maqueta.find_children("EstructuraCuerda", "", true, false):
		if String(n.get_parent().name) == "C_cat13_placa_cat13_verja":
			est = n
	_ok("tiene su cuerda por el aire", est != null and est.get("soga") != null)
	if est == null:
		return
	var s: Area3D = est.get("soga")
	var pesa := Pesa.new()
	pesa.add_to_group("peso")
	maqueta.add_child(pesa)
	var encima: Vector3 = Terreno3D.centro_de(pl.celda, Terreno3D.y_pies(pl.celda))
	pesa.global_position = encima
	await avanzar_s(1.0)
	_ok("pisada, abre", pl.activo and bool(rj.get("abierta")))
	s.call("ignite")
	await avanzar_s(0.5)
	_ok("mientras arde, aún tira", bool(rj.get("abierta")))
	await avanzar_s(1.0)
	_ok("quemada, la reja cae aunque siga pisada", bool(s.get("rota")) and not pl.activo and not bool(rj.get("abierta")) and not (est.get("_malla") as Node3D).visible)
	await avanzar_s(6.0)
	_ok("vuelve y la abre sin salir de la placa", not bool(s.get("rota")) and pl.activo and bool(rj.get("abierta")) and (est.get("_malla") as Node3D).visible)
	pesa.global_position = encima + Vector3(0.0, 0.0, 40.0)
	await avanzar_s(0.5)
	_ok("sin peso, cierra", not pl.activo and not bool(rj.get("abierta")))
	var prendida: Array = [0]
	s.connect("prendida", func() -> void: prendida[0] += 1)
	var n: int = 0
	for d in [Vector2i(0, 3), Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 0)]:
		if prendida[0] > 0 or Terreno3D.bloqueada(pl.celda + d):
			continue
		lanzador.tinta.actual = lanzador.tinta.maxima
		n += 1 if lanzar_a_celda("fuego", ["flecha"], pl.celda, pl.celda + d) else 0
		await avanzar_s(1.0)
	_ok("una flecha de fuego desde el suelo prende el cabo que baja a la placa", prendida[0] == 1, "%d tiros" % n)
	await avanzar_s(0.6)
	pesa.global_position = encima
	await avanzar_s(0.6)
	_ok("con la cuerda rota, pisarla no abre", bool(s.get("rota")) and not bool(rj.get("abierta")))
	await avanzar_s(6.0)
	_ok("y cuando vuelve, abre", bool(rj.get("abierta")))
