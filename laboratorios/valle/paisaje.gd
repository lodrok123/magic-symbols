extends Node3D

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const Juego = preload("res://laboratorios/valle/partida.gd")
var paleta := {}
var rng := RandomNumberGenerator.new()
var corrientes: Array[Node3D] = []
var vapor: Array[MeshInstance3D] = []
var puentes: Array[Node3D] = []
var faros: Array[MeshInstance3D] = []
var pesos: Array[Node3D] = []
var viajera := Node3D.new()
var pies: Array[Node3D] = []
var vigia := Node3D.new()
var gema := Node3D.new()
var llama := Node3D.new()
var aviso := Node3D.new()
var anillo := Node3D.new()
var barrera := Node3D.new()
var semilla := Node3D.new()
var lastre := Node3D.new()
var palanca := Node3D.new()
var amuleto: MeshInstance3D
var chispas: Array[MeshInstance3D] = []
var rastro: Array[MeshInstance3D] = []
var origen := Vector3.ZERO
var destino := Vector3.ZERO
var instante := -10.0
var cuerda: MeshInstance3D

func tono(hex: String) -> StandardMaterial3D:
	if not paleta.has(hex):
		var luz := hex.begins_with("+")
		var mat := Geo.material(Color(hex.trim_prefix("+")))
		if luz:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.15
		paleta[hex] = mat
	return paleta[hex]

func caja(n: Node3D, p: Vector3, tam: Vector3, color: String) -> MeshInstance3D:
	return Geo.caja(n,tam,p,tono(color))

func cono(n: Node3D,p: Vector3,radio: float,alto: float,color: String,tope: float=0.0,lados: int=7) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.radial_segments = lados
	m.top_radius = tope
	m.bottom_radius = radio
	m.height = alto
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = tono(color)
	n.add_child(o)
	o.position = p
	return o

func aro(n: Node3D,p: Vector3,r: float,color: String) -> void:
	for i in range(16):
		var ang := TAU*i/16.0
		var bloque := caja(n,p+Vector3(sin(ang),0,cos(ang))*r,Vector3(r*0.32,0.038,0.055),color)
		bloque.rotation.y = ang

func arbol(x: float,z: float,h: float) -> void:
	var p := Vector3(x,0,z)
	cono(self,p+Vector3.UP*h*0.26,0.14,h*0.52,"624438",0.10)
	for k in range(3):
		cono(self,p+Vector3.UP*h*(0.47+0.21*k),h*(0.31-0.058*k),h*0.53,["174747","216354","3a8864"][k])

func personaje(n: Node3D,heroe: bool) -> void:
	add_child(n)
	var color := "d04b38" if heroe else "443766"
	cono(n,Vector3(0,0.53,0),0.34,0.63,color,0.21)
	cono(n,Vector3(0,0.63,0),0.29,0.07,"edab43",0.28)
	cono(n,Vector3(0,0.95,0),0.29,0.39,"332837",0.25)
	cono(n,Vector3(0,1.23,0),0.42,0.45,color,0.10)
	cono(n,Vector3(0,1.08,0),0.43,0.06,"ffcb79",0.4)
	for lado in [-1,1]:
		var pie := caja(n,Vector3(lado*0.14,0.14,0),Vector3(0.18,0.28,0.26),"372b34")
		if heroe:
			pies.append(pie)
		caja(n,Vector3(lado*0.10,0.96,0.26),Vector3(0.07,0.07,0.05),"+fff4bb")
	if heroe:
		Geo.tubo(n,Vector3(0.37,0.07,0.14),Vector3(0.37,1.22,0.14),0.042,tono("753f29"))
		amuleto = cono(n,Vector3(0.37,1.28,0.14),0.13,0.31,"+8df9ff")
	else:
		cono(n,Vector3(0,1.55,0),0.08,0.24,"+ff7058")

