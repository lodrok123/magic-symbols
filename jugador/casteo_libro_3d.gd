class_name CasteoLibro3D
extends Node3D
## CASTEO CON EL LIBRO (9/12). Concepto de Pablo: «el libro es la varita», vídeo de Kling; decidido el 9/12: el libro se queda abierto y el gatillo es el dedo.
## Es la coreografía del cuerpo y del libro, sin el hechizo. Viene del lab (Ctrl+L, `laboratorios/lab_cast_libro.gd`) y la usan el lab y el juego:
##   · el juego: `Pj3D` (solo la jugadora, `Pj3D.activar_casteo_libro`). `Lanzador3D` elige la variante de cada hechizo por dónde nace
##     (`variante_de_punto`: la mano → frente, alto → arriba, el suelo → suelo) y hace nacer el hechizo cuando `fraccion()` pasa a 1;
##   · el lab: lo pone él y dibuja sus propios efectos con las señales.
## Las tres variantes:
##   FRENTE  el libro sale del cinto al pecho y se abre · el índice derecho MOJA la página (brilla) · tira de la tinta (un hilo de la página al dedo) · señala al frente: NACE.
##   ARRIBA  igual, pero el brazo sube: NACE en la punta del dedo, arriba.
##   SUELO   el libro sale CERRADO a la mano izquierda · se arrodilla (CollectObject) · el índice toca el suelo: NACE, con un círculo rúnico · se levanta.
## Al acabar, el libro se cierra y vuelve al cinto.
## Cómo se mueve el cuerpo: el clip de mantener el conjuro de UAL (o CollectObject al arrodillarse) y, encima, dos IK de dos huesos (TwoBoneIK3D). La izquierda sostiene el
## libro; la derecha va a la página, tira y señala. DedoSenala3D cierra la mano dejando el índice recto.
## Todo lo ajustable es `static var`: lo cambia el lab y vale para el juego.

signal carga_empieza(dura: float)                ## el dedo sale de la página con la tinta (frente/arriba) o el libro ya está cerrado en la mano (suelo)
signal nace(punto: Vector3, dir: Vector3)        ## el instante del hechizo: la punta del dedo, o donde toca el suelo
signal guarda                                    ## el brazo empieza a bajar y el libro a cerrarse
signal termino

const DedoSenala = preload("res://jugador/dedo_senala_3d.gd")
const VARIANTES: Array = ["frente", "arriba", "suelo"]
## La variante según dónde nace el hechizo (`CastPoints.VARIACIONES[id].origen`).
const VARIANTE_DE_ORIGEN: Dictionary = {"mano_libre": "frente", "destino": "frente", "manos_alto": "arriba", "suelo_delante": "suelo"}
## Color de la tinta, de la página y del círculo. Fuego rojo anaranjado (nunca amarillo); agua, el azul claro del agua del mundo; tierra, ocre.
const COLOR: Dictionary = {"fuego": Color(1.0, 0.33, 0.1), "agua": Color(0.35, 0.78, 1.0), "tierra": Color(0.93, 0.58, 0.24), "rayo": Color(0.7, 0.75, 1.0),
	"hielo": Color(0.7, 0.92, 1.0), "magma": Color(1.0, 0.3, 0.08), "naturaleza": Color(0.45, 0.85, 0.35), "viento": Color(0.85, 0.95, 0.9)}

## En el juego, la jugadora lanza con el libro. false = los cast points de siempre (clips recortados de CastPoints).
static var en_juego: bool = true

## --- Tiempos (s, al ritmo del juego) ---
static var T_SACAR: float = 0.20          ## el libro de la cadera al pecho, abriéndose
static var T_MOJAR: float = 0.14          ## el índice baja a la página
static var T_TIRAR: float = 0.16          ## la tinta sale de la página con el dedo
static var T_SENALAR: float = 0.12        ## el brazo se estira (frente) o sube (arriba); al final NACE el hechizo
static var T_REMATE: float = 0.45         ## el brazo se queda señalando y el libro abierto
static var T_GUARDAR: float = 0.30        ## el libro se cierra y vuelve a la cadera
static var T_CERRAR: float = 0.12         ## (suelo) el libro se cierra en la mano
static var T_ENTRAR: float = 0.12         ## si se suelta antes de acabar de apuntar (un toque corto), lo que tarda en ponerse en la pose de apuntar
## (suelo) CollectObject: baja de a→b, se queda tocando el suelo `T_TOCA` y sube de c→d; velocidad del clip.
static var SUELO_BAJA: Vector2 = Vector2(0.45, 1.55)
static var SUELO_SUBE: Vector2 = Vector2(3.45, 4.6)
static var SUELO_VEL: float = 2.6
static var T_TOCA: float = 0.55

