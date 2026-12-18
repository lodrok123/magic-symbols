extends Node

class Vela extends Area3D:
	var aire := preload("res://mundo/aire_compartido.gd").new()
	var aparejo := preload("res://presentacion/vela_viento_3d.gd").new()

	func _ready() -> void:
		aparejo.position = Vector3(0,-0.66,-0.65)
		aparejo.scale = Vector3.ONE*0.82
		add_child(aparejo)

	func rumbo() -> Vector3:
		var b := get_parent() as Balsa3D
		if b.indice+1>=b.ruta.size():
			return Vector3.RIGHT
		var d := b.ruta[b.indice+1]-b.celda_actual()
		return Vector3(d.x,0,d.y).normalized()

	func push(dir: Vector3, fuerza: float) -> void:
		var normal := rumbo()
		aire.definir(dir.limit_length()*4.0)
		var empuje := aire.fuerza_vela(global_position,normal,Vector3.ZERO,1.0)
		# La incidencia frontal conserva la intensidad de la runa en la ruta guiada.
		(get_parent() as Balsa3D).soplar(empuje/(0.32*16.0), fuerza)

	func _process(_dt: float) -> void:
		var b := get_parent() as Balsa3D
		var n := rumbo()
		aparejo.rotation.y = atan2(-n.z,n.x)
		aparejo.ajustar(10.0*b.impulso.dot(Vector2(n.x,n.z))/b.vel,b.flota and not b.atracada)

var balsa: Balsa3D
var puzles: Puzle3D
var anterior: bool
var estado := Label.new()

func _ready() -> void:
	anterior = CoberturaVapor.activa
	CoberturaVapor.activa = true
	call_deferred("_montar")

func _exit_tree() -> void:
	CoberturaVapor.activa = anterior

func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "Embarcadero")
	balsa = puzles.pieza("balsa").nodo
	balsa.arrastre = 1.0
	balsa.sensible_al_hielo = true
	var vela := Vela.new()
	vela.collision_layer = 1 << 8
	vela.collision_mask = 0
	vela.monitoring = false
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(2, 1.8, 2)
	forma.shape = caja
	vela.add_child(forma)
	vela.position.y = 0.8
	balsa.add_child(vela)
	vela.add_to_group("reactivo3d")
	for enemigo in get_tree().get_nodes_in_group("combate3d"):
		if enemigo is Combate3D and enemigo.arquero:
			enemigo.fijo = true
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(estado)
	estado.set_anchors_preset(Control.PRESET_CENTER_TOP)
	estado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	estado.position.y = 18
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.add_theme_constant_override("outline_size", 6)

func _process(_delta: float) -> void:
	if not is_instance_valid(balsa):
		return
	var pista := "Agua a la tinaja para llenar el canal"
	if balsa.atracada:
		pista = "Balsa en el muelle · E junto al cofre"
	elif balsa.bloqueada_por_hielo:
		pista = "Canal helado · funde el hielo para continuar"
	elif balsa.varada:
		pista = "Balsa varada · falta agua en el siguiente tramo"
	elif balsa.flota:
		pista = "Viento a favor de la balsa · %d %% · %.2f u/s" % [balsa.progreso() * 100, balsa.velocidad_actual]
	estado.text = "EMBARCADERO   /   " + pista + "\nFuego al cuenco para ocultarte del arquero"