func _ready() -> void:
	rng.seed = 19074
	var mundo := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("203847")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8d7f0")
	env.ambient_light_energy = 0.79
	mundo.environment = env
	add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-54,-33,0)
	sol.light_color = Color("ffe0ae")
	sol.light_energy = 1.45
	sol.shadow_enabled = true
	add_child(sol)
	_valle()
	_santuario()
	_pasos()
	personaje(viajera,true)
	personaje(vigia,false)
	add_child(anillo)
	aro(anillo,Vector3.ZERO,0.52,"+ffc459")
	add_child(aviso)
	cono(aviso,Vector3.ZERO,0.15,0.36,"+ff5340",0.04)
	for i in range(10):
		rastro.append(cono(self,Vector3.ZERO,0.083,0.21,"+ffe097",0.018,5))

func destello(b: Juego,indice: int) -> void:
	var i := b.cercano()
	if b.pausa or b.victoria or i<0:
		return
	origen = amuleto.global_position
	destino = Vector3(Juego.X[i],0.56,0)
	instante = b.tiempo
	var mat := tono(["+51cfff","+d18a4a","+ff6733","+8fffee","+ebffff","+ffdc22","+8bee67"][indice])
	for m in rastro:
		m.material_override = mat

func _valle() -> void:
	caja(self,Vector3(0,-0.53,0),Vector3(45,0.4,4.2),"147b8b")
	for i in range(54):
		var onda := caja(self,Vector3(0,-0.308,rng.randf_range(-1.85,1.85)),Vector3(rng.randf_range(0.25,1.4),0.025,0.04),"70d2c4")
		corrientes.append(onda)
	for lado in [-1,1]:
		caja(self,Vector3(0,-1.05,9.9*lado),Vector3(45,2,16),"385951")
		caja(self,Vector3(0,-0.08,9.95*lado),Vector3(45,0.16,16),"73984d" if lado==1 else "60896a")
		for i in range(46):
			var x := i*0.77-17
			var h := rng.randf_range(0.36,0.58)
			cono(self,Vector3(x,-0.32,1.92*lado),0.49,h,"587677",0.36,5)
		for i in range(68):
			var x := rng.randf_range(-16,16)
			var z: float = rng.randf_range(2.35,7.3)*lado
			if absf(x)<1.55 or absf(absf(z)-3.4)<0.6:
				continue
			cono(self,Vector3(x,0.12,z),0.11,0.27,"a2bd61" if i%4 else "f3ca69",0,4)
		for i in range(25):
			var x := i-12.0
			caja(self,Vector3(x,0.014,lado*(3.38+0.13*sin(x))),Vector3(0.94,0.036,0.65),"99a26a").rotation.y = 0.1*cos(x)
		for i in range(5):
			caja(self,Vector3(0,0.04,lado*(3.7+i*0.5)),Vector3(1.16,0.06,0.44),"c3b582")
		for i in range(9):
			var x: float = lado*rng.randf_range(12.45,15.2)
			var z := rng.randf_range(-8,8)
			if absf(z)>2.35:
				arbol(x,z,rng.randf_range(1.7,3.8))
	for i in range(19):
		var x := -18+i*2.0
		var h := rng.randf_range(3,8)
		cono(self,Vector3(x,h*0.5-0.2,-11),3.7,h,"385965",0.42,6)
		cono(self,Vector3(x,h*0.89,-11),1.2,h*0.29,"b5d4cb",0.13,6)
	for i in range(28):
		var x := rng.randf_range(-16,16)
		if absf(x)>3.5:
			arbol(x,rng.randf_range(-9.1,-7.2),rng.randf_range(1.7,3.9))
	for i in range(23):
		cono(self,Vector3(i*1.35-15,0.13,7.6+0.22*sin(i)),0.96,0.85,"345e50",0.51,6)