## --- El libro ---
static var LIBRO_ANCHO: float = 0.30      ## ancho del libro ABIERTO en alturas de la jugadora
static var LIBRO_INCLINA: float = 10.0    ## grados: las páginas miran arriba y hacia ella (la cámara del juego mira desde arriba)
static var POS_LIBRO: Vector3 = Vector3(0.24, -0.18, -0.04)   ## (adelante, arriba, lado +derecha) respecto al pecho, en alturas
static var POS_TIRAR_FRENTE: Vector3 = Vector3(0.30, 0.04, 0.16)   ## adonde lleva el dedo al tirar de la tinta, respecto al hombro derecho
static var POS_TIRAR_ARRIBA: Vector3 = Vector3(0.10, 0.20, 0.10)
static var DIR_SENALA_ARRIBA: Vector3 = Vector3(0.18, 1.0, 0.05)   ## hacia dónde se estira el brazo al subir (adelante, arriba, lado)

var pj: Pj3D = null
var variante: String = "frente"
var elemento: String = "fuego"
var fase: String = "quieto"               ## quieto · apuntar · soltar · volver
var id_punto: String = ""                 ## juego: la variación de CastPoints que se lanza (la pide `Lanzador3D` por `Pj3D.punto_activo`)
var escala_tiempo: float = 1.0            ## lab: «ritmo vídeo» (todo más lento)
var tiempo_real_apuntando: bool = false   ## juego: apuntando, el mundo va a cámara lenta y el gesto no (como el clip de apuntar)
var remate_min: float = 0.0               ## s mínimos con el brazo señalando tras nacer (un haz sostenido; el chorro del lab)
var nacio: bool = false
var t_disparo: float = 0.0                ## juego: s de soltar a nacer (cast fase A, Pablo: disparo rápido); 0 = el ritmo natural del gesto
var _vel_antes: float = 1.0               ## lo que se acelera el gesto hasta nacer para llegar en `t_disparo`
var ultimo: Dictionary = {}               ## lo último que nació: {variante, punto, t}

var _t: float = 0.0
var _eventos: Dictionary = {}
var _sk: Skeleton3D = null
var _ik_izq: TwoBoneIK3D = null
var _ik_der: TwoBoneIK3D = null
var _dedo: DedoSenala = null
var _marcha := 0.0
## 15/12/2026 (Pablo: «el libro está demasiado pegado a la mano izquierda, debería estar un poco más abajo»): de −0,04 a −0,09, a la altura del cinto.
## Tan abajo el brazo no llega al borde de fuera de la tapa (la muñeca se quedaba a un 3 % de la altura), así que andando lo agarra más cerca del
## cuerpo y del lomo (`agarre_marcha`): con eso la muñeca vuelve a llegar justa. A −0,12 ya no llega con ningún agarre probado.
var posicion_marcha := Vector3(0.12, -0.09, -0.04)
const AGARRE_IZQ := Vector3(-0.40, -0.12, 0.05)          ## dónde va la muñeca izquierda, en el espacio del libro (borde de fuera de la tapa izquierda, por debajo)
var agarre_marcha := Vector3(-0.30, -0.12, 0.25)         ## lo mismo al apuntar andando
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
var _b: Dictionary = {}
var _desde_cinto: Transform3D = Transform3D.IDENTITY
var _desde: Transform3D = Transform3D.IDENTITY   ## dónde estaba el libro al empezar el tramo (al soltar o al volver)
var _apertura_desde: float = 0.0
var _ik_desde: Vector3 = Vector3.ZERO           ## influencias (izq, der, dedo) al empezar el tramo
var _punto_toque: Vector3 = Vector3.ZERO
var _t_apuntado: float = 0.0                    ## lo que llevaba apuntando al soltar (si no llegó a la pose, se entra en T_ENTRAR)


