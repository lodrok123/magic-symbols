class_name NexoRayo3D
extends Area3D

## NEXO ELÉCTRICO (16/10, Juego; pedido de Pablo sobre Q7: «falta un elemento en medio que haga de nexo y restaure la conexión eléctrica»).
## Una PILA de piedra en una casilla seca entre dos aguas. Vacía, corta la corriente; MOJADA (un hechizo de agua), conduce durante
## `T_MOJADO` s y la fuente eléctrica (EmisorRayo3D) pasa por ella como si fuera agua: `Terreno3D.conductores`. El fuego la seca al
## momento; el tiempo, poco a poco. Señal `cambio(conduce)`.
## Por qué no es agua de la simulación: una casilla de suelo entre dos pozos recibiría el agua de los pozos y se llenaría sola; aquí
## el jugador tiene que PONER el agua, y se ve dónde (la pila) y cuánto le queda (el agua de la pila se encoge al secarse).

signal cambio(conduce: bool)

const T_MOJADO: float = 30.0
const RADIO: float = 0.55
const ALTO: float = 0.45
const COLOR_PIEDRA: Color = Color(0.5, 0.5, 0.52)
const COLOR_AGUA: Color = Color(0.3, 0.6, 1.0, 0.8)
const COLOR_RAYO: Color = Color(1.0, 0.92, 0.4)

var celda: Vector2i = Vector2i.ZERO
var mojado: float = 0.0                 ## s que le quedan de agua (0 = seca)
var conduce: bool = false
var _agua: MeshInstance3D = null
var _mat_agua: StandardMaterial3D = null
var _t_chispa: float = 0.0
var _feedback: Node3D


func preparar(p_celda: Vector2i) -> void:
	celda = p_celda
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(RADIO * 2.2, ALTO + 0.4, RADIO * 2.2)
	forma.shape = caja
	forma.position = Vector3(0.0, (ALTO + 0.4) * 0.5, 0.0)
	add_child(forma)
	_dibujar()
	_feedback = preload("res://presentacion/feedback_objeto_3d.gd").instalar(self,self)
	set_process(true)


## 13/12 (Pablo, revisión de reactivos: «Crear asset»): el nexo era un cilindro gris con dos cajas marrones. Su modelo ya existía y no se usaba: la PILA DE
## PIEDRA con dos bornes de cobre de PiezaPuzle3D (familia `pila`, láminas de Meshy «puzle_terrain»), hecha para esta pieza. El agua de dentro es la aprobada
## (`RecursosElementales.liquido`) y, cuando la fuente descarga por aquí, pasa a la lámina amarilla encendida de siempre. Sin modelos, las primitivas de antes.
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
var _pieza: PiezaPuzle3D = null
var _mat_liquido: ShaderMaterial = null
var _era_electrificada: bool = false

func _dibujar_pieza() -> bool:
	if not PiezaPuzle3D.usar_modelos:
		return false
	var p: PiezaPuzle3D = PiezaPuzle3D.crear("pila")
	if p == null:
		return false
	p.sonido = false                       # el sonido y el efecto del cambio son los del nexo (`nexo_cambia`, FeedbackObjeto3D)
	add_child(p)
	var agua: MeshInstance3D = p.find_child("agua", true, false) as MeshInstance3D
	if agua == null:
		p.queue_free()
		return false
	_pieza = p
	_agua = agua
	# La lámina, a la medida del hueco de la pila (no es redondo ni está centrado: un disco asomaba por la pared o dejaba rendija).
	var lamina: ArrayMesh = preload("res://presentacion/lamina_hueco.gd").malla(PiezaPuzle3D.malla_modelo("pila_piedra"), _agua.position.y)
	if lamina != null:
		_agua.mesh = lamina
	_mat_agua = StandardMaterial3D.new()
	_mat_agua.albedo_color = COLOR_RAYO
	_mat_agua.roughness = 0.1
	_mat_agua.emission_enabled = true
	_mat_agua.emission = COLOR_RAYO
	_mat_liquido = Recursos.liquido()
	_mat_liquido.set_shader_parameter("suavidad_contacto", 0.025)      # la cavidad mide centímetros (como los recipientes de MaterialPuzle3D)
	_agua.material_override = _mat_liquido
	_agua.visible = false
	return true


