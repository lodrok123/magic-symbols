extends "res://herramientas/prueba_cuestas.gd"
## 22/12/2026 (Pablo: «mete el resto de salas»): las salas de cuestas en SU SITIO de la ruta. Son las mismas comprobaciones de `prueba_cuestas.gd` (cada puzle por sus
## soluciones), pero cargando el nivel de la ruta. El calzo y la cornisa van en `prueba_cuestas_bosques.gd`.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas_ruta.gd [-- vallecito caida contrapeso no_sube hondonada persiste]

## sala: [escena, prefijo de sus piezas, esquina en el mapa, de dónde se llega andando, casilla de la sala a la que se llega]
const RUTA: Dictionary = {
	"vallecito": ["res://escenas/Bosque01C.tscn", "cats21_", Vector2i(25, 33), Vector2i(21, 40), Vector2i(2, 6)],
	"caida": ["res://escenas/PruebaBosqueProto02.tscn", "cat20_", Vector2i(78, 60), Vector2i(74, 67), Vector2i(3, 8)],
	"contrapeso": ["res://escenas/PruebaBosqueProto02.tscn", "cat21_", Vector2i(59, 32), Vector2i(65, 41), Vector2i(5, 5)],
	"no_sube": ["res://escenas/PruebaBosqueCabana.tscn", "cat14_", Vector2i(20, 49), Vector2i(37, 56), Vector2i(10, 7)],
	"hondonada": ["res://escenas/PruebaBosqueCabana.tscn", "cat15_", Vector2i(45, 41), Vector2i(59, 48), Vector2i(8, 7)]}
var escena: String = ""
var vistas: Dictionary = {}
var guardar: bool = false          ## true = no se borran las flags al recargar


func _escenario() -> void:
	var cuales: PackedStringArray = OS.get_cmdline_user_args()
	for t in ["vallecito", "caida", "contrapeso", "no_sube", "hondonada", "persiste"]:
		if cuales.is_empty() or cuales.has(t):
			await call("_t_" + t)


func _nivel(_escena: String = "") -> void:
	if not guardar:
		Flags.nuevo()
		Estado.nuevo()
	if maqueta != null and is_instance_valid(maqueta):
		var vieja: Node = maqueta
		while vieja.get_parent() != null and vieja.get_parent() != root:
			vieja = vieja.get_parent()
		vieja.free()
		maqueta = null
		await avanzar(5)
	await cargar(escena, true)
	z = maqueta.get_node("Puzles") as Puzle3D
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()                            # los goblins del nivel no pintan nada en estas comprobaciones
	await avanzar_s(1.0)


func _sala(_n: int, nombre: String) -> void:
	var k: Array = RUTA[nombre]
	escena = k[0]
	id = k[1]
	o = k[2]
	await _nivel()
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains(id))
	_ok("%s · monta sin avisos" % nombre, malos.is_empty(), str(malos))
	if not vistas.has(nombre):
		vistas[nombre] = true
		_ok("%s · se llega andando desde el camino" % nombre, await _llega(k[3], _p(k[4].x, k[4].y)), str(celda_jugador()))


## Bosque 03: lo que se abre se queda abierto.
func _t_persiste() -> void:
	print("--- 7. AL VOLVER AL BOSQUE 03")
	for nombre in ["no_sube", "hondonada"]:
		await _sala(0, nombre)
		z.nodo(id + "rj").call("abrir")
		await avanzar_s(2.0)
		guardar = true
		await _sala(0, nombre)
		guardar = false
		_ok("7 %s · la reja sigue abierta" % nombre, bool(z.nodo(id + "rj").get("abierta")))
