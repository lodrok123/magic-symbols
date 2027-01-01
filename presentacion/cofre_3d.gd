class_name Cofre3D
extends Node3D

## COFRE QUE SE ABRE (15/10, Pipeline; encargo del Juego). Controla el modelo animado `cofre_anim.glb` (nodos `cofre_cuerpo` y `cofre_tapa`, pivote de la
## tapa en la bisagra, origen en el centro de la base, clips «cerrado» y «abrir» de 0,55 s) y le pone el «game feel»:
##   1. ANTICIPACIÓN (T_ANTICIPA, 0,4 s): el cofre se encoge un poco (squash), la tapa tiembla hacia arriba dos veces como si empujara desde dentro, una luz
##      dorada sube y motas doradas se reúnen desde fuera hacia la juntura.
##   2. APERTURA: se emite `abriendo`, suena el clip «abrir» y sale una ráfaga de oro por el interior. La malla del cofre es una cáscara ABIERTA por dentro
##      (386 aristas abiertas): se ve hueca al girar la tapa, así que una cubierta dorada tapa el hueco hasta que acaba el clip (+ MARGEN_VFX).
##   3. ABIERTO: al acabar el clip se emite `abierto`; es el momento de soltar el botín. Después, el interior queda oscuro (la cubierta se deshace).
## Sin AnimationPlayer o sin el clip «abrir» (modelo viejo o por probar) gira la tapa a mano T_ABRIR_SIN_CLIP s: el contrato es el mismo.
##
## CONTRATO CON EL JUEGO (a aprobar por Pablo):
##   var c := Cofre3D.en(pieza)       # `pieza` = la instancia de piezas/cofre.tscn (o su `modelo`); crea el controlador la primera vez
##   c.abrir()                        # arranca la secuencia; false si ya se está abriendo o ya está abierto (idempotente)
##   c.abierto.connect(soltar_botin)  # fin del clip: aquí cae el botín
##   c.esta_abierto() -> bool         # para guardar/restaurar la partida
##   c.abrir_ya()                     # al cargar una partida con el cofre ya abierto: pone la pose final sin animación ni efectos (no emite `abierto`)
##   c.cerrar()                       # lo deja cerrado sin animación (reiniciar el nivel)
## Señales: `abriendo` (la tapa empieza a girar: p. ej. el sonido) y `abierto`.
##
## COFRE CON PESTILLO (27/12; cofre raro, docs/conceptos/cofre_raro, lámina de apertura): si el modelo trae `cofre_pestillo` (hijo de la tapa) la secuencia cambia:
##   no hay squash, temblores, ráfaga de oro ni cubierta (el cofre tiene interior de verdad). La anticipación es el clip «pestillo» con un destello de la gema
##   (material `cofre_raro_gema`), T_PESTILLO s; después «abrir», con un resplandor cian que sale del fondo (un `material_overlay` que pinta las paredes REALES del hueco, sin luz); al acabar, `abierto`
##   y unas motas cian; el brillo se apaga solo y queda el interior de madera. Los cofres sin pestillo no cambian.
##
## ESTADOS PARA «COFRE QUE APARECE CUANDO SE CUMPLE UNA CONDICIÓN» (21/10, PLAN_EOW C3; el Juego decide CUÁNDO, esto solo lo dibuja). Cuatro estados:
##   oculto → (aparecer) → cerrado → (abrir) → abierto        [`cerrar()` y `ocultar()` los deshacen sin animación]
##   c.ocultar()                      # invisible y NO se puede abrir (abrir() devuelve false). Es el estado de partida de un cofre con `aparece_si=`
##   c.aparecer() -> bool             # oculto → cerrado CON efecto (pop con rebote, destello dorado, motas); emite `aparecido` al acabar. false si no estaba oculto
##   c.aparecer_ya()                  # oculto → cerrado sin efecto (cargar una partida donde la condición ya se cumplía)
##   c.esta_oculto() -> bool
##   c.estado_nombre() -> StringName  # &"oculto" | &"cerrado" | &"abierto" (mientras anima: &"apareciendo" / &"abriendo")
##   c.poner_estado(&"oculto"|&"cerrado"|&"abierto")   # restaurar de golpe desde el guardado (la flag `abierto` manda sobre `aparece_si`)
## OJO, la colisión y la interacción NO son de aquí: al ocultar solo se apaga `visible` de la pieza. Quien tenga el `StaticBody3D`/«Area» de pulsar E
## (Juego) debe apagarlo mientras `esta_oculto()` y encenderlo con la señal `aparecido` (o mirar `esta_oculto()` antes de ofrecer «abrir»).
## Señal nueva: `aparecido` (ya es cerrado y se puede abrir).

var gesto_externo: bool = false
var calidad: String = "comun"
const CON_ESTRELLAS: bool = false
var estrellas: CofreEstrellas3D
var _tweens_apertura: Array[Tween] = []

signal abriendo
signal abierto
signal aparecido

const CLIP_CERRADO: String = "cerrado"
const CLIP_ABRIR: String = "abrir"
const NODO_CUERPO: String = "cofre_cuerpo"
const NODO_TAPA: String = "cofre_tapa"
const NODO_PESTILLO: String = "cofre_pestillo"
const CLIP_PESTILLO: String = "pestillo"
const MATERIAL_GEMA: String = "cofre_raro_gema"

## --- Cofre con pestillo (cofre raro) ---
const T_PESTILLO: float = 0.25               ## s desde que salta el pestillo hasta que la tapa empieza a subir (lo que dura su clip)
const T_GEMA_SUBE: float = 0.06              ## destello de la gema: subida y bajada
const T_GEMA_AGUANTA: float = 0.2          ## sigue encendida cuando el pestillo ya ha acabado de saltar
const T_GEMA_BAJA: float = 0.16
const GEMA_ENERGIA_DESTELLO: float = 0.6    ## energía de emisión que se SUMA a la de la gema en el pico
const COLOR_BRILLO: Color = Color(0.373, 0.878, 0.933)      ## cian (#5fe0ee), más verdoso que el azul de la calidad
const COLOR_BRILLO_FONDO: Color = Color(0.74, 0.98, 1.0)  ## casi blanco-cian: el fondo y la parte baja
const COLOR_BRILLO_ALTO: Color = Color(0.17, 0.60, 0.70)    ## el cian apagado de lo alto de las paredes y los rincones
const T_BRILLO_SUBE: float = 0.07            ## s en encenderse desde que la tapa empieza a subir (la rendija ya tiene que verse encendida)
const T_BRILLO_PARED: float = 0.12           ## s con la pared entera encendida (viñeta 03) …
const T_BRILLO_BAJA_PARED: float = 0.18      ## … y lo que tarda en quedarse en el degradado del fondo (04 y 05)
const T_BRILLO_MANTIENE: float = 0.15        ## s encendido después de `abierto`
const T_BRILLO_APAGA: float = 0.6
const BRILLO_ALFA: float = 0.95              ## opacidad del brillo de las paredes (mezcla normal: aditivo sobre la madera salía amarillo)
const BRILLO_ALFA_TAPA: float = 0.22        ## el tinte del interior de la tapa
const BRILLO_TECHO: float = 0.76             ## hasta dónde llega, del suelo interior (0) al borde (1): justo bajo el marco, que no se pinta
const HUECO_HOLGURA: float = 0.006           ## m
const TAM_BRILLO_GEMA: float = 0.09           ## m: la estrella en la esquina superior derecha de la gema mientras destella (lámina 02)
const MOTAS_RARO: int = 12                   ## puntos, y aparte las estrellas de cuatro puntas
const MOTAS_RARO_ESTRELLAS: int = 6
const MOTAS_RARO_VIDA: float = 0.95
const MOTAS_RARO_TAM: float = 0.028
const MOTAS_RARO_TAM_ESTRELLA: float = 0.045
const MOTAS_RARO_VEL: float = 0.16
const MOTAS_RARO_ADELANTO: float = 0.25       ## s que ya llevan vividos al aparecer: salen repartidas, no en un montón

