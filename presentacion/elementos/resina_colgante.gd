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
const GROSOR_CHARCO: float = 0.55       ## escala vertical del charco respecto a la horizontal (la malla ya es una cúpula baja: `Sustancias.ALTO_CHARCO`)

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

var congelado: bool = false             ## el reloj del ciclo está parado (capturas y pruebas)
var _t: float = 0.0
var _fundido: float = 0.0
var _masa: MeshInstance3D = null
var _gota: MeshInstance3D = null
var _charco: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _mat_pasivo: ShaderMaterial = null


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
		_charco.mesh = Sustancias.malla_charco(semilla)       # cúpula con borde redondeado y contorno irregular
		_charco.material_override = _mat_pasivo
		_charco.position = Vector3(_desvio.x, -alto - caida - 0.004, _desvio.z)
		add_child(_charco)
	_actualizar(0.0)


## Fundido de la resina: 0 sólida, 1 del todo fundida.
func poner_fundido(k: float) -> void:
	_fundido = clampf(k, 0.0, 1.0)
	Sustancias.poner_fundido(_mat, _fundido)
	Sustancias.poner_fundido(_mat_pasivo, _fundido * 0.3)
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
	if not congelado:
		_t += delta * (1.0 + VEL_GOTEO_FUNDIDO * _fundido)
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
			_gota.visible = y > suelo and s > 0.05
			_gota.position = Vector3(_desvio.x, maxf(y, suelo), _desvio.z)
		else:
			_gota.visible = false
	if _charco != null:
		var k: float = smoothstep(0.1, 0.7, _fundido)
		var r: float = lerpf(RADIO_CHARCO, RADIO_CHARCO_FUNDIDO, k) * (1.0 - smoothstep(0.85, 1.0, _fundido))
		_charco.scale = Vector3(maxf(r, 0.0001), maxf(r * GROSOR_CHARCO, 0.0001), maxf(r, 0.0001))
