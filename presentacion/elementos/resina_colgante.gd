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
const FUERZA_ONDA_GOTA: float = 0.07    ## altura (u) de la onda que levanta cada gota al fundirse (una salpicadura del juego levanta 0,05; con 0,035 casi no se veía)
var radio_charco_max: float = RADIO_CHARCO_FUNDIDO
var sonda_agua: Callable = Callable()   ## () -> float: y local de la superficie del agua bajo el pegote, o NAN si no hay
var sonda_flujo: Callable = Callable()  ## () -> Vector3: dirección (mundo, horizontal) de la corriente bajo el pegote, ZERO si no hay
var brillo: float = 1.0
var tostado: float = 0.0
var _salpicado: bool = false            ## la gota de este ciclo ya entró en el agua
var _hilos: CPUParticles3D = null
var _plof: CPUParticles3D = null
var _ref_ondas: AguaOndas3D = null
## 8/12 (Pablo: «arregla el anillo del agua y el final del fundido»). FINAL del fundido (solo si `final_gota`, la lleva el molino; el laboratorio y el jarrón siguen
## con el encogimiento de siempre): con `poner_fundido` de 0,8 a 1 la masa se alarga en una última gota gorda y el cuello se adelgaza; `soltar_ultima()` la suelta
## (cae al agua con su onda y sus hilos, o al charco, que la absorbe), el hilo se rompe y se recoge al eje, y lo que queda ahí se desvanece en ~0,5 s. Después el
## pegote se libera solo. Nada desaparece de golpe.
const FIN_DESDE: float = 0.8            ## fundido a partir del cual empieza el final (la curva del molino llega aquí al 85 % del tiempo)
const T_RECOGE: float = 0.55            ## s que tarda el hilo en romperse y recogerse tras soltar la última gota
const T_DESVANECE: float = 0.5          ## s que tarda en desvanecerse lo que queda en el eje
const HINCHAZON_FUNDIDO: float = 0.3    ## cuánto se hincha el cuello mientras se funde (1 = el shader a pleno, que lo aplasta en una seta; 0 = nada)
const BAJADA_MAX_FINAL: float = 0.48
const COLGAR_DESDE: float = 0.25        ## fundido a partir del cual la gota gorda es la lágrima aparte que cuelga de un hilo
const CRECE_FINAL: float = 0.2           ## cuánto crece la gota al fundirse en el molino (el shader por defecto 1,3 la hacía el doble que el pegote y tapaba el eje con un disco)
const GRAVEDAD_ULTIMA: float = 5.0      ## la última gota es más pesada y cae más despacio, para que se vea
var final_gota: bool = false
var _liberada: bool = false             ## la última gota ya se soltó
var _t_fin: float = 0.0                 ## s desde que se soltó
var _p_fin: float = -1.0                ## fase del ciclo en que empezó el final (la gota crece desde ahí hasta SUELTA_EN)
var _y_rel: float = 0.0                 ## y local del centro de la gota gorda al soltarla
var _rg_rel: float = 1.0                ## su tamaño relativo
var _aterrizada: bool = false
var _t_aterriza: float = 0.0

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


