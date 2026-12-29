extends SceneTree
## 22/12/2026 · Para jugar Gondemunde y sus subniveles sueltos, con lo que se lleva en la ruta: los glifos de cofre de los bosques (rebote, buscar, suelo y la Carga, `retardo`). El fuego y el agua
## los pone la ruta (Niveles.HECHIZOS_RUTA). Las partidas van a una carpeta aparte: no toca las de verdad. Lo abre tools\probar_gondemunde.cmd.
##   godot --path . --script res://herramientas/jugar_gondemunde.gd -- [casas | bodega | lavadoiro | lagar | barca | forja | carbonera | aljibero | prision | pilas | cebo | torre | tomas | ladera | portillo]
const DESTINO: Dictionary = {"casas": ["GondCasas", "en_horno"], "horno": ["GondCasas", "en_horno"], "bodega": ["GondCasas", "en_bodega"], "lavadoiro": ["GondCasas", "en_lavadoiro"],
	"lagar": ["GondCasas", "en_lagar"], "barca": ["GondCasas", "en_barca"], "forja": ["GondCasas", "en_forja"], "carbonera": ["GondCasas", "en_carbonera"],
	"aljibero": ["GondCasas", "en_aljibero"], "prision": ["GondPrision", "desde_celda"], "cebo": ["GondPrision", "en_cebo"], "torre": ["GondTorre", "inicio"],
	"pilas": ["GondPrision", Vector2i(6, 18)], "tomas": ["GondTorre", Vector2i(40, 27)],      # 29/12/2026: salas sin entrada propia, se nombra la casilla
	"ladera": ["GondLadera", "desde_gondemunde"], "terrazas": ["GondTerrazas", "desde_gondemunde"], "cerrojos": ["GondCerrojos", "en_lenguas"], "lenguas": ["GondCerrojos", "en_lenguas"], "pozo": ["GondCerrojos", "en_pozo"],
	"tablas": ["GondCerrojos", "en_tablas"], "maestro": ["GondCerrojos", "en_maestro"], "portillo": ["Ruinas_01", "casa_ladera"]}


## Un sitio sin pieza `entrada`: lo que `Niveles.colocar` le pide a una.
class Sitio extends Node:
	var celda: Vector2i = Vector2i.ZERO
	func direccion_mirada() -> Vector3:
		return Vector3(0.0, 0.0, -1.0)


func _initialize() -> void:
	_abrir.call_deferred()


func _abrir() -> void:
	Partida.carpeta = "user://partidas_probar_gondemunde/"
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Flags.nuevo()
	Estado.nuevo()
	for g in ["rebote", "buscar", "suelo", "retardo"]:
		Flags.i().poner("global.glifo." + g)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var d: Array = DESTINO.get(args[0].to_lower() if args.size() > 0 else "", [])
	var nivel: String = "Ruinas_01"
	if not d.is_empty():
		nivel = d[0]
		if d[1] is String:
			Niveles.entrada_pendiente = d[1]
		Flags.i().poner("ruinas01.celda5.abierta")
		if nivel == "GondTorre":
			for o in ["pozo", "antorchas", "molino"]:
				Flags.i().poner("ruinas01.obras." + o)
	Niveles.registrar("GondCerrojos", "res://escenas/PruebaGondCerrojos.tscn")      # 25/12/2026: salas de prueba, fuera de la ruta
	change_scene_to_file(Niveles.escena_de(nivel))
	if not d.is_empty():
		_colocar(d[1])


## 28/12/2026: `Niveles.entrada_pendiente` solo la atiende el viaje entre niveles; abriendo la escena a mano todos los destinos dejaban a la jugadora donde nace el nivel.
func _colocar(entrada: Variant) -> void:
	while current_scene == null or not Niveles._lista(self, current_scene):
		await process_frame
	if entrada is Vector2i:
		var sitio := Sitio.new()
		sitio.celda = entrada
		Niveles.colocar(current_scene, sitio)
		sitio.free()
		return
	var e: Node = Niveles._entrada(self, String(entrada))
	if e == null:
		push_warning("jugar_gondemunde: el nivel no tiene la entrada «%s»" % entrada)
	else:
		Niveles.colocar(current_scene, e)
	Niveles.entrada_pendiente = ""
