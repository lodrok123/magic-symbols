extends Node3D
## Banco aislado: reutiliza dibujo real del catálogo, sin registro ni guardado.
const Pieza = preload("res://objetos/material_puzle_3d.gd")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
const MaterialesBanco = preload("res://presentacion/elementos/control_proyecto.gd")
const Nube = preload("res://presentacion/elementos/norn/emision_vapor.gd")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const CASOS: Array[String] = ["agua_origen","agua_receptor","mezcla","aceite_separado","baba","tapon","escombro","vapor","hoja_vapor"]

class PiezaControlada extends Pieza:
	func _ready() -> void:
		dibujo=Node3D.new()
		add_child(dibujo)
		rotulo=Label3D.new()
		rotulo.visible=false
		add_child(rotulo)
		cambio.connect(_refrescar)
	func _actualizar_solidez() -> void: pass

var muestra: Node3D
var pieza: Node
var nube: Node3D
var mallas: Array[MeshInstance3D] = []
var materiales_a: Array[Material] = []
var materiales_b: Array[Material] = []
var indice: int = 0
var variante: int = 0
var carga: int = 1
var camara: Camera3D
var interfaz: CanvasLayer
var estado: Label
var selector: OptionButton
var midiendo: bool = false
var resultados: Array[Dictionary] = []
var angulo: float = 0.0
var entorno: Environment
var fuente_luz: DirectionalLight3D

func _ready() -> void:
	# El juego escala su interfaz; este banco necesita píxeles 1:1 para medir.
	get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_factor=1.0
	get_window().content_scale_size=Vector2i.ZERO
	entorno=Environment.new()
	entorno.background_mode=Environment.BG_COLOR
	entorno.background_color=Color("243544")
	entorno.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color=Color.WHITE
	entorno.ambient_light_energy=.55
	var mundo := WorldEnvironment.new()
	mundo.environment=entorno
	add_child(mundo)
	fuente_luz=DirectionalLight3D.new()
	fuente_luz.rotation_degrees=Vector3(-50,-35,0)
	fuente_luz.shadow_enabled=true
	add_child(fuente_luz)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size=Vector2(30,30)
	suelo.mesh=plano
	var gris := StandardMaterial3D.new()
	gris.albedo_color=Color("68756d")
	suelo.material_override=gris
	add_child(suelo)
	camara=Camera3D.new()
	camara.projection=Camera3D.PROJECTION_ORTHOGONAL
	add_child(camara)
	_ui()
	mostrar(0)
	if RenderingServer.has_method("viewport_set_measure_render_time"):
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)

func _ui() -> void:
	interfaz=CanvasLayer.new()
	add_child(interfaz)
	var panel := PanelContainer.new()
	panel.position=Vector2(18,18)
	interfaz.add_child(panel)
	var columna := VBoxContainer.new()
	panel.add_child(columna)
	var titulo := Label.new()
	titulo.text="PRUEBA CONTROLADA · recursos del juego"
	titulo.add_theme_font_size_override("font_size",24)
	columna.add_child(titulo)
	var fila := HBoxContainer.new()
	columna.add_child(fila)
	selector=OptionButton.new()
	for caso in CASOS: selector.add_item(caso.replace("_"," ").capitalize())
	selector.item_selected.connect(func(n: int) -> void: if not midiendo: mostrar(n))
	fila.add_child(selector)
	for lado in range(2):
		var boton := Button.new()
		boton.text="A · Actual" if lado==0 else "B · Propuesta propia"
		boton.pressed.connect(func() -> void: if not midiendo: aplicar(lado))
		fila.add_child(boton)
	var carga_ui := OptionButton.new()
	carga_ui.add_item("1 muestra")
	carga_ui.add_item("9 copias visuales")
	carga_ui.item_selected.connect(func(n: int) -> void:
		if not midiendo: carga=1 if n==0 else 9;mostrar(indice))
	fila.add_child(carga_ui)
	var medir := Button.new()
	medir.text="Medir caso A/B"
	medir.pressed.connect(func() -> void: if not midiendo: medir_caso())
	fila.add_child(medir)
	estado=Label.new()
	estado.custom_minimum_size.x=900
	columna.add_child(estado)

