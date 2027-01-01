extends SceneTree
## RECORRIDO COMPLETO de Monte Sumicio (13/11/2026; puesto al día el 22/12/2026 con la ruta de la demo), con las salidas de verdad (Niveles.ir_a con su fundido):
##   partida nueva en BosqueProto02 (el bosque de la ruta desde el 16/12) → pisar su salida (82,2) → Monte Sumicio: guardia, escolta, audiencia, uniforme,
##   encargo → pisar la salida `a_fraga` (al sur de InicioFraga; ya no se usa E) → BosqueProto02 en su entrada (82,5) → cartografiar andando hasta la META
##   (Cartografia.META), planta y nido con E → GUARDAR, vaciar todo y CARGAR (el encargo sigue igual) → pisar la salida otra vez → Marimanta recibe el
##   trabajo → tintero (+20 de tinta máxima). 22/12/2026: el cofre legendario de Marimanta aparece con el uniforme y da el SELLO DE AGUA (se da por abierto a mano en 4.2c; el cofre de verdad
##   lo prueba prueba_sumicio_agua.gd); el trabajo de campo es opcional y su tintero lo da ella en mano. Al volver a Sumicio, el agua sigue en el libro.
##   godot --headless --path . --script res://herramientas/prueba_recorrido_sumicio.gd
## No toca las ranuras del jugador: guarda en user://prueba_recorrido_sumicio/.
## Dónde COLOCA a la jugadora (teletransporte, como siempre en esta prueba; lo demás lo hace el juego): en las casillas de las dos salidas (para pisarlas),
## junto al guardia, detrás del guardia en la escolta (cada fotograma), junto a la puerta de la torre y a Marimanta/cofres, en la salida del aula y en
## InicioFraga, una a una por las casillas que cartografía, junto al helecho y al nido, y junto al cofre legendario. Los diálogos se pasan con `_interactuar()`.

const RANURA := 7
const SALIDA_SUMICIO := Vector2i(82, 2)    ## en BosqueProto02 (mapa BosqueProto02.txt:222, a_salida_2)
const ENTRADA_BOSQUE := Vector2i(82, 5)    ## la entrada desde_proto02 donde se aparece al volver de Sumicio
const PASO_CARTOGRAFIA := 2                ## de dos en dos casillas: el radio de vista es 2,6 y la prueba tardaba demasiado casilla a casilla
const MAX_FOTOGRAMAS_PASO := 3000
const MAX_MS_VIAJE := 240000        ## 22/12: ms de reloj. El nivel carga en un hilo (Sumicio, ~35 s) y sin ventana 3000 fotogramas pasaban antes: la prueba se rendía a media carga

var _fallos := 0
var _paso := 0
var _f := 0
var _espera := 0
var _hoja_desde := 0
var _viaje_ms := 0
var _camino: Array = []
var _celda_pendiente := Vector2i(-1, -1)
var _nivel_antes := ""
var _salida_sumicio: SalidaNivel3D = null
var _tintero_antes := 0


func _initialize() -> void:
	Partida.carpeta = "user://prueba_recorrido_sumicio"
	Flags.nuevo()
	Misiones.nuevo()
	change_scene_to_file(Niveles.ESCENAS["BosqueProto02"])     # 22/12: el bosque de la ruta (antes Bosque_02, que ya no está en ella)


func _ok(cond: bool, texto: String) -> void:
	print(("OK    " if cond else "FALLO ") + texto)
	if not cond:
		_fallos += 1


func _fin() -> void:
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# --- Ayudas ---

func _jug() -> Node3D:
	for n in current_scene.get_children():
		if n is Jugador3D:
			return n
	return null


func _celda() -> Vector2i:
	var j := _jug()
	return Terreno3D.celda_de(j.global_position) if j else Vector2i(-999, -999)


func _poner(p: Vector3) -> void:
	var j := _jug()
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
	j.position = p
	j.pj.position = p


func _poner_celda(c: Vector2i) -> void:
	_poner(Terreno3D.centro_de(c, Terreno3D.y_pies(c)))


func _pulsar_e() -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_E
	k.physical_keycode = KEY_E
	k.pressed = true
	Input.parse_input_event(k)
	var s := InputEventKey.new()
	s.keycode = KEY_E
	s.physical_keycode = KEY_E
	s.pressed = false
	Input.parse_input_event(s)


func _escena() -> String:
	return current_scene.scene_file_path if current_scene else ""


