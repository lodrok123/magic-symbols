extends "res://objetos/pieza_reactiva_3d.gd"
## MANCHA DE RESINA QUE ARDE SOBRE EL AGUA (22/12/2026, regla `resina_flota` de la química). Un jarrón de resina que cae al agua no se apaga: la resina flota y sigue ardiendo.
##   · la corriente se la lleva: es una llama que cruza el río por ti;
##   · AGUA lanzada: la empuja, no la apaga (así se dirige). VIENTO: también. TIERRA: la hunde. HIELO: la apaga;
##   · prende lo que toca al pasar por la orilla: setos, troncos, ramas, cajas, barriles, hierba, gas y braseros apagados;
##   · dura VIDA s; como mucho hay MAX a la vez (la más vieja se apaga).
## La posición sale de `AguaSim3D` (CPU), como en `Flotador3D`. La crea `quimica_agua_3d.verter_resina`.

const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
const GRUPO: String = "mancha_resina"
const VIDA: float = 16.0
const MAX: int = 3
const RADIO: float = 0.62               ## u, el charco que se ve
const ALCANCE: float = 1.1              ## casillas a las que prende: la suya y las de al lado
const CADA_FUEGO: float = 0.3
const EMPUJON: float = 3.2              ## u/s que le da un golpe de agua
const FRENO: float = 1.1                ## 1/s: lo que tarda en volver a ir con la corriente
const SIGUE: float = 1.0                ## parte de la corriente que la arrastra
const T_APAGA: float = 1.2
const HONDO_MIN: float = 0.06           ## u de agua que necesita para flotar

var vida: float = VIDA
var prendidos: int = 0                  ## a cuántas cosas ha pasado la llama (las pruebas y el registro)
var empujones: int = 0
var _impulso := Vector2.ZERO
var _t: float = 0.0
var _t_golpe: float = 0.0
var _fin: bool = false
var _llama: Node3D = null


func _ready() -> void:
	add_to_group(GRUPO)
	collision_layer = Lanzador3D.CAPA_REACTIVO
	collision_mask = 0
	monitoring = false
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = RADIO * 1.25
	cil.height = 1.4
	forma.shape = cil
	forma.position.y = 0.5
	add_child(forma)
	var charco := MeshInstance3D.new()
	charco.name = "charco"
	var malla: ArrayMesh = Sustancias.malla_charco(int(get_instance_id() % 5))
	charco.mesh = malla
	var mat: ShaderMaterial = Sustancias.resina()                 # el charco del tronco de resina: el shader calcula la forma (colgante = 2) con estos números
	mat.set_shader_parameter("colgante", 2.0)
	mat.set_shader_parameter("fuerza_puntos", 0.2)
	mat.set_shader_parameter("densidad_burbujas", 0.0)
	mat.set_shader_parameter("charco_fases", malla.get_meta("fases") as Vector3)
	mat.set_shader_parameter("charco_radio", RADIO)
	mat.set_shader_parameter("charco_alto", 0.06)
	mat.set_shader_parameter("fundido", 0.6)
	charco.material_override = mat
	add_child(charco)
	_llama = VfxReaccion3D.llama_vertical(self, Vector3(0.0, 0.03, 0.0), RADIO * 0.6, 0.85, 0.9)
	Sfx3D.ambiente(self, "fuego")
	if Mundo3D.actual != null and is_instance_valid(Mundo3D.actual):
		Mundo3D.actual.impacto.connect(_al_impacto)
	var todas: Array = get_tree().get_nodes_in_group(GRUPO).filter(func(m: Node) -> bool: return m != self and not bool(m.get("_fin")))
	todas.sort_custom(func(a: Node, b: Node) -> bool: return float(a.get("vida")) < float(b.get("vida")))
	while todas.size() >= MAX:
		(todas.pop_front() as Node).call("apagar")


func caer(punto: Vector3) -> void:
	global_position = Vector3(punto.x, _superficie(punto), punto.z)
	Mundo3D.avisar_reaccion(Mundo3D.R_PRENDIDO, global_position, self)


func esta_ardiendo() -> bool:
	return not _fin


func _superficie(p: Vector3) -> float:
	var sim: AguaSim3D = Terreno3D.agua_sim
	return sim.superficie_en(p) + 0.02 if sim != null and sim.profundidad_en(p) > 0.0 else p.y


func _hay_agua(p: Vector3) -> bool:
	return Terreno3D.agua_sim != null and Terreno3D.agua_sim.profundidad_en(p) >= HONDO_MIN and not Terreno3D.hielo_fisico(Terreno3D.celda_de(p))


func _physics_process(delta: float) -> void:
	if _fin:
		return
	vida -= delta
	_t_golpe = maxf(0.0, _t_golpe - delta)
	if vida <= 0.0:
		apagar()
		return
	_mover(delta)
	_t += delta
	if _t >= CADA_FUEGO:
		_t = 0.0
		_prender()


