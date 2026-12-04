extends SceneTree
const Escena = preload("res://escenas/ControlMaterialesProyecto.tscn")
func _initialize() -> void: call_deferred("ejecutar")
func ejecutar() -> void:
	root.size=Vector2i(1600,1000)
	Engine.max_fps=0
	var banco: Node3D = Escena.instantiate()
	root.add_child(banco)
	var carpeta: String = "res://docs/capturas/control_materiales_proyecto_2026-12-02"
	var salida: String = "res://output/control_materiales_proyecto_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida))
	var fallos: int = 0
	var datos: Array[Dictionary] = []
	# Recorrer los dos materiales antes del muestreo reduce compilaciones tardías.
	for i in range(banco.CASOS.size()):
		banco.mostrar(i)
		for lado in range(2):
			banco.aplicar(lado)
			for j in range(30): await process_frame
	for carga in [1,9]:
		banco.carga=carga
		for i in range(banco.CASOS.size()):
			banco.mostrar(i)
			var resultado: Dictionary = await banco.medir_caso(120,240)
			if not resultado.estado_intacto or not resultado.geometria_intacta or not resultado.resolucion_coherente: fallos+=1
			datos.append(resultado)
			print("MEDIDO ",resultado.caso," x",carga," · estado/geometría ",resultado.estado_intacto,"/",resultado.geometria_intacta)
			if carga==1:
				banco.interfaz.visible=false
				for lado in range(2):
					banco.aplicar(lado)
					for j in range(8): await process_frame
					await RenderingServer.frame_post_draw
					var error: Error = root.get_texture().get_image().save_png(carpeta+"/"+banco.CASOS[i]+("_A.png" if lado==0 else "_B.png"))
					if error!=OK: fallos+=1
				banco.interfaz.visible=true
	var informe: Dictionary = {"motor":Engine.get_version_info(),"gpu":RenderingServer.get_video_adapter_name(),"metodo":RenderingServer.get_current_rendering_method(),"protocolo":"Escena estática; reloj 1.25s; pasada previa de todos los shaders; ABBA; 120 fotogramas y mínimo 300ms de calentamiento + 240 muestras por vuelta; UI oculta; VSync desactivado; tamaño de ventana solicitado 1600x1000, resolución real registrada por caso. No representa partida completa.","recursos_externos_norn":false,"mediciones":datos,"fallos":fallos}
	var archivo := FileAccess.open(salida+"/mediciones.json",FileAccess.WRITE)
	archivo.store_string(JSON.stringify(informe,"\t"))
	banco.free()
	print("TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos else 0)