## Casillas a pie desde `desde` (sin puzles: lo bloqueado, el vacío y el agua no se pisan).
func _a_pie(desde: Vector2i) -> Dictionary:
	var cola: Array = [desde]
	var vistas := {desde: desde}
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if not vistas.has(n) and not Terreno3D.bloqueada(n) and not Terreno3D.es_vacio(n) and not Terreno3D.es_agua(n):
				vistas[n] = c
				cola.append(n)
	return vistas


## Espera a que cargue otra escena tras pulsar E en una salida.
func _esperar_viaje(hacia: String) -> bool:
	if _escena() != hacia or Niveles.en_curso:
		_espera = 0
		if _viaje_ms == 0:
			_viaje_ms = Time.get_ticks_msec()
		if Time.get_ticks_msec() - _viaje_ms > MAX_MS_VIAJE:
			_ok(false, "el viaje a %s no llegó (escena %s)" % [hacia, _escena()])
			_fin()
		return false
	_viaje_ms = 0
	if _espera < 60:          # que la escena nueva acabe de montarse
		_espera += 1
		return false
	_espera = 0
	return true


# --- El recorrido ---

func _process(_d: float) -> bool:
	_f += 1
	if _f < 4:
		return false
	_f = 0
	match _paso:
		0:  # Bosque 02 recién montado
			_espera += 1
			if _espera < 30:
				return false
			_espera = 0
			_inicio_bosque()
		1:  # pisar la salida a Monte Sumicio (nace desarmada y se arma al estar Mid fuera de ella: el paso 0 ya la dejó armada)
			if _salida_sumicio == null:
				_fin()
				return false
			_pisar(_salida_sumicio)
		2:
			if not _esperar_viaje(Niveles.ESCENAS["MonteSumicio"]):
				return false
			_llegada_sumicio()
		3:
			if not _escolta():
				return false
		4:  # entrar en la Torre Verde por su puerta (14/11: la audiencia es dentro)
			var v: Node = current_scene.get_node("Visita")
			if v._interior == null:
				var torre: Node3D = current_scene.get_node("Maqueta").torre
				_poner(torre.to_global(v._hueco_puerta(torre) + Vector3(0, 0, 0.1)))
				_espera += 1
				if _espera > 400:
					_ok(false, "4.0 la puerta de la torre no lleva a la sala")
					_fin()
				return false
			if v._en_transicion:
				return false
			_espera = 0
			_ok(v._interior.torre, "4.0 la puerta animada de la torre lleva a su sala")
			var en_muro: Array = []
			for sitio in v._interior.PUNTOS:
				if v._interior.es_muro(v._interior.PUNTOS[sitio]):
					en_muro.append(sitio)
			_ok(en_muro.is_empty(), "4.0b nada de la sala queda dentro del muro %s" % str(en_muro))
			var cofre: Node3D = current_scene.get_node("Maqueta").cofre
			# 14/11: se entra al AULA y la audiencia es en el DESPACHO (planta 4): abajo no se ve el cofre del uniforme.
			_ok(not cofre.is_visible_in_tree(), "4.0c al entrar (aula) el cofre del uniforme no se ve: está en el despacho")
			_ok(int(v._interior.planta) == 0, "4.0d se entra por la planta baja")
			v._interior.ir_a_planta(v._interior.planta_de("cofre_uniforme"))
			_ok(cofre.is_visible_in_tree() and v._interior.contiene(Terreno3D.celda_de(cofre.global_position)),
				"4.0e en el despacho el cofre del uniforme se ve dentro de la sala")
			_audiencia_y_encargo()
		5:  # salir de la torre por su salida y ponerse en InicioFraga
			var v: Node = current_scene.get_node("Visita")
			if v._interior != null:
				# Se baja al aula: arriba el sur es muro y no hay puerta por la que salir.
				if v._interior.torre and int(v._interior.planta) != 0:
					v._interior.ir_a_planta(0)
				_poner(Terreno3D.centro_de(v._interior.centro + v._interior.salida, Terreno3D.alto_suelo) + Vector3(0, 0, 0.6))
				return false
			if v._en_transicion:
				return false
			_poner(current_scene.get_node("Maqueta").inicio.global_position)
			_espera = 0
		6:  # bajar por el camino de tierra: pisar la salida a_fraga (ya armada: Mid lleva unos pasos fuera de ella)
			var mq: Node = current_scene.get_node("Maqueta")
			_espera += 1
			if _espera < 6:
				return false
			_espera = 0
			var sf: SalidaNivel3D = mq.salida_fraga
			_ok(sf != null and sf.destino == "BosqueProto02:desde_proto02", "5.1 la salida a_fraga lleva a BosqueProto02:desde_proto02: %s" % (sf.destino if sf != null else "no hay salida"))
			if sf == null:
				_fin()
				return false
			_pisar(sf)
		7:
			if not _esperar_viaje(Niveles.ESCENAS["BosqueProto02"]):
				return false
			_ok(_celda() == ENTRADA_BOSQUE, "6.1 al bajar de Sumicio Mid aparece en la entrada desde_proto02 %s: %s" % [ENTRADA_BOSQUE, _celda()])
			_ok(Cartografia.nivel == "BosqueProto02", "6.1b el mapa es el del bosque de la ruta: %s" % Cartografia.nivel)
			_ok(Cartografia.desbloqueado(), "6.2 el mapa ya está desbloqueado")
			var a_pie := _a_pie(ENTRADA_BOSQUE)
			var reglas: Node = _reglas()
			_ok(a_pie.has(reglas.celda_planta) and a_pie.has(reglas.celda_criatura), "6.3 desde la entrada se llega a pie a la planta %s y al nido %s" % [reglas.celda_planta, reglas.celda_criatura])
			_camino = []
			for c in a_pie.keys():
				if c.x % PASO_CARTOGRAFIA == 0 and c.y % PASO_CARTOGRAFIA == 0:
					_camino.append(c)
			_espera = 0
		8:  # cartografiar ANDANDO: Mid recorre casillas y el nivel registra en su sondeo
			# 11/12 (revisión A1): una casilla cada vez y se espera a que el sondeo del nivel (cada 0,1 s) la apunte. Antes se ponían 3 por
			# paso y el sondeo se saltaba casi todas: se acababan las casillas en el 51 % y fallaba todo lo que venía detrás.
			if Cartografia.porcentaje() < Cartografia.META and (not _camino.is_empty() or _celda_pendiente != Vector2i(-1, -1)):
				if _celda_pendiente != Vector2i(-1, -1) and Cartografia.jugador != _celda_pendiente:
					_espera += 1
					if _espera < 60:
						return false
				_espera = 0
				_celda_pendiente = Vector2i(-1, -1)
				if not _camino.is_empty():
					_celda_pendiente = _camino.pop_front()
					_poner_celda(_celda_pendiente)
				return false
			_ok(Cartografia.porcentaje() >= Cartografia.META, "7.1 andando se cartografía el %d %% (hay %d %%)" % [Cartografia.META, Cartografia.porcentaje()])
		9:  # planta y nido con E (11/12: se deja asentar a Mid unos pasos antes de pulsar)
			var c_planta: Vector2i = _reglas().celda_planta
			_poner(Terreno3D.centro_de(c_planta, Terreno3D.y_pies(c_planta)) + Vector3(1.2, 0, 0))
			_espera += 1
			if _espera < 6:
				return false
			_espera = 0
			_pulsar_e()
		10:
			if _espera == 0:
				_ok(Flags.i().tiene(EncargoMarimanta.PLANTA), "8.1 E junto al helecho lo anota en el herbario")
			var c_nido: Vector2i = _reglas().celda_criatura
			_poner(Terreno3D.centro_de(c_nido, Terreno3D.y_pies(c_nido)) + Vector3(1.2, 0, 0))
			_espera += 1
			if _espera < 6:
				return false
			_espera = 0
			_pulsar_e()
		11:
			_ok(Flags.i().tiene(EncargoMarimanta.CRIATURA), "8.2 E junto al nido lo registra en el bestiario")
			_ok(EncargoMarimanta.listo_para_entregar(), "8.3 el encargo está listo para entregar")
			_guardar_y_cargar()
		12:  # volver a Sumicio por la salida de verdad (ya armada: Mid ha estado fuera de ella)
			_salida_sumicio = _buscar_salida_sumicio()
			_ok(_salida_sumicio != null, "10.0 tras cargar sigue la salida a Monte Sumicio en el bosque")
			if _salida_sumicio == null:
				_fin()
				return false
			# La lección de agua, hecha (01/01/2027): mientras está a medias Marimanta espera fuera y en el despacho no hay a quién entregar. La lección la mide prueba_leccion_agua.
			for paso in ["montesumicio.leccion.apagar", "montesumicio.leccion.llenar", "montesumicio.leccion.partir"]:
				Flags.i().poner(paso)
			_pisar(_salida_sumicio)
		13:
			if not _esperar_viaje(Niveles.ESCENAS["MonteSumicio"]):
				return false
			var v: Node = current_scene.get_node("Visita")
			if v._interior == null or v._en_transicion:
				var torre: Node3D = current_scene.get_node("Maqueta").torre
				_poner(torre.to_global(v._hueco_puerta(torre) + Vector3(0, 0, 0.1)))
				_espera = 60
				return false
			# La entrega es en el despacho, como la audiencia.
			v._interior.ir_a_planta(v._interior.planta_de("marimanta"))
			_entrega()
		14:
			# La hoja se cose en el libro delante de Marimanta (01/01/2027): lo entregado se mira cuando acaba.
			if current_scene.get_node("Visita")._en_ceremonia() and Time.get_ticks_msec() - _hoja_desde < 60000:
				return false
			_ok(Flags.i().tiene(EncargoMarimanta.ENTREGADO), "11.1 Marimanta recibe el trabajo de campo")
			_ok(Flags.i().tiene(EncargoMarimanta.TINTERO), "11.2 Marimanta da el tintero en mano (22/12: premio del encargo opcional; ya no hay cofre para él)")
			_ok(Flags.i().tiene(EncargoMarimanta.COFRE_AGUA), "12.1 el cofre del agua sigue abierto al volver a Sumicio")
			_ok(Mejoras.nivel(Tinta.MEJORA_TINTERO) == _tintero_antes + 1, "12.2 Marimanta da un tintero (%d → %d)" % [_tintero_antes, Mejoras.nivel(Tinta.MEJORA_TINTERO)])
			_ok(is_equal_approx(Tinta.por_tintero(), 20.0), "12.2b un tintero son +20 de tinta máxima: %s" % Tinta.por_tintero())
			_ok(Repertoire.active_elements().has("agua"), "12.2c el agua sigue en el libro tras viajar y volver (Sumicio no pasa por Puzle3D: la rearma la visita)")
			_ok(Misiones.i().estado(EncargoMarimanta.MISION) == "completa", "12.3 «Trabajo de campo» completa en el diario")
			_fin()
			return true
	_paso += 1
	return false


