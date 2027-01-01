# Reactivo3D · tinaja: llenarse, inclinarse y verter (chorro, charco, arroyo, gotas), volcarla con tierra y el material del agua que corre.
extends "res://objetos/reactivo/reactivo_mecanismos.gd"

## --- Tinaja de ruinas (10/10): vacía → llenándose → vertiendo ---
## Medidas en unidades de juego, en el espacio local del reactivo (la pieza mide 1,5 de alto y mira hacia +Z con giro 0).
## Medidas sobre el modelo (ruinas_agua.glb, ×2,70): el pico es la muesca del borde. Si cambias la pieza, mídelas de nuevo.
const BOCA_PICO: Vector3 = Vector3(0.16, 1.1, 0.52)      ## por dónde se derrama, con la tinaja SIN inclinar

## La boca está medida sobre la malla (10/10, mapa de alturas visto desde arriba): el borde es un anillo casi plano, inclinado ~17° hacia
## +X, con plano y = -0,288 x - 0,095 z + 1,396. La tinaja es un cuello abierto y hueco (el interior se ve opaco).
const BOCA_CENTRO: Vector3 = Vector3(0.254, 1.307, 0.158)   ## centro del borde de la boca, sobre el plano del anillo

const BOCA_RADIO: float = 0.26                              ## radio del borde exterior (por donde se derrama al inclinar)

const BOCA_NORMAL: Vector3 = Vector3(0.288, 1.0, 0.095)     ## normal del plano del borde (sin normalizar): el cuello apunta así

const AGUA_RADIO: float = 0.19                              ## el agua de dentro: un disco algo más ancho que el hueco (~0,17): lo recortan las paredes del cuello (15/10: antes 0,15)…

const AGUA_PROFUNDIDAD: float = 0.14                        ## …como mucho a esta profundidad bajo el borde (con la tinaja sin llenar del todo)…

const AGUA_PROFUNDIDAD_MIN: float = 0.02                    ## …y como poco a esta: el agua llega casi al borde.

const VUELO_Z: float = 0.4                               ## velocidad horizontal del chorro al salir (u/s)

const GRAVEDAD_CHORRO: float = 9.8

const SUELO_CHORRO: float = 0.05                         ## altura a la que termina el chorro

const T_LLENADO: float = 1.6                             ## s que tarda en llenarse antes de inclinarse

## Inclinación (encargo de Pablo): de 90° a 135°, es decir 45° MÁS sobre la pose de reposo. INCLINA_DESDE/HASTA solo importan por su
## diferencia; INCLINA_SENTIDO la multiplica (0,5 = la mitad). HACIA QUÉ LADO se inclina lo decide INCLINA_HACIA (abajo).
const INCLINA_DESDE: float = 90.0

const INCLINA_HASTA: float = 135.0

const INCLINA_SENTIDO: float = 0.5

## Hacia dónde se inclina y vierte, en el espacio LOCAL de la tinaja (la pieza mira a +Z con giro 0; su izquierda es +X):
## (1, 0, 0) = su izquierda (el valor de Pablo) · (0, 0, 1) = hacia delante (como antes) · (-1, 0, 0) = su derecha · (0, 0, -1) = atrás.
## Va con el giro de la pieza (`; giro x y grados` en el mapa): con giro 180 la izquierda de la tinaja es el OESTE del mapa.
## El chorro, las gotas, el arroyo y la casilla donde empieza el canal (`_montar_canal`) siguen esta dirección.
const INCLINA_HACIA: Vector3 = Vector3(1.0, 0.0, 0.0)

const T_INCLINA: float = 1.2                             ## s que dura la inclinación

const PIVOTE_TINAJA: Vector3 = Vector3(0.0, 0.55, 0.0)   ## centro de la panza: la tinaja gira alrededor de este punto

const T_CAUDAL: float = 2.2                              ## s que tarda el arroyo en llegar a su tamaño

const ARROYO_HASTA: float = S * 0.5                      ## el arroyo llega hasta el borde de la casilla de delante (donde empieza el canal)

const ARROYO_ANCHO: float = 0.42

## Velocidad del arroyo (u/s). Tarda lo que mide el trecho entre donde cae el chorro y el borde del canal (máximo T_CAUDAL, mínimo 0,15 s);
## si el chorro ya cae DENTRO de la casilla del canal (tinaja movida hacia ella) no hay arroyo y el canal empieza a llenarse al instante.
const VEL_ARROYO: float = 0.6

