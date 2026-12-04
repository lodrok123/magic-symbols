extends Node3D
## Ensayo aislado del acabado de IWS, escrito con recursos propios. A/B sólo
## cambia presentación. Una simulación, una luz y los mismos objetos en ambos.
const Modelo = preload("res://laboratorios/agua_efecto_referencia/modelo.gd")
const Flotante = preload("res://laboratorios/agua_efecto_referencia/flotador.gd")
const Espuma = preload("res://laboratorios/agua_efecto_referencia/espuma.gd")
const Base = preload("res://presentacion/elementos/base_elementos.gd")
const SH = preload("res://laboratorios/agua_efecto_referencia/superficie.gdshader")
const LADO: float = 0.8
const CENTRO = Vector3(4,0,4)
const TIPOS: Array[String] = ["Azul", "Clara", "Turbia"]
@export var tam_normal: int = 256
var sim: AguaSim3D
var modelo = Modelo.new()
var actual: AguaRender3D
var superficie: MeshInstance3D
var material: ShaderMaterial
var ondas: AguaOndas3D
var espuma: Node
var camara: Camera3D
var sol: DirectionalLight3D
var entorno: WorldEnvironment
var objetos: Array[RigidBody3D] = []
var modo: int = 1
var perfil: int = 0
var pausado: bool = false
var micro: bool = true
var reflejos: bool = true
var con_espuma: bool = true
var con_causticas: bool = true
var listo: bool = false
var tiempo: float = 0.0
var azimut: float = -PI/2.0
var elevacion: float = 0.68
var distancia: float = 10.1
var camara_juego: bool = false
var luz_juego: bool = false
var _estado: Label
var _detalle: Label
var _rotando: bool = false
var _rugosidad: HSlider
var _intensidad: HSlider
var _acciones: Dictionary = {}
var _tiempo_refresco: float = 0.0
static var _normales: Dictionary = {}

func _ready() -> void:
	_montar_entorno()
	_montar_piscina()
	_montar_ui()
	_iniciar.call_deferred()

func _montar_entorno() -> void:
	camara=Camera3D.new()
	camara.fov=57.0
	camara.near=0.08
	add_child(camara)
	camara.make_current()
	_colocar_camara()
	sol=DirectionalLight3D.new()
	sol.rotation_degrees=Vector3(-52,90,0)
	sol.light_energy=1.25
	sol.shadow_enabled=true
	sol.shadow_opacity=0.58
	sol.directional_shadow_max_distance=35.0
	add_child(sol)
	entorno=WorldEnvironment.new()
	var env:=Environment.new()
	var cielo:=Sky.new()
	var atmosfera:=ProceduralSkyMaterial.new()
	atmosfera.sky_top_color=Color(0.23,0.42,0.62)
	atmosfera.sky_horizon_color=Color(0.74,0.8,0.83)
	atmosfera.ground_horizon_color=Color(0.66,0.7,0.72)
	atmosfera.ground_bottom_color=Color(0.22,0.25,0.27)
	cielo.sky_material=atmosfera
	env.sky=cielo
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy=0.8
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.0
	env.ssr_enabled=true
	env.ssao_enabled=true
	env.ssao_radius=0.7
	env.ssao_intensity=0.8
	env.glow_enabled=true
	env.glow_intensity=0.35
	env.glow_hdr_threshold=1.3
	entorno.environment=env
	add_child(entorno)

func _montar_piscina() -> void:
	var sh:=Shader.new()
	sh.code="shader_type spatial; varying vec3 p; varying vec3 n; void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;n=MODEL_NORMAL_MATRIX*NORMAL;} void fragment(){vec3 a=abs(n);vec2 uv= a.y>0.6?p.xz:(a.x>0.6?p.zy:p.xy);float c=mod(floor(uv.x*2.0)+floor(uv.y*2.0),2.0);ALBEDO=mix(vec3(0.22,0.24,0.25),vec3(0.31,0.33,0.34),c);ROUGHNESS=0.86;}"
	var suelo:=ShaderMaterial.new()
	suelo.shader=sh
	_caja(Vector3(4,-1.7,4),Vector3(10,0.2,10),suelo,true)
	for x in [0.4,7.6]: _caja(Vector3(x,-0.65,4),Vector3(0.8,1.9,8),suelo,true)
	for z in [0.4,7.6]: _caja(Vector3(4,-0.65,z),Vector3(6.4,1.9,0.8),suelo,true)
	var piedra:=StandardMaterial3D.new()
	piedra.albedo_color=Color(0.43,0.43,0.4)
	piedra.roughness=0.88
	_caja(Vector3(5.3,-1.15,4.7),Vector3(0.9,0.65,0.8),piedra,true)
	_caja(Vector3(5.7,-0.65,5.7),Vector3(0.42,2,0.42),piedra,true)