func _inicio_bosque() -> void:
	_ok(_escena() == Niveles.ESCENAS["BosqueProto02"], "0.1 la partida nueva empieza en BosqueProto02 (el bosque de la ruta)")
	print("   Mid empieza en %s" % _celda())
	_salida_sumicio = _buscar_salida_sumicio()
	_ok(_salida_sumicio != null, "0.2 hay salida a MonteSumicio:desde_fraga en el bosque")
	if _salida_sumicio != null:
		_ok(_salida_sumicio.celdas.has(SALIDA_SUMICIO), "0.3 la salida incluye la casilla %s: %s" % [SALIDA_SUMICIO, str(_salida_sumicio.celdas)])
	_ok(_reglas() != null, "0.4 el nodo del encargo (EncargoMarimanta) está en el bosque")
	_ok(Cartografia.nivel == "BosqueProto02" and not Cartografia.desbloqueado() and Cartografia.porcentaje() == 0, "0.5 el mapa es el del bosque y está bloqueado al empezar")


func _reglas() -> Node:
	return current_scene.get_node_or_null("EncargoMarimanta")


## La salida del bosque que lleva a Monte Sumicio, o null.
func _buscar_salida_sumicio() -> SalidaNivel3D:
	for n in current_scene.find_children("*", "SalidaNivel3D", true, false):
		if String((n as SalidaNivel3D).destino).begins_with("MonteSumicio"):
			return n as SalidaNivel3D
	return null


