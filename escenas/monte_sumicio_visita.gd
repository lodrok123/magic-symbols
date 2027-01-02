extends Node

const Decoracion = preload("res://escenas/ambiente_interiores.gd")
var _exterior_oculto:Array[Node3D]=[]

func _aislar_interior() -> void:
	var mundo:=get_parent()
	for n in mundo.find_children("*","DirectionalLight3D",true,false)+[mundo.get_node_or_null("AspectoSumicio")]:
		if is_instance_valid(n) and n.visible:
			_exterior_oculto.append(n)
			n.hide()
	_ambiente_exterior(false)

func _restaurar_exterior() -> void:
	for n in _exterior_oculto:
		if is_instance_valid(n):
			n.show()
	_exterior_oculto.clear()
	_ambiente_exterior(true)

const Maqueta = preload("res://escenas/monte_sumicio_maqueta.gd")
const Interior = preload("res://escenas/interior_palloza.gd")
const Mundo = preload("res://presentacion/prueba_test2.gd")
const ADMISION := "montesumicio.torre.admitida"
## 22/12/2026: se pone al hablar con Tipi (la cancela se abre). La fase de la visita no se guarda: sin esta flag, guardar entre Tipi y la entrega y continuar dejaba la fase en
## PORTON con la cancela cerrada y a Mid ya DENTRO del poblado, a ~2,3 u del guarda (fuera de su alcance si queda al otro lado). Con ella, al montar sin ADMISION se arranca en AUDIENCIA con la cancela abierta.
## Es la flag del hilo de la demo (`HiloDemo.F_GUARDIA_SUMICIO`): el mismo nombre, para que no haya dos flags de lo mismo.
const PORTON_ABIERTO := HiloDemo.F_GUARDIA_SUMICIO
const COFRE_UNIFORME := "montesumicio.torre.uniforme_recogido"
const VISITA_COMPLETA := "montesumicio.fraga.visita_completa"
const UNIFORME := "atuendo_sumicio"
const TIENDA := "sumicio"
## 19/12: la vuelta a la Fraga es la salida que se pisa al bajar el camino (Maqueta._salida_fraga); va al Bosque 02 del que se vino (Maqueta.destino_fraga).
const SintesisUI = preload("res://presentacion/ui/sintesis_ui.gd")
const LeccionAgua = preload("res://nucleo/leccion_agua.gd")       ## 01/01/2027 (MS-1145): una sola declaración para todo el archivo
const FragaArte = preload("res://escenas/fraga_arte.gd")
const SUMICIU := preload("res://arte/piezas/sumicio/sumiciu.tscn")
const VisualSumiciu := preload("res://presentacion/sumiciu_3d.gd")
const VECINOS := ["Iria", "Brais", "Sabela"]
const COFRES := ["baya", "seta_asada", "resina"]
## 14/11: la quinta palloza es el gremio del gorro verde (DISENO_INTERIORES_SUMICIO.md). No es una familia: no tiene cofre ni frase de
## vecino, y quien despacha dentro cambia cosas (el trueque, tienda «gremio» en nucleo/datos/tiendas.tsv).
const GORRO_VERDE := "Gorro verde"
const TRUEQUE := "gremio"

enum Fase { PORTON, ESCOLTA, AUDIENCIA, LIBRE, REGRESO }

@onready var _maqueta: Maqueta = $"../Maqueta"
var _clase := preload("res://escenas/rutinas_torre.gd").new()
var _mid: Jugador3D
## 31/12/2026 (Pablo): Tipi y Collo sustituyen al guarda genérico. `_guardia` es TIPI (habla y escolta); Collo se queda en la puerta. El modelo mira a −Z.
var _guardia: Node3D
var _collo: Node3D
var _tipi_anim: AnimationPlayer
var _giro_tipi := 0.0
var _cofre_uniforme: Cofre3D
var _fase := Fase.PORTON
var _paso := 0
var _parlamento := 0
var _objetivo: Label
var _dialogo: CajaDialogo
var _pista: Label
var _casas: Dictionary[Node3D, Interior] = {}
var _exteriores: Array[Node3D]
var _casa: Node3D
var _interior: Interior
var _fundido: ColorRect
var _en_transicion := false
var _posicion_en_torre := Vector3.ZERO
var _giro_exterior := 0.0
var _camara_gira_exterior := false
var _suelo_exterior_visible := true
var _espera_cancela := 0.0
const ESPERA_CANCELA := 0.9      ## s desde que Tipi da paso hasta que echa a andar (la cancela ya va medio abierta)
const PUESTO_GUARDIAS := 1.85    ## u a cada lado del camino: por fuera de los postes de la cancela, sin tapar el vano (2,3 u)
const PASO_DELANTE := 0.85       ## u por delante de la cancela: sus estandartes cuelgan hasta 1,1 u al sur de ella y los tapaban
const VEL_ESCOLTA := 1.6         ## u/s: el paso de Mid
const ZANCADA_TIPI := 0.85       ## u/s que avanza el Walking de Tipi a velocidad 1 y escala 1 (medido en el dedo plantado)
const GIRO_ESCOLTA := 8.0
## 22/12/2026: lo que se lee al llegar a la casilla del camino de Gondemunde sin el agua (dice qué falta, no cómo se consigue).
const TXT_SIN_AGUA := "El sendero de Gondemunde baja entre piedras empapadas. Con solo fuego, Mid no se atreve: aún no domina el agua."
var _aviso_camino := false
## Lo mismo que HiloDemo.CAMINO_OBJ en corto: entero, la plaquita se metía bajo la vida y bajo el panel de misiones.
const TXT_OBJ_GONDEMUNDE := "Ve a Gondemunde: camino al este de la cancela."
## 22/12/2026: el primer uso del agua, sin riesgo ni puzle: tras abrir el cofre se recuerda que se puede dibujar, hasta que Mid lanza agua una vez.
const TXT_PROBAR_AGUA := "[T] Dibuja el sello del agua en tu libro"
const TXT_AGUA_ESCRITA := "[%d] El agua ya está en la página %d de tu libro: pruébala"
var _probar_agua := false
var _ceremonia: CeremoniaCofre3D = null        ## 31/12: la del cofre del agua, mientras dura
var _rotulos_ocultos: Array = []               ## los nombres flotantes de la sala, escondidos en la ceremonia (con la cámara cerca tapaban media pantalla)
var _pagina_del_agua := -1                     ## en qué página quedó escrito el sello (-1: en ninguna)


func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)
	_montar.call_deferred()


const LeccionExterior = preload("res://escenas/leccion_agua_marimanta.gd")
var _leccion: LeccionExterior = null
const EconomiaPrueba = preload("res://nucleo/economia_prueba.gd")
const EconomiaExterior = preload("res://escenas/economia_sumicio.gd")


## Con Marimanta fuera, la del despacho no está: ni pista ni E.
func _marimanta_fuera() -> bool:
	return _leccion != null and _leccion.fuera()