func _caja(pos: Vector3,tam: Vector3,mat: Material,fisica: bool) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=tam
	m.mesh=b
	m.material_override=mat
	m.position=pos
	add_child(m)
	if fisica:
		var cuerpo:=StaticBody3D.new()
		var col:=CollisionShape3D.new()
		var forma:=BoxShape3D.new()
		forma.size=tam
		col.shape=forma
		cuerpo.add_child(col)
		m.add_child(cuerpo)
	return m

func _iniciar() -> void:
	sim=AguaSim3D.new()
	sim.configurar(10,10,3,LADO,func(_c):return -1.6,func(c):return c.x==0 or c.y==0 or c.x==9 or c.y==9)
	for z in range(1,9):
		for x in range(1,9): sim.llenar_casilla(Vector2i(x,z),0.0)
	sim.vaso_estable(Vector2i(4,4),true)
	sim.reiniciar_balance()
	actual=Base.crear_agua()
	actual.bajada_lamina=0.0
	actual.agua_filtro=true
	actual.agua_refraccion=true
	add_child(actual)
	actual.enlazar(sim)
	# A usa el material del juego y, si está disponible, el mismo mapa de
	# normales de ruinas. Nunca se le inyecta el mapa nuevo del ensayo.
	var clave:=str(tam_normal)
	if not _normales.has(clave): _normales[clave]=[Modelo.crear_normal(7541,tam_normal),Modelo.crear_normal(3197,tam_normal)]
	var normales: Array=_normales[clave]
	var ruta_normal:String="res://arte/lostcave/_fuente/texturas/T_Water_01_N.png"
	if FileAccess.file_exists(ruta_normal):
		var imagen_actual:Image=Image.load_from_file(ruta_normal)
		if imagen_actual!=null and not imagen_actual.is_empty():
			if imagen_actual.get_width()>1024:imagen_actual.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
			imagen_actual.generate_mipmaps(true)
			actual.ajustar("normal_detalle",ImageTexture.create_from_image(imagen_actual))
			actual.ajustar("normal_detalle_fuerza",0.35)
			actual.ajustar("normal_detalle_tam",2.6)
	material=ShaderMaterial.new()
	material.shader=SH
	material.set_shader_parameter("micro_a",normales[0])
	material.set_shader_parameter("micro_b",normales[1])
	material.set_shader_parameter("olas",Modelo.OLAS)
	superficie=MeshInstance3D.new()
	var plano:=PlaneMesh.new()
	plano.size=Vector2(6.4,6.4)
	plano.subdivide_width=96
	plano.subdivide_depth=96
	superficie.mesh=plano
	superficie.position=Vector3(4,0,4)
	superficie.material_override=material
	superficie.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(superficie)
	var objetivo:=Node3D.new()
	objetivo.position=CENTRO
	add_child(objetivo)
	ondas=AguaOndas3D.new()
	ondas.tam=192
	ondas.lado=10.0
	ondas.objetivo=objetivo
	ondas.velocidad2=0.22
	ondas.amortiguacion=0.986
	add_child(ondas)
	ondas.conectar(actual)
	espuma=Espuma.new()
	add_child(espuma)
	listo=true
	cambiar_perfil(0)
	cambiar_modo(1)
	reiniciar_objetos()
	_sincronizar()

func _process(delta: float) -> void:
	if not listo:return
	if not pausado:
		tiempo+=delta
		modelo.tiempo=tiempo
		sim.paso(delta)
	_sincronizar()
	_tiempo_refresco+=delta
	if _tiempo_refresco>0.25:
		_tiempo_refresco=0.0
		_actualizar_estado()
		_detalle.text="Clic: onda · Arrastrar con botón derecho: girar · Rueda: zoom · TAB: A/B · Espacio: pausa\nM: microdetalle · O: olas · R: reiniciar objetos · Esc: salir"

func _sincronizar() -> void:
	material.set_shader_parameter("reloj",tiempo)
	material.set_shader_parameter("ondas",ondas.textura())
	var origen:=ondas.origen()
	material.set_shader_parameter("zona_ondas",Vector4(origen.x,origen.y,ondas.lado,ondas.lado))
	material.set_shader_parameter("espuma_campo",espuma.textura())
	material.set_shader_parameter("nivel",sim.superficie_en(CENTRO))

func cambiar_modo(nuevo: int) -> void:
	modo=clampi(nuevo,0,1)
	if actual!=null: actual.visible=modo==0
	if superficie!=null: superficie.visible=modo==1
	_actualizar_estado()