## Pisa una salida: coloca a Mid en su primera casilla (y pulsa E si la salida es de modo usar).
func _pisar(s: SalidaNivel3D) -> void:
	_poner_celda(s.celdas[0] as Vector2i)
	if s.modo == SalidaNivel3D.MODO_USAR:
		_pulsar_e()


func _llegada_sumicio() -> void:
	var maq: Node = current_scene.get_node("Maqueta")
	_ok(Terreno3D.celda_de(_jug().global_position) == Terreno3D.celda_de(maq.inicio.global_position), "2.1 la salida norte lleva a Monte Sumicio (InicioFraga)")
	# 14/11: la cancela de la empalizada está cerrada hasta que el guardia da paso: sus dos hojas y su cuerpo de choque (colisión por malla).
	_ok(maq._hojas.size() == 2 and not maq.porton_abierto() and maq.cancela_cierra(), "2.2 la cancela está cerrada al llegar y cierra el paso")
	_poner(maq.guardia.global_position + Vector3(1.0, 0, 0))
	_pulsar_e()


func _escolta() -> bool:
	var v: Node = current_scene.get_node("Visita")
	if v._fase == 1:                       # ESCOLTA: Mid va detrás del guardia
		if _espera == 10:                  # unos fotogramas: la física deja de ver el cuerpo de la cancela al siguiente paso
			var mq: Node = current_scene.get_node("Maqueta")
			_ok(mq.porton_abierto() and not mq.cancela_cierra(), "2.3 al hablar con el guardia la cancela se abre y deja libre el paso")
		_poner(v._guardia.global_position + Vector3(0, 0, 1.6))
		_espera += 1
		if _espera > MAX_FOTOGRAMAS_PASO:
			_ok(false, "3.1 la escolta no llega a la Torre")
			_fin()
		return false
	_espera = 0
	_ok(v._fase == 2, "3.1 E con el guardia abre el portón y la escolta llega a la Torre Verde")
	return true


