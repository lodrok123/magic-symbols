extends Node3D
## MODO CASTEO CON LIBRO del LabVfxComparativa3D (9/12, Pablo: «mira el concepto para la nueva animación de cast; revísala y haz las 3 variantes»; vídeo de Kling
## kling_20261209_VIDEO_Fixed_came_4157_0.mp4). No es un lab nuevo: Ctrl+L dentro del lab de VFX, o LAB_CAST_LIBRO.cmd, que lo abre ya puesto.
## Lo que enseña el vídeo y se reproduce aquí con la jugadora real (concepto «el libro es la varita», docs/CONCEPTO_CASTEO_LIBRO_2026-12-08.md):
##   1 FRENTE (fuego)  el libro sale de la cadera al pecho y se abre · el índice derecho MOJA la página (que brilla) · tira de la tinta (un hilo de la página al dedo) ·
##                     extiende el brazo y SEÑALA: la bola nace en la punta del dedo y sale volando. El libro sigue abierto y al final se cierra y vuelve a la cadera.
##   2 ARRIBA (agua)   igual hasta tirar de la tinta, pero el brazo SUBE y del dedo sale una columna de agua hacia arriba.
##   3 SUELO (tierra)  el libro se CIERRA y se queda en la mano izquierda · se arrodilla (CollectObject) · el índice toca el suelo · se abre un CÍRCULO rúnico y brotan
##                     PÚAS de tierra alrededor · se levanta.
## Con el proceso del juego: ESPACIO (1.ª) = apuntar (fuego/agua: el dedo se queda en la página brillando; tierra: libro cerrado y la carga en el dedo) ·
## ESPACIO (2.ª) = soltar (el resto del gesto) · Intro = todo seguido · Retroceso = cancelar.
## Cómo se mueve el cuerpo: el clip de mantener el conjuro de UAL (o CollectObject al arrodillarse) y, encima, dos IK de dos huesos (TwoBoneIK3D, Godot 4.6+):
## la izquierda sostiene el libro, la derecha va a la página, tira y señala; y DedoSenala3D cierra la mano dejando el índice recto.
## Todo lo ajustable es `static var` (T_*, LIBRO_*, POS_*): Pablo lo cambia aquí; el panel enseña los valores.

const NOMBRE: String = "CastLibro"
const RUTA: String = "res://laboratorios/lab_cast_libro.gd"
const ARG: String = "cast-libro"
const DedoSenala = preload("res://laboratorios/cast_libro/dedo_senala_3d.gd")

const VARIANTES: Array = ["frente", "arriba", "suelo"]
const ELEMENTO: Dictionary = {"frente": "fuego", "arriba": "agua", "suelo": "tierra"}
## Color de la tinta, de la página y del círculo (fuego: rojo anaranjado, nunca amarillo; agua: el azul claro del agua del mundo; tierra: ocre).
const COLOR: Dictionary = {"fuego": Color(1.0, 0.33, 0.1), "agua": Color(0.35, 0.78, 1.0), "tierra": Color(0.93, 0.58, 0.24)}
const LENTAS: Array = [1.0, 0.25, 0.1]

## --- Tiempos (s, al ritmo del juego; T alterna con el ritmo del vídeo: ×RITMO_VIDEO) ---
static var T_SACAR: float = 0.20          ## el libro de la cadera al pecho, abriéndose
static var T_MOJAR: float = 0.14          ## el índice baja a la página
static var T_TIRAR: float = 0.16          ## la tinta sale de la página con el dedo
static var T_SENALAR: float = 0.12        ## el brazo se estira (frente) o sube (arriba); al final NACE el hechizo
static var T_REMATE: float = 0.45         ## el brazo se queda señalando y el libro abierto
static var T_GUARDAR: float = 0.30        ## el libro se cierra y vuelve a la cadera
static var T_CERRAR: float = 0.12         ## (suelo) el libro se cierra en la mano
static var RITMO_VIDEO: float = 3.0       ## «ritmo vídeo»: todo más lento, como el concepto de Kling (unos 3 s por variante)
## (suelo) CollectObject: baja de a→b, se queda tocando el suelo `T_TOCA` y sube de c→d; velocidad del clip.
static var SUELO_BAJA: Vector2 = Vector2(0.45, 1.55)
static var SUELO_SUBE: Vector2 = Vector2(3.45, 4.6)
static var SUELO_VEL: float = 2.6
static var T_TOCA: float = 0.55
static var N_PUAS: int = 6
static var CHORRO_LARGO: float = 1.3       ## arriba: largo del chorro de agua que sale del dedo, en alturas de la jugadora
static var CHORRO_RADIO: float = 0.05      ## arriba: radio del chorro donde se abre (en el dedo es el del haz del toy)
static var CHORRO_VIDA: float = 0.8        ## arriba: s que se sostiene el chorro entero (sin contar lo que tarda en salir y en romperse en gotas)
static var RADIO_CARGA: float = 0.06      ## radio final de la carga en la punta del dedo, en alturas (la del juego es 0,12 m)