func mostrar(n: int) -> void:
	indice=n
	selector.select(n)
	if is_instance_valid(muestra): muestra.free()
	mallas.clear();materiales_a.clear();materiales_b.clear()
	pieza=null;nube=null
	muestra=Node3D.new()
	add_child(muestra)
	var caso: String = CASOS[n]
	if caso=="vapor":
		nube=Nube.new()
		muestra.add_child(nube)
		nube.permanente=true
		nube.preparar(1.0,false,false)
		nube.set_process(false)
		nube.visual.material.set_shader_parameter("reloj",1.25)
		var mat: ShaderMaterial = MaterialesBanco.gas()
		mat.set_shader_parameter("densidad",nube.visual.textura)
		mat.set_shader_parameter("mezcla",1.0)
		_registrar(nube.visual,nube.visual.material,mat)
		var pared := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size=Vector3(.2,.8,.9)
		pared.mesh=caja
		pared.position=Vector3(.25,.4,.15)
		muestra.add_child(pared)
	elif caso=="hoja_vapor":
		var mi := MeshInstance3D.new()
		var plano := QuadMesh.new()
		plano.size=Vector2(1.7,1.7)
		mi.mesh=plano
		mi.position.y=.95
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		muestra.add_child(mi)
		_registrar(mi,MaterialesBanco.congelar(Recursos.vapor(Recursos.HOJA,1.0,true)),MaterialesBanco.hoja())
	else:
		pieza=PiezaControlada.new()
		pieza.modo="condensacion" if caso.begins_with("agua") else ("capas" if caso in ["mezcla","aceite_separado"] else "baba")
		muestra.add_child(pieza)
		pieza.inventario.agua=6 if caso=="agua_origen" else (2 if caso=="agua_receptor" else 0)
		pieza.inventario.capacidad=4
		pieza.inventario.condensada=4 if caso=="agua_receptor" else 0
		pieza.inventario.baba=4 if caso=="baba" else 0
		pieza.inventario.solido=3 if caso=="tapon" else 0
		pieza.inventario.escombro=3 if caso=="escombro" else 0
		pieza.inventario.vapor=1 if caso in ["tapon","escombro"] else 0
		if pieza.modo=="capas":
			pieza.liquidos.anadir("agua",1)
			pieza.liquidos.anadir("salmuera",1)
			if caso=="mezcla": pieza.liquidos.anadir("aceite",1)
			else: pieza.recogidos.anadir("aceite",1)
		var anterior: int = Norn.forzado
		Norn.forzado=0
		pieza._refrescar()
		Norn.forzado=anterior
		for mi in pieza.dibujo.find_children("*","MeshInstance3D",true,false):
			var base: Material = mi.material_override
			if base is ShaderMaterial:
				_registrar(mi,MaterialesBanco.congelar(base),MaterialesBanco.liquido(base))
			elif base is StandardMaterial3D:
				if mi.mesh is CylinderMesh: _registrar(mi,base,MaterialesBanco.liquido(base))
				else:
					var color: Color = base.albedo_color
					if base.vertex_color_use_as_albedo:
						var colores: PackedColorArray = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
						if not colores.is_empty(): color=colores[0]
					_registrar(mi,base,MaterialesBanco.solido(color))
	# Etiquetas fuera de la imagen: el contenido es la única variable a comparar.
	for label in muestra.find_children("*","Label3D",true,false): label.visible=false
	if carga==9: _repetir()
	_colocar_camara()
	aplicar(variante)

func _registrar(mi: MeshInstance3D, a: Material, b: Material) -> void:
	mallas.append(mi);materiales_a.append(a);materiales_b.append(b)