func _montar() -> void:
	var mundo := get_parent()
	for n in mundo.get_children():
		if n is Jugador3D:
			_mid = n
			break
	if _mid == null:
		push_error("Monte Sumicio: falta el marcador de inicio de Mid.")
		return
	var habitaciones := mundo.get_node("Interiores").get_children()
	_exteriores = _maqueta.casas()
	for i in range(_exteriores.size()):
		var sala := habitaciones[i] as Interior
		sala.montar()
		var nombre: String = GORRO_VERDE if sala.gremio else ("Tendera" if sala.tienda else VECINOS[i])
		var oficio := 2 if sala.gremio else (VisualSumiciu.OFICIO_TENDERA if sala.tienda else 0)
		if sala.casa_brais:
			oficio = VisualSumiciu.OFICIO_ANCIANO
		if not sala.has_node("Iria"):
			var vecino := _figura(nombre, sala.centro + Interior.VECINO, oficio, sala)
			if sala.casa_brais:
				vecino.position += Vector3(-0.48, 0.0, -0.22)
		Decoracion.vestir(sala,i)
		preload("res://escenas/rutinas_pallozas.gd").montar(sala,i,nombre,_mid)
		sala.hide()
		_casas[_exteriores[i]] = sala
	_montar_torre(mundo)
	Decoracion.ambiente(_sala_torre.camara)
	for planta in _sala_torre.get_node("Plantas").get_children():
		Decoracion.vestir(planta,5+planta.get_index())
	_montar_guardias()
	var marimanta := _figura("Marimanta", Maqueta.celda(_maqueta.marimanta), 3, _sala_torre)
	marimanta.global_position = _maqueta.marimanta.global_position
	_sala_torre.registrar(marimanta, "marimanta")
	_clase.montar(_sala_torre,_mid,marimanta)
	_cofre_uniforme = Cofre3D.en(_maqueta.cofre)
	Terreno3D.bloquear_celda(Terreno3D.celda_de(_maqueta.cofre.global_position), _maqueta.cofre)
	# Las partidas previas a este cofre ya podían haber recibido el uniforme de Marimanta.
	if Flags.i().tiene(ADMISION) and Atuendos.tiene(UNIFORME):
		Flags.i().poner(COFRE_UNIFORME)
	if Flags.i().tiene(COFRE_UNIFORME):
		_cofre_uniforme.abrir_ya()
	_montar_cofre_agua()
	# 22/12/2026 (hilo de la demo, hito 6): Monte Sumicio no pasa por Puzle3D, que es quien rearma los sellos ganados (`global.sello.*`) tras `aplicar_progresion` (que deja solo el fuego en este nivel).
	# Sin esto, volver aquí desde Gondemunde o el bosque dejaba el libro sin agua. Y el camino de Gondemunde se abre con el sello, no con la flag del cofre.
	# 30/12/2026: y con los sellos, los glifos ganados (global.glifo.*), que se perdían igual.
	Puzle3D.restaurar_glifos()
	if EncargoMarimanta.tiene_agua():
		_maqueta.abrir_camino_gondemunde()
	EncargoMarimanta.sincronizar()
	Cartografia.jugador = Vector2i(-1, -1)      # el mapa sigue enseñando la Fraga, pero Mid no está en ella
	Niveles.precargar(Maqueta.destino_fraga().get_slice(":", 0))   # la vuelta a la Fraga ya leída cuando se baje el camino
	if _maqueta.salida_fraga != null:
		_maqueta.salida_fraga.usada.connect(func(_d: String) -> void: _al_dejar_sumicio())
	var caco := _figura("Caco", Maqueta.celda(_maqueta.caco), 2)
	caco.position = _maqueta.caco.global_position
	_montar_hud()
	add_child(SintesisUI.new())
	_montar_fundido()
	if Flags.i().tiene(ADMISION):
		_fase = Fase.REGRESO if Flags.i().tiene(VISITA_COMPLETA) else Fase.LIBRE
		_maqueta.abrir_porton()
	elif Flags.i().tiene(PORTON_ABIERTO):
		_fase = Fase.AUDIENCIA                  # 22/12/2026: ya habló con Tipi: cancela abierta y camino libre hasta la Maestre
		_maqueta.abrir_porton()
	else:
		_dialogo.text = "Mid trae el Grimorio del Guardabosques para la Maestre Marimanta."
	for casa in _casas:
		if _casas[casa].contiene(Terreno3D.celda_de(_mid.position)):
			if _casas[casa].torre:
				# 22/12/2026: las cinco plantas de la torre ocupan las MISMAS casillas y la visita monta siempre la planta baja. Un guardado hecho en el despacho (uniforme, cofre del agua) se
				# cargaba en el aula, en las coordenadas del despacho y sin el cofre al alcance. Se carga delante de la puerta (como `_salir`) y se sube por la escalera.
				var fuera := casa.to_global(_hueco_puerta(casa) + Vector3.BACK * 0.76)
				fuera.y = Terreno3D.y_pies(Terreno3D.celda_de(fuera))
				_colocar_mid(fuera, casa.global_basis.z.normalized())
			else:
				_entrar(casa, false)
			break
	# 2/1/2027: la economía de prueba (olla y setas; las verduras de la tienda van por la flag). Antes que la lección: la rejilla de Marimanta la esquiva.
	EconomiaPrueba.sincronizar()
	if EconomiaPrueba.activa:
		var economia := EconomiaExterior.new()
		economia.name = "EconomiaSumicio"
		mundo.add_child(economia)
		economia.montar(mundo)
	# 01/01/2027 (MS-1145): las tres paradas exteriores de la lección de agua.
	if LeccionAgua.activa:
		_leccion = LeccionExterior.new()
		_leccion.name = "LeccionAguaExterior"
		mundo.add_child(_leccion)
		_leccion.montar(self, mundo, _mid, marimanta, ENCARGO)
	set_physics_process(true)
	set_process_unhandled_input(true)


func _physics_process(delta: float) -> void:
	if _en_transicion:
		return
	if _en_ceremonia():
		# La ceremonia lleva a Mid y la cámara: la visita no la mueve de planta ni escribe encima.
		_clase.avanzar(_sala_torre.planta, delta)
		_objetivo.text = ""
		_pista.text = ""
		return
	if _interior != null:
		var centro := Maqueta.punto(_interior.centro)
		var local := _mid.position - centro
		if absf(local.x) < 0.72 and local.z >= Terreno3D.casilla * (float(_interior.salida.y) + 0.12):
			_cruzar(null)
			return
		if not _interior.torre:
			_interior.get_node("RutinasCasa").avanzar(delta)
			_interior.seguir_en_casa(local.z,delta)
			if _interior.gremio:
				_objetivo.text = "Gremio del gorro verde"
			else:
				_objetivo.text = "Tienda y síntesis" if _interior.tienda else "Palloza de " + String(_casa.name)
			_pista.text = _pista_interior()
			return
		# La Torre Verde: dentro se sigue con la audiencia, los cofres y Marimanta (abajo).
		var cambio := _sala_torre.cambio_por_posicion(_posicion_en_torre, _mid.position)
		_posicion_en_torre = _mid.position
		_clase.avanzar(_sala_torre.planta,delta)
		_sala_torre.seguir(_mid.position, delta)
		if cambio != 0:
			_cambiar_planta(cambio)
			return
	elif _fase != Fase.PORTON:
		var puerta := _puerta_cercana()
		if puerta != null:
			if _casas[puerta].tienda or Flags.i().tiene(COFRE_UNIFORME) or (_casas[puerta].torre and _fase != Fase.ESCOLTA):
				_cruzar(puerta)
				return
	if _fase == Fase.ESCOLTA:
		_avanzar_escolta(delta)
	_guardia.rotation.y = lerp_angle(_guardia.rotation.y, _giro_tipi, minf(delta * GIRO_ESCOLTA, 1.0))
	_avisar_camino_cerrado()
	_maqueta.mostrar_interiores(_mid.position)
	var objetivo := ""
	var pista := ""
	match _fase:
		Fase.PORTON:
			objetivo = "Sube a la cancela y habla con Tipi y Collo."
			if _cerca(_maqueta.guardia):
				pista = "[E] Hablar con Tipi y Collo"
		Fase.ESCOLTA:
			objetivo = "Sigue a Tipi hasta la Torre Verde."
		Fase.AUDIENCIA:
			# 14/11: la audiencia es en el despacho (planta alta), así que dentro de la torre hay que decirle que suba.
			if _interior == null:
				objetivo = "Entra en la Torre Verde: la Maestre te espera dentro."
			elif _en_planta_de("marimanta"):
				objetivo = "Entrega el grimorio a Marimanta."
			else:
				objetivo = "Sube por la escalera hasta el despacho de la Maestre."
			if _en_planta_de("marimanta") and _cerca(_maqueta.marimanta):
				pista = "[E] Entregar el grimorio" if _parlamento == 0 else "[E] Continuar"
		Fase.LIBRE, Fase.REGRESO:
			objetivo = _objetivo_libre()
			if _cerca(_maqueta.caco):
				pista = "[E] Hablar con el caco"
			if _en_planta_de("marimanta") and _cerca(_maqueta.marimanta) and not _marimanta_fuera():
				pista = "[E] Hablar con Marimanta"
	# 12/12 (revisión del interior, A1 y A5): la Maestre del aula y lo que se usa en cada planta.
	if pista == "" and _maestre_en_aula_cerca():
		pista = "[E] Hablar con Marimanta"
	if _en_torre() and (pista == "" or _uso_de_torre()):
		var uso_pista := String(_sala_torre.uso_cerca(_mid.position).get("pista", ""))
		if uso_pista != "":
			pista = uso_pista
	if _interior != null and _interior.torre and pista == "" and _en_planta_de("cofre_magico") and CofreMagico.cerca(get_tree(), _mid.position):
		pista = "[E] Cofre mágico"
	if _probar_agua:
		var probar: String = TXT_PROBAR_AGUA if _pagina_del_agua < 0 else TXT_AGUA_ESCRITA % [_pagina_del_agua + 1, _pagina_del_agua + 1]
		pista += ("\n" if pista != "" else "") + probar      # debajo de la otra: junto al cofre siempre está también «Hablar con Marimanta»
	_objetivo.text = objetivo
	_pista.text = pista
	if Flags.i().tiene(ADMISION) and not Flags.i().tiene(COFRE_UNIFORME):
		_objetivo.text = "Recoge el uniforme del cofre detrás de Marimanta." if _en_planta_de("cofre_uniforme") \
			else "El uniforme está en el cofre del despacho: sube por la escalera."
	if _ante_cofre_agua():
		_pista.text = "[E] Abrir cofre legendario"
	elif _ante_cofre_uniforme():
		_pista.text = "[E] Abrir cofre épico" if Flags.i().tiene(ADMISION) else "[E] Examinar cofre épico"
	elif _puerta_cercana() != null and not Flags.i().tiene(COFRE_UNIFORME):
		_pista.text = "Puerta cerrada"
	# 11/12 (revisión A2): el nombre de la planta va DELANTE del objetivo, sin taparlo (antes, en el despacho se perdían «Entrega el
	# grimorio» y «Recoge el uniforme»).
	if _interior != null and _interior.torre and _sala_torre != null:
		if _sala_torre.planta > 0:
			var planta := _sala_torre.nombre_planta().trim_prefix("Torre Verde · ")
			planta = planta.left(1).to_upper() + planta.substr(1)
			_objetivo.text = planta + (" · " + _objetivo.text if _objetivo.text != "" else "")


