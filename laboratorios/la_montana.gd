extends Node3D

const Pista = preload("res://objetos/mecanismos/pista_montana.gd")
const Red = preload("res://nucleo/materiales/red_ambiental.gd")
var ambiente := Red.new()
var clima_activo := false
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const MATERIALES: PackedStringArray = Materia.MATERIALES
const ANGULOS := [26,38,14,0]
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_SPACE,KEY_E,KEY_P,KEY_R,KEY_C,KEY_M]
const BOTONES := ["1  Material","2  Forma","3  Pendiente","4  Agua","5  Hielo","6  Fuego","Espacio  Soltar","E  Impulso","P  Pausa","R  Repetir","C  Clima","M  Imán"]
var material_id := 0
var inclinacion := 0
var esfera := false
var pausa := false
var pistas: Array[Pista] = []
var cuerpos: Array[Node3D] = []
var carros: Array[Node3D] = []
var tonos: Array[StandardMaterial3D] = []
var faros: Array[MeshInstance3D] = []
var circuito := Node3D.new()
var cabecera := Label.new()
var lectura := Label.new()
var aviso := Label.new()
var mensaje := ""
var pendiente := Geo.material(Color("eeb353"))
var completado := Geo.material(Color("5bffab"))

func _ready() -> void:
	var mundo := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("12273a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbeaff")
	env.ambient_light_energy = 0.67
	mundo.environment = env
	add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-48,-34,0)
	luz.light_energy = 1.15
	luz.shadow_enabled = true
	add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.position = Vector3(3.2,13,26)
	cam.look_at(Vector3(-0.7,1.95,0))
	cam.current = true
	var encuadrar := func():
		var tam := get_viewport().get_visible_rect().size
		cam.size = maxf(12.5,20*tam.y/maxf(tam.x,1))
	get_viewport().size_changed.connect(encuadrar)
	encuadrar.call()
	_paisaje()
	add_child(circuito)
	_interfaz()
	reiniciar()

func _cono(pos: Vector3, radio: float, alto: float, mat: Material) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0
	m.bottom_radius = radio
	m.height = alto
	m.radial_segments = 7
	var pieza := MeshInstance3D.new()
	pieza.mesh = m
	pieza.position = pos+Vector3.UP*alto*0.5
	pieza.material_override = mat
	add_child(pieza)

func _paisaje() -> void:
	var roca := Geo.material(Color("385264"))
	var nieve := Geo.material(Color("c3e1ee"))
	var pino := Geo.material(Color("21605a"))
	Geo.caja(self,Vector3(18,0.65,7.6),Vector3(-0.6,-0.61,0),roca)
	for i in range(7):
		var alto := 2.8+1.6*absf(sin(i*1.7))
		var pie := Vector3(-10+3.1*i,-1.7,-6.7)
		_cono(pie,3.8,alto,roca)
		_cono(pie+Vector3.UP*alto*0.73,1.06,alto*0.28,nieve)
	for i in range(12):
		var pie := Vector3(-8.6+1.42*i,-0.32,-3.45)
		_cono(pie,0.48,1.5,pino)
		_cono(pie+Vector3.UP*0.65,0.36,1.15,pino)

func reiniciar() -> void:
	ambiente = Red.new()
	clima_activo = false
	for n in circuito.get_children():
		n.free()
	pistas.clear()
	carros.clear()
	cuerpos.clear()
	tonos.clear()
	faros.clear()
	pausa = false
	mensaje = "Riega o hiela la muestra azul y suelta ambas piezas. Lleva el carro hasta la marca dorada."
	for i in range(2):
		var p := Pista.new(MATERIALES[material_id],ANGULOS[inclinacion],esfera)
		pistas.append(p)
		if i==1:
			ambiente.agregar(p.pieza)
		var carril := Node3D.new()
		carril.position.z = -1.65 if i==0 else 1.65
		circuito.add_child(carril)
		var piedra := Geo.material(Color("667381") if i==0 else Color("386a82"))
		var linea := Geo.material(Color("f3bb64") if i==0 else Color("6fe8ff"))
		var rampa := Node3D.new()
		carril.add_child(rampa)
		rampa.rotation.z = -p.angulo
		Geo.caja(rampa,Vector3(9.8,0.22,2.4),Vector3(-4.9,-0.11,0),piedra)
		Geo.caja(carril,Vector3(7.7,0.22,2.4),Vector3(3.85,-0.11,0),piedra)
		for z in [-1.12,1.12]:
			Geo.caja(rampa,Vector3(9.8,0.12,0.08),Vector3(-4.9,0,z),linea)
			Geo.caja(carril,Vector3(7.7,0.12,0.08),Vector3(3.85,0,z),linea)
		for k in range(1,10,2):
			var q := p.punto(k)
			var h := q.y+0.29
			Geo.caja(carril,Vector3(0.23,h,1.5),Vector3(q.x,h/2-0.3,0),piedra)
		Geo.caja(carril,Vector3(0.13,0.03,2.25),p.punto(Pista.META),pendiente)
		var faro := Geo.caja(carril,Vector3(0.22,1.1,0.22),p.punto(Pista.META)+Vector3(0,0.55,-0.96),pendiente)
		faros.append(faro)
		var carro := Node3D.new()
		carril.add_child(carro)
		carros.append(carro)
		Geo.caja(carro,Vector3(0.6,0.53,1.45),Vector3(0,0.29,0),Geo.material(Color("6a4030")))
		Geo.caja(carro,Vector3(0.64,0.09,1.52),Vector3(0,0.54,0),linea)
		var cuerpo := Node3D.new()
		carril.add_child(cuerpo)
		cuerpos.append(cuerpo)
		var tono := Geo.material(Color.WHITE)
		tonos.append(tono)
		if esfera:
			var bola := MeshInstance3D.new()
			var m := SphereMesh.new()
			m.radius = Pista.RADIO
			m.height = Pista.RADIO*2
			bola.mesh = m
			bola.material_override = tono
			cuerpo.add_child(bola)
			# Una marca en la cara visible permite distinguir giro y patinaje.
			Geo.caja(cuerpo,Vector3(0.23,0.045,0.04),Vector3(0.10,0,0.34),linea)
			Geo.tubo(cuerpo,Vector3.ZERO,Vector3(0.21,0,0.31),0.065,linea)
		else:
			Geo.caja(cuerpo,Vector3.ONE*Pista.RADIO*2,Vector3.ZERO,tono)
	_dibujar()

