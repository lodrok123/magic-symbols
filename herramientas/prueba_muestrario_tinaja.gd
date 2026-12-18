extends "res://herramientas/escenario_base.gd"
## 15/12/2026: el sello «tinaja_vuelca» del muestrario EN EL MAPA DE VERDAD: girada al sur con un golpe de tierra, el agua va a la pila del sur y no a la del este.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_muestrario_tinaja.gd

const ESCENA: String = "res://escenas/PruebaMuestrarioReactivos.tscn"
const AGUA := preload("res://nucleo/water_rune.tres")
const TIERRA := preload("res://nucleo/earth_rune.tres")


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while z != null and not z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("el muestrario está montado", z != null and z.listo)
	if z == null:
		return
	var pz: Puzle3D.Pieza = z._piezas.get("tinaja_vuelca", null)
	var t: Reactivo3D = pz.nodo as Reactivo3D if pz != null else null
	_ok("la tinaja del sello está enlazada", t != null and t._es_tinaja and t.vuelca)
	if t == null:
		return
	var o: Vector2i = pz.celda
	var sim: AguaSim3D = Terreno3D.agua_sim
	print("  lado inicial ", t.lado, " · lados con cauce ", t.lados_vertido)
	_ok("los lados con cauce son el este y el sur", t.lados_vertido.size() == 2 and t.lados_vertido.has(Vector2i(1, 0)) and t.lados_vertido.has(Vector2i(0, 1)))
	if t.lado != "s":
		_ok("un golpe de tierra hacia el sur la gira", t.spell_reacts(TIERRA, Vector3(0, 0, 1)))
		t.on_spell_hit(TIERRA, Vector3(0, 0, 1))
	else:
		t.on_spell_hit(TIERRA, Vector3(1, 0, 0))
		await avanzar_s(0.5)
		t.on_spell_hit(TIERRA, Vector3(0, 0, 1))
	await avanzar_s(0.6)
	_ok("mira al sur", t.lado == "s" and t.lado_de_vertido() == Vector2i(0, 1), "%s %s" % [t.lado, t.lado_de_vertido()])
	_ok("hacia el norte (sin cauce) dice que no reacciona", not t.spell_reacts(TIERRA, Vector3(0, 0, -1)))
	var sur0: float = sim.profundidad_casilla(o + Vector2i(0, 1))
	var este0: float = sim.profundidad_casilla(o + Vector2i(1, 0))
	t.on_spell_hit(AGUA)
	await avanzar_s(9.0)
	var sur1: float = sim.profundidad_casilla(o + Vector2i(0, 1)) + sim.profundidad_casilla(o + Vector2i(0, 2))
	var este1: float = sim.profundidad_casilla(o + Vector2i(1, 0)) + sim.profundidad_casilla(o + Vector2i(2, 0))
	_ok("regada: vierte (usado) y el agua llega a la pila del SUR", t.usado and sur1 > sur0 + 0.02, "sur %.3f → %.3f" % [sur0, sur1])
	_ok("la pila del ESTE sigue como estaba", este1 <= este0 + 0.005, "este %.3f → %.3f" % [este0, este1])
