extends Node3D
## La Fraga comparte la partida normal. Los ingredientes de campo y las hojas viajan
## en Flags para no ocupar la rueda de combate ni los huecos de equipo de Mid.
const Arte = preload("res://escenas/fraga_arte.gd")
const RaposaFX = preload("res://arte/raposa/raposa.gd")
const B1 := "Bosque01Prototipo01"
const B2 := "BosqueProto02"
const B3 := "BosqueCabana"
const PASO := Vector2i(71,11)
## 22/12/2026 · LA VUELTA A LA MURALLA (hito 6): del puesto se vuelve de mañana, sin lluvia, con un guerrero goblin que estrena la guardia.
const HORA_MANANA: float = 7.0                 ## la hora a la que amanece la cueva (`canouro_desenlace.gd`): al volver sigue siendo esa mañana
const CASILLA_VUELTA := Vector2i(71,14)          ## la entrada `desde_puesto` del mapa: aquí se reaparece si se cae en la vuelta
const AVISO_GUARDIA_U: float = 6.0             ## u: a esta distancia del guerrero se recuerda, una vez, la tecla de la guardia
const GOBLIN_VUELTA := "fr_vuelta_goblin"      ## pieza del mapa (BosqueProto02.txt); solo se queda si se tiene el Brazalete y no se ha derrotado ya
const Ritual = preload("res://escenas/ritual_biosbardo.gd")
var salida_puesto: SalidaNivel3D
var en_ritual := false
const PE := "fraga.muralla.peaje"
const RIMA := "Eu son Leonardo, ti es biosbardo. Biosbardo, vinte pró saco, ca eu che agardo, e son Leonardo."
const PLANTAS := {
	"cantarela":["Cantarela","Entre las raíces de robles y castaños."],
	"menta":["Menta","En la ribera. El obrador combina sus hojas con sabugueiro."],
	"sabugueiro":["Sabugueiro","Junto al agua. El horno permite preparar las bayas."],
	"poliporo":["Políporo azufrado","Crece sobre madera muerta. Muy raro."],
	"anemona":["Anémona del bosque","Flor de sombra. Tóxica."],
	"amanita":["Amanita mortal","Bajo las copas del robledal. Venenosa."]
}
const CAZA := {"carne":1,"vino":1,"cebolla":2,"zanahoria":2,"ajo":4,"castana":3}
const RAPS := {"boca":[B1,31,83,"Boca de Terra Fina"],"laxe":[B1,14,32,"Laxe del laberinto"],"vado":[B2,47,34,"Vado del río"]}
const MAPA1 := [
	["boca",31,83,"raposa","Raposa de Aire"],["laxe",14,32,"raposa","Raposa de la Laxe"],
	["cementerio",26,87,"cartel","Camposanto"],["cantarela",28,80,"cantarela","Cantarela"],
	["menta",21,70,"menta","Menta"],["sabugueiro",21,72,"sabugueiro","Sabugueiro"],
	["caixa1",30,67,"caixa","Caixa de alivio"],["campamento",33,64,"cartel","Nota de caza"],
	["refugio",31,53,"caixa","Provisiones del refugio"],["poliporo",30,42,"poliporo","Políporo azufrado"],
	["taller",8,59,"horno","Obrador de piedra"],["viajero",12,61,"viajero","Mouro Viajero"],
	["raiz",17,60,"raiz","Mojón de Edrinios"],["anemona",16,54,"anemona","Anémona"],
	["amanita",20,53,"amanita","Amanita"],["mochila",15,40,"rastro","Mochila abierta"],
	["pista",31,7,"rastro","Huellas profundas"]]
const MAPA2 := [
	["buscar",8,28,"cartel","Rastros en el barro"],["vado",46,35,"raposa","Raposa del vado"],
	["caixa2",37,53,"caixa","Caixa del apostadero"],["molino",57,71,"horno","Horno del muíño"],
	["caza",11,35,"rastro","Rastro de vakamulo"],["poste",79,14,"cartel","Senda del puesto"],
	["mano",71,12,"mano","La mano roja"],["guardias",82,6,"tipi","Tipi y Collo"]]
@onready var mundo: Node3D = get_parent()
@onready var pz: Node = mundo.get_node("Puzles")
var j: Jugador3D
var nivel: String
var objetos := {}
var cerca := ""
var listo := false
var capa: CanvasLayer
var pista: Label
var aviso: Label
const Conversacion = preload("res://arte/porton_fraga/conversacion.gd")
var conversacion: Conversacion
var panel: PanelContainer
var opciones: VBoxContainer
var t_aviso := 0.0
var t_clima := 0.0
var t_mirada := 0.0
var decision := false
var raton := Input.MOUSE_MODE_VISIBLE
var huella: Node3D
var tiempo_huella := 0.0
var ancla_esclusa: Node3D
var proteccion: Node3D
var cuenta_rocas := 0.0
var lluvia: GPUParticles3D
var t_paso := 0.0
var manana := false                            ## 22/12/2026: el Bosque 02 en la vuelta del puesto (Canouro vencido): de día y sin lluvia
var goblin_vuelta: Combate3D
var guardia_dicha := false

