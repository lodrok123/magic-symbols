extends "res://herramientas/escenario_base.gd"
## Verifica el aviso sin daño, un golpe por ciclo, presión, recuperación,
## atasco por peso y rearme de las cuatro familias, sin cargar el nivel.
## 2/12: también la pieza `mecanismo` (orientación, prensa que pesa, golpe que
## rompe lo explosionable, apagar/encender y la señal de atasco).
const TRAMPA = preload("res://objetos/trampa_mecanica_ruinas.gd")
class Actor extends Node3D:
	var vida: float = 100.0
	func recibir_dano(dano: float, _origen: Vector3, _atraviesa_guardia: bool = false) -> void: vida -= dano     # 5/12: la trampa pasa ahora el tercer parámetro
class Rompible extends Node3D:
	var celda: Vector2i
	var golpes: int = 0
	func recibir_explosion(_punto: Vector3) -> void: golpes += 1

func _escenario() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	for tipo in ["pinchos", "pendulo", "prensa", "roca"]:
		var t := TRAMPA.new()
		t.preparar(tipo, Vector2i(3, 3), actor)
		root.add_child(t)
		t.set_process(false)
		actor.position = t.position
		actor.vida = 100
		if tipo == "pinchos":
			t.actualizar(0.01)
		_ok(tipo + " avisa antes de herir", t.fase == "aviso" and actor.vida == 100)
		t.actualizar(0.91)
		t.actualizar(0.01)
		if tipo == "pendulo":
			_ok("pendulo comienza a un lado, aun no alcanza el centro", actor.vida == 100)
			t.actualizar(0.69)
		_ok(tipo + " daña al alcanzar", actor.vida == 100 - t.DANO[tipo] and t.impactos == 1)
		if tipo == "prensa":
			_ok("la prensa abajo pesa (grupo peso, valor 2)", t.is_in_group("peso") and t.peso_valor == 2)
		t.actualizar(0.1)
		_ok(tipo + " no repite golpe en el mismo ciclo", t.impactos == 1)
		t.actualizar(t.duracion_golpe())
		_ok(tipo + " entra en recuperacion", t.fase == "recuperacion")
		if tipo == "prensa":
			_ok("la prensa arriba ya no pesa", not t.is_in_group("peso"))
		t.actualizar(0.7)
		_ok(tipo + " deja una ventana segura", t.fase == "reposo")
		var peso := Node3D.new()
		root.add_child(peso)
		# La roca se atasca con algo en su recorrido; los demás, en su casilla.
		peso.position = Terreno3D.centro_de(t.celdas_golpe()[0], t.position.y) if tipo == "roca" else t.position
		peso.add_to_group("peso")
		var vida_antes: float = actor.vida
		var avisos: Array = []
		t.atasco_cambio.connect(func(a: bool) -> void: avisos.append(a))
		t.actualizar(1.0)
		_ok(tipo + " la tierra solida atasca", t.fase == "atascada" and actor.vida == vida_antes and t.atascada_ya)
		peso.remove_from_group("peso")
		t.actualizar(0.01)
		_ok(tipo + " se rearma al quitar el obstaculo", t.fase != "atascada" and not t.atascada_ya)
		_ok(tipo + " avisa atascada y libre", avisos == [true, false], str(avisos))
		t.apagar(2.0)
		t.actualizar(0.5)
		_ok(tipo + " apagada no golpea", not t.activa and t.fase == "reposo")
		t.actualizar(1.6)
		_ok(tipo + " se enciende sola al acabar apagar(s)", t.activa)
		peso.free()
		t.free()
	# Orientación: un mazo con dir=n barre la columna (x, y-1..y+1).
	var m := TRAMPA.new()
	m.preparar("pendulo", Vector2i(5, 5), actor, {"dir": "n"})
	_ok("mazo dir=n barre su columna", m.celdas_golpe() == [Vector2i(5, 6), Vector2i(5, 5), Vector2i(5, 4)], str(m.celdas_golpe()))
	m.free()
	var r := TRAMPA.new()
	r.preparar("roca", Vector2i(2, 2), actor, {"dir": "s", "largo": 3})
	_ok("roca dir=s largo=3 recorre tres casillas hacia el sur", r.celdas_golpe() == [Vector2i(2, 3), Vector2i(2, 4), Vector2i(2, 5)], str(r.celdas_golpe()))
	r.free()
	# El golpe rompe lo explosionable de las casillas que barre, una vez por golpe.
	var p := TRAMPA.new()
	p.preparar("pendulo", Vector2i(3, 3), actor)
	root.add_child(p)
	p.set_process(false)
	actor.position = Vector3(999, 0, 999)
	var jarron := Rompible.new()
	jarron.celda = Vector2i(4, 3)
	jarron.add_to_group("explosionable")
	root.add_child(jarron)
	var lejos := Rompible.new()
	lejos.celda = Vector2i(6, 3)
	lejos.add_to_group("explosionable")
	root.add_child(lejos)
	var golpeos: Array = [0]
	p.golpea.connect(func() -> void: golpeos[0] += 1)
	p.actualizar(0.91)
	p.actualizar(0.1)
	p.actualizar(0.1)
	_ok("el golpe del mazo rompe lo explosionable que barre, una vez", jarron.golpes == 1 and lejos.golpes == 0, "%d %d" % [jarron.golpes, lejos.golpes])
	_ok("señal golpea", golpeos[0] == 1)
	jarron.free()
	lejos.free()
	p.free()
	actor.free()