const T_ANTICIPA: float = 0.4                ## s de anticipación antes de girar la tapa
## 25/11 (Pablo: «usa chest open para cofres pequeños»): el gesto es `abrir_cofre_pequeno` (Chest_Open de Quaternius, 1,37 s: baja la mano a la tapa y la levanta; la tapa gira a
## los 0,53 s, Pj3D.INSTANTE_CLIP). Si el personaje no lo tiene, el de antes: agacharse (con su velocidad).
const GESTO_COFRE: String = "abrir_cofre_pequeno"
const VEL_COFRE: float = 1.0                 ## a su velocidad: ya es corto (1,37 s)
const GESTO_AGACHARSE: String = "agacharse"  ## rol de Pj3D que hacía la jugadora al abrir un cofre pequeño (Jugador3D.gesto); ahora, el de respaldo
const VEL_AGACHARSE: float = 1.8             ## a qué velocidad: el clip entero dura 3,5 s y esperar tanto para cada cofre cansaría; con 1,8 la tapa gira a los ~1 s
const T_ABRIR_SIN_CLIP: float = 0.55
const ANGULO_SIN_CLIP: float = 105.0         ## grados, solo si no hay clip
const MARGEN_VFX: float = 0.35               ## s que la cubierta dorada se queda tras acabar el clip
const SQUASH: Vector3 = Vector3(1.04, 0.93, 1.04)
const TEMBLOR: float = 0.07                  ## fracción del ángulo de apertura que sube la tapa en cada temblor
const COLOR_LUZ: Color = Color(1.0, 0.78, 0.3)

const T_APARECE: float = 0.55                ## s del «pop» de aparición
const ESCALA_APARECE: float = 0.55           ## de qué tamaño (fracción) empieza a crecer

## cofre disolver (V6 restos): el cofre se MATERIALIZA con el `disolver` común de Ocluso3D al revés (de 1 a 0: celdas que aparecen con su borde brillante) en lugar
## del pop con escala. Mientras dura (APARECIENDO) NO se puede abrir (`abrir()` solo vale en CERRADO). Sin material común (Ocluso3D apagado o el modelo
## no trae materiales convertibles, p. ej. un cofre sintético de prueba) se vuelve al pop de arriba.
const T_APARECE_DISOLVER: float = 0.9        ## s de la materialización por celdas
const CELDA_APARECE: float = 0.07            ## m; el cofre mide ~0,75: con la celda de serie (0,2) saldrían cuatro trozos
static var aparecer_disolviendo: bool = true ## interruptor: false = el pop con escala de siempre

## OCULTO y APARECIENDO van al final para no mover los valores que ya existían.
enum Estado { CERRADO, ANTICIPANDO, ABRIENDO, ABIERTO, OCULTO, APARECIENDO }

var _estado: int = Estado.CERRADO
var _raiz: Node3D = null                     ## la pieza que se enciende/apaga (el padre al preparar)
var _anim: AnimationPlayer = null
var _cuerpo: Node3D = null
var _tapa: Node3D = null
var _pestillo: Node3D = null                 ## solo el cofre raro; con él cambia la apertura (ver arriba)
var _pestillo_cerrado: Transform3D = Transform3D.IDENTITY
var _pestillo_abierto: Transform3D = Transform3D.IDENTITY
var _velos: Array = []                       ## [MeshInstance3D, ShaderMaterial propio, opacidad] mientras el brillo está puesto como `material_overlay`
static var _huecos: Dictionary = {}          ## id de la malla -> medidas de su hueco (se miden una vez)
static var _shader_brillo: Shader = null
static var _mat_motas: Dictionary = {}       ## &"punto" | &"estrella" -> material
var _gemas: Array = []                       ## [material propio, color de emisión de reposo, energía de reposo]
var _brillo_gema: MeshInstance3D = null      ## la estrella del destello, hija de la malla de la gema (va con el pestillo)
static var _mat_brillo_gema: StandardMaterial3D = null
var _asa: Node3D = null                      ## el padre de cuerpo y tapa: lo que se encoge en la anticipación
var _escala0: Vector3 = Vector3.ONE
var _q_reposo: Quaternion = Quaternion.IDENTITY
var _giro_abrir: Quaternion = Quaternion.IDENTITY     ## la rotación (en el espacio del padre de la tapa) que hace el clip al abrir
var _luz: OmniLight3D = null
var _mats_disolver: Array[ShaderMaterial] = []       ## cofre disolver: copias comunes de los materiales del cofre (se crean la primera vez que aparece)
var _tw_disolver: Tween = null
var disolver_v: float = 0.0                          ## cofre disolver: valor actual del `disolver` (1 = invisible … 0 = entero); para pruebas


## El controlador de `nodo` (lo crea y lo prepara la primera vez). Null si `nodo` no tiene cuerpo ni tapa del cofre.
static func en(nodo: Node) -> Cofre3D:
	if nodo == null:
		return null
	for h in nodo.find_children("*", "Cofre3D", true, false):
		return h as Cofre3D
	var c := Cofre3D.new()
	c.name = "Cofre3D"
	nodo.add_child(c)
	# Si `nodo` ya está en el árbol, el `_ready` de `c` lo acaba de preparar; si no, se prepara aquí (y el `_ready` posterior no repite).
	if c._tapa == null and not c.preparar(nodo):
		c.queue_free()
		return null
	return c


