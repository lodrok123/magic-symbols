class_name BolaVeneno3D
extends Node3D

## LA BOLA DE VENENO DEL CHAMÁN (28/10; Pablo: ataque propio a distancia con el bastón, legible como la flecha del arquero): sale del orbe, va por un ARCO hasta donde estaba la jugadora
## al soltarla (tarda en llegar: si se mueve, falla) y estalla en un charco verde. Antes de salir marca en el suelo dónde va a caer (C3, `AvisoAtaque3D.circulo`, el mismo radio con el que luego
## comprueba el daño), y rodar en la ventana del aviso da el tiempo bruja (C4). Daño pequeño al caer (DANO) y VENENO (`Jugador3D.envenenar`: VENENO_DPS por segundo durante VENENO_S s, sin
## empuje ni invulnerabilidad). La burbuja del lanzador la para en el aire como a la flecha.
## F4 (29/10): al estallar deja además una NUBE DE VENENO (`NubeVeneno3D`, `T_NUBE` s, el mismo radio que el charco) que envenena a quien se quede dentro y se deja empujar por el viento o quemar por el fuego.

signal impacto(acerto: bool)
signal cayo(destino: Vector3)          ## 27/12: ha llegado al suelo (no si la paró la burbuja, la piedra o la guardia): el druida siembra ahí su seta

const DANO: float = 6.0
const VENENO_DPS: float = 3.0
const VENENO_S: float = 3.0
const RADIO: float = 0.9                       ## u: lo que cubre el charco (y el aviso)
const VEL: float = 5.0                         ## u/s a lo largo del tiro
const T_MIN: float = AvisoAtaque3D.T_MIN + 0.2 ## s mínimos de vuelo (que el aviso se lea)
const ALTURA_ARCO: float = 0.22                ## el arco sube esto × la distancia (máx ALTURA_ARCO_MAX)
const ALTURA_ARCO_MAX: float = 1.6
const COLOR: Color = Color(0.55, 0.92, 0.3)
const T_CHARCO: float = 0.7
const T_NUBE: float = 3.0                      ## s que dura la nube que deja
const VAINA_DRUIDA = preload("res://presentacion/vfx/toy/veneno_bola_vfx.gd")

var dueno: Node3D = null
var jugador: Jugador3D = null
var lanz: Lanzador3D = null
var origen: Vector3 = Vector3.ZERO
var destino: Vector3 = Vector3.ZERO             ## donde cae (a ras del suelo de la jugadora)
var t_vuelo: float = 1.0
var t: float = 0.0
var aviso: AvisoAtaque3D = null
var parada: bool = false
var llego: bool = false
var acerto: bool = false
var t_nube: float = T_NUBE                          ## 27/12: s que dura SU nube (la del druida goblin, 6)
var pila_s: float = 0.0                             ## 27/12: > 0, deja una pila de veneno de estos segundos (druida)
var alto_arco: float = -1.0                         ## 27/12: ≥ 0, altura del arco de ESTE tiro (para salvar un muro); -1 = la de siempre
var aspecto_druida: bool = false                    ## 27/12: tres anillos en vez del círculo naranja, e `ImpactoVeneno` al caer (ver `vestir_druida`)
var anillos: AvisoAnillosVeneno = null
var _malla: Node3D = null                           ## el cuerpo del vfx (núcleo + halo): se oculta al caer
var vfx: NaturalezaProyectilToy = null
var _luz: OmniLight3D = null


## Lanza una bola de `p_origen` a `p_destino` (mundo). `p_dueno` = el chamán; devuelve la bola.
static func lanzar(en: Node, p_origen: Vector3, p_destino: Vector3, p_dueno: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D = null) -> BolaVeneno3D:
	var b := BolaVeneno3D.new()
	b.name = "BolaVeneno"
	b.dueno = p_dueno
	b.jugador = p_jugador
	b.lanz = p_lanz
	b.origen = p_origen
	b.destino = p_destino
	b.t_vuelo = maxf(p_origen.distance_to(p_destino) / VEL, T_MIN)
	en.add_child(b)
	b.global_position = p_origen
	b._construir()
	b.aviso = AvisoAtaque3D.circulo(en, Vector3(p_destino.x, p_destino.y, p_destino.z), RADIO, b.t_vuelo, p_dueno)
	return b


## 27/12: la bola del druida se ve distinta. El `AvisoAtaque3D` sigue ahí, sin dibujarse: manda en la esquiva a tiempo y en el sonido; los anillos duran y miden lo mismo.
func vestir_druida() -> void:
	aspecto_druida = true
	if vfx != null:          # 27/12: su bola es una vaina de esporas, no la de hojas del chamán
		vfx.queue_free()
		vfx = null
		var vaina: Node3D = VAINA_DRUIDA.new()
		vaina.name = "Vaina"
		add_child(vaina)
		_malla = vaina
	if aviso != null and is_instance_valid(aviso):
		aviso.visible = false
		anillos = AvisoAnillosVeneno.crear(get_parent(), destino, RADIO, t_vuelo)


func _construir() -> void:
	# 5/11: aspecto de naturaleza (NaturalezaProyectilToy): núcleo claro, cuerpo verde, estela que sigue el arco y hojas que caen. La lógica no cambia.
	vfx = NaturalezaProyectilToy.new()
	vfx.name = "Vfx"
	add_child(vfx)
	vfx.montar(COLOR, destino.y)
	_malla = vfx.cuerpo
	_luz = OmniLight3D.new()
	_luz.light_color = COLOR
	_luz.light_energy = 1.2
	_luz.omni_range = 2.0
	_luz.shadow_enabled = false
	add_child(_luz)


