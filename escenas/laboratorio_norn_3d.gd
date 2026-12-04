extends Node3D
## Banco A/B: misma geometría/luz/cámara; no ejecuta la simulación de Unity.
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Nube = preload("res://presentacion/elementos/norn/emision_vapor.gd")
const CASOS: Array[String] = ["agua","baba","veneno","hielo","residuo","vapor","toxico","fuego","salpicadura","nube_particulas","gota","burbuja"]
var indice: int = 0
var contenido: Node3D
var camara: Camera3D
var selector: OptionButton
var nota: Label
var angulo: float = 0.0

func _ready() -> void:
	var entorno := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode=Environment.BG_COLOR
	ambiente.background_color=Color("243544")
	ambiente.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color=Color.WHITE
	ambiente.ambient_light_energy=.55
	entorno.environment=ambiente
	add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees=Vector3(-50,-35,0)
	luz.shadow_enabled=true
	add_child(luz)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size=Vector2(30,30)
	suelo.mesh=plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("66736d")
	suelo.material_override=mat
	add_child(suelo)
	camara=Camera3D.new()
	camara.projection=Camera3D.PROJECTION_ORTHOGONAL
	camara.size=7.4
	add_child(camara)
	_colocar_camara()
	var ui := CanvasLayer.new()
	add_child(ui)
	var panel := PanelContainer.new()
	panel.position=Vector2(18,18)
	ui.add_child(panel)
	var columna := VBoxContainer.new()
	panel.add_child(columna)
	var titulo := Label.new()
	titulo.text="LABORATORIO · Norn adaptado a Godot"
	titulo.add_theme_font_size_override("font_size",24)
	columna.add_child(titulo)
	var fila := HBoxContainer.new()
	columna.add_child(fila)
	selector=OptionButton.new()
	for caso in CASOS: selector.add_item(caso.capitalize())
	selector.item_selected.connect(mostrar)
	fila.add_child(selector)
	var perspectiva := Button.new()
	perspectiva.text="Cambiar cámara"
	perspectiva.pressed.connect(func() -> void:
		camara.projection=Camera3D.PROJECTION_PERSPECTIVE if camara.projection==Camera3D.PROJECTION_ORTHOGONAL else Camera3D.PROJECTION_ORTHOGONAL)
	fila.add_child(perspectiva)
	for giro in [-1,1]:
		var boton := Button.new()
		boton.text="Girar ←" if giro<0 else "Girar →"
		boton.pressed.connect(func() -> void: angulo+=giro*.4;_colocar_camara())
		fila.add_child(boton)
	nota=Label.new()
	nota.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size.x=700
	columna.add_child(nota)
	mostrar(0)

func _colocar_camara() -> void:
	camara.position=Vector3(sin(angulo)*6.5,4.4,cos(angulo)*6.5)
	camara.look_at(Vector3(0,.65,0))

