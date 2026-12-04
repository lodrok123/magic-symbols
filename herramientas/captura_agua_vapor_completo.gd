extends SceneTree
const Escena=preload("res://laboratorios/LabAguaVaporCompleto.tscn")
const DIR:String="res://docs/capturas/agua_vapor_completo_2026-12-02"
var salida:String=DIR
var archivo_medidas:String="res://output/agua_vapor_completo_2026-12-02/medidas_capturas.json"


func _initialize()->void:
	call_deferred("_capturar")


func _capturar()->void:
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("destino="):salida=argumento.trim_prefix("destino=")
		if argumento.begins_with("medidas="):archivo_medidas=argumento.trim_prefix("medidas=")
	root.size=Vector2i(1600,1000)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida))
	var lab:=Escena.instantiate()
	root.add_child(lab)
	var medidas:Array=[]
	var fallos:int=0
	for i in range(5):
		lab.cambiar_modo(i)
		if i in [0,4]:lab.accion("agua")
		for f in range(85):await process_frame
		lab._medir()
		await RenderingServer.frame_post_draw
		var ruta:String="%s/%02d_%s.png"%[salida,i+1,["agua","vapor","nube","chorro","conjunto"][i]]
		var error:Error=root.get_texture().get_image().save_png(ruta)
		if error!=OK:fallos+=1
		medidas.append({"modo":i,"agua":lab.opcion_agua,"contacto":lab.contacto,"muestras_gas":lab.muestras,"datos":lab.datos_muestras.duplicate(true)})
		print("Captura ",ruta," resultado=",error)
	# Aísla la optimización conservando la geometría del agua original.
	lab.opcion_agua=1
	lab.cambiar_modo(0)
	for f in range(85):await process_frame
	lab._medir()
	medidas.append({"modo":"agua_misma_forma","datos":lab.datos_muestras.duplicate(true)})
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida+"/06_agua_misma_forma.png")
	# Comparación de las tres variantes de vapor, manteniendo el lado actual.
	for variante in range(3):
		lab.opcion_vapor=variante
		lab.cambiar_modo(1)
		for f in range(38):await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida+"/vapor_variante_%d.png"%variante)
	lab.opcion_agua=2
	lab.cambiar_modo(0)
	lab.accion("hielo")
	for f in range(35):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida+"/07_hielo.png")
	lab.cambiar_modo(2)
	lab._proyeccion()
	lab._girar()
	for f in range(85):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida+"/08_gas_perspectiva.png")
	var fichero:=FileAccess.open(archivo_medidas,FileAccess.WRITE)
	fichero.store_string(JSON.stringify({"renderer":RenderingServer.get_current_rendering_method(),"resolucion":root.size,"medidas":medidas},"\t"))
	lab.free()
	await process_frame
	print("Captura agua/vapor completo: TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos>0 else 0)
