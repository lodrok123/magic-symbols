class_name ResinaColgante
extends Node3D
## Un pegote de resina viscoso que cuelga de su origen (8/12/2026, 2.ª pasada): una sola malla continua (unión redondeada al eje, cuello estrecho, gota pesada
## en el extremo; ver `Sustancias.malla_colgante`) con el shader de sustancia, más una gota aparte que cae y un charquito en el suelo.
## CICLO de varios segundos (PERIODO): la gota crece y el cuello se adelgaza (fase 0..0.8, el shader deforma los vértices con `ciclo`), la gota se suelta y
## cae (malla aparte que desaparece al tocar el suelo) y el hilo se recoge; vuelve a formarse. Los dos pegotes de un molino van desfasados (`fase`).
## FUNDIDO (`poner_fundido`, 0..1): el fuego la ablanda: brilla por dentro, la masa escurre por el cuello hacia la gota, gotea más deprisa y el charco crece;
## cerca de 1 la masa y el charco se encogen hasta desaparecer (el dueño la libera entonces).

const PERIODO: float = 7.0              ## s que dura un ciclo completo de goteo
const SUELTA_EN: float = 0.8            ## fase en la que la gota se suelta (debe coincidir con el shader)
const GRAVEDAD: float = 9.0             ## u/s²: caída de la gota suelta
const VEL_GOTEO_FUNDIDO: float = 4.0    ## cuánto más deprisa gotea cuando está del todo fundida (×(1 + esto))
const RADIO_CHARCO: float = 0.13        ## u: charco en reposo
const RADIO_CHARCO_FUNDIDO: float = 0.5 ## u: charco con la resina fundida
const ALTURA_CHARCO: float = 0.2        ## altura del charco en el centro como fracción de su radio (grosor visible del menisco)

var alto: float = 0.75
var caida: float = 0.12                 ## u entre la punta y el suelo
var r_tope: float = 0.2
var r_cuello: float = 0.045
var r_gota: float = 0.11
var fase: float = 0.0                   ## desfase del ciclo, 0..1
var semilla: int = 0                    ## variación propia de este pegote (curva del cuello, gota descentrada, contorno del charco); 0 = sin variación
var _desvio: Vector3 = Vector3.ZERO     ## desvío lateral del centro de la gota
var gotea: bool = false                 ## si deja caer gotas (en un borde de jarrón, no)
var charco: bool = false                ## si hay charco en el suelo

## 8/12 (integración en el juego, Pablo: «sí, arréglalo»). Tres ajustes que el laboratorio no necesita (valores por defecto = como antes):
##   · `configurar_aspecto(brillo, tostado)`: con el bloom del juego la luz interior hacía un caramelo con luz propia (amarillo, y salmón al fundirse).
##   · `radio_charco_max`: el charco seco no pasa de la casilla (ni de la pared del canal).
##   · `sonda_agua`: si bajo el pegote hay agua (devuelve la y LOCAL de su superficie; NAN si no) NO hay charco: la gota entra en el agua con un anillo, una onda
##     (AguaOndas3D, la que ya montan los chorros) y unos hilos ámbar que la corriente se lleva y se desvanecen; el fundido además gotea más deprisa.
const EMISION_BASE: float = 0.16        ## los valores por defecto del shader, para escalarlos
const EMISION_FUNDIDO: float = 2.4
const VEL_GOTEO_EN_AGUA: float = 2.0    ## el goteo del fundido, ×esto más deprisa si cae al agua
const FUERZA_ONDA_GOTA: float = 0.035   ## altura (u) de la onda que levanta cada gota (una salpicadura del juego levanta 0,05)
var radio_charco_max: float = RADIO_CHARCO_FUNDIDO
var sonda_agua: Callable = Callable()   ## () -> float: y local de la superficie del agua bajo el pegote, o NAN si no hay
var sonda_flujo: Callable = Callable()  ## () -> Vector3: dirección (mundo, horizontal) de la corriente bajo el pegote, ZERO si no hay
var brillo: float = 1.0
var tostado: float = 0.0
var _salpicado: bool = false            ## la gota de este ciclo ya entró en el agua
var _hilos: CPUParticles3D = null
var _ref_ondas: AguaOndas3D = null