## 16/10 (Pablo, Bosque 01: «el cofre estaba abierto inicialmente»): el GLB sale con la tapa ABIERTA y solo `preparar` lo deja en «cerrado», pero
## `preparar` solo se llamaba al pulsar E (`Cofre3D.en`): hasta entonces el cofre se veía abierto. Ahora `arte/piezas/cofre.tscn` trae este nodo como hijo
## de la pieza y se prepara solo al entrar en el árbol: el cofre nace cerrado se coloque quien lo coloque. (Medido: sin preparar, la tapa queda a 0° y el
## cofre mide 0,85 de alto; preparado, la tapa gira y mide 0,75.)
func _ready() -> void:
	if _tapa == null and get_parent() != null:
		preparar(get_parent())


## Busca en `raiz` el cuerpo, la tapa y el AnimationPlayer. false si no está la tapa (no hay nada que abrir).
func preparar(raiz: Node) -> bool:
	_raiz = raiz as Node3D
	_cuerpo = raiz.find_child(NODO_CUERPO, true, false) as Node3D
	_tapa = raiz.find_child(NODO_TAPA, true, false) as Node3D
	if _tapa == null:
		return false
	_asa = (_tapa.get_parent() as Node3D) if _tapa.get_parent() is Node3D else null
	if _asa != null:
		_escala0 = _asa.scale
	for a in raiz.find_children("*", "AnimationPlayer", true, false):
		if (a as AnimationPlayer).has_animation(CLIP_ABRIR):
			_anim = a as AnimationPlayer
			break
	# La pose de reposo del GLB NO es la cerrada (la tapa sale ya girada): se parte de la del clip «cerrado», que es la que se ve y a la que se vuelve.
	if _anim != null and _anim.has_animation(CLIP_CERRADO):
		_anim.play(CLIP_CERRADO)
		_anim.seek(0.0, true)
		_anim.pause()
	_q_reposo = _tapa.quaternion
	_giro_abrir = _giro_del_clip()
	_preparar_pestillo(raiz)
	add_to_group("cofre_3d")
	var id: String = str(raiz.get_meta("id", raiz.name)).to_lower()
	calidad = "legendario" if "legendario" in id else ("epico" if "epico" in id else (Objetos.CALIDAD_RARO if Objetos.CALIDAD_RARO in id else "comun"))
	# 5/12 (playtest de la V8, Pablo: «quitaría las estrellas de los cofres; el propio diseño y su brillo ya dan distinción»): la placa con estrellas
	# ya no se monta. `CON_ESTRELLAS = true` la devuelve; el resto del guion ya comprueba `estrellas != null`.
	if CON_ESTRELLAS:
		estrellas = CofreEstrellas3D.new()
		estrellas.name = "Estrellas"
		add_child(estrellas)
		estrellas.preparar(calidad, _caja())
	return true


func esta_abierto() -> bool:
	return _estado == Estado.ABIERTO


func esta_oculto() -> bool:
	return _estado == Estado.OCULTO


func estado_nombre() -> StringName:
	match _estado:
		Estado.OCULTO: return &"oculto"
		Estado.APARECIENDO: return &"apareciendo"
		Estado.ABIERTO: return &"abierto"
		Estado.CERRADO: return &"cerrado"
	return &"abriendo"      # ANTICIPANDO y ABRIENDO: para fuera es lo mismo


## Lo deja invisible y sin poder abrirse, sin animación. Si estaba abierto o abriéndose, la pose se queda como esté (al reaparecer se parte de «cerrado»).
func ocultar() -> void:
	if _tapa == null:
		return
	cerrar()
	_estado = Estado.OCULTO
	if _raiz != null:
		_raiz.visible = false


## oculto → cerrado con efecto. false si no estaba oculto (idempotente: llamarlo dos veces no repite el efecto).
func aparecer() -> bool:
	if _estado != Estado.OCULTO or _tapa == null or not is_inside_tree():
		return false
	_estado = Estado.APARECIENDO
	if _raiz != null:
		_raiz.visible = true
	var caja: AABB = _caja()
	var centro: Vector3 = caja.position + caja.size * 0.5
	var dur: float = T_APARECE                   # cofre disolver: duración de esta aparición (la del pop o la del disolver)
	# 1) Pop: crece desde ESCALA_APARECE con un pequeño rebote (TRANS_BACK pasa de 1 y vuelve). Se parte del tamaño de reposo, no de 1, por si el nodo viene escalado.
	if _empezar_disolver():                      # cofre disolver: materialización por celdas en lugar del pop
		dur = T_APARECE_DISOLVER
	elif _asa != null:
		_asa.scale = _escala0 * ESCALA_APARECE
		var ts: Tween = _tween_apertura(_asa)
		ts.tween_property(_asa, "scale", _escala0, T_APARECE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 2) Destello dorado que sube y se apaga (misma luz y color que la anticipación, para que se lea como «lo mismo que se abre»).
	var luz := OmniLight3D.new()
	luz.light_color = Objetos.CALIDADES.get(calidad, Objetos.CALIDADES["comun"])["color"]
	luz.light_energy = 0.0
	luz.omni_range = maxf(caja.size.x, caja.size.z) * 3.5
	luz.shadow_enabled = false
	luz.position = centro
	add_child(luz)
	var tl: Tween = _tween_apertura(luz)
	tl.tween_property(luz, "light_energy", 2.4, dur * 0.25)
	tl.tween_property(luz, "light_energy", 0.0, dur * 1.2).set_trans(Tween.TRANS_SINE)
	tl.tween_callback(luz.queue_free)
	# 3) Motas doradas que salen hacia fuera (las de la anticipación entran; estas salen: el gesto es el contrario).
	_motas_color(self, centro, 36, 0.8, 0.08, 1.8, false, false, maxf(caja.size.x, caja.size.z) * 0.4, Vector3.UP, 70.0)
	var fin: Tween = _tween_apertura(self)
	fin.tween_interval(dur)
	fin.tween_callback(_terminar_aparicion)
	return true


func _terminar_aparicion() -> void:
	if _estado != Estado.APARECIENDO:        # alguien llamó a ocultar()/poner_estado() mientras animaba
		return
	_poner_disolver(0.0)                         # cofre disolver: entero (por si el tween no llegó exacto)
	_estado = Estado.CERRADO
	aparecido.emit()


## oculto → cerrado sin efecto ni señal (cargar una partida). No hace nada si no estaba oculto.
func aparecer_ya() -> void:
	if _estado != Estado.OCULTO:
		return
	cerrar()
	if _raiz != null:
		_raiz.visible = true


## Restaura de golpe un estado guardado. Nombre desconocido: no hace nada (mejor que adivinar).
func poner_estado(nombre: StringName) -> void:
	match nombre:
		&"oculto": ocultar()
		&"cerrado":
			cerrar()
			if _raiz != null:
				_raiz.visible = true
		&"abierto":
			if _raiz != null:
				_raiz.visible = true
			abrir_ya()


