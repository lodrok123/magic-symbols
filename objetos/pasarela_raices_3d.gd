extends Node3D

## LA PASARELA DE RAÍCES (25/12/2026, lámina de Pablo T03b, Torre de Hedra). `; pieza <id> pasarela_raices <x> <y> celdas=<tablas> raices=<casillas> flag=<flag>`
## Tablas de una casilla sobre la sima y, al otro lado, una masa de raíces secas que tapa la puerta.
##   · El FUEGO quema las raíces (quedan quemadas: flag) y pasa a las tablas secas que tocan, y de tabla en tabla.
##   · Una tabla MOJADA (oscura) no arde; el agua apaga la que ya arde.
##   · Una tabla que arde `T_CAE` s se cae. Vuelve sola `T_VUELVE` s después (y al recargar la sala): nadie se queda atrapado.
##     Si la jugadora está encima cuando cae, vuelve a la orilla sur, como en las simas.
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload).

const T_RAICES: float = 2.5          ## s que tardan las raíces en consumirse
const T_PRENDE_TABLA: float = 0.6    ## s desde que prenden las raíces hasta que prende la tabla que las toca
const T_CONTAGIO: float = 1.2        ## s de una tabla ardiendo a la siguiente
const T_CAE: float = 5.0
const T_VUELVE: float = 6.0
const T_MOJADA: float = 20.0
const MODELO_TABLA: String = "res://arte/gondemunde/go_tabla_pasarela.glb"
const MODELO_RAICES: String = "res://arte/gondemunde/go_raices_seca.glb"

var celdas: Array[Vector2i] = []      ## las tablas
var raices: Array[Vector2i] = []
var flag: String = ""
var quemadas: bool = false            ## raíces consumidas: el paso está abierto
var entera: bool = true               ## ninguna tabla caída
var alguna_caida: bool = false
var caidas_totales: int = 0           ## las pruebas
var _tablas: Dictionary = {}          ## Vector2i -> {nodo, mats, arde, mojada, caida, llamas, contagio}
var _masa: Node3D = null
var _areas_raiz: Array = []
var _llamas_raiz: Array = []
var _t_raices: float = -1.0
var _t_prende: float = -1.0
var _anclaje: Vector2i = Vector2i.ZERO


func preparar(p_tablas: Array, p_raices: Array, p_flag: String) -> void:
	for c in p_tablas:
		celdas.append(c as Vector2i)
	for c in p_raices:
		raices.append(c as Vector2i)
	flag = p_flag


func _ready() -> void:
	if celdas.is_empty():
		return
	var sur: Vector2i = celdas[0]
	for c in celdas:
		if c.y > sur.y:
			sur = c
	_anclaje = sur + Vector2i(0, 1)
	for c in celdas:
		_montar_tabla(c)
		Terreno3D.poner_letra(c, "b")
		Terreno3D.liberar_celda(c)
	quemadas = flag != "" and Flags.i().tiene(flag)
	if not quemadas and not raices.is_empty():
		_montar_raices()
	if Mundo3D.actual != null:
		Mundo3D.actual.impacto.connect(_al_impacto)


func _exit_tree() -> void:
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)


func _area(c: Vector2i, raiz: bool) -> Casilla:
	var a := Casilla.new()
	a.obra = self
	a.celda = c
	a.es_raiz = raiz
	a.position = Terreno3D.centro_de(c, Terreno3D.alto_suelo)
	add_child(a)
	if not raiz:
		a.add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)
	return a


func _montar_tabla(c: Vector2i) -> void:
	_area(c, false)
	var m: Node3D = null
	if ResourceLoader.exists(MODELO_TABLA):
		m = (load(MODELO_TABLA) as PackedScene).instantiate() as Node3D
	if m == null:
		m = _tabla_primitiva()
	m.position = Terreno3D.centro_de(c, Terreno3D.alto_suelo)
	add_child(m)
	var mats: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for j in range(mi.mesh.get_surface_count()):
			var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
			if mat == null:
				continue
			var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
			mi.set_surface_override_material(j, copia)
			mats.append([copia, mat.albedo_color, mat.roughness])
	_tablas[c] = {"nodo": m, "mats": mats, "arde": -1.0, "mojada": 0.0, "caida": 0.0, "llamas": [], "contagio": false}