## La gota llega al agua. La ONDA la hace el agua del juego (AguaOndas3D, la de los chorros y las salpicaduras): un círculo que se abre y se desvanece con la espuma y el
## brillo del propio agua; aquí solo se le da un impulso. Más una gota blanca de salpicadura de muy corta vida, y los hilos ámbar que la corriente se lleva.
## `fuerte` = la última gota gorda del final del fundido (más onda, más hilos).
func _chapoteo(y_agua: float, fuerte: bool = false) -> void:
	var p: Vector3 = Vector3(_desvio.x, y_agua, _desvio.z)
	# onda en el agua (la zona de ondas que montan los chorros, si hay)
	var o: AguaOndas3D = _ondas()
	if o != null:
		o.impulso(to_global(p), FUERZA_ONDA_GOTA * (1.8 if fuerte else 1.0), 0.8 if fuerte else 0.6)
	# el anillo de la onda: un disco plano pegado a la superficie con un shader de anillo fino, blanquecino y transparente, que se abre y se desvanece (0,65 s) y
	# se deja llevar por la corriente; se suma a la onda real del agua (que es muy sutil con la corriente del canal)
	var disco := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * (1.5 if fuerte else 1.05)
	disco.mesh = pm
	var sm_onda := ShaderMaterial.new()
	sm_onda.shader = _shader_onda()
	disco.material_override = sm_onda
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.position = p + Vector3(0.0, 0.015, 0.0)
	add_child(disco)
	var dir_f: Vector3 = sonda_flujo.call() if sonda_flujo.is_valid() else Vector3.ZERO
	var deriva: Vector3 = to_local(to_global(Vector3.ZERO) + dir_f.limit_length(0.5) * 0.65) if dir_f.length() > 0.01 else Vector3.ZERO
	var tw: Tween = disco.create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void: sm_onda.set_shader_parameter("progreso", v), 0.0, 1.0, 0.65)
	tw.tween_property(disco, "position", disco.position + deriva, 0.65)
	tw.chain().tween_callback(disco.queue_free)
	# plof: unas gotitas blancas que saltan y caen (0,35 s)
	if _plof == null:
		_plof = CPUParticles3D.new()
		_plof.one_shot = true
		_plof.amount = 6
		_plof.lifetime = 0.35
		_plof.explosiveness = 1.0
		_plof.local_coords = false
		_plof.direction = Vector3.UP
		_plof.spread = 55.0
		_plof.gravity = Vector3(0.0, -7.0, 0.0)
		_plof.initial_velocity_min = 0.7
		_plof.initial_velocity_max = 1.3
		var sm := SphereMesh.new()
		sm.radius = 0.022
		sm.height = 0.044
		sm.radial_segments = 8
		sm.rings = 4
		_plof.mesh = sm
		var mp := StandardMaterial3D.new()
		mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mp.vertex_color_use_as_albedo = true
		_plof.material_override = mp
		var gp := Gradient.new()
		gp.colors = PackedColorArray([Color(0.92, 0.97, 1.0, 0.9), Color(0.92, 0.97, 1.0, 0.0)])
		gp.offsets = PackedFloat32Array([0.4, 1.0])
		_plof.color_ramp = gp
		add_child(_plof)
	_plof.position = p
	_plof.amount = 9 if fuerte else 6
	_plof.restart()
	_plof.emitting = true
	# hilos ámbar que la corriente se lleva y se desvanecen (~2,5 s): más largos y gruesos para verse desde la cámara normal
	if _hilos == null:
		_hilos = CPUParticles3D.new()
		_hilos.one_shot = true
		_hilos.amount = 5
		_hilos.lifetime = 2.5
		_hilos.explosiveness = 1.0
		_hilos.local_coords = false
		_hilos.gravity = Vector3.ZERO
		_hilos.spread = 9.0
		_hilos.initial_velocity_min = 0.3
		_hilos.initial_velocity_max = 0.6
		_hilos.particle_flag_align_y = true
		var bm := BoxMesh.new()
		bm.size = Vector3(0.022, 0.3, 0.022)
		_hilos.mesh = bm
		var mh := StandardMaterial3D.new()
		mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mh.vertex_color_use_as_albedo = true
		_hilos.material_override = mh
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.68, 0.3, 0.05, 0.75), Color(0.68, 0.3, 0.05, 0.0)])
		g.offsets = PackedFloat32Array([0.45, 1.0])
		_hilos.color_ramp = g
		add_child(_hilos)
	_hilos.amount = 8 if fuerte else 5
	_hilos.position = p
	var dir: Vector3 = sonda_flujo.call() if sonda_flujo.is_valid() else Vector3.ZERO
	_hilos.direction = dir.normalized() if dir.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	_hilos.restart()
	_hilos.emitting = true


static var _sh_onda: Shader = null


static func _shader_onda() -> Shader:
	if _sh_onda == null:
		_sh_onda = Shader.new()
		_sh_onda.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float progreso = 0.0;
