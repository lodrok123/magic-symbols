class_name TinteroSavia3D
extends Node3D

## EL TINTERO DE SAVIA (10/12/2026; pieza `tintero` de Puzle3D: `; pieza <id> tintero <x> <y> vena=<id> glifo=<id del libro> abierto=<flag>`). PRIMERA PASADA de la sala
## «La vena recta» (docs/CONCEPTOS_SALA_HAZ_2026-12-10.md, concepto 1): la pila de piedra al final de la vena, donde los aprendices de escriba mojaban la pluma.
##
## QUÉ ES: una pila de piedra (base, aro grueso y una superficie oscura y vacía) con el FRENTE TALLADO (una placa con un surco horizontal, el trazo del haz, que se
## enciende al llenarse). Sólida (cilindro). Su base de piedra es la de la pila del rostro de Giamonios (objetos/rostro_giamonios_3d.gd), más pequeña.
##
## QUÉ HACE: con E (o la acción `usar` del mapa) pide a su `vena` que se llene; cuando la savia llega, el tintero se llena (la superficie sube y se pone roja, con un latido)
## y da `glifo` con LA MISMA ceremonia que un cofre con `glifo=` (CeremoniaCofre3D / SecuenciaCofreLegendario3D, sin cofre: cámara, luz, runa, libro, escritura y aviso
## «Runa inscrita»). Si ya se tiene el glifo, la ceremonia no lo duplica (Repertoire.conseguir_sigil). Una sola vez: `abierto=<flag>` se pone al acabar; si ya está puesta al
## montar, el tintero nace lleno, la vena encendida y el glifo (de otra partida) vuelve a ser tuyo, como en CofrePuzle.arrancar.
## Sin `glifo`: solo se llena. Sin `vena`: se llena sin esperar a nadie.
##
## Señal `escrito` (la runa ya está en el libro) · `lleno` (la superficie ya está roja) · condición `escrito` (`escrito_ya`).

signal lleno
signal escrito

const TEX_ROCA := "res://arte/lostcave/texturas/M_Tunnel_roca.png"      ## del pack Lost Cave (no viaja en git): sin ella, la piedra sale lisa
const RADIO: float = 0.78
const ALTO: float = 0.62
const T_LLENA: float = 1.0              ## s que tarda la superficie en subir y ponerse roja
const COLOR_VACIO := Color(0.06, 0.04, 0.04)
const COLOR_LLENO := Color(0.82, 0.08, 0.10)
const BRILLO_SAVIA: float = 0.38          ## luz propia de la savia llena (el sombreador la reparte: más en los hilos claros)
const ALCANCE: float = 2.7

var celda: Vector2i = Vector2i.ZERO
var glifo: String = ""
var flag_abierto: String = ""
var mundo: Variant = null
var vena: VenaSavia3D = null            ## la que llena (la enlaza Puzle3D)
var escrito_ya: bool = false            ## condición `escrito`: la runa ya se dio
var esta_lleno: bool = false            ## la superficie ya está roja
var pidiendo: bool = false              ## E pulsada: esperando a la vena, llenándose o en plena ceremonia
var secuencia: CeremoniaCofre3D = null
var cuenta: Dictionary = {}
var _t_llena: float = -1.0
var _superficie: MeshInstance3D = null
var _mat_super: ShaderMaterial = null     ## 13/12: savia líquida (presentacion/savia_liquida.gdshader); antes, un rojo plano con emisión
var _mat_surco: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _t: float = 0.0


func preparar(p_celda: Vector2i, p_glifo: String = "", p_flag: String = "", p_mundo: Variant = null) -> void:
	celda = p_celda
	glifo = p_glifo
	flag_abierto = p_flag
	mundo = p_mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group("tintero_savia")
	add_to_group("e_cofre")                # CargarObjeto3D: E usa el tintero antes que coger un jarrón, como con el cofre
	_montar()


## Segunda pasada (la llama Puzle3D._enlazar, con la vena ya enlazada): una partida cargada con el tintero escrito lo deja lleno y la vena encendida.
func arrancar() -> void:
	if flag_abierto != "" and Flags.i().tiene(flag_abierto):
		escrito_ya = true
		_poner_lleno(1.0)
		if vena != null:
			vena.llenar_ya()
		if glifo != "":
			Repertoire.unlock_sigil(glifo)       # el glifo que dio este tintero ya es tuyo


