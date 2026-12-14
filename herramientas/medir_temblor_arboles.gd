extends "res://herramientas/captura_lugares_bosque.gd"
## 12/12/2026 · ¿TIEMBLAN LOS ÁRBOLES? (Pablo, vídeo: «hay un temblor irreal en los árboles»). Carga un lugar del bosque, deja pasar `espera` segundos de juego
## (el fallo crecía con el tiempo) y mide cuánto cambia la imagen entre fotogramas seguidos con la jugadora quieta: media del cambio por píxel (0-255) y,
## sobre todo, el «tirón»: cuánto cambia el cambio (|f[i+1] − 2·f[i] + f[i−1]|). Un vaivén suave da tirón casi nulo; una vibración, alto.
##   godot --fixed-fps 30 --path . --script res://herramientas/medir_temblor_arboles.gd -- 120 2 6
## Necesita ventana (sin --headless). Acaba con «FALLOS: n».

const VIBRA_MAX: float = 0.6       ## % medio de píxeles que van y vuelven. Medido el 12/12 con `-- 120 2 6` (junto a los pinos): con el fallo 1,70 (tandas de hasta 8,1); arreglado 0,17


func _escenario() -> void:
	kit_de_pruebas = true
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var espera: float = float(a[0]) if a.size() > 0 else 90.0
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaLugarLaxeLaberinto.tscn", true)
	if maqueta == null:
		return
	if a.size() >= 3:
		colocar_jugador(Vector2i(int(a[1]), int(a[2])))      # `-- 120 2 6`: junto a los pinos del oeste (donde se veía en el vídeo)
	await avanzar_s(espera)
	_ocultar_paneles()
	# Cámara de juego, resolución real (un recorte de 480 x 270 del centro), 7 s seguidos (una racha entera). Por fotograma: el «tirón» medio por píxel.
	var previo: PackedByteArray = PackedByteArray()
	var previo2: PackedByteArray = PackedByteArray()
	var cambio: float = 0.0
	var tiron: float = 0.0
	var peor: float = 0.0
	var n: float = 0.0
	var serie: String = ""
	var alterna: float = 0.0
	var serie_alt: String = ""
	for i in range(210):
		await process_frame
		await RenderingServer.frame_post_draw
		var im: Image = root.get_viewport().get_texture().get_image()
		im = im.get_region(Rect2i(im.get_width() / 2 - 480, im.get_height() / 2 - 270, 960, 540))
		im.convert(Image.FORMAT_L8)
		var q: PackedByteArray = im.get_data()
		if previo2.size() == q.size():
			var sc: float = 0.0
			var st: float = 0.0
			var na: int = 0
			for k in range(0, q.size(), 7):
				var d1: float = float(previo[k]) - float(previo2[k])
				var d2: float = float(q[k]) - float(previo[k])
				if d1 * d2 < 0.0 and absf(d1) > 5.0 and absf(d2) > 5.0:
					na += 1          # el píxel va y vuelve en dos fotogramas seguidos: vibración
				sc += absf(float(q[k]) - float(previo[k]))
				st += absf(float(q[k]) - 2.0 * float(previo[k]) + float(previo2[k]))
			var m: float = float(q.size() / 7)
			cambio += sc / m
			tiron += st / m
			peor = maxf(peor, st / m)
			n += 1.0
			alterna += 100.0 * float(na) / m
			if i % 10 == 0:
				serie_alt += "%.1f " % (100.0 * float(na) / m)
			if i % 10 == 0:
				serie += "%.2f " % (st / m)
		previo2 = previo
		previo = q
	print("serie del tirón (cada 10 fot): ", serie)
	print("%% de píxeles que van y vuelven (cada 10 fot): %s · media %.2f %%" % [serie_alt, alterna / n])
	root.get_viewport().get_texture().get_image().save_jpg("user://temblor_vista.jpg", 0.8)
	print("temblor tras %d s: cambio medio %.3f · tirón medio %.3f · tirón peor %.3f" % [int(espera), cambio / n, tiron / n, peor])
	_ok("los árboles no vibran (menos del %.1f %% de píxeles va y vuelve)" % VIBRA_MAX, alterna / n < VIBRA_MAX, "%.2f %%" % (alterna / n))