func _audiencia_y_encargo() -> void:
	var v: Node = current_scene.get_node("Visita")
	var maq: Node = current_scene.get_node("Maqueta")
	_poner(maq.marimanta.global_position + Vector3(0, 0, 1.2))
	for i in range(v.AUDIENCIA.size()):
		v._interactuar()
	_ok(Flags.i().tiene(v.ADMISION), "4.1 la audiencia admite a Mid")
	_poner(maq.cofre.global_position + Vector3(0, 0, 1.0))
	v._interactuar()
	_ok(Flags.i().tiene(v.COFRE_UNIFORME), "4.2 se abre el cofre del uniforme")
	# 22/12/2026: el cofre legendario aparece con el uniforme y da el agua; el encargo (opcional) viene después. Abrirlo de verdad lo prueba prueba_sumicio_agua.gd: aquí se da por abierto
	# (a mano, sin esperar a que termine de aparecer) para seguir el recorrido.
	_ok(not v._cofre_agua.esta_oculto(), "4.2b con el uniforme aparece el cofre legendario")
	_poner(maq.marimanta.global_position + Vector3(0, 0, 1.2))
	v._interactuar()
	_ok(not EncargoMarimanta.recibido(), "4.2c antes del agua, Marimanta manda al cofre y no da el encargo")
	EncargoMarimanta.dar_sello_agua()
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	for i in range(v.ENCARGO.size()):
		v._interactuar()
	_ok(EncargoMarimanta.recibido(), "4.3 Marimanta da el encargo")
	_ok(Cartografia.desbloqueado(), "4.4 la pestaña Mapa se desbloquea con el encargo")


func _guardar_y_cargar() -> void:
	var pc := Cartografia.porcentaje()
	var progreso: Vector2i = Misiones.i().progreso(EncargoMarimanta.MISION)
	_ok(Partida.guardar(RANURA), "9.1 se guarda la partida a mitad del recorrido")
	Flags.nuevo()
	Misiones.nuevo()
	_ok(not EncargoMarimanta.recibido(), "9.2 (todo vaciado antes de cargar)")
	var d := Partida.cargar(RANURA)
	_ok(not d.is_empty(), "9.3 se carga la partida")
	_ok(EncargoMarimanta.listo_para_entregar(), "9.4 tras cargar, el encargo sigue listo (planta, nido y mapa)")
	_ok(Cartografia.porcentaje_de(Cartografia.NIVEL_ENCARGO) >= pc - 1, "9.5 tras cargar, el mapa conserva su %d %%" % pc)
	_ok(Misiones.i().existe(EncargoMarimanta.MISION), "9.6 tras cargar, la misión sigue en el diario")
	_ok(Flags.i().tiene(EncargoMarimanta.PLANTA) and Flags.i().tiene(EncargoMarimanta.CRIATURA) and Flags.i().tiene(EncargoMarimanta.MAPA), "9.7 tras cargar siguen la planta, el nido y el mapa")
	_ok(Misiones.i().progreso(EncargoMarimanta.MISION) == progreso, "9.8 tras cargar, la misión conserva su progreso %s: %s" % [progreso, Misiones.i().progreso(EncargoMarimanta.MISION)])


func _entrega() -> void:
	var v: Node = current_scene.get_node("Visita")
	var maq: Node = current_scene.get_node("Maqueta")
	_poner(maq.marimanta.global_position + Vector3(0, 0, 1.2))
	_tintero_antes = Mejoras.nivel(Tinta.MEJORA_TINTERO)
	v._interactuar()
	_hoja_desde = Time.get_ticks_msec()
