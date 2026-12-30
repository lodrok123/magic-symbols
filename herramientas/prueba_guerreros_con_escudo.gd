extends "res://herramientas/escenario_base.gd"
## 30/12/2026 · LOS GUERREROS LLEVAN ESCUDO SIEMPRE (Pablo; `Escudo3D.GUERREROS_SIEMPRE`). Los que el nivel crea desde su mapa (letra `W`) nacen con escudo de madera, también al volver a
## crearlos; los arqueros no; las piezas `goblin` de puzle (el de «El cebo») no; `escudo=madera|metal` en la pieza sí; apagado, ninguno. Y de paso apunta lo que cuesta en tinta el haz.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_guerreros_con_escudo.gd

const SALA_W: String = "res://escenas/PruebaPtIaGoblins.tscn"       ## ocho goblins de letra (6 `W` y 2 `A`)
const SALA_CEBO: String = "res://escenas/PruebaGondPrision.tscn"    ## «El cebo»: la pieza `cat8_ga`


func _goblins(id: String) -> Array:
	var r: Array = []
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if c != null and not c.is_queued_for_deletion() and not c.muerto and c.pj != null and c.pj.id == id:
			r.append(c)
	return r


func _con_madera(c: Combate3D) -> bool:
	return c.escudo != null and is_instance_valid(c.escudo) and c.escudo.material == Escudo3D.MATERIAL_MADERA


func _descargar() -> void:
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)


## Carga la sala de letras SIN su nodo `IaGoblins` (que equipa escudos por su cuenta cada fotograma y taparía lo que se mide).
func _cargar_letras() -> void:
	await _descargar()
	var quitar := func(n: Node) -> void:
		if n.name == &"IaGoblins":
			n.set_script(null)
	node_added.connect(quitar)
	await cargar(SALA_W, true)
	node_added.disconnect(quitar)
	await avanzar(5)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: bool = Escudo3D.GUERREROS_SIEMPRE
	_ok("0 GUERREROS_SIEMPRE viene encendido de serie", antes)

	await _cargar_letras()
	var w: Array = _goblins("goblin_warrior_chibi")
	var a: Array = _goblins("goblin_archer_chibi")
	_ok("1 los %d guerreros de letra nacen con escudo de madera" % w.size(), w.size() == 6 and w.all(_con_madera))
	_ok("1 los %d arqueros no llevan escudo" % a.size(), a.size() == 2 and a.all(func(c: Combate3D) -> bool: return c.escudo == null))

	# Volver a crearlo (reintento): conserva el escudo y el material.
	if not w.is_empty():
		var g: Combate3D = w[0]
		var receta: Dictionary = g.receta()
		var mundo: Node3D = g.mundo
		g.retirar()
		await avanzar(3)
		var n: Combate3D = Combate3D.recrear(receta, mundo, jugador as Jugador3D, lanzador)
		_ok("2 al volver a crearlo sigue con escudo de madera", n != null and _con_madera(n))
		if n != null:
			Escudo3D.equipar(n)
			n.escudo.queue_free()
			n.escudo = null
			Escudo3D.equipar(n, true, Escudo3D.MATERIAL_METAL)
			var r_metal: Dictionary = n.receta()
			n.retirar()
			await avanzar(3)
			var m: Combate3D = Combate3D.recrear(r_metal, mundo, jugador as Jugador3D, lanzador)
			_ok("2 el de metal vuelve de metal", m != null and m.escudo != null and m.escudo.material == Escudo3D.MATERIAL_METAL)

	# Tinta del haz (se apunta; el número sale del juego, no de la cabeza).
	for runa in ["fire", "water"]:
		var h: Hechizo = Hechizo.construir(load("res://nucleo/%s_rune.tres" % runa) as RuneData, {"linea_x": 1})
		h.haz_de_jugadora = true
		var coste: float = Dano.tinta(1, 0)
		print("TINTA %s + 1 ᛁ: página %.1f · sostener %.1f/s · máximo %.1f s (+%.1f) · barra inicial %.0f" % [runa, coste, coste * Hechizo.HAZ_SOSTENIDO_TINTA_S,
			Hechizo.HAZ_SOSTENIDO_MAX_S, coste * Hechizo.HAZ_SOSTENIDO_TINTA_S * Hechizo.HAZ_SOSTENIDO_MAX_S, Tinta.MAXIMA_INICIAL])

	Escudo3D.GUERREROS_SIEMPRE = false
	Flags.nuevo()
	Estado.nuevo()
	await _cargar_letras()
	var w2: Array = _goblins("goblin_warrior_chibi")
	_ok("3 apagado, los %d guerreros de letra van sin escudo" % w2.size(), w2.size() == 6 and w2.all(func(c: Combate3D) -> bool: return c.escudo == null))
	Escudo3D.GUERREROS_SIEMPRE = true

	await _descargar()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(SALA_CEBO, true)
	await avanzar(20)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D if maqueta != null else null
	var cebo: Combate3D = z.nodo("cat8_ga") as Combate3D if z != null else null
	_ok("4 el goblin de «El cebo» está y va sin escudo", cebo != null and cebo.escudo == null)
	Escudo3D.GUERREROS_SIEMPRE = antes