## Respaldo: 5 tablones de 1,5 × 0,12 × 0,40 u y dos largueros de 2,3 u (una casilla: 2,3 de largo por 1,5 de ancho, a ras por arriba).
func _tabla_primitiva() -> Node3D:
	var raiz := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.30, 0.16)
	mat.roughness = 0.9
	for k in range(5):
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.5, 0.12, 0.40)
		b.material = mat
		t.mesh = b
		t.position = Vector3(0.0, -0.06, -0.92 + 0.46 * float(k))
		raiz.add_child(t)
	for x in [-0.6, 0.6]:
		var l := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.14, 0.18, Terreno3D.casilla)
		b2.material = mat
		l.mesh = b2
		l.position = Vector3(x, -0.21, 0.0)
		raiz.add_child(l)
	return raiz


func _montar_raices() -> void:
	var r := Rect2i(raices[0], Vector2i.ONE)
	for c in raices:
		r = r.merge(Rect2i(c, Vector2i.ONE))
		Terreno3D.bloquear_celda(c)
		_areas_raiz.append(_area(c, true))
	if ResourceLoader.exists(MODELO_RAICES):
		_masa = (load(MODELO_RAICES) as PackedScene).instantiate() as Node3D
	if _masa == null:
		_masa = _raices_primitivas(r)
	# Origen de la masa: el centro de su borde SUR, a ras de suelo.
	_masa.position = Vector3((float(r.position.x) + float(r.size.x) * 0.5) * Terreno3D.casilla, Terreno3D.alto_suelo, float(r.end.y) * Terreno3D.casilla)
	add_child(_masa)
	# Rasante cálida que desaparece al consumir la barrera.
	var rasante := OmniLight3D.new()
	rasante.light_color = Color(1.0, 0.77, 0.53)
	rasante.light_energy = 2.25
	rasante.light_volumetric_fog_energy = 0.0
	rasante.omni_range = 5.8
	rasante.shadow_enabled = false
	_masa.add_child(rasante)
	rasante.position = Vector3(-1.25, 2.15, 1.75)


## Respaldo: una maraña de 46 ramas secas (cilindros de 0,07-0,16 u de radio) que llena el rectángulo hasta ~2,6 u de alto.
func _raices_primitivas(r: Rect2i) -> Node3D:
	var raiz := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.26, 0.17)
	mat.roughness = 1.0
	var ancho: float = float(r.size.x) * Terreno3D.casilla
	var fondo: float = float(r.size.y) * Terreno3D.casilla
	var azar := RandomNumberGenerator.new()
	azar.seed = 1225
	for k in range(46):
		var m := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.bottom_radius = azar.randf_range(0.09, 0.16)
		cil.top_radius = cil.bottom_radius * 0.45
		cil.height = azar.randf_range(1.4, 2.8)
		cil.radial_segments = 6
		cil.material = mat
		m.mesh = cil
		m.position = Vector3(azar.randf_range(-0.46, 0.46) * ancho, cil.height * 0.36, -azar.randf_range(0.06, 0.94) * fondo)
		m.rotation = Vector3(azar.randf_range(-0.7, 0.7), azar.randf_range(0.0, TAU), azar.randf_range(-0.9, 0.9))
		raiz.add_child(m)
	return raiz


## --- Hechizos ---

func golpear(c: Vector2i, es_raiz: bool, rune_data: RuneData, hechizo: Hechizo) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if es_raiz:
		if Materia.calienta(m):
			quemar_raices()
	elif Materia.riega(m) or Materia.enfria(m):
		mojar(c)
	elif Materia.calienta(m):
		prender(c)


func reacciona(c: Vector2i, es_raiz: bool, rune_data: RuneData, hechizo: Hechizo) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if es_raiz:
		return Materia.calienta(m) and not quemadas
	if _tablas[c]["caida"] > 0.0:
		return false
	return Materia.riega(m) or Materia.enfria(m) or Materia.calienta(m)