## --- El libro ---
static var LIBRO_ANCHO: float = 0.30      ## ancho del libro ABIERTO en alturas de la jugadora (la jugadora mide 1 m en el lab)
static var LIBRO_INCLINA: float = 10.0    ## grados: las páginas miran arriba y hacia ella (la cámara del juego mira desde arriba)
static var POS_LIBRO: Vector3 = Vector3(0.24, -0.18, -0.04)   ## (adelante, arriba, lado +derecha) respecto al pecho, en alturas
static var POS_TIRAR_FRENTE: Vector3 = Vector3(0.30, 0.04, 0.16)   ## adonde lleva el dedo al tirar de la tinta, respecto al hombro derecho
static var POS_TIRAR_ARRIBA: Vector3 = Vector3(0.10, 0.20, 0.10)
static var DIR_SENALA_ARRIBA: Vector3 = Vector3(0.18, 1.0, 0.05)   ## hacia dónde se estira el brazo al subir (adelante, arriba, lado)

var _lab: Node3D = null
var variante_i: int = 0
var fase: String = "quieto"               ## quieto · apuntar · soltar
var _t: float = 0.0
var ritmo_video: bool = false
var lenta_i: int = 0
var pausa: bool = false
var _auto_soltar: float = -1.0            ## Intro: s que se queda en el bucle antes de soltar solo
var _eventos: Dictionary = {}             ## eventos de esta fase ya disparados

var _sk: Skeleton3D = null
var _ik_izq: TwoBoneIK3D = null
var _ik_der: TwoBoneIK3D = null
var _dedo: SkeletonModifier3D = null
var _obj_izq: Node3D = null
var _obj_der: Node3D = null
var _polo_izq: Node3D = null
var _polo_der: Node3D = null
var _libro: GrimorioArticulado3D = null
var _brillo: MeshInstance3D = null
var _luz: OmniLight3D = null
var _hilo: MeshInstance3D = null
var _hilo_mat: ShaderMaterial = null
var _circulo: MeshInstance3D = null
var _circulo_mat: ShaderMaterial = null
var _carga: Node3D = null
var _chorro: Node3D = null                 ## arriba: el chorro de agua, que sigue al dedo hasta que baja el brazo
var _b: Dictionary = {}                   ## índices de huesos
var _desde_cinto: Transform3D = Transform3D.IDENTITY
var _der_desde: Vector3 = Vector3.ZERO    ## dónde estaba el objetivo de la derecha al empezar el tramo
var _punto_toque: Vector3 = Vector3.ZERO
var ultimo: Dictionary = {}               ## lo último que nació: {variante, punto, t}


# ------------------------------------------------------------------ desde el lab ------------------------------------------------------------------

static func alternar(lab: Node3D) -> Node:
	var m: Node = lab.get_node_or_null(NOMBRE)
	if m != null:
		m.call("quitar")
		return null
	return poner(lab)


static func poner(lab: Node3D) -> Node:
	var m: Node3D = (load(RUTA) as GDScript).new()
	m.name = NOMBRE
	m.set("_lab", lab)
	lab.add_child(m)
	return m


static func de(lab: Node3D) -> Node:
	return lab.get_node_or_null(NOMBRE)


static func texto(lab: Node3D) -> String:
	var m: Node = de(lab)
	if m == null:
		return "\nCtrl+L MODO CASTEO CON LIBRO (concepto del 9/12: frente, arriba, suelo)"
	return String(m.call("texto_modo"))


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _ready() -> void:
	var pj: Pj3D = _pj()
	if pj == null:
		return
	var sks: Array[Node] = pj._modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	_sk = sks[0] as Skeleton3D
	for n in ["Hips", "Spine2", "Neck", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "RightHandIndex4", "RightShoulder"]:
		_b[n] = _sk.find_bone("mixamorig_" + n)
	_obj_izq = _marcador()
	_obj_der = _marcador()
	_polo_izq = _marcador()
	_polo_der = _marcador()
	_ik_izq = _ik("Left", _obj_izq, _polo_izq, 0.0)
	# La derecha: la «punta» es la del índice (el hueso de la mano alargado lo que mide del dedo), para que sea el dedo el que toque la página.
	_ik_der = _ik("Right", _obj_der, _polo_der, _largo_dedo())
	_dedo = DedoSenala.new()
	_dedo.name = "CastLibroDedo"
	_dedo.influence = 0.0
	_sk.add_child(_dedo)
	_libro = GrimorioArticulado3D.new()                 # 9/12: el grimorio del cinto partido para que se abra (antes, el libro de cajas de la ceremonia)
	_libro.name = "LibroCasteo"
	_libro.top_level = true
	add_child(_libro)
	_libro.preparar(Equipo3D.nivel_grimorio)            # el mismo que lleva en el cinto
	_libro.visible = false
	_brillo = _crear_brillo()
	_libro.pagina.add_child(_brillo)
	_luz = OmniLight3D.new()
	_luz.light_energy = 0.0
	_luz.omni_range = 0.6
	_luz.shadow_enabled = false
	_libro.pagina.add_child(_luz)
	_luz.position = Vector3(0, 0.25, 0)
	_crear_hilo()
	_crear_circulo()
	# Cámara libre de tres cuartos, como el vídeo.
	var camaras: Array = _lab.get("CAMARAS")
	_lab.call("poner_camara", camaras.find("libre"))
	_lab.set("_orb_dist", 1.6)
	_mirar_al_frente()
	var d: Vector3 = _dir()
	_lab.set("_orb_yaw", atan2(d.x, d.z) + 0.75)           # de frente, un poco ladeada (se ven el libro y el dedo); la cámara está en foco + (sin, ·, cos) × dist
	_lab.set("_orb_pitch", 0.25)
	_lab.set("_orb_pan", Vector3(0, -0.4, 0))              # el foco del lab está a 0,9 m (por encima de la cabeza: mide 1 m)


