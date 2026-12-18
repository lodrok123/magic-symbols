extends Node3D

const Juego = preload("res://laboratorios/santuario/partida.gd")
const Tiempo = preload("res://magia/cronica_temporal.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ORO := Color("ffd584")
const LILA := Color("dabaff")
const MENTA := Color("85f8d9")
const MODOS := ["Fluye","Suspendido","Rebobinando","Reconstruido"]
const CONSEJOS := ["F antes de pisar la losa. Si ya cayó, usa T o G.","G restaura el puente durante 4 s. Cruza por el centro.","I invierte el giro. Pulsa F cuando el rotor apunte al norte.","Pulsa F, Espacio cuatro veces y F para lanzar la esfera.","I invierte la polea 4 s. También puedes dejar peso en la placa.","Q recoge o suelta. C moja, N electrifica. Llévala a la placa.","Q recoge o suelta. La piedra pesa lo suficiente para abrir la reja."]
var b := Juego.new()
var paleta := {}
var cam := Camera3D.new()
var losa := Node3D.new()
var puente := Node3D.new()
var rotor := Node3D.new()
var bola := Node3D.new()
var reja := Node3D.new()
var cubo := Node3D.new()
var cristal := Node3D.new()
var sello := Node3D.new()
var avatar := Node3D.new()
var bloques: Array[Node3D] = []
var marcas: Array[Label3D] = []
var estrellas: Array[MeshInstance3D] = []
var huellas: Array[MeshInstance3D] = []
var pasos: Array[MeshInstance3D] = []
var reloj := Label.new()
var meta := Label.new()
var resumen := Label.new()
var pista := Label.new()
var botones := Label.new()
var barra := ProgressBar.new()
var ayuda := true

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
	_arquitectura()
	_mecanismos()
	_interfaz()
	pintar(Vector2.ZERO)

func encuadrar() -> void:
	var tam := get_viewport().get_visible_rect().size
	cam.size = maxf(17.5,19*tam.y/maxf(1,tam.x))

func _arquitectura() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 702
	for i in range(120):
		var p := Vector3(rng.randf_range(-18,18),rng.randf_range(-4,-0.7),rng.randf_range(-10,9))
		estrellas.append(cono(self,p,0.028,0.01,0.09,"+b295f3",4))
	for s: int in [-1,1]:
		var filas := 5 if s==-1 else 4
		for x in range(-8,8):
			for k in range(filas):
				var color := "394364" if (k+x)%2==0 else "424d69"
				caja(self,Vector3(x+0.5,-0.24,s*(2.5+k)),Vector3(0.98,0.47,0.98),color)
		caja(self,Vector3(0,-0.9,s*3.94),Vector3(15.96,1,3.98),"242948")
		caja(self,Vector3(0,-0.28,s*1.98),Vector3(16,0.08,0.11),"+9c6ffa")
		for i in range(3):
			var x := float(Juego.EJES[i])
			pasos.append(caja(self,Vector3(x,0.05,2.18*s),Vector3(1.7,0.07,0.16),"+f8b151"))
		for z in [-6,-3,3,5]:
			var p := Vector3(7.67*s,0,z)
			cono(self,p+Vector3.UP*0.9,0.45,0.31,1.8,"545277")
			cono(self,p+Vector3.UP*1.88,0.5,0.5,0.21,"ca935c")
			cono(self,p+Vector3.UP*2.22,0.19,0.01,0.61,"+ae83fc",5)
		for k in range(6):
			var p := Vector3(s*(1.68+k*1.08),0,-5.55)
			caja(self,p+Vector3.UP*0.55,Vector3(1.05,1.1,0.5),"565777")
			caja(self,p+Vector3.UP*1.14,Vector3(1.07,0.13,0.57),"b39364")
		caja(self,Vector3(s*1.46,1.06,-5.55),Vector3(0.36,2.12,0.68),"a88558")
	caja(self,Vector3(0,2.28,-5.55),Vector3(3.55,0.31,0.73),"cda869")
	aro(self,Vector3(-2.6,0.045,-4.35),0.84,"+ffcc65")
	aro(self,Vector3(0,0.045,-6.5),0.8,"+82ead6")
	aro(self,Vector3(0,0.045,4.35),0.76,"+b590ff")
	for i in range(18):
		var x := -8.5+i
		var h := rng.randf_range(1.0,4.0)
		cono(self,Vector3(x,h/2-0.5,-8.7),0.7,0.48,h,"2b3257",6)
	add_child(cristal)
	cono(cristal,Vector3(0,0.34,0),0.42,0,0.68,"+a575ef",5)
	cono(cristal,Vector3(0,-0.34,0),0,0.42,0.68,"+694ec4",5)
	add_child(avatar)
	cono(avatar,Vector3(0,0.47,0),0.35,0.21,0.77,"d35344")
	cono(avatar,Vector3(0,0.95,0),0.27,0.26,0.35,"201b37")
	cono(avatar,Vector3(0,1.28,0),0.43,0.06,0.51,"eb6a49")
	cono(avatar,Vector3(0,1.06,0),0.45,0.44,0.045,"+f4c267")
	for s: int in [-1,1]:
		caja(avatar,Vector3(s*0.09,0.95,0.24),Vector3(0.06,0.08,0.05),"+fff5ad")

func _mecanismos() -> void:
	for n: Node3D in [losa,puente,rotor,bola,reja,cubo,sello]:
		add_child(n)
	caja(losa,Vector3(0,-0.16,0),Vector3(1.96,0.32,4.03),"8188a2")
	for k in range(5):
		caja(losa,Vector3(0,0.01,k*0.78-1.56),Vector3(1.53,0.04,0.085),"+87c6ff")
	puente.position.z = 2
	for k in range(9):
		caja(puente,Vector3(0,-0.07,-0.24-k*0.44),Vector3(1.84,0.17,0.406),"bd8753")
	for s: int in [-1,1]:
		caja(puente,Vector3(0.77*s,0,-2),Vector3(0.065,0.09,4),"+ffba54")
	rotor.position.x = 5
	aro(self,Vector3(5,-0.32,0),2.06,"b78d5a")
	for i in range(12):
		var a := i*TAU/12
		caja(self,Vector3(5+1.91*sin(a),-0.29,1.91*cos(a)),Vector3(0.08,0.1,0.26),"+e5ab67").rotation.y = a
	cono(rotor,Vector3(0,-1.7,0),0.52,0.47,3.3,"685c76")
	caja(rotor,Vector3(0,-0.1,0),Vector3(1.95,0.22,4.2),"387a84")
	caja(rotor,Vector3.ZERO,Vector3(0.12,0.08,4.2),"+77ead3")
	cono(rotor,Vector3(0,0.06,0),0.36,0.36,0.12,"d9af66")
	caja(self,Vector3(0,0.1,5.58),Vector3(4.5,0.17,0.4),"786a89")
	var m := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.26
	esfera.height = 0.52
	m.mesh = esfera
	m.material_override = mat("+7bfdeb")
	bola.add_child(m)
	caja(self,Vector3(2.22,0.45,5.58),Vector3(0.22,0.9,0.68),"bd8e56")
	for k in range(7):
		caja(reja,Vector3((k-3)*0.37,1,0),Vector3(0.15,2.0,0.22),"ffc161")
	caja(reja,Vector3(0,0.18,0),Vector3(2.55,0.23,0.3),"7c4932")
	caja(cubo,Vector3.ZERO,Vector3(0.72,0.76,0.72),"c29569")
	Geo.tubo(self,Vector3(-2.6,0,-5.4),Vector3(-2.6,2.6,-5.4),0.046,mat("ecbf75"))
	for k in range(2):
		var n := Node3D.new()
		add_child(n)
		bloques.append(n)
		caja(n,Vector3(0,0.39,0),Vector3(0.76,0.78,0.76),"c18247" if k==0 else "a4a8ba")
		caja(n,Vector3(0,0.45,0),Vector3(0.79,0.09,0.79),"f7cc85")
	aro(sello,Vector3.ZERO,0.7,"+db95ff")
	for i in range(32):
		huellas.append(cono(self,Vector3.ZERO,0.061,0.03,0.095,"+c99cff",5))
	for i in range(7):
		var l := Label3D.new()
		add_child(l)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.0105
		l.font_size = 28
		l.text = "%d  %s" % [i+1,Juego.NOMBRES[i]]
		marcas.append(l)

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
		l.add_theme_font_size_override("font_size",21 if l==meta else 16)
		l.add_theme_color_override("font_outline_color",Color("14142c"))
		l.add_theme_constant_override("outline_size",5)
	meta.modulate = ORO
	resumen.modulate = LILA
	pista.modulate = MENTA
	botones.text = "WASD mover   ·   1–7 elegir   ·   T rebobinar   F suspender   G reconstruir   I invertir   Q cargar   E altar   H ayuda   P pausa   R reiniciar"

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		accion(ev.keycode)

func accion(k: int) -> void:
	match k:
		KEY_R: b = Juego.new()
		KEY_H: ayuda = not ayuda
		_: b.tecla(k)
	pintar(Vector2.ZERO)

func _physics_process(dt: float) -> void:
	if b.pausa or b.victoria:
		return
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	b.avanzar(dt,dir)
	pintar(dir)

func _traza(r: Tiempo) -> void:
	var anterior := Vector3(100,100,100)
	for i in range(huellas.size()):
		var m := huellas[i]
		m.visible = false
		var d := r.consultar(1+i*15)
		if d.is_empty():
			continue
		var p := Vector3.ZERO
		match b.elegido:
			0: p = Vector3(-5,d.y+0.2,0)
			1: p = puente.position+Vector3(0,0.14,-3.95).rotated(Vector3.RIGHT,-float(d.giro))
			2: p = rotor.position+Vector3(0,0.17,1.9).rotated(Vector3.UP,d.angulo)
			3: p = Vector3(d.x,0.55,5.58)
			4: p = Vector3(-1,0.18+1.5*d.y,-5.45)
			5,6: p = Vector3(d.pos.x,0.23,d.pos.y)
		if anterior.distance_to(p)>0.08:
			m.visible = true
			m.position = p
			anterior = p

func pintar(dir: Vector2) -> void:
	var t := b.tiempo
	var r := b.relojes[b.elegido]
	var re := b.relojes
	losa.position = Vector3(-5,re[0].estado.y,0)
	puente.rotation.x = -float(re[1].estado.giro)
	rotor.rotation.y = re[2].estado.angulo
	bola.position = Vector3(re[3].estado.x,0.47,5.58)
	reja.position = Vector3(0,1.5*re[4].estado.y,-5.55)
	cubo.position = Vector3(-2.6,2.12-re[4].estado.y,-5.4)
	cristal.position = Vector3(0,1.04+0.11*sin(t*3),-6.57)
	cristal.rotation.y = 1.3*t
	for gema in cristal.get_children():
		gema.material_override = mat("+6af6da" if b.energia>=1 else "+a575ef")
	avatar.position = Vector3(b.pos.x,0.06+(losa.position.y if b.cruce==0 else 0.0),b.pos.y)
	if not dir.is_zero_approx():
		avatar.rotation.y = atan2(dir.x,dir.y)
	for k in range(2):
		var p: Vector2 = re[k+5].estado.pos
		var material := b.bloque(k+5)
		bloques[k].position = Vector3(p.x,0,p.y) if b.mano!=k+5 else avatar.position+Vector3(0.57,1.12,0)
		var hex := "bd8146" if k==0 else "a4a8ba"
		if material.humedad>0:
			hex = "3171aa"
		if material.helado:
			hex = "+8adbef"
		if material.ardiendo:
			hex = "+ff6a30"
		if material.electrificada:
			hex = "+ffcf42"
		bloques[k].get_child(0).material_override = mat(hex)
	for i in range(3):
		for j in range(2):
			pasos[i+j*3].material_override = mat("+55edb8" if b.abierto(i) else "+ff964e")
	for i in range(estrellas.size()):
		estrellas[i].scale.y = 0.8+0.6*sin(i+2*t)
	var centros: Array[Vector3] = [Vector3(-5,0,0),Vector3.ZERO,Vector3(5,0,0),bola.position,Vector3(0,0,-5.5),bloques[0].position,bloques[1].position]
	for i in range(7):
		marcas[i].position = centros[i]+Vector3.UP*(1.35 if i!=4 else 2.85)
		marcas[i].modulate = ORO if i==b.elegido else (MENTA if re[i].modo!=Tiempo.NORMAL else Color.WHITE)
	sello.position = centros[b.elegido]+Vector3.UP*0.14
	_traza(r)
	meta.text = "SANTUARIO DEL TIEMPO     /     %s     ·     Placa %.1f kg     ·     Rescates %d" % ["Cristal cargado" if b.energia>=1 else "Cristal vacío",b.carga,b.rescates]
	reloj.text = "Carga el cristal, cruza el abismo y pulsa E en el altar." if b.energia<1 else "Abre la reja con el contrapeso o invierte la polea. E junto al cristal."
	var extra := ""
	if b.elegido==3:
		extra = "   ·   Impulso %.0f / 48 N·s" % r.impulso
	elif b.elegido>=5:
		var p := b.bloque(b.elegido)
		extra = "   ·   %.1f kg   %.0f °C   %.0f %% humedad" % [p.masa(),p.temperatura,p.humedad*100]
	elif b.elegido==4:
		extra = "   ·   Inversión %.1f s" % r.estado.inverso
	resumen.text = "%s   ·   %s   ·   Memoria %.1f / 8 s%s" % [Juego.NOMBRES[b.elegido],MODOS[r.modo],float(r.muestras)/Tiempo.HZ,extra]
	barra.value = 100.0*r.muestras/Tiempo.CAPACIDAD
	if r.restantes>0:
		resumen.text += "   ·   %.2f s" % (float(r.restantes)/Tiempo.HZ)
		barra.value = 100.0*r.restantes/r.duracion()
	pista.text = Juego.CONSEJOS[b.elegido] if ayuda else "C agua   ·   V fuego   ·   B hielo   ·   N rayo   ·   Espacio impulso"
	if b.mostrar>0:
		pista.text = b.aviso
	if b.pausa:
		pista.text = "PAUSA   ·   Pulsa P para continuar"
	if b.victoria:
		reloj.text = "SANTUARIO RESTAURADO   ·   %.1f s   ·   R para repetir" % b.tiempo
		pista.text = "El cristal vuelve a latir."
