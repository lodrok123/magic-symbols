extends "res://herramientas/comprobar_puzles_agua.gd"
## 28/12/2026 · Como `comprobar_puzles_agua`, pero con la jugadora DESPLAZADA dentro de su casilla: el nombre de la prueba acaba en `_d<n>` (centésimas de casilla
## hacia el este; `_dm<n>`, hacia el oeste). Sirve para saber si un tiro lanzado entre dos casillas da en las dos, y hacia qué lado crece un muro de ancho par.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/comprobar_puzles_desplazada.gd -- <plantilla> [+catalogo=<carpeta>]

var _dx: float = 0.0


func _una(cid: String, e: Dictionary, ancho: int, texto: String, etq: String) -> Dictionary:
	_dx = 0.0
	for trozo in (texto + " " + etq).split(":")[0].split("_"):
		var s: String = String(trozo).strip_edges()
		if s.begins_with("dm") and s.substr(2).is_valid_int():
			_dx = -float(s.substr(2)) / 100.0
		elif s.begins_with("d") and s.substr(1).is_valid_int():
			_dx = float(s.substr(1)) / 100.0
	return await super(cid, e, ancho, texto, etq)


func lanzar_a_celda(elemento: String, glifos: Array, objetivo: Vector2i, desde: Vector2i) -> bool:
	colocar_jugador(desde)
	var pj: Node3D = jugador.get("pj") as Node3D
	var mueve := Vector3(_dx * Terreno3D.casilla, 0.0, 0.0)
	if pj != null:
		pj.position += mueve
	jugador.position += mueve
	print("   desplazada %.2f casillas: x = %.2f" % [_dx, jugador.position.x])
	return lanzar(elemento, glifos, Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0))