## La jugadora del lab mira a +Z hasta que anda, y `_dir` empieza en −Z: se la gira hacia `_dir` (como hace el lab al andar), para que libro, dedo y hechizo vayan al frente.
func _mirar_al_frente() -> void:
	var pj: Pj3D = _pj()
	if pj == null:
		return
	pj.look_at(pj.global_position + _dir(), Vector3.UP)
	pj.rotate_y(PI)                                         # los modelos miran a +Z


func quitar() -> void:
	Engine.time_scale = 1.0
	_lab.set("_orb_pan", Vector3.ZERO)
	_terminar()
	for n in [_ik_izq, _ik_der, _dedo]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	for n in [_obj_izq, _obj_der, _polo_izq, _polo_der]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	queue_free()


func _marcador() -> Node3D:
	var n := Node3D.new()
	n.top_level = true
	add_child(n)
	return n


func _ik(lado: String, objetivo: Node3D, polo: Node3D, alarga: float) -> TwoBoneIK3D:
	var ik := TwoBoneIK3D.new()
	ik.name = "CastLibroIK" + lado
	ik.influence = 0.0
	_sk.add_child(ik)
	ik.setting_count = 1
	ik.set_root_bone_name(0, "mixamorig_%sArm" % lado)
	ik.set_middle_bone_name(0, "mixamorig_%sForeArm" % lado)
	ik.set_end_bone_name(0, "mixamorig_%sHand" % lado)
	ik.set_target_node(0, ik.get_path_to(objetivo))
	ik.set_pole_node(0, ik.get_path_to(polo))
	if alarga > 0.0:
		ik.set_extend_end_bone(0, true)
		ik.set_end_bone_length(0, alarga)
	return ik


## Lo que mide el dedo índice desde la muñeca (en el espacio del esqueleto, que es lo que pide el IK).
func _largo_dedo() -> float:
	var h: int = int(_b["RightHand"])
	var p: int = int(_b["RightHandIndex4"])
	if h < 0 or p < 0:
		return 0.0
	return _sk.get_bone_global_rest(h).origin.distance_to(_sk.get_bone_global_rest(p).origin)