## La rotación que hace el clip «abrir» sobre la tapa: la del último fotograma respecto a la del primero. Sirve para saber el eje de la bisagra
## sin suponerlo (varía con cómo se exportó el modelo) y cuánto sube. Sin clip: ANGULO_SIN_CLIP sobre X.
func _giro_del_clip() -> Quaternion:
	if _anim != null:
		var an: Animation = _anim.get_animation(CLIP_ABRIR)
		var raiz_anim: Node = _anim.get_node_or_null(_anim.root_node)
		for i in range(an.get_track_count()):
			if an.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var ruta: String = String(an.track_get_path(i))
			if not ruta.ends_with(NODO_TAPA) and not ruta.contains(NODO_TAPA + ":"):
				continue
			var n: int = an.track_get_key_count(i)
			if n >= 2:
				var q0: Quaternion = an.track_get_key_value(i, 0)
				var q1: Quaternion = an.track_get_key_value(i, n - 1)
				return (q1 * q0.inverse()).normalized()
	return Quaternion(Vector3.RIGHT, deg_to_rad(-ANGULO_SIN_CLIP))


## Caja del cuerpo en el espacio de este nodo (donde cuelgan las partículas y la luz). El borde de arriba es donde sale el oro.
func _caja() -> AABB:
	var base: Node = _cuerpo if _cuerpo != null else (_asa if _asa != null else self)
	var caja := AABB()
	var primero: bool = true
	var a_local: Transform3D = global_transform.affine_inverse()
	# find_children no incluye al propio nodo, y en el GLB real `cofre_cuerpo` ES la malla (sin hijos): se añade a mano.
	var mallas: Array = base.find_children("*", "MeshInstance3D", true, false)
	if base is MeshInstance3D:
		mallas.push_front(base)
	for mi in mallas:
		var m := mi as MeshInstance3D
		var c: AABB = (a_local * m.global_transform) * m.get_aabb()
		caja = c if primero else caja.merge(c)
		primero = false
	if primero:
		caja = AABB(Vector3(-0.4, 0.0, -0.3), Vector3(0.8, 0.45, 0.6))
	return caja


## Arranca la secuencia. Devuelve false si el cofre ya se está abriendo o ya está abierto.
## El pestillo, si lo hay, y sus dos poses (cerrado y levantado), tomadas de los clips para no depender de la pose de reposo del GLB.
func _preparar_pestillo(raiz: Node) -> void:
	_pestillo = raiz.find_child(NODO_PESTILLO, true, false) as Node3D
	if _pestillo == null:
		return
	_pestillo_cerrado = _pestillo.transform
	_pestillo_abierto = _pestillo_cerrado
	# El hueco se mide aquí, al cargar: recorre todos los triángulos y al abrir se notaría como un tirón.
	if _cuerpo is MeshInstance3D and (_cuerpo as MeshInstance3D).mesh != null:
		_hueco_cuerpo(_cuerpo as MeshInstance3D)
	if _tapa is MeshInstance3D and (_tapa as MeshInstance3D).mesh != null:
		_hueco_tapa(_tapa as MeshInstance3D)
	if _anim != null and _anim.has_animation(CLIP_PESTILLO):
		_anim.play(CLIP_PESTILLO)
		_anim.seek(_anim.get_animation(CLIP_PESTILLO).length, true)
		_anim.pause()
		_pestillo_abierto = _pestillo.transform
		_pestillo.transform = _pestillo_cerrado
		if _anim.has_animation(CLIP_CERRADO):
			_anim.play(CLIP_CERRADO)
			_anim.seek(0.0, true)
			_anim.pause()
			_pestillo_cerrado = _pestillo.transform


## `sin_anticipacion` (B2, ceremonia del cofre legendario): la ceremonia ya ha hecho su propia anticipación (temblor a oscuras): la tapa gira YA, sin los 0,4 s de squash/luz/motas.
func abrir(sin_anticipacion: bool = false) -> bool:
	if _estado != Estado.CERRADO or _tapa == null or not is_inside_tree():
		return false
	_estado = Estado.ANTICIPANDO
	if sin_anticipacion:
		_girar_tapa()
		return true
	var espera: float = 0.0 if gesto_externo else _agachar_jugadora()
	if espera > 0.0:
		var t0: Tween = _tween_apertura(self)
		t0.tween_interval(espera)
		t0.tween_callback(_empezar_anticipacion)
	else:
		_empezar_anticipacion()
	return true


## COFRES PEQUEÑOS (24/10): la jugadora se agacha (clip `agacharse`) y gira hacia el cofre; la anticipación y la tapa se retrasan lo justo para que la tapa gire cuando sus manos llegan
## abajo (Pj3D.instante_clip). Devuelve lo que hay que esperar antes de anticipar (0 = sin gesto: no hay jugadora, está ocupada o ya la lleva otra animación, como la secuencia del
## cofre legendario, que usa `abrir_cofre`).
func _agachar_jugadora() -> float:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node = lanz.get("jugador") as Node if lanz != null else null
	if j == null or not j.has_method("gesto") or not is_instance_valid(j):
		return 0.0
	var rol: String = GESTO_COFRE
	var vel: float = VEL_COFRE
	var dur: float = float(j.call("gesto", rol, vel))
	if dur <= 0.0:
		rol = GESTO_AGACHARSE
		vel = VEL_AGACHARSE
		dur = float(j.call("gesto", rol, vel))
	if dur <= 0.0:
		return 0.0
	var hacia: Vector3 = global_position - (j as Node3D).global_position
	hacia.y = 0.0
	if hacia.length() > 0.01 and j.has_method("mirar_hacia"):
		j.call("mirar_hacia", hacia)
	# Con pestillo, la mano llega cuando SALTA el pestillo (lo primero que se ve); en los demás, cuando gira la tapa, T_ANTICIPA después.
	return maxf(Pj3D.instante_clip(rol) / vel - (0.0 if _pestillo != null else T_ANTICIPA), 0.0)


func _empezar_anticipacion() -> void:
	if _estado != Estado.ANTICIPANDO:        # alguien llamó a cerrar()/poner_estado() durante la espera del gesto
		return
	Sfx.play(self, "creak")                  # gamefeel U5: la bisagra cruje al anticipar
	var dura: float = T_ANTICIPA
	if _pestillo != null:
		dura = T_PESTILLO
		_saltar_pestillo()
	else:
		_anticipacion()
	var tw: Tween = _tween_apertura(self)
	tw.tween_interval(dura)
	tw.tween_callback(_girar_tapa)


