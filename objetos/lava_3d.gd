class_name Lava3D
extends Area3D

## LAVA (bloque 3 de la revisión EoW, 23/10). Un charco de lava sobre unas casillas: no se pisa, alumbra, prende lo inflamable que tiene al
## lado y, con AGUA o HIELO, se ENFRÍA en roca que sí se pisa (como `ac_FrozenInHotWater` / el suelo de lava de EoW). Da a una sala de fuego
## algo que solo el agua resuelve.
##
## QUÉ HACE
##   · Bloquea sus casillas (`Terreno3D.bloquear_celda`) mientras son lava.
##   · Cada `CADA_FUEGO` s prende lo del grupo `flammable3d` que esté a menos de `ALCANCE_FUEGO` de una casilla de lava (seto, tronco, cuerda…)
##     y enciende un barril que tenga al lado.
##   · Agua o hielo que caigan en una casilla de lava la enfrían, y también a sus cuatro vecinas de lava: pasan a ROCA (se pisa), sueltan vapor
##     y emiten `enfriada(celda)`; cuando ya no queda lava, `apagada`. Se entera de cualquier forma de hechizo: escucha el impacto del mundo
##     (`Mundo3D.impacto`, lo que cae en el suelo) y además es un Area3D de reactivos (`on_spell_hit`, lo que la golpea en vuelo). 24/10: y también el AGUA de la simulación
##     que le llega (la flecha de agua real se para en el borde de la lava y deja el agua en la orilla): ver CADA_AGUA.
##   · `vuelve` > 0: la roca vuelve a ser lava a los `vuelve` s (un puzle contrarreloj). 0 = se queda roca. 20/11: si al volver hay un BLOQUE EMPUJABLE encima (una roca o un bloque de piedra), el bloque se HUNDE en la lava
##     (`BloqueEmpujable3D.hundirse_en_lava`: vapor, desaparece) y reaparece en su casilla del mapa a los `T_HUNDIDO` s (si está libre). A la jugadora no le hace nada (la lava no hiere: solo bloquea y prende lo de al lado).
##   · F1 (29/10, PLAN_BASE_DATOS §3.2): la roca RECUERDA con qué se enfrió (`via_de_roca`): el AGUA deja basalto (lo de siempre) y el HIELO deja OBSIDIANA. Quien coge el mineral
##     (`Recolectable3D` con planta `basalto`) pregunta por aquí y da `obsidiana` si la roca nació del frío.
##
## EL ASPECTO lo da un plano con un shader propio (sin texturas): lava que fluye con ruido, placas de costra oscura que derivan despacio con
## grietas incandescentes entre ellas, el borde del charco más costroso (más frío) y la roca enfriada como basalto con grietas que se apagan.
## Una máscara RG8 (un píxel por casilla del rectángulo del charco: R lava, G calor de la roca recién enfriada) le dice qué es cada casilla.
##
## Se coloca desde un mapa con `; pieza <id> lava <x> <y> [celdas=<lista>] [vuelve=<s>]` (escenas/puzle.gd) o con `preparar` desde código.

signal enfriada(celda: Vector2i)

const VIA_AGUA: String = "agua"
const VIA_HIELO: String = "hielo"
signal apagada

const ALCANCE_FUEGO: float = 0.9        ## casillas: lo inflamable a menos de esto de una casilla de lava prende
const CADA_FUEGO: float = 0.5
const T_ENFRIAR: float = 4.0            ## s que tarda la roca recién enfriada en dejar de brillar
const SOBRE_SUELO: float = 0.06         ## u por encima del suelo (un decal: el suelo sigue debajo; algo alto para tapar el rastrojo)
const SUBDIV: int = 4                   ## subdivisiones del plano por casilla (para que la superficie ondule)
const LUZ_CADA: int = 3                 ## una luz por cada 3 × 3 casillas, como mucho 4
const LUZ_COLOR: Color = Color(1.0, 0.45, 0.15)
## 24/10 (Pablo: «que la flecha de agua enfríe la lava»). REGLA DEL AGUA REAL: la flecha de agua de verdad (agua + flecha, con su gravedad) vuela hasta la lava y SE PARA en su borde (la casilla
## de lava es sólida), y el hechizo vivo deja el agua en la SIMULACIÓN en la casilla de la orilla (las casillas de lava bloqueadas no admiten agua de hechizo), que se extiende hacia la lava. Ni hay
## impacto con nombre (`Mundo3D.impacto`) ni toca el plano de la lava (vuela por encima). Por eso la lava MIRA LA SIMULACIÓN cada CADA_AGUA s: si hay agua de verdad (≥ AGUA_MIN u de hondo medio
## en una casilla suya, ≥ AGUA_MIN_ORILLA en una pegada a ella, que no sea lava) se enfría esa casilla y sus vecinas de lava, igual que con hielo. Vale con cualquier agua (hechizo, manantial, cascada).
const CADA_AGUA: float = 0.2
const AGUA_MIN: float = 0.008
const AGUA_MIN_ORILLA: float = 0.02