func _crear_brillo() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.40)                          # 9/12: dentro de la página del grimorio (con 0,5 × 0,62 se desbordaba y parecía una losa encendida)
	mi.mesh = q
	mi.rotation.x = -PI / 2.0
	mi.position.y = 0.006
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex
	m.albedo_color = Color(1, 0.4, 0.1, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


const HILO_SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform float energia = 1.0;
void fragment() {
	float a = abs(UV.y - 0.5) * 2.0;
	float nucleo = smoothstep(0.45, 0.0, a);
	float halo = smoothstep(1.0, 0.0, a);
	float flujo = 0.6 + 0.4 * sin(UV.x * 18.0 - TIME * 14.0);
	ALBEDO = mix(color.rgb, vec3(1.0, 0.92, 0.85), nucleo * 0.35) * energia * (0.8 + 0.6 * flujo);
	ALPHA = clamp((nucleo + halo * 0.5) * energia, 0.0, 1.0);
}
"""


func _crear_hilo() -> void:
	_hilo = MeshInstance3D.new()
	_hilo.top_level = true
	_hilo.mesh = ImmediateMesh.new()
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = HILO_SHADER
	_hilo_mat = ShaderMaterial.new()
	_hilo_mat.shader = sh
	_hilo.material_override = _hilo_mat
	add_child(_hilo)


const CIRCULO_SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color = vec4(0.93, 0.58, 0.24, 1.0);
uniform float abre = 1.0;      // 0 → 1: el círculo se dibuja del centro hacia fuera
uniform float energia = 1.0;
float anillo(float r, float c, float w) { return smoothstep(w, 0.0, abs(r - c)); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float giro = TIME * 0.6;
	float k = anillo(r, 0.92, 0.035) + anillo(r, 0.80, 0.02) + anillo(r, 0.42, 0.025) * 0.8;
	// marcas rúnicas entre los dos anillos de fuera: ocho trazos que giran despacio
	float marcas = step(0.84, r) * step(r, 0.89) * step(0.55, fract((ang + giro) * 8.0 / 6.2832));
	// estrella de seis puntas (dos triángulos) dentro
	float tri = 0.0;
	for (int i = 0; i < 6; i++) {
		float a0 = float(i) * 1.0472 - giro * 0.5;
		vec2 n = vec2(cos(a0), sin(a0));
		tri += smoothstep(0.02, 0.0, abs(dot(p, n) - 0.40)) * step(r, 0.80);
	}
	float dibujo = clamp(k + marcas * 0.8 + tri * 0.6, 0.0, 1.0);
	float frente = smoothstep(abre * 1.05, abre * 1.05 - 0.08, r);   // lo que ya se ha dibujado
	float centro = smoothstep(0.35, 0.0, r) * 0.35;
	ALBEDO = color.rgb * 1.6;
	ALPHA = clamp((dibujo + centro) * frente * energia, 0.0, 1.0);
}
"""


func _crear_circulo() -> void:
	_circulo = MeshInstance3D.new()
	_circulo.top_level = true
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	_circulo.mesh = q
	_circulo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = CIRCULO_SHADER
	_circulo_mat = ShaderMaterial.new()
	_circulo_mat.shader = sh
	_circulo.material_override = _circulo_mat
	_circulo.visible = false
	add_child(_circulo)


# ------------------------------------------------------------------ datos ------------------------------------------------------------------

func variante() -> String:
	return String(VARIANTES[variante_i])


func elemento() -> String:
	return String(ELEMENTO[variante()])


func _pj() -> Pj3D:
	return _lab.get("_pj") as Pj3D


func _dir() -> Vector3:
	var d: Vector3 = _lab.get("_dir")
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


func _alto() -> float:
	var pj: Pj3D = _pj()
	return pj.alto_modelo() * pj.scale.y if pj != null else 1.0


func _hueso(n: String) -> Vector3:
	var i: int = int(_b.get(n, -1))
	if _sk == null or i < 0:
		return Vector3.ZERO
	return _sk.global_transform * _sk.get_bone_global_pose(i).origin


func punta_dedo() -> Vector3:
	return _hueso("RightHandIndex4")


## (adelante, arriba, lado) en alturas de la jugadora → vector del mundo.
func _rel(v: Vector3) -> Vector3:
	var f: Vector3 = _dir()
	var der: Vector3 = f.cross(Vector3.UP)
	return (f * v.x + Vector3.UP * v.y + der * v.z) * _alto()


func _escala_tiempo() -> float:
	return RITMO_VIDEO if ritmo_video else 1.0


# ------------------------------------------------------------------ teclas ------------------------------------------------------------------

func tecla(k: InputEventKey) -> bool:
	match k.keycode:
		KEY_1, KEY_2, KEY_3:
			if fase == "quieto":
				variante_i = k.keycode - KEY_1
		KEY_SPACE:
			if fase == "quieto":
				empezar_apuntar()
			elif fase == "apuntar":
				soltar()
		KEY_ENTER, KEY_KP_ENTER:
			if fase == "quieto":
				empezar_apuntar()
				_auto_soltar = 0.25
		KEY_BACKSPACE:
			if fase == "apuntar":
				_terminar()
		KEY_T:
			ritmo_video = not ritmo_video
		KEY_K:
			pausa = not pausa
			Engine.time_scale = 0.0 if pausa else float(LENTAS[lenta_i])
		KEY_L:
			lenta_i = (lenta_i + 1) % LENTAS.size()
			if not pausa:
				Engine.time_scale = float(LENTAS[lenta_i])
		_:
			return false
	return true


# ------------------------------------------------------------------ el proceso ------------------------------------------------------------------

func empezar_apuntar() -> void:
	var pj: Pj3D = _pj()
	if pj == null or _sk == null:
		return
	_limpiar_efectos()
	_mirar_al_frente()
	fase = "apuntar"
	_t = 0.0
	_eventos = {}
	_auto_soltar = -1.0
	# El libro del cinto se esconde: el que se ve es el articulado, que sale de donde estaba.
	var cinto: Node3D = pj._libro_cinto()
	_desde_cinto = _libro_en_cinto()
	if cinto != null:
		cinto.visible = false
	_libro.visible = true
	_libro.poner_apertura(0.0)
	_libro.global_transform = _desde_cinto
	var clip: String = pj.clip_de("cast_conjuro_mantener")
	if clip != "":
		pj._ap.play(clip, 0.2, 1.0)
	if variante() == "suelo":
		pj._brazo_libro_lado("izquierda")
		pj._brazo_libro_peso(0.9)                      # el brazo del libro en su pose: el libro cerrado va en la mano
	_poner_color(elemento())


func soltar() -> void:
	if fase != "apuntar":
		return
	fase = "soltar"
	_t = 0.0
	_eventos = {}
	_der_desde = _obj_der.global_position
	var pj: Pj3D = _pj()
	if variante() == "suelo" and pj != null:
		var clip: String = pj.clip_de("pick_up")
		if clip != "":
			pj._ap.play(clip, 0.15, SUELO_VEL / _escala_tiempo())
			pj._ap.seek(SUELO_BAJA.x, true)
		var pie: Vector3 = pj.global_position
		_punto_toque = pie + _rel(Vector3(0.34, 0.0, 0.06))
		_punto_toque.y = pie.y + 0.005


## Fin: el libro vuelve al cinto, los IK se apagan y el cuerpo vuelve a idle.
func _terminar() -> void:
	_cortar_chorro()
	fase = "quieto"
	_t = 0.0
	var pj: Pj3D = _pj()
	if pj != null:
		var cinto: Node3D = pj._libro_cinto()
		if cinto != null:
			cinto.visible = true
		pj._brazo_libro_peso(0.0)
		var idle: String = pj.clip_de("idle")
		if idle != "":
			pj._ap.play(idle, 0.25, 1.0)
	if _libro != null:
		_libro.visible = false
	for m in [_ik_izq, _ik_der, _dedo]:
		if m != null:
			m.influence = 0.0
	_quitar_carga()
	if _hilo != null:
		(_hilo.mesh as ImmediateMesh).clear_surfaces()
	if _luz != null:
		_luz.light_energy = 0.0
	_poner_brillo(0.0)


func _limpiar_efectos() -> void:
	_quitar_carga()
	if _circulo != null:
		_circulo.visible = false


func _quitar_carga() -> void:
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("cancelar_carga"):
		_carga.call("cancelar_carga")
	_carga = null


func _process(delta: float) -> void:
	if _sk == null or fase == "quieto" and not _circulo.visible:
		return
	var dt: float = delta / _escala_tiempo()
	_t += dt
	if fase == "apuntar":
		_apuntar(_t)
		if _auto_soltar >= 0.0 and _t >= (T_SACAR + T_MOJAR if variante() != "suelo" else T_SACAR + T_CERRAR):
			_auto_soltar -= dt
			if _auto_soltar <= 0.0:
				_auto_soltar = -1.0
				soltar()
	elif fase == "soltar":
		match variante():
			"suelo":
				_soltar_suelo(_t)
			_:
				_soltar_mano(_t)
	if _carga != null and is_instance_valid(_carga):
		_carga.global_position = punta_dedo()
	_circulo_vivo(delta)


# ---------------------------------------- el libro y las manos ----------------------------------------

## Dónde va el libro abierto: delante del pecho, inclinado hacia ella y hacia arriba.
func _libro_pecho() -> Transform3D:
	var f: Vector3 = _dir()
	var der: Vector3 = f.cross(Vector3.UP)
	var b := Basis(der, Vector3.UP, -f)                    # x = su derecha (las tapas se abren a los lados), y = las páginas, z = el lomo
	b = b * Basis(Vector3.RIGHT, deg_to_rad(LIBRO_INCLINA))
	var esc: float = LIBRO_ANCHO * _alto() / GrimorioArticulado3D.ANCHO_ABIERTO
	return Transform3D(b.scaled(Vector3.ONE * esc), _hueso("Spine2") + _rel(POS_LIBRO))


## El libro cerrado en la mano izquierda (suelo): sigue a la mano, como el grimorio del juego.
func _libro_mano() -> Transform3D:
	var i: int = int(_b["LeftHand"])
	var g: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(i)
	var base := Transform3D(g.basis.orthonormalized(), g.origin)
	var off := Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(90.0), 0.0)), Vector3(0.0, 0.05, 0.03) * _alto())
	var esc: float = _desde_cinto.basis.get_scale().x       # cerrado en la mano: del tamaño del grimorio del cinto
	var t: Transform3D = base * off
	return Transform3D(t.basis.scaled(Vector3.ONE * esc), t.origin)


