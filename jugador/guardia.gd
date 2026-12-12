class_name Guardia
extends RefCounted

## 5/12/2026 · LA GUARDIA (decisión de Pablo): una cúpula que se SOSTIENE con un botón propio (clic derecho o C), fuera del libro de hechizos (no es un glifo ni entra en la combinatoria), como el escudo de Smash Bros:
## se gasta, se rompe y te deja aturdida, y levantada justo a tiempo es una GUARDIA PERFECTA.
##
##   · Mientras se sostiene: no se lanza, no se golpea (F), no se corre, no se salta, no se bebe; se anda a VEL_MULT. La voltereta SÍ vale y baja la guardia. No se levanta rodando, tambaleándose, con el libro abierto,
##     apuntando, cargando un objeto ni aturdida.
##   · AGUANTE (0..AGUANTE_MAX): sostenerla gasta GASTO_SOSTENER/s; cada golpe parado gasta su daño BRUTO (antes de la defensa). Se recupera a RECUPERA/s tras ESPERA_RECUPERA s sin tenerla levantada. Hacen falta
##     MIN_LEVANTAR para levantarla. La cúpula encoge con el aguante (de RADIO a RADIO_MIN).
##   · ROTURA: con el aguante a 0 se rompe: el golpe que la rompe NO hace daño, estallido, y ATURDIDA_S s aturdida (sin moverse, lanzar, rodar ni guardia; vulnerable). Al acabar, AGUANTE_TRAS_ROTURA.
##   · PERFECTA: lo que llega dentro de VENTANA_PERFECTA s desde que se levantó no gasta aguante, da TINTA_PERFECTA de tinta, aturde a quien pega cuerpo a cuerpo (ATURDE_PERFECTA s, y lo empuja) y DEVUELVE la flecha a
##     su tirador. Una por levantamiento; levantarla antes de ENFRIA_PERFECTA s de haberla bajado no da ventana.
##   · QUÉ PARA: por defecto todo golpe y proyectil (cuerpo a cuerpo, flechas, bolas, aliento). Lo que viene del suelo o es pesado la ATRAVIESA: `Jugador3D.recibir_dano(c, desde, true)` (puñetazo y raíces del elemental,
##     mazazo del gólem, salto del limo, embestida del verraco, explosión de barril, trampas mecánicas). Su aviso (`AvisoAtaque3D.marcar_imparable`) es MORADO: rojo = se puede parar o rodar, morado = solo rodar.
##   · No es una `Burbuja` (Lanzador3D): se consulta aparte (`Lanzador3D.guardia_contiene`, `Guardia.contiene`). Los proyectiles entran por `Contacto.flecha_en` (flecha) y `BolaVeneno3D` (bola).
##   · INFUSIÓN (5/12, Pablo): con la guardia LEVANTADA, la tecla de lanzar objeto (G) no lanza: GASTA una unidad del lanzable elegido en la rueda y le da su propiedad a la guardia durante INFUSION_S s
##     (tabla INFUSIONES; sigue aunque se baje y se vuelva a subir; una sola a la vez, la nueva sustituye). Efecto sobre quien pega cuerpo a cuerpo contra una guardia que PARA (o es perfecta):
##     ardiente = lo quema, pegajosa = lo ralentiza, húmeda = lo moja; velada = suelta humo y los de alrededor pierden de vista a la jugadora VELO_S s. Diario: guardia_infusion {objeto, efecto}.
##     7/12, sobre las flechas que para: ardiente = la flecha rebota ARDIENDO (y prende lo que toca al caer); húmeda = la flecha ardiendo se APAGA en vapor (acción «apaga» de Contacto).
## Lo crea `Jugador3D._process` la primera vez y lo avanza cada fotograma con `paso(delta)`. Con `ACTIVA` = false el juego queda como antes. Diario: guardia_sube, guardia_baja, guardia_para, guardia_perfecta,
## guardia_rota, guardia_atravesada (y guardia_devuelve cuando una flecha vuelve a su tirador).