func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	if elemento != "agua" and elemento != "hielo" and elemento != "fuego":
		return
	var centro: Vector2i = Terreno3D.celda_de(punto)
	if elemento == "fuego":
		if raices.has(centro):
			quemar_raices()
		elif _tablas.has(centro):
			prender(centro)
		return
	for c in celdas:
		var p: Vector3 = Terreno3D.centro_de(c, punto.y)
		if c == centro or Vector2(p.x - punto.x, p.z - punto.z).length() <= radio:
			mojar(c)


func quemar_raices() -> void:
	if quemadas or _t_raices >= 0.0 or _masa == null:
		return
	_t_raices = T_RAICES
	_t_prende = T_PRENDE_TABLA
	for i in range(raices.size()):
		var p: Vector3 = Terreno3D.centro_de(raices[i], Terreno3D.alto_suelo)
		_llamas_raiz.append(VfxReaccion3D.llama_vertical(self, p, 0.55, 1.6, 0.7 if i % 3 == 0 else 0.0))
	Sfx.play(self, "fuego_impacto")


func mojar(c: Vector2i) -> void:
	if not _tablas.has(c):
		return
	var t: Dictionary = _tablas[c]
	if t["caida"] > 0.0:
		return
	var ardia: bool = t["arde"] >= 0.0
	t["mojada"] = T_MOJADA
	t["arde"] = -1.0
	_apagar_llamas(t)
	_pintar(t)
	if ardia:
		VfxReaccion3D.vapor(self, Terreno3D.centro_de(c, Terreno3D.alto_suelo + 0.3), 1.0)
		Sfx.play(self, "siseo_apagado")


func prender(c: Vector2i) -> void:
	if not _tablas.has(c):
		return
	var t: Dictionary = _tablas[c]
	if t["caida"] > 0.0 or t["arde"] >= 0.0:
		return
	if t["mojada"] > 0.0:
		VfxReaccion3D.vapor(self, Terreno3D.centro_de(c, Terreno3D.alto_suelo + 0.3), 0.7)
		return
	t["arde"] = 0.0
	t["contagio"] = false
	for lado in [-0.45, 0.45]:
		(t["llamas"] as Array).append(VfxReaccion3D.llama_vertical(self, Terreno3D.centro_de(c, Terreno3D.alto_suelo) + Vector3(lado, 0.0, -lado), 0.28, 0.8, 0.5 if lado < 0.0 else 0.0))
	_pintar(t)
	Sfx.play(self, "fuego_impacto")


func _apagar_llamas(t: Dictionary) -> void:
	for l in t["llamas"]:
		if is_instance_valid(l):
			l.call("morir")
	(t["llamas"] as Array).clear()


func _pintar(t: Dictionary) -> void:
	for par in t["mats"]:
		var mat: BaseMaterial3D = par[0] as BaseMaterial3D
		var c: Color = par[1] as Color
		if t["mojada"] > 0.0:
			mat.albedo_color = Color(c.r * 0.45, c.g * 0.45, c.b * 0.52, c.a)
			mat.roughness = 0.25
		elif t["arde"] >= 0.0:
			mat.albedo_color = Color(c.r * 0.55, c.g * 0.36, c.b * 0.30, c.a)
			mat.roughness = 0.9
		else:
			mat.albedo_color = c
			mat.roughness = float(par[2])
		mat.emission_enabled = t["arde"] >= 0.0
		mat.emission = Color(0.95, 0.3, 0.06)
		mat.emission_energy_multiplier = 0.25


## --- El paso del tiempo ---