## Mezcla dos transformaciones (posición en arco: sube un poco a mitad de camino).
func _mezclar(a: Transform3D, b: Transform3D, k: float, arco: float = 0.0) -> Transform3D:
	var qa: Quaternion = a.basis.get_rotation_quaternion()
	var qb: Quaternion = b.basis.get_rotation_quaternion()
	var sa: float = a.basis.get_scale().x
	var sb: float = b.basis.get_scale().x
	var p: Vector3 = a.origin.lerp(b.origin, k) + Vector3.UP * arco * sin(k * PI)
	return Transform3D(Basis(qa.slerp(qb, k)).scaled(Vector3.ONE * lerpf(sa, sb, k)), p)


## La mano izquierda agarra el borde de fuera de la tapa izquierda, por debajo (como en el vídeo), y el codo hacia fuera y abajo.
func _mano_izq_al_libro() -> void:
	_obj_izq.global_position = _libro.to_global(Vector3(-0.40, -0.12, 0.05))
	_polo_izq.global_position = _hueso("LeftArm") + _rel(Vector3(-0.15, -0.45, -0.35))


func _polo_derecho(arriba: bool = false) -> void:
	_polo_der.global_position = _hueso("RightArm") + _rel(Vector3(-0.1, 0.2 if arriba else -0.45, 0.4))


func _pagina() -> Vector3:
	return _libro.pagina.global_position + _libro.global_transform.basis.y.normalized() * 0.004 * _alto()