## ---- Valores de diseño (Pablo los ajusta aquí) ----
static var ACTIVA: bool = true                      ## false = no hay guardia (el botón no hace nada y todos los golpes entran como antes)
static var AGUANTE_MAX: float = 60.0                ## aguante con el que se parte (y tope de la recuperación)
static var GASTO_SOSTENER: float = 5.0              ## aguante por segundo que cuesta tenerla levantada
static var RECUPERA: float = 14.0                   ## aguante por segundo que se recupera con la guardia baja...
static var ESPERA_RECUPERA: float = 1.0             ## ...a partir de estos s sin tenerla levantada
static var MIN_LEVANTAR: float = 8.0                ## aguante mínimo para poder levantarla
static var VEL_MULT: float = 0.45                   ## × la velocidad de andar mientras la sostiene
static var EMPUJE_MULT: float = 0.25                ## × el empuje que recibe al parar un golpe (el de siempre es Jugador3D.EMPUJE_GOLPE)
static var RADIO: float = 1.3                       ## radio de la cúpula con el aguante lleno (u)
static var RADIO_MIN: float = 0.75                  ## radio con el aguante a 0 (u)
static var ALTO_CENTRO: float = 0.9                 ## altura del centro de la cúpula sobre los pies (u)
static var ATURDIDA_S: float = 1.5                  ## s aturdida tras romperse
static var AGUANTE_TRAS_ROTURA: float = 30.0        ## aguante con el que se vuelve del aturdimiento
static var VENTANA_PERFECTA: float = 0.20           ## s desde que se levanta en los que lo que llega es una guardia perfecta
static var ENFRIA_PERFECTA: float = 0.6             ## s mínimos entre bajarla y volver a levantarla para que la nueva tenga ventana perfecta (contra machacar el botón)
static var TINTA_PERFECTA: float = 10.0             ## tinta que devuelve una guardia perfecta
static var ATURDE_PERFECTA: float = 1.2             ## s que queda aturdido (interrumpido) el que pega cuerpo a cuerpo contra una guardia perfecta
static var EMPUJE_PERFECTA: float = 3000.0          ## fuerza con que sale despedido ese atacante (la del golpe F de la jugadora es GolpeCuerpo.EMPUJE = 5000)
static var HITSTOP_PERFECTA: float = 0.08           ## s que se congela la jugadora al hacer una perfecta
static var DANO_DEVUELTA_X: float = 1.0             ## × el daño de la flecha cuando vuelve a su tirador
static var VEL_VUELTA_X: float = 1.0                ## × Combate3D.VEL_FLECHA a la que vuelve
static var T_DESTELLO: float = 0.22                 ## s que dura el destello de la cúpula al parar un golpe
static var COLOR_CUPULA_CENTRO: Color = Color(0.93, 0.98, 1.0)       ## blanco azulado: que no se confunda con el agua ni con el hielo
static var COLOR_CUPULA_MEDIO: Color = Color(0.78, 0.9, 1.0)
static var COLOR_CUPULA_BORDE: Color = Color(0.62, 0.8, 1.0)
static var COLOR_CUPULA_BAJA: Color = Color(1.0, 0.55, 0.42)         ## el borde se va hacia este color cuando queda poco aguante
static var COLOR_PERFECTA: Color = Color(0.75, 0.95, 1.0)
static var COLOR_ROTA: Color = Color(1.0, 0.55, 0.4)
## ---- Infusión con objetos (5/12) ----
static var INFUSION_S: float = 8.0                  ## s que dura la propiedad que le da un lanzable a la guardia
static var QUEMA_S: float = 3.0                     ## s de quemadura (la normal de Combate3D.QUEMA_CONTACTO) al que pega a una guardia ARDIENTE
static var LENTO_S: float = 3.0                     ## s de `lento` al que pega a una guardia PEGAJOSA
static var HUMEDO_S: float = 6.0                    ## s de `mojado` al que pega a una guardia HÚMEDA (los 6 s del hechizo de agua)
static var VELO_S: float = 2.0                      ## s que los enemigos pierden de vista a la jugadora al parar un golpe con la guardia VELADA
static var VELO_RADIO_CASILLAS: float = 2.0         ## casillas de alrededor de la jugadora a las que llega ese humo
static var DURA_HUMO_S: float = 1.2                 ## s que se ve la nube de humo de la guardia velada
static var RADIO_PRENDE_CAIDA: float = 0.3          ## 7/12: lo que prende la flecha que rebota ARDIENDO (resina) al caer al suelo (u)
static var ESC_VAPOR_APAGA: float = 0.6             ## 7/12: tamaño del vapor con que la guardia HÚMEDA (odre) apaga un proyectil de fuego
static var COLOR_FLECHA_APAGADA: Color = Color(0.22, 0.2, 0.19)      ## 7/12: la flecha ardiendo apagada por el odre queda tiznada
## ---- Sonidos (6/12, revisión SFX de Pablo) ----
static var SONIDO_SUBE: String = "guardia_sube"           ## P01 A: al levantarla
static var SONIDO_BAJA: String = "guardia_baja"           ## P01 A: al retirarla (no al romperse, morir ni apagarse: ver SIN_SONIDO_AL_BAJAR)
static var SIN_SONIDO_AL_BAJAR: Array = ["rota", "muerte", "apagada"]
static var SONIDO_PERFECTA: String = "guardia_perfecta"   ## P03 B: la parada perfecta (una voz)
static var SONIDO_ROTA: String = "guardia_rota"           ## P04 B: la rotura (una voz)
static var SONIDO_INFUSION_FIN: String = "infusion_fin"   ## P05 A: la infusión caduca de forma natural
## El golpe parado normal (P02) se queda como estaba: «escudo_golpe» en `_efecto_parada`.
## Lanzable → propiedad de la guardia (datos). Solo los de la demo de tres elementos; cualquier otro lanzable no se consume.
const INFUSIONES: Dictionary = {
	"bomba_resina": {"efecto": "ardiente", "color": Color(1.0, 0.55, 0.22)},
	"tarro_baba": {"efecto": "pegajosa", "color": Color(0.5, 0.78, 0.3)},
	"bomba_humo": {"efecto": "velada", "color": Color(0.62, 0.62, 0.6)},
	"odre_rocio": {"efecto": "humeda", "color": Color(0.35, 0.65, 1.0)},
}

const R_NO: int = 0
const R_PARADA: int = 1
const R_PERFECTA: int = 2
const R_ROTA: int = 3

var j: Jugador3D = null                             ## la jugadora
var aguante: float = 0.0
var levantada: bool = false
var t_arriba: float = 0.0                           ## s que lleva levantada (0 si no)
var t_baja: float = 99.0                            ## s que lleva baja (sirve para recuperar y para ENFRIA_PERFECTA)
var t_aturdida: float = 0.0                         ## s que le quedan de aturdimiento (0 = no está aturdida)
var perfecta_lista: bool = false                    ## este levantamiento tiene ventana perfecta (no se machacó el botón)
var _perfecta_usada: bool = false
var _ignorar: bool = false                          ## el botón sigue pulsado desde antes (cancelar el apuntado, aturdimiento...): no cuenta hasta soltarlo
## Contadores (para las pruebas y el diario).
var paradas: int = 0
var perfectas: int = 0
var rotas: int = 0
var atravesadas: int = 0
var devueltas: int = 0
var ultimo_quien: String = ""
var infusion: String = ""                           ## el efecto que lleva la guardia ("" = ninguno): ardiente | pegajosa | velada | humeda
var infusion_objeto: String = ""                    ## el lanzable que se gastó para ponérselo
var t_infusion: float = 0.0                         ## s que le quedan
var infusiones: int = 0                             ## cuántas se han puesto (para las pruebas)
var efectos_infusion: int = 0                       ## cuántas veces la infusión ha actuado sobre un golpe parado
var flechas_ardiendo: int = 0                       ## 7/12: flechas que han salido rebotadas ardiendo (resina)
var prendidos_caida: int = 0                        ## 7/12: reactivos que han prendido esas flechas al caer
var apagados: int = 0                               ## 7/12: proyectiles de fuego apagados por la guardia húmeda (odre)
var _cupula: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _t_visual: float = 0.0
var _destello: float = 0.0


