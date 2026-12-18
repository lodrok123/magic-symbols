class_name PuenteArde3D
extends Area3D

## PUENTE EN LLAMAS (8/12/2026, lámina de agua 5 de Pablo «el puente en llamas»; decisión 8/12). `; pieza <id> puente <x> <y> celdas=… arde=si [reaviva=<s>]`.
## Un tablero de madera sobre el agua que YA arde: se puede pisar, pero quema a quien lo cruza mientras sigue en llamas (el estado «quemada» de la jugadora, el mismo que deja un limo
## de fuego; `Jugador3D.aplicar_estado("fuego")`) y prende al enemigo que lo pisa (`Combate3D.prender_por_contacto`). Las llamas son el FuegoToy oficial (`VfxReaccion3D.llama_vertical`).
##   · ARDIENDO: madera chamuscada con brasa; llamas por casilla. Fuego, tierra y viento no lo cambian (el fuego ya está; la tierra no ahoga un puente de madera sobre agua).
##   · APAGADO: un golpe de AGUA (o de frío) lo apaga —flecha, línea o el toque del sello a su casilla—: vapor, madera mojada y oscura, sin llamas. Ya se cruza sin daño. `tendido` = apagado.
##   · `reaviva=<s>` (> 0): si un BRASERO encendido queda a ≤ `ALCANCE_REAVIVA_CAS` casillas de alguna de sus casillas, vuelve a arder a los `s` s de apagado (el brasero vecino lo prende otra vez).
## Misma interfaz que los demás puentes (`preparar`, `tender`, `tender_ya`, `tendido`, señales `losa_lista` y `completo`); aquí `tender` = apagar, y las casillas son puente «b» desde el principio
## (`arrancar`), porque el puente existe y se pisa: lo que cambia es si quema.

signal losa_lista(celda: Vector2i)
signal completo                    ## se apaga
signal reavivado                   ## vuelve a arder

const ALTO: float = 0.14
const ANCHO_TABLA: float = 0.86                      ## de la casilla
const CADA_QUEMA: float = 0.25                       ## s entre dos lecturas de quién pisa el puente
const QUEMA_JUGADORA_S: float = 2.0                  ## s de «quemada» que deja pisar el puente en llamas (el estado de siempre: 2 de daño cada 0,5 s, no mata)
const DANO_PISADA: float = 12.0                      ## daño del golpe de las llamas a quien pisa el puente (compárese: trampa de dragón 10 por haz, golpe de goblin 20). Es lo que impide cruzar a las bravas: cada 0,8 s encima entra uno
const TICK_PISADA_S: float = 0.8                     ## s entre dos golpes seguidos (> 0,4 s de la invulnerabilidad de la jugadora: cada uno entra)
const ALCANCE_REAVIVA_CAS: float = 2.5               ## casillas desde un brasero encendido a las que el puente se reaviva
const RADIO_LLAMA: float = 0.30
const ALTO_LLAMA: float = 0.85
const LLAMAS_POR_CASILLA: int = 2
const COLOR_MADERA: Color = Color(0.42, 0.27, 0.14)
const COLOR_CHAMUSCADA: Color = Color(0.17, 0.10, 0.07)
const COLOR_MOJADA: Color = Color(0.20, 0.15, 0.11)
const COLOR_BRASA: Color = Color(0.95, 0.32, 0.08)   ## rojo-naranja de la brasa (nunca amarillo: gusto de Pablo)

## 13/12 (Pablo, revisión de reactivos: «Creo que hay puentes de madera que se pueden usar, si no pedir asset»): el tablero era una losa marrón lisa con tres
## rayas. Ahora cada casilla es un tramo de la PASARELA de madera del pantano (arte/piezas/pasarela_recta.tscn: tablas, cuatro postes y cuerdas; mide una
## casilla de largo), tendido a lo largo del puente, con las tablas a ras de la orilla y los postes hundidos en el agua. Chamuscada y con brasa mientras arde;
## oscura y mojada al apagarse (se tiñe el material del modelo, no se cambia la pieza). Sin la pieza, la losa de antes.
const PASARELA: String = "res://arte/piezas/pasarela_recta.tscn"
const FRACCION_TABLAS: float = 0.735                 ## a qué fracción del alto del modelo quedan las tablas (medido: 0,155 de 0,211); por encima, los postes
const TINTE_CHAMUSCADA: Color = Color(0.50, 0.40, 0.36)
const TINTE_MOJADA: Color = Color(0.56, 0.55, 0.58)
var _mats_modelo: Array = []                         ## [material duplicado, color de origen] de cada superficie de las pasarelas

