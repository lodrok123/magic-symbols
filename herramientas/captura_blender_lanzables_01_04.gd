extends SceneTree
const LAB=preload("res://laboratorios/lab_blender_lanzables_01_04.gd")
const M=preload("res://laboratorios/muestra_blender_01_04.gd")
const DIR="res://docs/capturas/lanzables_blender_01_04_2026-11-30/"
var fallos:int=0


func _initialize() -> void:
	call_deferred("correr")


func correr() -> void:
	root.size=Vector2i(1280,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"frames"))
	var lab:=LAB.new()
	lab.capturando=true
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 10:await process_frame
	for e in lab.efectos:
		comprobar("GLB con clip animado "+e.ident,e.reproductor!=null and e.reproductor.get_animation(e.clip).length>3.0)
	# La esfera de luz conserva la misma posición después de aterrizar.
	lab.poner_tiempo(1.2)
	var fija:Vector3=lab.efectos[0].trayectoria.position
	lab.poner_tiempo(3.0)
	comprobar("Luz fija después del impacto",fija.distance_to(lab.efectos[0].trayectoria.position)<0.001)
	# La parábola de resina debe subir y luego bajar hasta el suelo.
	lab.poner_tiempo(0.0)
	var inicio:float=lab.efectos[1].trayectoria.position.y
	lab.poner_tiempo(0.3)
	var cima:float=lab.efectos[1].trayectoria.position.y
	lab.poner_tiempo(0.75)
	comprobar("Resina con gravedad",cima>inicio and lab.efectos[1].trayectoria.position.y<cima)
	for i in 4:lab.efectos[i].mostrar_tiempo([1.5,0.95,1.4,0.84][i])
	await process_frame
	await RenderingServer.frame_post_draw
	guardar(root.get_texture().get_image(),DIR+"lamina.png")
	var datos:Array=[]
	for i in 4:
		guardar(lab.vistas[i].get_texture().get_image(),DIR+M.IDS_REF[i]+".png")
		datos.append({"id":M.IDS_REF[i],"nombre":M.NOMBRES_REF[i],"descripcion":M.NOTAS_REF[i]})
	for i in 75:
		lab.poner_tiempo(i/15.0)
		await process_frame
		await RenderingServer.frame_post_draw
		guardar(root.get_texture().get_image(),DIR+"frames/%03d.png"%i)
		if i%15==0:print("FOTOGRAMA ",i,"/75")
	FileAccess.open(DIR+"muestras.json",FileAccess.WRITE).store_string(JSON.stringify(datos,"\t"))
	print("FALLOS: ",fallos)
	quit(0 if fallos==0 else 1)


func comprobar(nombre:String,bien:bool)->void:
	print(("OK " if bien else "FALLO ")+nombre)
	if not bien:fallos+=1


func guardar(im:Image,ruta:String)->void:
	if im==null or im.is_empty():
		fallos+=1
		return
	if im.save_png(ruta)!=OK:fallos+=1