func _init(p_jugador: Jugador3D = null) -> void:
	j = p_jugador
	aguante = AGUANTE_MAX
	if not InputMap.has_action("guardia"):
		Controles.registrar()                       # un arranque sin project.godot al día: la acción existe igualmente


## =====================================================================================================
##  Cada fotograma
## =====================================================================================================

## Avanza `delta` s (los del reloj de la jugadora): sube o baja la guardia según el botón, gasta o recupera el aguante y cuenta el aturdimiento.
func paso(delta: float) -> void:
	if j == null:
		return
	if not ACTIVA or j.muerto:
		if levantada:
			bajar("apagada" if not ACTIVA else "muerte")
		t_aturdida = 0.0
		_quitar_infusion("apagada" if not ACTIVA else "muerte")
		_quitar_visual(true)
		_actualizar_brazal(delta)
		return
	_t_visual += delta
	if t_infusion > 0.0:
		t_infusion = maxf(0.0, t_infusion - delta)
		if t_infusion <= 0.0:
			_quitar_infusion("fin")
	if t_aturdida > 0.0:
		t_aturdida = maxf(0.0, t_aturdida - delta)
		if t_aturdida <= 0.0:
			aguante = AGUANTE_TRAS_ROTURA
			t_baja = 0.0
		_actualizar_brazal(delta)
		return
	var pulsada: bool = Input.is_action_pressed("guardia")
	if not pulsada:
		_ignorar = false
	elif _ignorar:
		pulsada = false
	var puede: bool = _puede_estar()
	if pulsada and not levantada and not puede and _bloqueo_largo():
		_ignorar = true                             # pulsada con el libro abierto, apuntando...: hay que soltarla y volver a pulsar
		pulsada = false
	var quiere: bool = pulsada and puede
	if levantada:
		if not quiere:
			bajar("suelta" if not pulsada else "bloqueada")
		else:
			t_arriba += delta
			aguante -= GASTO_SOSTENER * delta
			if aguante <= 0.0:
				romper(Vector3.ZERO, "sostener")
	else:
		t_baja += delta
		if quiere and aguante >= MIN_LEVANTAR:
			subir()
	if not levantada and t_aturdida <= 0.0 and t_baja >= ESPERA_RECUPERA:
		aguante = minf(AGUANTE_MAX, aguante + RECUPERA * delta)
	_actualizar_visual(delta)
	_actualizar_brazal(delta)


## ¿Puede estar (levantarse o seguir) la guardia ahora? No rodando, tambaleándose, bebiendo, golpeando, lanzando ni apuntando, con el libro abierto, cargando algo, nadando, en el aire o con el juego bloqueado.
func _puede_estar() -> bool:
	if j.muerto or j.bloqueado or j.nadando or not j.en_suelo or j.animacion_externa:
		return false
	if j._t_roll > 0.0 or j._t_golpe > 0.0 or j._t_beber > 0.0 or j._t_gesto > 0.0 or j._t_pegar > 0.0 or (j._lanzando and not j.recuperando_lanzar()) or j.apuntando_rapido:      # 6/12 (gamefeel, tanda 1): en la cola del lanzamiento (hechizo ya fuera) sí se puede subir
		return false
	if j.lleva_carga():
		return false
	if j.lanz != null and (j.lanz.modo_lanzar or j.lanz.libro_abierto()):
		return false
	if j.mundo != null and j.mundo.get("_velo") != null:
		return false
	return not (j.is_inside_tree() and j.get_tree().paused)


## Lo que impide la guardia de forma duradera (no un tambaleo ni una voltereta, que pasan enseguida).
func _bloqueo_largo() -> bool:
	return j.bloqueado or (j.lanz != null and (j.lanz.modo_lanzar or j.lanz.libro_abierto()))


## El clic derecho que acaba de CANCELAR el apuntado (`Lanzador3D._cancelar_modo`) no levanta la guardia en esa misma pulsación: hay que soltarlo.
func ignorar_pulsacion() -> void:
	_ignorar = true


## Velocidad al andar: × VEL_MULT con la guardia levantada.
func mult_vel() -> float:
	return VEL_MULT if (levantada and ACTIVA) else 1.0


## ¿Debe pintarse la barra de aguante? Levantada, aturdida o sin el aguante lleno.
func visible_hud() -> bool:
	return ACTIVA and (levantada or t_aturdida > 0.0 or aguante < AGUANTE_MAX - 0.05 or t_infusion > 0.0)


func fraccion() -> float:
	return clampf(aguante / maxf(AGUANTE_MAX, 0.01), 0.0, 1.0)


## Radio de la cúpula ahora: encoge con el aguante (de RADIO a RADIO_MIN).
func radio_actual() -> float:
	return lerpf(RADIO_MIN, RADIO, fraccion())


func centro() -> Vector3:
	return j.position + Vector3(0.0, ALTO_CENTRO, 0.0)


## ¿Contiene `p` la cúpula? Solo si está levantada. Es lo que preguntan `Contacto.flecha_en`, `BolaVeneno3D` y `Combate3D._vuelo_flecha`.
func contiene(p: Vector3) -> bool:
	if not ACTIVA or not levantada or j == null or j.muerto:
		return false
	return p.distance_to(centro()) <= radio_actual()


## Todo a cero (al morir): guardia baja, sin aturdimiento y con el aguante lleno.
func reiniciar() -> void:
	levantada = false
	t_arriba = 0.0
	t_baja = 99.0
	t_aturdida = 0.0
	aguante = AGUANTE_MAX
	_ignorar = false
	perfecta_lista = false
	_quitar_infusion("reinicio")
	_quitar_visual(true)


## =====================================================================================================
##  Infusión con objetos (5/12)
## =====================================================================================================