static func _suave(x: float) -> float:
	var k: float = clampf(x, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _tramo(t: float, a: float, dura: float) -> float:
	return _suave((t - a) / maxf(dura, 0.0001))


# ---------------------------------------- APUNTAR ----------------------------------------

func _apuntar(t: float) -> void:
	var k_sacar: float = _tramo(t, 0.0, T_SACAR)
	if variante() == "suelo":
		# El libro sale, pero CERRADO y a la mano: es la mano la que va a tocar el suelo.
		_libro.global_transform = _mezclar(_desde_cinto, _libro_mano(), k_sacar, 0.05 * _alto())
		_libro.poner_apertura(0.0)
		_dedo.influence = _tramo(t, T_SACAR * 0.5, T_CERRAR)
		if t >= T_SACAR and not _eventos.has("carga"):
			_eventos["carga"] = true
			_empezar_carga(0.6)
		return
	_libro.global_transform = _mezclar(_desde_cinto, _libro_pecho(), k_sacar, 0.08 * _alto())
	_libro.poner_apertura(_tramo(t, T_SACAR * 0.35, T_SACAR * 0.65))
	_mano_izq_al_libro()
	_ik_izq.influence = _tramo(t, 0.0, T_SACAR * 0.7)
	# Mojar: el índice va a la página y la página se enciende.
	var k_mojar: float = _tramo(t, T_SACAR, T_MOJAR)
	_polo_derecho()
	_obj_der.global_position = _pagina()
	_ik_der.influence = k_mojar
	_dedo.influence = _tramo(t, T_SACAR * 0.6, T_MOJAR)
	var pulso: float = 0.85 + 0.15 * sin(t * 7.0)
	_poner_brillo(k_mojar * pulso)


# ---------------------------------------- SOLTAR (frente y arriba) ----------------------------------------

func _soltar_mano(t: float) -> void:
	var arriba: bool = variante() == "arriba"
	_libro.global_transform = _libro_pecho()
	_mano_izq_al_libro()
	_polo_derecho(arriba)
	var hombro: Vector3 = _hueso("RightArm")
	var tirar: Vector3 = hombro + _rel(POS_TIRAR_ARRIBA if arriba else POS_TIRAR_FRENTE)
	var largo: float = (_hueso("RightArm").distance_to(_hueso("RightForeArm")) + _hueso("RightForeArm").distance_to(_hueso("RightHand"))
		+ _hueso("RightHand").distance_to(punta_dedo())) * 1.04
	var dir_senala: Vector3 = (_rel(DIR_SENALA_ARRIBA).normalized() if arriba else _dir())
	var senala: Vector3 = hombro + dir_senala * largo
	var t1: float = T_TIRAR
	var t2: float = t1 + T_SENALAR
	# Arriba, el brazo se queda arriba lo que el chorro tarda en salir y se sostiene (tiempos del toy, en segundos de verdad).
	var remate: float = maxf(T_REMATE, (AguaToy.T_HAZ_NACER_IF + CHORRO_VIDA) / _escala_tiempo()) if arriba else T_REMATE
	var t3: float = t2 + remate
	var t4: float = t3 + T_GUARDAR
	if t < t1:
		var k: float = _tramo(t, 0.0, T_TIRAR)
		_obj_der.global_position = _pagina().lerp(tirar, k) + Vector3.UP * 0.05 * _alto() * sin(k * PI)
		_poner_brillo(1.0 - 0.6 * k)
		if not _eventos.has("carga"):
			_eventos["carga"] = true
			_empezar_carga(T_TIRAR + T_SENALAR)
	elif t < t2:
		var k2: float = _tramo(t, t1, T_SENALAR)
		_obj_der.global_position = tirar.lerp(senala, k2)
		_poner_brillo(0.4 * (1.0 - k2))
	elif t < t3:
		_obj_der.global_position = senala
		if not _eventos.has("nace"):
			_eventos["nace"] = true
			_nacer_mano(arriba, dir_senala)
		_colocar_chorro()
		_poner_brillo(0.0)
	elif t < t4:
		_cortar_chorro()
		var k4: float = _tramo(t, t3, T_GUARDAR)
		_ik_der.influence = 1.0 - k4
		_dedo.influence = 1.0 - k4
		_ik_izq.influence = 1.0 - k4
		_libro.poner_apertura(1.0 - _tramo(t, t3, T_GUARDAR * 0.4))
		_libro.global_transform = _mezclar(_libro_pecho(), _cinto_ahora(), _tramo(t, t3 + T_GUARDAR * 0.3, T_GUARDAR * 0.7), 0.06 * _alto())
	else:
		_terminar()
		return
	# El hilo de tinta: de la página al dedo mientras tira y señala; se apaga al nacer.
	if t < t2 + 0.1:
		_dibujar_hilo(_pagina(), punta_dedo(), 1.0 if t < t2 else 1.0 - (t - t2) / 0.1)
	else:
		(_hilo.mesh as ImmediateMesh).clear_surfaces()


## El chorro de pie en la punta del dedo. El toy lo echa hacia su −Z y lo levanta `_haz_alt` (0,4) sobre su +Y: con −Z hacia arriba y +Y hacia atrás
## de ella, el origen va 0,4 por delante del dedo.
func _colocar_chorro() -> void:
	if _chorro == null or not is_instance_valid(_chorro):
		return
	var atras: Vector3 = -_dir()
	var b := Basis(atras.cross(Vector3.DOWN).normalized(), atras, Vector3.DOWN)        # x, y = atrás, z = abajo (−Z = arriba)
	_chorro.global_transform = Transform3D(b, punta_dedo() - atras * 0.4)


## Corta el chorro: el toy lo suelta del dedo, sube un poco y se rompe en gotas.
func _cortar_chorro() -> void:
	if _chorro != null and is_instance_valid(_chorro) and _chorro.has_method("morir"):
		_chorro.call("morir")
	_chorro = null


func _cinto_ahora() -> Transform3D:
	return _libro_en_cinto()


## El libro, cerrado, justo donde está el grimorio del cinto (aunque esté escondido): así se cambia uno por otro sin que se note.
func _libro_en_cinto() -> Transform3D:
	var c: Node3D = _pj()._libro_cinto() if _pj() != null else null
	if c != null:
		var m: Array = c.find_children("*", "MeshInstance3D", true, false)
		if not m.is_empty():
			return _libro.desde_modelo((m[0] as MeshInstance3D).global_transform)
	var esc: float = 0.3 * LIBRO_ANCHO * _alto() / GrimorioArticulado3D.ANCHO_ABIERTO
	return Transform3D(Basis().scaled(Vector3.ONE * esc), _hueso("Hips"))


func _nacer_mano(arriba: bool, dir: Vector3) -> void:
	var p: Vector3 = punta_dedo()
	ultimo = {"variante": variante(), "punto": p, "t": _t}
	var efectos: Node3D = _lab.get("_efectos")
	if not arriba and _carga != null and is_instance_valid(_carga) and _carga.has_method("soltar"):
		# FRENTE: la misma bola del dedo sale volando (como el lab de cast points y el juego).
		_carga.call("soltar", dir)
		(_lab.get("_bolas") as Array).append({"nodo": _carga, "origen": p, "dir": dir, "modo": "fin", "alcance": 3.5, "normal": -dir})
		_lab.set("ultimo_efecto", _carga)
		_carga = null
		return
	# ARRIBA: la carga estalla y del dedo sube una columna de agua.
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("estallar_carga"):
		_carga.call("estallar_carga", 0.25)
		_carga = null
	_quitar_carga()
	var e: Node3D = _lab.call("_nuevo_toy_de", elemento()) as Node3D
	if e == null or not e.has_method("definir"):
		if e != null:
			e.queue_free()
		return
	# El chorro (HAZ del toy de agua) puesto de pie, saliendo de la punta del dedo. El toy lo echa hacia su −Z y lo levanta `_haz_alt`
	# (= máx(y, 0,4)) sobre su +Y: con −Z hacia arriba y +Y hacia atrás de ella, el origen va esa distancia por delante del dedo.
	e.call("definir", 4, CHORRO_LARGO * 0.5 * _alto(), 0.4, CHORRO_RADIO * _alto(), false)
	efectos.add_child(e)
	_chorro = e
	_colocar_chorro()
	# Se corta (morir) cuando baja el brazo; esta vida es solo un tope. Tiene que cubrir nacer + sostenerse + morir: el toy empieza a morir cuando le
	# queda T_HAZ_MORIR_IF (9/12: con 1,4 s solo crecía un 29 % antes de cortarse, por eso parecía que el haz «no salía»).
	e.call("lanzar", AguaToy.T_HAZ_NACER_IF + CHORRO_VIDA + AguaToy.T_HAZ_MORIR_IF + 0.5)
	_lab.set("ultimo_efecto", e)


# ---------------------------------------- SOLTAR (suelo) ----------------------------------------

func _soltar_suelo(t: float) -> void:
	var pj: Pj3D = _pj()
	_libro.global_transform = _libro_mano()
	var baja: float = (SUELO_BAJA.y - SUELO_BAJA.x) / SUELO_VEL
	var sube: float = (SUELO_SUBE.y - SUELO_SUBE.x) / SUELO_VEL
	var t1: float = baja
	var t2: float = t1 + T_TOCA
	var t3: float = t2 + sube
	var t4: float = t3 + 0.15
	# El dedo va al suelo en el último tercio de la bajada y se queda ahí mientras toca.
	_polo_der.global_position = _hueso("RightArm") + _rel(Vector3(0.0, -0.1, 0.45))
	_obj_der.global_position = _punto_toque
	if t < t1:
		_ik_der.influence = _tramo(t, baja * 0.55, baja * 0.45)
	elif t < t2:
		_ik_der.influence = 1.0
		if not _eventos.has("toca"):
			_eventos["toca"] = true
			# Se para el clip abajo: arrodillada mientras se abre el círculo.
			pj._ap.pause()
			_tocar_suelo()
	elif t < t3:
		if not _eventos.has("sube"):
			_eventos["sube"] = true
			pj._ap.play()
			pj._ap.seek(SUELO_SUBE.x, true)
		_ik_der.influence = 1.0 - _tramo(t, t2, sube * 0.4)
		_dedo.influence = 1.0 - _tramo(t, t2 + sube * 0.5, sube * 0.5)
	elif t < t4:
		_libro.global_transform = _mezclar(_libro_mano(), _cinto_ahora(), _tramo(t, t3, 0.15), 0.03 * _alto())
	else:
		_terminar()


func _tocar_suelo() -> void:
	ultimo = {"variante": variante(), "punto": _punto_toque, "t": _t}
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("estallar_carga"):
		_carga.call("estallar_carga", 0.2)
		_carga = null
	_quitar_carga()
	var pie: Vector3 = _pj().global_position
	var centro: Vector3 = Vector3(_punto_toque.x, pie.y + 0.012, _punto_toque.z)
	_circulo.global_position = centro
	_circulo.scale = Vector3.ONE * 1.7 * _alto()
	_circulo.visible = true
	_circulo_mat.set_shader_parameter("color", COLOR["tierra"])
	_circulo_mat.set_shader_parameter("abre", 0.0)
	_circulo_mat.set_shader_parameter("energia", 1.0)
	_circulo.set_meta("t", 0.0)
	# Púas de tierra alrededor (la línea de púas del TierraToy, corta y hacia fuera), un instante después de que se dibuje el círculo.
	var efectos: Node3D = _lab.get("_efectos")
	for i in range(N_PUAS):
		var ang: float = TAU * float(i) / float(N_PUAS) + 0.3
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var e: Node3D = _lab.call("_nuevo_toy_de", "tierra") as Node3D
		if e == null or not e.has_method("definir"):
			if e != null:
				e.queue_free()
			continue
		e.call("definir", 4, 0.32, 0.38, 0.1, false)
		efectos.add_child(e)
		e.global_position = Vector3(centro.x, pie.y, centro.z) + d * 0.62 * _alto()
		e.look_at(e.global_position + d, Vector3.UP)
		e.visible = false
		var cuando: float = 0.12 * _escala_tiempo() + 0.03 * float(i)
		get_tree().create_timer(cuando, false).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.visible = true
				e.call("lanzar", 1.6))