func _repetir() -> void:
	var originales: Array[MeshInstance3D] = []
	for mi in muestra.find_children("*","MeshInstance3D",true,false): originales.append(mi)
	for z in range(-1,2):
		for x in range(-1,2):
			if x==0 and z==0: continue
			for original in originales:
				var copia := MeshInstance3D.new()
				copia.mesh=original.mesh
				copia.material_override=original.material_override
				copia.cast_shadow=original.cast_shadow
				muestra.add_child(copia)
				copia.global_transform=original.global_transform
				copia.position+=Vector3(x*2.4,0,z*2.4)
				var i: int = mallas.find(original)
				if i>=0: _registrar(copia,materiales_a[i],materiales_b[i])

func aplicar(lado: int) -> void:
	variante=lado
	for i in range(mallas.size()): mallas[i].material_override=materiales_a[i] if lado==0 else materiales_b[i]
	estado.text=("A · Base actual" if lado==0 else "B · Fórmulas adaptadas con paleta propia")+" · F8 alterna\nMisma cámara, mallas, cantidades y reloj visual 1.25 s. Sin texturas de Norn.\nLa medición oculta esta interfaz y usa orden A–B–B–A; no incluye jugabilidad."

func _colocar_camara() -> void:
	camara.size=3.0 if carga==1 else 10.0
	camara.position=Vector3(1.8,3.8,4.0)*(1.0 if carga==1 else 2.5)
	camara.look_at(Vector3(0,.45,0))

func _unhandled_input(evento: InputEvent) -> void:
	if not midiendo and evento is InputEventKey and evento.pressed and evento.keycode==KEY_F8:
		aplicar(1-variante)
		get_viewport().set_input_as_handled()

func inventario() -> Dictionary:
	if is_instance_valid(pieza): return pieza.a_dic().duplicate(true)
	if is_instance_valid(nube): return {"concentracion":Array(nube.campo.concentracion),"tam":str(nube.campo.tam)}
	return {"hoja":Recursos.HOJA.resource_path,"cuadro":8}

func huella_geometria() -> String:
	var lista: Array = []
	for mi in muestra.find_children("*","MeshInstance3D",true,false):
		lista.append([mi.mesh.get_instance_id(),str(mi.global_transform)])
	return JSON.stringify(lista).sha256_text()

func recursos_usados() -> Dictionary:
	var texturas: Array[String] = []
	var codigos: Array[String] = []
	var modelos: Array[String] = []
	var externos: bool = false
	for mi in muestra.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh.resource_path.is_empty() and not modelos.has(mi.mesh.resource_path): modelos.append(mi.mesh.resource_path)
	var todos: Array[Material] = materiales_a.duplicate()
	todos.append_array(materiales_b)
	for mi in muestra.find_children("*","MeshInstance3D",true,false):
		for i in range(mi.mesh.get_surface_count()):
			var material: Material = mi.get_active_material(i)
			if material!=null and not todos.has(material): todos.append(material)
	for mat in todos:
		var candidatas: Array[Texture] = []
		if mat is ShaderMaterial:
			var codigo: String = mat.shader.code.sha256_text()
			if not codigos.has(codigo): codigos.append(codigo)
			for uniforme in mat.shader.get_shader_uniform_list():
				var valor: Variant = mat.get_shader_parameter(uniforme.name)
				if valor is Texture: candidatas.append(valor)
		elif mat is StandardMaterial3D:
			for slot in [BaseMaterial3D.TEXTURE_ALBEDO,BaseMaterial3D.TEXTURE_NORMAL,BaseMaterial3D.TEXTURE_ROUGHNESS,BaseMaterial3D.TEXTURE_METALLIC]:
				var tex: Texture2D = mat.get_texture(slot)
				if tex!=null: candidatas.append(tex)
		for tex in candidatas:
			var ruta: String = tex.resource_path if not tex.resource_path.is_empty() else "generada:"+tex.get_class()
			if not texturas.has(ruta): texturas.append(ruta)
			externos=externos or ruta.begins_with("res://referencias/") or ruta.begins_with("res://output/referencias/")
	return {"texturas":texturas,"modelos":modelos,"sha256_shaders":codigos,"recursos_externos_norn":externos}

