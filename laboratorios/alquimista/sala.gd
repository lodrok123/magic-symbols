extends Node3D

const Juego = preload("res://laboratorios/alquimista/partida.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ORO := Color("ffd584")
const LILA := Color("dabaff")
const MENTA := Color("85f8d9")
const CONSEJOS := ["Ilumina el sol, deja la luna a oscuras y funde el hielo. Evita quedarte en el haz.","Frena la caja sobre la placa. Aplica resina en la marca antes de lubricar la rampa.","Sella la fuga, bombea y abre solo el ramal del pistón.","Despeja el vapor. Lleva agua a las raíces y luz a las hojas.","Activa dos sellos a la vez. Elige entre luz, peso y presión."]
var b := Juego.new()
var paleta := {}
var cam := Camera3D.new()
var meta := Label.new()
var reloj := Label.new()
var resumen := Label.new()
var pista := Label.new()
var botones := Label.new()
var barra := ProgressBar.new()
var avatar := Node3D.new()
var reja := Node3D.new()
var galeria := Node3D.new()
var plano := Node3D.new()
var circuito := Node3D.new()
var planta := Node3D.new()
var rayos: Array[Node3D] = []
var espejos: Array[Node3D] = []
var niebla := Node3D.new()
var hielo := Node3D.new()
var ojo := Node3D.new()
var nivel_agua := Node3D.new()
var testigos: Array[MeshInstance3D] = []
var tapa := Node3D.new()
var carga := Node3D.new()
var piston := Node3D.new()
var placa: MeshInstance3D
var suelo: MeshInstance3D
var fuga: MeshInstance3D
var sol_receptor: MeshInstance3D
var luna: MeshInstance3D
var ramas: Array[MeshInstance3D] = []
var ayuda := false

func mat(hex: String) -> StandardMaterial3D:
	if not paleta.has(hex):
		var m := Geo.material(Color(hex.trim_prefix("+")))
		if hex.begins_with("+"):
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 1.15
		paleta[hex] = m
	return paleta[hex]

func caja(n: Node3D,p: Vector3,tam: Vector3,hex: String) -> MeshInstance3D:
	return Geo.caja(n,tam,p,mat(hex))

func cono(n: Node3D,p: Vector3,inf: float,sup: float,h: float,hex: String,caras: int=8) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.radial_segments = caras
	m.bottom_radius = inf
	m.top_radius = sup
	m.height = h
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mat(hex)
	n.add_child(o)
	o.position = p
	return o

func aro(n: Node3D,p: Vector3,r: float,hex: String) -> void:
	var m := TorusMesh.new()
	m.inner_radius = r-0.032
	m.outer_radius = r+0.032
	m.rings = 48
	m.ring_segments = 6
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mat(hex)
	n.add_child(o)
	o.position = p

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("110f25")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2c2ff")
	env.ambient_light_energy = 0.87
	var fondo := WorldEnvironment.new()
	fondo.environment = env
	add_child(fondo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58,32,0)
	sol.shadow_enabled = true
	sol.light_color = Color("ffe4bc")
	add_child(sol)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0,25,17)
	cam.look_at(Vector3(0,0,-0.45))
	cam.current = true
	get_viewport().size_changed.connect(encuadrar)
	encuadrar()
	construir()

	_interfaz()
	pintar()

func encuadrar() -> void:
	var tam := get_viewport().get_visible_rect().size
	cam.size = maxf(14.8,17*tam.y/maxf(1,tam.x))

func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var col := VBoxContainer.new()
	capa.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = 10
	col.offset_bottom = -10
	for l: Label in [meta,reloj,resumen,pista,botones]:
		if l==resumen:
			var hueco := Control.new()
			hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.add_child(hueco)
			col.add_child(barra)
			barra.custom_minimum_size.y = 7
			barra.show_percentage = false
		col.add_child(l)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size",21 if l==meta else 16)
		l.add_theme_color_override("font_outline_color",Color("14142c"))
		l.add_theme_constant_override("outline_size",5)
	meta.modulate = ORO
	resumen.modulate = LILA
	pista.modulate = MENTA

