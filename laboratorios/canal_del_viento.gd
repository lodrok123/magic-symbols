extends Node3D

const Banco = preload("res://objetos/mecanismos/banco_viento.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_R]
const BOTONES := ["1  Invertir","2  Intensidad","3  Pantalla","4  Girar vela","5  Recoger vela","6  Vapor","7  Efectos","8  Pausa","R  Reiniciar"]
var banco := Banco.new()
var casco := Node3D.new()
var verga := preload("res://presentacion/vela_viento_3d.gd").new()
var pantalla := Node3D.new()
var cinta := ImmediateMesh.new()
var nubes: Array[MeshInstance3D] = []
var medicion := Label.new()
var detalle := Label.new()
var estado := Label.new()
var efectos := true
var pausa := false
var sentido := 1.0
var version := -1
var color_tela := StandardMaterial3D.new()

func _ready() -> void:
	var mundo := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0d2032")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cedffb")
	e.ambient_light_energy = 0.65
	mundo.environment = e
	add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48,-35,0)
	sol.light_energy = 1.3
	sol.shadow_enabled = true
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.position = Vector3(10,9,17)
	cam.look_at(Vector3(0,1.55,0))
	cam.current = true
	var ajustar := func():
		var s := get_viewport().get_visible_rect().size
		cam.size = maxf(8.7,12.5*s.y/maxf(s.x,1))
	get_viewport().size_changed.connect(ajustar)
	ajustar.call()
	var piedra := Geo.material(Color("415367"))
	var cobre := Geo.material(Color("d28d52"),true)
	var pino := Geo.material(Color("9a542d"))
	Geo.caja(self,Vector3(10.6,0.5,4.6),Vector3(0,-0.36,0),piedra)
	Geo.caja(self,Vector3(10.1,0.15,4.1),Vector3(0,-0.08,0),Geo.material(Color("117f91")))
	for lado in [-1,1]:
		Geo.caja(self,Vector3(10.5,0.16,0.17),Vector3(0,0.01,lado*2.15),cobre)
		for i in range(-4,5):
			Geo.caja(self,Vector3(0.06,0.035,0.22),Vector3(i,0.11,lado*2.15),piedra)
	add_child(casco)
	for z in range(-2,3):
		Geo.tubo(casco,Vector3(-0.88,0.1,z*0.23),Vector3(0.88,0.1,z*0.23),0.125,pino)
	for dx in [-0.55,0.55]:
		Geo.caja(casco,Vector3(0.17,0.08,1.18),Vector3(dx,0.24,0),cobre)
	casco.add_child(verga)
	Geo.tubo(self,Vector3(Banco.ANCLA.x,0,Banco.ANCLA.z),Banco.ANCLA,0.035,cobre)
	add_child(pantalla)
	for i in range(6):
		Geo.caja(pantalla,Vector3(0.15,0.155,4.1),Vector3(0,(i+0.5)/6,0.05),piedra)
	for z in [-2,2.1]:
		Geo.caja(pantalla,Vector3(0.2,1,0.12),Vector3(0,0.5,z),cobre)
	color_tela.vertex_color_use_as_albedo = true
	color_tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	color_tela.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pieza := MeshInstance3D.new()
	pieza.mesh = cinta
	add_child(pieza)
	var esfera := SphereMesh.new()
	esfera.radial_segments = 10
	esfera.rings = 5
	var niebla := Geo.material(Color(0.84,0.96,1.0,0.34))
	niebla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	niebla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera.material = niebla
	for z in range(banco.gas.tam.z):
		for y in range(banco.gas.tam.y):
			for x in range(banco.gas.tam.x):
				var nube := MeshInstance3D.new()
				nube.mesh = esfera
				nube.position = banco.gas.centro_celda(Vector3i(x,y,z))
				nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nube.visible = false
				add_child(nube)
				nubes.append(nube)
	_montar_ui()
	_dibujar()

func _montar_ui() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var marco := MarginContainer.new()
	capa.add_child(marco)
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left","right","top","bottom"]:
		marco.add_theme_constant_override("margin_"+lado,18)
	var col := VBoxContainer.new()
	marco.add_child(col)
	var titulo := Label.new()
	titulo.text = "CANAL DEL VIENTO    /    Vela, tela y vapor"
	titulo.modulate = Color("ffce87")
	titulo.add_theme_font_size_override("font_size",23)
	col.add_child(titulo)
	col.add_child(medicion)
	col.add_child(detalle)
	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espacio)
	col.add_child(estado)
	estado.modulate = Color("85e8d3")
	var fila := HFlowContainer.new()
	col.add_child(fila)
	for i in range(BOTONES.size()):
		var boton := Button.new()
		boton.text = BOTONES[i]
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(accion.bind(i))
		fila.add_child(boton)

func accion(i: int) -> void:
	match i:
		0:
			sentido *= -1
			banco.regular(sentido*absf(banco.viento),banco.altura)
		1:
			banco.regular(sentido*fmod(absf(banco.viento)+2,8),banco.altura)
		2:
			banco.regular(banco.viento,1.4 if banco.altura==0 else (4.2 if banco.altura<2 else 0.0))
		3: banco.angulo = fmod(banco.angulo+PI/4,3*PI/4)
		4: banco.desplegada = not banco.desplegada
		5: banco.emitir()
		6: efectos = not efectos
		7: pausa = not pausa
		8:
			banco.reiniciar()
			sentido = 1
			efectos = true
			pausa = false
	version = -1
	_dibujar()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i >= 0:
			accion(i)

func _physics_process(dt: float) -> void:
	if not pausa:
		banco.avanzar(dt)

func _process(_dt: float) -> void:
	if not pausa:
		_dibujar()

func _dibujar() -> void:
	casco.position.x = banco.x
	verga.rotation.y = banco.angulo
	pantalla.visible = banco.altura>0
	if pantalla.visible:
		pantalla.position.x = banco.aire.pantallas[0].get_center().x
		pantalla.scale.y = banco.altura
	verga.ajustar(banco.presion,banco.desplegada)
	cinta.clear_surfaces()
	cinta.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,color_tela)
	for i in range(Banco.TRAMOS+1):
		var ancho := 0.15*(1.0-0.65*float(i)/Banco.TRAMOS)
		for signo in [-1,1]:
			cinta.surface_set_color(Color("6cf3db") if i<8 else Color("ffce87"))
			cinta.surface_add_vertex(banco.tela[i]+Vector3(0,signo*ancho*0.48,signo*ancho))
	cinta.surface_end()
	if version != banco.gas.version:
		version = banco.gas.version
		for i in range(nubes.size()):
			var q: float = banco.gas.concentracion[i]
			nubes[i].visible = efectos and q>0.00002
			if nubes[i].visible:
				nubes[i].scale = Vector3.ONE*clampf(pow(q*90,0.33),0.12,0.8)
	medicion.text = "Aire %+.1f m/s    ·    Empuje %+.2f N    ·    Balsa %+.2f m/s    ·    Centro del vapor %+.2f m" % [banco.viento,banco.fuerza,banco.velocidad,banco.centro_vapor()]
	detalle.text = "Pantalla %.1f m    ·    Vela %s    ·    Vapor %.1f L" % [banco.altura,("%.0f°" % rad_to_deg(banco.angulo)) if banco.desplegada else "recogida",banco.gas.total()*1000]
	estado.text = "En pausa" if pausa else ("Vapor invisible · la simulación sigue activa" if not efectos else "Prueba la pantalla baja y emite vapor. Después sube la pantalla y observa la tela.")