var tendido: bool = false                            ## true = apagado (se cruza sin daño)
var reaviva: float = 0.0
var quemas_a_jugadora: int = 0                       ## veces que ha dejado quemada a la jugadora (las pruebas)
var _celdas: Array = []
var _centros: Array = []
var _y_tope: float = 0.0
var _fx: Vfx3D = null
var _mat: StandardMaterial3D = null
var _llamas: Array = []
var _t_lectura: float = 0.0
var _t_dano: float = 0.0
var _t_apagado: float = 0.0
var _arrancado: bool = false


func preparar(celdas: Array, centros: Array, y_tope: float, _y_agua: float, fx: Vfx3D = null, _color: Color = Color.WHITE, _dir_txt: String = "") -> void:
	_celdas = celdas
	_centros = centros
	_y_tope = y_tope
	_fx = fx
	if _centros.is_empty():
		return
	var suma := Vector3.ZERO
	for c in _centros:
		suma += c as Vector3
	position = Vector3(suma.x / _centros.size(), _y_tope, suma.z / _centros.size())
	_montar()


func _montar() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR_CHAMUSCADA
	_mat.roughness = 0.9
	_mat.emission_enabled = true
	_mat.emission = COLOR_BRASA * 0.35
	var mat_veta := StandardMaterial3D.new()
	mat_veta.albedo_color = Color(0.08, 0.05, 0.04)
	mat_veta.roughness = 1.0
	for i in range(_centros.size()):
		var p: Vector3 = (_centros[i] as Vector3) - position
		p.y = 0.0
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla * 0.9, 1.2, Terreno3D.casilla * 0.9)
		forma.shape = caja
		forma.position = p + Vector3(0.0, 0.4, 0.0)
		add_child(forma)
		var paso := Vector3.RIGHT
		if i + 1 < _centros.size():
			paso = (_centros[i + 1] as Vector3) - (_centros[i] as Vector3)
		elif i > 0:
			paso = (_centros[i] as Vector3) - (_centros[i - 1] as Vector3)
		if _poner_pasarela(p, absf(paso.z) > absf(paso.x)):
			pass
		else:
			_poner_losa(i, p, mat_veta)
		# Un «tramo» por casilla, en el grupo del agua que toca (`HechizoVivo.GRUPO_TOCA_AGUA`): el volumen de agua (el toque del sello, la línea) busca objetos por la CASILLA de su nodo, y el nodo
		# del puente está en el centro de todas. Cada tramo reenvía el golpe al puente.
		var tramo := Tramo.new()
		tramo.puente = self
		tramo.monitoring = false
		tramo.monitorable = false
		tramo.collision_layer = 0
		tramo.collision_mask = 0
		tramo.position = p
		add_child(tramo)
		tramo.add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)
		# Las llamas: el FuegoToy de siempre, dos por casilla (una luz solo en la primera).
		for k in range(LLAMAS_POR_CASILLA):
			var lado: float = (float(k) - 0.5) * Terreno3D.casilla * 0.4
			var l: FuegoToy = VfxReaccion3D.llama_vertical(self, p + Vector3(lado, 0.0, -lado * 0.5), RADIO_LLAMA, ALTO_LLAMA, 0.4 if (i == 0 and k == 0) else 0.0)
			_llamas.append(l)
	set_process(false)