func rotulo(n: Node3D,p: Vector3,s: String) -> void:
	var l := Label3D.new()
	n.add_child(l)
	l.text = s
	l.font_size = 27
	l.pixel_size = 0.011
	l.position = p
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true

func construir() -> void:
	for nodo in [avatar,reja,galeria,plano,circuito,planta]:
		add_child(nodo)
	for x in range(-7,7):
		for z in range(-5,5):
			caja(self,Vector3(x+0.5,-0.1,z+0.5),Vector3(0.98,0.2,0.98),"294050" if (x+z)%2 else "263948")
	for lado in [-1,1]:
		caja(self,Vector3(lado*7,0.36,0),Vector3(0.24,0.72,10),"526178")
		caja(self,Vector3(lado*4,0.6,-4.8),Vector3(6,1.2,0.4),"4d5169")
		for z in [-4.6,-1.7,1.7,4.6]:
			var p := Vector3(lado*6.8,0,z)
			cono(self,p+Vector3.UP*0.9,0.42,0.31,1.8,"46526a")
			cono(self,p+Vector3.UP*1.83,0.44,0.44,0.14,"dca766")
			cono(self,p+Vector3.UP*2.15,0.31,0.01,0.55,"+68f1ce",5)
		caja(self,Vector3(lado*1.15,1,-4.7),Vector3(0.35,2,0.45),"dca766")
		for z in range(-4,5):
			caja(self,Vector3(lado*0.8,0.018,z),Vector3(0.035,0.02,0.55),"688e99")
	for x in range(-3,4):
		caja(reja,Vector3(x*0.29,1,-4.65),Vector3(0.14,2,0.14),"d8a764")
	rotulo(self,Vector3(0,2.1,-4.65),"▲")
	for i in range(5):
		testigos.append(cono(self,Vector3((i-2)*0.46,0.12,-3.84),0.17,0.17,0.13,"b59c76",6))
	cono(avatar,Vector3.UP*0.4,0.35,0.21,0.7,"d35745")
	cono(avatar,Vector3.UP*0.9,0.23,0.23,0.38,"ffcf93")
	cono(avatar,Vector3.UP*1.28,0.44,0.03,0.55,"724abe")
	aro(avatar,Vector3.UP*0.08,0.4,"+ffde89")
	# Óptica
	for n in [niebla,hielo,tapa,ojo]:
		galeria.add_child(n)
	for i in range(2):
		var soporte := Node3D.new()
		galeria.add_child(soporte)
		caja(soporte,Vector3.UP*0.52,Vector3(1.13,0.88,0.12),"+85dce9")
		rotulo(soporte,Vector3.UP*1.25,["Q","E · T"][i])
		espejos.append(soporte)
	caja(galeria,Vector3(-2,0.08,-2.5),Vector3(0.18,0.16,1.5),"a3b2b9")
	cono(galeria,Vector3(-6,0.6,0),0.52,0.25,1.2,"+facc74")
	cono(galeria,Vector3(3,0.65,-3),0.54,0.03,1.3,"+b995ff",3)
	sol_receptor = cono(galeria,Vector3(5,0.32,-3),0.55,0.45,0.64,"ffd888")
	luna = cono(galeria,Vector3(-2,0.32,2),0.42,0.32,0.64,"876ec1")
	rotulo(galeria,Vector3(5,1.1,-3),"SOL")
	rotulo(galeria,Vector3(-2,1.1,2),"LUNA")
	caja(tapa,Vector3(-2,0.55,1),Vector3(1,1.1,0.15),"ba8750")
	hielo.position = Vector3(3,0,0)
	caja(hielo,Vector3.UP*0.53,Vector3(0.9,1.06,0.9),"80e5ff")
	aro(galeria,Vector3(3,0.05,0),0.61,"+dfe87c")
	niebla.position = Vector3(1,0,-3)
	for j in range(6):
		cono(niebla,Vector3(sin(j*2.1)*0.46,0.48+j*0.16,cos(j)*0.35),0.54,0.3,0.54,"b6c8d6")
	ojo.position = Vector3(-5,0,-3)
	cono(ojo,Vector3.UP*0.6,0.52,0.1,1.2,"935396",5)
	cono(ojo,Vector3.UP*1.27,0.35,0.35,0.27,"+ff7945")
	rotulo(ojo,Vector3.UP*1.85,"VIGÍA")
	for i in range(32):
		rayos.append(Geo.tubo(galeria,Vector3.ZERO,Vector3.RIGHT,0.048,mat("+ffcd63")))
	# Transporte
	plano.add_child(carga)
	caja(carga,Vector3.UP*0.42,Vector3(0.84,0.84,0.84),"bc7242")
	caja(carga,Vector3.UP*0.45,Vector3(0.88,0.15,0.88),"ffd67c")
	suelo = caja(plano,Vector3(0,0.52,3),Vector3(10.9,0.16,1.2),"967255")
	suelo.rotation.z = -atan(0.08)
	placa = caja(plano,Vector3(1.5,0.5,3),Vector3(1.25,0.08,1.24),"bc9752")
	rotulo(plano,Vector3(1.5,1.3,3.55),"PLACA")
	# Red de agua
	circuito.add_child(piston)
	circuito.add_child(nivel_agua)
	nivel_agua.position = Vector3(-5,0,1.4)
	cono(nivel_agua,Vector3.UP*0.56,0.51,0.51,1.12,"+66e4eb")
	for i in range(8):
		var base := Vector3(-5,0.52,1.4)+Vector3(cos(i*PI/4),0,sin(i*PI/4))*0.59
		caja(circuito,base,Vector3(0.08,1.04,0.08),"b49663")
	cono(circuito,Vector3(-5,0.07,1.4),0.6,0.64,0.14,"4282a1")
	rotulo(circuito,Vector3(-5,1.4,1.4),"BOMBA")
	Geo.tubo(circuito,Vector3(-5,0.24,1.4),Vector3(1,0.24,1.4),0.13,mat("659cb0"))
	fuga = cono(circuito,Vector3(-3.5,0.56,1.4),0.16,0.35,0.66,"ff784c")
	for i in range(2):
		var fin := Vector3(5.2,0.24,1.4-i*2.5)
		ramas.append(Geo.tubo(circuito,Vector3(1,0.24,1.4),fin,0.14,mat("658999")))
		rotulo(circuito,fin+Vector3.UP*0.88,["V · PISTÓN","C · RIEGO"][i])
	cono(piston,Vector3(5.2,0.4,1.4),0.39,0.39,0.78,"d9a962")
	cono(piston,Vector3(5.2,0.85,1.4),0.52,0.52,0.14,"+89e8cd")
	planta.position = Vector3(5.2,0,-1.1)
	cono(planta,Vector3.UP*0.82,0.12,0.06,1.64,"68bd79")
	for j in range(5):
		cono(planta,Vector3(0.34*sin(j*2),0.54+j*0.24,0.32*cos(j*2)),0.34,0.01,0.5,"+8ecd73",5)
	cono(planta,Vector3.UP*1.8,0.25,0.4,0.38,"+ff989a",6)

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode==KEY_F1:
			ayuda = not ayuda
		else:
			b.accion(ev.keycode)