## El color de la infusión que lleva (blanco si ninguna).
func color_infusion() -> Color:
	if infusion == "" or not INFUSIONES.has(infusion_objeto):
		return Color.WHITE
	return INFUSIONES[infusion_objeto]["color"]


## La G con la guardia levantada: gasta una unidad del lanzable `id` (por defecto el elegido en la rueda) y se lo da a la guardia INFUSION_S s. Una sola a la vez: la nueva sustituye a la vieja.
## Devuelve true si la puso. Si el objeto no tiene infusión o no quedan, no se gasta nada y se avisa («no puedes»).
func infundir(id: String = "") -> bool:
	if not ACTIVA or not levantada or j == null or j.muerto:
		return false
	var obj: String = id if id != "" else Estado.i().lanzable_elegido()
	if obj == "":
		_no_puedes("La rueda no tiene nada elegido")
		return false
	if not INFUSIONES.has(obj) or not Objetos.existe(obj):
		_no_puedes("Eso no se puede poner en la guardia")
		return false
	if Estado.i().cuenta(obj) <= 0:
		_no_puedes("No te quedan")
		return false
	if not Estado.i().quitar(obj):
		return false
	infusion = String(INFUSIONES[obj]["efecto"])
	infusion_objeto = obj
	t_infusion = INFUSION_S
	infusiones += 1
	_destello = 1.0
	_actualizar_visual(0.0)
	_sonido("sello_ok")
	_flotante(Objetos.nombre(obj), color_infusion(), 1.0)
	PlayLog.event("guardia_infusion", {"objeto": obj, "efecto": infusion})
	return true


func _no_puedes(motivo: String) -> void:
	_sonido("no_puedes")
	if j != null and j.lanz != null and j.lanz.has_method("avisar"):
		j.lanz.call("avisar", motivo, Color(1.0, 0.75, 0.55))


func _quitar_infusion(motivo: String) -> void:
	if infusion == "" and t_infusion <= 0.0:
		return
	if infusion != "":
		PlayLog.event("guardia_infusion_fin", {"objeto": infusion_objeto, "efecto": infusion, "motivo": motivo})
		if motivo == "fin":
			_sonido(SONIDO_INFUSION_FIN)                # 6/12 (revisión SFX, P05 A): solo al caducar en juego; al morir, reiniciar o apagar, silencio
	infusion = ""
	infusion_objeto = ""
	t_infusion = 0.0
	_actualizar_visual(0.0)


## La infusión actúa sobre un golpe que la guardia ha parado (o ha devuelto como perfecta): `desde` = de dónde vino, `es_proyectil` = no es cuerpo a cuerpo.
## ardiente / pegajosa / húmeda tocan al que pega cuerpo a cuerpo; velada suelta humo con cualquier golpe parado.
func _efecto_infusion(desde: Vector3, es_proyectil: bool) -> void:
	if infusion == "" or j == null:
		return
	if infusion == "velada":
		efectos_infusion += 1
		_humo_velo()
		if j.is_inside_tree():
			Lanzables._humo(j.get_tree(), j, j.position, VELO_RADIO_CASILLAS, VELO_S)
		PlayLog.event("guardia_infusion_actua", {"efecto": infusion})
		return
	if es_proyectil or desde == Vector3.ZERO or j.lanz == null:
		return
	var a: Combate3D = j.lanz.atacante_en(desde)
	if a == null or not is_instance_valid(a) or a.muerto:
		return
	match infusion:
		"ardiente":
			a.prender_por_contacto(QUEMA_S)
		"pegajosa":
			a.lento = maxf(a.lento, LENTO_S)
		"humeda":
			if not a.elemental:
				a.mojado = maxf(a.mojado, HUMEDO_S)
				a.quemando = 0.0
	efectos_infusion += 1
	PlayLog.event("guardia_infusion_actua", {"efecto": infusion, "quien": String(a.nombre)})


## La nube de humo de la guardia velada: una esfera gris translúcida que crece y se desvanece (sin arte propio, como la de la bomba de humo).
func _humo_velo() -> void:
	if j == null or not j.is_inside_tree() or j.mundo == null:
		return
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var col: Color = INFUSIONES["bomba_humo"]["color"]
	m.albedo_color = Color(col.r, col.g, col.b, 0.5)
	var esf := SphereMesh.new()
	var r: float = VELO_RADIO_CASILLAS * Terreno3D.casilla * 0.5
	esf.radius = r
	esf.height = r * 1.4
	var mi := MeshInstance3D.new()
	mi.name = "HumoGuardia"
	mi.mesh = esf
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.3
	j.mundo.add_child(mi)
	mi.global_position = j.position + Vector3(0.0, r * 0.5, 0.0)
	var tw: Tween = mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, maxf(DURA_HUMO_S - 0.3, 0.1))
	tw.tween_callback(mi.queue_free)


## =====================================================================================================
##  Subir, bajar, romper
## =====================================================================================================

func subir() -> void:
	j.cortar_lanzar("guardia")           # 6/12 (gamefeel, tanda 1): subirla en la cola del lanzamiento corta el remate del gesto
	levantada = true
	t_arriba = 0.0
	perfecta_lista = t_baja >= ENFRIA_PERFECTA
	_perfecta_usada = false
	_destello = 0.0
	_crear_visual()
	_sonido(SONIDO_SUBE)                             # 6/12 (revisión SFX, P01 A): una vez por levantamiento
	PlayLog.event("guardia_sube", {"aguante": snappedf(aguante, 0.1), "ventana_perfecta": perfecta_lista})


func bajar(motivo: String = "suelta") -> void:
	if not levantada:
		return
	levantada = false
	t_baja = 0.0
	_quitar_visual(false)
	if not SIN_SONIDO_AL_BAJAR.has(motivo):
		_sonido(SONIDO_BAJA)                         # 6/12 (revisión SFX, P01 A): una vez al retirarla (la rotura suena aparte, P04)
	PlayLog.event("guardia_baja", {"dur": snappedf(t_arriba, 0.01), "aguante": snappedf(aguante, 0.1), "motivo": motivo})
	t_arriba = 0.0