func accion(i: int) -> void:
	match i:
		0: material_id = (material_id+1)%MATERIALES.size()
		1: esfera = not esfera
		2: inclinacion = (inclinacion+1)%ANGULOS.size()
		3,4,5:
			var cambio := pistas[1].aplicar([AGUA,HIELO,FUEGO][i-3])
			if pistas[1].pieza.helado:
				pistas[1].pieza.temperatura = -25
			elif cambio=="deshiela":
				pistas[1].pieza.temperatura = 5
			mensaje = "Muestra azul · "+(cambio if not cambio.is_empty() else "sin cambio")
		6:
			for p in pistas:
				p.libre = true
			pausa = false
			mensaje = "Piezas liberadas. Compara velocidad, giro y desplazamiento del carro."
		7:
			for p in pistas:
				p.empujar(180)
			mensaje = "Mismo impulso en ambas pistas · 180 N·s"
		8: pausa = not pausa
		10:
			ambiente.cambiar_clima(ambiente.clima+1)
			clima_activo = ambiente.clima!=0
			mensaje = "Solo la muestra azul está expuesta. R restablece el ensayo."
		11:
			var pieza := pistas[1].pieza
			# Pulso de una matriz de imanes dimensionada para los bloques grandes.
			var j := pieza.fuerza_magnetica(0.5,1)*120
			if j>0:
				pistas[1].empujar(j)
			mensaje = "Pulso magnético en la pista azul · %.0f N·s" % j
	if i in [0,1,2,9]:
		reiniciar()
	_dibujar()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i>=0:
			accion(i)

func _physics_process(dt: float) -> void:
	if not pausa:
		if clima_activo:
			ambiente.avanzar(dt)
			pistas[1].rozamiento = pistas[1].pieza.contacto(pistas[1].pista)
		for p in pistas:
			p.avanzar(dt)

func _process(_dt: float) -> void:
	_dibujar()

func _dibujar() -> void:
	var filas := PackedStringArray()
	for i in range(2):
		var p := pistas[i]
		var pendiente_local := p.angulo if p.s<Pista.RAMPA else 0.0
		cuerpos[i].position = p.punto(p.s)+Vector3.UP.rotated(Vector3.FORWARD,pendiente_local)*Pista.RADIO
		cuerpos[i].rotation.z = -p.giro if p.rueda else -pendiente_local
		cuerpos[i].visible = not p.pieza.fundido
		carros[i].position = p.punto(p.carro)
		faros[i].material_override = completado if p.resuelto() else pendiente
		var color := Color(String(Materia.Catalogo.DATOS[p.pieza.id].color))
		tonos[i].albedo_color = Color("ff7733") if p.pieza.ardiendo else (Color("a7f5ff") if p.pieza.helado else color.lerp(Color("2479bd"),p.pieza.humedad*0.7))
		var nombre := "Control seco" if i==0 else "Muestra azul"
		filas.append("%s    %5.1f kg    ·    %.2f m/s    ·    %.2f rad/s    ·    Carro +%.2f m    %s" % [nombre,p.pieza.masa(),p.v,p.omega,p.carro-Pista.TOPE,"META" if p.resuelto() else ""])
	var m := pistas[1].pieza
	cabecera.text = "%s   /   %s   /   %d°    ·    Humedad %d %%    ·    Fricción estática %.3f    %s" % [m.id.capitalize(),"Esfera" if esfera else "Bloque",ANGULOS[inclinacion],roundi(m.humedad*100),pistas[1].rozamiento.estatica,"PAUSA" if pausa else ""]
	lectura.text = "\n".join(filas)
	cabecera.text += "\n%s   ·   %.1f °C" % [Red.CLIMAS[ambiente.clima] if clima_activo else "Clima desactivado",m.temperatura]
	aviso.text = mensaje

func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var margen := MarginContainer.new()
	capa.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for borde in ["left","right","top","bottom"]:
		margen.add_theme_constant_override("margin_"+borde,16)
	var col := VBoxContainer.new()
	margen.add_child(col)
	var titulo := Label.new()
	titulo.text = "LA MONTAÑA     /     Laboratorio de materiales"
	titulo.add_theme_font_size_override("font_size",22)
	titulo.modulate = Color("ffcf93")
	col.add_child(titulo)
	col.add_child(cabecera)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(hueco)
	col.add_child(lectura)
	aviso.modulate = Color("89edff")
	col.add_child(aviso)
	var fila := HFlowContainer.new()
	col.add_child(fila)
	for i in range(BOTONES.size()):
		var b := Button.new()
		b.text = BOTONES[i]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(accion.bind(i))
		fila.add_child(b)
