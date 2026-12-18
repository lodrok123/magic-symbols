extends "res://herramientas/escenario_base.gd"

const DIR := "res://output/estudio_cabana_pintada/"

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CabanaPintada.tscn", false)
	await avanzar(40)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if cl != maqueta._acabado_bosque.diorama:
			cl.visible = false
	var pintura = maqueta.get_node("Pintura")
	_ok("matas y bolos",pintura.pincel.cambios.size()>=2)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	_ok("suelo, hierba, color y piedra",pintura.listo and pintura.cambios.size()>=4)
	for tipo in ["granito","castaño","bosque","tejado","fachada","madera"]:
		_ok(tipo,pintura.detalle.familias.has(tipo))
	for f in [["conjunto",Vector2i(13,14)],["senda",Vector2i(12,16)],["patio",Vector2i(12,12)],["granito",Vector2i(18,14)],["castano",Vector2i(18,12)]]:
		colocar_jugador(f[1])
		await avanzar(75)
		pintura.conjunto(f[0]=="conjunto")
		if f[0]=="castano":
			var foco := Vector3(19.5*Terreno3D.casilla,4.2,9.5*Terreno3D.casilla)
			pintura.vista.rotation_degrees = Vector3(-23,0,0)
			pintura.vista.global_position = foco + pintura.vista.global_basis.z * 11.5
			pintura.vista.make_current()
		Engine.time_scale = 0.
		for v in [0,1,2,3,4,5]:
			pintura.poner(mini(v,3) if v<4 else v-2,v>=4)
			await avanzar(8)
			var ruta: String = DIR+f[0]+["_actual.jpg","_pintado.jpg","_v2.jpg","_v3.jpg","_v2f.jpg","_v3f.jpg"][v]
			_ok(ruta,root.get_texture().get_image().save_jpg(ruta,0.95)==OK)
			if f[0]=="conjunto" and v>=2:
				var muestras := PackedFloat64Array()
				for i in 45:
					await avanzar(1)
					muestras.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				muestras.sort()
				print("GPU ",ruta," ",muestras[22]," ms")
		Engine.time_scale = 1.
	pintura.poner(1)
	_ok("V1 restaurada",pintura.detalle.originales.keys().all(func(mat): return mat.shader == pintura.detalle.originales[mat]))
	pintura.poner(0)
	for cambio in pintura.cambios:
		_ok("material restaurado",cambio[0].shader == cambio[1])