var congelado: bool = false             ## el reloj del ciclo está parado (capturas y pruebas)
var _t: float = 0.0
var _fundido: float = 0.0
var _masa: MeshInstance3D = null
var _gota: MeshInstance3D = null
var _charco: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _mat_pasivo: ShaderMaterial = null
var _mat_charco: ShaderMaterial = null


## Monta las mallas (antes de añadirlo al árbol). Tamaños en unidades del mundo, `escala` los multiplica todos.
func montar(p_alto: float, p_caida: float, p_fase: float, p_gotea: bool, p_charco: bool, escala: float = 1.0, p_semilla: int = 0) -> void:
	alto = p_alto
	caida = p_caida
	fase = p_fase
	gotea = p_gotea
	charco = p_charco
	semilla = p_semilla
	r_tope *= escala
	r_cuello *= escala
	r_gota *= escala
	var malla: ArrayMesh = Sustancias.malla_colgante(alto, r_tope, r_cuello, r_gota, semilla)
	r_gota = float(malla.get_meta("r_gota"))                  # con la variación de la semilla
	_desvio = malla.get_meta("desvio_gota") as Vector3        # la gota queda descentrada
	_mat = Sustancias.resina()
	_mat.set_shader_parameter("colgante", 1.0)
	_mat.set_shader_parameter("y_gota", -alto + r_gota)
	_mat.set_shader_parameter("ciclo", 0.55)
	_mat.set_shader_parameter("bajada_fundido", caida + r_gota * 0.7)
	_mat_pasivo = Sustancias.resina()
	# el charco y la gota que cae son suaves: sin puntos blancos y casi sin burbujas
	_mat_pasivo.set_shader_parameter("fuerza_puntos", 0.2)
	_mat_pasivo.set_shader_parameter("densidad_burbujas", 0.0)
	_masa = MeshInstance3D.new()
	_masa.name = "masa"
	_masa.mesh = malla
	_masa.material_override = _mat
	add_child(_masa)
	if gotea:
		_gota = MeshInstance3D.new()
		_gota.name = "gota"
		_gota.mesh = Sustancias.malla_gota(r_gota * 0.8, r_gota * 1.5)
		_gota.material_override = _mat_pasivo
		_gota.visible = false
		add_child(_gota)
	if charco:
		_charco = MeshInstance3D.new()
		_charco.name = "charco"
		var malla_ch: ArrayMesh = Sustancias.malla_charco(semilla)
		_charco.mesh = malla_ch                                # la forma la calcula el shader (modo colgante = 2) con los uniformes de `_actualizar`
		_mat_charco = Sustancias.resina()
		_mat_charco.set_shader_parameter("colgante", 2.0)
		_mat_charco.set_shader_parameter("fuerza_puntos", 0.2)
		_mat_charco.set_shader_parameter("densidad_burbujas", 0.0)
		_mat_charco.set_shader_parameter("charco_fases", malla_ch.get_meta("fases") as Vector3)
		_charco.material_override = _mat_charco
		_charco.position = Vector3(_desvio.x, -alto - caida - 0.004, _desvio.z)
		add_child(_charco)
	_actualizar(0.0)


## Luz interior y tono (después de `montar`): `p_brillo` multiplica la emisión de reposo y de fundido; `p_tostado` (0..1) tira los colores a un ámbar más oscuro y
## anaranjado (menos amarillo y menos crema, que con el bloom se vuelven salmón).
func configurar_aspecto(p_brillo: float, p_tostado: float) -> void:
	brillo = p_brillo
	tostado = clampf(p_tostado, 0.0, 1.0)
	var destinos: Dictionary = {
		"color_miel": [Color(0.97, 0.54, 0.08), Color(0.78, 0.34, 0.04)],
		"color_borde": [Color(1.0, 0.72, 0.24), Color(0.92, 0.46, 0.10)],
		"color_crema": [Color(1.0, 0.93, 0.74), Color(0.93, 0.66, 0.38)],
		"color_burbuja": [Color(1.0, 0.84, 0.52), Color(0.92, 0.62, 0.28)],
		"color_emision": [Color(1.0, 0.45, 0.08), Color(0.88, 0.28, 0.04)],
	}
	for m in [_mat, _mat_pasivo, _mat_charco]:
		if m == null:
			continue
		(m as ShaderMaterial).set_shader_parameter("emision_base", EMISION_BASE * brillo)
		(m as ShaderMaterial).set_shader_parameter("emision_fundido", EMISION_FUNDIDO * brillo)
		for nombre in destinos:
			var par: Array = destinos[nombre]
			(m as ShaderMaterial).set_shader_parameter(nombre, (par[0] as Color).lerp(par[1] as Color, tostado))


