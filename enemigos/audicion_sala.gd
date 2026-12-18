extends Node
## Un receptor por mapa. Las distancias de diseño se expresan en casillas.
signal emitido(tipo: String, origen: Vector3, oyentes: int)
signal aviso(origen: Vector3, ultima_vista: Vector3, receptores: int)

const GRUPO := &"audicion_sala"
const PASOS := {"paso_hierba": 0.8, "paso_tierra": 1.1, "paso_roca": 1.5, "paso_madera": 1.9}
var ambiente := 1.0


static func emitir(fuente: Node, tipo: String, origen: Vector3, radio: float) -> void:
	if is_instance_valid(fuente) and fuente.is_inside_tree():
		fuente.get_tree().call_group(GRUPO, &"recibir", fuente, tipo, origen, radio)


func _ready() -> void:
	add_to_group(GRUPO)
	var lanz := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanz != null and lanz.jugador is Jugador3D and get_parent().is_ancestor_of(lanz.jugador):
		lanz.jugador.pisada.connect(_paso)


func _paso(_lado: int, punto: Vector3, correr: bool, superficie: String) -> void:
	var radio := float(PASOS.get(superficie, 1.1))
	if superficie != "paso_madera" and Terreno3D.es_agua(Terreno3D.celda_de(punto)):
		radio = 2.2
	recibir(self, "paso", punto, radio * (1.8 if correr else 1.0))


func avisar(testigo: Combate3D, ultima_vista: Vector3) -> void:
	# El sonido sale del testigo, pero la búsqueda se dirige a la posición observada.
	var total := 0
	for g in get_tree().get_nodes_in_group("combate3d"):
		if g is Combate3D and g != testigo and _alcanza(g, testigo.position, 6.0):
			if g.recibir_aviso(ultima_vista):
				total += 1
	aviso.emit(testigo.position, ultima_vista, total)


func _alcanza(g: Combate3D, origen: Vector3, radio: float) -> bool:
	if not g.es_goblin or g.mundo != get_parent() or g.muerto:
		return false
	var alcance := radio * Terreno3D.casilla * ambiente
	var distancia := g.position.distance_to(origen)
	if distancia >= alcance:
		return false
	return distancia < alcance * _factor(g, origen)


func _factor(g: Combate3D, origen: Vector3) -> float:
	var tapado := not Terreno3D.linea_libre(g.position, origen) or (is_instance_valid(g.lanz) and g.lanz.muro_entre(g.position, origen))
	return 0.45 if tapado else 1.0


func recibir(fuente: Node, tipo: String, origen: Vector3, radio: float) -> void:
	if not get_parent().is_ancestor_of(fuente) or not origen.is_finite():
		return
	var alcance := radio * Terreno3D.casilla * ambiente
	var total := 0
	for n in get_tree().get_nodes_in_group("combate3d"):
		var g := n as Combate3D
		if g == null or not g.es_goblin or g.mundo != get_parent() or g.position.distance_to(origen) >= alcance:
			continue
		if g.oir_impacto(origen, alcance, _factor(g, origen)):
			total += 1
	emitido.emit(tipo, origen, total)