## La variante de una variación de CastPoints (por su `origen`). Sin variación: frente.
static func variante_de_punto(id: String) -> String:
	if id == "" or not CastPoints.existe(id):
		return "frente"
	return String(VARIANTE_DE_ORIGEN.get(String(CastPoints.datos(id).get("origen", "mano_libre")), "frente"))


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

## Monta los IK, el dedo, el libro y sus efectos sobre `p_pj`. false si el esqueleto no sirve (le faltan los huesos de la mano o del índice).
func preparar(p_pj: Pj3D) -> bool:
	pj = p_pj
	if pj == null or pj._modelo == null:
		return false
	var sks: Array[Node] = pj._modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return false
	_sk = sks[0] as Skeleton3D
	for n in ["Hips", "Spine2", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "RightHandIndex4"]:
		_b[n] = _sk.find_bone("mixamorig_" + n)
		if int(_b[n]) < 0:
			return false
	_obj_izq = _marcador()
	_obj_der = _marcador()
	_polo_izq = _marcador()
	_polo_der = _marcador()
	_ik_izq = _ik("Left", _obj_izq, _polo_izq, 0.0)
	# La derecha: la «punta» es la del índice (el hueso de la mano alargado lo que mide el dedo), para que sea el dedo el que toque la página.
	_ik_der = _ik("Right", _obj_der, _polo_der, _largo_dedo())
	_dedo = DedoSenala.new()
	_dedo.name = "CasteoLibroDedo"
	_dedo.influence = 0.0
	_sk.add_child(_dedo)
	_poner_libro()
	_crear_hilo()
	_crear_circulo()
	return true


## El grimorio articulado del nivel que lleva ahora (`Equipo3D.nivel_grimorio`); se rehace si cambia (cofre legendario).
func _poner_libro() -> void:
	if _libro != null and is_instance_valid(_libro):
		if _libro.nivel_libro == Equipo3D.nivel_grimorio:
			return
		_libro.queue_free()
	_libro = GrimorioArticulado3D.new()
	_libro.name = "LibroCasteo"
	_libro.top_level = true
	add_child(_libro)
	_libro.preparar(Equipo3D.nivel_grimorio)
	_libro.visible = false
	_brillo = _crear_brillo()
	_libro.pagina.add_child(_brillo)
	_luz = OmniLight3D.new()
	_luz.light_energy = 0.0
	_luz.omni_range = 0.6
	_luz.shadow_enabled = false
	_libro.pagina.add_child(_luz)
	_luz.position = Vector3(0, 0.25, 0)


## Quita del esqueleto lo que puso (los IK y el dedo cuelgan de él) y se borra.
func quitar() -> void:
	terminar()
	for n in [_ik_izq, _ik_der, _dedo]:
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
	ik.name = "CasteoLibroIK" + lado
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
	return _sk.get_bone_global_rest(int(_b["RightHand"])).origin.distance_to(_sk.get_bone_global_rest(int(_b["RightHandIndex4"])).origin)


func _crear_brillo() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.40)                          # dentro de la página del grimorio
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

## Hacia dónde mira la jugadora (en el plano): los modelos miran a su +Z.
func _dir() -> Vector3:
	var d: Vector3 = pj.global_basis.z if pj != null else Vector3.FORWARD
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


func _alto() -> float:
	return pj.alto_modelo() * pj.scale.y if pj != null else 1.0


func _hueso(n: String) -> Vector3:
	var i: int = int(_b.get(n, -1))
	if _sk == null or i < 0:
		return Vector3.ZERO
	return _sk.global_transform * _sk.get_bone_global_pose(i).origin


func punta_dedo() -> Vector3:
	return _hueso("RightHandIndex4")


## Dónde está la página (el libro abierto) o, cerrado, el libro.
func pos_libro() -> Vector3:
	return _pagina() if _libro != null else punta_dedo()


func activo() -> bool:
	return fase != "quieto"


## (adelante, arriba, lado) en alturas de la jugadora → vector del mundo.
func _rel(v: Vector3) -> Vector3:
	var f: Vector3 = _dir()
	var der: Vector3 = f.cross(Vector3.UP)
	return (f * v.x + Vector3.UP * v.y + der * v.z) * _alto()


# ------------------------------------------------------------------ el proceso ------------------------------------------------------------------