## La gota llega al agua: anillo ámbar que se abre, onda en el agua del juego y unos hilos que la corriente se lleva.
func _chapoteo(y_agua: float) -> void:
	var p: Vector3 = Vector3(_desvio.x, y_agua, _desvio.z)
	var anillo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_gota * 0.55
	tm.outer_radius = r_gota * 0.85
	tm.rings = 24
	tm.ring_segments = 6
	anillo.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.9, 0.5, 0.12, 0.55)
	anillo.material_override = mat
	anillo.scale = Vector3(1.0, 0.12, 1.0)
	anillo.position = p + Vector3(0.0, 0.01, 0.0)
	add_child(anillo)
	var tw: Tween = anillo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anillo, "scale", Vector3(3.2, 0.12, 3.2), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.7)
	tw.chain().tween_callback(anillo.queue_free)
	# onda en el agua (la zona de ondas que montan los chorros, si hay)
	var o: AguaOndas3D = _ondas()
	if o != null:
		o.impulso(to_global(p), FUERZA_ONDA_GOTA, 0.5)
	# hilos ámbar cortos que la corriente se lleva
	if _hilos == null:
		_hilos = CPUParticles3D.new()
		_hilos.one_shot = true
		_hilos.amount = 4
		_hilos.lifetime = 1.6
		_hilos.explosiveness = 1.0
		_hilos.local_coords = false
		_hilos.gravity = Vector3.ZERO
		_hilos.spread = 10.0
		_hilos.initial_velocity_min = 0.25
		_hilos.initial_velocity_max = 0.55
		_hilos.particle_flag_align_y = true
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.2, 0.025)
		_hilos.mesh = bm
		var mh := StandardMaterial3D.new()
		mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mh.vertex_color_use_as_albedo = true
		_hilos.material_override = mh
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.85, 0.42, 0.08, 0.85), Color(0.85, 0.42, 0.08, 0.0)])
		g.offsets = PackedFloat32Array([0.3, 1.0])
		_hilos.color_ramp = g
		add_child(_hilos)
	_hilos.position = p
	var dir: Vector3 = sonda_flujo.call() if sonda_flujo.is_valid() else Vector3.ZERO
	_hilos.direction = dir.normalized() if dir.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	_hilos.restart()
	_hilos.emitting = true


func _ondas() -> AguaOndas3D:
	if _ref_ondas != null and is_instance_valid(_ref_ondas):
		return _ref_ondas
	var n: Node = get_parent()
	while n != null:
		if n.has_method("_asegurar_ondas"):
			_ref_ondas = n.call("_asegurar_ondas") as AguaOndas3D
			return _ref_ondas
		n = n.get_parent()
	return null


## Fundido de la resina: 0 sólida, 1 del todo fundida.
func poner_fundido(k: float) -> void:
	_fundido = clampf(k, 0.0, 1.0)
	Sustancias.poner_fundido(_mat, _fundido)
	Sustancias.poner_fundido(_mat_pasivo, _fundido * 0.3)
	if _mat_charco != null:
		Sustancias.poner_fundido(_mat_charco, _fundido * 0.3)
	_actualizar(0.0)


## Fase actual del ciclo, 0..1 (la leen las capturas y las pruebas).
func fase_actual() -> float:
	return fposmod(_t / PERIODO + fase, 1.0)


## Salta el reloj del ciclo a la fase `p` (0..1), para fotografiar un momento concreto.
func ir_a_fase(p: float) -> void:
	_t = (p - fase) * PERIODO
	congelado = true
	_actualizar(0.0)


