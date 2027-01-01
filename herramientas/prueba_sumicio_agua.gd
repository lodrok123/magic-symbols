extends SceneTree
## 22/12/2026 (hilo de la demo, hito 6, segunda mitad): MONTE SUMICIO CON EL AGUA.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sumicio_agua.gd
## 1. El cofre legendario de Marimanta aparece al recoger el uniforme (no al entregar el encargo) y da el SELLO DE AGUA: flag global.sello.agua, elemento en el libro, camino abierto.
##    No da el tintero. Marimanta, antes del agua, manda al cofre y no empieza el encargo.
## 2. El tintero es el premio del trabajo de campo (opcional): lo da Marimanta al entregarlo, una vez, y no toca el agua.
## 3. El camino de Gondemunde: una salida al este de la cancela, fuera de la empalizada, alcanzable a pie, hacia Ruinas_01:desde_sumicio; SOLO existe con el agua. Su entrada de vuelta
##    `desde_gondemunde` existe siempre y se sale de ella a pie. Sin agua, pisar la casilla avisa de qué falta (el agua) y no viaja.
## 4. Los textos: el objetivo dice «abre el cofre legendario» hasta tener el agua, luego los pasos de la lección de Marimanta (01/01/2027) y, partida la peña, «toma el camino de Gondemunde»; nada habla del tintero en el cofre.
## 5. Guardar y cargar punto por punto (la ranura real de `Partida`, en una carpeta propia): tras el guardia, tras la audiencia, tras el uniforme (también guardada DENTRO de la torre, en el
##    despacho), con el cofre aparecido, con el agua, y volver a montar el nivel con el sello ya ganado (viaje: el libro se reinicia al montar y Sumicio no pasa por Puzle3D).
##    En cada uno: el nivel monta, se llega a pie a lo siguiente, nada del agua se pierde, y nunca queda abierto el cofre sin el agua.
## 6. El final de la primera ronda (31/12): tomar el camino de Gondemunde con el agua.
## Morir = cargar el último autoguardado (admisión, uniforme, agua): es el mismo camino que 5.

const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const CARPETA := "user://partidas_prueba_sumicio_agua/"
const ESPERA_MAX := 900          ## fotogramas hasta que el nivel está montado
const ESPERA_ASENTAR := 40
const FASE_AUDIENCIA := 2        ## Fase.AUDIENCIA de monte_sumicio_visita.gd (PORTON 0, ESCOLTA 1, AUDIENCIA 2)

var _fallos: int = 0
var _tintero_base: int = 0
var _texto_cofre: String = ""


func _initialize() -> void:
	_correr.call_deferred()


func _ok(texto: String, cond: bool, detalle: String = "") -> void:
	print(("OK    " if cond else "FALLO ") + texto + ((" · " + detalle) if detalle != "" and not cond else ""))
	if not cond:
		_fallos += 1


func _correr() -> void:
	Partida.carpeta = CARPETA
	Partida.AUTOGUARDADO = false
	await _nuevo_y_montar()
	await _flujo_completo()
	await _guardados()
	Partida.borrar(Partida.RANURA_AUTO)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# ---- utilidades -------------------------------------------------------------------------------------------------------------------

func _visita() -> Node:
	return current_scene.get_node("Visita")


func _maq() -> Node:
	return current_scene.get_node("Maqueta")


func _nuevo() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()


func _esperar_montado() -> void:
	var n: int = 0
	while n < ESPERA_MAX:
		await process_frame
		n += 1
		var v: Node = current_scene.get_node_or_null("Visita") if current_scene != null else null
		if v != null and v.get("_mid") != null and v.is_physics_processing():
			break
	for i in ESPERA_ASENTAR:
		await process_frame


func _nuevo_y_montar() -> void:
	_nuevo()
	change_scene_to_file(ESCENA)
	await process_frame
	await _esperar_montado()


## Monta el nivel de nuevo CON las flags y el estado de ahora (un viaje de ida y vuelta): el libro se reinicia al montar.
func _remontar() -> void:
	change_scene_to_file(ESCENA)
	await process_frame
	await _esperar_montado()