func _unhandled_input(evento: InputEvent) -> void:
	if _en_transicion or _en_ceremonia():
		return
	if not evento.is_action_pressed("interactuar"):
		return
	if _interactuar():
		get_viewport().set_input_as_handled()


func _interactuar() -> bool:
	if _leccion != null and _leccion.interactuar():
		return true
	if _interior != null and not _interior.torre:
		return _interactuar_dentro()
	if _interior != null and _puesto(_interior.salida):
		_cruzar(null)
		return true
	if _en_planta_de("cofre_magico") and CofreMagico.cerca(get_tree(), _mid.position):
		AlmacenUI.abrir_en(get_tree())
		return true
	if _ante_cofre_uniforme():
		if Flags.i().tiene(ADMISION):
			_entregar_uniforme()
		else:
			_dialogo.text = "El cofre épico está cerrado."
		return true
	if _ante_cofre_agua():
		_abrir_cofre_agua()
		return true
	if _maestre_en_aula_cerca():
		_hablar_con_maestre_en_aula()
		return true
	if _en_torre() and (_uso_de_torre() or not (_en_planta_de("marimanta") and _cerca(_maqueta.marimanta))):
		var uso := _sala_torre.uso_cerca(_mid.position)
		if not uso.is_empty():
			_clase.conversar(_sala_torre.get_node("Plantas").get_child(_sala_torre.planta).get_node(uso["nodo"]))
			_dialogo.text = _sala_torre.usar(uso)
			if uso.get("accion", "") == "descansar":
				_descansar()
			return true
	match _fase:
		Fase.PORTON:
			if _cerca(_maqueta.guardia):
				_fase = Fase.ESCOLTA
				Flags.i().poner(PORTON_ABIERTO)
				_maqueta.abrir_porton(true)      # la cancela se abre a la vista de Mid
				_espera_cancela = ESPERA_CANCELA
				_dialogo.text = "Tipi · La Maestre te espera. Ve detrás de mí."
				return true
		Fase.AUDIENCIA:
			if _en_planta_de("marimanta") and _cerca(_maqueta.marimanta):
				_hablar_con_marimanta()
				return true
		Fase.LIBRE, Fase.REGRESO:
			if _en_planta_de("marimanta") and _cerca(_maqueta.marimanta) and not _marimanta_fuera():
				_marimanta_despues()
				return true
			if _cerca(_maqueta.caco):
				_dialogo.text = "Caco · Si buscas provisiones, pásate por la palloza del este."
				return true
	return false


func _objetivo_libre() -> String:
	if _leccion != null and _leccion.objetivo() != "":
		return _leccion.objetivo()
	# 12/12 (revisión del interior, A4): dentro de la torre no se dice «en la Torre Verde», sino a qué planta subir.
	var subir := "Sube al despacho, arriba del todo, y " if _en_torre() and not _en_planta_de("marimanta") else ""
	# 22/12/2026 (Pablo: el agua se gana aquí): tras el uniforme, lo que falta es el cofre legendario; con el agua, el camino de Gondemunde. El trabajo de campo es opcional y va entre paréntesis.
	if not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA):
		return (subir + "abre el cofre legendario de Marimanta.") if subir != "" else "Abre el cofre legendario de Marimanta."
	var objetivo: String = TXT_OBJ_GONDEMUNDE
	if EncargoMarimanta.listo_para_entregar():
		objetivo += "  (Encargo opcional: ya está listo para Marimanta.)"
	elif EncargoMarimanta.recibido() and not Flags.i().tiene(EncargoMarimanta.ENTREGADO):
		objetivo += "  (Encargo opcional: %d/3 hechos.)" % EncargoMarimanta.pasos_hechos()
	return objetivo


## 22/12/2026: sin el agua en el libro, la casilla del camino de Gondemunde no lleva a ninguna parte. Se dice qué falta (el agua), una vez por visita a la casilla, sin decir cómo se consigue.
func _avisar_camino_cerrado() -> void:
	var en_camino: bool = _interior == null and not EncargoMarimanta.tiene_agua() and _maqueta.cerca_del_camino(_mid.position)
	if en_camino and not _aviso_camino:
		_dialogo.text = TXT_SIN_AGUA
	_aviso_camino = en_camino


## 19/12: lo que pasa al bajar el camino hacia la Fraga (la salida `a_fraga` ya ha empezado el viaje). Antes iba con E en InicioFraga (`_volver_a_la_fraga`).
func _al_dejar_sumicio() -> void:
	if _fase == Fase.LIBRE and Flags.i().tiene(COFRE_UNIFORME):
		_fase = Fase.REGRESO
		Flags.i().poner(VISITA_COMPLETA)
	_en_transicion = true


func _puesto(lugar: Vector2i) -> bool:
	return _distancia_plana(_mid.position, Maqueta.punto(_interior.centro + lugar)) < 1.7


func _vecino_al_alcance() -> bool:
	var iria := _interior.get_node_or_null("Iria") as VisualSumiciu
	if iria != null:
		return _distancia_plana(_mid.position, iria.global_position) < 1.7
	return _puesto(Interior.VECINO)


func _cofre_al_alcance() -> bool:
	if _interior.tienda or _interior.gremio:
		return false
	var cofre := _interior.get_node_or_null("Cofre") as Node3D
	return cofre != null and _distancia_plana(_mid.position, cofre.global_position) < Terreno3D.casilla + 0.10


func _pista_interior() -> String:
	if _puesto(_interior.salida):
		return "[E] Salir a Monte Sumicio"
	if _vecino_al_alcance():
		if _interior.gremio:
			return "[E] Trueque"
		return "[E] Ver mercancía" if _interior.tienda and Flags.i().tiene(COFRE_UNIFORME) else "[E] Hablar"
	if _interior.tienda and Flags.i().tiene(COFRE_UNIFORME) and _puesto(Interior.MESA):
		return "[E] Abrir mesa de síntesis"
	if _cofre_al_alcance():
		return "Cofre vacío" if Flags.i().tiene(_flag_cofre()) else "[E] Abrir cofre"
	return ""