func _process(delta: float) -> void:
	_actualizar(delta)


func _actualizar(delta: float) -> void:
	if _masa == null:
		return
	# ¿hay agua bajo el pegote? (la y local de su superficie, o NAN)
	var y_agua: float = NAN
	if sonda_agua.is_valid():
		y_agua = float(sonda_agua.call())
	var en_agua: bool = not is_nan(y_agua)
	if not congelado:
		_t += delta * (1.0 + VEL_GOTEO_FUNDIDO * (VEL_GOTEO_EN_AGUA if en_agua else 1.0) * _fundido)
	var p: float = fase_actual() if gotea else 0.6
	_mat.set_shader_parameter("ciclo", p)
	# la masa se encoge del todo al final del fundido
	var s: float = 1.0 - smoothstep(0.78, 1.0, _fundido)
	_masa.scale = Vector3(s, s, s)
	if _gota != null:
		if p >= SUELTA_EN:
			var dt: float = (p - SUELTA_EN) * PERIODO
			var y: float = (-alto + r_gota) - 0.5 * GRAVEDAD * dt * dt
			var suelo: float = -alto - caida + r_gota * 0.6
			if en_agua:
				# cae hasta la superficie, entra con un anillo y desaparece (sin charco)
				suelo = y_agua
				if y <= suelo and not _salpicado and s > 0.05:
					_salpicado = true
					_chapoteo(y_agua)
				_gota.visible = y > suelo and s > 0.05
			else:
				_gota.visible = y > suelo and s > 0.05
			_gota.position = Vector3(_desvio.x, maxf(y, suelo), _desvio.z)
		else:
			_gota.visible = false
			_salpicado = false
	if _charco != null and en_agua:
		_charco.visible = false
	elif _charco != null:
		# Geometría de la gota tal como la deja el shader (mismas fórmulas que `vertex()` de sustancia.gdshader): radio y altura de su ecuador
		var g: float = clampf(p / 0.8, 0.0, 1.0)
		var sc: float = smoothstep(0.0, 1.0, clampf((p - 0.8) / 0.12, 0.0, 1.0))
		var c: float = g * (1.0 - sc)
		var rg: float = lerpf(0.5, 1.0, c) * (1.0 + 1.3 * _fundido)
		var bajada: float = caida + r_gota * 0.7
		var r_eq: float = r_gota * rg * s
		var y_eq: float = ((-alto + r_gota) + (1.0 - c) * 0.12 * 0.85 - bajada * _fundido) * s
		var y_suelo: float = -alto - caida - 0.004
		var k: float = smoothstep(0.1, 0.7, _fundido)
		var radio: float = lerpf(RADIO_CHARCO, RADIO_CHARCO_FUNDIDO, k) * (1.0 - smoothstep(0.85, 1.0, _fundido))
		var alto_ch: float = ALTURA_CHARCO * radio
		# la masa se apoya cuando su fondo toca el charco: el filete cóncavo sube hasta su ecuador, sin junta
		var holgura: float = (y_eq - r_gota * rg * s) - y_suelo - alto_ch
		var m: float = (1.0 - smoothstep(0.0, 0.8 * maxf(r_eq, 0.001), holgura)) * s * s
		var filete: float = maxf((y_eq - y_suelo) - alto_ch * 0.95, 0.0) * m
		radio = maxf(radio, r_eq * m + filete * 0.9 + 0.05) if m > 0.0 else radio
		radio = minf(radio, radio_charco_max)          # el charco no pasa de la casilla (ni de la pared del canal)
		_mat_charco.set_shader_parameter("charco_radio", maxf(radio, 0.0001))
		_mat_charco.set_shader_parameter("charco_alto", alto_ch)
		_mat_charco.set_shader_parameter("charco_columna", r_eq * m * 0.9)    # algo por dentro del ecuador: la unión con la gota queda tapada, sin dientes
		_mat_charco.set_shader_parameter("charco_filete", filete)
		_charco.position = Vector3(_desvio.x * rg * s, y_suelo, _desvio.z * rg * s)
		_charco.visible = radio > 0.002
