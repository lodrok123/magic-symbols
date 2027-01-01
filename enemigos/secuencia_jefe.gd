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
static var T_CIERRE: float = 1.7                   ## crujido y cierre de las bocas (1/12, Pablo: «enséñalo»: la verja de raíces ~0,75 s + el matorral que brota 0,75 s + un respiro)
static var ZOOM_CIERRE: float = 7.0                ## `_camara.size` con el que la cámara enseña la boca principal mientras se cierra
static var CIERRE_JEFE_CERCA: float = 8.5          ## u: si el jefe está a menos de esto de la boca principal, la cámara del cierre apunta entre los dos
static var RAPIDEZ_CIERRE: float = 7.0            ## suavizado de la cámara hacia la boca (1/s: rápida pero suave)
static var VERJA_N: int = 6                        ## raíces de la verja por boca (se reparten a lo ancho de la boca)
static var VERJA_PASO: float = 0.13                ## s entre una raíz y la siguiente (de los DOS lados hacia el centro)
static var VERJA_PASO_CORTO: float = 0.04          ## lo mismo en la versión corta
static var VERJA_BROTE: float = 0.18               ## s que tarda una raíz en reventar del suelo
static var VERJA_ESCALA: float = 1.5               ## × el tamaño de la pieza `raiz_grande` (1,4 × 0,72 × 1,45)
static var VERJA_MODELO: String = "enredadera"    ## qué son las raíces de la verja: «raices» (el visual del ataque del elemental, RaicesElemental3D), «enredadera» (Enredadera3D: tallos verdes) o «pieza» (`raiz_grande` de PiezaBosque3D: se leía como patatas)
static var VERJA_RADIO_RAICES: float = 0.9         ## modelo «raices»: radio del ramillete de puntas de cada una
static var VERJA_ANCHO_ENREDADERA: float = 2.8     ## modelo «enredadera»: ancho en el mundo de cada tallo
static var VERJA_ESPINOSA: bool = false            ## modelo «enredadera»: true = la variante espinosa
static var LUZ_COLOR: Color = Color(0.85, 0.95, 0.8)    ## luz de lectura sobre la boca al cerrarse (neutra: no amarillea)
static var LUZ_PICO: float = 2.2                   ## su energía en lo más fuerte del cierre
static var LUZ_RESTO: float = 1.0                  ## y la que se queda hasta que se abre
static var LUZ_RANGO: float = 9.0
static var VERJA_HUNDE: float = 0.5               ## s que tardan en hundirse las raíces al abrirse las bocas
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

var frontera: Node3D
var fase: Fase = Fase.ESPERA
var jefe: Combate3D = null
var anfitrion: Object = null
var fila_disparo: int = FILA_DISPARO
var duracion_aparicion: float = 0.0                ## lo que ha durado (o va a durar) la aparición de esta vez
var duracion_primer_plano: float = 0.0             ## lo que ha durado (o va a durar) el primer plano hasta el rótulo
var radio_disparo: float = 0.0                    ## u: además de la fila, salta si ella se acerca al jefe a menos de esto (0 = solo la fila)
var cierra: Array = []                             ## Vector2i: casillas a cerrar (una enredadera en cada una)
var clave_flag: String = "jefes.elemental.presentado"
var corta: bool = false                            ## versión corta (la flag estaba puesta al crearla)
var vides: Array = []                              ## Enredadera3D de cierre
var celdas_bloqueadas: Array = []                  ## Vector2i que esta secuencia bloqueó (y liberará)
var raices_verja: Array = []                       ## Node3D: las raíces decorativas de la verja (solo malla: ni dañan ni bloquean; se hunden al abrirse)
var boca_principal: Vector3 = Vector3.ZERO         ## centro (en el suelo) de la boca a la que va la cámara al cerrar
var luces_verja: Array = []                        ## OmniLight3D de las bocas mientras están cerradas
var _eventos: Array = []                        ## [s que faltan, Callable]: la verja escalonada y el matorral que la remata
var cierre_activo: bool = false
var _sonido_cierre_propio: bool = false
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
	s.radio_disparo = float(op.get("radio", 0.0))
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
	var i_ev: int = _eventos.size() - 1
	while i_ev >= 0:
		_eventos[i_ev][0] -= delta
		if _eventos[i_ev][0] <= 0.0:
			var ev: Array = _eventos[i_ev]
			_eventos.remove_at(i_ev)
			(ev[1] as Callable).call()
		i_ev -= 1
	if is_instance_valid(frontera):
		if frontera.avanzar(delta):
			Flags.i().poner(clave_flag,true)
			frontera.restaurar()
			_abrir_combate(false)
			frontera.queue_free()
			frontera = null
			_acabar(false)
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
	var cerca: bool = radio_disparo > 0.0 and jefe != null and Vector2(_jugador.position.x - jefe.position.x, _jugador.position.z - jefe.position.z).length() <= radio_disparo
	if Terreno3D.celda_de(_jugador.position).y > fila_disparo and not cerca:
		return
	_disparar()