func _physics_process(dt: float) -> void:
	var dir := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	dir += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	b.avanzar(dt,dir)
	pintar()

func pintar() -> void:
	var l := b.luz
	var r := b.rampa
	var h := b.red
	avatar.position = Vector3(b.pos.x,0,b.pos.y)
	reja.visible = not b.abierta
	galeria.visible = b.optica()
	plano.visible = b.plano()
	plano.position.z = -3 if b.nivel==1 else 0
	circuito.position.z = -1 if b.nivel==2 else 0
	nivel_agua.scale.y = maxf(0.01,h.reserva/12.0)
	for i in range(testigos.size()):
		testigos[i].material_override = mat("+72efd7" if i<b.nivel or (i==b.nivel and b.abierta) else ("+ffc06a" if i==b.nivel else "606779"))
	circuito.visible = b.tuberia()
	planta.visible = b.nivel==3
	planta.scale.y = maxf(0.12,b.brote)
	ojo.visible = b.nivel==0
	ojo.position.y = b.alerta
	espejos[0].position = Vector3(-2,0,0)
	espejos[1].position = Vector3(-2,0,l.espejo().y)
	espejos[0].rotation.y = PI/4 if l.giro_a else -PI/4
	espejos[1].rotation.y = PI/4 if l.giro_b else -PI/4
	hielo.scale = Vector3.ONE*maxf(0.001,l.hielo)
	niebla.scale = Vector3.ONE*maxf(0.001,l.vapor)
	tapa.visible = l.pantalla
	sol_receptor.material_override = mat("+ffdd65" if l.potencia(Juego.Optica.SOL)>0.26 else "655540")
	luna.material_override = mat("+ff7553" if l.potencia(Juego.Optica.LUNA)>0.05 else "+7beaca")
	for i in range(rayos.size()):
		rayos[i].visible = i<l.tramos.size()
		if rayos[i].visible:
			var t: Dictionary = l.tramos[i]
			Geo.colocar_tubo(rayos[i],Vector3(t.a.x,0.58,t.a.y),Vector3(t.b.x,0.58,t.b.y))
	carga.position = Vector3(r.x-5,1-r.x*0.08,3)
	placa.material_override = mat("+83ffc3" if r.placa() else ("+ee9b51" if r.resina else "9ca785"))
	suelo.material_override = mat({"piedra":"88919b","barro":"784029","aceite":"7c6592","hielo":"85dcff"}[r.suelo])
	piston.position.y = h.piston*1.2
	fuga.material_override = mat("+94e5ff" if h.sellada else "+ff7957")
	ramas[0].material_override = mat("+67e8ff" if h.valvula else "496077")
	ramas[1].material_override = mat("+67e8ff" if h.derivacion else "496077")
	meta.text = "LAS CÁMARAS DEL ALQUIMISTA     %d / 5     ·     %s" % [b.nivel+1,Juego.SALAS[b.nivel]]
	reloj.text = "Cruza el arco del norte" if b.abierta else CONSEJOS[b.nivel]
	if b.victoria:
		reloj.text = "Las cinco cámaras están abiertas. Intro para volver a empezar."
	barra.value = 100*b.estable/0.5
	var datos := PackedStringArray()
	var teclas := PackedStringArray()
	if b.optica():
		datos.append("Sol %.0f %%   Luna %s   Hielo %.0f %%" % [100*l.potencia(Juego.Optica.SOL),"luz" if l.potencia(Juego.Optica.LUNA)>0.05 else "sombra",100*l.hielo])
		teclas.append("Q/E espejos   T carril   Z sombra   4 viento")
	if b.plano():
		datos.append("%s   %.1f m/s   %s" % [r.suelo,r.v,"Unida" if r.unido else ("Resina" if r.resina else "Libre")])
		teclas.append("J resina   O aceite   B barro   X reponer")
	if b.tuberia():
		datos.append("Reserva %.1f   P %.1f   Pistón %.0f %%   Riego %.1f   %s   %s" % [h.reserva,h.presion(),100*h.piston,h.riego,"Bomba" if h.bomba else "Reposo","Vapor" if h.caldera else "Agua"])
		teclas.append("V pistón   C riego   H caldera")
	if b.tuberia() and h.reserva<0.01 and h.presion()<0.1 and not b.abierta:
		reloj.text = "Depósito vacío. Pulsa R para recuperar el agua de esta sala."
	if b.nivel==0:
		datos.append("Alerta %.0f %%   Retornos %d" % [b.alerta*100,b.expulsiones])
	if b.nivel==3:
		datos.append("Brote %.0f %%" % (100*b.brote))
	if b.nivel==4:
		datos.append("Sellos %d/2" % b.sellos)
	resumen.text = "    ·    ".join(datos)
	pista.text = "     |     ".join(teclas)
	if ayuda:
		pista.text = ["Q, E, T y Z. Espera al deshielo.","J antes de O. X para recuperar la caja.","2, 1 y V. C desvía parte de la presión.","4, 2, 1 y C. Espera la floración.","Combina J y O con 2, 1 y V, o usa los espejos."][b.nivel]
	botones.text = "Flechas / WASD mover    1 agua / bomba    2 hielo / sellar    3 fuego    F1 pista    R reiniciar sala"