func _anticipacion() -> void:
	if estrellas != null:
		var te: Tween = _tween_apertura(self)
		te.tween_method(func(v: float) -> void: estrellas.iluminar(v), 0.0, 1.0, T_ANTICIPA)
	var caja: AABB = _caja()
	var centro_alto: Vector3 = caja.position + Vector3(caja.size.x * 0.5, caja.size.y, caja.size.z * 0.5)
	# 1) Luz dorada que sube.
	_luz = OmniLight3D.new()
	_luz.light_color = Objetos.CALIDADES.get(calidad, Objetos.CALIDADES["comun"])["color"]
	_luz.light_energy = 0.0
	_luz.omni_range = maxf(caja.size.x, caja.size.z) * 3.5
	_luz.shadow_enabled = false
	_luz.position = centro_alto
	add_child(_luz)
	var tl: Tween = _tween_apertura(_luz)
	tl.tween_property(_luz, "light_energy", 1.2, T_ANTICIPA).set_trans(Tween.TRANS_QUAD)
	# 2) Motas que se reúnen desde fuera hacia la juntura (acaban justo cuando se abre).
	var radio: float = maxf(caja.size.x, caja.size.z) * 0.85
	_motas_color(self, centro_alto - Vector3(0.0, caja.size.y * 0.1, 0.0), 44, T_ANTICIPA * 1.1, 0.1, radio / (T_ANTICIPA * 0.8), true, false, radio)
	# 3) El cofre se encoge (squash) y recupera, y la tapa tiembla hacia arriba dos veces (nunca hacia abajo: se metería en el cuerpo).
	if _asa != null:
		var ts: Tween = _tween_apertura(_asa)
		ts.tween_property(_asa, "scale", _escala0 * SQUASH, T_ANTICIPA * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ts.tween_property(_asa, "scale", _escala0, T_ANTICIPA * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tt: Tween = _tween_apertura(_tapa)
	var eje: Vector3 = _giro_abrir.get_axis()
	var ang: float = _giro_abrir.get_angle() * TEMBLOR
	for par in [[0.0, 1.0], [1.0, 0.0], [0.0, 0.6], [0.6, 0.0]]:
		tt.tween_method(_inclinar_tapa.bind(eje, ang), float(par[0]), float(par[1]), T_ANTICIPA * 0.25)


func _inclinar_tapa(f: float, eje: Vector3, ang: float) -> void:
	_tapa.quaternion = Quaternion(eje, ang * f) * _q_reposo


func _girar_tapa() -> void:
	if _estado != Estado.ANTICIPANDO:
		return
	_estado = Estado.ABRIENDO
	_tapa.quaternion = _q_reposo
	abriendo.emit()
	Sfx.play(self, "cofre_tapa")             # gamefeel U5: el chasquido seco de la tapa
	var dura: float = T_ABRIR_SIN_CLIP
	if _anim != null:
		dura = _anim.get_animation(CLIP_ABRIR).length
		if _pestillo != null:                    # levantado (abrir(true) llega sin haber pasado por «pestillo»); si «abrir» trae su pista, manda ella
			_pestillo.transform = _pestillo_abierto
		_anim.play(CLIP_ABRIR)
	else:
		var tw: Tween = _tween_apertura(_tapa)
		tw.tween_method(func(f: float) -> void: _tapa.quaternion = _giro_abrir.slerp(Quaternion.IDENTITY, 1.0 - f) * _q_reposo, 0.0, 1.0, dura)\
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _pestillo != null:                        # cofre raro: resplandor del fondo, sin oro ni cubierta
		_brillo_interior(dura)
		var fin_p: Tween = _tween_apertura(self)
		fin_p.tween_interval(dura)
		fin_p.tween_callback(_terminar)
		return
	# Ráfaga dorada por el interior, que se alarga mientras gira la tapa, y la cubierta que tapa el hueco.
	var caja: AABB = _caja()
	var borde: Vector3 = caja.position + Vector3(caja.size.x * 0.5, caja.size.y * 0.92, caja.size.z * 0.5)
	_motas_color(self, borde, 44, 0.95, 0.085, 2.4, false, false, minf(caja.size.x, caja.size.z) * 0.3, Vector3.UP, 32.0)
	var continuo: GPUParticles3D = _motas_color(self, borde, 36, 0.7, 0.07, 1.6, false, true, minf(caja.size.x, caja.size.z) * 0.32, Vector3.UP, 28.0)
	if continuo != null:                     # el retraso es de las propias motas: si se van antes con el cofre, no salta
		var tc: Tween = continuo.create_tween()
		tc.tween_property(continuo, "emitting", false, 0.0).set_delay(dura * 0.9)
		tc.tween_callback(continuo.queue_free).set_delay(1.0)
	_cubierta_color(self, caja.position + Vector3(caja.size.x * 0.5, caja.size.y * 0.9, caja.size.z * 0.5),
			caja.size.x * 1.15, caja.size.z * 1.15, dura + MARGEN_VFX)
	if _luz != null:
		var tl: Tween = _tween_apertura(_luz)
		tl.tween_property(_luz, "light_energy", 3.0, 0.08)
		tl.tween_property(_luz, "light_energy", 0.0, dura + MARGEN_VFX + 0.2).set_trans(Tween.TRANS_SINE)
		tl.tween_callback(_luz.queue_free)
	var fin: Tween = _tween_apertura(self)
	fin.tween_interval(dura)
	fin.tween_callback(_terminar)


func _terminar() -> void:
	if _estado != Estado.ABRIENDO:
		return
	if estrellas != null:
		estrellas.iluminar(0.0, true)
	_estado = Estado.ABIERTO
	if _pestillo != null:                        # antes de la señal: si quien escucha llama a cerrar(), se las lleva
		_soltar_motas_raro()
	abierto.emit()


## Pone el cofre ya abierto sin animación ni efectos (cargar una partida). No emite `abierto`: el botín ya se soltó.
func abrir_ya() -> void:
	_parar_animaciones()
	if estrellas != null:
		estrellas.iluminar(0.0, true)
	if _tapa == null:
		return
	_parar_disolver()                            # cofre disolver
	_estado = Estado.ABIERTO
	if _raiz != null:
		_raiz.visible = true
	if _pestillo != null:                        # ANTES del clip: la pose de «abierto» es la última clave de «abrir»; la levantada queda solo si no trae su pista
		_pestillo.transform = _pestillo_abierto
	if _anim != null:
		_anim.play(CLIP_ABRIR)
		_anim.seek(_anim.get_animation(CLIP_ABRIR).length, true)
		_anim.pause()
	else:
		_tapa.quaternion = _giro_abrir * _q_reposo


## Lo deja cerrado sin animación (reiniciar el nivel).
func cerrar() -> void:
	_parar_animaciones()
	if estrellas != null:
		estrellas.iluminar(0.0)
	if _tapa == null:
		return
	_parar_disolver()                            # cofre disolver
	_estado = Estado.CERRADO
	if _raiz != null:
		_raiz.visible = true       # cerrado = visible; para esconderlo está ocultar()
	if _anim != null:
		_anim.stop()
		if _anim.has_animation(CLIP_CERRADO):
			_anim.play(CLIP_CERRADO)
			_anim.seek(0.0, true)
			_anim.pause()
	_tapa.quaternion = _q_reposo
	if _pestillo != null:
		_pestillo.transform = _pestillo_cerrado
	if _asa != null:
		_asa.scale = _escala0

## --- cofre disolver (V6 restos) ---

## Arranca la materialización por celdas (disolver 1 → 0 en T_APARECE_DISOLVER). false si no se puede (interruptor apagado, sin materiales convertibles):
## quien llama usa entonces el pop con escala.
func _empezar_disolver() -> bool:
	if not aparecer_disolviendo or not Ocluso3D.usar_quemado_disolver or _raiz == null:
		return false
	if _mats_disolver.is_empty():
		Ocluso3D.preparar()                      # idempotente
		_mats_disolver = Ocluso3D.convertir_nodo(_asa if _asa != null else _raiz)
		for m in _mats_disolver:
			Ocluso3D.configurar_disolver(m, Ocluso3D.DISOLVER_COLOR, CELDA_APARECE)
	if _mats_disolver.is_empty():
		return false
	_poner_disolver(1.0)
	_tw_disolver = _tween_apertura(self)
	_tw_disolver.tween_method(_poner_disolver, 1.0, 0.0, T_APARECE_DISOLVER)
	return true


func _poner_disolver(v: float) -> void:
	disolver_v = v
	if estrellas != null:
		estrellas.visible = v < 0.3
	for m in _mats_disolver:
		Ocluso3D.poner_disolver(m, v)


## Corta la materialización (si la había) y deja el cofre entero.
func _parar_disolver() -> void:
	if _tw_disolver != null and _tw_disolver.is_valid():
		_tw_disolver.kill()
	_tw_disolver = null
	_poner_disolver(0.0)


func _tween_apertura(nodo: Node) -> Tween:
	var tw: Tween = nodo.create_tween()
	_tweens_apertura.append(tw)
	return tw

func _parar_animaciones() -> void:
	for tw in _tweens_apertura:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens_apertura.clear()
	_quitar_brillo()
	_apagar_gema()
	for hijo in get_children():
		if hijo is GPUParticles3D or hijo is Light3D or hijo.name == "CubiertaApertura":
			(hijo as Node3D).visible = false
			hijo.queue_free()
	if is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null

## --- Cofre con pestillo ---

func _saltar_pestillo() -> void:
	if _anim != null and _anim.has_animation(CLIP_PESTILLO):
		_anim.play(CLIP_PESTILLO)
	else:
		_pestillo.transform = _pestillo_abierto
	_destellar_gema()


## Los materiales de la gema, con una copia PROPIA por cofre. Se buscan cada vez por el nombre del material de la MALLA: `Ocluso3D` puede haber sustituido el que se dibuja
## (ShaderMaterial, sin nombre) después de preparar el cofre.
func _materiales_gema() -> Array:
	var res: Array = []
	if _raiz == null:
		return res
	for n in _raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var base: Material = mi.mesh.surface_get_material(s)
			if base == null or base.resource_name != MATERIAL_GEMA:
				continue
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_active_material(s)
			if int(mat.get_meta("gema_de", 0)) != get_instance_id():
				mat = mat.duplicate() as Material
				mat.set_meta("gema_de", get_instance_id())
				if mi.material_override != null:
					mi.material_override = mat
				else:
					mi.set_surface_override_material(s, mat)
			res.append(mat)
	return res


func _destellar_gema() -> void:
	_apagar_gema()
	for mat: Material in _materiales_gema():
		var color: Color = Color.BLACK
		var energia: float = 0.0
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			color = sm.emission
			energia = sm.emission_energy_multiplier if sm.emission_enabled else 0.0
		elif mat is ShaderMaterial:
			var c: Variant = (mat as ShaderMaterial).get_shader_parameter("emision")
			var e: Variant = (mat as ShaderMaterial).get_shader_parameter("emision_energia")
			if c is Color:
				color = c
			if e != null:
				energia = float(e)
		_gemas.append([mat, color, energia])
	if _gemas.is_empty():
		return
	_poner_brillo_gema()
	var tw: Tween = _tween_apertura(self)
	tw.tween_method(_encender_gema, 0.0, 1.0, T_GEMA_SUBE)
	tw.tween_interval(T_GEMA_AGUANTA)
	tw.tween_method(_encender_gema, 1.0, 0.0, T_GEMA_BAJA).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_apagar_gema)


## 0 = la emisión de reposo, 1 = el pico del destello.
func _encender_gema(f: float) -> void:
	for g in _gemas:
		var reposo: Color = g[1]
		Ocluso3D.poner_emision(g[0], reposo.lerp(COLOR_BRILLO, f), float(g[2]) + GEMA_ENERGIA_DESTELLO * f)
	if is_instance_valid(_brillo_gema):
		_brillo_gema.scale = Vector3.ONE * maxf(f, 0.001)


func _apagar_gema() -> void:
	_encender_gema(0.0)
	_gemas.clear()
	if is_instance_valid(_brillo_gema):
		_brillo_gema.free()
	_brillo_gema = null


## La estrella pequeña en la esquina de arriba a la derecha de la gema: con la emisión sola, el destello se lee poco a la distancia de juego.
func _poner_brillo_gema() -> void:
	for n in _raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var base: Material = mi.mesh.surface_get_material(s)
			if base == null or base.resource_name != MATERIAL_GEMA:
				continue
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var caja := AABB(v[0], Vector3.ZERO)
			for p in v:
				caja = caja.expand(p)
			if _mat_brillo_gema == null:
				_mat_brillo_gema = _material_mota(&"estrella").duplicate() as StandardMaterial3D
				_mat_brillo_gema.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			var q := QuadMesh.new()
			q.size = Vector2.ONE * TAM_BRILLO_GEMA
			q.material = _mat_brillo_gema
			_brillo_gema = MeshInstance3D.new()
			_brillo_gema.name = "BrilloGema"
			_brillo_gema.mesh = q
			_brillo_gema.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_brillo_gema.position = caja.end + Vector3(0.012, 0.0, 0.016)
			_brillo_gema.scale = Vector3.ONE * 0.001
			mi.add_child(_brillo_gema)
			return


## El hueco de la malla `mi`, medido lanzando rayos contra sus triángulos: suelo y borde (alturas) y medio ancho/fondo abajo y arriba, alrededor de su centro.
static func _hueco_cuerpo(mi: MeshInstance3D) -> Dictionary:
	var clave: int = mi.mesh.get_instance_id()
	if _huecos.has(clave):
		return _huecos[clave]
	var caras: PackedVector3Array = mi.mesh.get_faces()
	var c: AABB = mi.mesh.get_aabb()
	var medio: Vector3 = c.get_center()
	var alto: float = c.size.y
	var suelo: float = _rayo(caras, Vector3(medio.x, c.end.y + 0.1, medio.z), Vector3.DOWN, c.position.y + alto * 0.33).y
	var y_a: float = suelo + alto * 0.1
	var y_b: float = suelo + alto * 0.36
	var x_a: float = _rayo(caras, Vector3(medio.x, y_a, medio.z), Vector3.RIGHT, c.size.x * 0.36).x - medio.x
	var x_b: float = _rayo(caras, Vector3(medio.x, y_b, medio.z), Vector3.RIGHT, c.size.x * 0.4).x - medio.x
	var z_a: float = _rayo(caras, Vector3(medio.x, y_a, medio.z), Vector3.BACK, c.size.z * 0.3).z - medio.z
	var z_b: float = _rayo(caras, Vector3(medio.x, y_b, medio.z), Vector3.BACK, c.size.z * 0.34).z - medio.z
	var borde: float = _rayo(caras, Vector3(medio.x + x_b + c.size.x * 0.025, c.end.y + 0.1, medio.z), Vector3.DOWN, c.end.y).y
	if borde - suelo < alto * 0.2:                # malla sin hueco (un cofre macizo de prueba): proporciones de la lámina
		suelo = c.position.y + alto * 0.33
		borde = c.position.y + alto * 0.92
	# Las paredes son inclinadas: se prolonga la recta que dan las dos medidas hasta el suelo y el techo del brillo.
	var techo: float = lerpf(suelo, borde, BRILLO_TECHO)
	var en := func(y: float, va: float, vb: float) -> float: return va + (vb - va) * (y - y_a) / (y_b - y_a)
	var h: Dictionary = {"suelo": suelo, "techo": techo, "centro": Vector2(medio.x, medio.z),
			"abajo": Vector2(en.call(suelo, x_a, x_b), en.call(suelo, z_a, z_b)), "arriba": Vector2(en.call(techo, x_a, x_b), en.call(techo, z_a, z_b))}
	_huecos[clave] = h
	return h


## El hueco del interior de la tapa (en su malla): de su borde (abajo, con la tapa cerrada; el origen es la bisagra) al techo.
static func _hueco_tapa(mi: MeshInstance3D) -> Dictionary:
	var clave: int = mi.mesh.get_instance_id()
	if _huecos.has(clave):
		return _huecos[clave]
	var caras: PackedVector3Array = mi.mesh.get_faces()
	var c: AABB = mi.mesh.get_aabb()
	var medio: Vector3 = c.get_center()
	var techo: float = _rayo(caras, Vector3(medio.x, 0.02, medio.z), Vector3.UP, c.end.y * 0.7).y
	var x: float = _rayo(caras, Vector3(medio.x, techo * 0.45, medio.z), Vector3.RIGHT, c.size.x * 0.4).x - medio.x
	var z: float = _rayo(caras, Vector3(medio.x, techo * 0.12, medio.z), Vector3.BACK, c.size.z * 0.38).z - medio.z
	var h: Dictionary = {"suelo": -0.008, "techo": techo + 0.006, "centro": Vector2(medio.x, medio.z), "abajo": Vector2(x, z), "arriba": Vector2(x, z)}
	_huecos[clave] = h
	return h


## El primer punto de `caras` que toca el rayo; si no toca nada, `si_no` (en vertical, la altura; en horizontal, la distancia).
static func _rayo(caras: PackedVector3Array, origen: Vector3, dir: Vector3, si_no: float) -> Vector3:
	var mejor := Vector3.ZERO
	var dist: float = INF
	for i in range(0, caras.size(), 3):
		var p: Variant = Geometry3D.ray_intersects_triangle(origen, dir, caras[i], caras[i + 1], caras[i + 2])
		if p != null and origen.distance_to(p) < dist:
			dist = origen.distance_to(p)
			mejor = p
	if dist == INF:
		mejor = origen + dir * si_no
		if dir.y != 0.0:
			mejor = Vector3(origen.x, si_no, origen.z)
	return mejor


## Pinta SOLO lo de dentro del hueco: entre suelo y techo, dentro de las paredes inclinadas y con la cara mirando hacia dentro (o hacia arriba en el fondo).
const CODIGO_BRILLO: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform vec4 color : source_color;
uniform vec4 claro : source_color;
uniform vec4 hondo : source_color;
uniform float intensidad = 0.0;
uniform float pared = 1.0;        // 1 = la pared entera encendida; 0 = el degradado desde el fondo
uniform float es_tapa = 0.0;
uniform float suelo;
uniform float techo;
uniform float holgura = 0.006;
uniform vec2 centro;
uniform vec2 abajo;
uniform vec2 arriba;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = VERTEX;
	n = NORMAL;
}
void fragment() {
	float h = (p.y - suelo) / (techo - suelo);
	if (h < -0.05 || h > 1.0) discard;
	vec2 medio = mix(abajo, arriba, clamp(h, 0.0, 1.0)) + vec2(holgura);
	vec2 q = p.xz - centro;
	if (abs(q.x) > medio.x || abs(q.y) > medio.y) discard;
	float a;
	vec3 c;
	if (es_tapa > 0.5) {
		if (dot(n, vec3(centro.x, suelo - 0.02, centro.y) - p) <= 0.0) discard;
		float t = (q.y + abajo.y) / (2.0 * abajo.y);      // 0 junto a la bisagra: abierta la tapa, es lo que queda abajo
		a = 1.0 - smoothstep(0.0, 0.32, t);
		c = color.rgb;
	} else {
		bool fondo = n.y > 0.5;
		bool lado = (n.x * sign(q.x) < -0.5) || (n.z * sign(q.y) < -0.5);
		if (!fondo && !lado) discard;
		float k = clamp(h, 0.0, 1.0);
		a = 1.0 - smoothstep(mix(0.08, 0.85, pared), mix(1.0, 1.35, pared), k);
		float lejos = max(abs(q.x) / abajo.x, abs(q.y) / abajo.y);
		c = mix(claro.rgb, color.rgb, clamp(max(k * 2.4, (lejos - 0.45) * 0.9), 0.0, 1.0));
		c = mix(c, hondo.rgb, clamp(max(smoothstep(0.3, 0.85, k), smoothstep(0.8, 1.15, lejos) * 0.6), 0.0, 1.0));
	}
	ALBEDO = c;
	ALPHA = a * intensidad;
}
"""


func _poner_velo(mi: MeshInstance3D, h: Dictionary, alfa: float, es_tapa: bool) -> void:
	if _shader_brillo == null:
		_shader_brillo = Shader.new()
		_shader_brillo.code = CODIGO_BRILLO
	var m := ShaderMaterial.new()                 # propio de este cofre
	m.shader = _shader_brillo
	m.set_shader_parameter("color", COLOR_BRILLO)
	m.set_shader_parameter("claro", COLOR_BRILLO_FONDO)
	m.set_shader_parameter("hondo", COLOR_BRILLO_ALTO)
	m.set_shader_parameter("intensidad", 0.0)
	m.set_shader_parameter("pared", 1.0)
	m.set_shader_parameter("es_tapa", 1.0 if es_tapa else 0.0)
	m.set_shader_parameter("holgura", HUECO_HOLGURA)
	for k: String in ["suelo", "techo", "centro", "abajo", "arriba"]:
		m.set_shader_parameter(k, h[k])
	mi.material_overlay = m
	_velos.append([mi, m, alfa])


## El resplandor del hueco: se enciende con las paredes enteras, baja al fondo, aguanta hasta un poco después de abrir y se apaga solo.
func _brillo_interior(dura_abrir: float) -> void:
	_quitar_brillo()
	var cuerpo := _cuerpo as MeshInstance3D
	if cuerpo != null and cuerpo.mesh != null:
		_poner_velo(cuerpo, _hueco_cuerpo(cuerpo), BRILLO_ALFA, false)
	var tapa := _tapa as MeshInstance3D
	if tapa != null and tapa.mesh != null:
		_poner_velo(tapa, _hueco_tapa(tapa), BRILLO_ALFA_TAPA, true)
	if _velos.is_empty():
		return
	var tw: Tween = _tween_apertura(self)
	tw.tween_method(_poner_brillo, 0.0, 1.0, T_BRILLO_SUBE)
	tw.tween_interval(maxf(dura_abrir - T_BRILLO_SUBE, 0.0) + T_BRILLO_MANTIENE)
	tw.tween_method(_poner_brillo, 1.0, 0.0, T_BRILLO_APAGA).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_quitar_brillo)
	var tp: Tween = _tween_apertura(self)
	tp.tween_interval(T_BRILLO_PARED)
	tp.tween_method(_poner_pared, 1.0, 0.0, T_BRILLO_BAJA_PARED).set_trans(Tween.TRANS_SINE)


func _poner_brillo(f: float) -> void:
	for v in _velos:
		(v[1] as ShaderMaterial).set_shader_parameter("intensidad", float(v[2]) * f)


func _poner_pared(f: float) -> void:
	for v in _velos:
		(v[1] as ShaderMaterial).set_shader_parameter("pared", f)


func _quitar_brillo() -> void:
	for v in _velos:
		var mi: Variant = v[0]
		if is_instance_valid(mi) and (mi as MeshInstance3D).material_overlay == v[1]:
			(mi as MeshInstance3D).material_overlay = null
	_velos.clear()


## Pocas motas brillantes, puntos y estrellas de cuatro puntas, repartidas dentro del hueco y sobre la boca.
func _soltar_motas_raro() -> void:
	var cuerpo := _cuerpo as MeshInstance3D
	if cuerpo == null or cuerpo.mesh == null or VfxCalidad3D.sin_motas:
		return
	var h: Dictionary = _hueco_cuerpo(cuerpo)
	var boca: float = float(h["techo"])
	var base: float = lerpf(float(h["suelo"]), boca, 0.55)
	var medio: Vector2 = h["abajo"]
	var centro: Vector2 = h["centro"]
	var local: Transform3D = global_transform.affine_inverse() * cuerpo.global_transform
	var pos: Vector3 = local * Vector3(centro.x, lerpf(base, boca + 0.08, 0.5), centro.y)
	var caja := Vector3(medio.x * 0.85, (boca + 0.08 - base) * 0.5, medio.y * 0.8)
	_emisor_raro(&"punto", pos, caja, MOTAS_RARO, MOTAS_RARO_TAM)
	_emisor_raro(&"estrella", pos + Vector3(0.0, 0.03, 0.0), caja, MOTAS_RARO_ESTRELLAS, MOTAS_RARO_TAM_ESTRELLA)


func _emisor_raro(forma: StringName, pos: Vector3, caja: Vector3, n: int, tam: float) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = n
	gp.lifetime = MOTAS_RARO_VIDA
	gp.one_shot = true
	gp.explosiveness = 0.75
	gp.preprocess = MOTAS_RARO_ADELANTO
	gp.local_coords = true
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caja
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = MOTAS_RARO_VEL * 0.3
	pm.initial_velocity_max = MOTAS_RARO_VEL
	pm.gravity = Vector3.ZERO
	pm.scale_min = tam * 0.6
	pm.scale_max = tam * 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.15, 1.0))
	curva.add_point(Vector2(0.65, 0.8))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	gp.process_material = pm
	var q := QuadMesh.new()
	q.material = _material_mota(forma)
	gp.draw_pass_1 = q
	gp.position = pos
	add_child(gp)
	gp.emitting = true
	var tw: Tween = gp.create_tween()
	tw.tween_interval(MOTAS_RARO_VIDA + 0.3)
	tw.tween_callback(gp.queue_free)


## Blanco en el centro y cian alrededor; la estrella, cuatro puntas finas. Textura generada (sin PNG).
static func _material_mota(forma: StringName) -> StandardMaterial3D:
	if _mat_motas.has(forma):
		return _mat_motas[forma]
	const LADO: int = 48
	var img := Image.create(LADO, LADO, false, Image.FORMAT_RGBA8)
	for y in LADO:
		for x in LADO:
			var p: Vector2 = (Vector2(x + 0.5, y + 0.5) / LADO - Vector2(0.5, 0.5)) * 2.0
			var d: float = p.length()
			var a: float = clampf((0.75 - d) * 2.2, 0.0, 1.0)
			if forma == &"estrella":
				var punta: float = sqrt(absf(p.x)) + sqrt(absf(p.y))      # astroide: cuatro puntas
				a = maxf(clampf((1.0 - punta) * 5.0, 0.0, 1.0), clampf((0.3 - d) * 3.0, 0.0, 1.0))
			var color: Color = Color.WHITE.lerp(COLOR_BRILLO, clampf(d * 2.0 - 0.2, 0.0, 1.0))
			img.set_pixel(x, y, Color(color, a))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(1.5, 1.5, 1.5)          # HDR: el bloom las recoge
	_mat_motas[forma] = m
	return m


func _motas_color(padre: Node3D, pos: Vector3, n: int, vida: float, tam: float, vel: float, dentro: bool = false, continuo: bool = false, radio: float = 0.1, direccion: Vector3 = Vector3.UP, abanico: float = 40.0) -> GPUParticles3D:
	if calidad == "comun":
		return VfxKit3D.oro_motas(padre, pos, n, vida, tam, vel, dentro, continuo, radio, direccion, abanico)
	return VfxCalidad3D.motas(padre, padre.to_global(pos), Objetos.CALIDADES[calidad]["color"], n, vida, tam, vel, radio, continuo, direccion, abanico)

func _cubierta_color(padre: Node3D, centro: Vector3, ancho: float, fondo: float, dura: float) -> void:
	var cubierta: Node3D = VfxKit3D.oro_cubierta(padre, centro, ancho, fondo, dura)
	cubierta.name = "CubiertaApertura"
	for hijo in cubierta.get_children():
		if hijo is MeshInstance3D:
			var mat := hijo.material_override as StandardMaterial3D
			var color: Color = Objetos.CALIDADES[calidad]["color"]
			mat.albedo_color = Color(color * 1.1, mat.albedo_color.a)