## Se rompe: estallido, aturdimiento y, si lo causó un golpe, ese golpe NO hace daño (quien llama no lo aplica).
func romper(desde: Vector3, quien: String = "") -> void:
	aguante = 0.0
	rotas += 1
	var p: Vector3 = centro()
	bajar("rota")
	t_aturdida = ATURDIDA_S
	t_baja = 0.0
	_ignorar = true                                 # el botón, si sigue pulsado, no la vuelve a levantar al acabar el aturdimiento
	j._vel_hielo = Vector3.ZERO
	j.vel_suelo = Vector3.ZERO
	_flotante("¡Guardia rota!", COLOR_ROTA, 1.1)
	_estallido(p)
	_sonido(SONIDO_ROTA)                             # 6/12 (revisión SFX, P04 B): una sola voz; sustituye a «escudo_roto» + «aturdido»
	if j.pj != null and is_instance_valid(j.pj):
		j.pj.animacion_actual = ""
		j.pj.jugar("hit", true)                     # no hay clip de «aturdida»: se queda en la pose del golpe (Jugador3D._animar no la pisa)
	j.destello_color(COLOR_ROTA, 0.3, 2.0)
	PlayLog.event("guardia_rota", {"quien": quien if quien != "" else _quien(desde), "aturdida": ATURDIDA_S})


## =====================================================================================================
##  Lo que llega
## =====================================================================================================

## Un golpe de `cantidad` (daño BRUTO) desde `desde` llega a la jugadora (la llama `Jugador3D.recibir_dano` antes de la defensa). `atraviesa` = viene del suelo o es pesado: la guardia no lo para.
## Devuelve true si NO hay que aplicar el daño (lo paró, fue perfecta o la rompió).
func golpe(cantidad: float, desde: Vector3, atraviesa: bool) -> bool:
	if not ACTIVA or not levantada or j == null or j.muerto:
		return false
	if atraviesa:
		atravesadas += 1
		PlayLog.event("guardia_atravesada", {"cantidad": snappedf(cantidad, 0.1), "aguante": snappedf(aguante, 0.1), "quien": _quien(desde)})
		bajar("atravesada")
		return false
	return _recibir(cantidad, desde, false, "") != R_NO


## Una flecha entra en la cúpula en `p` (viniendo de `anterior`) y hace `dano`. La resuelve como una flecha que rebota (acción de `Contacto`), o, si es perfecta y se sabe quién la tiró, la DEVUELVE.
## Devuelve la acción de Contacto: «rebota» o «devuelve» (la flecha ya queda detenida: no hay que llamar a `Contacto._detener` con «devuelve»).
func proyectil(flecha: Node3D, p: Vector3, anterior: Vector3, dano: float) -> String:
	var tirador: Combate3D = null
	if flecha != null and flecha.has_meta("tirador"):
		var t: Variant = flecha.get_meta("tirador")
		if t is Combate3D and is_instance_valid(t) and not (t as Combate3D).muerto:
			tirador = t as Combate3D
	var desde: Vector3 = tirador.position if tirador != null else anterior
	var r: int = _recibir(dano, desde, true, "flecha")
	if r == R_PERFECTA and tirador != null and flecha != null:
		_devolver(flecha, p, tirador)
		return "devuelve"
	# 7/12 (flecos de la guardia): la infusión también toca la flecha que para (no si la rompió).
	if flecha != null and (r == R_PARADA or r == R_PERFECTA):
		if infusion == "humeda" and flecha.has_meta("ardiendo"):
			_apagar_flecha(flecha, p)
			return "apaga"                              # Contacto._detener(«apaga»): le quita la marca y cae al suelo, sin fuego
		if infusion == "ardiente" and not flecha.has_meta("ardiendo") and j != null and j.mundo != null and j.mundo.is_inside_tree():
			_rebote_ardiendo(flecha, p, anterior)       # sale rebotada ARDIENDO
	return "rebota"


## 7/12: guardia ARDIENTE (resina): la flecha que rebota sale ardiendo y, al caer, prende lo inflamable que toca.
## El rebote lo hace una COPIA de la flecha (la original la libera su tirador al acabar su vuelo, `Combate3D._flecha_llega`, y cortaría la caída): la original queda parada,
## oculta y con la marca «ardiendo»; la copia (meta «rebote» de la original) hace el rebote de siempre (`Contacto._detener`, «rebota») ya ardiendo. `Contacto.flecha_en` no vuelve a detener la original.
func _rebote_ardiendo(flecha: Node3D, p: Vector3, anterior: Vector3) -> void:
	var copia: Node3D = flecha.duplicate() as Node3D
	for m in copia.get_meta_list():
		copia.remove_meta(m)
	copia.name = "FlechaRebotada"
	j.mundo.add_child(copia)
	copia.global_transform = flecha.global_transform
	_arder_flecha(copia)
	flecha.set_meta("ardiendo", true)
	flecha.set_meta("parada", true)
	flecha.set_meta("contacto", "rebota")
	flecha.set_meta("rebote", copia)
	flecha.visible = false
	Contacto._detener(copia, "rebota", p, anterior, j.mundo)


## La flecha queda ardiendo: el mismo estado que la que cruza una llama (`Combate3D._encender_flecha`: marca «ardiendo», naranja con brillo).
## Al caer al suelo tras el rebote prende lo inflamable que toca (como `Combate3D._prender_en` al impactar).
func _arder_flecha(flecha: Node3D) -> void:
	flecha.set_meta("ardiendo", true)
	flecha.set_meta("ardiendo_guardia", true)
	var mallas: Array[Node] = flecha.find_children("*", "MeshInstance3D", true, false)
	if flecha is MeshInstance3D:
		mallas.append(flecha)
	for n in mallas:
		var m := StandardMaterial3D.new()
		m.albedo_color = Combate3D.COLOR_FLECHA_ARDIENDO
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = Combate3D.COLOR_FLECHA_ARDIENDO
		m.emission_energy_multiplier = 2.0
		(n as MeshInstance3D).material_override = m
	efectos_infusion += 1
	flechas_ardiendo += 1
	PlayLog.event("guardia_infusion_actua", {"efecto": infusion, "flecha": "ardiendo"})
	if flecha.is_inside_tree():
		var tw: Tween = flecha.create_tween()
		tw.tween_interval(Contacto.T_CAIDA + 0.05)          # ya en el suelo (la flecha se queda ahí 0,4 s más antes de liberarse)
		tw.tween_callback(_prender_donde_cae.bind(flecha))