func _interactuar_dentro() -> bool:
	if _puesto(_interior.salida):
		_cruzar(null)
	elif _vecino_al_alcance():
		_interior.get_node("RutinasCasa").conversar()
		if _interior.gremio:
			# 14/11: el gremio cambia cosas con cualquiera (es lo contrario de la tienda: no pide uniforme, al revés). Marimanta ya avisa
			# de ellos al despedirse: «no te fíes de los del gorro verde».
			_dialogo.text = "%s · Aquí no hay nada robado, aprendiza. Lo que te sobre, se cambia." % GORRO_VERDE
			Tiendas.abrir(TRUEQUE)
		elif _interior.tienda:
			var tendera := _interior.get_node("Tendera") as VisualSumiciu
			tendera.hablar()
			if Flags.i().tiene(COFRE_UNIFORME):
				_dialogo.text = "Tendera · Así que eres la nueva aprendiz. A ver qué necesitas."
				Tiendas.abrir(TIENDA)
			else:
				_dialogo.text = "Tendera · ¿Te has perdido, forastera? La tienda es para aprendices. La puerta la tienes ahí."
		else:
			var i := _exteriores.find(_casa)
			if _interior.casa_brais:
				var brais := _interior.get_node("Brais") as VisualSumiciu
				brais.hablar()
			elif i == 0:
				var iria := _interior.get_node("Iria") as VisualSumiciu
				iria.hablar()
			var frases := ["Acércate al hogar. Aquí arriba el viento se mete por todas partes.",
				"Te he dejado una seta asada en el cofre junto al pesebre. Con una baya de la tienda, podrás preparar un trago de savia.",
				"Los animales duermen abajo. Su calor nos llega hasta el Ástrago."]
			_dialogo.text = "%s · %s" % [VECINOS[i], frases[i]]
	elif _interior.tienda and Flags.i().tiene(COFRE_UNIFORME) and _puesto(Interior.MESA):
		Sintesis.abrir("alquimista")
	elif _cofre_al_alcance() and not Flags.i().tiene(_flag_cofre()):
		var objeto: String = COFRES[_exteriores.find(_casa)]
		if Estado.i().agregar(objeto) == 1:
			Flags.i().poner(_flag_cofre())
			PlayLog.event("cofre_abierto", {"cofre": _flag_cofre(), "objeto": objeto})
			_interior.mostrar_cofre(true)
			_dialogo.text = "Has encontrado %s." % Objetos.nombre(objeto)
			Partida.autoguardar(get_tree(), "monte_sumicio_cofre")
		else:
			_dialogo.text = "La mochila está llena."
	else:
		return false
	return true


func _flag_cofre() -> String:
	return "montesumicio.palloza_%d.cofre_abierto" % _exteriores.find(_casa)


## La casa cuya puerta tiene Mid delante. Se mide desde la bisagra de cada puerta (las pallozas la tienen en z 1,59; la torre, en su arco del sur).
func _puerta_cercana() -> Node3D:
	for casa in _casas:
		var local := casa.to_local(_mid.position) - _hueco_puerta(casa)
		# 14/11: hasta 0,55 por fuera (antes 0,26): desde que la casa choca por su malla, el cuerpo de Mid se queda en la cara del muro (~0,3 de la hoja).
		if absf(local.x) < 0.55 and local.z >= -0.44 and local.z <= 0.55:
			return casa
	return null


## El centro del vano de la puerta de `casa`, en local de la casa (la hoja mide ~0,8–1,1 y gira desde la bisagra de la izquierda).
func _hueco_puerta(casa: Node3D) -> Vector3:
	var b := _maqueta.bisagra(casa)
	return casa.to_local(b.global_position) + Vector3(float(b.get_meta("medio_ancho", 0.45)), 0.0, 0.0)


func _cruzar(puerta: Node3D) -> void:
	_en_transicion = true
	_pista.text = ""
	if _interior == null:
		var bisagra := _maqueta.bisagra(puerta)
		_mid.pj.girar_hacia(-puerta.global_basis.z.normalized(), 1.0, TAU)
		var gesto := _mid.gesto("ofrecer", 1.7)
		if gesto <= 0.0:
			_mid.set_physics_process(false)
		var abrir := create_tween()
		abrir.tween_interval(minf(gesto * 0.32, 0.24))
		# Bisagra izquierda, la hoja barre hacia el interior (+X hacia -Z).
		abrir.tween_property(bisagra, "rotation:y", deg_to_rad(92.0), 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await abrir.finished
	_mid.set_physics_process(false)
	_fundido.show()
	var animacion := create_tween()
	animacion.tween_property(_fundido, "color:a", 1.0, 0.14)
	await animacion.finished
	if _interior == null:
		_entrar(puerta, true)
		_maqueta.bisagra(puerta).rotation.y = 0.0
	else:
		_salir()
	_mid.set_physics_process(true)
	animacion = create_tween()
	animacion.tween_property(_fundido, "color:a", 0.0, 0.17)
	await animacion.finished
	_fundido.hide()
	_en_transicion = false


func _entrar(puerta: Node3D, colocar: bool) -> void:
	var mundo := get_parent() as Mundo
	_casa = puerta
	_interior = _casas[puerta]
	_giro_exterior = mundo._giro_cam
	_camara_gira_exterior = mundo.camara_gira
	_aislar_interior()
	_interior.show()
	if not _interior.tienda:
		_interior.mostrar_cofre(Flags.i().tiene(_flag_cofre()))
	_dialogo.text = ""
	if colocar:
		_colocar_mid(Maqueta.punto(_interior.centro + _interior.entrada), Vector3.FORWARD)
	if _interior.torre:
		# La cámara baja alcanza el terreno exterior por encima del muro del fondo.
		_suelo_exterior_visible = _maqueta.suelo.visible
		_maqueta.suelo.hide()
		var maestre_aula := _sala_torre.get_node_or_null("Plantas/Aula/Habitantes/MarimantaEnAula") as Node3D
		if maestre_aula != null:
			maestre_aula.visible = Flags.i().tiene(COFRE_UNIFORME)
		_posicion_en_torre = _mid.position
		mundo._giro_cam = 0.0
		mundo.camara_gira = false
		_sala_torre.seguir(_mid.position, 0.0, true)
	else:
		_interior.seguir_en_casa(_interior.to_local(_mid.position).z,0.,true)
	_interior.camara.make_current()


func _salir() -> void:
	var mundo := get_parent() as Mundo
	# La torre se deja siempre en la planta baja: así al volver a entrar se entra por el aula, y las casillas quedan como las dejó la puerta.
	if _sala_torre != null and _interior == _sala_torre:
		_maqueta.suelo.visible = _suelo_exterior_visible
		if _sala_torre.planta != 0:
			_sala_torre.ir_a_planta(0)
	var regreso := _casa.to_global(_hueco_puerta(_casa) + Vector3.BACK * 0.76)
	regreso.y = Terreno3D.y_pies(Terreno3D.celda_de(regreso))
	_colocar_mid(regreso, _casa.global_basis.z.normalized())
	_restaurar_exterior()
	_interior.hide()
	_interior = null
	_dialogo.text = ""
	mundo._giro_cam = _giro_exterior
	mundo.camara_gira = _camara_gira_exterior
	_activar_camara_juego(mundo)


func _activar_camara_juego(mundo: Mundo) -> void:
	mundo._foco = mundo._centro(_mid.pj)
	mundo._colocar_camara()
	mundo._camara.make_current()


func _colocar_mid(destino: Vector3, orientacion: Vector3) -> void:
	_mid.position = destino
	_mid.pj.position = destino
	_mid.pj.girar_hacia(orientacion, 1.0, TAU)
	_mid.vy = 0.0
	_mid.en_suelo = true


## ---- 14/11 · LAS PLANTAS DE LA TORRE (interior_torre.gd) ----

## Mid está en la planta donde vive `sitio` (`PUNTOS` de la torre), o no está en la torre. Las cinco plantas ocupan las MISMAS casillas
## del mundo, así que todo lo que se mide por distancia (Marimanta, el cofre del uniforme, el legendario, el cofre mágico) estaría al
## alcance desde cualquier planta si no se filtrase aquí.
func _en_planta_de(sitio: String) -> bool:
	if _sala_torre == null or _interior != _sala_torre:
		return true
	return int(_sala_torre.planta) == _sala_torre.planta_de(sitio)


func _en_torre() -> bool:
	return _sala_torre != null and _interior == _sala_torre


## 12/12 (revisión del interior, A1): la Marimanta del aula (Torre_0_Aula, Habitantes/MarimantaEnAula) da clase cuando ya llevas el
## uniforme. Antes no decía nada aunque el objetivo mandaba hablar con ella; ahora te manda al despacho, que es donde se despacha todo.
func _maestre_en_aula() -> Node3D:
	if not _en_torre() or _sala_torre.planta != 0:
		return null
	var maestre := _sala_torre.get_node_or_null("Plantas/Aula/Habitantes/MarimantaEnAula") as Node3D
	return maestre if maestre != null and maestre.visible else null


## 12/12 (revisión B3): en el despacho, el escritorio queda detrás de Marimanta, dentro de su alcance (2,7 m). Si Mid está más cerca
## del escritorio que de ella, la pista y la E son para el escritorio. Solo lo que lleva `antes_que_maestre` en USOS; el cristal del
## hueco se mira desde el otro lado, lejos de ella.
func _uso_de_torre() -> bool:
	if not _en_torre() or not _en_planta_de("marimanta") or not _cerca(_maqueta.marimanta):
		return false
	var uso := _sala_torre.uso_cerca(_mid.position)
	if uso.is_empty() or not uso.get("antes_que_maestre", false):
		return false
	return _distancia_plana(_mid.position, _sala_torre.posicion_uso(uso)) < _distancia_plana(_mid.position, _maqueta.marimanta.global_position)


func _maestre_en_aula_cerca() -> bool:
	var maestre := _maestre_en_aula()
	return maestre != null and _distancia_plana(_mid.position, maestre.global_position) < 1.9


func _hablar_con_maestre_en_aula() -> void:
	var maestre := _maestre_en_aula()
	_clase.conversar(maestre)
	if maestre.has_method("hablar"):
		maestre.hablar()
	# 22/12/2026: el cofre legendario (el agua) es lo primero que espera arriba; el trabajo de campo es opcional y su premio es el tintero.
	if not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA):
		_dialogo.text = "Marimanta · Ahora estoy con los de primero. Sube a mi despacho, arriba del todo: el cofre de mi izquierda es tuyo."
	elif not EncargoMarimanta.recibido():
		_dialogo.text = "Marimanta · Ahora estoy con los de primero. Sube a mi despacho, arriba del todo, y allí hablamos."
	elif Flags.i().tiene(EncargoMarimanta.ENTREGADO):
		_dialogo.text = "Marimanta · Buen trabajo en la Fraga. Siéntate si quieres: esto también entra en el Nivel I."
	elif EncargoMarimanta.listo_para_entregar():
		_dialogo.text = "Marimanta · ¿Traes el cuaderno lleno? Súbemelo al despacho y lo miramos con calma."
	else:
		_dialogo.text = "Marimanta · ¿Ya de vuelta? El mapa de la Fraga no se hace solo."