## Punto del arco a la fracción `k` (0..1).
func punto_en(k: float) -> Vector3:
	var p: Vector3 = origen.lerp(destino, k)
	var h: float = alto_arco if alto_arco >= 0.0 else minf(ALTURA_ARCO * origen.distance_to(destino), ALTURA_ARCO_MAX)
	p.y += 4.0 * h * k * (1.0 - k)
	return p


func _physics_process(delta: float) -> void:
	if llego:
		return
	t += delta
	var k: float = clampf(t / t_vuelo, 0.0, 1.0)
	var p: Vector3 = punto_en(k)
	global_position = p
	if lanz != null and is_instance_valid(lanz) and k < 1.0:
		if lanz.burbuja_contiene(p):
			parada = true
			lanz.burbuja_recibe("", p, dueno as Combate3D)
			_terminar(false)
			return
		if lanz.piedra_contiene(p):                       # 7/12/2026 (Pablo): la piedra de tierra que levita junto a la jugadora la para en el aire (sin daño, sin veneno, sin nube)
			parada = true
			_terminar(false)
			return
		var gj: Guardia = lanz.guardia_alzada()           # 5/12: la guardia de la jugadora la para en el aire y gasta su daño de aguante (sin veneno, sin nube)
		if gj != null and gj.contiene(p):
			parada = true
			gj.proyectil_simple(DANO, origen, "bola de veneno", p)
			_terminar(false)
			return
	if k >= 1.0:
		_caer()


func _caer() -> void:
	llego = true
	Sfx3D.play(self, "veneno_charco")     # 13/11 (pack de magia): antes no sonaba
	if jugador != null and is_instance_valid(jugador) and not jugador.muerto:
		var d := Vector2(jugador.position.x - destino.x, jugador.position.z - destino.z)
		if d.length() <= RADIO and absf(jugador.position.y - destino.y) < Terreno3D.ALTO_NIVEL * 0.9:
			acerto = true
			Combate3D.golpe_sumicio(jugador, DANO, global_position, "veneno")
			if Chaman3D.CHAMAN_V2 or pila_s > 0.0:
				jugador.envenenar_pila(pila_s)         # 6/11: una pila más (se acumulan hasta 3; ver Jugador3D.envenenar_pila)
			else:
				jugador.envenenar(VENENO_DPS, VENENO_S)
	PlayLog.event("bola_veneno", {"acierta": acerto})
	_dejar_nube()
	if aspecto_druida and get_parent() != null:
		ImpactoVeneno.crear(get_parent(), destino, RADIO)
	cayo.emit(destino)
	_terminar(true)


## F4: la nube cuelga del padre de la bola (la bola se libera al acabar el charco; la nube no).
func _dejar_nube() -> void:
	var padre: Node = get_parent()
	if padre == null:
		return
	var nube: NubeVeneno3D = NubeVeneno3D.crear(padre, Vector3(destino.x, destino.y, destino.z), t_nube, RADIO / Terreno3D.casilla, jugador)
	if aspecto_druida:
		nube.vestir_druida()


func _terminar(charco: bool) -> void:
	llego = true
	if _malla != null:
		if _malla.has_method("apagar"):
			_malla.call("apagar")          # la vaina del druida: se va ella y su reguero termina solo
		else:
			_malla.visible = false
	if _luz != null:
		_luz.visible = false
	if aviso != null and is_instance_valid(aviso) and parada:
		aviso.cancelar()
	if anillos != null and is_instance_valid(anillos) and parada:
		anillos.cancelar()
	if charco and not aspecto_druida:
		_charco()
	var espera: float = T_CHARCO + 0.1
	if vfx != null:
		if charco:
			vfx.estallar(destello_pos())
		else:
			vfx.dispersar(global_position)
		espera = maxf(espera, vfx.restante() + 0.1)      # las hojas del estallido terminan de caer antes de liberar la bola
	impacto.emit(acerto)
	var tw: Tween = create_tween()
	tw.tween_interval(espera)
	tw.tween_callback(queue_free)


func destello_pos() -> Vector3:
	return Vector3(destino.x, destino.y + 0.05, destino.z)


func _charco() -> void:
	# 5/11: disco redondo y blando (antes un cuadrado liso con aditivo): mismo radio, mismo tiempo, mismo verde de la bola
	var disco := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(RADIO * 2.0, RADIO * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	disco.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://presentacion/vfx/toy/naturaleza_blob.gdshader") as Shader
	m.set_shader_parameter("cartel", false)
	m.set_shader_parameter("nucleo", 0.0)
	m.set_shader_parameter("blandura", 0.45)
	m.set_shader_parameter("modulo", Color(COLOR.r * 0.8, COLOR.g * 0.9, COLOR.b * 0.9, 0.5))
	disco.material_override = m
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disco)
	disco.top_level = true
	disco.global_position = Vector3(destino.x, destino.y + 0.06, destino.z)
	disco.scale = Vector3(0.4, 1, 0.4)
	var tw: Tween = disco.create_tween()
	tw.set_parallel(true)
	tw.tween_property(disco, "scale", Vector3.ONE, 0.2)
	tw.tween_method(func(a: float) -> void: m.set_shader_parameter("modulo", Color(COLOR.r * 0.8, COLOR.g * 0.9, COLOR.b * 0.9, a)), 0.5, 0.0, T_CHARCO)
