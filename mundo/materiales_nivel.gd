extends RefCounted
## Estado por id estable de pieza y nivel. Sirve tanto al archivo de partida
## como al viaje entre escenas y a la carga anterior al montaje de Puzle3D.
static var vivos: Array[WeakRef] = []

static func registrar(pieza: Node) -> void:
	for ref in vivos.duplicate():                    # las piezas de los niveles que se dejaron: solo se limpiaban al guardar o restaurar
		if ref.get_ref() == null: vivos.erase(ref)
	vivos.append(weakref(pieza))
	var nivel: Dictionary = Partida.mundo.get(pieza.nivel_material,{})
	var datos: Variant = nivel.get("materiales",{})
	if datos is Dictionary and datos.get(pieza.id_material) is Dictionary:
		pieza.desde_dic(datos[pieza.id_material])
	pieza.cambio.connect(actualizar.bind(pieza))
	actualizar(pieza)

static func actualizar(pieza: Node) -> void:
	var nivel: Dictionary = Partida.mundo.get(pieza.nivel_material,{}).duplicate(true)
	var materiales: Dictionary = nivel.get("materiales",{}).duplicate(true)
	materiales[pieza.id_material]=pieza.a_dic()
	nivel.materiales=materiales
	Partida.mundo[pieza.nivel_material]=nivel

static func guardar(nivel: String) -> Dictionary:
	var datos: Dictionary = Partida.mundo.get(nivel,{}).get("materiales",{}).duplicate(true)
	for ref in vivos.duplicate():
		var pieza: Node = ref.get_ref()
		if not is_instance_valid(pieza): vivos.erase(ref); continue
		if pieza.nivel_material==nivel and not pieza.is_queued_for_deletion(): datos[pieza.id_material]=pieza.a_dic()
	return datos

static func restaurar(nivel: String, datos: Variant) -> void:
	if not (datos is Dictionary): return
	var estado: Dictionary = Partida.mundo.get(nivel,{}).duplicate(true)
	estado.materiales=datos.duplicate(true)
	Partida.mundo[nivel]=estado
	for ref in vivos.duplicate():
		var pieza: Node = ref.get_ref()
		if not is_instance_valid(pieza): vivos.erase(ref); continue
		if pieza.nivel_material==nivel and datos.get(pieza.id_material) is Dictionary: pieza.desde_dic(datos[pieza.id_material])