## La flecha rebotada y ardiendo llega al suelo: prende los reactivos inflamables que toca.
func _prender_donde_cae(flecha: Node3D) -> void:
	if not is_instance_valid(flecha) or not flecha.is_inside_tree() or not flecha.has_meta("ardiendo"):
		return
	var p: Vector3 = flecha.global_position
	for n in flecha.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).can_burn() and (n as Reactivo3D).toca_punto(p, RADIO_PRENDE_CAIDA):
			(n as Reactivo3D).ignite(p)
			prendidos_caida += 1


## 7/12: guardia HÚMEDA (odre): el proyectil de fuego que para se APAGA en vapor (el de agua sobre fuego, `VfxReaccion3D.apagar_vapor`) con su siseo, en vez de su impacto de fuego.
func _apagar_flecha(flecha: Node3D, p: Vector3) -> void:
	for n in flecha.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_FLECHA_APAGADA                # tiznada: ya no brilla
		(n as MeshInstance3D).material_override = m
	efectos_infusion += 1
	apagados += 1
	PlayLog.event("guardia_infusion_actua", {"efecto": infusion, "flecha": "apagada"})
	if j != null and j.mundo != null and j.mundo.is_inside_tree():
		VfxReaccion3D.apagar_vapor(j.mundo, p, null, ESC_VAPOR_APAGA)
		Sfx.play_en(j.mundo, "siseo_apagado", p)


## Un proyectil que no es flecha (la bola del chamán) entra en la cúpula: gasta `dano` (o es perfecta). Devuelve true si lo paró (siempre que haya guardia levantada).
func proyectil_simple(dano: float, desde: Vector3, quien: String) -> bool:
	if not ACTIVA or not levantada or j == null or j.muerto:
		return false
	return _recibir(dano, desde, true, quien) != R_NO


## El núcleo: gasta aguante (o no, si es perfecta), rompe si llega a 0 y da el feedback. `proyectil` = no es cuerpo a cuerpo (no se aturde ni empuja a nadie).
func _recibir(cantidad: float, desde: Vector3, es_proyectil: bool, quien: String) -> int:
	var nombre: String = quien if quien != "" else _quien(desde)
	ultimo_quien = nombre
	var perfecta: bool = perfecta_lista and not _perfecta_usada and t_arriba <= VENTANA_PERFECTA
	if perfecta:
		_perfecta_usada = true
		paradas += 1
		perfectas += 1
		_efecto_perfecta(desde, es_proyectil)
		_efecto_infusion(desde, es_proyectil)
		PlayLog.event("guardia_perfecta", {"dano": snappedf(cantidad, 0.1), "quien": nombre, "t": snappedf(t_arriba, 0.01), "aguante": snappedf(aguante, 0.1)})
		return R_PERFECTA
	aguante -= cantidad
	paradas += 1
	PlayLog.event("guardia_para", {"dano": snappedf(cantidad, 0.1), "aguante": snappedf(maxf(aguante, 0.0), 0.1), "quien": nombre})
	if aguante <= 0.0:
		romper(desde, nombre)
		return R_ROTA
	_efecto_parada(desde)
	_efecto_infusion(desde, es_proyectil)
	return R_PARADA


func _efecto_parada(desde: Vector3) -> void:
	_destello = 1.0
	Sensacion3D.golpe_bloqueado(j)                  # destello azulado, rótulo «Bloqueado» y un temblor mínimo (los de cualquier protección)
	_sonido("escudo_golpe")
	_chispa(centro())
	_empujar_jugadora(desde, EMPUJE_MULT)


func _efecto_perfecta(desde: Vector3, es_proyectil: bool) -> void:
	_destello = 1.0
	_flotante("¡Perfecta!", COLOR_PERFECTA, 1.2)
	_sonido(SONIDO_PERFECTA)                         # 6/12 (revisión SFX, P03 B): una sola confirmación; sustituye a «sello_ok» + «escudo_golpe»
	_chispa(centro())
	j.destello_color(COLOR_PERFECTA, 0.2, 2.0)
	j.tinta.recuperar(TINTA_PERFECTA)
	j.hitstop(HITSTOP_PERFECTA)
	if not es_proyectil and j.lanz != null and desde != Vector3.ZERO:
		var atacante: Combate3D = j.lanz.atacante_en(desde)
		if atacante != null and is_instance_valid(atacante):
			atacante.aturdir_pulso(ATURDE_PERFECTA)
			var d: Vector3 = atacante.position - j.position
			d.y = 0.0
			if d.length() > 0.01:
				atacante.push(d.normalized(), EMPUJE_PERFECTA, true)


func _empujar_jugadora(desde: Vector3, mult: float) -> void:
	if desde == Vector3.ZERO:
		return
	var d: Vector3 = j.position - desde
	d.y = 0.0
	if d.length() > 0.01:
		j.push(d.normalized(), Jugador3D.EMPUJE_GOLPE * mult)