func _santuario() -> void:
	for lado in [-1,1]:
		for i in range(4):
			var x: float = lado*(1.85+i*1.1)
			var h := 3.1 if i==0 else 1.65-0.3*i
			caja(self,Vector3(x,h/2,-6.8),Vector3(0.8,h,0.9),"777d72")
			caja(self,Vector3(x,h,-6.8),Vector3(1.04,0.26,1.12),"cdba8c")
			caja(self,Vector3(x,h/2,-6.32),Vector3(0.09,h*0.65,0.04),"+66dcc7")
		for z in [-4.7,6.45]:
			cono(self,Vector3(lado*1.4,0.46,z),0.23,0.9,"514c4c",0.19)
			cono(self,Vector3(lado*1.4,1.05,z),0.16,0.5,"+ff9338")
	caja(self,Vector3(0,3.23,-6.8),Vector3(4.95,0.46,1.1),"a49678")
	caja(self,Vector3(0,3.51,-6.8),Vector3(5.3,0.17,1.18),"e3c88e")
	aro(self,Vector3(0,0.102,5.6),0.94,"+ffb43b")
	aro(self,Vector3(0,0.102,-5.6),0.96,"+67f8e4")
	cono(self,Vector3(0,0.16,-5.6),0.68,0.29,"545761",0.51,8)
	add_child(gema)
	cono(gema,Vector3(0,0.24,0),0.42,0.48,"+58f2ff",0,5)
	cono(gema,Vector3(0,-0.31,0),0,0.62,"+299fdb",0.42,5)
	for i in range(9):
		chispas.append(cono(self,Vector3.ZERO,0.046,0.13,"+ffe097",0.018,4))

func _pasos() -> void:
	for i in range(6):
		var x := float(Juego.X[i])
		var plataforma := Node3D.new()
		add_child(plataforma)
		plataforma.position.x = x
		puentes.append(plataforma)
		for lado in [-1,1]:
			caja(self,Vector3(x,0.04,2.38*lado),Vector3(1.86,0.07,0.64),"46555a")
			faros.append(caja(self,Vector3(x,0.085,2.38*lado),Vector3(1.58,0.055,0.11),"+ffac48"))
		if i==0:
			for k in range(6):
				caja(plataforma,Vector3(0,-0.05,k*0.67-1.68),Vector3(1.91,0.17,0.64),"a1e5f2").rotation.y = 0.045*sin(k)
		elif i==1:
			for k in range(5):
				var r := k*0.38-0.76
				Geo.tubo(plataforma,Vector3(r,-0.03,-2),Vector3(r,0,2),0.19,tono("669439"))
				cono(plataforma,Vector3(r,0.14,1.1*sin(k)),0.3,0.17,"abd241",0.06,5)
		elif i==2:
			plataforma.position.z = 1.96
			caja(plataforma,Vector3(0,0,-1.98),Vector3(1.79,0.29,3.96),"97633d")
			for k in range(3):
				caja(plataforma,Vector3(0,0.15,-0.4-1.55*k),Vector3(1.86,0.08,0.18),"e6a650")
		else:
			for k in range(10):
				caja(plataforma,Vector3(0,-0.07,k*0.4-1.8),Vector3(1.86,0.19,0.38),"af8452" if i==3 else "97937f")
			for lado in [-1,1]:
				caja(plataforma,Vector3(lado*0.92,0.06,0),Vector3(0.09,0.24,4),"4d433c")
	add_child(semilla)
	cono(semilla,Vector3(-7.48,0.29,2.25),0.22,0.6,"+95c445")
	add_child(llama)
	cono(llama,Vector3.ZERO,0.33,1.2,"+ff6023")
	for i in range(7):
		vapor.append(cono(self,Vector3.ZERO,0.58,0.73,"badadd",0.34,8))
	add_child(barrera)
	for lado in [-1,1]:
		caja(self,Vector3(4.5+lado*1.1,1,0),Vector3(0.4,2.1,0.5),"556377")
		cono(self,Vector3(4.5+lado*1.1,2.22,0),0.22,0.5,"+70cadd")
	for i in range(5):
		caja(barrera,Vector3(4.5+(i-2)*0.39,0.88,0),Vector3(0.16,1.86,0.22),"dc9855")
	caja(barrera,Vector3(4.5,1.83,0),Vector3(2.1,0.16,0.32),"583947")
	add_child(palanca)
	caja(self,Vector3(10.98,1.23,1.88),Vector3(0.18,2.46,0.18),"7b4a30")
	caja(self,Vector3(10.98,2.5,1.88),Vector3(1.65,0.22,0.26),"ad703e")
	add_child(lastre)
	cuerda = Geo.tubo(self,Vector3(11.45,2.52,1.85),Vector3(11.45,1.62,1.85),0.041,tono("fad47c"))
	caja(lastre,Vector3.ZERO,Vector3(0.91,0.12,0.93),"d7933b")
	for i in range(2):
		pesos.append(caja(lastre,Vector3(0,0.26+i*0.39,0),Vector3(0.61,0.38,0.61),"4e5264"))
	caja(palanca,Vector3.ZERO,Vector3(0.58,0.48,0.58),"726759")