func _physics_process(delta: float) -> void:
	if _t_prende >= 0.0:
		_t_prende -= delta
		if _t_prende < 0.0:
			for c in celdas:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if raices.has(c + d):
						prender(c)
	if _t_raices >= 0.0:
		_t_raices -= delta
		if _t_raices < 0.0:
			_consumir_raices()
	for c in celdas:
		var t: Dictionary = _tablas[c]
		if t["caida"] > 0.0:
			t["caida"] = float(t["caida"]) - delta
			if t["caida"] <= 0.0 and not _jugadora_en(c):
				_volver(c)
			continue
		if t["mojada"] > 0.0:
			t["mojada"] = float(t["mojada"]) - delta
			if t["mojada"] <= 0.0:
				_pintar(t)
		if t["arde"] < 0.0:
			continue
		t["arde"] = float(t["arde"]) + delta
		if not t["contagio"] and float(t["arde"]) >= T_CONTAGIO:
			t["contagio"] = true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _tablas.has(c + d):
					prender(c + d)
		if float(t["arde"]) >= T_CAE:
			_caer(c)


func _consumir_raices() -> void:
	quemadas = true
	if flag != "":
		Flags.i().poner(flag)
	for c in raices:
		Terreno3D.liberar_celda(c)
	for a in _areas_raiz:
		a.queue_free()
	_areas_raiz.clear()
	for l in _llamas_raiz:
		if is_instance_valid(l):
			l.call("morir")
	_llamas_raiz.clear()
	if _masa != null:
		var tw := create_tween()
		tw.tween_property(_masa, "position:y", _masa.position.y - 3.2, 0.7)
		tw.tween_callback(_masa.queue_free)
		_masa = null
	Sfx.play(self, "derrumbe")


func _caer(c: Vector2i) -> void:
	var t: Dictionary = _tablas[c]
	t["arde"] = -1.0
	t["caida"] = T_VUELVE
	caidas_totales += 1
	_apagar_llamas(t)
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	var encima: bool = _jugadora_en(c)
	Terreno3D.poner_letra(c, " ")
	if encima and lz != null and lz.get("jugador") != null and lz.get("jugador").has_method("caer_de_plataforma"):
		lz.get("jugador").call("caer_de_plataforma", c, _anclaje, true)      # a la orilla, no a la tabla vecina
	var m: Node3D = t["nodo"]
	var tw := create_tween()
	tw.tween_property(m, "position:y", Terreno3D.alto_suelo - 3.5, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(m.hide)
	Sfx.play(self, "derrumbe")
	_contar_caidas()


func _volver(c: Vector2i) -> void:
	var t: Dictionary = _tablas[c]
	t["caida"] = 0.0
	t["mojada"] = 0.0
	Terreno3D.poner_letra(c, "b")
	var m: Node3D = t["nodo"]
	_pintar(t)
	m.show()
	create_tween().tween_property(m, "position:y", Terreno3D.alto_suelo, 0.4)
	_contar_caidas()


func _contar_caidas() -> void:
	var n: int = 0
	for c in celdas:
		if _tablas[c]["caida"] > 0.0:
			n += 1
	entera = n == 0
	alguna_caida = n > 0


func _jugadora_en(c: Vector2i) -> bool:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz == null or lz.get("jugador") == null:
		return false
	return Terreno3D.celda_de((lz.get("jugador") as Node3D).global_position) == c


## Una casilla de la pasarela (a ras) o de las raíces (de pie) para los hechizos.
class Casilla extends Area3D:
	var obra: Object = null
	var celda: Vector2i = Vector2i.ZERO
	var es_raiz: bool = false

	func _ready() -> void:
		monitoring = false
		monitorable = true
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		var s: float = Terreno3D.casilla
		caja.size = Vector3(s * 1.04, 2.2, s * 1.04) if es_raiz else Vector3(1.5, 0.5, s * 0.96)
		forma.shape = caja
		forma.position.y = 1.0 if es_raiz else 0.15
		add_child(forma)

	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		obra.call("golpear", celda, es_raiz, rune_data, hechizo)

	func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return bool(obra.call("reacciona", celda, es_raiz, rune_data, hechizo))

	func carried_element() -> RuneData:
		return null

	func nivel_altura() -> int:
		return 1 if es_raiz else 0

	func punto_activacion() -> Vector3:
		return global_position + Vector3(0.0, 0.8 if es_raiz else 0.0, 0.0)
