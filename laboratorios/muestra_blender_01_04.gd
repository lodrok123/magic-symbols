extends Node3D
## Mallas y clip de Blender. Materiales del hielo y fuego del proyecto en el visor.
const IDS_REF: Array[String] = ["01_bulbo_luz","02_bomba_resina","03_bola_helada","04_fruto_chispa"]
const NOMBRES_REF: Array[String] = ["01 · Luz fija con halo", "02 · Resina con gravedad", "03 · Hielo y escarcha", "04 · Chispa: relámpago suave"]
const NOTAS_REF: Array[String] = ["Esfera fija · halo cálido · ilumina la zona", "Bola de fuego · parábola · explosión pequeña", "Escarcha · crecimiento · rotura · audio del juego", "Descarga fina y breve · intensidad contenida"]
const HIELO_MALLAS = preload("res://presentacion/vfx/toy/hielo_mallas.gd")
const FUEGO = preload("res://presentacion/vfx/toy/fuego_toy.gd")
const RAYO = preload("res://presentacion/vfx/toy/rayo_trazos.gd")
var automatico: bool = false
var modelo: Node3D
var reproductor: AnimationPlayer
var clip: StringName
var ident: String
var luz: OmniLight3D
var fuego: Node3D
var trayectoria: Node3D
var hielo_materiales: Array[ShaderMaterial] = []
var descarga: MultiMeshInstance3D


func preparar_referencia(id: String) -> void:
	ident=id
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size=Vector2(10,10)
	suelo.mesh=plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("46534b")
	mat.roughness=0.95
	suelo.material_override=mat
	suelo.position.y=-0.045
	add_child(suelo)
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	assert(doc.append_from_file("res://arte/vfx_lanzables/01_04/"+id+".glb",estado)==OK)
	modelo=doc.generate_scene(estado)
	add_child(modelo)
	for n in modelo.find_children("*","AnimationPlayer",true,false):
		reproductor=n as AnimationPlayer
		for nombre in reproductor.get_animation_list():
			if nombre!="RESET": clip=nombre
	assert(reproductor!=null and clip!=&"", "El GLB debe incluir el clip de Blender")
	reproductor.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	reproductor.play(clip)
	for n in modelo.find_children("*","Node3D",true,false):
		if n.name=="Trayectoria": trayectoria=n as Node3D
	for nodo in modelo.find_children("*","MeshInstance3D",true,false):
		var mi: MeshInstance3D=nodo as MeshInstance3D
		var nombre: String=String(mi.name)
		if nombre.begins_with("Halo_Suave"):
			var halo := ShaderMaterial.new()
			halo.shader=preload("res://laboratorios/vfx_referencias/halo_luz_lanzable.gdshader")
			mi.material_override=halo
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif nombre.begins_with("Hielo_Cristal") or nombre.begins_with("Hielo_Esquirla"):
			var hielo: ShaderMaterial=HIELO_MALLAS.material("res://presentacion/vfx/toy/hielo_cristal.gdshader",{"opacidad":0.87,"brillo":0.75})
			mi.material_override=hielo
			hielo_materiales.append(hielo)
		elif nombre.begins_with("Hielo_Escarcha"):
			var esc := ShaderMaterial.new()
			esc.shader=preload("res://laboratorios/vfx_referencias/escarcha_lanzable.gdshader")
			esc.set_shader_parameter("ruido",load("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png"))
			mi.material_override=esc
		elif nombre.begins_with("Chispa_"):
			var m := StandardMaterial3D.new()
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color=Color("fff0ba") if nombre.contains("Relampago") or nombre.contains("Rama") else Color("e7bd58")
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=0.7
			mi.material_override=m
		elif nombre=="Fuego_Explosion" or nombre.begins_with("Fuego_Lengua"):
			var estallido:=ShaderMaterial.new()
			estallido.shader=preload("res://laboratorios/vfx_referencias/estallido_resina.gdshader")
			estallido.set_shader_parameter("ruido",load("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png"))
			mi.material_override=estallido
		elif nombre.begins_with("Fuego_Cola") or nombre=="Fuego_Bola" or nombre=="Fuego_Centro":
			mi.visible=false # La trayectoria de Blender lleva la bola del fuego ya existente.
	if id=="01_bulbo_luz":
		luz=OmniLight3D.new()
		luz.light_color=Color(1.0,0.8,0.42)
		luz.light_energy=1.8
		luz.omni_range=3.2
		luz.omni_attenuation=1.25
		trayectoria.add_child(luz)
	elif id=="02_bomba_resina":
		fuego=FUEGO.new()
		fuego.definir(FUEGO.Figura.BOLA,0.22,0.22,0.22,true)
		trayectoria.add_child(fuego)
		fuego.rotation.y=-PI/2
		fuego.set_process(false)
	elif id=="04_fruto_chispa":
		descarga=RAYO.crear_trazos("RelampagoSuave",40)
		add_child(descarga)
		var sm:ShaderMaterial=descarga.material_override as ShaderMaterial
		# El hilo de Blender conserva la lectura; el pase aditivo del rayo aporta su halo.
		var halo_rayo:ShaderMaterial=sm.next_pass as ShaderMaterial
		halo_rayo.set_shader_parameter("brillo",0.55)
		descarga.material_override=halo_rayo
	mostrar_tiempo(0)


func mostrar_tiempo(t: float) -> void:
	if reproductor==null:return
	reproductor.seek(minf(t,reproductor.get_animation(clip).length),true)
	reproductor.advance(0)
	if is_instance_valid(fuego): fuego.visible=t<0.75
	for mat in hielo_materiales:
		mat.set_shader_parameter("grieta",clampf((t-2.8)/0.35,0.0,1.0))
	if is_instance_valid(descarga):
		var segmentos:Array=[]
		if t>=0.75 and t<1.05:
			var pts:=PackedVector3Array()
			for k in 9:
				var x:float=0.0 if k==0 or k==8 else sin(k*4.2+floor(t*24)*0.24)*0.08
				pts.append(Vector3(x,0.09+(1-k/8.0)*1.2,0))
			var alfa:float=0.85*clampf((1.05-t)/0.12,0.0,1.0)
			RAYO.trazar(segmentos,pts,0.06,alfa,1.0,0.6,0.1)
		RAYO.volcar(descarga.multimesh,segmentos)