## 12/12 (revisión del interior, A5): la cama de Mid en las celdas. Llena la vida y la tinta y guarda la partida.
func _descansar() -> void:
	_mid.vida = Estado.i().vida_max
	_mid.vida_cambiada.emit(_mid.vida, Estado.i().vida_max)
	if _mid.tinta != null:
		_mid.tinta.rellenar_barra()
	PlayLog.event("torre_descanso", {})
	Partida.autoguardar(get_tree(), "monte_sumicio_descanso")


## 12/12 (revisión del interior, A3): los pétalos y las hojas del exterior (prueba_test2.gd, `_ambiente`) siguen a la cámara del mundo y
## se veían flotar dentro de la torre. Se apagan al entrar y vuelven al salir.
func _ambiente_exterior(ver: bool) -> void:
	for nombre in ["Ambiente1", "Ambiente2"]:
		var p := get_parent().find_child(nombre, true, false) as GPUParticles3D
		if p != null:
			p.visible = ver
			p.emitting = ver


## Sube o baja una planta, con el mismo fundido corto que las puertas.
func _cambiar_planta(delta: int) -> void:
	_en_transicion = true
	_pista.text = ""
	_mid.set_physics_process(false)
	_fundido.show()
	var animacion := create_tween()
	animacion.tween_property(_fundido, "color:a", 1.0, 0.14)
	await animacion.finished
	_sala_torre.ir_a_planta(_sala_torre.planta + delta)
	_colocar_mid(_sala_torre.llegada(delta), Vector3.FORWARD if delta > 0 else Vector3.BACK)
	_posicion_en_torre = _mid.position
	_sala_torre.seguir(_mid.position, 0.0, true)
	_dialogo.text = ""
	PlayLog.event("torre_planta", {"planta": _sala_torre.planta})
	_mid.set_physics_process(true)
	animacion = create_tween()
	animacion.tween_property(_fundido, "color:a", 0.0, 0.17)
	await animacion.finished
	_fundido.hide()
	_en_transicion = false


func _montar_fundido() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 90
	add_child(capa)
	_fundido = ColorRect.new()
	_fundido.color = Color(0, 0, 0, 0)
	capa.add_child(_fundido)
	_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundido.hide()


## Tipi y Collo flanquean la cancela por fuera, mirando a quien sube. Los mismos del portón del Bosque 02 (fraga_arte.guardian).
func _montar_guardias() -> void:
	var sitio := _maqueta.guardia.global_position
	_guardia = FragaArte.guardian(self, "tipi", sitio + Vector3(-PUESTO_GUARDIAS, 0.0, PASO_DELANTE), PI + 0.18)
	_collo = FragaArte.guardian(self, "collo", sitio + Vector3(PUESTO_GUARDIAS, 0.0, PASO_DELANTE), PI - 0.18)
	_giro_tipi = _guardia.rotation.y
	_tipi_anim = _guardia.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_tipi_anim.get_animation(&"Walking").loop_mode = Animation.LOOP_LINEAR


## Walking a la velocidad a la que se avanza de verdad (para no patinar); al parar, su espera con una transición corta.
func _andar_tipi(en_marcha: bool) -> void:
	var clip := &"Walking" if en_marcha else &"Espera_Tipi"
	if _tipi_anim.assigned_animation != clip:
		_tipi_anim.play(clip, 0.2, VEL_ESCOLTA / (ZANCADA_TIPI * _guardia.scale.x) if en_marcha else 1.0)


func _mirar_tipi(hacia: Vector3) -> void:
	if Vector2(hacia.x, hacia.z).length_squared() > 0.00001:
		_giro_tipi = atan2(-hacia.x, -hacia.z)


## Tipi llega al final: se para y se vuelve hacia Mid.
func _fin_escolta(frase: String) -> void:
	_fase = Fase.AUDIENCIA
	_andar_tipi(false)
	_mirar_tipi(_mid.position - _guardia.position)
	_dialogo.text = frase


func _avanzar_escolta(delta: float) -> void:
	# 14/11: no se echa a andar hasta que las hojas de la cancela se han apartado (si no, las atraviesa mientras giran).
	if _espera_cancela > 0.0:
		_espera_cancela -= delta
		return
	# Tipi espera si Mid se detiene o se desvía.
	if _distancia_plana(_guardia.position, _mid.position) > 5.4:
		_andar_tipi(false)
		return
	var camino := _maqueta.escolta
	# El primer tramo (paso 0) va al centro del vano: desde su puesto junto al poste no se entra en diagonal por la madera.
	var meta := _maqueta.guardia.global_position if _paso == 0 else (camino.get_child(_paso - 1) as Node3D).global_position
	# 14/11: la audiencia es DENTRO de la torre: Tipi se queda delante de la puerta y Mid entra sola.
	if _puerta_torre != null and meta.z <= _puerta_torre.global_position.z + Terreno3D.casilla * 1.2:
		_fin_escolta("Tipi · La Maestre te espera dentro. Aquí termina mi camino.")
		return
	_mirar_tipi(meta - _guardia.position)
	_andar_tipi(true)
	_guardia.position = _guardia.position.move_toward(meta, delta * VEL_ESCOLTA)
	if not _guardia.position.is_equal_approx(meta):
		return
	_paso += 1
	if _paso == camino.get_child_count():
		_guardia.position = (camino.get_child(_paso - 1) as Node3D).global_position
		_fin_escolta("Tipi · Aquí termina mi camino.")