## La losa de primitivas de antes (respaldo si falta la pasarela): una por casilla, solapada con la siguiente, y tres tablas más oscuras que la cruzan.
func _poner_losa(i: int, p: Vector3, mat_veta: StandardMaterial3D) -> void:
	var tablero := MeshInstance3D.new()

	var bm := BoxMesh.new()
	bm.size = Vector3(Terreno3D.casilla * ANCHO_TABLA, ALTO, Terreno3D.casilla * ANCHO_TABLA)
	if i + 1 < _centros.size():
		var sig: Vector3 = (_centros[i + 1] as Vector3) - (_centros[i] as Vector3)
		bm.size += Vector3(absf(sig.x), 0.0, absf(sig.z)) * 0.16
	tablero.mesh = bm
	tablero.material_override = _mat
	tablero.position = p + Vector3(0.0, -ALTO * 0.5, 0.0)
	add_child(tablero)
	for k in range(3):
		var tabla := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(Terreno3D.casilla * ANCHO_TABLA * 1.02, 0.02, 0.05)
		tabla.mesh = tm
		tabla.material_override = mat_veta
		tabla.position = p + Vector3(0.0, 0.006, (float(k) - 1.0) * Terreno3D.casilla * 0.26)
		add_child(tabla)


## Un tramo de pasarela en `p` (local), a lo largo de X o, con `en_z`, girado 90°. Devuelve false si la pieza no está.
func _poner_pasarela(p: Vector3, en_z: bool) -> bool:
	if not PiezaPuzle3D.usar_modelos or not ResourceLoader.exists(PASARELA):
		return false
	var escena: PackedScene = load(PASARELA) as PackedScene
	if escena == null:
		return false
	var modelo: Node3D = escena.instantiate() as Node3D
	var caja: AABB = Mamoa3D._caja_modelo(modelo)
	if caja.size.x < 0.0001:
		modelo.free()
		return false
	var soporte := Node3D.new()
	soporte.name = "pasarela"
	add_child(soporte)
	soporte.add_child(modelo)
	var k: float = Terreno3D.casilla * 1.02 / maxf(caja.size.x, caja.size.z)       # un pelo más de una casilla: los tramos se pisan sin raja
	var a_lo_largo_x: bool = caja.size.x >= caja.size.z
	modelo.scale *= k
	modelo.position = Vector3(-(caja.position.x + caja.size.x * 0.5), -(caja.position.y + caja.size.y * FRACCION_TABLAS), -(caja.position.z + caja.size.z * 0.5)) * k
	soporte.position = p
	if en_z == a_lo_largo_x:
		soporte.rotation.y = PI * 0.5
	for m in soporte.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null:
			continue
		for j in range(mi.mesh.get_surface_count()):
			var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
			if mat == null:
				continue
			var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
			mi.set_surface_override_material(j, copia)
			_mats_modelo.append([copia, mat.albedo_color])
	_tenir_modelo(true)
	return true


func _tenir_modelo(ardiendo: bool) -> void:
	for par in _mats_modelo:
		var mat: BaseMaterial3D = par[0] as BaseMaterial3D
		var c: Color = par[1] as Color
		var t: Color = TINTE_CHAMUSCADA if ardiendo else TINTE_MOJADA
		mat.albedo_color = Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)
		mat.roughness = 0.9 if ardiendo else 0.35
		mat.emission_enabled = ardiendo
		mat.emission = COLOR_BRASA
		mat.emission_energy_multiplier = 0.10


## Monta las casillas como puente «b» (se pisan desde el principio). Lo llama Puzle3D después de conectar `losa_lista`.
func arrancar() -> void:
	if _arrancado:
		return
	_arrancado = true
	for c in _celdas:
		losa_lista.emit(c as Vector2i)
	set_process(true)
	if Mundo3D.actual != null and not Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.connect(_al_impacto)


func _exit_tree() -> void:
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)


func _process(delta: float) -> void:
	_t_lectura += delta
	if not tendido:
		if _t_lectura >= CADA_QUEMA:
			_t_lectura = 0.0
			_quemar_a_los_que_pisan()
	elif reaviva > 0.0:
		_t_apagado += delta
		if _t_apagado >= reaviva and _hay_brasero_cerca():
			_reavivar()


