class_name SecuenciaJefe
extends Node

## DIRECTOR DE LA PRESENTACIÓN DE UN JEFE (1/12/2026, Pablo: «inspirada en Zelda»). GENÉRICO y reutilizable (el Golem más adelante): no sabe nada de elementales; lo específico de cada jefe
## (estar hundido, subir, girar, rotular, abrir el combate) lo pone el ANFITRIÓN (ElementalJefe), que ofrece estas funciones (todas opcionales salvo donde se dice):
##   seq_preparar(corta: bool)            deja al jefe como espera (quieto, sin barra; si no es la versión corta, escondido)
##   seq_aparecer(dur: float)             sale a escena en `dur` s
##   seq_foco_camara() -> Vector3         dónde mira la cámara en el primer plano
##   seq_mirar(delta: float)              se gira hacia la jugadora (cada fotograma del primer plano y del rótulo)
##   seq_rotulo(entra, dura, sale)        enseña el rótulo con esos tiempos
##   seq_abrir(corta: bool)               abre el combate (barra, deja de estar quieto, primera acción, cámara de combate)
## Es un Nodo hijo del mundo (la maqueta); se crea con `SecuenciaJefe.crear(jefe, anfitrion, opciones)`.
##
## SECUENCIA LARGA (la primera vez; cada tramo en una constante, ~7 s con el jugador sin control):
##   0 · ESPERA     la jugadora entra y anda con control normal. El jefe no se ve.
##   1 · CIERRE     al llegar a la fila `fila_disparo` (o más al norte): crujido, temblor, SE BLOQUEA EL CONTROL y brotan enredaderas que cierran cada boca de `cierra` (bloquean el paso de verdad,
##                  no arden ni se rompen mientras viva el jefe; se deshacen solas y liberan sus casillas al morir).                                                       T_CIERRE
##   2 · APARICIÓN  el jefe sale (y desaparece el montículo).                                                                                                                  T_APARICION
##   3 · PRIMER PLANO la cámara va al jefe con zoom cerrado (ZOOM_PRIMER_PLANO) y él gira hacia ella; pausa corta.                                                           T_PRIMER_PLANO
##   4 · RÓTULO     epíteto y nombre.                                                                                                                                          T_ROTULO (entra + dura + sale)
##   5 · APERTURA   la cámara vuelve al encuadre de combate, barra, control libre y el jefe ataca.                                                                              T_APERTURA
## SECUENCIA CORTA (la flag «presentación vista» ya está puesta: murió y vuelve): el jefe ya está de pie; al llegar a la fila brotan las enredaderas, ~T_CORTO s sin control, y combate.
## La flag se pone al enseñar el rótulo.
## La cámara la guía `camara_guion` / `camara_guion_soltar` de la maqueta (solo foco y zoom: nunca gira ni cambia de ángulo).

signal disparada                                   ## la jugadora ha llegado a la fila: empieza
signal combate_abierto                             ## la jugadora recupera el control y el jefe actúa
signal terminada                                   ## acabó del todo (la cámara ya volvió) o el jefe murió
signal cierre_abierto                              ## las bocas se han abierto (murió el jefe)

enum Fase { ESPERA, CIERRE, APARICION, PRIMER_PLANO, ROTULO, APERTURA, CIERRE_CORTO, LISTA, FIN }

## --- Ajustes (todos en segundos o unidades; confirmados por Pablo el 1/12) ---
static var FILA_DISPARO: int = 13                  ## fila del mapa (crece hacia el sur) a la que, o más al norte, salta la secuencia
static var T_CIERRE: float = 1.0                   ## crujido y cierre de las bocas
static var T_APARICION: float = 1.5                ## el jefe sale
static var T_PRIMER_PLANO: float = 1.0             ## cámara al jefe + giro + pausa hasta el rótulo
static var T_ROTULO: float = 2.0                   ## el rótulo entero (se reparte en ROTULO_ENTRA + ROTULO_DURA + ROTULO_SALE)
static var ROTULO_ENTRA: float = 0.4
static var ROTULO_DURA: float = 1.2
static var ROTULO_SALE: float = 0.4
static var T_APERTURA: float = 1.0                 ## la cámara vuelve al encuadre de combate
static var T_CORTO: float = 0.6                    ## versión corta: lo que está sin control
static var ZOOM_PRIMER_PLANO: float = 5.0          ## `_camara.size` del primer plano (más pequeño = más cerca; con 4 se cortaba la cabeza del elemental de 1,7×)
static var RAPIDEZ_CAMARA: float = 5.0             ## suavizado de la cámara guionizada (1/s)
static var TEMBLOR_CRUJIDO: float = 0.5            ## temblor de cámara del crujido (0..1)
static var SONIDOS_CRUJIDO: Array = [["arco_carga", 4.0, 0.55], ["impacto_suelo", 0.0, 0.7], ["raices_brotan", -2.0, 0.8]]   ## [sonido de Sfx3D, dB extra, tono]: el más parecido a un crujido de madera es el del arco (creak.ogg)
static var ANCHO_CIERRE: float = 2.3               ## ancho de cada enredadera de cierre (una casilla)