func cambiar_perfil(nuevo: int) -> void:
	perfil=clampi(nuevo,0,2)
	if material==null:return
	var p: Dictionary=Modelo.perfil(perfil)
	material.set_shader_parameter("absorcion",p.absorcion)
	material.set_shader_parameter("tinte",p.tinte)
	material.set_shader_parameter("turbidez",p.turbidez)
	material.set_shader_parameter("rugosidad",p.rugosidad)
	material.set_shader_parameter("micro_fuerza",p.micro if micro else 0.0)
	_rugosidad.set_value_no_signal(p.rugosidad)
	_intensidad.set_value_no_signal(p.micro)
	_actualizar_estado()

func poner_micro(si: bool) -> void:
	micro=si
	if material!=null:material.set_shader_parameter("micro_fuerza",_intensidad.value if si else 0.0)
	if _acciones.has("Microdetalle"): _acciones["Microdetalle"].set_pressed_no_signal(si)

func poner_olas(si: bool) -> void:
	modelo.olas=si
	if material!=null:material.set_shader_parameter("olas_fuerza",1.0 if si else 0.0)
	if _acciones.has("Olas"): _acciones["Olas"].set_pressed_no_signal(si)

func poner_pausa(si: bool) -> void:
	pausado=si
	if ondas!=null:ondas.set_process(not si)
	if espuma!=null:espuma.activa=not si
	for o in objetos:
		if is_instance_valid(o):
			o.set_physics_process(not si)
			o.freeze=si
	if _acciones.has("Pausa"): _acciones["Pausa"].set_pressed_no_signal(si)
	_actualizar_estado()

func _actualizar_estado() -> void:
	if _estado!=null and sim!=null:
		_estado.text="%s  ·  %s  ·  %.3f u³  ·  %s" % ["B · EFECTO" if modo==1 else "A · ACTUAL",TIPOS[perfil],sim.volumen_total(),"Pausado" if pausado else "En marcha"]

func impacto(p: Vector3 = Vector3(4.0,0.0,4.0)) -> void:
	if not listo or pausado:return
	ondas.impulso(p,0.075,0.35)
	espuma.impacto(Vector2(p.x,p.z)/8.0,0.5,0.035)

func crear_objeto(tipo: String,pos: Vector3) -> RigidBody3D:
	if objetos.size()>=16:return null
	var f=Flotante.new()
	f.modelo=modelo
	f.agua=sim
	f.vaiven=0.0
	f.reacciona_ondas=0.45
	if tipo=="piedra":
		f.densidad=2.6
		f.tamano=Vector3(0.52,0.48,0.52)
		f.color=Color(0.32,0.34,0.35)
	elif tipo=="tronco":
		f.densidad=0.65
		f.tamano=Vector3(1.7,0.4,0.4)
		f.color=Color(0.42,0.24,0.09)
	else:
		f.densidad=0.45
		f.tamano=Vector3(0.8,0.8,0.8)
		f.color=Color(0.77,0.49,0.16)
	f.position=pos
	add_child(f)
	objetos.append(f)
	return f

func reiniciar_objetos() -> void:
	for o in objetos:
		if is_instance_valid(o):o.queue_free()
	objetos.clear()
	if listo:
		crear_objeto("caja",Vector3(3.0,1.5,3.4))
		crear_objeto("tronco",Vector3(4.7,1.1,2.7))
		crear_objeto("piedra",Vector3(4.3,1.8,5.0))
		poner_pausa(pausado)

func _colocar_camara() -> void:
	camara.projection=Camera3D.PROJECTION_ORTHOGONAL if camara_juego else Camera3D.PROJECTION_PERSPECTIVE
	camara.size=12.5
	camara.v_offset=0.8 if camara_juego else 0.0
	var e:float=PI/3.0 if camara_juego else elevacion
	var direccion:=Vector3(sin(azimut)*cos(e),sin(e),cos(azimut)*cos(e))
	camara.look_at_from_position(CENTRO+direccion*distancia,CENTRO+Vector3(0,0.15,0))

func cambiar_luz() -> void:
	luz_juego=not luz_juego
	sol.rotation_degrees=Vector3(-55,-30,0) if luz_juego else Vector3(-52,90,0)
	sol.light_energy=1.0 if luz_juego else 1.25
	entorno.environment.glow_enabled=not luz_juego

func _input(event:InputEvent) -> void:
	# TAB y Espacio no deben cambiar el foco o activar el último botón de la
	# interfaz. Se resuelven antes de GUI y se consumen explícitamente.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
		_rotando=false
	if not(event is InputEventKey) or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:get_tree().quit()
		KEY_TAB:cambiar_modo(1-modo)
		KEY_SPACE:poner_pausa(not pausado)
		KEY_M:poner_micro(not micro)
		KEY_O:poner_olas(not modelo.olas)
		KEY_R:reiniciar_objetos()
		_:return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:_rotando=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distancia=clampf(distancia+(-0.65 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.65),6.5,17)
			_colocar_camara()
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and listo:
			var origen:=camara.project_ray_origin(event.position)
			var dir:=camara.project_ray_normal(event.position)
			if absf(dir.y)>0.001:
				var p:Vector3=origen+dir*(-origen.y/dir.y)
				if p.x>0.8 and p.x<7.2 and p.z>0.8 and p.z<7.2:impacto(p)
	elif event is InputEventMouseMotion and _rotando:
		azimut-=event.relative.x*0.006
		elevacion=clampf(elevacion+event.relative.y*0.004,0.18,1.25)
		_colocar_camara()