## Va con la corriente más el empujón que le quede. En la orilla no sale del agua: resbala por el eje que siga teniendo agua.
func _mover(delta: float) -> void:
	var p: Vector3 = global_position
	if not _hay_agua(p):
		if _superficie(p) == p.y:
			vida = minf(vida, 2.5)                   # se ha quedado en seco: se consume donde está
		return
	var v: Vector2 = Terreno3D.agua_sim.corriente_en(p) * SIGUE + _impulso
	_impulso = _impulso.lerp(Vector2.ZERO, clampf(FRENO * delta, 0.0, 1.0))
	var margen: Vector2 = v.normalized() * RADIO * 0.7
	for paso: Vector2 in [v, Vector2(v.x, 0.0), Vector2(0.0, v.y)]:
		var a: Vector3 = p + Vector3(paso.x, 0.0, paso.y) * delta
		if _hay_agua(a + Vector3(margen.x if paso.x != 0.0 else 0.0, 0.0, margen.y if paso.y != 0.0 else 0.0)):
			p = a
			break
	p.y = lerpf(p.y, _superficie(p), clampf(8.0 * delta, 0.0, 1.0))
	global_position = p


func _prender() -> void:
	var p: Vector3 = global_position
	var radio: float = ALCANCE * Terreno3D.casilla
	var cubre: Callable = func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() <= radio and absf(q.y - p.y) <= Terreno3D.ALTO_NIVEL * 1.1
	var n: int = QUIMICA.fuego_en(get_tree(), cubre, p, "resina")
	for o in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(o) and o is Reactivo3D and (o as Reactivo3D).tipo == "brasero" and not (o as Reactivo3D).is_lit and bool(cubre.call((o as Node3D).global_position)) \
				and (o as Reactivo3D).spell_reacts(QUIMICA.FUEGO):
			(o as Reactivo3D).on_spell_hit(QUIMICA.FUEGO)
			n += 1
	for b in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if is_instance_valid(b) and b is Barril3D and (b as Barril3D).puede_prender() and bool(cubre.call((b as Node3D).global_position)):
			(b as Barril3D).calentar_mecha()
			n += 1
	n += NubeVeneno3D.quemar_en(p, 0.3, float(BD.estado_mundo("veneno").get("consume_s", 4)))
	var m: Object = Lanzador3D.mundo_s
	if m != null and is_instance_valid(m) and m.has_method("_hierba_cerca"):
		m.call("_hierba_cerca", p, radio, Vector3.ZERO)
	prendidos += n
	QUIMICA._apuntar("resina_flota", p, n)


## Se apaga (con `vapor`, la ha apagado algo) y se va.
func apagar(vapor: bool = false) -> void:
	if _fin:
		return
	_fin = true
	collision_layer = 0
	if vapor and get_parent() is Node3D:
		VfxReaccion3D.vapor(get_parent() as Node3D, global_position + Vector3(0.0, 0.3, 0.0), 1.4)
	if _llama != null and is_instance_valid(_llama):
		_llama.call("morir")
	var charco: Node3D = get_node_or_null("charco") as Node3D
	var tw := create_tween()
	tw.tween_property(charco, "scale", Vector3(0.05, 1.0, 0.05), T_APAGA)
	tw.tween_callback(queue_free)


# --- Contrato con los hechizos ---

func _via(rune_data: RuneData, hechizo: Hechizo) -> String:
	return Materia.via(Materia.de(hechizo if hechizo != null else rune_data))


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return not _fin and rune_data != null and _via(rune_data, hechizo) in ["agua", "viento", "tierra", "hielo"]


func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(rune_data, direccion, hechizo):
		return
	match _via(rune_data, hechizo):
		"agua", "viento":
			_empujar(Vector2(direccion.x, direccion.z))
		"tierra":
			Sfx.play(self, "tierra")
			apagar(true)
		"hielo":
			apagar(true)


## Un impacto cerca que no la ha tocado (la flecha que cae en el agua, el derrame de una tinaja): la ola la aparta.
func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	if _fin or elemento != "agua":
		return
	var d := Vector2(global_position.x - punto.x, global_position.z - punto.z)
	if d.length() <= 1.5 * Terreno3D.casilla + radio:
		_empujar(d)


func _empujar(dir: Vector2) -> void:
	if _t_golpe > 0.0 or dir.length() < 0.05:
		return
	_t_golpe = 0.25                            # el golpe directo y su impacto llegan en el mismo fotograma: cuentan una vez
	_impulso = dir.normalized() * EMPUJON
	empujones += 1


func carried_element() -> RuneData:
	return QUIMICA.FUEGO


func nivel_altura() -> int:
	return 0