func mostrar(n: int) -> void:
	indice=n
	if is_instance_valid(selector): selector.select(n)
	if is_instance_valid(contenido): contenido.free()
	contenido=Node3D.new()
	add_child(contenido)
	var caso: String = CASOS[n]
	for lado in range(2):
		var pos := Vector3(-1.75 if lado==0 else 1.75,0,0)
		var etiqueta := Label3D.new()
		etiqueta.text="A · Base actual" if lado==0 else "B · Norn adaptado"
		etiqueta.font_size=40
		etiqueta.pixel_size=.007
		etiqueta.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.position=pos+Vector3(0,2.1,0)
		contenido.add_child(etiqueta)
		if caso in ["salpicadura","nube_particulas","gota","burbuja"]:
			var imagen := MeshInstance3D.new()
			var plano := QuadMesh.new()
			plano.size=Vector2(1.8,1.8)
			imagen.mesh=plano
			imagen.position=pos+Vector3(0,.95,0)
			imagen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if lado==1:
				imagen.material_override=Norn.impacto(caso)
				imagen.set_meta("atlas_norn",caso)
			else: imagen.material_override=Recursos.vapor()
			contenido.add_child(imagen)
			continue
		if caso in ["vapor","toxico"]:
			var nube := Nube.new()
			contenido.add_child(nube)
			nube.position=pos
			nube.permanente=true
			nube.preparar(1.7,caso=="toxico",lado==1)
			# Obstáculo idéntico: permite revisar el recorte de profundidad del gas.
			var pared := MeshInstance3D.new()
			var cubo := BoxMesh.new()
			cubo.size=Vector3(.32,1.3,1.3)
			pared.mesh=cubo
			pared.position=pos+Vector3(.48,.65,.25)
			contenido.add_child(pared)
			continue
		var mi := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius=.85
		esfera.height=.55 if caso in ["agua","baba","veneno"] else 1.7
		esfera.radial_segments=64
		esfera.rings=32
		mi.mesh=esfera
		mi.position=pos+Vector3(0,esfera.height*.5+.02,0)
		if caso=="fuego":
			mi.mesh=_malla_llama()
			mi.position=pos
		if lado==1:
			if caso in ["agua","baba","veneno"]: mi.material_override=Norn.liquido(caso)
			elif caso in ["hielo","residuo"]: mi.material_override=Norn.solido(caso=="residuo")
			else: mi.material_override=Norn.fuego()
		else:
			if caso in ["agua","baba","veneno"]:
				var m: ShaderMaterial = Recursos.liquido()
				if caso!="agua":
					m.set_shader_parameter("tono_a",Color(.14,.3,.05))
					m.set_shader_parameter("tono_b",Color(.4,.65,.15))
					m.set_shader_parameter("tono_c",Color(.7,.8,.35))
				mi.material_override=m
			else:
				var m := StandardMaterial3D.new()
				m.albedo_color=Color("a57d45") if caso=="residuo" else Color(.35,.8,.95)
				m.roughness=.92 if caso=="residuo" else .2
				if caso=="fuego": m.albedo_color=Color(1,.28,.015);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.material_override=m
		contenido.add_child(mi)
	nota.text="Izquierda: base actual. Derecha: fórmulas/valores Norn con iluminación Godot."
	if caso=="veneno": nota.text+="\nA usa el gel de prueba: no existe un material de veneno propio equivalente."
	if caso=="fuego": nota.text+="\nMalla de prueba común; A es color plano de control. B porta color y deformación, sin solver GPU ni LOD Norn."
	if caso in ["vapor","toxico"]: nota.text+="\nMismo campo inmóvil y tiempo en A/B; el detalle visual se anima. Gas A usa la base volumétrica."
	if caso in ["hielo","residuo"]: nota.text+="\nA es control StandardMaterial con paleta propia; misma geometría."
	if caso in ["salpicadura","nube_particulas","gota","burbuja"]: nota.text+="\nA muestra nuestra hoja de vapor como control; B muestra la textura original de impacto. No son efectos equivalentes."

func _process(_dt: float) -> void:
	if not is_instance_valid(contenido): return
	for hijo in contenido.get_children():
		if hijo.has_meta("atlas_norn"):
			var caso: String = hijo.get_meta("atlas_norn")
			var cantidad: int = 9 if caso=="salpicadura" else (4 if caso=="nube_particulas" else 1)
			hijo.material_override.set_shader_parameter("fotograma",int(Time.get_ticks_msec()/90)%cantidad)

func _malla_llama() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(10):
		for i in range(32):
			var fila: Array[Vector3] = []
			for par in [Vector2(i,y),Vector2(i+1,y),Vector2(i+1,y+1),Vector2(i,y+1)]:
				var altura: float = par.y/10.0
				var radio: float = .65*pow(1.0-altura,.65)+.005
				var ang: float = par.x/32.0*TAU
				fila.append(Vector3(cos(ang)*radio,altura*1.6,sin(ang)*radio))
			for j in [0,1,2,0,2,3]: st.add_vertex(fila[j])
	st.generate_normals()
	return st.commit()