## Empieza a apuntar con la variante `p_variante` (el libro sale del cinto). El cuerpo lo pone quien llama (el juego, su clip de apuntar; el lab, el de mantener el conjuro).
func apuntar(p_variante: String, p_elemento: String) -> void:
	if pj == null or _sk == null:
		return
	_poner_libro()
	_circulo.visible = false
	variante = p_variante if VARIANTES.has(p_variante) else "frente"
	elemento = p_elemento
	fase = "apuntar"
	_t = 0.0
	_eventos = {}
	nacio = false
	# El libro del cinto se esconde: el que se ve es el articulado, que sale de donde estaba.
	var cinto: Node3D = pj._libro_cinto()
	_desde_cinto = _libro_en_cinto()
	if cinto != null:
		cinto.visible = false
	_libro.visible = true
	_libro.poner_apertura(0.0)
	_libro.global_transform = _desde_cinto
	if variante == "suelo":
		pj._brazo_libro_lado("izquierda")
		pj._brazo_libro_peso(0.9)                      # el brazo del libro en su pose: el libro cerrado va en la mano
	_poner_color(elemento)


## Suelta: el resto del gesto. Si no estaba apuntando (o apuntaba con otra variante), entra en la pose de apuntar en `T_ENTRAR`.
## Devuelve lo que dura todo, hasta que el libro vuelve al cinto (s, al ritmo del juego).
func soltar(p_variante: String = "", p_elemento: String = "", p_id: String = "", sostener: float = -1.0, p_t_disparo: float = 0.0) -> float:
	if pj == null or _sk == null:
		return 0.0
	var v: String = p_variante if VARIANTES.has(p_variante) else variante
	var el: String = p_elemento if p_elemento != "" else elemento
	if fase != "apuntar":
		apuntar(v, el)
		_t_apuntado = 0.0
	else:
		_t_apuntado = _t
		if v != variante:
			# Apuntaba con otra (el gesto de la página no casaba con el del hechizo): se pasa a esta desde donde esté.
			if (v == "suelo") != (variante == "suelo"):
				_t_apuntado = 0.0
			variante = v
			if variante == "suelo":
				pj._brazo_libro_lado("izquierda")
				pj._brazo_libro_peso(0.9)
			else:
				pj._brazo_libro_peso(0.0)
		if el != elemento:
			elemento = el
			_poner_color(el)
	if variante == "suelo":
		pj._brazo_libro_lado("izquierda")
		pj._brazo_libro_peso(0.9)                      # (Pj3D.soltar_lanzar lo quita al salir de apuntar)
	id_punto = p_id
	remate_min = maxf(sostener, 0.0)
	t_disparo = p_t_disparo
	_vel_antes = 1.0
	if t_disparo > 0.0:
		_vel_antes = _hasta_nacer_natural() / t_disparo
	fase = "soltar"
	_t = 0.0
	_eventos = {}
	nacio = false
	_desde = _libro.global_transform
	_apertura_desde = _libro.apertura
	_ik_desde = Vector3(_ik_izq.influence, _ik_der.influence, _dedo.influence)
	if variante == "suelo":
		_poner_clip("pick_up", SUELO_BAJA.x, SUELO_SUBE.y, SUELO_VEL / escala_tiempo * _vel_antes, false, 0.15)
		var pie: Vector3 = pj.global_position
		_punto_toque = pie + _rel(Vector3(0.34, 0.0, 0.06))
		_punto_toque.y = pie.y + 0.005
	return duracion_soltar()


## Lo que dura soltar entero (s de juego).
func duracion_soltar() -> float:
	var despues: float = 0.0
	if variante == "suelo":
		despues = (SUELO_SUBE.y - SUELO_SUBE.x) / SUELO_VEL * escala_tiempo + T_TOCA * escala_tiempo + 0.15
	else:
		despues = _remate() + T_GUARDAR
	return tiempo_hasta_nacer() + despues


## s desde que se suelta hasta que nace.
func tiempo_hasta_nacer() -> float:
	return t_disparo if t_disparo > 0.0 else _hasta_nacer_natural()


func _hasta_nacer_natural() -> float:
	if variante == "suelo":
		return _entrada() + (SUELO_BAJA.y - SUELO_BAJA.x) / SUELO_VEL * escala_tiempo
	return _entrada() + T_TIRAR + T_SENALAR


