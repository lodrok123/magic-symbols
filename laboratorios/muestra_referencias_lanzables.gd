extends "res://laboratorios/muestra_lanzables.gd"
## Revisión a partir de los cuatro vídeos de Pablo. Solo presentación.
const HUMO_TOY = preload("res://presentacion/vfx/toy/humo_toy.gd")
const IDS_REF: Array[String] = ["humo", "veneno_bola", "veneno_chaman", "raices_blender"]
const NOMBRES_REF: Array[String] = ["Humo · sistema de vapor existente", "Veneno · proyectil e impacto", "Chamán · explosión desde un punto", "Raíces · crecimiento desde Blender"]
const NOTAS_REF: Array[String] = ["Bocanadas, expansión y erosión del vapor del juego", "Núcleo, estela, salpicadura y gas bajo", "Golpe radial, bocanadas y restos tóxicos", "Avance por el suelo, enroscado y retirada"]
var variante: String
var humo: HumoRegla
var nube: NubeVenenoVfx
var suelo_veneno: MeshInstance3D
var mat_veneno: ShaderMaterial
var raices: Node3D
var animaciones: Array[Animation] = []
var tiempo_anterior: float = -1
var disparado: bool = false
var atomos: MultiMeshInstance3D
var chispa: MeshInstance3D


func preparar_referencia(tipo: String) -> void:
	variante = tipo
	preparar_base("tarro_baba" if tipo.begins_with("veneno") else "ovillo_raices")
	vuelo.material_override = material(Color("8fdf2c"), 1.1)
	if tipo == "raices_blender":
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		var error: Error = doc.append_from_file("res://arte/vfx_lanzables/raices_atrapar.glb", estado)
		assert(error == OK, "No se pudo cargar el GLB de raíces")
		raices = doc.generate_scene(estado)
		add_child(raices)
		for n in raices.find_children("*", "AnimationPlayer", true, false):
			var ap: AnimationPlayer = n as AnimationPlayer
			ap.active = false
			for nombre in ap.get_animation_list():
				if nombre != "RESET": animaciones.append(ap.get_animation(nombre))
		assert(animaciones.size() == 4, "Deben importarse las cuatro animaciones de raíz")
		var objetivo := bola(Vector3(0.5, 0.6, 0), Vector3(0.48, 0.7, 0.48), Color("a5a49a"))
		objetivo.mesh = CapsuleMesh.new()
		particulas(18, Color("a6b746"), "hoja")
	else:
		atomos = HUMO_TOY.crear_mm("Estela", 18, {"claro":Color("8ccf35"), "sombra":Color("264a1c"), "viejo":Color("3c6727"), "opacidad":0.5})
		add_child(atomos)
		if tipo.begins_with("veneno"):
			mat_veneno = ShaderMaterial.new()
			mat_veneno.shader = preload("res://laboratorios/vfx_referencias/veneno_suelo.gdshader")
			var plano := QuadMesh.new()
			plano.size = Vector2(3.8, 3.8)
			suelo_veneno = malla(plano, Vector3(0, 0.025, 0), Vector3.ONE, Color.WHITE)
			suelo_veneno.rotation.x = -PI / 2
			suelo_veneno.material_override = mat_veneno
			particulas(30, Color("b5ef35"), "gota")
			if tipo == "veneno_chaman":
				for j in 12:
					var a: float = j * TAU / 12
					var n := lengua_veneno(a, j)
					registrar(n, "llama", float(j))
			chispa = bola(Vector3(0,0.18,0),Vector3(0.4,0.15,0.4),Color("c4f967"),1.6)
			registrar(chispa,"flash")
	mostrar_tiempo(0)


