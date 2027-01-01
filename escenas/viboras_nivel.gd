extends Node
## 27/12/2026 · LAS VÍBORAS DE UN NIVEL. Se cuelga de la escena del nivel (nodo «Viboras») y lee de su mapa una línea por bancal:
##   ; viboras <id> x0,y0..x1,y1 piedras=x,y+x,y [flag=<flag>]
## `piedras`: una casilla de tierra («g») por víbora, donde toma el sol. `flag`: se pone al vencer el bancal; con ella puesta, no salen. Lo demás, en `viboras_bancal.gd`.

const Bancal = preload("res://escenas/viboras_bancal.gd")

var bancales: Dictionary = {}              ## id -> Bancal


func _ready() -> void:
	leer_texto(FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % String(get_parent().get("nivel"))))


func leer_texto(texto: String) -> void:
	for linea in texto.split("\n"):
		var t: PackedStringArray = linea.trim_prefix(";").strip_edges().split(" ", false)
		if not linea.begins_with(";") or t.size() < 4 or t[0] != "viboras" or not t[2].contains(".."):
			continue
		var b: Node = Bancal.new()
		b.name = t[1]
		var p0: Vector2i = _casilla(t[2].get_slice("..", 0))
		b.zona = Rect2i(p0, _casilla(t[2].get_slice("..", 1)) - p0 + Vector2i.ONE)
		for k in t:
			if k.begins_with("piedras="):
				for c in k.get_slice("=", 1).split("+"):
					b.piedras.append(_casilla(c))
			elif k.begins_with("flag="):
				b.flag = k.get_slice("=", 1)
		bancales[t[1]] = b
		add_child(b)


static func _casilla(s: String) -> Vector2i:
	return Vector2i(s.get_slice(",", 0).to_int(), s.get_slice(",", 1).to_int())
