extends Node

## CHARCO QUE NO SE SECA (27/12/2026, sala del druida): deja mojadas las casillas de las líneas «; charco x0,y0..x1,y1» del mapa del nivel, para que haya dónde lavarse el veneno. Es agua poco
## honda (se pisa, no se nada). El fuego puede secarlo como a cualquier casilla mojada.

const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/%s.txt"

var celdas: Array[Vector2i] = []
var montado: bool = false


func _process(_delta: float) -> void:
	var mundo: Node = get_parent()
	var lanz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanz == null or lanz.jugador == null or not Terreno3D.datos_propios or Terreno3D.estados == null:
		return
	montado = true
	set_process(false)
	celdas = leer(String(mundo.get("nivel")))
	for c in celdas:
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true, 1.0, 0.0)      # 0 = no caduca


static func leer(nivel: String) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	var re: RegEx = RegEx.create_from_string("(?m)^; charco (\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	for m in re.search_all(FileAccess.get_file_as_string(RUTA_MAPA % nivel)):
		for y in range(m.get_string(2).to_int(), m.get_string(4).to_int() + 1):
			for x in range(m.get_string(1).to_int(), m.get_string(3).to_int() + 1):
				res.append(Vector2i(x, y))
	return res