func lengua_veneno(angulo: float, semilla: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puntos: Array[Vector3] = []
	for i in 13:
		var u: float = i / 12.0
		var a: float = angulo + sin(u * 3 + semilla) * u * 0.35
		var radio: float = 0.3 + u * (1.0 + (semilla % 3) * 0.17)
		var centro := Vector3(sin(a)*radio,0.06+sin(u*PI)*0.65+u*0.13,cos(a)*radio)
		var ancho: float = 0.18 * pow(1-u,0.7) + 0.005
		var lateral := Vector3(cos(a),0,-sin(a))*ancho
		puntos.append(centro-lateral)
		puntos.append(centro+lateral)
	for i in 12:
		for idx in [i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2]: st.add_vertex(puntos[idx])
	st.generate_normals()
	var n := malla(st.commit(),Vector3.ZERO,Vector3.ONE,Color("91d52e"),0.35)
	(n.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return n


func nuevo_ciclo() -> void:
	if is_instance_valid(humo):
		remove_child(humo)
		humo.free()
	if is_instance_valid(nube):
		remove_child(nube)
		nube.free()
	humo = null
	nube = null
	disparado = false


func emitir_impacto() -> void:
	disparado = true
	if variante == "raices_blender": return
	humo = HumoRegla.crear(HumoRegla.Materia.VAPOR, self, Vector3.ZERO, {"n":48,"vida":2.6,"tam_ini":0.22,"tam_fin":1.1,"flota":0.25,"sube":0.15})
	assert(humo != null)
	humo.set_process(false)
	for mi in humo.find_children("*", "MultiMeshInstance3D", true, false):
		var sm: ShaderMaterial = mi.material_override.duplicate() as ShaderMaterial
		if variante.begins_with("veneno"):
			sm.set_shader_parameter("color_claro", Color("79bd40"))
			sm.set_shader_parameter("color_sombra", Color("275943"))
			sm.set_shader_parameter("color_hollin", Color("79bd40"))
			sm.set_shader_parameter("color_hollin_sombra", Color("275943"))
			sm.set_shader_parameter("color_viejo", Color("477331"))
			sm.set_shader_parameter("opacidad", 0.62)
		else:
			sm.set_shader_parameter("color_claro", Color("bac5c8"))
			sm.set_shader_parameter("color_sombra", Color("71808f"))
			sm.set_shader_parameter("color_hollin", Color("bac5c8"))
			sm.set_shader_parameter("color_hollin_sombra", Color("71808f"))
			sm.set_shader_parameter("color_viejo", Color("78818d"))
		mi.material_override = sm
	var cantidad: int = 36 if variante == "humo" else 25
	for j in cantidad:
		var a: float = j * 2.39996
		var r: float = 0.15 + (j % 5) * 0.065
		var fuerza: float = 1.4 if variante == "veneno_chaman" else 0.6
		humo.soltar(Vector3(sin(a)*r, 0.12+(j%3)*0.07, cos(a)*r), Vector3(sin(a)*fuerza, 0.3+(j%4)*0.2, cos(a)*fuerza), 0.6, 1.0, 1.0, 1.0)
	if variante.begins_with("veneno"):
		nube = NubeVenenoVfx.new()
		add_child(nube)
		nube.montar(1.35)


func mostrar_tiempo(t: float) -> void:
	if vuelo == null: return
	if t < tiempo_anterior or tiempo_anterior < 0: nuevo_ciclo()
	var anterior: float = tiempo_anterior if tiempo_anterior >= 0 and t >= tiempo_anterior else 0
	tiempo_anterior = t
	var edad: float = t - 0.8
	# Conserva la curva común de gotas y motas, pero no usa los efectos de juego.
	super.mostrar_tiempo(t)
	vuelo.visible = variante == "veneno_bola" and t < 0.8
	if variante == "raices_blender":
		for anim in animaciones:
			var pos: float = maxf(0, t-0.4)
			for i in anim.get_track_count():
				if anim.track_get_type(i) != Animation.TYPE_BLEND_SHAPE: continue
				var ruta: NodePath = anim.track_get_path(i)
				var nodo: MeshInstance3D = raices.get_node_or_null(NodePath(ruta.get_concatenated_names())) as MeshInstance3D
				if nodo == null: continue
				var nombre: String = String(ruta.get_subname(0)).trim_prefix("blend_shapes/")
				var idx: int = nodo.find_blend_shape_by_name(nombre)
				if idx >= 0: nodo.set_blend_shape_value(idx, anim.blend_shape_track_interpolate(i, pos))
		return
	if is_instance_valid(atomos):
		for j in 18:
			var tt: float = t - j * 0.025
			if variante != "veneno_bola" or tt < 0 or tt > 0.8:
				HUMO_TOY.ocultar(atomos.multimesh, j)
				continue
			var u: float = tt / 0.8
			var p := Vector3(-1.8*(1-u),0.15+4*0.8*u*(1-u),0.6*(1-u))
			var tam: float = 0.24 + j * 0.016
			HUMO_TOY.poner(atomos.multimesh,j,p,tam,tam,0,j/22.0,j/18.0,0.45)
	if vuelo.visible:
		var u: float = t / 0.8
		vuelo.position = Vector3(-1.8*(1-u),0.15+4*0.8*u*(1-u),0.6*(1-u))
	if edad >= 0 and not disparado: emitir_impacto()
	if is_instance_valid(suelo_veneno):
		suelo_veneno.visible = edad >= 0
		mat_veneno.set_shader_parameter("edad", maxf(0, edad))
	if edad >= 0:
		var dt: float = t - maxf(0.8, anterior)
		while dt > 0.00001:
			var paso: float = minf(dt, 1.0/60.0)
			if is_instance_valid(humo): humo.avanzar(paso)
			if is_instance_valid(nube): nube.avanzar(paso,Vector3.ZERO,edad,maxf(0,5-edad),5,false,false)
			dt -= paso