## Escribe la ranura de autoguardado con lo de ahora (y `pos` si se da), borra la partida de memoria y carga por el camino de «Continuar».
func _guardar_y_cargar(pos: Variant = null) -> void:
	var lanz: Node = get_first_node_in_group("spellcaster")
	var jug: Node = lanz.get("jugador")
	var mundo: Node = lanz.get("mundo")
	var pj_mundo: Node3D = mundo.get("_jugador") as Node3D
	var extra: Dictionary = Partida.extra_de(mundo, jug, mundo.call("_celda_de", pj_mundo.position))
	extra["punto"] = "auto"
	if pos != null:
		extra["posicion"] = pos
	_ok("   (guardar) la ranura se escribe", Partida.guardar(Partida.RANURA_AUTO, extra))
	_nuevo()
	Partida.preparar_carga(Partida.RANURA_AUTO)
	change_scene_to_file(ESCENA)
	await process_frame
	await _esperar_montado()


func _celda_mid() -> Vector2i:
	return Terreno3D.celda_de(_visita()._mid.position)


## Casillas a las que se llega a pie desde `desde` (la misma inundación que usa la maqueta para colocar el camino).
func _a_pie(desde: Vector2i) -> Dictionary:
	return _maq()._alcanzables(desde)


func _frente_puerta_torre() -> Vector2i:
	var v: Node = _visita()
	var casa: Node3D = _maq().torre
	var p: Vector3 = casa.to_global(v._hueco_puerta(casa) + Vector3.BACK * 0.76)
	return Terreno3D.celda_de(p)


func _junto_al_cofre_agua() -> void:
	var v: Node = _visita()
	v._mid.position = v._nodo_cofre_agua.global_position + Vector3(0, 0, 1.0)


func _esperar_cofre_listo() -> void:
	var v: Node = _visita()
	var n: int = 0
	while String(v._cofre_agua.estado_nombre()) == "apareciendo" and n < 600:
		await process_frame
		n += 1


## La ceremonia del cofre del agua (31/12): se deja correr y se pulsa «Continuar» en la lámina.
func _terminar_ceremonia() -> void:
	var v: Node = _visita()
	for i in 3000:
		var c: Variant = v._ceremonia
		if c == null or not is_instance_valid(c) or not c.activa:
			return
		if c.esperando_input:
			c.continuar()
		await process_frame


## Una página con solo el sello del agua, lanzada hacia el sur como con el libro. true si el hechizo salió.
func _tocar_agua() -> bool:
	var lz: Lanzador3D = get_first_node_in_group("spellcaster") as Lanzador3D
	lz.select_page(0)
	lz.clear_sequence()
	lz.place_element("agua")
	lz.cooldown_left[0] = 0.0
	lz.tinta.actual = lz.tinta.maxima
	for i in 60:
		await process_frame
	var salio: bool = lz.lanzar_pagina_ya(0, lz.jugador.position, Vector3.BACK)
	for i in 30:
		await process_frame
	return salio


# ---- 1 · 2 · 3 · 4: el flujo entero -----------------------------------------------------------------------------------------------