## La audiencia (Monte-Sumicio.pptx, «La entrega» … «La nueva discípula»). Cada E avanza una línea; la última admite a Mid.
const AUDIENCIA: Array = [
	"Mid se presenta ante la Maestre Marimanta y le entrega el Grimorio del Guardabosques.",
	"Marimanta · El grimorio de Leonardo… Déjame verlo.   (Por primera vez, Mid ve a un Sumiciu triste por alguien ajeno a su comunidad.)",
	"Marimanta · Sabía que su destino estaría sellado si volvía a la cabaña. Me negué a sacrificar a los míos cuando desoyó mi advertencia. Solo podía esperar al cambio de guardia.",
	"Marimanta · Poco después de su desaparición llegó la Noche de la Fada. No quedó nadie con vida que echara en falta al Guardabosques. El Canouro pudo alargar su agonía cuanto deseó.",
	"Marimanta · Pedro Chosco tampoco se preocupó por el puesto. Sus Escribas Viajeros no suelen pisar el sector norte: es territorio Sumicio.",
	"Marimanta · Pero siempre hay alguno que desobedece: un soñador nostálgico que ansía recuperar la gloria pasada de su raza y estudiar en la nueva torre arcana.",
	"Marimanta · Para ellos creamos la prueba del Biosbardo: «Eu son Leonardo, ti es biosbardo. Biosbardo, vinte pró saco, ca eu che agardo, e son Leonardo.»",
	"(La rima lleva el nombre de Leonardo: un reconocimiento cruel para Marimanta, un insulto para cualquier Mouro. La mirada de Mid se desvía a las paredes.)",
	"Marimanta · Aun así, quedas aceptada como alumna de la Torre Verde. Revisaré tu grimorio para ver la formación que te dieron en Terra Fina.",
	"Marimanta · Recoge el uniforme del cofre que hay detrás de mí. Con la capucha roja podrás entrar y salir del poblado.",
]
## El encargo (diapositivas «Cuatro asignaturas» y «Hacia el bosque»): lo da tras recoger el uniforme.
const ENCARGO: Array = [
	"Marimanta · Por lo que dice tu grimorio, te faltan cuatro asignaturas para el Nivel I: Historia, Botánica y Herboristería, Orientación y Cuaderno de Campo, y Competencia Rúnica.",
	"Marimanta · En Terra Fina te enseñaron a leer, a dibujar y a activar runas básicas, pero Pedro Chosco nunca te dejó hacer trabajo de campo en la Fraga.",
	"Marimanta · Empieza por ahí. Baja a la Fraga y haz su mapa: con que cartografíes algo más de la mitad del bosque me basta. Junto a la subida, identifica una planta y registra una criatura. Luego vuelve. Es un trabajo opcional: tu camino es Gondemunde, pero a quien lo cumple le doy el tintero de un escriba y una hoja más para su libro.",
	"Marimanta · Toma este cuaderno de campo. Se irá llenando conforme andes. (Se desbloquea el Mapa: tecla M.)",
]
const RECORDATORIO := "Marimanta · El mapa de la Fraga, la planta y la criatura del sendero norte. Y nada de trampas: los mapas de la torre están prohibidos hasta el Nivel I."
const ENTREGA: Array = [
	"Marimanta · A ver ese cuaderno… El mapa de la Fraga, un helecho, un nido de mirlo. Limpio, para venir de Terra Fina.",
	"Marimanta · Te lo has ganado. Toma este tintero de un escriba de la torre: con él te durará más la tinta. Y una hoja más para tu libro.",
]
const COFRE_LEGENDARIO := preload("res://arte/piezas/cofre_legendario.tscn")
var _cofre_agua: Cofre3D
var _nodo_cofre_agua: Node3D


## 14/11: LA TORRE VERDE POR DENTRO (escenas/InteriorTorre.tscn). La torre se cruza por su puerta animada como una palloza; dentro despacha
## Marimanta con sus cofres (el del uniforme, el legendario del encargo) y hay un cofre mágico. Los marcadores de la torre se llevan a la sala.
const SalaTorre = preload("res://escenas/interior_torre.gd")
var _sala_torre: SalaTorre
var _puerta_torre: Node3D
const PUERTA_TORRE_MODELO := preload("res://arte/meshy/piezas/puerta_torre_sumicio.glb")
## 14/11 (Pablo: «quita la puerta antigua de la torre e intégrala mejor»): la malla de la torre se usa SIN su puerta pintada
## (herramientas/hornear_torre_sin_puerta.gd) y la puerta nueva ocupa exactamente ese hueco: x −0,70..0,63, y 0..2,36, cara en z ≈ 3,6
## (local de la torre). La hoja de Meshy mide 0,612 × 1,0 × 0,133 centrada: se estira al hueco y su bisagra va en el borde izquierdo.
const PUERTA_TORRE_POMO := "res://arte/meshy/piezas/puerta_torre_sumicio_pomo.res"
const PUERTA_TORRE_TEXTURA := "res://arte/meshy/piezas/puerta_torre_sumicio_pomo.png"
const TORRE_SIN_PUERTA :="res://arte/meshy/piezas/torre_verde_sumicio_sin_puerta.res"
const HUECO_TORRE := Rect2(-0.70, 0.0, 1.33, 2.36)      ## x, y, ancho, alto del vano
const Z_PUERTA_TORRE := 3.62
const PUERTA_TORRE := Vector3(-0.70, 0.0, 3.62)          ## bisagra (borde izquierdo, abajo)
const TINTE_PUERTA_TORRE := Color(0.62, 0.5, 0.42)       ## la madera de Meshy es más naranja que la de la torre (#5f3711): se oscurece y apaga


func _montar_torre(mundo: Node) -> void:
	_sala_torre = mundo.get_node_or_null("Interiores/TorreVerde") as SalaTorre
	if _sala_torre == null:
		return
	_sala_torre.montar()
	_sala_torre.hide()
	var torre: Node3D = _maqueta.torre
	_puerta_torre = Node3D.new()
	_puerta_torre.name = "Puerta"
	torre.add_child(_puerta_torre)
	_puerta_torre.position = PUERTA_TORRE
	_puerta_torre.set_meta("medio_ancho", HUECO_TORRE.size.x * 0.5)
	# La torre sin la puerta pintada.
	if ResourceLoader.exists(TORRE_SIN_PUERTA):
		for m in torre.get_node("Modelo").find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).mesh = load(TORRE_SIN_PUERTA)
	# La hoja, estirada al hueco y con la madera de la torre.
	var hoja := PUERTA_TORRE_MODELO.instantiate() as Node3D
	var escala := Vector3(HUECO_TORRE.size.x / 0.612, HUECO_TORRE.size.y, 1.3)
	hoja.scale = escala
	hoja.position = Vector3(0.306 * escala.x, 0.5 * escala.y, 0.0)
	for m in hoja.find_children("*", "MeshInstance3D", true, false):
		var mm := m as MeshInstance3D
		if ResourceLoader.exists(PUERTA_TORRE_POMO):
			mm.mesh = load(PUERTA_TORRE_POMO)        # el aldabón, a media altura del lado (herramientas/hornear_puerta_torre_pomo.gd)
		var mat := (mm.get_active_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		mat.albedo_color = TINTE_PUERTA_TORRE
		if ResourceLoader.exists(PUERTA_TORRE_TEXTURA):
			mat.albedo_texture = load(PUERTA_TORRE_TEXTURA)    # sin la sombra pintada donde estaba el aldabón
		mm.material_override = mat
	_puerta_torre.add_child(hoja)
	# El vano en penumbra detrás (como el FondoVano de las pallozas): al abrir se ve el interior a oscuras, no el hueco de la malla.
	var vano := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(HUECO_TORRE.size.x + 0.1, HUECO_TORRE.size.y + 0.05, 0.04)
	vano.mesh = caja
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color("#140f0b")
	oscuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vano.material_override = oscuro
	torre.add_child(vano)
	vano.position = Vector3(HUECO_TORRE.get_center().x, HUECO_TORRE.size.y * 0.5, Z_PUERTA_TORRE - 0.22)
	_casas[torre] = _sala_torre
	# Lo de la audiencia, dentro de la sala.
	_maqueta.marimanta.global_position = _sala_torre.punto("marimanta")
	_maqueta.cofre.global_position = _sala_torre.punto("cofre_uniforme")
	# 14/11: cada cofre choca con su modelo (antes, la casilla entera): se apuntan al crearse (aquí el mágico; los otros dos, en `_montar`).
	var magico := CofreMagico.poner_en(_sala_torre, _sala_torre.punto("cofre_magico"))
	Terreno3D.bloquear_celda(Terreno3D.celda_de(magico.global_position), magico)
	# 14/11: cada uno se ve solo en su planta. El cofre del uniforme NO es hijo de la sala (vive en la maqueta), así que la sala no puede
	# encontrarlo por su cuenta: se le apunta aquí, igual que Marimanta y el mágico.
	_sala_torre.registrar(_maqueta.marimanta, "marimanta")
	_sala_torre.registrar(_maqueta.cofre, "cofre_uniforme")
	_sala_torre.registrar(magico, "cofre_magico")


func _hablar_con_marimanta() -> void:
	_clase.conversar(_clase.despacho)
	_decir_parte(AUDIENCIA)
	_parlamento += 1
	if _parlamento < AUDIENCIA.size():
		return
	Flags.i().poner(ADMISION)
	_fase = Fase.LIBRE
	_parlamento = 0
	# 11/12 (revisión A3): fuera los 15 de oro «de prueba» que daba la admisión; esta escena es la del juego.
	Partida.autoguardar(get_tree(), "monte_sumicio_admision")


## Dice la frase `_parlamento` de una conversación de varias frases, con «[E] continuar» en todas menos la última
## (11/12, revisión A5: el encargo y la entrega no lo enseñaban; la audiencia sí).
func _decir_parte(frases: Array) -> void:
	var i := mini(_parlamento, frases.size() - 1)
	_dialogo.tecla = "[E] continuar" if i < frases.size() - 1 else ""
	_dialogo.text = String(frases[i])
	_dialogo.tecla = ""


## Marimanta después de la admisión: el encargo, el recordatorio o la entrega.
func _marimanta_despues() -> void:
	_clase.conversar(_clase.despacho)
	if not Flags.i().tiene(COFRE_UNIFORME):
		_dialogo.text = "Marimanta · Primero el uniforme: está en el cofre que hay detrás de mí."
	elif not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA):
		# 22/12/2026: el agua va antes que el encargo. No dice cómo se usa: allí donde vas, el fuego solo no basta.
		_dialogo.text = "Marimanta · Antes de nada, el cofre de mi izquierda: guarda el sello del agua. Donde vas, el fuego solo no basta."
	elif not EncargoMarimanta.recibido():
		_decir_parte(ENCARGO)
		_parlamento += 1
		if _parlamento >= ENCARGO.size():
			_parlamento = 0
			Flags.i().poner(EncargoMarimanta.RECIBIDO)
			EncargoMarimanta.sincronizar()
			Partida.autoguardar(get_tree(), "monte_sumicio_encargo")
	elif EncargoMarimanta.listo_para_entregar() and LeccionAgua.activa:
		_entregar_con_hoja()
	elif EncargoMarimanta.listo_para_entregar():
		_decir_parte(ENTREGA)
		_parlamento += 1
		if _parlamento >= ENTREGA.size():
			_parlamento = 0
			Flags.i().poner(EncargoMarimanta.ENTREGADO)
			EncargoMarimanta.sincronizar()
			_dialogo.text += _dar_tintero() + _dar_pagina()
			Partida.autoguardar(get_tree(), "monte_sumicio_encargo_entregado")
	elif Flags.i().tiene(EncargoMarimanta.ENTREGADO):
		if not Flags.i().tiene(EncargoMarimanta.TINTERO):       # partida de antes de hoy: el tintero salía del cofre
			_dialogo.text = "Marimanta · Casi lo olvido: el tintero que te debo." + _dar_tintero()
		else:
			_dialogo.text = "Marimanta · Las otras asignaturas te esperan en la Fraga. Y no te fíes de los del gorro verde."
	else:
		_dialogo.text = _hueco_en_blanco() if LeccionAgua.activa else RECORDATORIO


