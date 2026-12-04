extends SceneTree
const Lab=preload("res://laboratorios/agua_efecto_referencia/laboratorio.gd")
var laboratorio:Node3D
var destino:String="res://docs/capturas/lab_agua_referencia_2026-12-03"
func _initialize() -> void:ejecutar.call_deferred()
func foto(nombre:String) -> void:
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	var img:Image=root.get_texture().get_image()
	img.save_png(destino.path_join(nombre+".png"))
	print("CAPTURA ",nombre," ",img.get_size())
func ejecutar() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()>0:destino=args[0]
	destino=ProjectSettings.globalize_path(destino)
	DirAccess.make_dir_recursive_absolute(destino)
	root.size=Vector2i(1600,1000)
	laboratorio=Lab.new()
	root.add_child(laboratorio)
	for i in range(300):await process_frame
	laboratorio.impacto(Vector3(3.4,0,4.1))
	for i in range(15):await process_frame
	laboratorio.poner_pausa(true)
	await foto("02_efecto")
	laboratorio.poner_micro(false)
	await foto("03_sin_microdetalle")
	laboratorio.poner_micro(true)
	laboratorio.cambiar_modo(0)
	await foto("01_actual")
	laboratorio.cambiar_modo(1)
	laboratorio.cambiar_perfil(2)
	await foto("04_turbia")
	laboratorio.cambiar_perfil(1)
	await foto("05_clara")
	laboratorio.cambiar_perfil(0)
	laboratorio.camara_juego=true
	laboratorio._colocar_camara()
	await foto("06_camara_juego")
	root.size=Vector2i(1280,800)
	laboratorio.camara_juego=false
	laboratorio._colocar_camara()
	await foto("07_ventana_pequena")
	var datos:Dictionary={"volumen":laboratorio.sim.volumen_total(),"balance":laboratorio.sim.balance(),"tiempo":laboratorio.tiempo,"motor":Engine.get_version_info(),"resolucion":str(root.size)}
	var f=FileAccess.open(destino.path_join("estado.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(datos,"\t"))
	laboratorio.queue_free()
	for i in range(5):await process_frame
	print("CAPTURAS_TERMINADAS")
	quit()