func _flujo_completo() -> void:
	var v: Node = _visita()
	var maq: Node = _maq()
	var cancela: Vector2i = _celda_de_nodo(maq.porton)
	_ok("3.0 sin agua no hay salida a Gondemunde", maq.salida_gondemunde == null and not EncargoMarimanta.tiene_agua())
	var c: Vector2i = maq.celda_gondemunde
	_ok("3.1 hay casilla para el camino", c.x >= 0, str(c))
	_ok("3.2 está al este de la cancela %s y cerca de su fila: %s" % [cancela, c], c.x > cancela.x and absi(c.y - cancela.y) <= 5)
	var centro: Vector3 = maq._anillo.get("centro", Vector3.ZERO)
	var radio: float = float(maq._anillo.get("radio", 0.0))
	var p: Vector3 = Terreno3D.centro_de(c, 0.0)
	_ok("3.3 fuera de la empalizada (a %.1f u del centro, radio %.1f)" % [Vector2(p.x - centro.x, p.z - centro.z).length(), radio], Vector2(p.x - centro.x, p.z - centro.z).length() > radio)
	_ok("3.4 se llega a pie desde la llegada (InicioFraga)", _a_pie(Terreno3D.celda_de(maq.inicio.global_position)).has(c))
	var entrada: Node = null
	for e in get_nodes_in_group("entrada_nivel"):
		if String(e.get("nombre")) == "desde_gondemunde":
			entrada = e
	_ok("3.5 existe la entrada de vuelta desde_gondemunde, y de ella se llega a la llegada (no queda encerrada)", entrada != null
		and _a_pie(Terreno3D.celda_de((entrada as Node3D).global_position)).has(Terreno3D.celda_de(maq.inicio.global_position)))
	# Sin agua: llegar al camino avisa y no viaja. Desde la lección de agua (01/01/2027) el camino lo cierra la peña: se avisa delante de ella.
	var ante: Vector2i = maq.CELDA_PENA + Vector2i(-1, 0)
	v._mid.position = Terreno3D.centro_de(ante, Terreno3D.y_pies(ante))
	await process_frame
	await process_frame
	_ok("3.6 sin agua, la casilla avisa de qué falta: «%s»" % v._dialogo.text, String(v._dialogo.text).contains("agua"))
	_ok("3.7 …y no hay nodo de salida que dispare nada", maq.salida_gondemunde == null and get_nodes_in_group("salida_nivel").all(
		func(s: Node) -> bool: return not String(s.get("destino")).begins_with("Ruinas_01")))
	# Audiencia y uniforme, de verdad dentro de la torre y en el despacho.
	v._entrar(maq.torre, true)
	v._sala_torre.ir_a_planta(4)
	_ok("1.0b antes del uniforme, el cofre legendario NO se ve en el despacho", not v._nodo_cofre_agua.is_visible_in_tree())
	for i in range(v.AUDIENCIA.size()):
		v._hablar_con_marimanta()
	_ok("1.0 la audiencia admite a Mid", Flags.i().tiene(v.ADMISION))
	_ok("1.1 antes del uniforme, el cofre legendario sigue oculto", v._cofre_agua.esta_oculto())
	v._mid.position = maq.cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	_ok("1.2 al recoger el uniforme aparece el cofre legendario", Flags.i().tiene(v.COFRE_UNIFORME) and not v._cofre_agua.esta_oculto())
	_ok("4.2 con el cofre sin abrir, el objetivo manda abrirlo: «%s»" % v._objetivo_libre(), v._objetivo_libre().to_lower().contains("cofre legendario"))
	# Marimanta antes del agua: manda al cofre y no empieza el encargo.
	v._marimanta_despues()
	_ok("1.3 Marimanta, antes del agua, manda al cofre: «%s»" % v._dialogo.text, String(v._dialogo.text).contains("cofre") and not EncargoMarimanta.recibido())
	await _esperar_cofre_listo()
	_tintero_base = Mejoras.nivel(Tinta.MEJORA_TINTERO)
	_junto_al_cofre_agua()
	_ok("1.4 junto al cofre se puede abrir", v._ante_cofre_agua())
	_ok("1.5 aún sin agua en el libro", not Repertoire.element_active("agua") and not EncargoMarimanta.tiene_agua())
	v._interactuar()
	await _terminar_ceremonia()
	_texto_cofre = String(v._dialogo.text)
	_ok("1.6 el cofre se abre y queda su flag", Flags.i().tiene(EncargoMarimanta.COFRE_AGUA))
	_ok("1.7 da el sello de agua (flag global.sello.agua) y el agua entra en el libro", EncargoMarimanta.tiene_agua() and Repertoire.element_active("agua"))
	_ok("1.8 NO da el tintero", Mejoras.nivel(Tinta.MEJORA_TINTERO) == _tintero_base and not Flags.i().tiene(EncargoMarimanta.TINTERO))
	_ok("3.8 con el agua se abre el camino: salida a Ruinas_01:desde_sumicio en la casilla %s" % c, maq.salida_gondemunde != null
		and String(maq.salida_gondemunde.destino) == "Ruinas_01:desde_sumicio" and (maq.salida_gondemunde.celdas as Array).has(c), str(maq.salida_gondemunde))
	_ok("4.3 con el agua, aún en la torre, el objetivo es salir con Marimanta: «%s»" % v._objetivo_libre(), v._objetivo_libre() == "Sal con Marimanta.")
	# El primer uso: se recuerda que se puede dibujar, se lanza un toque de agua con el libro y el aviso se va.
	await process_frame
	await process_frame
	_ok("1.9 con el agua recién ganada se lee cómo dibujarla: «%s»" % v._pista.text, String(v._pista.text).contains("libro"))
	_ok("1.9b el toque de agua sale dentro del despacho", await _tocar_agua())
	_ok("1.9c …y el aviso se va", not v._probar_agua)
	v._salir()
	await process_frame
	# No se exige charco: la aldea está en alto (Lanzador3D._agua_o_hielo_en_altura) y el suelo de la torre es de la sala, no del terreno. En ninguno de los dos queda mojado.
	_ok("1.9d fuera, en la aldea, el toque de agua también sale", await _tocar_agua())
	_ok("3.9 al abrir el cofre Marimanta la lleva fuera (el motivo de ir a Gondemunde lo dice al partirse la peña: prueba_leccion_agua 2.13)", _texto_cofre.contains("fuera te enseño"), _texto_cofre)
	# El encargo es opcional y da el tintero.
	for i in range(v.ENCARGO.size()):
		v._marimanta_despues()
	_ok("2.1 el encargo se recibe (opcional)", EncargoMarimanta.recibido())
	_ok("2.2b fuera, lo primero es la lección: «%s»" % v._objetivo_libre(), v._objetivo_libre() == "Apaga las tres lumbres.")
	for paso in ["montesumicio.leccion.apagar", "montesumicio.leccion.llenar", "montesumicio.leccion.partir"]:
		Flags.i().poner(paso)
	_ok("2.2 con la lección hecha y el encargo a medias el objetivo sigue siendo el camino: «%s»" % v._objetivo_libre(), v._objetivo_libre().contains("Gondemunde") and v._objetivo_libre().contains("opcional"))
	for f in EncargoMarimanta.PASOS:
		Flags.i().poner(String(f))
	EncargoMarimanta.sincronizar()
	_ok("2.3 listo para entregar", EncargoMarimanta.listo_para_entregar())
	for i in range(v.ENTREGA.size()):
		v._marimanta_despues()
	_ok("2.4 entregado: la flag y el tintero (+tinta)", Flags.i().tiene(EncargoMarimanta.ENTREGADO) and Flags.i().tiene(EncargoMarimanta.TINTERO)
		and Mejoras.nivel(Tinta.MEJORA_TINTERO) == _tintero_base + 1, "tintero %d → %d" % [_tintero_base, Mejoras.nivel(Tinta.MEJORA_TINTERO)])
	v._marimanta_despues()
	_ok("2.5 hablar otra vez no da otro tintero", Mejoras.nivel(Tinta.MEJORA_TINTERO) == _tintero_base + 1)
	_ok("2.6 el agua sigue ahí", EncargoMarimanta.tiene_agua() and maq.salida_gondemunde != null)