## La flecha de una guardia perfecta vuelve a quien la tiró: una flecha nueva (mismo dibujo, `Combate3D._crear_flecha`) sale de `p` hacia él, a Combate3D.VEL_FLECHA × VEL_VUELTA_X, y le hace el daño de la flecha.
func _devolver(flecha: Node3D, p: Vector3, tirador: Combate3D) -> void:
	flecha.set_meta("parada", true)
	flecha.set_meta("contacto", "devuelve")
	var nueva: Node3D = tirador._crear_flecha()
	var mundo: Node = j.mundo
	if mundo == null or not mundo.is_inside_tree():
		if is_instance_valid(nueva):
			nueva.free()
		flecha.queue_free()
		return
	mundo.add_child(nueva)
	nueva.position = p
	var destino: Vector3 = tirador.position + Vector3(0.0, tirador.altura * 0.65, 0.0)
	if destino.distance_to(p) > 0.01:
		nueva.look_at(destino, Vector3.UP)
	nueva.set_meta("vuelta", true)
	var t: float = maxf(p.distance_to(destino) / maxf(Combate3D.VEL_FLECHA * VEL_VUELTA_X, 0.1), 0.1)
	var tw: Tween = nueva.create_tween()
	tw.tween_property(nueva, "position", destino, t)
	tw.tween_callback(_vuelta_llega.bind(nueva, tirador))
	flecha.queue_free()


func _vuelta_llega(flecha: Node3D, tirador: Combate3D) -> void:
	if is_instance_valid(flecha):
		flecha.queue_free()
	if tirador == null or not is_instance_valid(tirador) or tirador.muerto:
		return
	devueltas += 1
	var dano: float = Combate3D.DANO_FLECHA * DANO_DEVUELTA_X
	Sfx.play_en(tirador, "flecha_clava", tirador.position)
	tirador._num_golpe = true
	tirador._num_elemento = ""
	tirador._num_debil = false
	tirador.receive_damage(dano)
	tirador._num_golpe = false
	PlayLog.event("guardia_devuelve", {"quien": tirador.nombre, "dano": snappedf(dano, 0.1)})


## =====================================================================================================
##  Feedback
## =====================================================================================================

func _quien(desde: Vector3) -> String:
	if desde == Vector3.ZERO or j == null or j.lanz == null:
		return ""
	var a: Combate3D = j.lanz.atacante_en(desde)
	return String(a.nombre) if a != null else ""


func _flotante(texto: String, color: Color, escala: float) -> void:
	if j != null and j.mundo != null and j.is_inside_tree():
		Combate3D.flotante(j.mundo, j.position + Vector3(0.0, 1.9, 0.0), texto, color, escala)


func _sonido(nombre: String) -> void:
	if j != null and j.is_inside_tree() and Sfx.CATALOGO.has(nombre):
		Sfx.play(j, nombre)


func _fx() -> Vfx3D:
	var fx: Variant = j.mundo.get("_fx") if j != null and j.mundo != null else null
	return fx as Vfx3D if fx is Vfx3D and is_instance_valid(fx) else null


func _chispa(p: Vector3) -> void:
	var fx: Vfx3D = _fx()
	if fx != null:
		fx.golpe_estrella(p, "", 0.8)               # el destello blanco en estrella de siempre (Contacto, rebota)


func _estallido(p: Vector3) -> void:
	var fx: Vfx3D = _fx()
	if fx != null:
		fx.golpe_estrella(p, "", 1.6)
		fx.temblor(0.5)


## =====================================================================================================
##  La cúpula (misma esfera «toy» de naturaleza_esfera.gdshader que el escudo de naturaleza, en blanco azulado)
## =====================================================================================================

func _crear_visual() -> void:
	if j == null or not j.is_inside_tree():
		return
	if _cupula != null and is_instance_valid(_cupula):
		_cupula.queue_free()
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	esf.radial_segments = 32
	esf.rings = 16
	_cupula = MeshInstance3D.new()
	_cupula.name = "CupulaGuardia"
	_cupula.mesh = esf
	_cupula.position = Vector3(0.0, ALTO_CENTRO, 0.0)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://presentacion/vfx/toy/naturaleza_esfera.gdshader") as Shader
	_mat.set_shader_parameter("alfa_centro", 0.03)
	_mat.set_shader_parameter("alfa_borde", 0.34)
	_mat.set_shader_parameter("bandas", 0.0)
	_cupula.material_override = _mat
	_cupula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	j.add_child(_cupula)
	_actualizar_visual(0.0)


func _quitar_visual(ya: bool) -> void:
	if _cupula == null or not is_instance_valid(_cupula):
		_cupula = null
		return
	var c: MeshInstance3D = _cupula
	_cupula = null
	_mat = null
	if ya or not c.is_inside_tree():
		c.queue_free()
		return
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", c.scale * 0.8, 0.08)
	tw.tween_callback(c.queue_free)


func _actualizar_visual(delta: float) -> void:
	_destello = maxf(0.0, _destello - delta / maxf(T_DESTELLO, 0.01))
	if _cupula == null or not is_instance_valid(_cupula) or _mat == null:
		return
	_cupula.scale = Vector3.ONE * radio_actual()
	var baja: float = 1.0 - clampf(fraccion() * 2.0, 0.0, 1.0)          # a partir de la mitad del aguante, el borde se va enrojeciendo
	_mat.set_shader_parameter("color_centro", _v3(COLOR_CUPULA_CENTRO))
	var borde: Color = COLOR_CUPULA_BORDE.lerp(COLOR_CUPULA_BAJA, baja)
	var medio: Color = COLOR_CUPULA_MEDIO.lerp(COLOR_CUPULA_BAJA, baja * 0.5)
	if infusion != "":
		borde = borde.lerp(color_infusion(), 0.75)         # 5/12: la cúpula se tiñe del color de su infusión
		medio = medio.lerp(color_infusion(), 0.45)
	_mat.set_shader_parameter("color_medio", _v3(medio))
	_mat.set_shader_parameter("color_borde", _v3(borde))
	_mat.set_shader_parameter("destello", _destello)
	_mat.set_shader_parameter("tiempo", _t_visual)


## =====================================================================================================
##  El Brazal del Resguardo (9/12): la pieza del antebrazo izquierdo (Equipo3D.BRAZAL_ID). Se ve solo con la guardia activa, y su
##  PIEDRA (material «piedra» del GLB) dice el estado: apagada y lechosa en reposo, encendida en blanco azulado con la guardia
##  levantada (más con el destello de una parada), hacia coral con poco aguante y del color de la infusión mientras dura.
## =====================================================================================================