## 0 hasta que nace, 1 desde que nace (lo que espera `Lanzador3D`, como la fracción del clip de un cast point); -1 si no está soltando.
func fraccion() -> float:
	if fase != "soltar":
		return 1.0 if fase == "volver" and nacio else -1.0
	return 1.0 if nacio else 0.0


func _entrada() -> float:
	var listo: float = T_SACAR + (T_CERRAR if variante == "suelo" else T_MOJAR)
	return 0.0 if _t_apuntado >= listo else T_ENTRAR


func _remate() -> float:
	return maxf(T_REMATE, remate_min)


## Cierra el libro y lo devuelve al cinto desde donde esté (cancelar, cortar el gesto andando, acabar).
func volver() -> void:
	if fase == "quieto" or fase == "volver":
		return
	if fase == "soltar" and nacio and _eventos.has("guarda") and variante != "suelo":
		return                                          # ya está guardando: que acabe
	fase = "volver"
	_t = 0.0
	_desde = _libro.global_transform
	_apertura_desde = _libro.apertura
	_ik_desde = Vector3(_ik_izq.influence, _ik_der.influence, _dedo.influence)
	(_hilo.mesh as ImmediateMesh).clear_surfaces()
	_poner_brillo(0.0)
	guarda.emit()


## Fin en seco: el libro en el cinto, los IK apagados. No toca el clip del cuerpo (lo pone quien llama).
func terminar() -> void:
	_marcha = 0.0
	if _dedo != null:
		_dedo.peso_pagina = 0.0
	var estaba: bool = fase != "quieto"
	fase = "quieto"
	_t = 0.0
	if pj != null and is_instance_valid(pj):
		var cinto: Node3D = pj._libro_cinto()
		if cinto != null:
			cinto.visible = true
		if variante == "suelo":
			pj._brazo_libro_peso(0.0)
		if pj._arbol != null:
			pj._arbol.retenido = false
			pj._arbol.poner_mascara_libro(0)
	if _libro != null:
		_libro.visible = false
	for m in [_ik_izq, _ik_der, _dedo]:
		if m != null:
			m.influence = 0.0
	if _hilo != null:
		(_hilo.mesh as ImmediateMesh).clear_surfaces()
	_poner_brillo(0.0)
	if estaba:
		termino.emit()


func _process(delta: float) -> void:
	_circulo_vivo(delta)
	if fase == "quieto" or _sk == null or pj == null:
		return
	var dt: float = delta / maxf(escala_tiempo, 0.01)
	if tiempo_real_apuntando and fase == "apuntar":
		dt /= maxf(Engine.time_scale, 0.05)
	var andando := fase == "apuntar" and variante == "frente" and pj._arbol != null and pj._arbol.mascara_libro != 0
	_marcha = move_toward(_marcha, 1.0 if andando else 0.0, dt / 0.15)
	_dedo.peso_pagina = _marcha if fase == "apuntar" and variante == "frente" else 0.0
	if fase == "soltar" and not nacio:
		dt *= _vel_antes                                # hasta nacer, al ritmo de `t_disparo`
	_t += dt
	match fase:
		"apuntar":
			_apuntar(_t)
		"soltar":
			if variante == "suelo":
				_soltar_suelo(_t)
			else:
				_soltar_mano(_t)
		"volver":
			_volver(_t)


func _libro_pecho() -> Transform3D:
	var f: Vector3 = _dir()
	var der: Vector3 = f.cross(Vector3.UP)
	var b := Basis(der, Vector3.UP, -f)                    # x = su derecha (las tapas se abren a los lados), y = las páginas, z = el lomo
	b = b * Basis(Vector3.RIGHT, deg_to_rad(LIBRO_INCLINA))
	var esc: float = LIBRO_ANCHO * _alto() / GrimorioArticulado3D.ANCHO_ABIERTO
	var posicion := POS_LIBRO.lerp(posicion_marcha, smoothstep(0.0, 1.0, _marcha))
	return Transform3D(b.scaled(Vector3.ONE * esc), _hueso("Spine2") + _rel(posicion))


## El libro cerrado en la mano izquierda (suelo): sigue a la mano, como el grimorio del juego.
func _libro_mano() -> Transform3D:
	var g: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(int(_b["LeftHand"]))
	var base := Transform3D(g.basis.orthonormalized(), g.origin)
	var off := Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(90.0), 0.0)), Vector3(0.0, 0.05, 0.03) * _alto())
	var esc: float = _desde_cinto.basis.get_scale().x       # cerrado en la mano: del tamaño del grimorio del cinto
	var t: Transform3D = base * off
	return Transform3D(t.basis.scaled(Vector3.ONE * esc), t.origin)