uniform vec4 color : source_color = vec4(0.88, 0.96, 1.0, 1.0);
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float r = mix(0.1, 0.95, 1.0 - pow(1.0 - progreso, 2.5));
	float ancho = mix(0.10, 0.035, progreso);
	float anillo = smoothstep(ancho, 0.0, abs(d - r));
	float segundo = smoothstep(ancho * 0.7, 0.0, abs(d - r * 0.68)) * 0.45;
	ALBEDO = color.rgb;
	ALPHA = clamp(anillo + segundo, 0.0, 1.0) * (1.0 - progreso) * 0.8;
}
""" 
	return _sh_onda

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


## La última gota gorda se suelta (el molino la llama al acabar el fundido, y es entonces cuando queda libre la rueda): cae, el hilo se rompe y se recoge al eje, y lo que
## queda ahí se desvanece en ~0,5 s. El pegote se libera solo al terminar. Sin `final_gota` se libera de inmediato, como siempre.
func soltar_ultima() -> void:
	if not final_gota:
		queue_free()
		return
	if _liberada:
		return
	_liberada = true
	_t_fin = 0.0
	_aterrizada = false
	_rg_rel = _sc_act
	_y_rel = _y_c_act
	_d_rel = _d_act


var _y_c_act: float = 0.0              ## y local del centro de la gota gorda colgada (la tiene _actualizar cada fotograma, para soltarla desde ahí)
var _sc_act: float = 1.0               ## su escala
var _d_act: float = 0.0                ## cuánto ha bajado del eje
var _d_rel: float = 0.0
var _gota_igual: bool = false          ## la lágrima ya usa una copia del material del pegote
var _bajada_ef: float = 0.14            ## lo que baja la gota gorda (limitado por el agua: no se hunde en ella)


func _actualizar(delta: float) -> void:
	if _masa == null:
		return
	# ¿hay agua bajo el pegote? (la y local de su superficie, o NAN)
	var y_agua: float = NAN
	if sonda_agua.is_valid():
		y_agua = float(sonda_agua.call())
	var en_agua: bool = not is_nan(y_agua)
	var en_final: bool = final_gota and (_fundido > FIN_DESDE or _liberada)
	var f: float = FIN_DESDE if en_final else _fundido         # el fundido que se ve (en el final se queda en FIN_DESDE y luego se enfría)
	if not congelado:
		_t += delta * (1.0 + VEL_GOTEO_FUNDIDO * (VEL_GOTEO_EN_AGUA if en_agua else 1.0) * f)
	var p: float = fase_actual() if gotea else 0.6
	var s: float = 1.0 - smoothstep(0.78, 1.0, _fundido)       # clásico: la masa se encoge del todo al final del fundido
	var q_fin: float = 0.0                                      # cuánto del final (0..1) lleva; 1 = soltada
	if final_gota:
		s = 1.0
		if _liberada:
			_t_fin += delta
			q_fin = 1.0
			var r: float = clampf(_t_fin / T_RECOGE, 0.0, 1.0)
			r = smoothstep(0.0, 1.0, r)
			p = lerpf(SUELTA_EN, 0.92, r)                       # el hilo se rompe y se recoge hacia el eje
			f = lerpf(FIN_DESDE, 0.2, r)
			s = 1.0 - smoothstep(T_RECOGE - 0.1, T_RECOGE - 0.1 + T_DESVANECE, _t_fin)   # lo que queda en el eje se desvanece
		elif _fundido > FIN_DESDE:
			if _p_fin < 0.0:
				_p_fin = 0.62
			var q: float = smoothstep(0.0, 1.0, clampf((_fundido - FIN_DESDE) / (1.0 - FIN_DESDE), 0.0, 1.0))
			q_fin = q
			p = lerpf(_p_fin, SUELTA_EN, q)                     # la masa se alarga en una última gota gorda y el cuello se adelgaza
		else:
			_p_fin = -1.0
		Sustancias.poner_fundido(_mat, f)
	# Geometría de la gota tal como la deja el shader (mismas fórmulas que `vertex()` de sustancia.gdshader): radio y altura de su ecuador
	var g: float = clampf(p / 0.8, 0.0, 1.0)
	var sc: float = smoothstep(0.0, 1.0, clampf((p - 0.8) / 0.12, 0.0, 1.0))
	var c: float = g * (1.0 - sc)
	var rg: float = lerpf(0.5, 1.0, c) * (1.0 + (CRECE_FINAL if final_gota else 1.3) * f)
	var bajada: float = caida + r_gota * 0.7
	if en_agua:
		# sobre el agua la gota gorda baja solo hasta la superficie: así no se hunde a medias (parecía un platillo)
		var permitido: float = (-alto + r_gota) - r_gota * rg - y_agua - 0.01
		bajada = clampf(permitido / maxf(f, 0.05), 0.0, bajada)
	var colgando: bool = final_gota and (_fundido > COLGAR_DESDE or _liberada)
	var y_c_fin: float = 0.0
	var sc_fin: float = 1.0
	if colgando:
		# Con el fuego, la gota gorda es la lágrima aparte (_gota, estrecha arriba) que cuelga del extremo de un hilo; la masa colgante solo pone el hilo (su bulbo se
		# colapsa a un hilo y baja con ella). Así no hay hombrera plana ni disco: hilo -> punta de la lágrima -> panza. La gota crece con el ciclo (o con el final) y
		# nunca pasa del tamaño de la del ciclo normal (menos que el pegote que era).
		var y_g0: float = -alto + r_gota
		var rg_t: float = lerpf(0.45, 0.95, c)
		sc_fin = rg_t / 0.8
		var punta_h: float = r_gota * 1.5 * sc_fin
		var suelo_ref: float = y_agua if en_agua else (-alto - caida)
		var holgura_c: float = -(r_gota * rg) + 0.03 - punta_h          # centro de la lágrima respecto a (y_g0 - D)
		var d_max: float = clampf(y_g0 + holgura_c - r_gota * 0.95 - suelo_ref, 0.02, 0.3)
		var d: float
		if _liberada:
			var rr: float = smoothstep(0.0, 1.0, clampf(_t_fin / T_RECOGE, 0.0, 1.0))
			d = _d_rel * (1.0 - rr)
		else:
			d = lerpf(0.02, d_max, c)
			_d_act = d
		bajada = d / maxf(f, 0.05)
		y_c_fin = y_g0 + holgura_c - d
		if not en_agua:
			y_c_fin = maxf(y_c_fin, suelo_ref + r_gota * rg_t * 0.3)
		if not _liberada and p < SUELTA_EN:
			_y_c_act = y_c_fin
			_sc_act = sc_fin
		Sustancias.poner_fundido(_mat_pasivo, f)
		# la lágrima luce como el pegote: puntos y burbujas del shader tal cual (null = valor por defecto), con el mismo aspecto y el mismo fundido
		if not _gota_igual and _gota != null:
			_mat_pasivo = _mat.duplicate() as ShaderMaterial       # el mismo material del pegote con todos sus uniforms (aspecto, fundido), solo sin deformar la malla
			_mat_pasivo.set_shader_parameter("colgante", 0.0)
			# la lágrima se ve algo más hondo de color que el pegote con el mismo material (su luz y su sombra son otras): se le quita parte de la rampa de grosor
			_mat_pasivo.set_shader_parameter("grosor_color", 0.3)
			_mat_pasivo.set_shader_parameter("emision_fundido", EMISION_FUNDIDO * brillo * 1.7)
			_gota.material_override = _mat_pasivo
			_gota_igual = true
	_bajada_ef = bajada
	_mat.set_shader_parameter("ciclo", p)
	_mat.set_shader_parameter("bajada_fundido", bajada)
	if final_gota:
		# al fundirse la gota no se recoge tanto hacia el eje: recogida y ensanchada era lo que la aplastaba en un platillo
		_mat.set_shader_parameter("estiramiento", 0.12 * (1.0 - 0.8 * clampf(f / 0.5, 0.0, 1.0)))
		# el cuello no se hincha y se adelgaza hasta un hilo: la masa se alarga en una gota gorda en vez de aplastarse en una seta
		var fm: float = clampf(f / FIN_DESDE, 0.0, 1.0)       # cuánto lleva fundido antes del final
		_mat.set_shader_parameter("crece_fundido", CRECE_FINAL)
		_mat.set_shader_parameter("colapso_gota", 1.0 - (1.0 - 0.06) * (1.0 if colgando else 0.0))
		_mat.set_shader_parameter("hinchazon_fundido", HINCHAZON_FUNDIDO * (1.0 - fm) * (1.0 - q_fin))
		_mat.set_shader_parameter("grosor_cuello", lerpf(0.5, 0.88, maxf(q_fin, fm)))
	_masa.scale = Vector3(s, s, s)
	if _gota != null:
		_gota.scale = Vector3.ONE
		if colgando:
			if _liberada:
				# la última gota gorda: cae desde donde estaba, entra en el agua (onda, plof, hilos) o en el charco, que la absorbe
				var y: float = _y_rel - 0.5 * GRAVEDAD_ULTIMA * _t_fin * _t_fin
				var tope: float = y_agua if en_agua else (-alto - caida + r_gota * 0.6)
				if y <= tope and not _aterrizada:
					_aterrizada = true
					_t_aterriza = _t_fin
					if en_agua:
						_chapoteo(y_agua, true)
				_gota.visible = not _aterrizada
				_gota.scale = Vector3.ONE * _rg_rel
				_gota.position = Vector3(_desvio.x, maxf(y, tope), _desvio.z)
			elif p >= SUELTA_EN:
				# se suelta una gota del ciclo: la lágrima cae desde donde colgaba
				var dt2: float = (p - SUELTA_EN) * PERIODO
				var y2: float = _y_c_act - 0.5 * GRAVEDAD * dt2 * dt2
				var tope2: float = y_agua if en_agua else (-alto - caida + r_gota * 0.6)
				if y2 <= tope2 and not _salpicado:
					_salpicado = true
					if en_agua:
						_chapoteo(y_agua)
				_gota.visible = y2 > tope2
				_gota.scale = Vector3.ONE * _sc_act
				_gota.position = Vector3(_desvio.x, maxf(y2, tope2), _desvio.z)
			else:
				# la gota cuelga del hilo, creciendo
				_salpicado = false
				_gota.visible = true
				_gota.scale = Vector3.ONE * sc_fin
				_gota.position = Vector3(_desvio.x, y_c_fin, _desvio.z)
		elif p >= SUELTA_EN:
			var dt: float = (p - SUELTA_EN) * PERIODO
			var y: float = (-alto + r_gota) - 0.5 * GRAVEDAD * dt * dt
			var suelo: float = -alto - caida + r_gota * 0.6
			if en_agua:
				# cae hasta la superficie y desaparece (sin charco); solo se oye/ve la onda si el fuego la está fundiendo: en reposo, entra sin ruido
				suelo = y_agua
				if y <= suelo and not _salpicado and s > 0.05:
					_salpicado = true
					if _fundido > 0.05:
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
		var r_eq: float = r_gota * rg * s
		var y_eq: float = ((-alto + r_gota) + (1.0 - c) * 0.12 * 0.85 - bajada * f) * s
		var y_suelo: float = -alto - caida - 0.004
		var k: float = smoothstep(0.1, 0.7, FIN_DESDE if en_final else f)
		var radio: float = lerpf(RADIO_CHARCO, RADIO_CHARCO_FUNDIDO, k)
		if final_gota:
			# el charco se hincha un poco cuando cae la última gota y se funde con ella (se desvanece), sin desaparecer de golpe
			if _aterrizada:
				var tl: float = _t_fin - _t_aterriza
				radio *= (1.0 + 0.2 * (1.0 - smoothstep(0.0, 0.3, tl))) * (1.0 - smoothstep(0.25, 0.95, tl))
		else:
			radio *= 1.0 - smoothstep(0.85, 1.0, _fundido)
		var alto_ch: float = ALTURA_CHARCO * radio
		# la masa se apoya cuando su fondo toca el charco: el filete cóncavo sube hasta su ecuador, sin junta
		var holgura: float = (y_eq - r_gota * rg * s) - y_suelo - alto_ch
		var m: float = (1.0 - smoothstep(0.0, 0.8 * maxf(r_eq, 0.001), holgura)) * s * s * (0.0 if colgando else 1.0)
		var filete: float = maxf((y_eq - y_suelo) - alto_ch * 0.95, 0.0) * m
		radio = maxf(radio, r_eq * m + filete * 0.9 + 0.05) if m > 0.0 else radio
		radio = minf(radio, radio_charco_max)          # el charco no pasa de la casilla (ni de la pared del canal)
		_mat_charco.set_shader_parameter("charco_radio", maxf(radio, 0.0001))
		_mat_charco.set_shader_parameter("charco_alto", alto_ch)
		_mat_charco.set_shader_parameter("charco_columna", r_eq * m * 0.9)    # algo por dentro del ecuador: la unión con la gota queda tapada, sin dientes
		_mat_charco.set_shader_parameter("charco_filete", filete)
		_charco.position = Vector3(_desvio.x * rg * s, y_suelo, _desvio.z * rg * s)
		_charco.visible = radio > 0.002
	if _liberada and _t_fin > T_RECOGE + T_DESVANECE + 0.15:
		queue_free()