## --- La hoja cosida (01/01/2027, MS-1145): solo con `LeccionAgua.activa` ---
const HojaCosida = preload("res://escenas/hoja_cosida_marimanta.gd")
var _hoja: HojaCosida = null
var _premios_hoja := ""                        ## lo que devolvieron el tintero y la página: se lee con la segunda frase


## Como en `_abrir_cofre_agua`: primero se dan el tintero y la página y se guarda; después se ve la escena, así cortarla no la deja a medias.
func _entregar_con_hoja() -> void:
	if _en_ceremonia() or not EncargoMarimanta.listo_para_entregar():
		return
	_parlamento = 0
	Flags.i().poner(EncargoMarimanta.ENTREGADO)
	EncargoMarimanta.sincronizar()
	_premios_hoja = _dar_tintero() + _dar_pagina()
	Partida.autoguardar(get_tree(), "monte_sumicio_encargo_entregado")
	_dialogo.tecla = ""
	_dialogo.text = String(ENTREGA[0])
	_pista.text = ""
	var h := HojaCosida.new()
	h.name = "HojaCosida"
	get_parent().add_child(h)            # la última del nivel: así su Esc llega antes que el del menú de pausa
	if h.iniciar(_mid, _sala_torre):
		_hoja = h
		h.apuntes_guardados.connect(func() -> void: _dialogo.text = "")
		h.terminada.connect(_tras_la_hoja, CONNECT_ONE_SHOT)
	else:
		h.queue_free()
		_tras_la_hoja()


func _tras_la_hoja() -> void:
	_hoja = null
	_posicion_en_torre = _mid.position
	_dialogo.text = String(ENTREGA[1]) + _premios_hoja
	_premios_hoja = ""


## El recordatorio dice qué hueco del cuaderno sigue en blanco.
func _hueco_en_blanco() -> String:
	var faltan: Array = []
	for i in EncargoMarimanta.PASOS.size():
		if not Flags.i().tiene(String(EncargoMarimanta.PASOS[i])):
			faltan.append(["el mapa", "la planta", "la criatura"][i])
	if faltan.is_empty():
		return RECORDATORIO
	var ultimo: String = faltan.pop_back()
	var lista: String = ultimo if faltan.is_empty() else ", ".join(faltan) + " y " + ultimo
	return "Marimanta · Este hueco sigue en blanco: %s." % lista


func _montar_cofre_agua() -> void:
	_nodo_cofre_agua = COFRE_LEGENDARIO.instantiate() as Node3D
	if _sala_torre != null:
		_sala_torre.add_child(_nodo_cofre_agua)
		_nodo_cofre_agua.global_position = _sala_torre.punto("cofre_agua")
	else:
		_maqueta.torre.add_child(_nodo_cofre_agua)
		_nodo_cofre_agua.position = Vector3(-2.3, 0.0, -2.85)
	_cofre_agua = Cofre3D.en(_nodo_cofre_agua)
	Terreno3D.bloquear_celda(Terreno3D.celda_de(_nodo_cofre_agua.global_position), _nodo_cofre_agua)
	# 22/12/2026: el cofre del agua aparece al recoger el uniforme (antes, al entregar el trabajo de campo, que ahora es opcional).
	if Flags.i().tiene(EncargoMarimanta.COFRE_AGUA):
		_cofre_agua.abrir_ya()
		if not EncargoMarimanta.tiene_agua():
			EncargoMarimanta.dar_sello_agua()      # partida de antes de hoy: ese cofre daba el tintero y el agua no se había dado
	elif Flags.i().tiene(COFRE_UNIFORME):
		_cofre_agua.aparecer_ya()
	else:
		_cofre_agua.ocultar()
	# 22/12/2026: se apunta DESPUÉS de fijar su estado. Antes la sala lo tomaba por visible: se veía en el despacho sin poder abrirse antes del uniforme y, al cargar, él y el del uniforme
	# salían en el aula.
	if _sala_torre != null:
		_sala_torre.registrar(_nodo_cofre_agua, "cofre_agua")


func _ante_cofre_agua() -> bool:
	return _cofre_agua != null and not _cofre_agua.esta_oculto() and not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA) \
		and _en_planta_de("cofre_agua") \
		and _distancia_plana(_mid.position, _nodo_cofre_agua.global_position) < 1.65


func _en_ceremonia() -> bool:
	return (is_instance_valid(_ceremonia) and _ceremonia.activa) or (is_instance_valid(_hoja) and _hoja.activa)