func _celda_de_nodo(n: Node3D) -> Vector2i:
	return Terreno3D.celda_de(n.global_position)


# ---- 5: guardar y cargar punto por punto ---------------------------------------------------------------------------------------------

func _guardados() -> void:
	var inicio: Vector3
	# P1 · Tras hablar con el guardia (la cancela se abrió), con Mid dentro del poblado o aún fuera.
	await _nuevo_y_montar()
	var v: Node = _visita()
	var maq: Node = _maq()
	inicio = v._mid.position
	Flags.i().poner(v.PORTON_ABIERTO)
	await _guardar_y_cargar(maq.porton.global_position + Vector3(0, 0, -2.0))
	v = _visita()
	_ok("5.1 tras el guardia (dentro de la cancela): carga en AUDIENCIA con la cancela abierta", int(v._fase) == FASE_AUDIENCIA and _maq().porton_abierto())
	_ok("5.1b …y se llega a pie a la puerta de la torre", _a_pie(_celda_mid()).has(_frente_puerta_torre()))
	_ok("5.1c …sin el cofre del agua ni el agua", v._cofre_agua.esta_oculto() and not EncargoMarimanta.tiene_agua() and _maq().salida_gondemunde == null)
	await _guardar_y_cargar(inicio)
	v = _visita()
	_ok("5.2 tras el guardia (fuera, al pie del camino): AUDIENCIA, cancela abierta y puerta de la torre alcanzable", int(v._fase) == FASE_AUDIENCIA and _maq().porton_abierto()
		and _a_pie(_celda_mid()).has(_frente_puerta_torre()))
	# P2 · Tras la audiencia.
	Flags.i().poner(v.ADMISION)
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	v = _visita()
	_ok("5.3 tras la audiencia: carga libre, cofre del agua oculto, puerta de la torre alcanzable", int(v._fase) != FASE_AUDIENCIA and v._cofre_agua.esta_oculto()
		and _a_pie(_celda_mid()).has(_frente_puerta_torre()))
	# P3 · Tras el uniforme (cofre del agua aparecido, sin abrir).
	Flags.i().poner(v.COFRE_UNIFORME)
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	v = _visita()
	_ok("5.4 tras el uniforme: el cofre del agua está visible y sin abrir, y no hay agua", not v._cofre_agua.esta_oculto() and not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA)
		and not EncargoMarimanta.tiene_agua() and _maq().salida_gondemunde == null)
	_ok("5.4b …y la puerta de la torre se alcanza", _a_pie(_celda_mid()).has(_frente_puerta_torre()))
	v._entrar(_maq().torre, true)
	_ok("5.4c …y en el aula no se ve ninguno de los dos cofres del despacho", not v._nodo_cofre_agua.is_visible_in_tree() and not (_maq().cofre as Node3D).is_visible_in_tree())
	v._sala_torre.ir_a_planta(4)
	_ok("5.4d …y arriba sí", v._nodo_cofre_agua.is_visible_in_tree() and (_maq().cofre as Node3D).is_visible_in_tree())
	v._salir()
	# P3b · Guardado DENTRO de la torre, en el despacho, junto al cofre del agua.
	var despacho: Vector3 = v._nodo_cofre_agua.global_position + Vector3(0, 0, 1.0)
	await _guardar_y_cargar(despacho)
	v = _visita()
	_ok("5.5 guardado en el despacho: se carga FUERA de la torre (las cinco plantas comparten casillas), con la puerta delante", v._interior == null
		and _a_pie(_celda_mid()).has(_frente_puerta_torre()), str(_celda_mid()))
	_ok("5.5b …y el cofre del agua sigue ahí para abrirlo", not v._cofre_agua.esta_oculto() and not Flags.i().tiene(EncargoMarimanta.COFRE_AGUA))
	# P4 · El cofre abierto, con el agua; luego se carga y se vuelve a montar (viaje).
	await _esperar_cofre_listo()
	_junto_al_cofre_agua()
	v._interactuar()
	await _terminar_ceremonia()
	_ok("5.6 se abre el cofre y hay agua", Flags.i().tiene(EncargoMarimanta.COFRE_AGUA) and EncargoMarimanta.tiene_agua() and Repertoire.element_active("agua"))
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	v = _visita()
	_ok("5.7 cargar con el agua: sello y flag siguen, el agua está en el libro, el cofre abierto y el camino abierto", EncargoMarimanta.tiene_agua() and Repertoire.element_active("agua")
		and Flags.i().tiene(EncargoMarimanta.COFRE_AGUA) and _maq().salida_gondemunde != null)
	_ok("5.7b …y se llega a pie al camino de Gondemunde desde donde se cargó", _a_pie(_celda_mid()).has(_maq().celda_gondemunde))
	await _final_de_la_ronda()
	# Con la build acabando en Gondemunde (la ronda siguiente), la misma casilla viaja.
	HiloDemo.fin_de_prueba = HiloDemo.FIN_RUINAS01
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	_ok("3.10 si la build acaba en Gondemunde, el camino es una salida que viaja", _maq().salida_gondemunde != null and _maq().salida_gondemunde.get_script() != FinDemo.FinSalida)
	await _andar_hasta_gondemunde()
	HiloDemo.fin_de_prueba = ""
	# Viaje: se monta otra vez con las flags de ahora; `aplicar_progresion` deja el libro con solo el fuego y Sumicio no pasa por Puzle3D.
	await _remontar()
	v = _visita()
	var en_ruta: bool = Niveles.RUTA_DEMO.any(func(t: Array) -> bool: return String(t[1]) == "a_guardabosques")
	_ok("3.11 la salida al puesto viejo solo está si la ruta pasa por ella", (current_scene.get_node_or_null("a_guardabosques") != null) == en_ruta)
	var lleg: Vector3 = (current_scene.get_node(HiloDemo.ENTRADA_DESDE_GONDEMUNDE) as Node3D).global_position
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.3
	forma.transform.origin = lleg + Vector3(0.0, 0.7, 0.0)
	for i in 3:
		await physics_frame
	var choques: Array = root.world_3d.direct_space_state.intersect_shape(forma).filter(func(x: Dictionary) -> bool: return not v._mid.is_ancestor_of(x.collider))
	_ok("3.13 al volver de Gondemunde no se aparece dentro de una roca", choques.is_empty(), "%s %s" % [Terreno3D.celda_de(lleg), choques.map(func(x: Dictionary) -> String: return str(x.collider))])
	_ok("5.8 volver a Monte Sumicio con el sello ganado: el libro tiene el agua y el camino sigue abierto", Repertoire.element_active("agua") and _maq().salida_gondemunde != null)
	# Partida de antes de hoy: el cofre estaba abierto (con el tintero) y el agua no se dio.
	_nuevo()
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	await _remontar()
	_ok("5.9 un cofre ya abierto sin el sello (partida de antes de hoy) lo recibe al montar", EncargoMarimanta.tiene_agua() and Repertoire.element_active("agua") and _maq().salida_gondemunde != null)


