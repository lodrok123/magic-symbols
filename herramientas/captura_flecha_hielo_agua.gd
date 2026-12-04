extends "res://herramientas/escenario_base.gd"
## Diagnóstico del impacto real y sus mallas, opcionalmente con captura.
var destino:String="res://output/revision_flecha_hielo_2026-12-03"
var con_foto:bool=false

func material_info(m:Material) -> Dictionary:
	if m==null:return {}
	var d:Dictionary={"tipo":m.get_class(),"ruta":m.resource_path,"nombre":m.resource_name}
	if m is StandardMaterial3D:
		d["color"]=str(m.albedo_color)
		d["textura"]=m.albedo_texture.resource_path if m.albedo_texture!=null else ""
		d["transparencia"]=m.transparency
	elif m is ShaderMaterial:
		d["shader"]=m.shader.resource_path if m.shader!=null else ""
		d["codigo"]=m.shader.code.left(160) if m.shader!=null and m.shader.resource_path.is_empty() else ""
	return d

func volcar_mallas(nombre:String) -> void:
	var lista:Array=[]
	var centro:=Terreno3D.centro_de(Vector2i(11,4),0)
	for n in root.find_children("*","MeshInstance3D",true,false):
		var m:MeshInstance3D=n
		if not m.is_visible_in_tree() or m.mesh==null:continue
		var caja:AABB=m.global_transform*m.get_aabb()
		if Vector2(caja.get_center().x-centro.x,caja.get_center().z-centro.z).length()>4.5:continue
		var materiales:Array=[]
		for i in range(m.mesh.get_surface_count()):materiales.append(material_info(m.get_active_material(i)))
		lista.append({"nodo":str(m.get_path()),"caja":str(caja),"materiales":materiales,"overlay":material_info(m.material_overlay)})
	for n in root.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMeshInstance3D=n
		if not mm.is_visible_in_tree() or mm.multimesh==null or mm.multimesh.mesh==null:continue
		var instancias:Array=[]
		for i in range(mm.multimesh.instance_count):
			var tr:Transform3D=mm.global_transform*mm.multimesh.get_instance_transform(i)
			if Vector2(tr.origin.x-centro.x,tr.origin.z-centro.z).length()<4.5:instancias.append(str(tr))
		if instancias.is_empty():continue
		var mat:Material=mm.material_override
		if mat==null:mat=mm.multimesh.mesh.surface_get_material(0)
		lista.append({"nodo":str(mm.get_path()),"materiales":[material_info(mat)],"instancias":instancias})
	var f:=FileAccess.open(destino.path_join(nombre+".json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(lista,"\t"))
	if con_foto:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join(nombre+".png"))
	print("DIAGNOSTICO ",nombre," mallas=",lista.size()," hielo=",Terreno3D.agua_sim.helado.count(1)," bloques=",lanzador.bloques_de_tierra())

func _escenario() -> void:
	var args=OS.get_cmdline_user_args()
	con_foto=args.has("foto")
	if args.has("corregido"):destino=destino.path_join("corregido")
	destino=ProjectSettings.globalize_path(destino)
	DirAccess.make_dir_recursive_absolute(destino)
	root.size=Vector2i(1600,1000)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaAguaReferencia.tscn",false)
	colocar_jugador(Vector2i(9,4))
	if args.has("cerca"):
		root.canvas_cull_mask=0
		maqueta.camara_guion(Terreno3D.centro_de(Vector2i(11,4),0.6),7.0,100.0)
	await avanzar_s(0.5)
	await volcar_mallas("00_antes")
	_ok("sale la flecha de hielo",await lanzar_a_celda("hielo",["flecha"],Vector2i(11,4),Vector2i(9,4)))
	await avanzar_s(0.7)
	await volcar_mallas("01_impacto")
	await avanzar_s(1.0)
	await volcar_mallas("02_persistente")
	await avanzar_s(7.0)
	await volcar_mallas("03_final")
	maqueta.queue_free()
	await avanzar(8)