## Quien pisa una casilla del puente en llamas se quema: la jugadora con el estado de siempre (no se renueva mientras sigue quemada: sin rótulos a cada tic) y los enemigos prenden.
func _quemar_a_los_que_pisan() -> void:
	if not is_inside_tree():
		return
	_t_dano -= CADA_QUEMA
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz != null and lz.get("jugador") != null:
		var j: Node3D = lz.get("jugador") as Node3D
		if j != null and is_instance_valid(j) and not bool(j.get("muerto")) and _celdas.has(Terreno3D.celda_de(j.global_position)) and not bool(j.get("nadando")):
			if j.has_method("esta_quemada") and not bool(j.call("esta_quemada")):
				j.call("aplicar_estado", "fuego", QUEMA_JUGADORA_S)
			if _t_dano <= 0.0 and j.has_method("recibir_dano"):
				_t_dano = TICK_PISADA_S
				j.call("recibir_dano", DANO_PISADA, global_position, true)
				quemas_a_jugadora += 1
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Combate3D and is_instance_valid(n) and not (n as Combate3D).muerto and _celdas.has(Terreno3D.celda_de((n as Combate3D)._pos_mundo())):
			(n as Combate3D).prender_por_contacto()


func _hay_brasero_cerca() -> bool:
	for r in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(r) and String(r.get("tipo")) == "brasero" and bool(r.get("is_lit")):
			var cb: Vector2i = r.get("celda") as Vector2i
			for c in _celdas:
				if Vector2(cb - (c as Vector2i)).length() <= ALCANCE_REAVIVA_CAS:
					return true
	return false


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null or tendido:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.riega(m) or Materia.enfria(m):
		_apagar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or tendido:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.riega(m) or Materia.enfria(m)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 0


func punto_activacion() -> Vector3:
	return global_position


## El agua que cae en el suelo (el toque del sello, el chorro, lo que sea que deje un impacto con nombre) también lo apaga si cae sobre él o pegada a él.
func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	if tendido or (elemento != "agua" and elemento != "hielo"):
		return
	var c: Vector2i = Terreno3D.celda_de(punto)
	for q in _celdas:
		if Vector2((q as Vector2i) - c).length() <= 1.0 + radio / maxf(Terreno3D.casilla, 0.001):
			_apagar()
			return


## --- La interfaz de los puentes (`tender` = apagar) ---

func tender(_desde: Vector3 = Vector3.INF) -> void:
	_apagar()


func tender_ya() -> void:
	_apagar(true)


func _apagar(sin_efectos: bool = false) -> void:
	if tendido:
		return
	tendido = true
	_t_apagado = 0.0
	_mat.albedo_color = COLOR_MOJADA
	_mat.roughness = 0.35
	_mat.emission_enabled = false
	_tenir_modelo(false)
	for l in _llamas:
		if is_instance_valid(l):
			(l as FuegoToy).morir()
	_llamas.clear()
	if not sin_efectos and is_inside_tree():
		for c in _centros:
			VfxReaccion3D.vapor(self, (c as Vector3) + Vector3(0.0, 0.3, 0.0), 1.2)
		Sfx.play(self, "congelar")
	completo.emit()


func _reavivar() -> void:
	tendido = false
	_t_apagado = 0.0
	_mat.albedo_color = COLOR_CHAMUSCADA
	_mat.roughness = 0.9
	_mat.emission_enabled = true
	_mat.emission = COLOR_BRASA * 0.35
	_tenir_modelo(true)
	for i in range(_centros.size()):
		var p: Vector3 = (_centros[i] as Vector3) - position
		p.y = 0.0
		for k in range(LLAMAS_POR_CASILLA):
			var lado: float = (float(k) - 0.5) * Terreno3D.casilla * 0.4
			_llamas.append(VfxReaccion3D.llama_vertical(self, p + Vector3(lado, 0.0, -lado * 0.5), RADIO_LLAMA, ALTO_LLAMA, 0.0))
	reavivado.emit()

## Una casilla del puente para el agua de un volumen (ver _montar): no tiene forma ni capa, solo reenvía el golpe al puente.
class Tramo extends Area3D:
	var puente: Object = null

	func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if puente != null and is_instance_valid(puente):
			puente.call("on_spell_hit", rune_data, direccion, hechizo)

	func spell_reacts(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return puente != null and is_instance_valid(puente) and bool(puente.call("spell_reacts", rune_data, direccion, hechizo))

	func carried_element() -> RuneData:
		return null

	func nivel_altura() -> int:
		return 0

	func punto_activacion() -> Vector3:
		return global_position