static var BRAZAL_LUZ_REPOSO: float = 0.0          ## energía de emisión de la piedra con la guardia baja y sin infusión
static var BRAZAL_LUZ_INFUSION: float = 0.6        ## ...con la guardia baja y una infusión puesta (que se vea que «la lleva cargada»)
static var BRAZAL_LUZ_ARRIBA: float = 2.2          ## ...con la guardia levantada
static var BRAZAL_LUZ_DESTELLO: float = 3.0        ## extra en el destello de una parada
static var BRAZAL_TINTE: float = 0.65              ## cuánto se tiñe el color de la piedra con la infusión
static var BRAZAL_SUAVE: float = 10.0              ## rapidez con que la luz de la piedra sigue a su objetivo (1/s)
var _brazal: Node3D = null
var _brazal_mat: StandardMaterial3D = null
var _brazal_albedo: Color = Color.WHITE
var _brazal_luz: float = 0.0
## 10/12 (Pablo, opción A): la pose de guardia del brazo izquierdo (GuardiaBrazo3D), que sube y baja con la guardia.
static var POSE_SUBE: float = 18.0                 ## rapidez (1/s) con que el brazo entra en la pose al alzar la guardia (~0,15 s)
static var POSE_BAJA: float = 10.0                 ## ...y con que vuelve al bajarla
var _pose: GuardiaBrazo3D = null
## 10/12: con 0,6 u y 0,5 el destello apenas se veía desde la cámara del juego; con esto tiñe la mano y la manga.
static var BRAZAL_LUZ_RADIO: float = 0.9           ## alcance (u) de la luz de la piedra
static var BRAZAL_LUZ_OMNI: float = 1.4            ## energía de esa luz por cada unidad de emisión de la piedra
var _brazal_omni: OmniLight3D = null


func _actualizar_brazal(delta: float) -> void:
	if j == null or j.pj == null:
		return
	if _brazal == null or not is_instance_valid(_brazal):
		_brazal = j.pj.pieza_equipo(Equipo3D.BRAZAL_ID) if j.pj.has_method("pieza_equipo") else null
		_brazal_mat = null
		if _brazal == null:
			return
		_brazal_mat = _material_piedra(_brazal)
		_crear_pose()
	_brazal.visible = ACTIVA
	if _pose != null and is_instance_valid(_pose):
		var quiere: float = 1.0 if (ACTIVA and levantada) else 0.0
		var vel: float = POSE_SUBE if quiere > _pose.influence else POSE_BAJA
		_pose.influence = move_toward(_pose.influence, quiere, delta * vel) if delta > 0.0 else quiere
	if _brazal_mat == null or not ACTIVA:
		return
	var color: Color = COLOR_CUPULA_MEDIO
	var objetivo: float = BRAZAL_LUZ_REPOSO
	if levantada:
		objetivo = BRAZAL_LUZ_ARRIBA + BRAZAL_LUZ_DESTELLO * _destello
		color = color.lerp(COLOR_CUPULA_BAJA, 1.0 - clampf(fraccion() * 2.0, 0.0, 1.0))
	if infusion != "":
		color = color_infusion()
		objetivo = maxf(objetivo, BRAZAL_LUZ_INFUSION)
	_brazal_luz = lerpf(_brazal_luz, objetivo, clampf(delta * BRAZAL_SUAVE, 0.0, 1.0)) if delta > 0.0 else objetivo
	_brazal_mat.albedo_color = _brazal_albedo.lerp(color_infusion(), BRAZAL_TINTE) if infusion != "" else _brazal_albedo
	_brazal_mat.emission_enabled = _brazal_luz > 0.01
	_brazal_mat.emission = color
	_brazal_mat.emission_energy_multiplier = _brazal_luz
	# 10/12: una luz pequeña en la piedra, para que el destello se lea desde la cámara del juego (la jugadora ocupa ~100 px; la piedra sola, 2 o 3).
	if _brazal_omni == null or not is_instance_valid(_brazal_omni):
		_brazal_omni = OmniLight3D.new()
		_brazal_omni.name = "LuzPiedra"
		_brazal_omni.omni_range = BRAZAL_LUZ_RADIO
		_brazal_omni.shadow_enabled = false
		_brazal_omni.position = Vector3(0.0, 0.025, 0.06)          # sobre la piedra (+Z de la pieza, hacia la mano)
		_brazal.add_child(_brazal_omni)
	_brazal_omni.light_color = color
	_brazal_omni.light_energy = _brazal_luz * BRAZAL_LUZ_OMNI
	_brazal_omni.visible = _brazal_luz > 0.05


## La pose de guardia (GuardiaBrazo3D) colgada del esqueleto del brazal, la última de sus modificadores (va después de la animación y de los demás).
func _crear_pose() -> void:
	var n: Node = _brazal
	while n != null and not (n is Skeleton3D):
		n = n.get_parent()
	if n == null:
		return
	var sk: Skeleton3D = n as Skeleton3D
	for h in sk.get_children():
		if h is GuardiaBrazo3D:
			_pose = h as GuardiaBrazo3D
			return
	_pose = GuardiaBrazo3D.new()
	_pose.name = "GuardiaBrazo"
	sk.add_child(_pose)
	if not _pose.preparar():
		_pose.queue_free()
		_pose = null


## Una copia propia del material «piedra» del brazal, puesta como override en su superficie (para no tocar el recurso del GLB).
func _material_piedra(raiz: Node) -> StandardMaterial3D:
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m3: MeshInstance3D = mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for s in range(m3.mesh.get_surface_count()):
			var mat: Material = m3.get_active_material(s)
			if mat is StandardMaterial3D and String(mat.resource_name).begins_with("piedra"):
				var copia: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				m3.set_surface_override_material(s, copia)
				_brazal_albedo = copia.albedo_color
				return copia
	return null


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