func percentil(datos: Array[float], p: float) -> float:
	if datos.is_empty(): return -1
	var orden: Array[float] = datos.duplicate()
	orden.sort()
	return orden[clampi(ceili(p*orden.size())-1,0,orden.size()-1)]

func medir_caso(calentamiento: int = 120, muestras: int = 240) -> Dictionary:
	if midiendo: return {}
	midiendo=true
	var inicio_estado: Dictionary = inventario()
	var inicio_geometria: String = huella_geometria()
	var resolucion_real: Vector2i = get_viewport().get_texture().get_image().get_size()
	var anterior: int = variante
	var vsync: int = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	interfaz.visible=false
	var vueltas: Array[Dictionary] = []
	for lado in [0,1,1,0]:
		aplicar(lado)
		var inicio_calentamiento: int = Time.get_ticks_msec()
		for i in range(calentamiento): await get_tree().process_frame
		while Time.get_ticks_msec()-inicio_calentamiento<300: await get_tree().process_frame
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		var pared: Array[float] = []
		var llamadas: Array[float] = []
		var anterior_us: int = Time.get_ticks_usec()
		for i in range(muestras):
			await get_tree().process_frame
			var ahora: int = Time.get_ticks_usec()
			pared.append((ahora-anterior_us)/1000.0)
			anterior_us=ahora
			if RenderingServer.has_method("viewport_get_measured_render_time_cpu"):
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()))
				var tiempo_gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
				if tiempo_gpu>0: gpu.append(tiempo_gpu)
			llamadas.append(float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		vueltas.append({"variante":"A" if lado==0 else "B","cpu_ms_p50":percentil(cpu,.5),"cpu_ms_p95":percentil(cpu,.95),"gpu_ms_p50":percentil(gpu,.5),"gpu_ms_p95":percentil(gpu,.95),"intervalo_ms_p50":percentil(pared,.5),"intervalo_ms_p95":percentil(pared,.95),"llamadas_p50":percentil(llamadas,.5)})
	var resultado: Dictionary = {"caso":CASOS[indice],"carga_visual":carga,"resolucion_logica":str(get_viewport().get_visible_rect().size),"resolucion_render":str(resolucion_real),"resolucion_coherente":Vector2(resolucion_real)==get_viewport().get_visible_rect().size and Vector2(resolucion_real)==get_viewport().get_texture().get_size(),"reloj_visual":1.25,"calentamiento_por_vuelta":calentamiento,"calentamiento_minimo_ms":300,"muestras_por_vuelta":muestras,"orden":"ABBA","vueltas":vueltas,"estado_intacto":inventario()==inicio_estado,"geometria_intacta":huella_geometria()==inicio_geometria,"cpu":"viewport_render_ms","gpu":"viewport_render_ms; -1 indica dato no disponible","intervalo":"intervalo de proceso completo, no tiempo GPU"}
	resultados.append(resultado)
	resultado["recursos"]=recursos_usados()
	DisplayServer.window_set_vsync_mode(vsync)
	interfaz.visible=true
	aplicar(anterior)
	estado.text+="\nMedición terminada. Estado y geometría intactos: "+str(resultado.estado_intacto and resultado.geometria_intacta)
	var carpeta: String = "res://output/control_materiales_proyecto_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	var archivo := FileAccess.open(carpeta+"/medicion_interactiva.json",FileAccess.WRITE)
	archivo.store_string(JSON.stringify(resultados,"\t"))
	midiendo=false
	return resultado