func _circulo_vivo(delta: float) -> void:
	if _circulo == null or not _circulo.visible:
		return
	var t: float = float(_circulo.get_meta("t", 0.0)) + delta / _escala_tiempo()
	_circulo.set_meta("t", t)
	_circulo_mat.set_shader_parameter("abre", _suave(t / 0.22))
	var apaga: float = 1.0 - _suave((t - 1.2) / 0.6)
	_circulo_mat.set_shader_parameter("energia", apaga)
	if apaga <= 0.0:
		_circulo.visible = false


# ---------------------------------------- efectos ----------------------------------------

func _empezar_carga(dura: float) -> void:
	_quitar_carga()
	_carga = _lab.call("_nuevo_toy_de", elemento()) as Node3D
	if _carga == null:
		return
	(_lab.get("_efectos") as Node3D).add_child(_carga)
	_carga.global_position = punta_dedo()
	if _carga.has_method("empezar_carga"):
		_carga.call("empezar_carga", dura * _escala_tiempo(), RADIO_CARGA * _alto())


func _poner_color(el: String) -> void:
	var c: Color = COLOR.get(el, Color.WHITE)
	_hilo_mat.set_shader_parameter("color", c)
	_luz.light_color = c
	var m: StandardMaterial3D = _brillo.material_override as StandardMaterial3D
	m.albedo_color = Color(c.r, c.g, c.b, 0.0)