## ANDANDO con las teclas de verdad desde la cancela hasta el camino de Gondemunde: se llega y la salida se dispara (el viaje no se hace: se le cambia el destino por uno que no existe).
## 31/12/2026 (Pablo: la primera ronda del playtest acaba en Monte Sumicio): se anda hasta el camino con la constante de la build, sale el final y no se viaja; «Continuar» deja
## a la jugadora en el camino sin repetirlo solo, y volviendo a pisarlo sale otra vez.
func _final_de_la_ronda() -> void:
	_ok("6.0 la build acaba en Monte Sumicio y el camino es el final", HiloDemo.acaba_en(HiloDemo.FIN_SUMICIO) and _maq().salida_gondemunde.get_script() == FinDemo.FinSalida)
	_ok("6.1 antes de llegar no ha salido", not FinDemo.en_marcha and not FinDemo.terminada())
	await _andar_hasta_gondemunde()
	_ok("6.2 al tomar el camino sale «Fin de la demo» de Sumicio", FinDemo.en_marcha and FinDemo.fin_actual == HiloDemo.FIN_SUMICIO and FinDemo.terminada(HiloDemo.FIN_SUMICIO)
		and FinDemo.rotulo != null and FinDemo.rotulo.text == FinDemo.TITULO)
	_ok("6.3 …y no se viaja a Gondemunde", not Niveles.en_curso and current_scene.get_node_or_null("Visita") != null)
	await _guardar_y_cargar(_visita()._mid.global_position)
	for i in 90:
		await process_frame
	_ok("6.4 «Continuar» la deja en el camino, con el agua, y el final no se repite solo", maxi(absi(_celda_mid().x - _maq().celda_gondemunde.x), absi(_celda_mid().y - _maq().celda_gondemunde.y)) <= 1 and EncargoMarimanta.tiene_agua()
		and FinDemo.terminada(HiloDemo.FIN_SUMICIO) and not FinDemo.en_marcha and int(_maq().salida_gondemunde.veces) == 0, str(_celda_mid()))
	_ok("6.5 …y desde ahí se vuelve a pie al poblado", _a_pie(_celda_mid()).has(_frente_puerta_torre()))
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	await _andar_hasta_gondemunde()
	_ok("6.6 volviendo a tomarlo, sale otra vez", FinDemo.en_marcha and FinDemo.fin_actual == HiloDemo.FIN_SUMICIO)