func _ready() -> void:
	nivel = mundo.get("nivel")
	mundo.set("_hud_oculto", true)
	_ui()

func _p(x: int,y: int) -> Vector3:
	var cel := Vector2i(x,y)
	return Terreno3D.centro_de(cel,Terreno3D.y_pies(cel))

func _marca(x: int,y: int,tipo: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = _p(x,y)
	if tipo == "raposa":
		# En Boca y Laxe se reaparece en el centro de la casilla.
		if nivel == B1:
			n.position.z -= 1.0
		RaposaFX.vigilia(n)
	else:
		Arte.montar(n,tipo)
	return n

func _iniciar() -> void:
	listo = true
	var ruinas := preload("res://escenas/ruinas_fraga.gd").new()
	ruinas.name = "RuinasFraga"
	add_child(ruinas)
	ruinas.montar(nivel)
	if nivel == "PuestoLeonardo":
		var talleres := preload("res://escenas/talleres_leonardo.gd").new()
		talleres.name = "Talleres"
		add_child(talleres)
		talleres.montar(pz,j,ruinas.get_node_or_null("Riego") as Node3D)
	j.set_meta("fraga_pan",_ofrecer_pan)
	# 24/12: la marca del alero es de la casilla del Bosque 03 viejo; este guion también cuelga del puesto, donde no hay marcas.
	for fila in (MAPA1 if nivel == B1 else MAPA2 if nivel == B2 else [["refugio3",8,35,"rastro","Examinar el puesto"]] if nivel == B3 else []):
		var n := _marca(fila[1],fila[2],fila[3])
		objetos[fila[0]] = [n,fila[4]]
		if fila[3] == "caixa" and _tiene("caixa",fila[0]):
			(n.get_node("Raro/Cofre3D") as Cofre3D).abrir_ya()
		if PLANTAS.has(fila[0]) and _tiene("herbario",fila[0]):
			n.visible = false
	if nivel == B1:
		if HiloDemo.acaba_en(HiloDemo.FIN_FRAGA):
			var paso := pz.nodo("a_salida_2") as SalidaNivel3D
			if paso != null:
				paso.requisito = _secretos_de_salida
		huella = Node3D.new()
		add_child(huella)
		Arte.parte(huella,"bola",Vector3(0,0,.11),Vector3(.50,.055,.38),"8bcddb",.55)
		for i in [-1.5,-.5,.5,1.5]:
			Arte.parte(huella,"bola",Vector3(i*.18,0,-.29+absf(i)*.089),Vector3(.145,.055,.19),"c2eef9",.71).rotation.y = -i*.23
		huella.hide()
		for x in [16,19,22,24]:
			for y in [82,86]:
				_marca(x,y,"lapida")
		if not _tiene("viaje","inicio"):
			CicloDia3D.HORA = 21.5
			_poner("viaje","inicio")
			_sumar("pan",1)
			Estado.i().agregar("cebo_miel")
			_rezar("boca",false)
			_decir("FRAGA DE CAILIAG   ·   El Sotobosque\nDeus te leve a porto salvo.   •   Pan bendito +1   •   H · Cuaderno",7)
	elif nivel == B2:
		FinDemo.sustituir_salida(pz.nodo("a_salida_2"), HiloDemo.FIN_FRAGA)
		_marca(83,7,"collo")
		proteccion = Node3D.new()
		add_child(proteccion)
		proteccion.position = _p(82,7)
		for i in range(-2,4):
			Arte.parte(proteccion,"bola",Vector3(i*.88,.63,0),Vector3(1.3,1.8+.28*(i%2),1.2),"6f776a")
		proteccion.hide()
		var lanz := get_tree().get_first_node_in_group("spellcaster")
		if lanz != null:
			lanz.connect("lanzado",_defensa)
		if Flags.i().tiene(PE) and not _tiene("muralla","regreso"):
			_peaje()
		if Flags.i().tiene("bosqueproto02.jefe1.cofre"):
			_poner("caza","acorazado")
		for id in ["fr_caza","fr_caza_este"]:
			var v: Node = pz.nodo(id)
			if v != null:
				v.connect("derrotado",_carne)
		_decir("FRAGA DE CAILIAG   ·   Camino de Monte Sumicio\nBusca el cofre del claro de entrada.   •   H · Cuaderno",5)
		if _tiene("puesto","abierto"):
			Ritual.restos(objetos["mano"][0])
			_abrir_paso()
			_decir("La valla sigue abierta. El saco está vacío.")
		else:
			Terreno3D.bloquear_celda_completa(PASO)
			if Flags.i().tiene(PE):
				_decir("Lleva el saco a la mano roja, al oeste del portón.")
		var puerta: Node = pz.nodo("cat1_porton")
		if puerta != null and Flags.i().tiene("bosqueproto02.cat1.lugar.porton"):
			_poner("muralla","permiso")
		_vuelta_a_la_muralla()
	elif nivel == B3:
		if _tiene("puesto","abierto"):
			pz.nodo("a_salida_1").destino = "BosqueProto02:desde_puesto"
		var mi := Misiones.i()
		if not mi.existe("fraga_refugio"):
			mi.definir({"id":"fraga_refugio","titulo":"El puesto abandonado","tipo":"principal","texto":"La humedad cala hasta los huesos.","objetivos":["Busca refugio junto a la torre del guardabosques, al noroeste."]})
			mi.activar("fraga_refugio")
		if mi.estado("fraga_refugio") != "completa":
			mi.seguir("fraga_refugio")
			mi.fijar_punto("fraga_refugio",_p(8,35))
			_decir("BOSQUE 03   ·   El puesto abandonado\nLa humedad cala hasta los huesos. Busca la torre al noroeste.",8)
	for id in RAPS:
		if RAPS[id][0] == nivel and _tiene("raposa",id):
			var r: Array = RAPS[id]
			j.puntos_inicio = _p(r[1],r[2])
			if String(Flags.i().valor("fraga.viaje.ultima","")) == id:
				break
	# 22/12/2026: en la vuelta se reaparece en la valla del puesto. La Raposa del vado (arriba) mandaba al otro lado del río a quien cayera ante el guerrero.
	if manana and not Flags.i().tiene(HiloDemo.F_PERMISO):
		j.puntos_inicio = _p(CASILLA_VUELTA.x,CASILLA_VUELTA.y)
	# 22/12/2026: por la mañana de la vuelta no llueve.
	if not manana:
		_llover()

## 22/12/2026 · LA VUELTA A LA MURALLA (hito 6, primera mitad). Se llega aquí desde el puesto (`desde_puesto`, casilla 71,14) con el Canouro vencido.
## Todo se decide con las flags del hilo (`HiloDemo`), así que sirve igual si se carga una partida guardada en este nivel.
func _vuelta_a_la_muralla() -> void:
	var f: Flags = Flags.i()
	# Misiones y flecha del hilo (grimorio → guardias → portón): este nivel no las sincronizaba. Como en `canouro_ruta.gd`: un nodo colgado de la maqueta.
	if mundo.get_node_or_null("HiloDemoNivel") == null:
		var hilo: Node = preload("res://escenas/hilo_demo_nivel.gd").new()
		hilo.name = "HiloDemoNivel"
		mundo.add_child(hilo)
	# De mañana y sin lluvia: la cueva amanece a las 7 y esa mañana sigue al volver (la hora es estática y viaja en la partida, pero una carga puede traer otra).
	manana = f.tiene(HiloDemo.F_VENCIDO)
	if manana and CicloDia3D.es_noche():
		CicloDia3D.HORA = HORA_MANANA
	# El portón no tiene llave, tiene dos guardias: sin permiso se calla (al rozarlo decía «Hace falta una llave» y mandaba a buscar una que no existe).
	# Con el permiso puesto y la hoja cerrada (se cerró el juego entre medias) se abre sola.
	var puerta: Node = pz.nodo("cat1_porton")
	if puerta != null and not puerta.abierta:
		if f.tiene(HiloDemo.F_PERMISO):
			puerta.abrir_con_llave()
		else:
			puerta.set_process(false)
			puerta.set_process_unhandled_input(false)
	# El guerrero de la vuelta: el primer golpe que se puede parar con la guardia, que solo se tiene con el Brazalete. Sin él (o si ya cayó) no sale.
	goblin_vuelta = pz.nodo(GOBLIN_VUELTA) as Combate3D
	if goblin_vuelta != null and (not f.tiene(HiloDemo.F_BRAZALETE) or _tiene("vuelta","goblin")):
		goblin_vuelta.retirar()
		goblin_vuelta = null
	# 30/12: es una pieza `goblin`, pero de combate (no de puzle): lleva escudo como los demás guerreros.
	if goblin_vuelta != null:
		Escudo3D.de_serie(goblin_vuelta)
	if manana and f.tiene(HiloDemo.F_GRIMORIO) and not f.tiene(HiloDemo.F_PERMISO):
		_decir("La Fraga amanece en silencio.\nTipi y Collo siguen en la muralla, al nordeste.",7)

func _poner(grupo: String,id: String,valor: Variant = true) -> void:
	Flags.i().poner("fraga."+grupo+"."+id,valor)

func _tiene(grupo: String,id: String) -> bool:
	return Flags.i().tiene("fraga."+grupo+"."+id)

func _n(id: String) -> int:
	return int(Flags.i().valor("fraga.bolsa."+id,0))

func _sumar(id: String,cantidad: int) -> void:
	_poner("bolsa",id,maxi(0,_n(id)+cantidad))

func _carne() -> void:
	_sumar("carne",1)
	_decir("Carne de vakamulo +1   ·   Busca el horno junto al muíño.")

func _rezar(id: String,manual := true) -> void:
	var r: Array = RAPS[id]
	j.puntos_inicio = _p(r[1],r[2])
	_poner("raposa",id)
	_poner("viaje","ultima",id)
	if DisplayServer.get_name() == "headless" and not Partida.AUTOGUARDADO_EN_HEADLESS:
		return
	var slot := int(Flags.i().valor("fraga.archivo."+id,0))
	if slot == 0:
		slot = 101
		while Partida.existe(slot):
			slot += 1
		_poner("archivo",id,slot)
	var extra := Partida.extra_de(mundo,j,Vector2i(r[1],r[2]))
	extra["posicion"] = j.puntos_inicio
	if not Partida.guardar(slot,extra):
		_decir("La Raposa no ha podido guardar la partida. Vuelve a rezar.")
		return
	if objetos.has(id):
		var fx := RaposaFX.confirmar(objetos[id][0])
		if manual:
			j.mirar_hacia(objetos[id][0].global_position-j.global_position)
			RaposaFX.gesto(j,fx,false)
	Partida.autoguardar(get_tree(),"raposa",extra)
	if manual:
		_decir("Deus te leve a porto salvo.   ·   "+String(r[3])+"   ·   Guardado")

func _cargar(id: String) -> void:
	var slot := int(Flags.i().valor("fraga.archivo."+id,0))
	if slot < 101 or Partida.leer(slot).is_empty():
		_decir("No se encontró el guardado.")
		return
	_cerrar()
	if Niveles.en_curso or Niveles.entrando:
		return
	Partida.nueva()
	Partida.preparar_carga(slot)
	# 22/12/2026: con el fundido y el cartel «Cargando…». `congelar` para este nivel y a la jugadora en el acto: con la partida ya a cero, unas décimas más vivo volvía a rezar y a escribir flags.
	Niveles.entrar(get_tree(),Niveles.escena_de(RAPS[id][0]),true)

func _ofrecer_pan() -> bool:
	if decision:
		return true
	if _n("pan") < 1:
		return false
	decision = true
	_abrir("La Raposa de Aire","El pan bendito te permite seguir aquí con un hilo de vida.")
	_boton("Comer pan bendito",_salvar.bind(true))
	_boton("Aceptar la derrota",_salvar.bind(false))
	return true

func _salvar(comer: bool) -> void:
	decision = false
	_cerrar()
	if not comer or _n("pan") <= 0:
		j._muerte_definitiva()
		return
	_sumar("pan",-1)
	j.vida = maxf(1,Estado.i().vida_max*.12)
	j._t_inv = 2.0
	j.vida_cambiada.emit(j.vida,Estado.i().vida_max)
	Partida.autoguardar(get_tree(),"pan_bendito")
	var altura := j.pj.alto_modelo() * j.pj.scale.y if is_instance_valid(j.pj) else 1.0
	var fx := RaposaFX.renacer(j,altura)
	RaposaFX.gesto(j,fx,true)
	_decir("El pan bendito te ha devuelto el aliento.")

func _receta(plato: String) -> bool:
	var req := CAZA if plato == "estofado" else {"menta":1,"sabugueiro":1}
	for id in req:
		if _n(id) < int(req[id]):
			return false
	for id in req:
		_sumar(id,-int(req[id]))
	if plato == "estofado":
		j.aguante = j.AGUANTE_MAX
		j.aguante_cambio.emit(j.aguante,false)
	else:
		_poner("viaje","proteccion",180)
	return true

func _cocinar(plato: String) -> void:
	_cerrar()
	if not _receta(plato):
		_decir("Faltan ingredientes. Consulta el cuaderno con H.")
	else:
		_decir("Estofado de caza   ·   Aguante completo" if plato=="estofado" else "Elixir de tranquilidad   ·   Protección durante tres minutos")

func _caixa(id: String) -> void:
	if _tiene("caixa",id):
		_decir("Ya has recogido las provisiones.")
		return
	if objetos.has(id):
		var raro := (objetos[id][0] as Node).get_node_or_null("Raro/Cofre3D") as Cofre3D
		if raro != null:
			raro.abrir()
	_poner("caixa",id)
	var alimentos := {"vino":1,"cebolla":2,"zanahoria":2} if id in ["caixa1","caixa2"] else {"ajo":4,"castana":3}
	for k in alimentos:
		_sumar(k,alimentos[k])
	_decir("Vino tinto, dos cebollas y dos zanahorias." if alimentos.has("vino") else "Cuatro ajos y tres castañas. Has anotado el estofado de caza.")

func _peaje() -> void:
	_poner("muralla","peaje")
	_poner("bolsa","saco",1)
	var mi := Misiones.i()
	if not mi.existe("fraga_biosbardo"):
		mi.definir({"id":"fraga_biosbardo","titulo":"El peaje del Biosbardo","tipo":"principal","origen":"Tipi y Collo","texto":RIMA,"objetivos":["Coloca el saco de noche y recita ante la mano roja, al oeste del portón."]})
		mi.activar("fraga_biosbardo")
		mi.seguir("fraga_biosbardo")
	if not _tiene("muralla","regreso"):
		mi.fijar_punto("fraga_biosbardo",_p(71,13))

func _usar(id: String) -> void:
	if PLANTAS.has(id):
		if _tiene("herbario",id):
			return
		_poner("herbario",id)
		_sumar(id,1)
		objetos[id][0].visible = false
		_decir(PLANTAS[id][0]+"   ·   "+PLANTAS[id][1]+"   [H]")
		return
	if RAPS.has(id):
		_rezar(id)
		return
	match id:
		"cementerio": _decir("Camposanto   ·   Evita su mirada. Lanza el cebo de miel y retírate.")
		"caixa1","caixa2","refugio": _caixa(id)
		"campamento": _decir("«Otra vez han puesto armaduras a los vakamulos. Casi perdemos a Bieito.»")
		"viajero": _decir("Mouro Viajero   ·   La runa de la piedra revela la tinta.\nHace tiempo que nadie responde en el puesto del norte.",7)
		"raiz":
			j.tinta.rellenar_barra()
			_decir("Kenaz   ·   Las raíces de Giamonios traen tinta de fuego. Tinta recuperada.")
		"molino","taller":
			if id == "molino" and not _tiene("caixa","molino"):
				_caixa("molino")
			_abrir("Magia Verde","Elixir de tranquilidad   ·   Menta y sabugueiro de la ribera.\nEstofado   ·   Carne, vino, 2 cebollas, 2 zanahorias, 4 ajos y 3 castañas.")
			_boton("Preparar y beber el elixir",_cocinar.bind("elixir"))
			_boton("Cocinar y comer el estofado",_cocinar.bind("estofado"))
			_boton("Salir",_cerrar)
		"mochila": _decir("Una mochila abierta. Hay pequeñas pisadas alrededor. Rateiros.")
		"pista","buscar","caza": _decir("Surcos de colmillos y astillas de armadura.\nEsquiva la carga del vakamulo o detenla con Muro.")
		"poste": _decir("Oeste · Puesto del guardabosques     /     Norte · Monte Sumicio")
		"refugio3":
			Misiones.i().objetivo_hecho("fraga_refugio",0)
			_decir("Bajo el alero se oye la lluvia. No hay humo en la chimenea. Nadie responde.",6)
		"guardias":
			var abierto := _tiene("puesto","abierto")
			# 22/12/2026 (hilo de la demo): con el permiso ya dado no hay nada que hablar; con el grimorio, tercer estado de la conversación.
			if abierto and Flags.i().tiene(HiloDemo.F_PERMISO):
				_decir("Tipi   —   La Maestre está en la Torre Verde. No la hagas esperar.",6)
				return
			var grimorio: bool = abierto and Flags.i().tiene(HiloDemo.F_GRIMORIO)
			if not abierto:
				_peaje()
			raton = Input.mouse_mode
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().paused = true
			conversacion = Conversacion.new()
			add_child(conversacion)
			conversacion.salir.connect(_tras_grimorio if grimorio else _cerrar)
			conversacion.iniciar(self,abierto,RIMA,grimorio)
		"mano":
			if salida_puesto:
				salida_puesto.usar()
			elif not Flags.i().tiene(PE) or _n("saco") < 1:
				_decir("Algo golpea los tablones desde dentro. Pregunta a los guardias del portón, al nordeste.",6)
			else:
				_abrir("La mano roja","Mid deja de oír a los pájaros. Recuerda las palabras de Tipi y Collo.\n\n"+RIMA)
				_boton("Colocar el saco y recitar" if CicloDia3D.es_noche() else "Esperar al anochecer y colocar el saco",_ritual)
				_boton("Volver más tarde",_cerrar)

## 22/12/2026 · Mid ha enseñado el grimorio (la conversación acabó o se salió con Escape: mostrarlo no se deshace): permiso y portón abierto delante de quien juega.
## La flag se pone ANTES de abrir y de guardar: si se cierra el juego a medias, no se pierde y basta volver a hablar o tocar el portón.
func _tras_grimorio() -> void:
	_cerrar()
	if Flags.i().tiene(HiloDemo.F_PERMISO):
		return
	Flags.i().poner(HiloDemo.F_PERMISO)
	var puerta: Node = pz.nodo("cat1_porton")
	if puerta != null and not puerta.abierta:
		puerta.abrir_con_llave()
	HiloDemo.sincronizar(nivel)
	_decir("El portón de Monte Sumicio está abierto.\nLleva el grimorio a la Maestre Marimanta.",6)
	Partida.autoguardar(get_tree(),"muralla_abierta")

func _abrir_paso() -> void:
	Terreno3D.liberar_celda(PASO)
	objetos["mano"][1] = "Entrar en el puesto del guardabosques"
	salida_puesto = SalidaNivel3D.new()
	salida_puesto.name = HiloDemo.SALIDA_PUESTO
	# 22/12/2026 (hilo de la demo): el puesto es su propio nivel (PuestoLeonardo), no el Bosque 03 (BosqueCabana, que sigue existiendo).
	salida_puesto.preparar([PASO],HiloDemo.N_PUESTO+":"+HiloDemo.ENTRADA_DESDE_FRAGA,"pisar",false,mundo)
	add_child(salida_puesto)

func _ritual() -> void:
	if en_ritual or salida_puesto or _n("saco") < 1 or not Flags.i().tiene(PE): return
	en_ritual = true
	panel.hide()
	aviso.text = ""
	pista.text = ""
	await Ritual.representar(objetos["mano"][0],mundo,pista,RIMA)
	_poner("muralla","regreso")
	_poner("puesto","abierto")
	_poner("bolsa","saco",0)
	if Misiones.i().estado("fraga_biosbardo") == "activa":
		Misiones.i().objetivo_hecho("fraga_biosbardo",0)
	_abrir_paso()
	en_ritual = false
	_cerrar()
	_decir("El saco está vacío. Los tablones han saltado hacia fuera.\nCruza la brecha para entrar en el puesto.",7)
	Partida.autoguardar(get_tree(),"puesto_abierto")

func _ui() -> void:
	capa = CanvasLayer.new()
	capa.layer = 56
	add_child(capa)
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	# Los mensajes del mundo quedan bajo la Bolsa (capa 30), el diálogo conserva su prioridad.
	var mensajes := CanvasLayer.new()
	mensajes.layer = 29
	add_child(mensajes)
	for alto in [.115,.78]:
		var l := Label.new()
		mensajes.add_child(l)
		l.anchor_left = .05
		l.anchor_right = .95
		l.anchor_top = alto
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size",19)
		l.add_theme_constant_override("outline_size",6)
		l.add_theme_color_override("font_outline_color",Color("14251e"))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if alto < .5: aviso = l
		else: pista = l
	var centro := CenterContainer.new()
	capa.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = PanelContainer.new()
	centro.add_child(panel)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("122d27f9")
	estilo.set_content_margin_all(24)
	estilo.set_corner_radius_all(9)
	panel.add_theme_stylebox_override("panel",estilo)
	opciones = VBoxContainer.new()
	opciones.add_theme_constant_override("separation",10)
	panel.add_child(opciones)
	panel.hide()

func _abrir(titulo: String,texto: String) -> void:
	for nodo in opciones.get_children():
		opciones.remove_child(nodo)
		nodo.queue_free()
	for s in [titulo,texto]:
		var l := Label.new()
		l.custom_minimum_size.x = minf(544,get_viewport().get_visible_rect().size.x-70)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size",23 if s==titulo else 16)
		l.add_theme_color_override("font_color",Color("ffcf83") if s==titulo else Color("f5efda"))
		l.text = s
		opciones.add_child(l)
	if not panel.visible:
		raton = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.show()
	get_tree().paused = true

func _boton(texto: String,cb: Callable) -> void:
	var boton := Button.new()
	boton.text = texto
	boton.pressed.connect(cb)
	opciones.add_child(boton)
	if opciones.get_child_count()==3:
		boton.grab_focus()

func _cerrar() -> void:
	if is_instance_valid(conversacion):
		conversacion.terminar()
		conversacion = null
	panel.hide()
	Input.mouse_mode = raton
	get_tree().paused = false

func _decir(texto: String,duracion := 4.5) -> void:
	aviso.text = texto
	t_aviso = duracion

func _diario() -> void:
	var texto := "Pan bendito ×%d    ·    Saco ×%d    ·    Protección %d s\n" % [_n("pan"),_n("saco"),int(Flags.i().valor("fraga.viaje.proteccion",0))]
	for id in PLANTAS:
		if _tiene("herbario",id):
			texto += "\n%s ×%d   ·   %s" % [PLANTAS[id][0],_n(id),PLANTAS[id][1]]
	texto += "\n\nEstofado de caza   ·   Reservas / receta\n"
	for k in CAZA:
		texto += "%s %d/%d   " % [String(k).replace("castana","castaña"),_n(k),CAZA[k]]
	if Flags.i().tiene(PE):
		texto += "\n\n"+RIMA
	_abrir("Cuaderno de la Fraga",texto)
	for id in RAPS:
		if _tiene("archivo",id):
			_boton("REZAR   ·   "+String(RAPS[id][3]),_confirmar.bind(id))
	_boton("Cerrar",_cerrar)

func _confirmar(id: String) -> void:
	_abrir("Rezar en "+String(RAPS[id][3]),"Se recuperará la partida de ese momento. Perderás el progreso posterior sin guardar.")
	_boton("Volver al cuaderno",_diario)
	_boton("Recuperar partida",_cargar.bind(id))

func _input(e: InputEvent) -> void:
	if not listo or get_tree().paused or Niveles.en_curso or j.muerto:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_H and not e.ctrl_pressed:
		get_viewport().set_input_as_handled()
		_diario()
	elif cerca!="" and e.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		_usar(cerca)

func _llover() -> void:
	lluvia = GPUParticles3D.new()
	lluvia.amount = 420
	lluvia.lifetime = 1.15
	lluvia.visibility_aabb = AABB(Vector3(-16,-19,-16),Vector3(32,23,32))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(12,.2,12)
	mat.direction = Vector3(.1,-1,0)
	mat.spread = 3
	mat.gravity = Vector3(0,-5,0)
	mat.initial_velocity_min = 11
	mat.initial_velocity_max = 14
	lluvia.process_material = mat
	var gota := BoxMesh.new()
	gota.size = Vector3(.017,.34,.017)
	var agua := StandardMaterial3D.new()
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.albedo_color = Color(.76,.88,1,.43)
	agua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gota.material = agua
	lluvia.draw_pass_1 = gota
	add_child(lluvia)

func _ambiente(dt: float,cel: Vector2i) -> void:
	var bajo_techo := cerca in ["taller","refugio","molino","refugio3"]
	var intensa := not manana and (nivel==B3 or nivel==B1 and cel.y<67 and cel.y>=49 or nivel==B2 and cel.y>=40)
	if lluvia:
		lluvia.position = j.position + Vector3.UP*12
		lluvia.emitting = not bajo_techo
		lluvia.amount_ratio = 1.0 if intensa else .27
	t_clima += dt
	if t_clima>=1.0:
		t_clima -= 1.0
		var queda := int(Flags.i().valor("fraga.viaje.proteccion",0))
		if queda>0: _poner("viaje","proteccion",queda-1)
		if intensa and not bajo_techo and queda==0:
			if nivel != B3 and not j.has_meta("fraga_frio"): _decir("Lluvia intensa   ·   El aguante tarda más en volver. Busca el horno.")
			j.set_meta("fraga_frio",true)
		elif j.has_meta("fraga_frio"):
			j.remove_meta("fraga_frio")
	if nivel==B1:
		tiempo_huella -= dt
		var garduno := pz.nodo("enemigo_m4") as Combate3D
		if is_instance_valid(garduno) and not garduno.muerto and is_instance_valid(garduno.pj) and garduno.pj.position.distance_to(j.position)<16.0:
			if tiempo_huella<=0:
				huella.position = garduno.pj.position+Vector3.UP*.09
				huella.rotation.y = garduno.pj.rotation.y
				tiempo_huella = .68
			huella.visible = tiempo_huella>.29
		else:
			huella.hide()
		var lobo := pz.nodo("fr_loberno") as Combate3D
		if is_instance_valid(lobo) and not lobo.muerto and is_instance_valid(lobo.pj):
			lobo.quieto = cel.x>26 or cel.y<80
			if lobo.pj.position.x>_p(25,86).x:
				lobo.pj.position = _p(20,84)
			var dir := lobo.pj.position-j.position
			if not lobo.quieto and lobo.cebo_t<=0 and dir.length()<11 and dir.normalized().dot(j.mirada())>.65:
				if t_mirada==0: _decir("¡Aparta la mirada del loberno!",1.2)
				t_mirada+=dt
				if t_mirada>1.3:
					j.aplicar_estado("rayo",1.3)
					t_mirada = -4
			elif t_mirada>=0:
				t_mirada = 0
	elif nivel == B2:
		if cuenta_rocas>0:
			cuenta_rocas -= dt
			proteccion.visible = cuenta_rocas>0
		# 22/12/2026: el guerrero de la vuelta, una vez derrotado, no vuelve a salir (como el vakamulo acorazado).
		if goblin_vuelta != null and (not is_instance_valid(goblin_vuelta) or goblin_vuelta.muerto):
			_poner("vuelta","goblin")
			goblin_vuelta = null
		# La tecla se enseñó en la cueva, sin peligro; aquí se recuerda una vez, cuando va a hacer falta.
		elif goblin_vuelta != null and not guardia_dicha and is_instance_valid(goblin_vuelta.pj) and goblin_vuelta.pj.position.distance_to(j.position)<AVISO_GUARDIA_U:
			guardia_dicha = true
			j.lanz.avisar("Guardia: mantén %s" % Controles.texto_teclas("guardia").get_slice(" / ",0),Color(.75,.9,1))
		if Flags.i().tiene("global.biosbardo.nota") and not _tiene("viaje","nota"):
			_poner("viaje","nota")
			_decir("«Desde la subida a Sumicio verás una mano roja. Nadie responde ya en el puesto.»",6)
		if not salida_puesto and cel.distance_to(Vector2i(79,14))<4 and not _tiene("viaje","senal"):
			_poner("viaje","senal")
			_decir("Entre los árboles del oeste se ve una mano roja. La muralla queda al norte.",6)

func _process(dt: float) -> void:
	if Niveles.en_curso: return
	if not listo:
		if not pz.get("listo") or mundo.get("_velo")!=null or Partida.continuar: return
		j = Niveles._jugador(get_tree()) as Jugador3D
		if not is_instance_valid(j): return
		_iniciar()
	if j.muerto: return
	t_aviso -= dt
	if t_aviso<=0: aviso.text = ""
	t_paso += dt
	if t_paso<.12: return
	var cel := Terreno3D.celda_de(j.position)
	if nivel == B2:
		if Rect2i(65,64,4,2).has_point(cel):
			if not is_instance_valid(ancla_esclusa):
				ancla_esclusa = Node3D.new()
				add_child(ancla_esclusa)
				ancla_esclusa.global_position = Terreno3D.centro_de(Vector2i(71,63),Terreno3D.y_pies(Vector2i(71,63)))
				ancla_esclusa.set_meta("distancia_minima_encuadre",14.75)
			mundo.camara_tambien_ver(ancla_esclusa)
		elif is_instance_valid(ancla_esclusa):
			mundo.camara_dejar_de_ver(ancla_esclusa)
	var d := 3.65
	cerca = ""
	for key in objetos:
		var n: Node3D = objetos[key][0]
		if not n.visible: continue
		var dist := n.position.distance_to(j.position)
		if dist<d:
			cerca = key
			d = dist
	pista.text = ("E   ·   "+String(objetos[cerca][1])) if cerca!="" else ""
	if RAPS.has(cerca) and not _tiene("raposa",cerca):
		_rezar(cerca)
	_ambiente(t_paso,cel)
	t_paso = 0

func _defensa(elemento: String, _forma: String, _cantidad: int) -> void:
	var mano: Node3D = objetos["mano"][0]
	var puerta: Node3D = objetos["guardias"][0]
	if not salida_puesto and elemento=="fuego" and mano.position.distance_to(j.position)<12 and (mano.position-j.position).normalized().dot(j.mirada())>.55:
		_decir("Las llamas se apagan sobre la mano roja. Algo golpea la puerta desde dentro.")
	elif puerta.position.distance_to(j.position)<14 and (puerta.position-j.position).normalized().dot(j.mirada())>.45:
		proteccion.show()
		cuenta_rocas = 1.8
		_decir("Tipi levanta un muro de roca. La madera vuelve a cubrirse de hojas.")
func _secretos_de_salida() -> bool:
	if not Flags.i().tiene("global.glifo.raido"):
		_decir("El relieve de la campana sigue vacío. Falta Pulso.")
		return false
	if not Flags.i().tiene("global.glifo.rebote"):
		_decir("El relieve de la laxe sigue vacío. Falta Rebote.")
		return false
	return true