func _boton(fila: Container,texto: String,accion: Callable) -> Button:
	var b:=Button.new()
	b.focus_mode=Control.FOCUS_NONE
	b.text=texto
	b.pressed.connect(accion)
	fila.add_child(b)
	return b

func _interruptor(fila: Container,texto: String,valor: bool,accion: Callable) -> CheckButton:
	var b:=CheckButton.new()
	b.focus_mode=Control.FOCUS_NONE
	b.text=texto
	b.button_pressed=valor
	b.toggled.connect(accion)
	fila.add_child(b)
	_acciones[texto]=b
	return b

func _montar_ui() -> void:
	var capa:=CanvasLayer.new()
	add_child(capa)
	var fondo:=PanelContainer.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var estilo:=StyleBoxFlat.new()
	estilo.bg_color=Color(0.035,0.065,0.085,0.95)
	estilo.content_margin_left=18
	estilo.content_margin_right=18
	estilo.content_margin_top=12
	estilo.content_margin_bottom=12
	fondo.add_theme_stylebox_override("panel",estilo)
	capa.add_child(fondo)
	var columna:=VBoxContainer.new()
	columna.add_theme_constant_override("separation",7)
	fondo.add_child(columna)
	var titulo:=Label.new()
	titulo.text="AGUA · ENSAYO DEL EFECTO DE REFERENCIA"
	titulo.add_theme_font_size_override("font_size",23)
	columna.add_child(titulo)
	var fila:=HFlowContainer.new()
	columna.add_child(fila)
	_boton(fila,"A · Agua actual",func():cambiar_modo(0))
	_boton(fila,"B · Efecto",func():cambiar_modo(1))
	for i in TIPOS.size(): _boton(fila,TIPOS[i],cambiar_perfil.bind(i))
	_boton(fila,"Onda",func():impacto())
	_boton(fila,"Soltar caja",func():crear_objeto("caja",Vector3(3.8,1.7,4.0)))
	_boton(fila,"Reponer objetos",reiniciar_objetos)
	var fila2:=HFlowContainer.new()
	columna.add_child(fila2)
	_interruptor(fila2,"Microdetalle",true,poner_micro)
	_interruptor(fila2,"Olas",true,poner_olas)
	_interruptor(fila2,"Reflejo solar",true,func(si):reflejos=si;material.set_shader_parameter("reflejo",1.0 if si else 0.0))
	_interruptor(fila2,"Cáusticas",true,func(si):con_causticas=si;material.set_shader_parameter("causticas",0.16 if si else 0.0))
	_interruptor(fila2,"Espuma",true,func(si):con_espuma=si;material.set_shader_parameter("espuma_fuerza",0.55 if si else 0.0))
	_interruptor(fila2,"Pausa",false,poner_pausa)
	_boton(fila2,"Cámara juego",func():camara_juego=not camara_juego;_colocar_camara())
	_boton(fila2,"Otra luz",cambiar_luz)
	var fila3:=HFlowContainer.new()
	columna.add_child(fila3)
	var l:=Label.new()
	l.text="Rugosidad"
	fila3.add_child(l)
	_rugosidad=HSlider.new()
	_rugosidad.min_value=0.02
	_rugosidad.max_value=0.3
	_rugosidad.step=0.005
	_rugosidad.custom_minimum_size=Vector2(140,24)
	_rugosidad.value_changed.connect(func(v):if material!=null:material.set_shader_parameter("rugosidad",v))
	fila3.add_child(_rugosidad)
	var l2:=Label.new()
	l2.text="  Microdetalle"
	fila3.add_child(l2)
	_intensidad=HSlider.new()
	_intensidad.min_value=0.0
	_intensidad.max_value=0.75
	_intensidad.step=0.01
	_intensidad.custom_minimum_size=Vector2(140,24)
	_intensidad.value_changed.connect(func(v):if material!=null and micro:material.set_shader_parameter("micro_fuerza",v))
	fila3.add_child(_intensidad)
	_estado=Label.new()
	_estado.add_theme_color_override("font_color",Color(0.5,0.88,0.92))
	_estado.text="Preparando normales y superficie…"
	fila3.add_child(_estado)
	_detalle=Label.new()
	_detalle.add_theme_font_size_override("font_size",13)
	columna.add_child(_detalle)