## Mezcla dos transformaciones (posición en arco: sube un poco a mitad de camino).
static func _mezclar(a: Transform3D, b: Transform3D, k: float, arco: float = 0.0) -> Transform3D:
	var qa: Quaternion = a.basis.get_rotation_quaternion()
	var qb: Quaternion = b.basis.get_rotation_quaternion()
	var sa: float = a.basis.get_scale().x
	var sb: float = b.basis.get_scale().x
	var p: Vector3 = a.origin.lerp(b.origin, k) + Vector3.UP * arco * sin(k * PI)
	return Transform3D(Basis(qa.slerp(qb, k)).scaled(Vector3.ONE * lerpf(sa, sb, k)), p)


## La mano izquierda agarra el borde de fuera de la tapa izquierda, por debajo (como en el vídeo), y el codo hacia fuera y abajo.
func _mano_izq_al_libro() -> void:
	_obj_izq.global_position = _libro.to_global(AGARRE_IZQ.lerp(agarre_marcha, smoothstep(0.0, 1.0, _marcha)))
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


## Pone un clip en el cuerpo. En el juego, por el árbol de animación (estado propio «lanzar_libro_…»); en el lab (árbol apagado), en el AnimationPlayer.
func _poner_clip(rol: String, desde: float, hasta: float, vel: float, bucle: bool, mezcla: float) -> void:
	var clip: String = pj.clip_de(rol)
	if clip == "":
		return
	if pj._arbol != null and pj._arbol.active:
		pj._arbol.pedir("lanzar_libro_" + rol, clip, {"desde": desde, "hasta": hasta, "vel": vel, "mezcla": mezcla, "reiniciar": true,
			"bucle": Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE})
		pj.animacion_actual = ""
	else:
		pj._ap.play(clip, mezcla, vel)
		pj._ap.seek(desde, true)


## Para o sigue el clip del cuerpo (arrodillada tocando el suelo).
func _pausar_clip(si: bool) -> void:
	if pj._arbol != null and pj._arbol.active:
		pj._arbol.retenido = si
	elif si:
		pj._ap.pause()
	else:
		pj._ap.play()


# ---------------------------------------- APUNTAR ----------------------------------------

func _apuntar(t: float) -> void:
	var k_sacar: float = _tramo(t, 0.0, T_SACAR)
	if variante == "suelo":
		# El libro sale, pero CERRADO y a la mano: es la mano la que va a tocar el suelo.
		_libro.global_transform = _mezclar(_desde_cinto, _libro_mano(), k_sacar, 0.05 * _alto())
		_libro.poner_apertura(0.0)
		_dedo.influence = _tramo(t, T_SACAR * 0.5, T_CERRAR)
		if t >= T_SACAR and not _eventos.has("carga"):
			_eventos["carga"] = true
			carga_empieza.emit(0.6)
		return
	_libro.global_transform = _mezclar(_desde_cinto, _libro_pecho(), k_sacar, 0.08 * _alto())
	_libro.poner_apertura(_tramo(t, T_SACAR * 0.35, T_SACAR * 0.65))
	_mano_izq_al_libro()
	_ik_izq.influence = _tramo(t, 0.0, T_SACAR * 0.7)
	# Mojar: el índice va a la página y la página se enciende.
	var k_mojar: float = _tramo(t, T_SACAR, T_MOJAR)
	_polo_derecho()
	_obj_der.global_position = _pagina()
	_dedo.pagina = _obj_der.global_position
	_ik_der.influence = k_mojar
	_dedo.influence = _tramo(t, T_SACAR * 0.6, T_MOJAR)
	var pulso: float = 0.85 + 0.15 * sin(t * 7.0)
	_poner_brillo(k_mojar * pulso)


# ---------------------------------------- SOLTAR (frente y arriba) ----------------------------------------

