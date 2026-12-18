extends Node3D
var arte := Node3D.new()
var activa := true
var archivo: Label3D
var origen: Vector3
var tam: float

func _ready() -> void:
	add_child(arte)
	archivo = $Biblioteca/Rotulos.get_child(0)
	origen = archivo.position
	tam = archivo.pixel_size
	_tejido(Vector3(0,0.045,-1.65),Vector2(5.4,2.8),false)
	for x in [-4.45,0.0,4.45]:
		_tejido(Vector3(x,1.13,-5.70),Vector2(0.93,1.43),true)
		_caja(Vector3(x,1.88,-5.67),Vector3(1.14,0.045,0.05),"b28446")
	for signo in [-1,1]:
		for z in [-4.9,-2.6,-0.3,2.0,4.3]:
			_caja(Vector3(signo*5.68,1,z),Vector3(0.16,2.02,0.18),"533331")
		for y in [0.16,1.93]:
			_caja(Vector3(signo*5.68,y,0),Vector3(0.18,0.13,11.55),"533331")
		for z in [-2.6,2.0]:
			_farol(Vector3(signo*5.47,1.37,z),3.6)
		_farol(Vector3(signo*3.72,1.34,-5.45),3.3)
	_luz(Vector3(-1.94,1.72,-5.18),"99dfff",0.65,3.5)
	_luz(Vector3(0,3.6,0.6),"b6cffc",1.1,8.6)
	_luz(Vector3(0,2.6,4.1),"ffd597",0.8,4.3)
	var mesa: MeshInstance3D = $Biblioteca/Muebles/MesaLectura
	
	_farol(Vector3(mesa.position.x-0.55,0.87,-3.17),2.7)
	_luz(Vector3(0,1.88,-2.82),"ffdb94",1.3,3.5)
	var armario: MeshInstance3D = $Biblioteca/Estanteria/ArmarioMapas2
	var alto := (armario.global_transform * armario.get_aabb()).end.y
	for i in 5:
		var libro := (load("res://arte/piezas/sumicio/libro_"+["granate","azul","castano"][i%3]+".tscn") as PackedScene).instantiate() as MeshInstance3D
		arte.add_child(libro)
		libro.rotation.y = 0.4*sin(i*3.6)
		libro.position = Vector3(-0.86 if i < 3 else 2.2,0,5.34)
		var caja := libro.global_transform * libro.get_aabb()
		libro.position.y = alto-caja.position.y
		alto += caja.size.y
		if i == 2:
			alto = (armario.global_transform * armario.get_aabb()).end.y
	comparar(true)

func comparar(si: bool) -> void:
	activa = si
	arte.visible = si
	$Sol.light_energy = 0.26 if si else 0.95
	archivo.position = Vector3(0.85,1.98,5.35) if si else origen
	archivo.pixel_size = tam*0.28 if si else tam

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B:
		comparar(not activa)

func _tejido(p: Vector3,lado: Vector2,vertical: bool) -> void:
	var m := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = lado
	m.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = preload("res://laboratorios/biblioteca_tejido.gdshader")
	material.set_shader_parameter("lado",lado)
	if vertical:
		m.rotation.x = PI/2
	m.material_override = material
	m.position = p
	arte.add_child(m)

func _caja(p: Vector3,t: Vector3,c: String) -> void:
	var m := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = t
	m.mesh = caja
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(c)
	m.material_override = material
	m.position = p
	arte.add_child(m)

func _farol(p: Vector3,radio: float) -> void:
	for i in [-1,0,1]:
		var n := MeshInstance3D.new()
		var cilindro := CylinderMesh.new()
		cilindro.radial_segments = 8
		cilindro.height = 0.22 if i == 0 else 0.06
		cilindro.bottom_radius = 0.085 if i == 0 else 0.13
		cilindro.top_radius = 0.05 if i == 1 else cilindro.bottom_radius
		n.mesh = cilindro
		n.position = p + Vector3.UP*i*0.14
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("a16a39")
		if i == 0:
			material.emission_enabled = true
			material.emission = Color("ffbc56")
			material.emission_energy_multiplier = 3
		n.material_override = material
		arte.add_child(n)
	_luz(p+Vector3.UP*0.18,"ffb65c",1.45,radio)

func _luz(p: Vector3,c: String,f: float,r: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color(c)
	l.light_energy = f
	l.omni_range = r
	arte.add_child(l)