func _montar() -> void:
	var roca := StandardMaterial3D.new()
	if ResourceLoader.exists(TEX_ROCA):
		roca.albedo_texture = load(TEX_ROCA) as Texture2D
	roca.albedo_color = Color(0.95, 0.9, 0.84)
	roca.uv1_triplanar = true
	roca.uv1_world_triplanar = true
	roca.uv1_scale = Vector3.ONE * 0.9
	roca.roughness = 0.95
	var base := CylinderMesh.new()
	base.top_radius = RADIO * 0.9
	base.bottom_radius = RADIO * 1.02
	base.height = ALTO * 0.6
	base.radial_segments = 28
	var mb := MeshInstance3D.new()
	mb.name = "Base"
	mb.mesh = base
	mb.material_override = roca
	add_child(mb)
	mb.position = Vector3(0.0, ALTO * 0.3 - 0.03, 0.0)
	var aro := TorusMesh.new()
	aro.inner_radius = RADIO * 0.66
	aro.outer_radius = RADIO
	aro.rings = 32
	aro.ring_segments = 12
	var ma := MeshInstance3D.new()
	ma.name = "Aro"
	ma.mesh = aro
	ma.material_override = roca
	add_child(ma)
	ma.position = Vector3(0.0, ALTO * 0.62, 0.0)
	ma.scale = Vector3(1.0, ALTO * 2.6, 1.0)
	# Superficie: un disco que sube de «vacío» (hundido y oscuro) a «lleno» (a ras del aro y rojo).
	var disco := CylinderMesh.new()
	disco.top_radius = RADIO * 0.72
	disco.bottom_radius = RADIO * 0.72
	disco.height = 0.03
	disco.radial_segments = 32
	_superficie = MeshInstance3D.new()
	_superficie.name = "Superficie"
	_superficie.mesh = disco
	# 13/12 (Pablo: «Revisar el shader de la savia»): líquido carmesí que se remueve, con hilos claros, menisco y reflejo; `lleno` y `brillo` lo gobiernan.
	_mat_super = ShaderMaterial.new()
	_mat_super.shader = preload("res://presentacion/savia_liquida.gdshader")
	_mat_super.set_shader_parameter("poso", COLOR_VACIO)
	_mat_super.set_shader_parameter("radio", RADIO * 0.72)
	_mat_super.set_shader_parameter("lleno", 0.0)
	_mat_super.set_shader_parameter("brillo", 0.0)
	_superficie.material_override = _mat_super
	_superficie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_superficie)
	# El frente tallado (hacia el sur, que es lo que ve la cámara): placa de piedra con un surco horizontal, el trazo del haz, y dos hojillas.
	var placa := MeshInstance3D.new()
	placa.name = "FrenteTallado"
	var caja := BoxMesh.new()
	caja.size = Vector3(0.62, 0.34, 0.07)
	placa.mesh = caja
	placa.material_override = roca
	add_child(placa)
	placa.position = Vector3(0.0, ALTO * 0.36, RADIO * 0.93)
	_mat_surco = StandardMaterial3D.new()
	_mat_surco.albedo_color = Color(0.10, 0.06, 0.06)
	_mat_surco.emission_enabled = true
	_mat_surco.emission = COLOR_LLENO
	_mat_surco.emission_energy_multiplier = 0.0
	var surco := MeshInstance3D.new()
	surco.name = "SurcoTrazo"
	var sc := BoxMesh.new()
	sc.size = Vector3(0.46, 0.035, 0.03)
	surco.mesh = sc
	surco.material_override = _mat_surco
	add_child(surco)
	surco.position = Vector3(0.0, ALTO * 0.36, RADIO * 0.93 + 0.045)
	for k in [-1.0, 1.0]:
		var hoja := MeshInstance3D.new()
		hoja.name = "Hojilla%s" % ("A" if k < 0.0 else "B")
		var hb := BoxMesh.new()
		hb.size = Vector3(0.05, 0.14, 0.03)
		hoja.mesh = hb
		hoja.material_override = roca
		add_child(hoja)
		hoja.position = Vector3(float(k) * 0.23, ALTO * 0.36 + 0.09, RADIO * 0.93 + 0.045)
		hoja.rotation.z = float(k) * 0.35
	# Luz roja suave, que solo vale cuando está lleno.
	_luz = OmniLight3D.new()
	_luz.name = "LuzSavia"
	_luz.light_color = Color(0.95, 0.18, 0.16)
	_luz.light_energy = 0.0
	_luz.omni_range = 3.0
	_luz.omni_attenuation = 1.2
	_luz.shadow_enabled = false
	_luz.light_specular = 0.0
	add_child(_luz)
	_luz.position = Vector3(0.0, ALTO + 0.45, 0.0)
	# Cuerpo sólido.
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "CuerpoTintero"
	var f := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = RADIO
	cil.height = ALTO
	f.shape = cil
	cuerpo.add_child(f)
	add_child(cuerpo)
	cuerpo.position = Vector3(0.0, ALTO * 0.5, 0.0)
	_poner_lleno(0.0)
	cuenta = {"base": 1, "aro": 1, "superficie": 1, "frente": 1, "cuerpo": 1}