func _poner_brillo(k: float) -> void:
	if _brillo == null:
		return
	var m: StandardMaterial3D = _brillo.material_override as StandardMaterial3D
	var c: Color = m.albedo_color
	m.albedo_color = Color(c.r, c.g, c.b, clampf(k, 0.0, 1.0))
	_luz.light_energy = 1.6 * clampf(k, 0.0, 1.0)


## Una cinta que mira a la cámara, en arco, de la página al dedo.
func _dibujar_hilo(a: Vector3, b: Vector3, energia: float) -> void:
	var im: ImmediateMesh = _hilo.mesh as ImmediateMesh
	im.clear_surfaces()
	if energia <= 0.0:
		return
	_hilo_mat.set_shader_parameter("energia", clampf(energia, 0.0, 1.0))
	var cam: Camera3D = get_viewport().get_camera_3d()
	var ojo: Vector3 = cam.global_position if cam != null else a + Vector3(0, 1, 3)
	var ancho: float = 0.018 * _alto()
	var n: int = 14
	var medio: Vector3 = (a + b) * 0.5 + Vector3.UP * 0.06 * _alto()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(n + 1):
		var s: float = float(i) / float(n)
		var p: Vector3 = a.lerp(medio, s).lerp(medio.lerp(b, s), s)            # Bézier cuadrática
		var sig: float = minf(s + 0.02, 1.0)
		var p2: Vector3 = a.lerp(medio, sig).lerp(medio.lerp(b, sig), sig)
		var tan: Vector3 = (p2 - p).normalized() if p2.distance_to(p) > 1e-5 else (b - a).normalized()
		var lado: Vector3 = tan.cross((ojo - p).normalized()).normalized() * ancho * (0.6 + 0.4 * sin(s * PI))
		im.surface_set_uv(Vector2(s, 0.0))
		im.surface_add_vertex(p - lado)
		im.surface_set_uv(Vector2(s, 1.0))
		im.surface_add_vertex(p + lado)
	im.surface_end()


# ------------------------------------------------------------------ panel ------------------------------------------------------------------

func texto_modo() -> String:
	var lista: PackedStringArray = []
	for i in VARIANTES.size():
		lista.append(("[%d %s · %s]" if i == variante_i else "%d %s · %s") % [i + 1, VARIANTES[i], ELEMENTO[VARIANTES[i]]])
	var s: String = "\n\nMODO CASTEO CON LIBRO (Ctrl+L lo quita) · concepto del 9/12\n%s\n" % " · ".join(lista)
	s += "ESPACIO apunta (moja la página) · ESPACIO otra vez suelta · Intro todo seguido · Retroceso cancela · ahora: %s\n" % fase
	s += "T ritmo: %s · K pausa %s · L cámara lenta ×%.2f\n" % ["VÍDEO (×%.1f)" % RITMO_VIDEO if ritmo_video else "JUEGO", "SÍ" if pausa else "no", float(LENTAS[lenta_i])]
	s += "tiempos (juego): sacar %.2f · mojar %.2f · tirar %.2f · señalar %.2f → soltar→nace %.2f s · remate %.2f · guardar %.2f" % [T_SACAR, T_MOJAR, T_TIRAR, T_SENALAR,
		T_TIRAR + T_SENALAR, T_REMATE, T_GUARDAR]
	if variante() == "suelo":
		s += "\nsuelo: CollectObject baja %.2f–%.2f y sube %.2f–%.2f a ×%.1f · toca %.2f s · %d púas" % [SUELO_BAJA.x, SUELO_BAJA.y, SUELO_SUBE.x, SUELO_SUBE.y, SUELO_VEL, T_TOCA, N_PUAS]
	if not ultimo.is_empty():
		s += "\núltimo: %s nació a los %.2f s de soltar" % [ultimo["variante"], float(ultimo["t"])]
	return s
