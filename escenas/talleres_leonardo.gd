extends Node
## Se instala después del montaje del mapa. La placa invierte la marcha en cada extremo.
const HORNO := "fraga.tahona.harina"
const PRENSA := "fraga.secadero.lino"
const DESVIO := "fraga.secadero.desvio"
var carro: Vagoneta3D
var lino: Reactivo3D
var lumbre: Reactivo3D
var jugador: Jugador3D
var gota: Node3D
var t := 0.0

func montar(pz: Puzle3D, j: Jugador3D, agua: Node3D) -> void:
	jugador = j
	gota = agua
	carro = pz.nodo("tah_carro") as Vagoneta3D
	lino = pz.nodo("sec_lino") as Reactivo3D
	lumbre = pz.nodo("tah_lumbre") as Reactivo3D
	if not is_instance_valid(carro) or not is_instance_valid(lumbre):
		push_error("Tahona sin carro o sin lumbre")
		set_process(false)
		return
	if is_instance_valid(lino):
		lino.set_meta("secadero",true)
		lino.consumido.connect(_prensa)
	carro.paso_en_via.connect(_contacto)
	pz.nodo("tah_pedal").pulsado.connect(_marcha)
	if Flags.i().tiene(HORNO):
		lumbre.encender_llama()
	if Flags.i().tiene(PRENSA) and is_instance_valid(lino):
		lino.collision_layer = 0
		lino.consumido.emit(lino.celda)
		lino.queue_free()
	_actualizar()

func _marcha(_modo: String) -> void:
	if is_instance_valid(carro) and not carro.moviendo:
		var direccion := "e" if carro.celda.x == 73 else "o"
		var sale := carro.rodar(direccion)
		PlayLog.event("tahona_pedal",{"direccion":direccion,"sale":sale,"celda":str(carro.celda)})

func _contacto(c: Vector2i) -> void:
	for suelo in jugador.lanz.suelos_vivos():
		if (suelo as GlifoSuelo).contacto_de_rueda(carro,c):
			lumbre.encender_llama()
			_premiar(HORNO,"seta_asada","La tahona vuelve a arder · Setas asadas ×2")
			break

func _prensa(_c: Vector2i) -> void:
	_premiar(PRENSA,"resina","El torno ha soltado la tela · Resina ×2")

func _premiar(clave: String, objeto: String, texto: String) -> void:
	if Flags.i().tiene(clave):
		return
	Flags.i().poner(clave + "_pendiente",2)
	Flags.i().poner(clave)
	_entregar(clave,objeto,texto,true)
	PlayLog.event("taller_leonardo",{"resultado":clave,"desvio":Flags.i().tiene(DESVIO)})

func _entregar(clave: String, objeto: String, texto: String, inicial := false) -> void:
	var pendiente := int(Flags.i().valor(clave + "_pendiente",0))
	if pendiente <= 0:
		return
	var cantidad := Estado.i().agregar(objeto,pendiente)
	if cantidad > 0:
		Flags.i().poner(clave + "_pendiente",pendiente-cantidad if pendiente > cantidad else false)
	if is_instance_valid(jugador) and (cantidad > 0 or inicial):
		var aviso := texto.replace("×2","×" + str(cantidad)) if cantidad > 0 else "Mochila llena"
		if pendiente > cantidad:
			aviso += " · Reservado hasta que haya sitio"
		jugador.lanz.avisar(aviso,Color("ffe5a2"))

func _process(dt: float) -> void:
	t -= dt
	if t <= 0.0:
		t = 0.13
		_actualizar()

func _actualizar() -> void:
	_entregar(HORNO,"seta_asada","Setas asadas ×2")
	_entregar(PRENSA,"resina","Resina ×2")
	if is_instance_valid(lumbre) and lumbre.is_lit and not Flags.i().tiene(HORNO):
		lumbre.apagar_llama()
	var riega := not Flags.i().tiene(DESVIO) and not Flags.i().tiene(PRENSA)
	if is_instance_valid(gota):
		gota.visible = riega
		var carga := gota.get_node_or_null("../Lino") as Node3D
		if carga:
			carga.visible = not Flags.i().tiene(PRENSA)
	if riega and is_instance_valid(lino) and lino.estado == Reactivo3D.EstadoObj.SANO and not lino.esta_mojado():
		lino._mojar_lena()
