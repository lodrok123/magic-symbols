extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · FASE 5: lo que no cambia y lo que sí. Un golpe sin efecto hace temblar la roca y la tablazón sin moverlas ni dañarlas; el zoom del lanzamiento no se reinicia en una
## ráfaga; las mezclas de animación cortas son solo de la jugadora.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_fase5.gd

const ESCENA: String = "res://escenas/PruebaPtRevisionPeso.tscn"


func _runa(el: String) -> RuneData:
	return load("res://nucleo/%s_rune.tres" % el) as RuneData


func _tw(n: Node) -> Variant:
	return n.get_meta("feedback_sacudida") if n.has_meta("feedback_sacudida") else null


func _escenario() -> void:
	await cargar(ESCENA)
	if maqueta == null or lanzador == null:
		return
	var roca: BloqueEmpujable3D = null
	for n in root.find_children("*", "Node3D", true, false):
		if n is BloqueEmpujable3D and not n.has_signal("choca") and n.get("_cuerpo") != null:
			roca = n
			break
	_ok("hay una roca que probar", roca != null)
	if roca != null:
		var cuerpo: Node3D = roca.get("_cuerpo")
		var celda: Vector2i = roca.celda
		var pos: Vector3 = roca.global_position
		var giro: Vector3 = cuerpo.rotation
		_ok("el fuego no le hace nada", not lanzador._golpear(roca, _runa("fire"), Vector3.RIGHT, roca.global_position, 1, false, pos))
		_ok("la runa de la prueba existe", _runa("fire") != null)
		var movido: float = 0.0
		var primera: Variant = _tw(cuerpo)
		_ok("la roca acusa el golpe", primera is Tween and (primera as Tween).is_valid())
		lanzador._golpear(roca, _runa("fire"), Vector3.RIGHT, roca.global_position, 1, false, pos)
		_ok("un haz no la sacude en cada golpe", _tw(cuerpo) == primera)
		for i in range(20):
			await avanzar(1)
			movido = maxf(movido, cuerpo.rotation.distance_to(giro))
		_ok("tiembla poco", movido > 0.004 and movido < 0.02, "%.3f rad" % movido)
		_ok("ni se mueve ni se queda torcida", roca.celda == celda and roca.global_position.distance_to(pos) < 0.001 and cuerpo.rotation.distance_to(giro) < 0.001)

	var t: Node3D = (load("res://objetos/tablazon_3d.gd") as GDScript).new()
	maqueta.add_child(t)
	await avanzar(2)
	var antes: float = float(t.get("desgaste"))
	t.call("contacto_sin_efecto")
	await avanzar(15)
	_ok("la tablazón tiembla y no se desgasta", (t.get("_vis") as Node3D).has_meta("feedback_sacudida") and is_equal_approx(float(t.get("desgaste")), antes) and not bool(t.get("rota")))
	t.queue_free()

	var z0: int = int(Sensacion3D.cuenta["zoom"])
	lanzador.remove_meta(&"proximo_zoom_ms")
	for i in range(3):
		Sensacion3D.disparo(lanzador, "fuego", Vector3.RIGHT, jugador.global_position, false, 1)
	_ok("una ráfaga da un solo golpe de zoom", int(Sensacion3D.cuenta["zoom"]) == z0 + 1, str(int(Sensacion3D.cuenta["zoom"]) - z0))

	var pj: Pj3D = null
	for n in root.find_children("*", "Node3D", true, false):
		if n is Pj3D and (n as Pj3D).rol_visual == "jugadora":
			pj = n
			break
	_ok("la jugadora tiene su modelo", pj != null)
	if pj != null:
		pj.animacion_actual = "walk"
		var parar: float = pj._mezcla_entrada("idle")
		_ok("rodar entra antes que pararse", pj._mezcla_entrada("roll") < parar, "%.2f < %.2f" % [pj._mezcla_entrada("roll"), parar])
		pj.rol_visual = "enemigo"
		_ok("un enemigo conserva su mezcla", is_equal_approx(pj._mezcla_entrada("roll"), Pj3D.MEZCLA_CLIPS))
		pj.rol_visual = "jugadora"