## 1/12 (Pablo, jefe DORMIDO): despierta al jefe como si ella hubiera llegado a la fila (le han pegado). No hace nada si ya empezó.
func despertar() -> void:
	if fase == Fase.ESPERA and _vivo():
		_disparar()


func _disparar() -> void:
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
	_sonido_cierre_propio = bool(_llamar("seq_sonido_cierre", [fuerte]))
	if not _sonido_cierre_propio:
		for s in SONIDOS_CRUJIDO:
			Sfx3D.play(jefe, String(s[0]), float(s[1]) - (0.0 if fuerte else 4.0), float(s[2]))
	Sensacion3D.temblor_cuerpo_grande(jefe, TEMBLOR_CRUJIDO * (1.0 if fuerte else 0.6))
	_bloquear_control(true)
	_cerrar_bocas(not fuerte)
	if fuerte and frontera == null:
		_camara_a_la_boca()


func _bloquear_control(b: bool) -> void:
	control_bloqueado = b
	if _jugador != null and is_instance_valid(_jugador):
		_jugador.bloquear(b)


## Las BOCAS: grupos de casillas de `cierra` pegadas entre sí (8 vecinos). Cada una es un array de Vector2i.
func _bocas() -> Array:
	var pend: Array = []
	for c in cierra:
		if Terreno3D.en_mapa(c as Vector2i):
			pend.append(c)
	var grupos: Array = []
	while not pend.is_empty():
		var g: Array = [pend.pop_back()]
		var i: int = 0
		while i < g.size():
			var a: Vector2i = g[i]
			for k in range(pend.size() - 1, -1, -1):
				var b: Vector2i = pend[k]
				if absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1:
					g.append(b)
					pend.remove_at(k)
			i += 1
		grupos.append(g)
	return grupos


## Centro (en el suelo) de un grupo de casillas.
func _centro_boca(g: Array) -> Vector3:
	var s := Vector3.ZERO
	for c in g:
		s += Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i))
	return s / float(maxi(g.size(), 1))


## BOCA PRINCIPAL (la que enseña la cámara): la más CERCANA AL JEFE, o sea la salida que guarda (con el jefe junto al pasillo norte, la norte, esté donde esté la jugadora). Con una sola boca, esa.
func _elegir_boca_principal(grupos: Array) -> Vector3:
	var mejor: Vector3 = Vector3.ZERO
	var d_mejor: float = 1.0e9
	var ref: Vector3 = jefe.position if jefe != null and is_instance_valid(jefe) else (_jugador.position if _jugador != null and is_instance_valid(_jugador) else Vector3.ZERO)
	for g in grupos:
		var c: Vector3 = _centro_boca(g)
		var d: float = Vector2(c.x - ref.x, c.z - ref.z).length()
		if d < d_mejor:
			d_mejor = d
			mejor = c
	return mejor


## La cámara guionizada va (rápido pero suave) a la boca principal para que se vea cerrarse. Después `_pasar_a_aparicion` la lleva al jefe.
func _camara_a_la_boca() -> void:
	if boca_principal != Vector3.ZERO and _maqueta.has_method("camara_guion"):
		var foco: Vector3 = boca_principal + Vector3(0.0, 0.6, 0.0)
		# Si el jefe está cerca de la boca (dormido junto a la salida), el foco queda entre los dos para que salgan en pantalla a la vez.
		var fj: Variant = _llamar("seq_foco_camara")
		if fj is Vector3 and Vector2((fj as Vector3).x - foco.x, (fj as Vector3).z - foco.z).length() < CIERRE_JEFE_CERCA:
			foco = (foco + (fj as Vector3)) * 0.5
		_maqueta.call("camara_guion", foco, ZOOM_CIERRE, RAPIDEZ_CIERRE)