func _andar_hasta_gondemunde() -> void:
	var v: Node = _visita()
	var maq: Node = _maq()
	var salida: SalidaNivel3D = maq.salida_gondemunde
	# La peña que cierra el camino (01/01/2027): partirla con hechizos lo mide prueba_leccion_agua; aquí, lo que pasa después. Queda apuntada en la partida.
	var leccion: Node = current_scene.get_node_or_null("LeccionAguaExterior")
	if leccion != null and is_instance_valid(leccion.pena) and not leccion.pena.roto_ya:
		leccion.pena.calentar()
		leccion.pena.romper()
		for k in 60:
			await process_frame
	var destino: String = salida.destino
	salida.destino = "NoExiste:nada"
	var vetadas: Dictionary = {}      # donde el cuerpo se queda enganchado aunque la casilla cuente como libre: se rodea, como haría quien juega
	var parada: int = 0
	var ruta: Array[Vector2i] = _camino_a_pie(_celda_mid(), maq.celda_gondemunde, vetadas)
	var t0: int = Time.get_ticks_msec()
	var i: int = 0
	var n: int = 0
	while i < ruta.size() and salida.veces == 0 and n < 3600:
		var meta: Vector3 = Terreno3D.centro_de(ruta[i], 0.0)
		var d: Vector3 = meta - v._mid.position
		d.y = 0.0
		if d.length() < 0.5:
			i += 1
			parada = 0
			continue
		var antes: Vector3 = v._mid.position
		_teclas(d)
		await process_frame
		n += 1
		parada = parada + 1 if antes.distance_to(v._mid.position) < 0.005 else 0
		if parada > 45:
			vetadas[ruta[i]] = true
			ruta = _camino_a_pie(_celda_mid(), maq.celda_gondemunde, vetadas)
			i = 0
			parada = 0
	_teclas(Vector3.ZERO)
	for k in 8:
		await process_frame
	_ok("3.12 ANDANDO desde dentro de la cancela se llega al camino y la salida se dispara", salida.veces > 0, "paso %d de %d, casilla %s, %d ms" % [i, ruta.size(), _celda_mid(), Time.get_ticks_msec() - t0])
	print("   casillas rodeadas: ", vetadas.keys())
	salida.destino = destino