func pintar(b: Juego,dir: Vector2) -> void:
	var t := b.tiempo
	for k in range(rastro.size()):
		var f := (t-instante)*3.2-k*0.044
		rastro[k].visible = f>=0 and f<1
		if rastro[k].visible:
			rastro[k].position = origen.lerp(destino,f)+Vector3.UP*sin(f*PI)*0.84
	var marcha := dir.length()>0.01 and not b.victoria
	viajera.position = Vector3(b.pos.x,0.1,b.pos.y)
	if marcha:
		viajera.rotation.y = atan2(dir.x,dir.y)
	for i in range(2):
		pies[i].position.z = (1-2*i)*sin(t*16)*0.14 if marcha else 0.0
	viajera.position.y += 0.04*absf(sin(t*16)) if marcha else 0
	amuleto.material_override = tono("+54f6ff" if b.cristal else "+ffc444")
	gema.position = (viajera.position+Vector3.UP*2 if b.cristal else Vector3(0,1.23,-5.6))+Vector3.UP*0.14*sin(t*3)
	gema.rotation.y = t*1.8
	gema.scale = Vector3.ONE*(0.57 if b.cristal else 1.0)
	for i in range(chispas.size()):
		var a := i*TAU/9+t
		chispas[i].position = Vector3(0,0.56,5.6 if b.cristal else -5.6)+Vector3(cos(a),0.38*sin(3*a),sin(a))
	for i in range(corrientes.size()):
		corrientes[i].position.x = fposmod(i*13.17+t*(1.4+0.14*(i%4)),31)-15.5
	for i in range(6):
		var mat := tono("+46dfac" if b.abierto(i) else "+ff9d42")
		faros[2*i].material_override = mat
		faros[2*i+1].material_override = mat
	puentes[0].visible = b.abierto(0)
	puentes[1].visible = b.crecimiento>0
	puentes[1].scale.z = maxf(0.01,b.crecimiento)
	puentes[2].rotation.x = (1-b.caida*b.caida)*PI*0.47
	llama.visible = b.soporte.material.ardiendo and not b.soporte.roto
	llama.position = Vector3(-3.3,0.95,2.25)
	llama.scale.y = 1+0.24*sin(t*16)
	barrera.position.y = b.circuito.puerta*2.35
	puentes[5].position.y = -1.5+b.torno.posicion
	lastre.position = Vector3(11.45,1.62-b.torno.posicion,1.85)
	Geo.colocar_tubo(cuerda,Vector3(11.45,2.52,1.85),lastre.position)
	palanca.visible = b.piedra
	palanca.position = Vector3(10.54,0.29,2.4)
	for i in range(2):
		pesos[i].visible = i<b.cargas
	vigia.position = Vector3(1.15+1.55*b.retirada,0.12+sin(PI*b.retirada)-1.9*b.retirada,0)
	vigia.visible = b.retirada<1
	vigia.rotation.z = sin(t*30)*0.23 if b.vigia.stun_timer>0 else 0.0
	aviso.visible = b.alerta>0 or b.vigia.stun_timer>0
	aviso.position = vigia.position+Vector3.UP*1.93
	for i in range(vapor.size()):
		vapor[i].visible = b.oculto()
		vapor[i].position = Vector3(0.63*cos(i*2.8+t),0.59+0.23*sin(i+t*2),0.47*i-1.4)
	anillo.position = Vector3(b.pos.x,0.14,b.pos.y)