## Cierra cada boca CON INTENCIÓN: primero revientan del suelo raíces (`raiz_grande`) repartidas a lo ancho, escalonadas de los DOS lados hacia el centro como una verja que se cierra, con polvo y un golpe
## seco cada una; al acabar, el matorral de bloqueo (Enredadera3D «bloqueo», una por casilla de `cierra`) brota y remata. Las raíces se quedan como parte de la verja (rodean el matorral) y se hunden al abrirse.
## Solo son malla: no dañan ni bloquean. Quienes bloquean son las casillas de `cierra` (si no están ya bloqueadas ni las pisa la jugadora); el matorral no arde y se deshace solo al morir el jefe.
## `rapida`: versión corta (todo más deprisa).
func _cerrar_bocas(rapida: bool) -> void:
	cierre_activo = true
	var fx: Variant = _maqueta.get("_fx")
	var paso: float = VERJA_PASO_CORTO if rapida else VERJA_PASO
	var grupos: Array = _bocas()
	boca_principal = _elegir_boca_principal(grupos)
	var t_fin_verja: float = paso * float(VERJA_N - 1) + VERJA_BROTE * 0.6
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
		vides.append(e)
		if is_instance_valid(frontera) and e.position.distance_to(boca_principal)<0.1:
			e.visible = false
		_eventos.append([t_fin_verja, func() -> void:
			if is_instance_valid(e):
				e.brotar()])                            # el matorral remata cuando la verja está casi cerrada
		var pisa: bool = _jugador != null and Terreno3D.celda_de(_jugador.position) == cel
		if not Terreno3D.bloqueada(cel) and not pisa:
			Terreno3D.bloquear_celda(cel)
			celdas_bloqueadas.append(cel)
	for g in grupos:
		_verja(g, paso)
		_luz_boca(g, paso)


## Un golpe de luz cálida sobre la boca (los pasillos de la cueva están a oscuras y el cierre no se leía): sube con la verja y se queda tenue mientras dura el cierre.
func _luz_boca(g: Array, paso: float) -> void:
	var l := OmniLight3D.new()
	l.name = "LuzCierreJefe"
	l.light_color = LUZ_COLOR
	l.light_energy = 0.0
	l.omni_range = LUZ_RANGO
	l.shadow_enabled = false
	_maqueta.add_child(l)
	l.position = _centro_boca(g) + Vector3(0.0, 2.0, 0.0)
	luces_verja.append(l)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "light_energy", LUZ_PICO, 0.25)
	tw.tween_interval(paso * float(VERJA_N))
	tw.tween_property(l, "light_energy", LUZ_RESTO, 0.6)


## La verja de una boca: VERJA_N raíces a lo ancho (en X si las casillas se reparten en X, si no en Z), alternando izquierda y derecha hacia el centro.
func _verja(g: Array, paso: float) -> void:
	var cen: Vector3 = _centro_boca(g)
	if is_instance_valid(frontera) and g.size()==1 and cen.is_equal_approx(boca_principal):
		var haz := preload("res://enemigos/raiz_frontera.gd").new()
		_maqueta.add_child(haz)
		haz.position = cen
		haz.rotation.y = PI*0.5
		haz.crecer(1.13)
		raices_verja.append(haz)
		return
	var lo := Vector2(1.0e9, 1.0e9)
	var hi := Vector2(-1.0e9, -1.0e9)
	for c in g:
		var p: Vector3 = Terreno3D.centro_de(c as Vector2i, 0.0)
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var med: float = Terreno3D.casilla * 0.5 - 0.35               # un poco hacia dentro: las raíces de los extremos nacen pegadas a la pared
	var en_x: bool = (hi.x - lo.x) >= (hi.y - lo.y)
	var largo: float = ((hi.x - lo.x) if en_x else (hi.y - lo.y)) + 2.0 * med
	var orden: Array = []
	for k in range(VERJA_N / 2 + VERJA_N % 2):
		orden.append(k)
		if VERJA_N - 1 - k != k:
			orden.append(VERJA_N - 1 - k)
	var j: int = 0
	for idx in orden:
		var f: float = (float(idx) + 0.5) / float(VERJA_N) - 0.5     # -0,5..0,5 a lo ancho
		var off: float = f * largo
		var lado: float = 0.45 * (1.0 if idx % 2 == 0 else -1.0)      # alternan delante y detrás para que no formen una fila recta
		var pos: Vector3 = cen + (Vector3(off, 0.0, lado) if en_x else Vector3(lado, 0.0, off))
		var hacia: Vector3 = (Vector3(-signf(off), 0.0, 0.0) if en_x else Vector3(0.0, 0.0, -signf(off)))     # se inclinan hacia el centro de la boca
		var retraso: float = paso * float(j)
		_eventos.append([retraso, func() -> void: _brota_raiz(pos, hacia, idx)])
		j += 1


