extends "res://herramientas/prueba_canouro_completo.gd"
## 27/12/2026 · FOTOS DEL CANOURO A OTRO TAMAÑO: el mismo combate de prueba_canouro_completo (mismos instantes, misma cámara del juego) con el cuerpo a
## `tamaño` veces el modelo (1,7 = el de combate). Solo cambia el cuerpo que se ve (Pulido.TAMANO_VISTO): colisión, áreas y tiempos no se tocan.
## Las comprobaciones del combate salen igual; aquí no importan (la de «mide un 70 % más» falla a propósito con otro tamaño). NECESITA VENTANA.
##   tools\Godot_v4.7.2-stable_win64.exe --fixed-fps 30 --path . --log-file <log> --script res://herramientas/fotos_canouro_tamano.gd -- <carpeta de fotos> 1.9
## Hoja de comparación (cada foto de A a la izquierda y la de B a la derecha; franja gris = tamaño de hoy, verde = el que lleve «1,9» en su rótulo):
##   tools\Godot_v4.7.2-stable_win64.exe --headless --path . --log-file <log> --script res://herramientas/fotos_canouro_tamano.gd -- componer <carpeta A> <rótulo A> <carpeta B> <rótulo B> <carpeta de salida>
const Pulido = preload("res://presentacion/canouro_pulido.gd")
const FOTOS := ["entrada", "garra", "acecho", "trampa", "caida", "muro", "quemado", "mota"]
const ANCHO_FOTO := 1280                ## px de cada mitad de la hoja


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 6 and args[0] == "componer":
		_componer(args[1], args[2], args[3], args[4], args[5])
		quit(0)
		return
	if args.size() >= 2:
		Pulido.TAMANO_VISTO = float(args[1]) / 1.7
	print("TAMAÑO VISTO ×%.3f del de combate" % Pulido.TAMANO_VISTO)
	await super._escenario()


func _componer(a: String, rotulo_a: String, b: String, rotulo_b: String, sal: String) -> void:
	DirAccess.make_dir_recursive_absolute(sal)
	for nombre: String in FOTOS:
		var ia := Image.load_from_file(a.path_join(nombre + ".png"))
		var ib := Image.load_from_file(b.path_join(nombre + ".png"))
		if ia == null or ib == null:
			print("FALTA ", nombre)
			continue
		var alto := int(round(ANCHO_FOTO * float(ia.get_height()) / ia.get_width()))
		ia.resize(ANCHO_FOTO, alto, Image.INTERPOLATE_LANCZOS)
		ib.resize(ANCHO_FOTO, alto, Image.INTERPOLATE_LANCZOS)
		ia.convert(Image.FORMAT_RGB8)
		ib.convert(Image.FORMAT_RGB8)
		var hoja := Image.create(ANCHO_FOTO * 2 + 8, alto, false, Image.FORMAT_RGB8)
		hoja.fill(Color(0.08, 0.08, 0.08))
		hoja.blit_rect(ia, Rect2i(0, 0, ANCHO_FOTO, alto), Vector2i.ZERO)
		hoja.blit_rect(ib, Rect2i(0, 0, ANCHO_FOTO, alto), Vector2i(ANCHO_FOTO + 8, 0))
		_rotular(hoja, rotulo_a, Vector2i(24, 20))
		_rotular(hoja, rotulo_b, Vector2i(ANCHO_FOTO + 8 + 24, 20))
		var ruta := sal.path_join(nombre + ".jpg")
		print("HOJA ", ruta, " ", hoja.save_jpg(ruta, 0.9))


## Rótulo sin fuente (en --headless no hay texto dibujado): una franja de color por lado, gris = A, verde = B, y el texto va en el nombre del archivo y en el informe.
func _rotular(hoja: Image, rotulo: String, en: Vector2i) -> void:
	var color := Color(0.25, 0.85, 0.35) if rotulo.contains("1,9") or rotulo.contains("1.9") else Color(0.7, 0.7, 0.7)
	hoja.fill_rect(Rect2i(en.x - 24, 0, 12, hoja.get_height()), color)