func _camino_a_pie(desde: Vector2i, hasta: Vector2i, vetadas: Dictionary) -> Array[Vector2i]:
	var de: Dictionary = {desde: desde}
	var cola: Array[Vector2i] = [desde]
	while not cola.is_empty() and not de.has(hasta):
		var c: Vector2i = cola.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not de.has(n) and not vetadas.has(n) and Terreno3D.en_mapa(n) and not Terreno3D.bloqueada(n) and not Terreno3D.es_vacio(n) and absi(Terreno3D.altura_en(n) - Terreno3D.altura_en(c)) <= 1:
				de[n] = c
				cola.append(n)
	var r: Array[Vector2i] = []
	var c2: Vector2i = hasta
	while de.has(c2) and c2 != desde:
		r.push_front(c2)
		c2 = de[c2]
	return r


## WASD hacia `d` (la cámara de Sumicio mira al norte: W es -z y D es +x).
func _teclas(d: Vector3) -> void:
	for t in [[KEY_W, d.z < -0.2], [KEY_S, d.z > 0.2], [KEY_A, d.x < -0.2], [KEY_D, d.x > 0.2]]:
		var k := InputEventKey.new()
		k.keycode = t[0]
		k.physical_keycode = t[0]
		k.pressed = t[1]
		Input.parse_input_event(k)