var fase: Fase = Fase.ESPERA
var jefe: Combate3D = null
var anfitrion: Object = null
var fila_disparo: int = FILA_DISPARO
var cierra: Array = []                             ## Vector2i: casillas a cerrar (una enredadera en cada una)
var clave_flag: String = "jefes.elemental.presentado"
var corta: bool = false                            ## versión corta (la flag estaba puesta al crearla)
var vides: Array = []                              ## Enredadera3D de cierre
var celdas_bloqueadas: Array = []                  ## Vector2i que esta secuencia bloqueó (y liberará)
var cierre_activo: bool = false
var control_bloqueado: bool = false
var en_combate: bool = false
var _t: float = 0.0
var _maqueta: Node = null
var _jugador: Jugador3D = null


## Crea y cuelga el director. `op`: «cierra» (Array de Vector2i), «fila» (int), «clave» (nombre de la flag). Llama a `seq_preparar` del anfitrión.
static func crear(p_jefe: Combate3D, p_anfitrion: Object, op: Dictionary = {}) -> SecuenciaJefe:
	var s := SecuenciaJefe.new()
	s.name = "SecuenciaJefe"
	s.jefe = p_jefe
	s.anfitrion = p_anfitrion
	s.fila_disparo = int(op.get("fila", FILA_DISPARO))
	s.cierra = (op.get("cierra", []) as Array).duplicate()
	var clave: String = String(op.get("clave", ""))
	if clave != "":
		s.clave_flag = clave
	s.corta = Flags.i().tiene(s.clave_flag)
	s._maqueta = p_jefe.mundo
	s._jugador = p_jefe.jugador as Jugador3D
	p_jefe.mundo.add_child(s)
	s._llamar("seq_preparar", [s.corta])
	return s


## Un nombre de flag válido («jefes.<id>.presentado», minúsculas, cifras y «_») para el jefe `clave` de un nivel.
static func nombre_flag(clave: String) -> String:
	var r: String = ""
	for ch in clave.to_lower():
		r += ch if ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")) else "_"
	return "jefes.%s.presentado" % (r if r != "" else "jefe")


func _llamar(metodo: String, args: Array = []) -> Variant:
	if anfitrion != null and is_instance_valid(anfitrion) and anfitrion.has_method(metodo):
		return anfitrion.callv(metodo, args)
	return null


func _vivo() -> bool:
	return jefe != null and is_instance_valid(jefe) and not jefe.muerto


func _process(delta: float) -> void:
	if fase == Fase.FIN:
		return
	if not _vivo():
		_acabar(true)
		return
	match fase:
		Fase.ESPERA:
			_vigilar_disparo()
		Fase.CIERRE:
			_t -= delta
			if _t <= 0.0:
				_pasar_a_aparicion()
		Fase.APARICION:
			_t -= delta
			if _t <= 0.0:
				_pasar_a_primer_plano()
		Fase.PRIMER_PLANO:
			_llamar("seq_mirar", [delta])
			_t -= delta
			if _t <= 0.0:
				_pasar_a_rotulo()
		Fase.ROTULO:
			_llamar("seq_mirar", [delta])
			_t -= delta
			if _t <= 0.0:
				_pasar_a_apertura()
		Fase.APERTURA:
			_t -= delta
			if _t <= 0.0:
				_acabar(false)
		Fase.CIERRE_CORTO:
			_t -= delta
			if _t <= 0.0:
				_abrir_combate(true)
				_acabar(false)


## ¿Ha llegado la jugadora a la fila de disparo (o más al norte)?
func _vigilar_disparo() -> void:
	if _jugador == null or not is_instance_valid(_jugador) or _jugador.muerto:
		return
	if Terreno3D.celda_de(_jugador.position).y > fila_disparo:
		return
	disparada.emit()
	PlayLog.event("secuencia_jefe_disparo", {"corta": corta, "fila": fila_disparo})
	_crujido_y_cierre(not corta)
	if corta:
		fase = Fase.CIERRE_CORTO
		_t = T_CORTO
	else:
		fase = Fase.CIERRE
		_t = T_CIERRE


## Crujido (sonido + temblor), control bloqueado y enredaderas que cierran las bocas.
func _crujido_y_cierre(fuerte: bool) -> void:
	for s in SONIDOS_CRUJIDO:
		Sfx3D.play(jefe, String(s[0]), float(s[1]) - (0.0 if fuerte else 4.0), float(s[2]))
	Sensacion3D.temblor_cuerpo_grande(jefe, TEMBLOR_CRUJIDO * (1.0 if fuerte else 0.6))
	_bloquear_control(true)
	_cerrar_bocas()