func _soltar_mano(t_total: float) -> void:
	var arriba: bool = variante == "arriba"
	# Entrar (toque corto): el libro llega al pecho abierto y el dedo a la página antes de tirar.
	var ent: float = _entrada()
	if t_total < ent:
		var k: float = _tramo(t_total, 0.0, ent)
		_libro.global_transform = _mezclar(_desde, _libro_pecho(), k, 0.06 * _alto())
		_libro.poner_apertura(lerpf(_apertura_desde, 1.0, k))
		_mano_izq_al_libro()
		_polo_derecho()
		_obj_der.global_position = _pagina()
		_ik_izq.influence = lerpf(_ik_desde.x, 1.0, k)
		_ik_der.influence = lerpf(_ik_desde.y, 1.0, k)
		_dedo.influence = lerpf(_ik_desde.z, 1.0, k)
		_poner_brillo(k)
		return
	var t: float = t_total - ent
	_ik_izq.influence = 1.0
	_ik_der.influence = 1.0
	_dedo.influence = 1.0
	_libro.poner_apertura(1.0)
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
	var t3: float = t2 + _remate()
	var t4: float = t3 + T_GUARDAR
	if t < t1:
		var k1: float = _tramo(t, 0.0, T_TIRAR)
		_obj_der.global_position = _pagina().lerp(tirar, k1) + Vector3.UP * 0.05 * _alto() * sin(k1 * PI)
		_poner_brillo(1.0 - 0.6 * k1)
		if not _eventos.has("carga"):
			_eventos["carga"] = true
			carga_empieza.emit(T_TIRAR + T_SENALAR)
	elif t < t2:
		var k2: float = _tramo(t, t1, T_SENALAR)
		_obj_der.global_position = tirar.lerp(senala, k2)
		_poner_brillo(0.4 * (1.0 - k2))
	elif t < t3:
		_obj_der.global_position = senala
		if not _eventos.has("nace"):
			_eventos["nace"] = true
			nacio = true
			ultimo = {"variante": variante, "punto": punta_dedo(), "t": t_total}
			nace.emit(punta_dedo(), dir_senala)
		_poner_brillo(0.0)
	elif t < t4:
		if not _eventos.has("guarda"):
			_eventos["guarda"] = true
			guarda.emit()
		var k4: float = _tramo(t, t3, T_GUARDAR)
		_obj_der.global_position = senala
		_ik_der.influence = 1.0 - k4
		_dedo.influence = 1.0 - k4
		_ik_izq.influence = 1.0 - k4
		_libro.poner_apertura(1.0 - _tramo(t, t3, T_GUARDAR * 0.4))
		_libro.global_transform = _mezclar(_libro_pecho(), _libro_en_cinto(), _tramo(t, t3 + T_GUARDAR * 0.3, T_GUARDAR * 0.7), 0.06 * _alto())
	else:
		terminar()
		return
	# El hilo de tinta: de la página al dedo mientras tira y señala; se apaga al nacer.
	if t < t2 + 0.1:
		_dibujar_hilo(_pagina(), punta_dedo(), 1.0 if t < t2 else 1.0 - (t - t2) / 0.1)
	else:
		(_hilo.mesh as ImmediateMesh).clear_surfaces()


## El libro, cerrado, justo donde está el grimorio del cinto (aunque esté escondido): así se cambia uno por otro sin que se note.
func _libro_en_cinto() -> Transform3D:
	var c: Node3D = pj._libro_cinto() if pj != null else null
	if c != null:
		var m: Array = c.find_children("*", "MeshInstance3D", true, false)
		if not m.is_empty():
			return _libro.desde_modelo((m[0] as MeshInstance3D).global_transform)
	var esc: float = 0.3 * LIBRO_ANCHO * _alto() / GrimorioArticulado3D.ANCHO_ABIERTO
	return Transform3D(Basis().scaled(Vector3.ONE * esc), _hueso("Hips"))


# ---------------------------------------- SOLTAR (suelo) ----------------------------------------