const COLOR_AGUA: Color = Color(0.35, 0.66, 0.95, 0.85)

## Brillo de la tinaja al recibir agua (feedback): sube a BRILLO_PICO (energía de emisión) en T_BRILLO s al empezar a llenarse, se queda
## suave mientras vierte y se apaga solo. Sutil: con el color del agua y poca energía.
const COLOR_BRILLO: Color = Color(0.5, 0.8, 1.0)

const BRILLO_PICO: float = 0.9

const BRILLO_REPOSO: float = 0.35                        ## fracción del pico que se mantiene mientras se llena

const T_BRILLO: float = 0.35

const T_BRILLO_FIN: float = 1.6                          ## s que tarda en apagarse una vez que vierte

## Agua que fluye (sin cálculo de fluidos: franjas que corren por la superficie). `por_x`: la corriente va por U en vez de V.
## Se comparte con los canales del suelo (la tubería abierta).
const CODIGO_CAUDAL: String = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 color : source_color = vec4(0.35, 0.66, 0.95, 0.85);
uniform float velocidad = 2.5;
uniform float frecuencia = 6.0;
uniform bool por_x = false;
uniform bool opaco = false;
// 10/10 (canal): para que las franjas sigan sin salto de una tira a la siguiente, `u` se mide en unidades de mundo: UV * `largo` +
// `fase` (lo que lleva recorrido el agua antes de esta tira). Por defecto (largo 1, fase 0) es el de siempre.
uniform float largo = 1.0;
uniform float fase = 0.0;
uniform float desv_ini = 0.0;       // fracción de la tira (al principio) donde el agua se desvanece desde cero
uniform float desv_fin = 0.0;       // fracción al final donde se desvanece hasta cero (el río que entra en el lago)
void fragment() {
	float u = por_x ? UV.x : UV.y;
	float v = por_x ? UV.y : UV.x;
	float uw = u * largo + fase;
	float franja = sin((uw * frecuencia - TIME * velocidad) * 6.2832) * 0.5 + 0.5;
	float onda = sin((v * 5.0 + uw * 3.0 - TIME * 0.6) * 6.2832) * 0.5 + 0.5;
	float k = clamp(franja * 0.6 + onda * 0.4, 0.0, 1.0);
	ALBEDO = mix(color.rgb, vec3(0.9, 0.97, 1.0), k * 0.55);
	ALPHA = opaco ? 1.0 : color.a * (0.7 + 0.3 * k);
	if (desv_ini > 0.0) { ALPHA *= smoothstep(0.0, desv_ini, u); }
	if (desv_fin > 0.0) { ALPHA *= 1.0 - smoothstep(1.0 - desv_fin, 1.0, u); }
}
"""

var _gotas: GPUParticles3D = null        ## tinaja: gotas finas que salen hacia abajo (casi solo Y, muy poco X y Z)

var _chorro: Array = []                  ## tramos del chorro (MeshInstance3D), se enseñan de arriba abajo

var _chorro_gotas: Variant = null        ## 11.18: el chorro de gotas (GPUParticles3D) que sustituye a los cilindros, o null

var _snd_agua_cae: AudioStreamPlayer3D = null   ## 15/10 (Pablo): el agua cayendo en bucle mientras la tinaja vierte (Sfx3D); se corta en `dejar_de_verter`

var _charco: MeshInstance3D = null            ## 15/10: el charco de agua donde cae el chorro (crece al empezar a verter, se quita al dejar de verter)

var _chorro_sustituido: bool = false

var _vertido_parado: bool = false      ## 13/10: `dejar_de_verter` ya se ha llamado (puzzle resuelto)

const R_GOTAS_TINAJA: float = 0.12       ## radio visual del hilo de agua de la tinaja (u)

const CHARCO_RADIO: float = 0.3          ## 15/10 (Pablo): charco redondo donde cae el chorro, para que el agua no salga de la nada; cabe en el hueco del canal (~0,8 de ancho)

const CHARCO_ALTO: float = 0.16          ## altura sobre el suelo: justo encima del fondo del hueco del canal (FONDO_CANAL 0,11), para que no lo tape la piedra

var _punto_caida: Vector3 = Vector3.ZERO     ## local: donde cae el chorro

var _arroyo: Node3D = null               ## pivote en el punto de caída; su escala Z es lo que avanza el arroyo

var _tira: PlaneMesh = null              ## la tira del arroyo (su largo se ajusta con ajustar_arroyo)

var _tira_mi: MeshInstance3D = null

var _dist_arroyo: float = 1.0           ## trecho real (u) del chorro al borde del canal; ≤ 0,15 = el chorro cae ya dentro del canal

var _t_salp: Timer = null

static var _sombreado_caudal: Shader = null

const ENTRADA_CHORRO: float = 0.2         ## 11/10: cuánto se mete el primer tramo del chorro hacia dentro de la boca, para unirlo con el agua

const ALTO_ENTRADA_CHORRO: float = 0.04    ## y cuánto sube sobre el pico (el agua de dentro está un poco más alta que el borde por el que sale)

const ENTRADA_GOTAS: float = 0.12         ## 15/10: lo mismo para el chorro de GOTAS (menos que el de cilindros: las gotas ya tienen grosor)

static func material_caudal(por_x: bool = false, velocidad: float = 2.5, frecuencia: float = 6.0, opaco: bool = false) -> ShaderMaterial:
	if _sombreado_caudal == null:
		_sombreado_caudal = Shader.new()
		_sombreado_caudal.code = CODIGO_CAUDAL
	var m := ShaderMaterial.new()
	m.shader = _sombreado_caudal
	m.set_shader_parameter("color", COLOR_AGUA)
	m.set_shader_parameter("por_x", por_x)
	m.set_shader_parameter("opaco", opaco)
	m.set_shader_parameter("velocidad", velocidad)
	m.set_shader_parameter("frecuencia", frecuencia)
	return m

## Un tramo del chorro: cilindro fino de `a` a `b` (local), oculto hasta que le toca verse. Lo usan el tramo de entrada y los de la parábola.
func _cilindro_chorro(a: Vector3, b: Vector3) -> MeshInstance3D:
	var cil := CylinderMesh.new()
	cil.top_radius = 0.06
	cil.bottom_radius = 0.05
	cil.height = a.distance_to(b)
	cil.radial_segments = 8
	cil.rings = 1
	cil.material = material_caudal(false, 3.5, 3.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.position = (a + b) * 0.5
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

## Punto del chorro `t` segundos después de salir por el pico (tiro parabólico).
static func punto_chorro(t: float) -> Vector3:
	return pico_inclinado() + dir_vertido() * (VUELO_Z * t) + Vector3(0.0, -0.5 * GRAVEDAD_CHORRO * t * t, 0.0)

## Dirección horizontal (local, unitaria) hacia la que se inclina y vierte.
static func dir_vertido() -> Vector3:
	var d := Vector3(INCLINA_HACIA.x, 0.0, INCLINA_HACIA.z)
	return d.normalized() if d.length() > 0.001 else Vector3(0.0, 0.0, 1.0)

## Eje de giro que baja el borde del lado `dir_vertido()` (Y × dirección: para +Z da +X, como antes).
static func eje_inclina() -> Vector3:
	return Vector3.UP.cross(dir_vertido()).normalized()

## Por dónde sale el agua con la tinaja SIN inclinar: la muesca del pico si vierte hacia delante; si no, el punto del borde de la
## boca que mira hacia donde se inclina (sobre el plano del anillo).
static func boca_vertido() -> Vector3:
	if dir_vertido().is_equal_approx(Vector3(0.0, 0.0, 1.0)):
		return BOCA_PICO
	var p: Vector3 = BOCA_CENTRO + dir_vertido() * BOCA_RADIO
	p.y = 1.396 - 0.288 * p.x - 0.095 * p.z
	return p

## Dónde queda el punto de vertido cuando la tinaja ya está inclinada (giro alrededor del pivote).
static func pico_inclinado() -> Vector3:
	var giro := Basis(eje_inclina(), deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO))
	return PIVOTE_TINAJA + giro * (boca_vertido() - PIVOTE_TINAJA)

func _montar_tinaja() -> void:
	_es_tinaja = true
	set_meta("no_ocluye_agua", true)      # 15/10: la tinaja no tapa las gotas de su propio chorro (AguaMetaballs3D.oclusion), sale de dentro de su boca
	# El modelo cuelga de un pivote en la panza para poder inclinarlo sin mover la base de piedra del suelo.
	_pivote = Node3D.new()
	_pivote.position = PIVOTE_TINAJA
	add_child(_pivote)
	if visual != null and visual.get_parent() == self:
		remove_child(visual)
		_pivote.add_child(visual)
		visual.position -= PIVOTE_TINAJA
	# El agua dentro de la boca: un disco inclinado como la boca, invisible hasta que empieza a llenarse.
	# 10/10 (Pablo): el agua de dentro NO se ve fuera de la boca. Es un disco OPACO y más estrecho que el hueco, metido por el cuello
	# por debajo del borde: lo tapan las paredes y solo se ve a través de la abertura. Se queda nivelado al inclinar (_brotar_tinaja).
	var disco := CylinderMesh.new()
	disco.top_radius = AGUA_RADIO
	disco.bottom_radius = AGUA_RADIO
	disco.height = 0.01
	disco.material = material_caudal(false, 1.0, 3.0, true)
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = disco
	_agua_pila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua_pila.visible = false
	_pivote.add_child(_agua_pila)
	_poner_pila(0.0)
	# Chorro: ocho cilindros finos siguiendo la parábola.
	var t_fin: float = sqrt(2.0 * (pico_inclinado().y - SUELO_CHORRO) / GRAVEDAD_CHORRO)
	# 11/10 (Pablo): el chorro arrancaba en el borde del pico y no se unía con el agua de dentro de la boca (un hilo suelto). Un primer
	# tramo recto lo une: del agua, metido `ENTRADA_CHORRO` hacia dentro de la boca y a la altura del agua, hasta el pico. Sale el
	# primero (el chorro se enseña de arriba abajo).
	var desde: Vector3 = pico_inclinado() - dir_vertido() * ENTRADA_CHORRO + Vector3(0.0, ALTO_ENTRADA_CHORRO, 0.0)
	_chorro.append(_cilindro_chorro(desde, punto_chorro(0.0)))
	for i in range(8):
		var a: Vector3 = punto_chorro(t_fin * float(i) / 8.0)
		var b: Vector3 = punto_chorro(t_fin * float(i + 1) / 8.0)
		_chorro.append(_cilindro_chorro(a, b))
	var caida: Vector3 = punto_chorro(t_fin)
	caida.y = 0.0
	_punto_caida = caida + Vector3(0.0, 0.045, 0.0)      # donde toca el suelo el chorro (salpicadura); ya no hay charco dibujado
	# 15/10 (Pablo): un fondo circular de agua en el punto de caída. Sin él el chorro caía sobre la piedra seca y el agua salía «de la nada»
	# hasta que el canal (que ahora tarda ~18 s en llenarse) tenía agua. Opaco y plano, como el agua de la boca; invisible hasta que vierte.
	var disco_c := CylinderMesh.new()
	disco_c.top_radius = CHARCO_RADIO
	disco_c.bottom_radius = CHARCO_RADIO
	disco_c.height = 0.01
	disco_c.material = material_caudal(false, 1.0, 3.0, true)
	_charco = MeshInstance3D.new()
	_charco.mesh = disco_c
	_charco.position = Vector3(caida.x, CHARCO_ALTO, caida.z)
	_charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charco.visible = false
	add_child(_charco)
	_arroyo = Node3D.new()
	_arroyo.position = caida + Vector3(0.0, 0.05, 0.0)
	_arroyo.rotation.y = atan2(dir_vertido().x, dir_vertido().z)      # su +Z mira hacia donde vierte
	_arroyo.visible = false
	add_child(_arroyo)
	var tira := PlaneMesh.new()
	_dist_arroyo = ARROYO_HASTA - caida.dot(dir_vertido())
	var largo: float = maxf(_dist_arroyo, 0.1)    # distancia hasta el borde de la casilla, en la dirección del vertido
	tira.size = Vector2(ARROYO_ANCHO, largo)
	tira.material = material_caudal(false, 2.5, 3.0)
	var tira_mi := MeshInstance3D.new()
	tira_mi.mesh = tira
	tira_mi.position = Vector3(0.0, 0.0, largo * 0.5)     # el pivote queda en el extremo de arriba de la tira
	tira_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arroyo.add_child(tira_mi)
	_tira = tira
	_tira_mi = tira_mi
	# Gotas: un «hechizo» de agua con la velocidad casi toda en Y (hacia abajo) y muy poca en X y Z.
	_gotas = GPUParticles3D.new()
	_gotas.amount = 28
	_gotas.lifetime = 0.5
	_gotas.emitting = false
	_gotas.local_coords = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(dir_vertido().x * 0.25, -1.0, dir_vertido().z * 0.25)
	pm.spread = 6.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.0, -GRAVEDAD_CHORRO, 0.0)
	_gotas.process_material = pm
	var gota := SphereMesh.new()
	gota.radius = 0.025
	gota.height = 0.05
	gota.radial_segments = 6
	gota.rings = 3
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.albedo_color = Color(0.7, 0.88, 1.0, 0.9)
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gota.material = mg
	_gotas.draw_pass_1 = gota
	_gotas.position = punto_chorro(0.0)
	add_child(_gotas)
	_t_salp = Timer.new()
	_t_salp.wait_time = 0.7
	_t_salp.timeout.connect(_salpicar_caida)
	add_child(_t_salp)

## 13/10: dónde toca el suelo el chorro, en coordenadas del mundo. El canal empieza su agua justo aquí (PruebaTest2._montar_canal).
func punto_caida_global() -> Vector3:
	return global_transform * _punto_caida

## 16/12/2026 (fase 0 de PRINCIPIOS_PUZLES, R1): dónde cae AHORA el chorro de esta tinaja (mundo), o INF si no vierte. Lo lee el embudo
## (`Pulsador3D` modo agua): una tinaja que vierte sobre su casilla lo llena, igual que una flecha de agua.
func vierte_en() -> Vector3:
	if not _es_tinaja or not usado or _vertido_parado or not is_inside_tree():
		return Vector3.INF
	return punto_caida_global()

## 13/10: el canal empieza donde cae el chorro, así que no hay arroyo que recorrer: el agua llega al canal en cuanto cae.
func sin_arroyo() -> void:
	_dist_arroyo = 0.0

func _salpicar_caida() -> void:
	if fx != null and is_inside_tree():
		fx.salpicadura(to_global(_punto_caida), 0.35)

## Vacía → llenándose → inclinándose → vertiendo. Una sola vez; después se queda vertiendo. `instantaneo`: sin esperas ni
## animación (al cargar una partida): la tinaja aparece ya inclinada y vertiendo.
func _brotar_tinaja(instantaneo: bool) -> void:
	if _llenando or usado:
		return
	_llenando = true
	_agua_pila.visible = true
	var angulo: float = deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO)
	var eje: Vector3 = eje_inclina()
	if instantaneo:
		_agua_pila.scale = Vector3.ONE
		_pivote.basis = Basis(eje, angulo)
		_poner_pila(1.0)       # el agua se queda nivelada y a la altura del pico
		_empezar_a_verter(true)
		return
	_agua_pila.scale = Vector3(0.15, 1.0, 0.15)
	_brillar()
	var tw: Tween = create_tween()
	tw.tween_property(_agua_pila, "scale", Vector3.ONE, T_LLENADO).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_inclinar.bind(eje, angulo), 0.0, 1.0, T_INCLINA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_empezar_a_verter.bind(false))

## Un paso (k de 0 a 1) de la inclinación: gira la tinaja entera y contragira el agua para que se quede nivelada.
func _inclinar(k: float, eje: Vector3, angulo: float) -> void:
	_pivote.basis = Basis(eje, angulo * k)
	_poner_pila(k)

## 15/10 (Pablo: «el agua debería llenar la boca» y «hay una discontinuidad» entre el agua de dentro y el chorro): el agua de dentro se
## queda a la ALTURA DEL PICO (donde nace el chorro), con la tinaja inclinada `k` de 0 a 1. Así el chorro sale del agua, sin salto, y el agua
## llena la boca hasta el borde. Se desplaza a lo largo del cuello (nunca más hondo que AGUA_PROFUNDIDAD ni más arriba que AGUA_PROFUNDIDAD_MIN)
## y se contragira para quedar nivelada.
func _poner_pila(k: float) -> void:
	var eje: Vector3 = eje_inclina()
	var angulo: float = deg_to_rad((INCLINA_HASTA - INCLINA_DESDE) * INCLINA_SENTIDO) * k
	var giro := Basis(eje, angulo)
	var n: Vector3 = BOCA_NORMAL.normalized()
	var c: Vector3 = BOCA_CENTRO - PIVOTE_TINAJA
	var objetivo_y: float = (giro * (boca_vertido() - PIVOTE_TINAJA)).y      # altura del pico con esta inclinación (relativa al pivote)
	var rn: float = (giro * n).y
	var d: float = AGUA_PROFUNDIDAD
	if absf(rn) > 0.05:
		d = clampf(((giro * c).y - objetivo_y) / rn, AGUA_PROFUNDIDAD_MIN, AGUA_PROFUNDIDAD)
	_agua_pila.position = c - n * d
	_agua_pila.quaternion = Quaternion(eje, -angulo)

## Brillo sutil de la tinaja al recibir el agua (feedback visual): sube rápido, se queda suave mientras se llena y se apaga al verter.
func _brillar() -> void:
	var tb: Tween = create_tween()
	tb.tween_method(_poner_brillo, 0.0, 1.0, T_BRILLO).set_trans(Tween.TRANS_SINE)
	tb.tween_method(_poner_brillo, 1.0, BRILLO_REPOSO, T_LLENADO).set_trans(Tween.TRANS_SINE)

func _poner_brillo(k: float) -> void:
	_pintar_emision(COLOR_BRILLO, BRILLO_PICO * k)

func _empezar_a_verter(instantaneo: bool) -> void:
	usado = true
	if vuelca and not instantaneo:
		_mojar_lado()
	if instantaneo:
		for mi in _chorro:
			(mi as MeshInstance3D).visible = true
		_arroyo.visible = true
		_arroyo.scale = Vector3.ONE
		agua_llega.emit()
	else:
		var tw: Tween = create_tween()
		for i in range(_chorro.size()):         # el chorro baja de tramo en tramo (0,05 s cada uno)
			tw.tween_callback(_ver_tramo.bind(i))
			tw.tween_interval(0.05)
		tw.tween_callback(_abrir_caudal)
		create_tween().tween_method(_poner_brillo, BRILLO_REPOSO, 0.0, T_BRILLO_FIN).set_trans(Tween.TRANS_SINE)     # el brillo se apaga
	# 13/10 (Pablo): sin salpicadura donde cae el chorro: ahí empieza el río (el agua del canal), ver punto_caida_global.
	if _charco != null and not _charco.visible:
		_charco.visible = true
		_charco.scale = Vector3(0.2, 1.0, 0.2)
		_charco.create_tween().tween_property(_charco, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	_gotas.emitting = true
	_chorro_de_gotas()
	# El sonido sale de donde CAE el agua, no de la boca de la tinaja: es donde se oye el golpe. Sin audio importado `ambiente` devuelve null y no pasa nada.
	if _snd_agua_cae == null:
		_snd_agua_cae = Sfx3D.ambiente(self, "agua_cae")
		if _snd_agua_cae != null:
			_snd_agua_cae.position = _punto_caida + Vector3(0.0, 0.4, 0.0)
	activado.emit("surtidor", "agua")

## 13/10 (Pablo): puzzle resuelto → la tinaja deja de echar agua (antes vertía para siempre). Para el chorro de gotas (o los cilindros
## si no hay agua física), el arroyo y las gotas finas. Deja la tinaja inclinada y vacía; el agua que ya está en el canal NO se toca (la
## decide la maqueta). Idempotente; solo hace algo en una tinaja que está vertiendo. Lo llama la maqueta, pero es público para el Juego.
func dejar_de_verter() -> void:
	_humedad_visual = 1.0
	set_process(true)
	if not _es_tinaja or _vertido_parado:
		return
	_vertido_parado = true
	Sfx3D.parar(_snd_agua_cae)
	_snd_agua_cae = null
	if _charco != null:
		_charco.visible = false
	if not usado:          # puzzle resuelto antes de regarla: queda bloqueada, ya no vierte nunca (`brotar` sale si `usado`)
		usado = true
		return
	if _chorro_gotas != null:
		var maqueta: Node = get_parent()
		while maqueta != null and not maqueta.has_method("parar_chorro_agua"):
			maqueta = maqueta.get_parent()
		if maqueta != null:
			maqueta.call("parar_chorro_agua", _chorro_gotas)
		_chorro_gotas = null
	for mi in _chorro:
		(mi as MeshInstance3D).visible = false
	_arroyo.visible = false
	_gotas.emitting = false
	if _agua_pila != null:
		_agua_pila.visible = false

## Enseña el tramo `i` del chorro de cilindros, salvo que lo haya sustituido el chorro de gotas (11.18).
func _ver_tramo(i: int) -> void:
	if not _chorro_sustituido and i < _chorro.size():
		(_chorro[i] as MeshInstance3D).visible = true

## 11.18 (Pipeline): si la maqueta tiene agua con física, el chorro de la tinaja es de GOTAS fundidas (AguaMetaballs3D.chorro_fisico) con tantas
## gotas como caudal echa el surtidor (`Surtidor3D.CAUDAL_TINAJA`), en vez de los cilindros finos de arriba, que se ocultan. Sale del pico,
## con la X y la Y de la boca al punto de caída. Sin agua física (u otro nivel) no cambia nada.
func _chorro_de_gotas() -> void:
	var maqueta: Node = get_parent()
	while maqueta != null and not maqueta.has_method("chorro_agua"):
		maqueta = maqueta.get_parent()
	if maqueta == null or not is_inside_tree():
		return
	# 15/10 (Pablo: «mira la discontinuidad»): las gotas nacen METIDAS `ENTRADA_GOTAS` hacia dentro de la boca y a la altura del agua de dentro,
	# no en el borde: así el chorro cruza el borde y se une con el agua de la boca (como hacía el primer tramo de cilindros). Se alarga `x` y `y`
	# lo mismo que se retrasa el origen, así el punto de caída es el de siempre.
	var pico: Vector3 = to_global(punto_chorro(0.0) - dir_vertido() * ENTRADA_GOTAS + Vector3(0.0, ALTO_ENTRADA_CHORRO, 0.0))
	var dir_g: Vector3 = (global_transform.basis * dir_vertido()).normalized()
	var t_fin: float = sqrt(2.0 * (pico_inclinado().y - SUELO_CHORRO) / GRAVEDAD_CHORRO)
	var x: float = VUELO_Z * t_fin + ENTRADA_GOTAS
	var y: float = to_global(punto_chorro(0.0)).y + ALTO_ENTRADA_CHORRO - to_global(_punto_caida).y
	_chorro_gotas = maqueta.call("chorro_agua", pico, dir_g, x, y, R_GOTAS_TINAJA, -1.0, Surtidor3D.CAUDAL_TINAJA, false)
	if _chorro_gotas == null:
		return
	for mi in _chorro:
		(mi as MeshInstance3D).visible = false
	_gotas.emitting = false
	_chorro_sustituido = true

## El agua llega al suelo y el arroyo avanza hacia el canal (sin charco: el canal ya es el agua que se ve). Sin simulación: solo el
## tiempo y la escala. Al terminar el arroyo emite `agua_llega`: ahí empieza a llenarse el canal.
func _abrir_caudal() -> void:
	if _dist_arroyo <= 0.15:         # el chorro cae ya en el canal: nada que recorrer, el canal empieza ahora
		agua_llega.emit()
		return
	_arroyo.visible = true
	_arroyo.scale = Vector3(1.0, 1.0, 0.02)
	var tw: Tween = _arroyo.create_tween()
	tw.tween_property(_arroyo, "scale:z", 1.0, clampf(_dist_arroyo / VEL_ARROYO, 0.15, T_CAUDAL)).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(agua_llega.emit)

## --- Tinaja que la tierra vuelca (15/12/2026) ---
## Con `vuelca` (clave `vuelca=si` de la pieza `tinaja`), un golpe de tierra GIRA la tinaja para que vierta hacia donde iba el golpe (norte, este, sur u oeste).
## Solo mientras no vierte: una vez regada, vierte hacia donde mire. Si el mapa le dice qué lados tienen cauce (`lados_vertido`), no se deja girar hacia un
## lado sin cauce: tiembla y avisa, así el puzle no puede quedarse sin solución. Es la misma pieza, girada entera (sin deformar).
const LADOS: Dictionary = {"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "o": Vector2i(-1, 0)}

var lado: String = ""                    ## hacia dónde vierte ahora (lo pone `fijar_lado` al enlazar la pieza y cada vuelco)

var lados_vertido: Array = []            ## Vector2i de los lados con cauce (vacío = cualquiera)

var vuelcos: int = 0

var vuelcos_rechazados: int = 0

static func nombre_lado(d: Vector2i) -> String:
	for k in LADOS:
		if LADOS[k] == d:
			return k
	return ""

## El lado (casilla vecina) hacia el que vierte la tinaja según su giro actual.
func lado_de_vertido() -> Vector2i:
	var d: Vector3 = (global_transform.basis if is_inside_tree() else transform.basis) * dir_vertido()
	return Vector2i(signi(roundi(d.x)), 0) if absf(d.x) >= absf(d.z) else Vector2i(0, signi(roundi(d.z)))

func fijar_lado() -> void:
	lado = nombre_lado(lado_de_vertido())

## 15/12 (mejora de la idea «tinaja que vuelca», aceptada por Pablo): al verter, el agua cae en la casilla del lado al que mira: la deja mojada,
## le da el agua a lo reactivo que haya allí (apaga un brasero o un seto en llamas) y moja y apaga a los enemigos que estén en ella.
const MOJA_ENEMIGO_S: float = 4.0

var mojados: int = 0                     ## enemigos mojados al verter (las pruebas)

var apagados: int = 0                    ## reactivos que ardían y recibieron el agua

func _mojar_lado() -> void:
	if not is_inside_tree():
		return
	var d: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	var c: Vector2i = celda + d
	if Terreno3D.estados != null and Terreno3D.en_mapa(c) and not Terreno3D.es_agua(c):
		Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true)
	var agua: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	for n in get_tree().get_nodes_in_group(GRUPO_REACTIVO):
		if n == self or not (n is Reactivo3D) or not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var o: Reactivo3D = n
		if Terreno3D.celda_de(o.global_position) != c or agua == null or not o.spell_reacts(agua):
			continue
		if o.estado == EstadoObj.ARDIENDO or o.esta_ardiendo():
			apagados += 1
		o.on_spell_hit(agua, Vector3(float(d.x), 0.0, float(d.y)))
	for e in get_tree().get_nodes_in_group("combate3d"):
		if e is Combate3D and is_instance_valid(e) and not (e as Combate3D).muerto and Terreno3D.celda_de((e as Combate3D).global_position) == c:
			var en: Combate3D = e
			if not en.arde_siempre:
				en.quemando = 0
			en.mojado = maxf(en.mojado, MOJA_ENEMIGO_S)
			mojados += 1

## ¿Giraría la tinaja con un golpe hacia `direccion`? (sin dirección conocida, sí: no se puede descartar).
func _giraria(direccion: Vector3) -> bool:
	if absf(direccion.x) < 0.01 and absf(direccion.z) < 0.01:
		return true
	var q: Vector2i = Vector2i(signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, signi(roundi(direccion.z)))
	var actual: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	return q != actual and (lados_vertido.is_empty() or lados_vertido.has(q))

## Gira la tinaja para que vierta hacia `direccion` (la del golpe). Devuelve si ha girado.
func volcar_hacia(direccion: Vector3) -> bool:
	if not _es_tinaja or usado or _llenando:
		return false
	if absf(direccion.x) < 0.01 and absf(direccion.z) < 0.01:
		return false
	var q: Vector2i = Vector2i(signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, signi(roundi(direccion.z)))
	if visual != null and is_inside_tree():
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(visual, 0.05)
	var actual: Vector2i = LADOS[lado] if LADOS.has(lado) else lado_de_vertido()
	if q == actual:
		return false
	if not lados_vertido.is_empty() and not lados_vertido.has(q):
		vuelcos_rechazados += 1
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		if lanz != null and lanz.has_method("avisar"):
			lanz.call("avisar", "Por ese lado no hay cauce")
		return false
	var giro: float = wrapf(atan2(float(q.x), float(q.y)) - atan2(float(actual.x), float(actual.y)), -PI, PI)
	lado = nombre_lado(q)
	vuelcos += 1
	if is_inside_tree():
		Sfx.play(self, "tierra")
		create_tween().tween_property(self, "rotation:y", rotation.y + giro, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		rotation.y += giro
	volcada.emit(lado)
	return true


## --- Puente y placa ---
