extends RefCounted
## 2/1/2027 · Foto fija de las casillas de un sector del bosque pintado, para sembrarlo en un hilo: la partida cambia letras y alturas (puertas, hielo, puentes)
## y el hilo no puede leerlas en vivo. Se hace en el hilo principal. Los generadores (`flora.gd`, `hierbas.gd`) la usan en lugar de la escena.

const Cuestas = preload("res://mundo/cuestas_3d.gd")

var _lado: int
var _escena
var _focos: Array[Vector3] = []
var _letras := {}
var _siembra := {}
var _alturas := {}

## `first` y `paso` en unidades del mundo: las casillas de 2,3 u que toca el sector, con una de margen.
func _init(scene, first: Vector2i, paso: int) -> void:
	_escena = scene
	_lado = scene._lado
	# Pedirlos aquí deja además leído el índice de focos antes de que lo consulte el hilo.
	if scene.has_method("foco_en"):
		_focos = scene.focos()
	var desde := Vector2i((Vector2(first) / 2.3).floor()) - Vector2i.ONE
	var hasta := Vector2i((Vector2(first + Vector2i(paso, paso)) / 2.3).floor()) + Vector2i.ONE
	for y in range(desde.y, hasta.y + 1):
		for x in range(desde.x, hasta.x + 1):
			var c := Vector2i(x, y)
			_letras[c] = scene._letra(c)
			# Fuera del mapa no se siembra: ni altura ni siembra se llegan a pedir.
			if x < 0 or y < 0 or x >= _lado or y >= _lado:
				continue
			_siembra[c] = Cuestas.siembra(c)
			_alturas[c] = Terreno3D.y_pies(c)

func _letra(c: Vector2i) -> String:
	return _letras.get(c, "#")

func siembra(c: Vector2i) -> bool:
	return _siembra.get(c, false)

func y_pies(c: Vector2i) -> float:
	return _alturas.get(c, 0.0)

func focos() -> Array[Vector3]:
	return _focos

## Solo se llama si hay focos (`brota` y `_corro` lo miran antes).
func foco_en(c: Vector2) -> float:
	return _escena.foco_en(c, _letra(Vector2i(floori(c.x), floori(c.y))))
