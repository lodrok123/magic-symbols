class_name SomnolenciaMid
extends Node
## LA SOMNOLENCIA DE MID (27/12/2026, docs/conceptos/gatipedro/FICHA.md §4). 0-100; la sube el goteo del Gatipedro.
##   25 bosteza (sin texto ni voz: solo queda en el registro) · 50 anda más despacio · 75 le pesan los párpados (dos bandas oscuras) · 100 se duerme 2 s: ni anda ni lanza, y despierta en 40.
## Fuera del goteo decae. La precisión del dibujo de glifos NO se toca.
## Cuelga de la jugadora (`de(j, true)` la crea). Aquí va también el «no puedes lanzar un momento» del lengüetazo (`bloquear_lanzar`).

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const NOMBRE: String = "SomnolenciaMid"
const EN_GOTEO_S: float = 0.25

static var ACTIVA: bool = true

var jugador: Node3D = null
var valor: float = 0.0
var t_sueno: float = 0.0             ## s de sueño que quedan
var t_sin_lanzar: float = 0.0
var bostezos: int = 0
var _t_goteo: float = 0.0
var _t_zz: float = 0.0
var _nivel: String = ""
var _capa: CanvasLayer = null
var _banda_alta: ColorRect = null
var _banda_baja: ColorRect = null


static func de(j: Node, crear: bool = false) -> SomnolenciaMid:
	if j == null or not is_instance_valid(j):
		return null
	var n: Node = j.get_node_or_null(NOMBRE)
	if n != null or not crear:
		return n as SomnolenciaMid
	var s := SomnolenciaMid.new()
	s.name = NOMBRE
	s.jugador = j as Node3D
	s._nivel = Cartografia.nivel
	j.add_child(s)
	return s


static func mult_vel(j: Node) -> float:
	var s: SomnolenciaMid = de(j)
	return F.MID_LENTA_X if s != null and ACTIVA and s.valor >= F.MID_LENTA else 1.0


static func duerme(j: Node) -> bool:
	var s: SomnolenciaMid = de(j)
	return s != null and ACTIVA and s.t_sueno > 0.0


static func impide_lanzar(j: Node) -> bool:
	var s: SomnolenciaMid = de(j)
	return s != null and (s.t_sin_lanzar > 0.0 or (ACTIVA and s.t_sueno > 0.0))


static func reiniciar_de(j: Node) -> void:
	var s: SomnolenciaMid = de(j)
	if s != null:
		s.reiniciar()


func sumar(cuanto: float) -> void:
	if not ACTIVA or t_sueno > 0.0:
		return
	var antes: float = valor
	valor = clampf(valor + cuanto, 0.0, F.MID_DUERME)
	en_goteo()
	if antes < F.MID_BOSTEZA and valor >= F.MID_BOSTEZA:
		bostezos += 1
		PlayLog.event("mid_bosteza")
	if valor >= F.MID_DUERME:
		_dormirse()


## Lo llama cada fotograma quien le está goteando encima: mientras dura, no decae.
func en_goteo() -> void:
	_t_goteo = EN_GOTEO_S


## Deja sin poder lanzar `segundos` (el lengüetazo).
func bloquear_lanzar(segundos: float) -> void:
	t_sin_lanzar = maxf(t_sin_lanzar, segundos)


func reiniciar() -> void:
	valor = 0.0
	t_sueno = 0.0
	t_sin_lanzar = 0.0
	_t_goteo = 0.0
	_pintar()


func _dormirse() -> void:
	t_sueno = F.SUENO_MID_S
	_t_zz = 0.0
	PlayLog.event("mid_se_duerme")
	var lanz: Variant = jugador.get("lanz") if jugador != null else null
	if lanz != null and is_instance_valid(lanz):
		if bool(lanz.get("conjurando")):
			lanz.call("cancelar_conjuro")
		if bool(lanz.get("modo_lanzar")):
			lanz.call("_cancelar_modo")


func _process(delta: float) -> void:
	paso(delta)


func paso(delta: float) -> void:
	if Cartografia.nivel != _nivel:
		_nivel = Cartografia.nivel
		reiniciar()
	if jugador != null and bool(jugador.get("muerto")):
		reiniciar()
		return
	t_sin_lanzar = maxf(0.0, t_sin_lanzar - delta)
	if t_sueno > 0.0:
		t_sueno -= delta
		_t_zz -= delta
		if _t_zz <= 0.0:
			_t_zz = 0.8
			_flotante("Zz", Color(0.75, 0.8, 1.0))
		if t_sueno <= 0.0:
			t_sueno = 0.0
			valor = F.MID_AL_DESPERTAR
			PlayLog.event("mid_despierta")
	elif _t_goteo > 0.0:
		_t_goteo -= delta
	else:
		valor = maxf(0.0, valor - F.MID_DECAE_POR_S * delta)
	_pintar()


## Cuánto tapan los párpados (0 = nada; fracción del alto de la pantalla que come cada banda).
func parpados() -> float:
	if not ACTIVA:
		return 0.0
	if t_sueno > 0.0:
		return 0.42
	if valor < F.MID_PARPADOS:
		return 0.0
	return lerpf(0.08, 0.3, (valor - F.MID_PARPADOS) / (F.MID_DUERME - F.MID_PARPADOS))


func _pintar() -> void:
	var cuanto: float = parpados()
	if cuanto <= 0.0:
		if _capa != null:
			_capa.visible = false
		return
	if _capa == null:
		_montar()
	_capa.visible = true
	var latido: float = 0.025 * sin(float(Time.get_ticks_msec()) * 0.004)      # se entrecierran
	_banda_alta.anchor_bottom = clampf(cuanto + latido, 0.0, 0.48)
	_banda_baja.anchor_top = 1.0 - clampf(cuanto + latido, 0.0, 0.48)


func _montar() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 48                     # justo por debajo de las viñetas de golpe (49-51)
	add_child(_capa)
	var sombra := Shader.new()
	sombra.code = "shader_type canvas_item;\nuniform bool arriba = true;\nvoid fragment() {\n\tfloat d = arriba ? 1.0 - UV.y : UV.y;\n\tCOLOR = vec4(0.03, 0.02, 0.06, 0.92 * smoothstep(0.0, 0.55, d));\n}\n"
	for arriba in [true, false]:
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = sombra
		m.set_shader_parameter("arriba", arriba)
		r.material = m
		r.anchor_right = 1.0
		_capa.add_child(r)
		if arriba:
			_banda_alta = r
		else:
			r.anchor_bottom = 1.0
			_banda_baja = r


func _flotante(txt: String, color: Color) -> void:
	if jugador != null and jugador.get("mundo") != null:
		Combate3D.flotante(jugador.get("mundo"), jugador.position + Vector3(0, 1.9, 0), txt, color, 0.9)
