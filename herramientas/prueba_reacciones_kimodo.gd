extends SceneTree
## REACCIONES DE KIMODO en goblins de combate reales (16/12/2026, tanda 1: «v2 están bien. Puedes utilizarlos»). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_reacciones_kimodo.gd
## Por cada goblin (guerrero, arquero, asesino): al prenderse se sacude el fuego (rol `quemarse`) y se para mientras dura; aturdido se tambalea (rol `aturdido`);
## un golpe pide `hit` con el clip kim_golpe (guerrero y asesino). Y uno que está atacando NO se sacude al prenderse (el fuego no le corta el ataque).

const S: float = 2.3                      ## lado de casilla (como prueba_escudo_goblin.gd)
const DT: float = 1.0 / 30.0

var _mundo: Mundo3D = null
var _jugador: Jugador3D = null
var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	preload("res://herramientas/modelo_asesino_prueba.gd").poner()
	await process_frame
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
	_jugador.position = Vector3(1.5 * S, Terreno3D.alto_suelo, 10.5 * S)
	_jugador.pj = Pj3D.new()
	_mundo.add_child(_jugador.pj)
	var x: int = 2
	for id in ["goblin_warrior_chibi", "goblin_archer_chibi", "goblin_asesino"]:
		await _probar(id, x)
		x += 3
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _goblin(id: String, cx: int, cz: int) -> Combate3D:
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
	return g


func _pasos(segundos: float) -> void:
	for _i in range(int(ceil(segundos / DT))):
		await process_frame


func _probar(id: String, cx: int) -> void:
	var g := _goblin(id, cx, 3)
	await _pasos(0.3)
	# 1 · prenderse
	g.prender_por_contacto(4.0)
	await _pasos(0.15)
	_ok("%s 1.1 al prenderse se sacude el fuego" % id, g.pj.animacion_actual == Combate3D.ROL_QUEMARSE, "anim=%s clip=%s" % [g.pj.animacion_actual, g.pj.clip_de(Combate3D.ROL_QUEMARSE)])
	_ok("%s 1.2 y se para mientras (interrupción)" % id, g.interrupcion > 0.5, "%.2f" % g.interrupcion)
	var espera: float = g.interrupcion + 0.3
	await _pasos(espera)
	_ok("%s 1.3 acabada la sacudida (%.2f s), sigue ardiendo pero ya no se sacude" % [id, espera], g.esta_ardiendo() and g.pj.animacion_actual != Combate3D.ROL_QUEMARSE, "%s t_anim=%.2f int=%.2f ritmo=%.2f" % [g.pj.animacion_actual, g._t_anim, g.interrupcion, g.ritmo()])
	g.quemando = 0.0
	await _pasos(0.3)
	# 2 · aturdido
	g.aturdir_pulso(1.5)
	await _pasos(0.4)
	_ok("%s 2.1 aturdido se tambalea" % id, g.pj.animacion_actual == Combate3D.ROL_ATURDIDO, g.pj.animacion_actual)
	await _pasos(1.4)
	_ok("%s 2.2 al acabar el aturdimiento deja el tambaleo" % id, g.pj.animacion_actual != Combate3D.ROL_ATURDIDO, g.pj.animacion_actual)
	# 3 · golpe
	if id != "goblin_archer_chibi":
		_ok("%s 3.1 su golpe recibido es kim_golpe" % id, g.pj.clip_de("hit") == "kim_golpe", g.pj.clip_de("hit"))
	# 4 · prenderse atacando: no corta el ataque
	# (quieto cancela el ataque en cada fotograma de física: se mira la decisión de `_animar` en el mismo fotograma en que prende)
	var g2 := _goblin(id, cx, 7)
	await _pasos(0.3)
	g2.prender_por_contacto(4.0)
	g2._ataque = 1.0
	g2._animar()
	_ok("%s 4.1 prendido mientras ataca: no se sacude" % id, g2.pj.animacion_actual != Combate3D.ROL_QUEMARSE and g2.interrupcion < 0.5, "%s int=%.2f" % [g2.pj.animacion_actual, g2.interrupcion])