func _bloquear_control(b: bool) -> void:
	control_bloqueado = b
	if _jugador != null and is_instance_valid(_jugador):
		_jugador.bloquear(b)


## Una enredadera de la variante «bloqueo» en cada casilla de `cierra`: bloquea la casilla (si no está ya bloqueada ni la pisa la jugadora), no arde y se deshace sola al morir el jefe.
func _cerrar_bocas() -> void:
	cierre_activo = true
	var fx: Variant = _maqueta.get("_fx")
	for c in cierra:
		var cel: Vector2i = c as Vector2i
		if not Terreno3D.en_mapa(cel):
			continue
		var e := Enredadera3D.new()
		e.name = "CierreJefe_%d_%d" % [cel.x, cel.y]
		_maqueta.add_child(e)
		e.position = Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))
		e.inmune_fuego = true
		e.preparar(fx as Vfx3D if fx is Vfx3D else null, ANCHO_CIERRE, "bloqueo")
		e.brotar()
		vides.append(e)
		var pisa: bool = _jugador != null and Terreno3D.celda_de(_jugador.position) == cel
		if not Terreno3D.bloqueada(cel) and not pisa:
			Terreno3D.bloquear_celda(cel)
			celdas_bloqueadas.append(cel)


func _pasar_a_aparicion() -> void:
	fase = Fase.APARICION
	_t = T_APARICION
	_llamar("seq_aparecer", [T_APARICION])
	# La cámara empieza a ir hacia donde sale (con el zoom de ahora): desde la fila de disparo el jefe queda fuera de pantalla y la aparición no se vería.
	var foco: Variant = _llamar("seq_foco_camara")
	if foco is Vector3 and _maqueta.has_method("camara_guion"):
		var cam: Variant = _maqueta.get("_camara")
		_maqueta.call("camara_guion", foco, (cam as Camera3D).size if cam is Camera3D else ZOOM_PRIMER_PLANO, RAPIDEZ_CAMARA)


func _pasar_a_primer_plano() -> void:
	fase = Fase.PRIMER_PLANO
	_t = T_PRIMER_PLANO
	var foco: Variant = _llamar("seq_foco_camara")
	if foco is Vector3 and _maqueta.has_method("camara_guion"):
		_maqueta.call("camara_guion", foco, ZOOM_PRIMER_PLANO, RAPIDEZ_CAMARA)


func _pasar_a_rotulo() -> void:
	fase = Fase.ROTULO
	_t = T_ROTULO
	Flags.i().poner(clave_flag, true)               # «presentación vista»: la próxima vez, la versión corta
	_llamar("seq_rotulo", [ROTULO_ENTRA, ROTULO_DURA, ROTULO_SALE])


func _pasar_a_apertura() -> void:
	fase = Fase.APERTURA
	_t = T_APERTURA
	_abrir_combate(false)


## Control libre, el jefe actúa y la cámara vuelve al encuadre de combate (suave: `seq_abrir` apunta al jefe en `camara_tambien_ver` y se suelta el guion).
func _abrir_combate(corto: bool) -> void:
	_bloquear_control(false)
	_llamar("seq_abrir", [corto])
	if _maqueta.has_method("camara_guion_soltar"):
		_maqueta.call("camara_guion_soltar")
	en_combate = true
	combate_abierto.emit()


func _acabar(por_muerte: bool) -> void:
	if fase == Fase.FIN:
		return
	# Sin muerte: la presentación acabó y solo queda vigilar (en `_process`, fase LISTA) que el jefe muera para abrir las bocas.
	fase = Fase.LISTA if not por_muerte else Fase.FIN
	if por_muerte:
		_bloquear_control(false)
		if _maqueta != null and is_instance_valid(_maqueta) and _maqueta.has_method("camara_guion_soltar"):
			_maqueta.call("camara_guion_soltar")
		_abrir_bocas()
		en_combate = false
	terminada.emit()


## Deshace las enredaderas de cierre y libera sus casillas.
func _abrir_bocas() -> void:
	if not cierre_activo:
		return
	cierre_activo = false
	for cel in celdas_bloqueadas:
		Terreno3D.liberar_celda(cel as Vector2i)
	celdas_bloqueadas.clear()
	for e in vides:
		if is_instance_valid(e):
			(e as Enredadera3D).deshacer()
	vides.clear()
	cierre_abierto.emit()


func _exit_tree() -> void:
	if control_bloqueado and _jugador != null and is_instance_valid(_jugador):
		_jugador.bloquear(false)
	for cel in celdas_bloqueadas:
		Terreno3D.liberar_celda(cel as Vector2i)
	celdas_bloqueadas.clear()
