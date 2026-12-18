extends Node3D

const Deposito = preload("res://objetos/mecanismos/deposito_elemental.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ACCIONES := ["agua","hielo","desague","fuego","viento","condensar","guardar","cargar","reiniciar"]
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_F5,KEY_F9,KEY_R]
const NOMBRES := ["1  Agua","2  Helar","3  Desagüe","4  Fuego","5  Viento","6  Condensar","F5  Guardar","F9  Cargar","R  Reiniciar"]
const OBJETIVOS := ["Llena el cubo, espera la apertura, hiela y abre el desagüe.",
	"Cierra el desagüe. Aplica fuego para fundir y otra vez para evaporar.",
	"Lleva el vapor hacia la derecha con viento para tapar la línea de visión.",
	"Condensa al menos 35 L en el colector y deja bajar la reja.",
	"Depósito resuelto · Pulsa R para repetir."]
const ARCHIVO := "user://deposito_elemental_v1.dat"
var banco := Deposito.new()
var objetivo := Label.new()
var lectura := Label.new()
var aviso := Label.new()
var indicador := Label.new()
var vapor: Array[MeshInstance3D] = []
var agua: MeshInstance3D
var haz: MeshInstance3D
var libre := Geo.material(Color("ffb64d"))
var tapado := Geo.material(Color("61dfc1"))
var version := -1

func _ready() -> void:
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("101e2b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c6deff")
	e.ambient_light_energy = 0.6
	entorno.environment = e
	add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-48,-35,0)
	luz.light_energy = 1.15
	luz.shadow_enabled = true
	add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(3.2,8.2,22)
	add_child(cam)
	cam.look_at(Vector3(-0.25,2.1,0))
	cam.current = true
	var encuadrar := func():
		var tam := get_viewport().get_visible_rect().size
		cam.size = maxf(8.5, 11.5*tam.y/maxf(tam.x,1))
	get_viewport().size_changed.connect(encuadrar)
	encuadrar.call()
	Geo.caja(self,Vector3(10,0.22,4),Vector3(-0.3,-0.13,0),Geo.material(Color("394c55")))
	Geo.caja(self,Vector3(10.2,0.15,4.2),Vector3(-0.3,-0.315,0),Geo.material(Color("192c35")))
	add_child(banco)
	var cobre := Geo.material(Color("bf8856"),true)
	Geo.caja(self,Vector3(1.0,0.1,0.84),Vector3(3.6,0.05,0.85),cobre)
	for x in [3.13,4.07]:
		Geo.caja(self,Vector3(0.06,0.95,0.85),Vector3(x,0.48,0.85),cobre)
	agua = Geo.caja(self,Vector3(0.9,1,0.8),Vector3(3.6,0.12,0.85),Geo.material(Color("38c5cc")))
	haz = Geo.tubo(self,banco.VISTA_A,banco.VISTA_B,0.035,libre)
	_rotulo("CUBO",Vector3(-1.74,0.2,1.3))
	_rotulo("REJA",Vector3(1.74,0.2,1.3))
	_rotulo("COLECTOR",Vector3(3.6,1.32,0.85))
	var esfera := SphereMesh.new()
	esfera.radial_segments = 12
	esfera.rings = 6
	var niebla := StandardMaterial3D.new()
	niebla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	niebla.albedo_color = Color(0.78,0.94,1.0,0.38)
	niebla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera.material = niebla
	for z in range(banco.gas.tam.z):
		for y in range(banco.gas.tam.y):
			for x in range(banco.gas.tam.x):
				var gota := MeshInstance3D.new()
				gota.mesh = esfera
				gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				gota.position = banco.gas.centro_celda(Vector3i(x,y,z))
				gota.visible = false
				add_child(gota)
				vapor.append(gota)
	_ui()

func _rotulo(texto: String, p: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 34
	l.pixel_size = 0.005
	l.position = p
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)

func _ui() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var margen := MarginContainer.new()
	capa.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left","right","top","bottom"]:
		margen.add_theme_constant_override("margin_"+lado,16)
	var columna := VBoxContainer.new()
	margen.add_child(columna)
	var titulo := Label.new()
	titulo.text = "EL DEPÓSITO DE LOS CUATRO ELEMENTOS"
	titulo.add_theme_font_size_override("font_size",22)
	titulo.modulate = Color("ffcb86")
	columna.add_child(titulo)
	columna.add_child(objetivo)
	columna.add_child(indicador)
	var separador := Control.new()
	separador.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(separador)
	columna.add_child(lectura)
	columna.add_child(aviso)
	aviso.modulate = Color("95ead9")
	var fila := HFlowContainer.new()
	columna.add_child(fila)
	for i in range(ACCIONES.size()):
		var b := Button.new()
		b.text = NOMBRES[i]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_accion.bind(ACCIONES[i]))
		fila.add_child(b)

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i >= 0:
			_accion(ACCIONES[i])

func _accion(accion: String) -> void:
	if accion == "guardar":
		var f := FileAccess.open(ARCHIVO,FileAccess.WRITE)
		if f:
			f.store_var(banco.guardar())
			f.close()
		banco.ultimo = "Estado guardado." if f != null else "No se pudo guardar."
	elif accion == "cargar":
		var f := FileAccess.open(ARCHIVO,FileAccess.READ)
		var datos: Variant = f.get_var(false) if f else null
		if not datos is Dictionary or not banco.restaurar(datos):
			banco.ultimo = "No hay un estado válido guardado."
	else:
		banco.accionar(accion)
	version = -1

func _process(_delta: float) -> void:
	var c = banco.circuito
	objetivo.text = "Paso %d/4   ·   %s" % [mini(4,banco.fase+1),OBJETIVOS[banco.fase]]
	indicador.text = "Reja %s    /    Válvula %s    /    Desagüe %s    /    Visión %s" % [
		"abierta" if banco.abierto else "cerrada","abierta" if c.valvula else "cerrada",
		"abierto" if c.desague else "cerrado","oculta" if banco.opacidad>=1.0 else "libre"]
	lectura.text = "Cubo %.1f L    ·    Hielo %.1f L    ·    Vapor %.1f L    ·    Colector %.1f / 35 L    ·    Desvío %.3f L" % [
		c.liquido()*1000,c.hielo*1000,banco.gas.total()*1000,banco.condensado*1000,banco.balance()*1000]
	aviso.text = banco.ultimo
	haz.material_override = tapado if banco.opacidad>=1.0 else libre
	agua.visible = banco.condensado>0
	agua.scale.y = maxf(0.001,banco.condensado*7)
	agua.position.y = 0.1+agua.scale.y*0.5
	if version == banco.gas.version:
		return
	version = banco.gas.version
	for i in range(vapor.size()):
		var cantidad: float = banco.gas.concentracion[i]
		vapor[i].visible = cantidad>0.00004
		if vapor[i].visible:
			vapor[i].scale = Vector3.ONE*clampf(pow(cantidad*110,0.33),0.12,0.82)