## Una raíz de la verja revienta del suelo: sube con un golpe, polvo y un golpe seco.
func _brota_raiz(pos: Vector3, hacia: Vector3, idx: int) -> void:
	if _maqueta == null or not is_instance_valid(_maqueta):
		return
	if VERJA_MODELO == "raices":
		_brota_raices_ataque(pos, idx)
		return
	if VERJA_MODELO == "enredadera":
		_brota_enredadera_verja(pos, idx)
		return
	var m: MeshInstance3D = PiezaBosque3D.crear("raiz_grande")
	if m == null or _maqueta == null or not is_instance_valid(_maqueta):
		return
	var raiz := Node3D.new()
	raiz.name = "RaizVerja"
	_maqueta.add_child(raiz)
	raiz.position = Vector3(pos.x, Terreno3D.y_pies(Terreno3D.celda_de(pos)), pos.z)
	var yaw: float = 0.9 * float(idx) + 0.3
	var eje: Vector3 = Vector3.UP.cross(hacia)
	var inclina: Basis = Basis(eje.normalized(), deg_to_rad(16.0)) if eje.length() > 0.01 else Basis()
	raiz.basis = inclina * Basis(Vector3.UP, yaw)
	m.scale = Vector3.ONE * VERJA_ESCALA
	raiz.add_child(m)
	raices_verja.append(raiz)
	var y0: float = raiz.position.y
	raiz.position.y = y0 - 0.9
	raiz.scale = Vector3(1.0, 0.2, 1.0)
	var tw: Tween = raiz.create_tween()
	tw.tween_property(raiz, "position:y", y0, VERJA_BROTE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(raiz, "scale", Vector3.ONE, VERJA_BROTE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sensacion3D.polvo(_maqueta, Vector3(pos.x, y0, pos.z), 0.5)
	if not _sonido_cierre_propio:
		Sfx3D.play(raiz, "impacto_suelo", -9.0, 1.1 + 0.03 * float(idx))


## Modelo «raices»: el visual de las raíces del ataque del elemental (RaicesElemental3D, el que Pablo ya conoce de combate) usado SOLO como visual: un ramillete de puntas pardas que se dispara y se
## queda. No daña ni sujeta: es un Node3D con mallas, sin colisión ni aviso rojo. Se esconde su mancha del suelo. Al abrirse se hunden (`_dur` = ahora + T_HUNDIR).
func _brota_raices_ataque(pos: Vector3, idx: int) -> void:
	var y: float = Terreno3D.y_pies(Terreno3D.celda_de(pos))
	var r: RaicesElemental3D = RaicesElemental3D.avisar(_maqueta, Vector3(pos.x, y, pos.z), VERJA_RADIO_RAICES, 0.05)
	if r._mancha != null:
		r._mancha.visible = false
	r.brotar(99999.0)
	raices_verja.append(r)
	Sensacion3D.polvo(_maqueta, Vector3(pos.x, y, pos.z), 0.5)
	if not _sonido_cierre_propio:
		Sfx3D.play(r, "impacto_suelo", -9.0, 1.1 + 0.03 * float(idx))


## Modelo «enredadera»: tallos (Enredadera3D de siempre, verdes y alargadas) que brotan escalonados; inmunes al fuego y sin colisión. Al abrirse se deshacen solas.
func _brota_enredadera_verja(pos: Vector3, idx: int) -> void:
	var fx: Variant = _maqueta.get("_fx")
	var e := Enredadera3D.new()
	e.name = "VerjaEnredadera"
	_maqueta.add_child(e)
	e.position = Vector3(pos.x, Terreno3D.y_pies(Terreno3D.celda_de(pos)), pos.z)
	e.rotation.y = 0.9 * float(idx) + 0.3
	e.inmune_fuego = true
	e.preparar(fx as Vfx3D if fx is Vfx3D else null, VERJA_ANCHO_ENREDADERA, "espinosa" if VERJA_ESPINOSA else "")
	e.brotar()
	raices_verja.append(e)
	Sensacion3D.polvo(_maqueta, e.position, 0.5)
	if not _sonido_cierre_propio:
		Sfx3D.play(e, "impacto_suelo", -9.0, 1.1 + 0.03 * float(idx))


func _pasar_a_aparicion() -> void:
	fase = Fase.APARICION
	# Lo que dura la aparición lo puede decir el anfitrión (el levantarse de un clip tiene su propia duración); si no, T_APARICION.
	var d_ap: float = T_APARICION
	var d_h: Variant = _llamar("seq_duracion_aparicion")
	if d_h is float and float(d_h) > 0.0:
		d_ap = float(d_h)
	duracion_aparicion = d_ap
	_t = d_ap
	_llamar("seq_aparecer", [d_ap])
	# La cámara empieza a ir hacia donde sale (con el zoom de ahora): desde la fila de disparo el jefe queda fuera de pantalla y la aparición no se vería.
	var foco: Variant = _llamar("seq_foco_camara")
	if foco is Vector3 and _maqueta.has_method("camara_guion"):
		var cam: Variant = _maqueta.get("_camara")
		_maqueta.call("camara_guion", foco, (cam as Camera3D).size if cam is Camera3D else ZOOM_PRIMER_PLANO, RAPIDEZ_CAMARA)


func _pasar_a_primer_plano() -> void:
	fase = Fase.PRIMER_PLANO
	# 6/12: lo que dura el primer plano lo puede decir el anfitrión (el elemental ruge y cae en guardia: el rótulo entra con la guardia); si no, T_PRIMER_PLANO.
	var d_pp: float = T_PRIMER_PLANO
	var d_h: Variant = _llamar("seq_duracion_primer_plano")
	if d_h is float and float(d_h) > 0.0:
		d_pp = float(d_h)
	duracion_primer_plano = d_pp
	_t = d_pp
	_llamar("seq_primer_plano", [d_pp])
	var foco: Variant = _llamar("seq_foco_camara")
	if foco is Vector3 and _maqueta.has_method("camara_guion"):
		# 6/12: el anfitrión puede pedir su propio zoom (el elemental se levanta con los puños en el suelo: más abierto para que no se corten pies y manos).
		var z_h: Variant = _llamar("seq_zoom_primer_plano")
		_maqueta.call("camara_guion", foco, float(z_h) if (z_h is float and float(z_h) > 0.0) else ZOOM_PRIMER_PLANO, RAPIDEZ_CAMARA)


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
		if is_instance_valid(frontera):
			frontera.restaurar()
			frontera.queue_free()
			frontera = null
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
	_eventos.clear()                                  # lo que quedara por brotar ya no brota
	for e in vides:
		if is_instance_valid(e):
			if (e as Enredadera3D).fase == Enredadera3D.Fase.OCULTA:
				(e as Enredadera3D).queue_free()      # nunca llegó a brotar
			else:
				(e as Enredadera3D).deshacer()
	vides.clear()
	# Las raíces de la verja se hunden (con polvo) y se borran.
	for r in raices_verja:
		if r is Enredadera3D and is_instance_valid(r):
			(r as Enredadera3D).deshacer()
		elif r is RaicesElemental3D and is_instance_valid(r):
			(r as RaicesElemental3D)._dur = (r as RaicesElemental3D).t + RaicesElemental3D.T_HUNDIR
		elif is_instance_valid(r):
			var rn: Node3D = r
			var tw: Tween = rn.create_tween()
			tw.tween_property(rn, "position:y", rn.position.y - 1.0, VERJA_HUNDE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(rn, "scale", Vector3(1.0, 0.2, 1.0), VERJA_HUNDE)
			tw.tween_callback(rn.queue_free)
			Sensacion3D.polvo(_maqueta, rn.position, 0.7)
	for l in luces_verja:
		if is_instance_valid(l):
			(l as Node).queue_free()
	luces_verja.clear()
	cierre_abierto.emit()


func _exit_tree() -> void:
	if control_bloqueado and _jugador != null and is_instance_valid(_jugador):
		_jugador.bloquear(false)
	for cel in celdas_bloqueadas:
		Terreno3D.liberar_celda(cel as Vector2i)
	celdas_bloqueadas.clear()