func _dibujar() -> void:
	if _dibujar_pieza():
		return
	var mp := StandardMaterial3D.new()
	mp.albedo_color = COLOR_PIEDRA
	mp.roughness = 0.9
	var pila := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = RADIO
	cil.bottom_radius = RADIO * 0.85
	cil.height = ALTO
	pila.mesh = cil
	pila.position = Vector3(0.0, ALTO * 0.5, 0.0)
	pila.material_override = mp
	add_child(pila)
	# Dos bornes de cobre a los lados (de este a oeste: por donde pasa la corriente).
	for lado in [-1.0, 1.0]:
		var borne := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.25, 0.5, 0.12)
		borne.mesh = b
		borne.position = Vector3(lado * (RADIO + 0.1), 0.25, 0.0)
		var mb := StandardMaterial3D.new()
		mb.albedo_color = Color(0.75, 0.5, 0.25)
		mb.metallic = 0.6
		borne.material_override = mb
		add_child(borne)
	_mat_agua = StandardMaterial3D.new()
	_mat_agua.albedo_color = COLOR_AGUA
	_mat_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_agua.roughness = 0.1
	_agua = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = RADIO * 0.85
	disco.bottom_radius = RADIO * 0.85
	disco.height = 0.06
	_agua.mesh = disco
	_agua.position = Vector3(0.0, ALTO + 0.006, 0.0)  # sobre la tapa de la primitiva; antes quedaba oculta dentro
	_agua.material_override = _mat_agua
	_agua.visible = false
	add_child(_agua)


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.riega(m):
		mojar()
	elif Materia.calienta(m):
		secar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.riega(m) or (Materia.calienta(m) and mojado > 0.0)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, ALTO, 0.0))


func mojar() -> void:
	mojado = T_MOJADO
	_poner(true)


func secar() -> void:
	mojado = 0.0
	_poner(false)


func _poner(si: bool) -> void:
	if _feedback != null: _feedback.estado(1.0 if si else 0.0)
	if _agua != null:
		_agua.visible = si
	if si == conduce:
		return
	conduce = si
	# 6/12 revisión SFX H09: un chasquido por transición real (el `return` de arriba descarta la conexión estable); la descarga, más grave.
	Sfx.play(self, "nexo_cambia", 1.0 if si else 0.8)
	poner_conductor(celda, si, self)
	cambio.emit(si)


func _exit_tree() -> void:
	if conduce:
		poner_conductor(celda, false, self)


## El registro conserva las fuentes activas por casilla. El id 0 admite altas antiguas.
static func poner_conductor(c: Vector2i, si: bool, fuente: Object = null) -> void:
	var id := fuente.get_instance_id() if fuente != null else 0
	var previo: Variant = Terreno3D.conductores.get(c, {})
	var fuentes: Dictionary = previo if previo is Dictionary else {0:true}
	if si:
		fuentes[id] = true
	else:
		fuentes.erase(id)
	if fuentes.is_empty():
		Terreno3D.conductores.erase(c)
	else:
		Terreno3D.conductores[c] = fuentes


func _process(delta: float) -> void:
	if mojado <= 0.0:
		return
	mojado -= delta
	if mojado <= 0.0:
		_poner(false)
		return
	if _agua != null:
		var f: float = clampf(mojado / T_MOJADO, 0.15, 1.0)        # el agua de la pila se encoge al secarse
		_agua.scale = Vector3(f, 1.0, f)
	# Si la fuente está descargando por aquí, los bornes chispean (amarillo); si no, el agua azul de siempre.
	_t_chispa -= delta
	if _t_chispa <= 0.0:
		_t_chispa = 0.15
		var electrificada: bool = false
		for em in get_tree().get_nodes_in_group("emisor_rayo"):
			if (em.get("electrificada") as Array).has(celda):
				electrificada = true
		if _pieza != null:
			if electrificada != _era_electrificada:
				_era_electrificada = electrificada
				_agua.material_override = _mat_agua if electrificada else _mat_liquido
		else:
			_mat_agua.albedo_color = COLOR_RAYO if electrificada else COLOR_AGUA
			_mat_agua.emission_enabled = electrificada
			_mat_agua.emission = COLOR_RAYO
		if _feedback != null: _feedback.estado(mojado/T_MOJADO,0,0,1.0 if electrificada else 0.0)