const CODIGO: String = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D mascara : filter_linear, repeat_disable;     // R lava · G calor de la roca enfriada
uniform vec2 origen = vec2(0.0);       // esquina del rectángulo del charco, en u del mundo
uniform vec2 tam = vec2(1.0);          // tamaño del rectángulo, en u
uniform vec2 flujo = vec2(0.12, 0.05); // hacia dónde fluye la lava (u/s)
varying vec3 pw;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += ruido(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}
// x = distancia al borde de la celda de Voronoi, y = id de la celda.
vec2 voronoi(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(h21(ip + g), h21(ip + g + 7.7));
			float d = length(g + o - fp);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h21(ip + g + 3.1);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Ondula un poco, solo donde es lava.
	vec2 uvm = (pw.xz - origen) / tam;
	float lava = texture(mascara, uvm).r;
	VERTEX.y += (fbm(pw.xz * 0.8 + TIME * 0.3) - 0.5) * 0.06 * lava;
}

void fragment() {
	vec2 uvm = (pw.xz - origen) / tam;
	vec3 m = texture(mascara, uvm).rgb;
	// B = parte del charco (lava o roca enfriada). El filtro lineal lo deja en 0,5 justo en el borde de la casilla: fuera, nada.
	if (m.b < 0.5) {
		discard;
	}
	// --- lava ---
	vec2 p = pw.xz;
	float n1 = fbm(p * 0.9 - flujo * TIME * 4.0);
	float n2 = fbm(p * 1.7 + vec2(n1 * 1.5) + flujo.yx * TIME * 3.0);
	float calor = clamp(n2 * 1.35 - 0.1, 0.0, 1.0);
	vec3 rojo = vec3(0.55, 0.06, 0.02);
	vec3 naranja = vec3(1.0, 0.38, 0.05);
	vec3 amarillo = vec3(1.0, 0.82, 0.35);
	vec3 lava_c = mix(mix(rojo, naranja, smoothstep(0.15, 0.6, calor)), amarillo, smoothstep(0.7, 1.0, calor));
	// Placas de costra que derivan despacio; más costra en el borde del charco (la lava se enfría donde toca tierra).
	vec2 v = voronoi(p * 1.1 - flujo * TIME * 0.6);
	float borde_charco = 1.0 - smoothstep(0.55, 0.95, m.r);
	float costra = smoothstep(0.06, 0.16, v.x) * step(v.y, 0.55 + borde_charco * 0.4);
	vec3 costra_c = mix(vec3(0.10, 0.06, 0.05), vec3(0.20, 0.12, 0.09), ruido(p * 6.0));
	vec3 c_lava = mix(lava_c, costra_c, costra);
	vec3 em_lava = lava_c * (1.0 - costra) * 1.3;     // con el bloom, más de ~1,5 quema la imagen (medido en la captura)
	// --- roca enfriada (basalto), con grietas que brillan mientras le queda calor ---
	vec2 vr = voronoi(p * 2.2 + 11.0);
	float grieta = 1.0 - smoothstep(0.0, 0.05, vr.x);
	vec3 basalto = mix(vec3(0.17, 0.16, 0.16), vec3(0.27, 0.25, 0.24), ruido(p * 5.0)) * (1.0 - grieta * 0.6);
	vec3 em_roca = naranja * grieta * m.g * 1.5;
	// m.r = 1 lava, 0 roca enfriada.
	float es_lava = smoothstep(0.35, 0.65, m.r);
	ALBEDO = mix(basalto, c_lava, es_lava);
	EMISSION = mix(em_roca, em_lava, es_lava);
	ROUGHNESS = mix(0.95, mix(0.35, 0.9, costra), es_lava);
	SPECULAR = 0.3;
}
"""

var celdas: Array[Vector2i] = []
var vuelve: float = 0.0
var is_lit: bool = false                ## queda lava (como el `is_lit` de Reactivo3D: lo leen Puzle3D y el contador)
var _lava: Dictionary = {}              ## Vector2i -> true mientras es lava
var _roca: Dictionary = {}              ## Vector2i -> s que le quedan de calor (y, con `vuelve`, para volver a ser lava)
var _roca_con: Dictionary = {}                  ## Vector2i -> VIA_AGUA | VIA_HIELO: con qué se enfrió cada casilla de roca (F1)
var _puente: Dictionary = {}            ## Vector2i -> true: casillas cubiertas por un PUENTE permanente (una columna caída): no vuelven a ser lava
var _rect: Rect2i = Rect2i()
var _img: Image = null
var _tex: ImageTexture = null
var _formas: Dictionary = {}            ## Vector2i -> CollisionShape3D
var _t_fuego: float = 0.0
var _t_agua: float = 0.0
var _sucia: bool = false


## `p_celdas`: las casillas del charco. `p_vuelve` > 0: la roca vuelve a ser lava a los `p_vuelve` s.
func preparar(p_celdas: Array, p_vuelve: float = 0.0) -> void:
	celdas.clear()
	for c in p_celdas:
		celdas.append(c as Vector2i)
	vuelve = p_vuelve
	if celdas.is_empty():
		return
	var minx: int = celdas[0].x
	var miny: int = celdas[0].y
	var maxx: int = minx
	var maxy: int = miny
	for c in celdas:
		minx = mini(minx, c.x)
		miny = mini(miny, c.y)
		maxx = maxi(maxx, c.x)
		maxy = maxi(maxy, c.y)
		_lava[c] = true
		Terreno3D.bloquear_celda(c)
		# La lava quema lo que hay debajo: la hierba se queda en rastrojo (lo lee su shader del estado oficial) y no asoma por el charco.
		if Terreno3D.estados != null:
			Terreno3D.estados.poner(c, "quemada", true)
	_rect = Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)
	is_lit = true
	position = Vector3.ZERO


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("lava3d")                  # A2: la previsión del indicador las encuentra por aquí
	if celdas.is_empty():
		return
	var s: float = Terreno3D.casilla
	# Máscara: un píxel por casilla del rectángulo, más un borde de un píxel (así el filtro lineal funde el borde del charco y no lo repite).
	_img = Image.create_empty(_rect.size.x + 2, _rect.size.y + 2, false, Image.FORMAT_RGB8)
	for c in celdas:
		_pixel(c)
	_tex = ImageTexture.create_from_image(_img)
	var y: float = Terreno3D.y_pies(celdas[0]) + SOBRE_SUELO
	var plano := PlaneMesh.new()
	plano.size = Vector2(float(_rect.size.x + 2) * s, float(_rect.size.y + 2) * s)
	plano.subdivide_width = (_rect.size.x + 2) * SUBDIV
	plano.subdivide_depth = (_rect.size.y + 2) * SUBDIV
	var sh := Shader.new()
	sh.code = CODIGO
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("mascara", _tex)
	mat.set_shader_parameter("origen", Vector2(float(_rect.position.x - 1) * s, float(_rect.position.y - 1) * s))
	mat.set_shader_parameter("tam", Vector2(float(_rect.size.x + 2) * s, float(_rect.size.y + 2) * s))
	var mi := MeshInstance3D.new()
	mi.name = "lava"
	mi.mesh = plano
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3((float(_rect.position.x) + float(_rect.size.x) * 0.5) * s, y, (float(_rect.position.y) + float(_rect.size.y) * 0.5) * s)
	add_child(mi)
	# Una forma por casilla de lava, a ras de suelo: lo que vuela por encima de la roca no la toca.
	for c in celdas:
		var f := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(s, 0.4, s)
		f.shape = caja
		f.disabled = _puente.has(c)         # un puente tendido antes de montar la lava (nivel recargado con la columna ya caída) no es lava
		f.position = Vector3((float(c.x) + 0.5) * s, y + 0.2, (float(c.y) + 0.5) * s)
		add_child(f)
		_formas[c] = f
	_poner_luces(y)
	Sfx3D.ambiente(self, "fuego")
	if Mundo3D.actual != null and not Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.connect(_al_impacto)
	set_process(true)


func _exit_tree() -> void:
	for c in _roca:
		NexoRayo3D.poner_conductor(c, false, self)
	for c in _puente:
		NexoRayo3D.poner_conductor(c, false, self)
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)


func _process(delta: float) -> void:
	_t_fuego += delta
	if _t_fuego >= CADA_FUEGO and not _lava.is_empty():
		_t_fuego = 0.0
		_prender_vecinos()
	_t_agua += delta
	if _t_agua >= CADA_AGUA and not _lava.is_empty():
		_t_agua = 0.0
		var mojada: Vector2i = _casilla_mojada()
		if mojada != Vector2i(-9999, -9999):
			enfriar_en(mojada)
	var vuelven: Array[Vector2i] = []
	for c in _roca.keys():
		_roca[c] = float(_roca[c]) - delta
		_pixel(c)
		if vuelve > 0.0 and float(_roca[c]) <= T_ENFRIAR - vuelve:
			vuelven.append(c)
	for c in vuelven:
		_fundir(c)
	if _sucia and _tex != null:
		_tex.update(_img)
		_sucia = false


## ¿Esta casilla es lava AHORA (no roca enfriada)? Lo pregunta el gólem de piedra (`Golem3D`) al resbalar: la lava lo mata.
func es_lava(c: Vector2i) -> bool:
	return _lava.has(c)


## ¿Esta casilla es roca enfriada (todavía no ha vuelto a ser lava)? Lo lee Puzle3D en `casilla(x,y).roca` y el basalto de la Cueva.
func es_roca(c: Vector2i) -> bool:
	return _roca.has(c)


## Con qué se enfrió la roca de `c`: VIA_AGUA, VIA_HIELO o "" si `c` no es roca enfriada. Lo lee `Recolectable3D` (basalto o obsidiana).
func via_de_roca(c: Vector2i) -> String:
	return String(_roca_con.get(c, "")) if _roca.has(c) else ""


## ¿Esta casilla está cubierta por un puente permanente (`tender_puente`)?
func es_puente(c: Vector2i) -> bool:
	return _puente.has(c)


## PUENTE (26/10, C3): una columna caída cubre la casilla `c` de lava (o de roca enfriada) para siempre. A diferencia de enfriarla, la casilla no vuelve a ser lava
## (`vuelve` no la toca), se pisa y CONDUCE el pulso (puente de piedra, PLAN_PULSO_RESONANTE §5). No cuenta como `roca` (`es_roca`), así que el basalto de al lado no se
## puede coger sobre ella. Devuelve false si `c` no es una casilla de este charco. Cuando ya no queda lava emite `apagada`, como al enfriar la última.
func tender_puente(c: Vector2i) -> bool:
	if not _lava.has(c) and not _roca.has(c):
		return false
	_lava.erase(c)
	_roca.erase(c)
	_roca_con.erase(c)
	_puente[c] = true
	NexoRayo3D.poner_conductor(c, true, self)
	_pixel(c)
	Terreno3D.liberar_celda(c)
	if _formas.has(c):
		(_formas[c] as CollisionShape3D).disabled = true
	if _lava.is_empty() and _roca.is_empty():
		is_lit = false
		apagada.emit()
	return true


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if not _enfria(m):
		return
	var p: Vector3 = Lanzador3D.ultimo_impacto
	# 13/11 (tarea 11): obsidiana si lo que golpea ENFRÍA (hielo), basalto si solo moja; antes miraba el nombre «hielo».
	enfriar_en(Terreno3D.celda_de(p) if p != Vector3.INF else celdas[0], VIA_HIELO if Materia.enfria(m) else VIA_AGUA)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return rune_data != null and not _lava.is_empty() and _enfria(Materia.de(hechizo if hechizo != null else rune_data))


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 0                                # a ras: reacciona pero no detiene lo que vuela por encima


## Enfría la casilla `c` (o la de lava más cercana, si `c` no lo es) y sus cuatro vecinas de lava. `via` = con qué: VIA_AGUA (basalto) o VIA_HIELO (obsidiana).
func enfriar_en(c: Vector2i, via: String = VIA_AGUA) -> void:
	if _lava.is_empty():
		return
	for q in celdas_enfriables(c):
		_enfriar(q as Vector2i, via)
	if _lava.is_empty():
		is_lit = false
		apagada.emit()


## 18/12/2026 (MS-480, Pablo en el laboratorio de conceptos el 8/12: «también podemos aceptar tierra como solución si pones un suelo»): TIERRA + SUELO sobre una casilla de lava la cubre
## de roca pisable. Solo esa casilla (el agua enfría también las cuatro vecinas) y con la misma regla de `vuelve`: es una costra, no un puente. La llama `GlifoSuelo` (toque y tramo).
const VIA_TIERRA: String = "tierra"

func cubrir_con_tierra(c: Vector2i) -> bool:
	if not _lava.has(c):
		return false
	_enfriar(c, VIA_TIERRA)
	if _lava.is_empty():
		is_lit = false
		apagada.emit()
	return true


## La lava que tiene la casilla `c` ahora mismo como lava (no roca ni puente), o null. Las lavas están en el grupo «lava3d».
static func en(c: Vector2i) -> Lava3D:
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol == null:
		return null
	for n in arbol.get_nodes_in_group("lava3d"):
		if n is Lava3D and (n as Lava3D).es_lava(c):
			return n as Lava3D
	return null


## --- Por dentro ---

func _enfria(m: Dictionary) -> bool:
	return Materia.enfria(m) or Materia.moja(m)


func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	var c2: Vector2i = celda_de_impacto(punto, elemento, radio)
	if c2 != Vector2i(-9999, -9999):
		enfriar_en(c2, VIA_HIELO if elemento == "hielo" else VIA_AGUA)


## 28/10 · A2 (previsión): la casilla de lava que un impacto de `elemento` en `punto` (con `radio` u) enfriaría, o (-9999, -9999) si ninguna. Es la regla de `_al_impacto`, que la ejecuta;
## la previsión del indicador (`PrevisionHechizo`) la consulta por aquí.
func celda_de_impacto(punto: Vector3, elemento: String, radio: float) -> Vector2i:
	if elemento != "agua" and elemento != "hielo":
		return Vector2i(-9999, -9999)
	var c: Vector2i = Terreno3D.celda_de(punto)
	var c2: Vector2i = _mas_cercana(c)
	if c2 == Vector2i(-9999, -9999):
		return c2
	var d: Vector2 = Vector2(c2 - c)
	if d.length() <= 1.0 + radio / maxf(Terreno3D.casilla, 0.001):
		return c2
	return Vector2i(-9999, -9999)


## 28/10 · A2: las casillas que `enfriar_en(c)` enfriaría (la de `c`, o la de lava más cercana si `c` no lo es, y sus cuatro vecinas de lava). Sin enfriar nada.
func celdas_enfriables(c: Vector2i) -> Array:
	var r: Array = []
	if _lava.is_empty():
		return r
	var centro: Vector2i = c if _lava.has(c) else _mas_cercana(c)
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = centro + d
		if _lava.has(q):
			r.append(q)
	return r


func _enfriar(c: Vector2i, via: String = VIA_AGUA) -> void:
	_lava.erase(c)
	_roca[c] = T_ENFRIAR
	_roca_con[c] = via
	NexoRayo3D.poner_conductor(c, true, self) # El basalto enfriado conduce.
	_pixel(c)
	Terreno3D.liberar_celda(c)
	if _formas.has(c):
		(_formas[c] as CollisionShape3D).disabled = true
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	if get_parent() is Node3D:
		VfxPuzle3D.vapor(get_parent() as Node3D, p + Vector3(0.0, 0.2, 0.0), 1.0)
	if via != VIA_TIERRA:
		preload("res://mundo/quimica_agua_3d.gd").humear(p + Vector3(0.0, 0.5, 0.0), self)
	Sfx.play(self, "congelar")
	enfriada.emit(c)


func _fundir(c: Vector2i) -> void:
	# 20/11 (Q15 «Lava con peso»): si la roca vuelve a ser lava con un BLOQUE encima (una roca empujable, un bloque de piedra), el bloque SE HUNDE: suelta sus casillas, desaparece entre vapor y reaparece
	# en su casilla del mapa (`BloqueEmpujable3D.hundirse_en_lava`). Va ANTES de bloquear la casilla: el bloque libera la suya y la lava la vuelve a bloquear justo después. Un bloque ya sobre la placa (fuera de la lava) no se toca.
	var encima: BloqueEmpujable3D = BloqueEmpujable3D.en(c)
	if encima != null:
		encima.hundirse_en_lava()
	_roca.erase(c)
	_roca_con.erase(c)
	NexoRayo3D.poner_conductor(c, false, self)
	_lava[c] = true
	is_lit = true
	_pixel(c)
	Terreno3D.bloquear_celda(c)
	if _formas.has(c):
		(_formas[c] as CollisionShape3D).disabled = false


func _pixel(c: Vector2i) -> void:
	if _img == null:
		return
	var x: int = c.x - _rect.position.x + 1
	var y: int = c.y - _rect.position.y + 1
	var calor: float = clampf(float(_roca.get(c, 0.0)) / T_ENFRIAR, 0.0, 1.0)
	# B = parte del charco (lava o roca): fuera del charco no se dibuja nada.
	_img.set_pixel(x, y, Color(1.0 if _lava.has(c) else 0.0, calor, 1.0))
	_sucia = true


## Una casilla de lava a la que le ha llegado agua de la simulación (la propia con ≥ AGUA_MIN, o una vecina que no sea lava con ≥ AGUA_MIN_ORILLA), o (-9999, -9999). Ver CADA_AGUA.
func _casilla_mojada() -> Vector2i:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return Vector2i(-9999, -9999)
	for c in _lava:
		if sim.profundidad_casilla(c) >= AGUA_MIN:
			return c
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not _lava.has(q) and Terreno3D.en_mapa(q) and sim.profundidad_casilla(q) >= AGUA_MIN_ORILLA:
				return c
	return Vector2i(-9999, -9999)


func _mas_cercana(c: Vector2i) -> Vector2i:
	var mejor: Vector2i = Vector2i(-9999, -9999)
	var dmin: int = 1 << 30
	for q in _lava:
		var d: int = absi(q.x - c.x) + absi(q.y - c.y)
		if d < dmin:
			dmin = d
			mejor = q
	return mejor


const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")

func _prender_vecinos() -> void:
	var s: float = Terreno3D.casilla
	# 22/12: los barriles están en GRUPO_BARRILES; se buscaban en «explosionable», que es de cajas, jarrones y cofres, y la lava nunca los encendía. Y a las piezas de la química les llega como cualquier otro fuego.
	var barriles: Array = get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES) if QUIMICA.vale("lava_prende") else []
	if not _lava.is_empty() and QUIMICA.vale("lava_prende"):
		QUIMICA._avisar_piezas(get_tree(), func(p: Vector3) -> bool:
			var c: Vector2i = _mas_cercana(Terreno3D.celda_de(p))
			var h: Vector3 = Terreno3D.centro_de(c, 0.0) - p
			return Vector2(h.x, h.z).length() <= (0.5 + ALCANCE_FUEGO) * s and absf(p.y - Terreno3D.y_pies(c)) <= Terreno3D.ALTO_NIVEL * 0.75, global_position, "lava")
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE) + barriles:
		if not is_instance_valid(n) or not (n is Node3D) or n == self:
			continue
		var cn: Vector2i = Terreno3D.celda_de((n as Node3D).global_position)
		var q: Vector2i = _mas_cercana(cn)
		if q == Vector2i(-9999, -9999):
			return
		var d: Vector3 = Terreno3D.centro_de(q, 0.0) - (n as Node3D).global_position
		d.y = 0.0
		if d.length() > (0.5 + ALCANCE_FUEGO) * s:
			continue
		if n.has_method("ignite") and not bool(n.get("is_lit")):
			n.call("ignite")
		elif n is Barril3D and (n as Barril3D).puede_prender():
			(n as Barril3D).encender()


func _poner_luces(y: float) -> void:
	var s: float = Terreno3D.casilla
	var n: int = 0
	for by in range(_rect.position.y, _rect.end.y, LUZ_CADA):
		for bx in range(_rect.position.x, _rect.end.x, LUZ_CADA):
			if n >= 4:
				return
			var hay: bool = false
			for c in celdas:
				if c.x >= bx and c.x < bx + LUZ_CADA and c.y >= by and c.y < by + LUZ_CADA:
					hay = true
			if not hay:
				continue
			var l := OmniLight3D.new()
			l.light_color = LUZ_COLOR
			l.light_energy = 0.9
			l.omni_range = s * 2.2
			l.shadow_enabled = false
			l.position = Vector3((float(bx) + minf(LUZ_CADA, _rect.end.x - bx) * 0.5) * s, y + 0.8, (float(by) + minf(LUZ_CADA, _rect.end.y - by) * 0.5) * s)
			add_child(l)
			LuzTitila3D.aplicar(l, 0.6)
			n += 1