func _soltar_suelo(t_total: float) -> void:
	var ent: float = _entrada()
	if t_total < ent:
		var k: float = _tramo(t_total, 0.0, ent)
		_libro.global_transform = _mezclar(_desde, _libro_mano(), k, 0.04 * _alto())
		_libro.poner_apertura(lerpf(_apertura_desde, 0.0, k))
		_ik_izq.influence = lerpf(_ik_desde.x, 0.0, k)
		_ik_der.influence = lerpf(_ik_desde.y, 0.0, k)
		_dedo.influence = lerpf(_ik_desde.z, 1.0, k)
		return
	var t: float = t_total - ent
	_ik_izq.influence = 0.0
	_libro.poner_apertura(0.0)
	_libro.global_transform = _libro_mano()
	var baja: float = (SUELO_BAJA.y - SUELO_BAJA.x) / SUELO_VEL * escala_tiempo
	var sube: float = (SUELO_SUBE.y - SUELO_SUBE.x) / SUELO_VEL * escala_tiempo
	var toca: float = T_TOCA * escala_tiempo
	var t1: float = baja
	var t2: float = t1 + toca
	var t3: float = t2 + sube
	var t4: float = t3 + 0.15
	# El dedo va al suelo en el último tercio de la bajada y se queda ahí mientras toca.
	_polo_der.global_position = _hueso("RightArm") + _rel(Vector3(0.0, -0.1, 0.45))
	_obj_der.global_position = _punto_toque
	_dedo.influence = 1.0
	if t < t1:
		_ik_der.influence = _tramo(t, baja * 0.55, baja * 0.45)
	elif t < t2:
		_ik_der.influence = 1.0
		if not _eventos.has("toca"):
			_eventos["toca"] = true
			_pausar_clip(true)                       # arrodillada mientras se abre el círculo
			_tocar_suelo()
	elif t < t3:
		if not _eventos.has("sube"):
			_eventos["sube"] = true
			_pausar_clip(false)
			_poner_clip("pick_up", SUELO_SUBE.x, SUELO_SUBE.y, SUELO_VEL / escala_tiempo, false, 0.05)
			guarda.emit()
		_ik_der.influence = 1.0 - _tramo(t, t2, sube * 0.4)
		_dedo.influence = 1.0 - _tramo(t, t2 + sube * 0.5, sube * 0.5)
	elif t < t4:
		_ik_der.influence = 0.0
		_dedo.influence = 0.0
		_libro.global_transform = _mezclar(_libro_mano(), _libro_en_cinto(), _tramo(t, t3, 0.15), 0.03 * _alto())
	else:
		terminar()


func _tocar_suelo() -> void:
	nacio = true
	ultimo = {"variante": variante, "punto": _punto_toque, "t": _t}
	var pie: Vector3 = pj.global_position
	var centro: Vector3 = Vector3(_punto_toque.x, pie.y + 0.012, _punto_toque.z)
	_circulo.global_position = centro
	_circulo.scale = Vector3.ONE * 1.7 * _alto()
	_circulo.visible = true
	_circulo_mat.set_shader_parameter("color", COLOR.get(elemento, COLOR["tierra"]))
	_circulo_mat.set_shader_parameter("abre", 0.0)
	_circulo_mat.set_shader_parameter("energia", 1.0)
	_circulo.set_meta("t", 0.0)
	nace.emit(_punto_toque, _dir())


func _circulo_vivo(delta: float) -> void:
	if _circulo == null or not _circulo.visible:
		return
	var t: float = float(_circulo.get_meta("t", 0.0)) + delta / maxf(escala_tiempo, 0.01)
	_circulo.set_meta("t", t)
	_circulo_mat.set_shader_parameter("abre", _suave(t / 0.22))
	var apaga: float = 1.0 - _suave((t - 1.2) / 0.6)
	_circulo_mat.set_shader_parameter("energia", apaga)
	if apaga <= 0.0:
		_circulo.visible = false


# ---------------------------------------- VOLVER (cancelar o cortar) ----------------------------------------

func _volver(t: float) -> void:
	var k: float = _tramo(t, 0.0, T_GUARDAR)
	_ik_izq.influence = _ik_desde.x * (1.0 - k)
	_ik_der.influence = _ik_desde.y * (1.0 - k)
	_dedo.influence = _ik_desde.z * (1.0 - k)
	_libro.poner_apertura(_apertura_desde * (1.0 - _tramo(t, 0.0, T_GUARDAR * 0.4)))
	_libro.global_transform = _mezclar(_desde, _libro_en_cinto(), _tramo(t, T_GUARDAR * 0.2, T_GUARDAR * 0.8), 0.04 * _alto())
	if variante == "suelo" and pj._arbol != null:
		pj._arbol.retenido = false
	if t >= T_GUARDAR:
		terminar()


# ---------------------------------------- efectos del gesto ----------------------------------------

func _poner_color(el: String) -> void:
	var c: Color = COLOR.get(el, Color(0.9, 0.85, 1.0))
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
