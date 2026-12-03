extends SceneTree
## 3/12/2026 · Genera las dos texturas de micro-normales del ACABADO C del agua (presentacion/elementos/agua_acabado_c.gdshaderinc):
##   presentacion/elementos/texturas/agua_c_micro_a.res y agua_c_micro_b.res
## Son las mismas que el laboratorio de referencia calcula al vuelo (laboratorios/agua_efecto_referencia/modelo.gd, `crear_normal`, semillas 7541 y 3197,
## 256 px): armónicos periódicos enteros, así que la textura y su derivada cierran en los bordes y se repite sin costura. Calcularlas en cada carga costaba
## ~1 s; se guardan una vez. Volver a generarlas solo si cambia la receta.
##   godot --headless --path . --script res://herramientas/generar_micro_agua_c.gd
const DIR: String = "res://presentacion/elementos/texturas"


static func crear_normal(semilla: int, tam: int = 256) -> ImageTexture:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var armonicos: Array[Vector4] = []
	for i in range(14):
		var x: float = float(azar.randi_range(1, 10))
		var y: float = float(azar.randi_range(-9, 9))
		armonicos.append(Vector4(x, y, azar.randf() * TAU, 0.12 / sqrt(x * x + y * y)))
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	for y in tam:
		for x in tam:
			var pendiente := Vector2.ZERO
			var uv := Vector2(float(x), float(y)) / float(tam)
			for a in armonicos:
				var c: float = cos(TAU * Vector2(a.x, a.y).dot(uv) + a.z) * a.w
				pendiente += Vector2(a.x, a.y) * c
			var n := Vector3(-pendiente.x, -pendiente.y, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for par in [["a", 7541], ["b", 3197]]:
		var ruta: String = DIR.path_join("agua_c_micro_%s.res" % par[0])
		var err: int = ResourceSaver.save(crear_normal(int(par[1])), ruta)
		print("%s → %s" % [ruta, "ok" if err == OK else "error %d" % err])
	quit()
