extends SceneTree
## Muestras visuales para que Pablo elija assets. No cambia piezas, físicas
## ni datos del patio. Las escalas se normalizan solo para comparar siluetas.
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Greedy = preload("res://presentacion/elementos/solidos_greedy.gd")
const CASOS: Array[Dictionary] = [
	{"id":"A1","nombre":"Baba actual · masa procedural","ruta":"procedural:baba"},
	{"id":"A2","nombre":"Gel del limo · sin cara ni IA","ruta":"procedural:gel_limo"},
	{"id":"B1","nombre":"Tapón actual · caras fusionadas","ruta":"procedural:tapon"},
	{"id":"B2","nombre":"roca_est_1","ruta":"res://arte/piezas/roca_est_1.tscn"},
	{"id":"B3","nombre":"basalto_suelto","ruta":"res://arte/piezas/basalto_suelto.tscn"},
	{"id":"C1","nombre":"cuenco_piedra","ruta":"res://arte/piezas/cuenco_piedra.tscn"},
	{"id":"C2","nombre":"pila_ofrenda","ruta":"res://arte/piezas/pila_ofrenda.tscn"},
	{"id":"C3","nombre":"tinaja_ruina","ruta":"res://arte/piezas/tinaja_ruina.tscn"},
	{"id":"C4","nombre":"caldera_abollada","ruta":"res://arte/meshy/blender_interacciones/caldera_abollada.glb"},
	{"id":"D1","nombre":"pocion_alq_0","ruta":"res://arte/piezas/pocion_alq_0.tscn"},
	{"id":"D2","nombre":"pocion_alq_3","ruta":"res://arte/piezas/pocion_alq_3.tscn"},
	{"id":"D3","nombre":"jarron_alto","ruta":"res://arte/piezas/jarron_alto.tscn"},
	{"id":"E1","nombre":"rocas_pequenas","ruta":"res://arte/piezas/rocas_pequenas.tscn"},
	{"id":"E2","nombre":"piedras","ruta":"res://arte/piezas/piedras.tscn"},
]
const DIR: String = "res://docs/capturas/emparejado_materiales_2026-12-02"
var mundo: Node3D
var soporte: Node3D
var titulo: Label
var pie: Label
var fallos: int = 0

func _initialize() -> void: call_deferred("ejecutar")

func ejecutar() -> void:
	root.size=Vector2i(960,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	mundo=Node3D.new()
	root.add_child(mundo)
	var camara := Camera3D.new()
	camara.projection=Camera3D.PROJECTION_ORTHOGONAL
	camara.size=4.2
	mundo.add_child(camara)
	camara.position=Vector3(3,3.3,4.5)
	camara.look_at(Vector3(0,0.9,0))
	var entorno := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("243544")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4e5e9")
	env.ambient_light_energy=0.65
	entorno.environment=env
	mundo.add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees=Vector3(-50,-35,0)
	luz.shadow_enabled=true
	mundo.add_child(luz)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size=Vector2(12,12)
	suelo.mesh=plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("8c998b")
	mat.roughness=0.85
	suelo.material_override=mat
	mundo.add_child(suelo)
	var ui := CanvasLayer.new()
	root.add_child(ui)
	titulo=Label.new()
	titulo.position=Vector2(24,18)
	titulo.add_theme_font_size_override("font_size",26)
	ui.add_child(titulo)
	pie=Label.new()
	pie.position=Vector2(24,654)
	pie.add_theme_font_size_override("font_size",16)
	ui.add_child(pie)
	for caso in CASOS:
		soporte=Node3D.new()
		mundo.add_child(soporte)
		var nodo: Node3D = crear(caso)
		if nodo==null:
			fallos+=1
			print("FALLO: no se pudo cargar ",caso.ruta)
			soporte.free()
			continue
		if nodo.get_parent()==null: soporte.add_child(nodo)
		var caja: AABB = limites(nodo,Transform3D.IDENTITY)
		if caja.size.length()<0.00001:
			fallos+=1
			print("FALLO: sin geometría ",caso.id)
			soporte.free()
			continue
		var factor: float = 2.4/maxf(caja.size.x,maxf(caja.size.y,caja.size.z))
		soporte.scale=Vector3.ONE*factor
		soporte.position=Vector3(-caja.get_center().x,-caja.position.y,-caja.get_center().z)*factor
		titulo.text=caso.id+" · "+caso.nombre
		pie.text="Asset propio · escala normalizada para comparar\n"+caso.ruta
		if DisplayServer.get_name()!="headless":
			for i in range(12): await process_frame
			await RenderingServer.frame_post_draw
			var resultado: Error = root.get_texture().get_image().save_png(DIR+"/"+caso.id+".png")
			if resultado!=OK: fallos+=1
		print(caso.id," ",caso.ruta," · caja original ",caja.size)
		soporte.free()
		await process_frame
	var fichero := FileAccess.open(DIR+"/manifest.json",FileAccess.WRITE)
	fichero.store_string(JSON.stringify(CASOS,"\t"))
	mundo.free()
	ui.free()
	await process_frame
	print("Emparejado de materiales: ",CASOS.size()," muestras. TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos>0 else 0)

func crear(caso: Dictionary) -> Node3D:
	if caso.ruta=="procedural:gel_limo":
		var gel := LimoVisual3D.new()
		soporte.add_child(gel)
		gel.cargar("tierra")
		gel._cara.visible=false
		gel._nucleo.visible=false
		gel.set_process(false)
		return gel
	if caso.ruta=="procedural:baba":
		var mi := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius=0.9
		esfera.height=0.3
		mi.mesh=esfera
		var mat: ShaderMaterial = Recursos.liquido()
		mat.set_shader_parameter("tono_a",Color(0.14,0.3,0.05))
		mat.set_shader_parameter("tono_b",Color(0.4,0.65,0.15))
		mat.set_shader_parameter("tono_c",Color(0.7,0.8,0.35))
		mi.material_override=mat
		return mi
	if caso.ruta=="procedural:tapon":
		var celdas: Dictionary = {}
		for x in range(3):
			for y in range(2):
				for z in range(3): celdas[Vector3i(x,y,z)]=1
		var mi := MeshInstance3D.new()
		mi.mesh=Greedy.new().construir(celdas,0.6)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mi.material_override=mat
		return mi
	var escena: PackedScene = load(caso.ruta)
	return escena.instantiate() as Node3D if escena!=null else null

func limites(nodo: Node, acumulada: Transform3D) -> AABB:
	var transformacion: Transform3D = acumulada*nodo.transform if nodo is Node3D else acumulada
	var caja := AABB()
	var vacia: bool = true
	if nodo is MeshInstance3D and nodo.mesh!=null:
		caja=transformacion*nodo.mesh.get_aabb()
		vacia=false
	for hijo in nodo.get_children():
		var sub: AABB = limites(hijo,transformacion)
		if sub.size!=Vector3.ZERO:
			caja=sub if vacia else caja.merge(sub)
			vacia=false
	return caja