## 0 = vacío (hundido, oscuro) … 1 = lleno (a ras, rojo, con el trazo encendido).
func _poner_lleno(f: float) -> void:
	esta_lleno = f >= 1.0
	if _superficie != null:
		_superficie.position = Vector3(0.0, lerpf(ALTO * 0.42, ALTO * 0.8, f), 0.0)
		_mat_super.set_shader_parameter("lleno", f)
		_mat_super.set_shader_parameter("brillo", BRILLO_SAVIA * f)
		_mat_surco.emission_energy_multiplier = 2.2 * f
		_luz.light_energy = 0.6 * f


func _process(delta: float) -> void:
	_t += delta
	if _t_llena >= 0.0:
		_t_llena += delta
		var f: float = clampf(_t_llena / T_LLENA, 0.0, 1.0)
		_poner_lleno(f)
		if f >= 1.0:
			_t_llena = -1.0
			lleno.emit()
			_tras_llenarse()
	elif esta_lleno:
		var lat: float = 0.5 + 0.5 * sin(_t * 1.6)
		_mat_super.set_shader_parameter("brillo", BRILLO_SAVIA * (0.75 + 0.45 * lat))
		_luz.light_energy = 0.45 + 0.3 * lat


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or escrito_ya or pidiendo:
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), mundo)
	if j == null:
		return
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	if d.length() > ALCANCE:
		return
	if usar():
		get_viewport().set_input_as_handled()


## E / acción `usar`: pide a la vena que se llene (si no lo está) y, cuando llega, llena el tintero y da el glifo. false si ya está escrito o ya se pidió.
func usar() -> bool:
	if escrito_ya or pidiendo:
		return false
	pidiendo = true
	if vena == null or vena.llena_ya:
		_empezar_a_llenar()
	else:
		if not vena.llena.is_connected(_empezar_a_llenar):
			vena.llena.connect(_empezar_a_llenar, CONNECT_ONE_SHOT)
		if not vena.corriendo:
			vena.llenar()
	return true


func _empezar_a_llenar() -> void:
	_t_llena = 0.0


## La superficie ya está roja: da el glifo con la ceremonia del cofre (sin cofre), o solo lo apunta si no hay glifo.
func _tras_llenarse() -> void:
	if glifo == "":
		_al_escribir()
		return
	var seq := SecuenciaCofreLegendario3D.new()
	seq.name = "Secuencia"
	seq.calidad = "legendario"
	seq.recompensa_lista.connect(_al_escribir, CONNECT_ONE_SHOT)
	add_child(seq)
	if not seq.iniciar(self, null, mundo as Object, glifo):
		# Otra ceremonia en marcha o sin árbol: sin ella, el mismo efecto sobre el libro y la flag (lo que hace CeremoniaCofre3D._confirmar).
		seq.queue_free()
		if Repertoire.conseguir_sigil(glifo):
			var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
			if lz != null and lz.has_method("avisar"):
				lz.call("avisar", "Runa inscrita: " + Sigils.nombre_visible(glifo), Color(1.0, 0.9, 0.6))
		Flags.i().poner(Puzle3D.FLAG_GLIFO_GANADO + glifo)
		_al_escribir()
		return
	secuencia = seq


func _al_escribir() -> void:
	escrito_ya = true
	pidiendo = false
	if flag_abierto != "":
		Flags.i().poner(flag_abierto)
	escrito.emit()
