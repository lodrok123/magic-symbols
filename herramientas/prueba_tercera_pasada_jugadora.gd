extends "res://herramientas/prueba_correcciones_revision_jugadora.gd"
## Compara contra la corrección que Pablo ya revisó, conservada como evidencia.
const PREVIA = preload("res://herramientas/datos_pruebas/correcciones_jugadora_v1.gd")

func _probar() -> void:
	directorio = "res://output/revision_jugadora_r3"
	nombres_captura = C.TERCERA_PASADA
	tiempos_captura = [2.482, 1.681, 0.649, 0.903]
	titulo_antes = "SEGUNDA PASADA"
	titulo_despues = "TERCERA PASADA"
	Pj3D.validar_al_cargar = false
	C.activo = false
	var antes := Pj3D.new()
	root.add_child(antes)
	antes.cargar("jugadora_intermedia")
	var sk: Skeleton3D = antes.find_children("*", "Skeleton3D", true, false)[0]
	PREVIA.aplicar(antes._ap, sk)
	C.activo = true
	var despues := Pj3D.new()
	root.add_child(despues)
	despues.cargar("jugadora_intermedia")
	var max_antes: float = 0
	var max_despues: float = 0
	for nombre in antes.lista_clips():
		var a := antes._ap.get_animation(nombre)
		var b := despues._ap.get_animation(nombre)
		var iguales: bool = is_equal_approx(a.length, b.length) and a.get_track_count() == b.get_track_count()
		for t in a.get_track_count():
			iguales = iguales and a.track_get_key_count(t) == b.track_get_key_count(t)
			for k in mini(a.track_get_key_count(t), b.track_get_key_count(t)):
				iguales = iguales and a.track_get_key_value(t, k) == b.track_get_key_value(t, k)
		if not C.TERCERA_PASADA.has(nombre):
			comprobar(iguales, "conservada la versión anterior: " + nombre)
		else:
			comprobar(not iguales and is_equal_approx(a.length, b.length), "cambiada sin alterar duración: " + nombre)
		if nombre == "CastOneHandFront":
			for t in a.get_track_count():
				if a.track_get_type(t) != Animation.TYPE_ROTATION_3D or not String(a.track_get_path(t)).ends_with(":mixamorig_RightForeArm"):
					continue
				for k in range(1, int(a.length * 30)):
					max_antes = maxf(max_antes, rad_to_deg(a.rotation_track_interpolate(t, (k - 1) / 30.0).angle_to(a.rotation_track_interpolate(t, k / 30.0))))
					max_despues = maxf(max_despues, rad_to_deg(b.rotation_track_interpolate(t, (k - 1) / 30.0).angle_to(b.rotation_track_interpolate(t, k / 30.0))))
	comprobar(max_despues < max_antes and max_despues < 18.0, "suavizado adicional del antebrazo")
	var informe := {"salto_anterior_grados": max_antes, "salto_nuevo_grados": max_despues}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))      # 27/12/2026: `output` no está en git; sin la carpeta el script se cortaba
	var f := FileAccess.open(directorio.path_join("medidas.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(informe, "\t"))
	f.close()
	if OS.get_cmdline_user_args().has("captura"):
		await _capturas(antes, despues)
	print("TOTAL DE FALLOS: ", fallos)
	antes.queue_free()
	despues.queue_free()
	await process_frame
	quit(fallos)
