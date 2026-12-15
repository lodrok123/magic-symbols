extends Node3D
## ENJAMBRE DE ABEJAS (13/12/2026, revisión de reactivos de Pablo: «un golpe con tierra haga temblar el árbol y tire la colmena con abejas»).
## No es un enemigo: es un efecto que vive `DURA` s. Unas abejas de primitivas zumban en órbita alrededor de un punto; si la jugadora está a menos de
## `RADIO_VE` u el enjambre va hacia ella (más despacio de lo que corre: se le escapa andando) y, mientras la tiene a `RADIO_PICA` u, la pica cada
## `CADA_PICA` s (`Jugador3D.recibir_dano`, `PICADURA` de daño). Al acabar el tiempo las abejas se dispersan hacia arriba y el nodo se libera.
## Sin clase global a propósito: se carga con `preload` (Colmena3D).

const DURA: float = 5.0
const N_ABEJAS: int = 11
const RADIO_VE: float = 4.5
const RADIO_PICA: float = 1.0
const VEL: float = 2.4                 ## u/s (la jugadora anda más deprisa)
const CADA_PICA: float = 1.0
const PICADURA: float = 2.0
const ALTO: float = 1.0                ## u sobre el suelo a la que zumba
const T_DISPERSA: float = 0.7

var jugador: Jugador3D = null          ## null = la del nivel (`Botin.jugador_de`)
var picaduras: int = 0                 ## veces que picó (las pruebas)
## 15/12 (idea «avispero», aceptada por Pablo): el enjambre va a por QUIEN TENGA MÁS CERCA, enemigos incluidos (`Combate3D`, grupo «combate3d»).
var picaduras_enemigos: int = 0        ## de ellas, las que fueron a un enemigo
var _t: float = 0.0
var _pica: float = 0.35
var _abejas: Array = []                ## [{nodo, radio, vel, fase, alto}]


static func soltar(padre: Node3D, punto: Vector3, p_jugador: Jugador3D = null) -> Node3D:
	if padre == null or not padre.is_inside_tree():
		return null
	var e: Node3D = (load("res://objetos/enjambre_abejas_3d.gd") as GDScript).new()
	e.name = "enjambre_abejas"
	e.set("jugador", p_jugador)
	padre.add_child(e)
	e.global_position = punto + Vector3(0.0, ALTO, 0.0)
	return e


func _ready() -> void:
	add_to_group("enjambre_abejas")
	var cuerpo := SphereMesh.new()
	cuerpo.radius = 0.055
	cuerpo.height = 0.15
	cuerpo.radial_segments = 6
	cuerpo.rings = 3
	var m_cuerpo := StandardMaterial3D.new()
	m_cuerpo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_cuerpo.albedo_color = Color(0.98, 0.66, 0.10)
	cuerpo.material = m_cuerpo
	var franja := SphereMesh.new()
	franja.radius = 0.06
	franja.height = 0.07
	franja.radial_segments = 6
	franja.rings = 2
	var m_franja := StandardMaterial3D.new()
	m_franja.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_franja.albedo_color = Color(0.13, 0.09, 0.05)
	franja.material = m_franja
	var ala := QuadMesh.new()
	ala.size = Vector2(0.16, 0.08)
	var m_ala := StandardMaterial3D.new()
	m_ala.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_ala.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
	m_ala.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_ala.cull_mode = BaseMaterial3D.CULL_DISABLED
	ala.material = m_ala
	for i in N_ABEJAS:
		var a := Node3D.new()
		var c := MeshInstance3D.new()
		c.mesh = cuerpo
		c.rotation.x = PI * 0.5
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(c)
		for z in [-0.03, 0.035]:
			var f := MeshInstance3D.new()
			f.mesh = franja
			f.rotation.x = PI * 0.5
			f.position.z = z
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(f)
		var w := MeshInstance3D.new()
		w.mesh = ala
		w.rotation.x = -PI * 0.5
		w.position.y = 0.06
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(w)
		add_child(a)
		_abejas.append({"nodo": a, "radio": 0.28 + 0.07 * float(i % 5), "vel": (5.0 + 0.9 * float(i % 4)) * (1.0 if i % 2 == 0 else -1.0),
			"fase": float(i) * 2.399963, "alto": 0.22 * sin(float(i) * 1.7)})
	_colocar(0.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURA + T_DISPERSA:
		queue_free()
		return
	if _t < DURA:
		var j: Jugador3D = jugador if jugador != null and is_instance_valid(jugador) else Botin.jugador_de(self)
		var blanco: Node3D = j if j != null and is_instance_valid(j) and not j.muerto else null
		var d_min: float = _plano_a(blanco) if blanco != null else INF
		for e in get_tree().get_nodes_in_group("combate3d"):
			if e is Combate3D and is_instance_valid(e) and not (e as Combate3D).muerto and _plano_a(e as Node3D) < d_min:
				blanco = e
				d_min = _plano_a(e as Node3D)
		if blanco != null:
			var hacia: Vector3 = blanco.global_position + Vector3(0.0, ALTO, 0.0) - global_position
			var plano := Vector3(hacia.x, 0.0, hacia.z)
			var d: float = plano.length()
			if d <= RADIO_VE and d > 0.05:
				global_position += plano / d * minf(VEL * delta, d)
				global_position.y = lerpf(global_position.y, blanco.global_position.y + ALTO, minf(1.0, delta * 4.0))
			_pica -= delta
			if d <= RADIO_PICA and _pica <= 0.0:
				_pica = CADA_PICA
				picaduras += 1
				if blanco is Combate3D:
					picaduras_enemigos += 1
					(blanco as Combate3D).recibir_golpe_cuerpo(plano / maxf(d, 0.05), PICADURA, 0.0)
				else:
					(blanco as Jugador3D).recibir_dano(PICADURA, global_position, true)
	_colocar(delta)


func _plano_a(n: Node3D) -> float:
	var v: Vector3 = n.global_position - global_position
	return Vector2(v.x, v.z).length()


func _colocar(_delta: float) -> void:
	var abre: float = 1.0 + 3.0 * clampf((_t - DURA) / T_DISPERSA, 0.0, 1.0)       # al final se abren y suben
	var sube: float = 2.2 * clampf((_t - DURA) / T_DISPERSA, 0.0, 1.0)
	var nace: float = clampf(_t / 0.35, 0.15, 1.0)                                   # salen del panal: empiezan apiñadas
	for ab in _abejas:
		var n: Node3D = ab["nodo"]
		var ang: float = float(ab["fase"]) + _t * float(ab["vel"])
		var r: float = float(ab["radio"]) * abre * nace
		var p := Vector3(cos(ang) * r, float(ab["alto"]) + 0.12 * sin(_t * 9.0 + float(ab["fase"])) + sube, sin(ang) * r)
		n.position = p
		n.rotation.y = -ang + (PI if float(ab["vel"]) < 0.0 else 0.0)
		n.scale = Vector3.ONE * (1.0 - 0.8 * clampf((_t - DURA) / T_DISPERSA, 0.0, 1.0))
