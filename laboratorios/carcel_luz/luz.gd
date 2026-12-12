extends Node3D
## Solo en PruebaCarcelLuz. Las incrustaciones no intervienen en colisiones.
var cobre := Color("bb8750")
var luz := Color("71e5d6")
var oro := Color("ffce62")
var enlace := StandardMaterial3D.new()
var llave := StandardMaterial3D.new()
var halo: OmniLight3D
var aviso: Node3D
var intervalo := 0.0

func _ready() -> void:
	set_process(false)
	await get_tree().process_frame
	_tinte(enlace, cobre, 0.32)
	_tinte(llave, oro, 0.75)
	var a := _suelo(14, 13)
	var b := _suelo(17, 12)
	_rombo(self, a, 0.98, enlace)
	_rombo(self, b, 0.82, enlace)
	var codo := Vector3(b.x, a.y, a.z)
	_trazo(self, a + Vector3.RIGHT * 0.98, codo, enlace)
	_trazo(self, codo, b + Vector3.BACK * 0.82, enlace)
	_sello(self, _suelo(35, 7))
	aviso = Node3D.new()
	add_child(aviso)
	aviso.position = _suelo(30, 14)
	_sello(aviso, Vector3.BACK * 1.55)
	halo = _foco(aviso, Vector3.UP * 2.1, oro, 5.0, 1.4)
	_foco(self, _suelo(24, 14) + Vector3.UP * 3.3, Color("ffdfad"), 7.5, 1.0)
	_foco(self, _suelo(28, 13) + Vector3.UP * 3.3, Color("ffdfad"), 7.5, 1.0)
	var mosaico := StandardMaterial3D.new()
	_tinte(mosaico, cobre, 0.2)
	var centro := _suelo(40, 10)
	_rombo(self, centro, 2.45, mosaico)
	_rombo(self, centro, 2.17, mosaico)
	for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		_rombo(self, centro + Vector3(dir) * 1.54, 0.35, mosaico)
	_actualizar()
	set_process(true)

func _process(delta: float) -> void:
	intervalo -= delta
	if intervalo <= 0.0:
		intervalo = 0.15
		_actualizar()

func _actualizar() -> void:
	var p := get_node_or_null("../Puzles") as Puzle3D
	if p == null:
		aviso.visible = false
		return
	var abierta := p._cumple("cats2_reja_celda2", "abierta")
	_tinte(enlace, luz if abierta else cobre, 1.2 if abierta else 0.32)
	var obtenida := Flags.i().tiene("carcelluz.tesoro.llave")
	aviso.visible = Flags.i().tiene("carcelluz.sala_3.limpia") and not obtenida
	_tinte(llave, luz if obtenida else oro, 0.85)
	if aviso.visible:
		halo.light_energy = 1.5 + 0.35 * sin(Time.get_ticks_msec() * 0.003)

func _suelo(x: int, z: int) -> Vector3:
	return Terreno3D.centro_de(Vector2i(x,z), Terreno3D.alto_suelo + 0.065)

func _tinte(m: StandardMaterial3D, color: Color, intensidad: float) -> void:
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = intensidad

func _foco(p: Node3D, pos: Vector3, color: Color, radio: float, energia: float) -> OmniLight3D:
	var f := OmniLight3D.new()
	f.position = pos
	f.light_color = color
	f.omni_range = radio
	f.light_energy = energia
	f.shadow_enabled = false
	p.add_child(f)
	return f

func _sello(p: Node3D, pos: Vector3) -> void:
	_rombo(p, pos + Vector3.LEFT * 0.32, 0.35, llave)
	_trazo(p, pos, pos + Vector3.RIGHT * 0.72, llave)
	for x in [0.38, 0.64]:
		_trazo(p, pos + Vector3(x,0,0), pos + Vector3(x,0,0.22), llave)

func _rombo(p: Node3D, pos: Vector3, r: float, m: Material) -> void:
	var v := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for i in 4:
		_trazo(p, pos + v[i]*r, pos + v[(i+1)%4]*r, m)

func _trazo(p: Node3D, a: Vector3, b: Vector3, m: Material) -> void:
	var pieza := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.068, 0.016, a.distance_to(b))
	pieza.mesh = caja
	pieza.position = (a+b)*0.5
	pieza.rotation.y = atan2(b.x-a.x, b.z-a.z)
	pieza.material_override = m
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(pieza)
