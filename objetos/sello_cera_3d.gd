extends "res://objetos/pieza_reactiva_3d.gd"
## El impacto inicial no funde la cera. Solo cuenta el tiempo de contacto que
## entrega el lanzador durante el sostén. Al salir del nivel se olvida el calor,
## pero la cera ya derretida queda en el suelo aunque falte recoger el botín.

const ESPERA := 0.4
const ENFRIAMIENTO := 0.5
var umbral: float
var bandera: String
var calor := 0.0
var fundida := false
var _espera := 0.0
var _capa := Node3D.new()
var _charco := Node3D.new()
var _gotas: Array[MeshInstance3D] = []
var _material := StandardMaterial3D.new()
var _alto := 0.0
var _pasador := MeshInstance3D.new()
var _cierre: Vector3
var _suelo: Vector3

func preparar(dosis: float, flag: String, modelo: Node3D) -> void:
	umbral = dosis
	bandera = flag
	monitoring = false
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var ancho := Terreno3D.casilla * 0.8
	caja.size = Vector3(ancho, maxf(2.0, Terreno3D.ALTO_NIVEL), ancho)
	forma.shape = caja
	forma.position.y = caja.size.y * 0.5
	add_child(forma)
	var limites := Pieza3D._caja(modelo, Transform3D.IDENTITY) if modelo != null else AABB()
	if not limites.has_volume():
		limites = AABB(Vector3(-0.55, 0, -0.4), Vector3(1.1, 0.75, 0.8))
	_dibujar(limites)
	actualizar(false, false)

func actualizar(presente: bool, abierto: bool) -> void:
	visible = presente
	fundida = abierto or (bandera != "" and Flags.i().tiene(bandera))
	collision_layer = Lanzador3D.CAPA_REACTIVO if presente and not fundida else 0
	calor = umbral if fundida else 0.0
	_espera = 0.0
	_capa.visible = not fundida
	_pasador.position = _suelo if fundida else _cierre
	_pasador.rotation.z = 0.25 if fundida else 0.0
	set_process(false)
	_refrescar()

func spell_reacts(_runa: RuneData, _dir: Vector3, h: Hechizo = null) -> bool:
	return visible and not fundida and h != null and ((h.haz and h.elemento == "fuego") or _la_enfria(h))

## 22/12 (química, `agua_enfria_cera`): el agua o el frío cuajan de golpe la cera a medio fundir.
func _la_enfria(h: Hechizo) -> bool:
	return calor > 0.0 and Materia.via(Materia.de(h)) in ["agua", "hielo"] and preload("res://mundo/quimica_entorno_3d.gd").vale("agua_enfria_cera")

func on_spell_hit(_runa: RuneData, _dir: Vector3, h: Hechizo = null) -> void:
	if not fundida and h != null and _la_enfria(h):
		calor = 0.0
		_espera = 0.0
		_refrescar()
		VfxReaccion3D.vapor(self, global_position + Vector3(0.0, 0.7, 0.0), 0.9)
		Sfx.play(self, "agua")
	elif not fundida and h != null and not h.haz:
		Sfx.play(self, "golpe_sordo")

func calentar(segundos: float, elemento: String) -> void:
	if elemento != "fuego" or segundos <= 0.0 or fundida or not visible:
		return
	calor = minf(umbral, calor + segundos)
	if calor >= umbral - 0.000001:
		if bandera != "":
			Flags.i().poner(bandera)
		if not fundida:
			actualizar(true, true)
		_pasador.position = _cierre
		_pasador.rotation.z = 0.0
		var caida := create_tween().set_parallel(true)
		caida.tween_property(_pasador, "position", _suelo, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		caida.tween_property(_pasador, "rotation:z", 0.25, 0.28)
		caida.chain().tween_callback(func() -> void: Sfx.play(self, "cofre_tapa"))
		var lz := get_tree().get_first_node_in_group("spellcaster")
		if lz != null and lz.has_method("avisar"):
			lz.call("avisar", "La cera se ha fundido. Acércate y pulsa E para abrir.", Color("ffdb83"))
		return
	_espera = ESPERA
	set_process(true)
	_refrescar()

func _process(delta: float) -> void:
	var enfriar := maxf(0.0, delta - _espera)
	_espera = maxf(0.0, _espera - delta)
	if enfriar > 0.0:
		calor = maxf(0.0, calor - ENFRIAMIENTO * enfriar)
		_refrescar()
		if calor == 0.0:
			set_process(false)

func _gota(padre: Node3D, pos: Vector3, tam: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radial_segments = 12
	esfera.rings = 6
	esfera.height = 1.0
	m.mesh = esfera
	m.material_override = _material
	m.position = pos
	m.scale = tam
	padre.add_child(m)
	return m

func _dibujar(caja: AABB) -> void:
	_material.roughness = 0.35
	_material.emission_enabled = true
	add_child(_capa)
	add_child(_charco)
	_alto = caja.end.y
	var x := caja.get_center().x
	var z := caja.end.z
	var ancho := caja.size.x
	_cierre = Vector3(x, _alto * 0.55, z + 0.065)
	_suelo = Vector3(x, 0.085, z + 0.19)
	var barra := BoxMesh.new()
	barra.size = Vector3(ancho * 0.55, 0.075, 0.075)
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color("69432a")
	hierro.metallic = 0.6
	barra.material = hierro
	_pasador.mesh = barra
	add_child(_pasador)
	_gota(_capa, Vector3(x, _alto, caja.get_center().z), Vector3(ancho * 0.93, 0.16, caja.size.z * 1.12))
	_gota(_capa, Vector3(x, _alto * 0.8, z - 0.065), Vector3(ancho * 0.47, _alto * 0.64, 0.26))
	for i in range(5):
		var dx := (i - 2) * ancho * 0.145
		_gotas.append(_gota(_capa, Vector3(x + dx, _alto, z), Vector3(0.12, 0.1, 0.12)))
	_charco.position = Vector3(x, 0.025, z)
	_gota(_charco, Vector3.ZERO, Vector3(ancho * 1.2, 0.05, 0.43))
	_gota(_charco, Vector3(-ancho * 0.24, 0, 0.18), Vector3(ancho * 0.52, 0.04, 0.33))

func _refrescar() -> void:
	var t := calor / umbral
	_material.albedo_color = Color("e99b26").lerp(Color("ffdf73"), t)
	_material.emission = Color("ff9f21")
	_material.emission_energy_multiplier = 0.12 if fundida else 0.18 + 1.6 * t
	_charco.visible = t > 0.0
	_charco.scale = Vector3.ONE * (0.15 + 0.85 * t)
	for i in range(_gotas.size()):
		var largo := _alto * (0.25 + 0.1 * (i % 2) + t * (0.7 - 0.1 * (i % 3)))
		_gotas[i].scale.y = largo
		_gotas[i].position.y = _alto - largo * 0.5