func _abrir_cofre_agua() -> void:
	if _en_ceremonia() or _cofre_agua.estado_nombre() != &"cerrado":
		return
	# 22/12/2026 (Pablo: «el agua se obtenga en Monte Sumicio después del Canouro»): el cofre legendario da el SELLO DE AGUA, obligatorio para el camino de Gondemunde. El tintero que daba
	# desde el 20/12 es ahora el premio del trabajo de campo (`_dar_tintero`). Primero el sello y luego la flag: un guardado entre las dos no deja el cofre abierto sin el agua.
	EncargoMarimanta.dar_sello_agua()
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	_maqueta.abrir_camino_gondemunde()
	PlayLog.event("cofre_abierto", {"cofre": EncargoMarimanta.COFRE_AGUA, "objeto": "sello_agua", "calidad": "legendario"})
	_probar_agua = true
	var lanz := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanz != null and not lanz.lanzado.is_connected(_al_lanzar):
		lanz.lanzado.connect(_al_lanzar)
	Partida.autoguardar(get_tree(), "monte_sumicio_agua")
	# 31/12 (Pablo: «pulir el agua y como lo recibimos»): la ceremonia de los glifos, con el sello. Va DESPUÉS de dar el agua y guardar: cortarla a medias no deja el cofre abierto sin ella.
	_pagina_del_agua = -1
	_dialogo.text = ""
	_pista.text = ""
	var c := CeremoniaCofre3D.new()
	c.name = "CeremoniaAgua"
	c.sello = "agua"
	c.calidad = "legendario"
	c.camara_explicita = get_viewport().get_camera_3d()
	get_parent().add_child(c)           # la última del nivel: así su Esc llega antes que el del menú de pausa
	if c.iniciar(_nodo_cofre_agua, _cofre_agua, get_parent(), ""):
		_ceremonia = c
		_rotulos_ocultos = _sala_torre.find_children("*", "Label3D", true, false).filter(func(l: Node) -> bool: return (l as Label3D).visible)
		for l in _rotulos_ocultos:
			(l as Label3D).hide()
		c.terminada.connect(_tras_el_agua, CONNECT_ONE_SHOT)
	else:
		c.queue_free()                  # otra ceremonia en marcha: el cofre se abre sin ella
		_cofre_agua.abrir()
		_tras_el_agua()


func _tras_el_agua() -> void:
	if is_instance_valid(_ceremonia):
		_pagina_del_agua = _ceremonia.pagina_equipada
		_posicion_en_torre = _mid.position
		if _pagina_del_agua >= 0:
			Partida.autoguardar(get_tree(), "monte_sumicio_agua")      # con la página ya escrita
	_ceremonia = null
	for l in _rotulos_ocultos:
		if is_instance_valid(l):
			(l as Label3D).show()
	_rotulos_ocultos = []
	# El motivo de ir a Gondemunde va aquí y no solo en el encargo, que es opcional: quien no lo pida también tiene que saber adónde va y por qué (es la frase de `HiloDemo.CAMINO_TEXTO`).
	_dialogo.text = "Marimanta · El sello del agua. Ya está en tu libro: dibújalo como dibujas el fuego. Y la Historia se aprende donde ocurrió: ve a Gondemunde, por el camino al este de la cancela."
	if LeccionAgua.activa:
		_dialogo.text = "Marimanta · El sello del agua. Ya está en tu libro. Ven, fuera te enseño para qué sirve."


func _al_lanzar(elemento: String, _forma: String, _n: int) -> void:
	if elemento == "agua":
		_probar_agua = false


## 31/12/2026: la página del trabajo de campo, con el tintero.
func _dar_pagina() -> String:
	if not EncargoMarimanta.dar_pagina():
		return ""
	PlayLog.event("pagina_entregada", {})
	return "\n(Tu libro tiene una página más: tecla %d.)" % EncargoMarimanta.PAGINAS_CON_ENCARGO


## 22/12/2026: el tintero del trabajo de campo (opcional), que da Marimanta en mano. Devuelve lo que se añade al diálogo.
func _dar_tintero() -> String:
	var r: Dictionary = EncargoMarimanta.dar_tintero()
	if not bool(r["dado"]):
		return ""
	PlayLog.event("tintero_entregado", {"subio": bool(r["subio"])})
	return ("\n(Tu tinta máxima sube %d.)" % int(Tinta.por_tintero())) if bool(r["subio"]) else "\n(Tu tinta ya estaba al máximo.)"


func _entregar_uniforme() -> void:
	var estado := Estado.i()
	if not Atuendos.tiene(UNIFORME) and estado.agregar(UNIFORME) == 0:
		_dialogo.text = "Haz sitio en la mochila para recoger el uniforme."
		return
	Flags.i().poner(COFRE_UNIFORME)
	_cofre_uniforme.abrir()
	_cofre_agua.aparecer()      # 22/12/2026: tras el uniforme, el cofre legendario con el sello del agua (el encargo ya no lo da)
	PlayLog.event("cofre_abierto", {"cofre": COFRE_UNIFORME, "objeto": UNIFORME, "calidad": "epico"})
	if Atuendos.poner(_mid.pj, UNIFORME):
		_dialogo.text = "Has recogido el uniforme de Monte Sumicio. Junto a Marimanta ha aparecido otro cofre."
	else:
		_dialogo.text = "Marimanta · Ya eres alumna de la Torre Verde. Tienes el uniforme en el vestuario. Y ese otro cofre, a mi izquierda, es tuyo."
	Partida.autoguardar(get_tree(), "monte_sumicio_uniforme")


func _ante_cofre_uniforme() -> bool:
	return not Flags.i().tiene(COFRE_UNIFORME) and _en_planta_de("cofre_uniforme") and _distancia_plana(
		_mid.position, _cofre_uniforme.get_parent().global_position) < 1.65


func _cerca(marcador: Node3D) -> bool:
	return _distancia_plana(_mid.position, marcador.global_position) < 2.7


static func _distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _figura(nombre: String, c: Vector2i, oficio: int, padre: Node3D = null) -> VisualSumiciu:
	var figura := SUMICIU.instantiate() as VisualSumiciu
	figura.name = nombre
	figura.nombre_visible = nombre
	figura.oficio = oficio
	if oficio == 3:
		figura.estatura = 1.05
	var contenedor: Node = self if padre == null else padre
	contenedor.add_child(figura)
	figura.global_position = Maqueta.punto(c)
	# 12/12/2026 (revisión del pueblo, B7): el nombre sobre la cabeza era enorme (0,012 m por píxel) y tapaba la cancela. Más pequeño y con
	# contorno, para que se lea sin taparla.
	var rotulo := figura.get_node_or_null("Nombre") as Label3D
	if rotulo != null:
		rotulo.pixel_size = ROTULO_PIXEL
		rotulo.outline_size = 10
		rotulo.outline_modulate = Color(0.12, 0.10, 0.08, 0.85)
	return figura


const ROTULO_PIXEL := 0.0065


func _montar_hud() -> void:
	# 14/11 (playtest: «los textos quedan opacados abajo»): el diálogo va en la caja de pergamino (CajaDialogo); el objetivo, en una plaquita arriba
	# en el centro; la pista de la tecla, en otra plaquita abajo a la derecha, encima de la caja.
	_dialogo = CajaDialogo.new()
	_dialogo.dura_s = 12.0
	add_child(_dialogo)
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_objetivo = _plaquita(capa, 17, Control.PRESET_CENTER_TOP, Vector2(0, 14))
	_pista = _plaquita(capa, 17, Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -220))   # encima de la rueda de consumibles y, desde el 22/12, de la caja de diálogo de tres líneas, que la tapaba


## Una etiqueta con su fondo de pergamino que se ve solo cuando tiene texto.
func _plaquita(capa: CanvasLayer, tam: int, ancla: Control.LayoutPreset, margen: Vector2) -> Label:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja := PanelContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var papel := TemaInterfaz.caja_panel(TemaInterfaz.PERGAMINO_DIALOGO, Color("947047"), 1)
	papel.content_margin_left = 14.0
	papel.content_margin_right = 14.0
	papel.content_margin_top = 6.0
	papel.content_margin_bottom = 6.0
	caja.add_theme_stylebox_override("panel", papel)
	raiz.add_child(caja)
	caja.set_anchors_and_offsets_preset(ancla, Control.PRESET_MODE_MINSIZE)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH if ancla == Control.PRESET_CENTER_TOP else Control.GROW_DIRECTION_BEGIN
	caja.grow_vertical = Control.GROW_DIRECTION_END if ancla == Control.PRESET_CENTER_TOP else Control.GROW_DIRECTION_BEGIN
	caja.position += margen
	var etiqueta := Label.new()
	etiqueta.add_theme_font_override("font", TemaInterfaz.fuente())
	etiqueta.add_theme_font_size_override("font_size", tam)
	etiqueta.add_theme_color_override("font_color", Color("32271e"))
	caja.add_child(etiqueta)
	caja.hide()
	return etiqueta


## Las plaquitas se ven solo con texto (el texto lo pone `_physics_process`).
func _process(_delta: float) -> void:
	for l in [_objetivo, _pista]:
		if l != null:
			(l.get_parent() as Control).visible = l.text != ""
