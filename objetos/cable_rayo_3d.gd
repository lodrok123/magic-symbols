class_name CableRayo3D
extends Node3D
## CABLE DE DOS CONTACTOS (15/12/2026, RF08 de docs/PLAN_REACTIVIDAD_2026-12-14.md). Estructura para el rayo: Pablo pidió montarla aunque el rayo no entre en la demo.
## Une dos casillas SECAS que no se tocan. La corriente que llega a un contacto (porque toca agua electrificada u otro conductor) sale por el otro y sigue por lo que
## ese toque. No inventa otra búsqueda: los dos contactos entran en `Terreno3D.conductores` (como la pila mojada, `NexoRayo3D.poner_conductor`) y el cable declara el
## SALTO entre ellos en `Terreno3D.saltos_conduccion`, que lee la búsqueda de siempre (`EmisorRayo3D.agua_conectada`). Por eso vale igual para la fuente ambiental y para
## un hechizo de rayo.
##
## REGLAS DEL PLAN que se cumplen aquí o en el emisor:
##   · Dos contactos de un mismo pulso no duplican: la búsqueda mete cada casilla una vez y el emisor activa cada receptor una vez por pulso, aunque toque los dos contactos.
##   · Dos fuentes independientes conservan su duración: al apagarse una, el emisor no quita la corriente de las casillas que otra sigue electrificando.
##   · No se extiende al hielo: `Terreno3D.conduce` ya excluye el agua helada; el cable no cambia eso.
## CORTADO (`cortado=si`, acción `cortar` / `unir`): no hay salto ni contactos; los postes quedan, el hilo cuelga apagado. Señales `cambio(conduce)` y `pulso` (cada vez que
## empieza a pasar corriente). No se guarda: es una pieza del mapa; si un puzle lo corta para siempre, que lo marque con una flag y lo restaure con una regla, como las cuerdas.
##
## ASPECTO: dos postes con borne de cobre y un hilo tendido entre ellos (primitivas; no hay modelo: ver la tarjeta del tablero). Con corriente, el hilo y los bornes se
## encienden con el amarillo del rayo. Mapa: `; pieza <id> cable <x> <y> hasta=<x,y> [cortado=si]`.

signal cambio(conduce: bool)
signal pulso

const COLOR_COBRE: Color = Color(0.72, 0.42, 0.2)
const COLOR_HILO: Color = Color(0.2, 0.17, 0.15)
const COLOR_RAYO: Color = Color(1.0, 0.92, 0.4)
const ALTO_POSTE: float = 1.1
const TRAMOS: int = 8                   ## segmentos del hilo (una comba suave)
const COMBA: float = 0.35               ## u que baja el hilo en el centro

var a: Vector2i = Vector2i.ZERO
var b: Vector2i = Vector2i.ZERO
var celda: Vector2i = Vector2i.ZERO     ## = a (contrato de las piezas del mapa)
var conduce: bool = false               ## unido (true) o cortado (false)
var con_corriente: bool = false         ## ahora mismo pasa un pulso por él
var pulsos: int = 0                     ## veces que ha empezado a pasar corriente (las pruebas)
var _mat_hilo: StandardMaterial3D = null
var _mat_borne: StandardMaterial3D = null


func preparar(p_a: Vector2i, p_b: Vector2i, cortado: bool = false) -> void:
	a = p_a
	b = p_b
	celda = p_a
	position = Terreno3D.centro_de(a, Terreno3D.y_pies(a))
	_dibujar()
	_poner(not cortado, false)


func _exit_tree() -> void:
	_poner(false, false)


func unir() -> void:
	_poner(true, true)


func cortar() -> void:
	_poner(false, true)


func _poner(si: bool, avisar: bool) -> void:
	if si == conduce:
		return
	conduce = si
	NexoRayo3D.poner_conductor(a, si)
	NexoRayo3D.poner_conductor(b, si)
	_salto(a, b, si)
	_salto(b, a, si)
	if not si:
		con_corriente = false
		_pintar()
	if avisar:
		cambio.emit(si)


static func _salto(de: Vector2i, hacia: Vector2i, si: bool) -> void:
	var lista: Array = Terreno3D.saltos_conduccion.get(de, []) as Array
	lista.erase(hacia)
	if si:
		lista.append(hacia)
	if lista.is_empty():
		Terreno3D.saltos_conduccion.erase(de)
	else:
		Terreno3D.saltos_conduccion[de] = lista


func _process(_delta: float) -> void:
	var e: EstadosSuelo3D = Terreno3D.estados
	var ahora: bool = conduce and e != null and (e.tiene(a, EstadosSuelo3D.ELECTRIFICADA) or e.tiene(b, EstadosSuelo3D.ELECTRIFICADA))
	if ahora == con_corriente:
		return
	con_corriente = ahora
	if ahora:
		pulsos += 1
		pulso.emit()
	_pintar()


func _pintar() -> void:
	if _mat_hilo == null:
		return
	_mat_hilo.albedo_color = COLOR_RAYO if con_corriente else COLOR_HILO
	_mat_hilo.emission_enabled = con_corriente
	_mat_borne.emission_enabled = con_corriente


func _dibujar() -> void:
	_mat_hilo = StandardMaterial3D.new()
	_mat_hilo.albedo_color = COLOR_HILO
	_mat_hilo.emission = COLOR_RAYO
	_mat_hilo.emission_energy_multiplier = 2.5
	_mat_borne = StandardMaterial3D.new()
	_mat_borne.albedo_color = COLOR_COBRE
	_mat_borne.metallic = 0.7
	_mat_borne.roughness = 0.35
	_mat_borne.emission = COLOR_RAYO
	_mat_borne.emission_energy_multiplier = 1.5
	var pb: Vector3 = Terreno3D.centro_de(b, Terreno3D.y_pies(b)) - position
	for p in [Vector3.ZERO, pb]:
		var poste := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.07
		cil.bottom_radius = 0.1
		cil.height = ALTO_POSTE
		poste.mesh = cil
		var mp := StandardMaterial3D.new()
		mp.albedo_color = Color(0.36, 0.26, 0.18)
		poste.material_override = mp
		poste.position = p + Vector3(0, ALTO_POSTE * 0.5, 0)
		add_child(poste)
		var borne := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.14
		esf.height = 0.28
		borne.mesh = esf
		borne.material_override = _mat_borne
		borne.position = p + Vector3(0, ALTO_POSTE + 0.08, 0)
		add_child(borne)
	var alto := Vector3(0, ALTO_POSTE + 0.08, 0)
	var antes: Vector3 = alto
	for i in range(1, TRAMOS + 1):
		var f: float = float(i) / float(TRAMOS)
		var p: Vector3 = alto + pb * f - Vector3(0, COMBA * 4.0 * f * (1.0 - f), 0)
		var tramo := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.05, 0.05, antes.distance_to(p))
		tramo.mesh = caja
		tramo.material_override = _mat_hilo
		add_child(tramo)
		tramo.position = (antes + p) * 0.5
		if antes.distance_to(p) > 0.001:
			var d: Vector3 = (p - antes).normalized()
			tramo.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT), (antes + p) * 0.5)
		antes = p
