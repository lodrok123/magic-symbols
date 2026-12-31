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
## 20/12/2026 (Pablo, MS-527: «la guardia está apagada hasta tener el Brazal del Resguardo», que se gana en la cabaña del guardabosques): en un nivel de la ruta de la demo
## (`Niveles.en_ruta`) no hay guardia, ni se ve el brazal en el antebrazo, hasta tener el objeto en la mochila. Fuera de la ruta (labs, pruebas, niveles sueltos) manda solo `ACTIVA`.
## 31/12/2026: el Brazal se gana tras vencer al Canouro (`escenas/canouro_desenlace.gd`). Un nivel de la historia que no es tramo de la ruta pone `pide_brazal = true`.
static var REQUIERE_BRAZAL_EN_RUTA: bool = true
const ID_OBJETO_BRAZAL: String = "brazal_resguardo"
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
## Las esencias sintetizadas se activan con la guardia levantada. G conserva la rueda.
const ESENCIAS := ["esencia_resina", "esencia_baba", "esencia_humo", "esencia_rocio"]
const INFUSIONES: Dictionary = {
	"esencia_resina": {"efecto": "ardiente", "color": Color("#FF792D")},
	"esencia_baba": {"efecto": "tierra", "color": Color("#EBAD59")},
	"esencia_humo": {"efecto": "velada", "color": Color("#C299FF")},
	"esencia_rocio": {"efecto": "humeda", "color": Color("#45F8E3")},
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
var _factor_recuperacion := 0.0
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
var _cupula: Node3D = null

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

## ¿Hay guardia ahora? `ACTIVA` y, en un nivel de la ruta de la demo, el Brazal del Resguardo en la mochila (`REQUIERE_BRAZAL_EN_RUTA`).
func _activa() -> bool:
	if not ACTIVA:
		return false
	if not REQUIERE_BRAZAL_EN_RUTA or j == null or j.mundo == null:
		return true
	var nivel: Variant = j.mundo.get("nivel")
	# 31/12/2026 (Pablo: «mid hasta después del canouro no tiene el brazalete por tanto no puede tenerlo físicamente en el modelo»): un nivel de la historia
	# que aún no es un tramo de la ruta (los de Terra Fina) lo dice con `pide_brazal`, y entonces también manda la mochila.
	var de_la_historia: bool = (nivel != null and Niveles.en_ruta(String(nivel))) or j.mundo.get("pide_brazal") == true
	if not de_la_historia:
		return true
	return Estado.i().cuenta(ID_OBJETO_BRAZAL) > 0


## Avanza `delta` s (los del reloj de la jugadora): sube o baja la guardia según el botón, gasta o recupera el aguante y cuenta el aturdimiento.
func paso(delta: float) -> void:
	if j == null:
		return
	var activa: bool = _activa()
	if not activa or j.muerto:
		if levantada:
			bajar("apagada" if not activa else "muerte")
		t_aturdida = 0.0
		_quitar_infusion("apagada" if not activa else "muerte")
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
	if levantada or aguante >= AGUANTE_MAX:
		_factor_recuperacion = 0.0
	elif t_aturdida <= 0.0 and t_baja >= ESPERA_RECUPERA:
		if _factor_recuperacion == 0.0:
			_factor_recuperacion = j.factor_atuendo("atuendo_aventurera")
		aguante = minf(AGUANTE_MAX, aguante + RECUPERA * _factor_recuperacion * delta)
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


# Solo la representación se reduce. El volumen defensivo y los efectos
# de área siguen usando sus radios de juego.
const ESCALA_VISUAL := 0.5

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
	_factor_recuperacion = 0.0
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
	var indice := Engarces.EFECTOS.find(INFUSIONES[obj]["efecto"])
	if indice<0 and INFUSIONES[obj]["efecto"]=="pegajosa":
		indice = 1
	if indice>=0 and not Estado.i().engarzada(indice):
		_no_puedes("Falta la "+Objetos.nombre(Estado.GEMAS[indice]).to_lower()+" legendaria")
		return false
	if Estado.i().cuenta(obj) <= 0:
		_no_puedes("No te quedan")
		return false
	if not Estado.i().quitar(obj):
		return false
	Estado.i().registrar_uso(obj)
	_iniciar_envio()
	infusion = String(INFUSIONES[obj]["efecto"])
	infusion_objeto = obj
	t_infusion = INFUSION_S
	infusiones += 1
	_destello = 1.0
	_actualizar_visual(0.0)
	if indice>=0:
		if not is_instance_valid(_engarces):
			_actualizar_brazal(0.0)
		if is_instance_valid(_engarces):
			_engarces.enviar(indice,_pulso_gemas)
		Engarces.sonar(indice,j)
	else:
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
	_cerrar_envio()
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
	_factor_recuperacion = 0.0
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
	_quitar_visual(false, motivo == "rota")
	if not SIN_SONIDO_AL_BAJAR.has(motivo):
		_sonido(SONIDO_BAJA)                         # 6/12 (revisión SFX, P01 A): una vez al retirarla (la rotura suena aparte, P04)
	PlayLog.event("guardia_baja", {"dur": snappedf(t_arriba, 0.01), "aguante": snappedf(aguante, 0.1), "motivo": motivo})
	t_arriba = 0.0


## El área elemental solo corresponde a los proyectiles devueltos.
const ONDA_ROTURA := preload("res://jugador/onda_rotura.gdshader")
const ESTADO_ROTURA := {"ardiente":"Ardiendo", "pegajosa":"Lento", "velada":"Sin visión", "humeda":"Mojado"}


func _estado_elemental(rival: Combate3D, efecto: String) -> bool:
	if not is_instance_valid(rival) or rival.muerto or rival.is_queued_for_deletion():
		return false
	match efecto:
		"ardiente":
			if not rival.prender_por_contacto(QUEMA_S):
				return false
		"pegajosa":
			rival.lento = maxf(rival.lento,LENTO_S)
		"velada":
			rival.perder_de_vista(VELO_S)
		"humeda":
			if rival.elemental:
				return false
			rival.mojado = maxf(rival.mojado,HUMEDO_S)
			rival.quemando = 0.0
			rival.lavar_veneno()
		_:
			return false
	rival.texto(ESTADO_ROTURA[efecto],TINTES[efecto].lightened(0.32),0.22)
	return true



func _onda_rotura(c: Node3D, efecto: String, radio: float) -> void:
	var frente := MeshInstance3D.new()
	frente.name = "AlcanceGuardia"
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE*radio*2.08
	frente.mesh = plano
	frente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ONDA_ROTURA
	mat.set_shader_parameter("tinte",_v3(TINTES[efecto]))
	mat.set_shader_parameter("tipo",ELEMENTOS[efecto])
	mat.set_shader_parameter("fase",0.0)
	frente.material_override = mat
	j.get_parent().add_child(frente)
	frente.global_position = c.global_position+Vector3.UP*(0.045-(c.position.y-0.012 if c.get_parent()==j else 0.0))
	var anim := frente.create_tween()
	anim.tween_property(mat,"shader_parameter/fase",1.0,0.68)
	anim.tween_callback(frente.queue_free)


func romper(desde: Vector3, quien: String = "") -> void:
	if not levantada:
		return
	_crujir()
	aguante = 0.0
	rotas += 1
	bajar("rota")
	t_aturdida = ATURDIDA_S
	t_baja = 0.0
	_ignorar = true                                 # el botón, si sigue pulsado, no la vuelve a levantar al acabar el aturdimiento
	j._vel_hielo = Vector3.ZERO
	j.vel_suelo = Vector3.ZERO
	var color_rotura: Color = TINTES.get(infusion,COLOR_ROTA)
	_flotante("¡Guardia rota!", color_rotura, 1.1)

	if j.pj != null and is_instance_valid(j.pj):
		j.pj.animacion_actual = ""
		j.pj.jugar("hit", true)                     # no hay clip de «aturdida»: se queda en la pose del golpe (Jugador3D._animar no la pisa)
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


# El contacto defensivo ocurre en el radio original. Este destello une la
# grieta de la superficie visible con el punto donde se frenó el proyectil.
func _contacto_exterior(p: Vector3, efecto: String) -> void:
	if not is_instance_valid(_cupula) or not is_instance_valid(j.mundo) or not j.mundo.is_inside_tree():
		return
	var origen := _cupula.global_transform*_ancla
	var fin := j.mundo.to_global(p)
	var eje := fin-origen
	var tinta: Color = TINTES.get(efecto,TINTES[""])
	if eje.length()>0.03:
		var haz := MeshInstance3D.new()
		haz.name = "ContactoResguardo"
		var linea := CylinderMesh.new()
		linea.top_radius = 0.012
		linea.bottom_radius = 0.033
		linea.height = eje.length()
		linea.radial_segments = 8
		haz.mesh = linea
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = tinta.lightened(0.32)
		mat.emission_enabled = true
		mat.emission = tinta
		mat.emission_energy_multiplier = 1.6
		haz.material_override = mat
		haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.mundo.add_child(haz)
		haz.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,eje.normalized())),(origen+fin)*0.5)
		var tw := haz.create_tween()
		tw.tween_property(mat,"albedo_color:a",0.0,0.19)
		tw.tween_callback(haz.queue_free)
	if efecto!="":
		_reflejo_fx(j.mundo,p,efecto,0.43,1.08)

# Las flechas ya detenidas no hacen daño. Al igual que en un desvío de
# viento, el tirador cede la animación final y la limpieza a este tween.
func _retener(flecha: Node3D, efecto: String) -> String:
	var pega := efecto=="pegajosa"
	var accion := "frena" if pega else "vapor"
	flecha.set_meta("contacto",accion)
	flecha.set_meta("parada",true)
	flecha.set_meta("desviada",true)
	flecha.set_meta("infusion_guardia",efecto)
	flecha.remove_meta("ardiendo")
	var cola := flecha.get_node_or_null("Estela") as EstelaFlecha3D
	if cola!=null:
		cola.visible=false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = TINTES[efecto].lightened(0.28)
	for mi in flecha.find_children("*","MeshInstance3D",true,false):
		mi.material_override = mat
	var tw := flecha.create_tween()
	if pega:
		var sitio := _cupula.global_transform*_ancla if is_instance_valid(_cupula) else flecha.global_position
		var afuera := (flecha.global_position-sitio).normalized()
		tw.tween_property(flecha,"global_position",sitio+afuera*0.17,0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if is_instance_valid(_cupula):
			tw.tween_method(_seguir_pegada.bind(flecha,_cupula.get_instance_id(),_ancla,afuera),0.0,1.0,0.42)
		tw.tween_callback(_soltar_pegada.bind(flecha))
		Sfx.play_en(j,"burbuja_rota",flecha.global_position,0.78,-1.0)
	else:
		tw.tween_property(flecha,"scale",flecha.scale*0.01,0.24).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(flecha,"position:y",flecha.position.y+0.20,0.24)
		tw.tween_callback(flecha.queue_free)
		Sfx.play_en(j,"viento_impacto",flecha.global_position,0.84,-4.0)
	return accion


func _seguir_pegada(_t: float, flecha: Node3D, escudo_id: int, punto: Vector3, afuera: Vector3) -> void:
	if is_instance_valid(_cupula) and _cupula.get_instance_id()==escudo_id and is_instance_valid(flecha):
		flecha.global_position = _cupula.global_transform*punto + afuera*0.17


func _soltar_pegada(flecha: Node3D) -> void:
	if not is_instance_valid(flecha):
		return
	Contacto._detener(flecha,"frena",flecha.position,flecha.position,flecha.get_parent())


## Contacto solo detiene la flecha si la reacción no se ha hecho cargo de ella.
func proyectil(flecha: Node3D, p: Vector3, anterior: Vector3, dano: float) -> String:
	var tirador: Combate3D = null
	if flecha != null and flecha.has_meta("tirador"):
		var t: Variant = flecha.get_meta("tirador")
		if t is Combate3D and is_instance_valid(t) and not (t as Combate3D).muerto:
			tirador = t as Combate3D
	var desde: Vector3 = tirador.position if tirador != null else anterior
	var r: int = _recibir(dano, desde, true, "flecha", p, tirador!=null)
	if r in [R_PARADA,R_PERFECTA]:
		_contacto_exterior(p,infusion)
	if r == R_PERFECTA and tirador != null and flecha != null:
		_devolver(flecha, p, tirador)
		return "devuelve"
	# 7/12 (flecos de la guardia): la infusión también toca la flecha que para (no si la rompió).
	if flecha != null and (r == R_PARADA or r == R_PERFECTA):
		if infusion in ["pegajosa","velada"] and flecha.is_inside_tree() and is_instance_valid(j.mundo):
			return _retener(flecha,infusion)
		if infusion == "humeda" and flecha.has_meta("ardiendo"):
			_apagar_flecha(flecha, p)
			return "apaga"                              # Contacto._detener(«apaga»): le quita la marca y cae al suelo, sin fuego
		if infusion == "humeda" and flecha.is_inside_tree():
			flecha.set_meta("infusion_guardia",infusion)
			Sfx.play_en(j,"chapoteo",flecha.global_position,1.22,-5.0)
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
func proyectil_simple(dano: float, desde: Vector3, quien: String, p: Vector3 = Vector3.ZERO) -> bool:
	if not ACTIVA or not levantada or j == null or j.muerto:
		return false
	var resultado := _recibir(dano,desde,true,quien,p)
	if resultado in [R_PARADA,R_PERFECTA] and p!=Vector3.ZERO:
		_contacto_exterior(p,infusion)
		if EFECTOS_ROTURA.has(infusion):
			var cfg: Array = EFECTOS_ROTURA[infusion]
			Sfx.play_en(j,cfg[2],p,cfg[3],float(cfg[4])-4.0)
	return resultado != R_NO


## El núcleo: gasta aguante (o no, si es perfecta), rompe si llega a 0 y da el feedback. `proyectil` = no es cuerpo a cuerpo (no se aturde ni empuja a nadie).
func _recibir(cantidad: float, desde: Vector3, es_proyectil: bool, quien: String, contacto: Vector3 = Vector3.ZERO, devuelve: bool = false) -> int:
	var nombre: String = quien if quien != "" else _quien(desde)
	ultimo_quien = nombre
	var perfecta: bool = perfecta_lista and not _perfecta_usada and t_arriba <= VENTANA_PERFECTA
	if perfecta:
		_perfecta_usada = true
		paradas += 1
		perfectas += 1
		_efecto_perfecta(desde, es_proyectil, contacto)
		# En una devolución el humo ciega al impactar, no antes del vuelo.
		if not devuelve:
			_efecto_infusion(desde, es_proyectil)
		PlayLog.event("guardia_perfecta", {"dano": snappedf(cantidad, 0.1), "quien": nombre, "t": snappedf(t_arriba, 0.01), "aguante": snappedf(aguante, 0.1)})
		return R_PERFECTA
	aguante -= cantidad * (0.65 if infusion == "humeda" else 1.0)
	paradas += 1
	if es_proyectil:
		PlayLog.event("guardia_para", {"dano": snappedf(cantidad, 0.1), "aguante": snappedf(maxf(aguante, 0.0), 0.1), "quien": nombre})
	if aguante <= 0.0:
		_impacto_hoja(contacto if contacto != Vector3.ZERO else desde, false)
		romper(desde, nombre)
		return R_ROTA
	_efecto_parada(desde, contacto)
	_efecto_infusion(desde, es_proyectil)
	return R_PARADA


func _efecto_parada(desde: Vector3, contacto: Vector3) -> void:
	_destello = 1.0
	Sensacion3D.golpe_bloqueado(j)                  # destello azulado, rótulo «Bloqueado» y un temblor mínimo (los de cualquier protección)
	j.reaccionar("bloqueo")
	_sonido("escudo_golpe")
	_chispa(_impacto_hoja(contacto if contacto != Vector3.ZERO else desde, false))
	if infusion != "tierra":
		_empujar_jugadora(desde, EMPUJE_MULT)


func _efecto_perfecta(desde: Vector3, es_proyectil: bool, contacto: Vector3) -> void:
	_destello = 1.0
	j.reaccionar("perfecta")
	var color: Color = COLOR_PERFECTA if infusion=="" else TINTES[infusion].lightened(0.32)
	_flotante("¡Perfecta!", color, 1.2)
	_sonido(SONIDO_PERFECTA)                         # 6/12 (revisión SFX, P03 B): una sola confirmación; sustituye a «sello_ok» + «escudo_golpe»
	var punto := _impacto_hoja(contacto if contacto != Vector3.ZERO else desde, true)
	_chispa(punto)
	if infusion!="":
		_reflejo_fx(j.mundo,punto,infusion,0.61,2.38)
		var cfg: Array = EFECTOS_ROTURA[infusion]
		Sfx.play(j,cfg[2],float(cfg[3])*1.15,float(cfg[4])-3.0)
	j.destello_color(color, 0.2, 2.0)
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


const FX_REFLEJO := preload("res://jugador/reflejo_elemental.gdshader")

## El efecto queda fijado al parar. La infusión puede caducar antes de que llegue la flecha.
func _reflejo_fx(padre: Node3D, sitio: Vector3, efecto: String, duracion: float, tam: float, largo: float = 0.0) -> void:
	if not ELEMENTOS.has(efecto) or efecto=="" or not is_instance_valid(padre) or not padre.is_inside_tree():
		return
	var nodo := MeshInstance3D.new()
	nodo.name = "EstelaReflejo" if largo>0.0 else "SelloPerfecta"
	nodo.mesh = QuadMesh.new()
	nodo.extra_cull_margin = 4.0
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = FX_REFLEJO
	mat.render_priority = 4
	mat.set_shader_parameter("tipo",ELEMENTOS[efecto])
	mat.set_shader_parameter("tono",_v3(TINTES[efecto]))
	mat.set_shader_parameter("fase",0.0)
	mat.set_shader_parameter("diametro",tam)
	mat.set_shader_parameter("estela",largo>0.0)
	mat.set_shader_parameter("largo",largo)
	nodo.material_override = mat
	padre.add_child(nodo)
	nodo.position = sitio
	var tw := nodo.create_tween()
	tw.tween_property(mat,"shader_parameter/fase",1.0,duracion)
	tw.tween_callback(nodo.queue_free)


func _impregnar(flecha: Node3D, efecto: String, duracion: float, distancia: float) -> void:
	flecha.set_meta("infusion_guardia",efecto)
	if efecto == "":
		return
	var tinta: Color = TINTES[efecto]
	var cola := flecha.get_node_or_null("Estela") as EstelaFlecha3D
	if cola != null:
		cola.poner_color(tinta,0.35)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tinta.lightened(0.25)
	mat.emission_enabled = true
	mat.emission = tinta
	mat.emission_energy_multiplier = 1.8
	for pieza in flecha.find_children("*","MeshInstance3D",true,false):
		if cola == null or not cola.is_ancestor_of(pieza):
			(pieza as MeshInstance3D).material_override = mat
	_reflejo_fx(flecha,Vector3.ZERO,efecto,duracion,0.0,minf(distancia,2.15))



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
	_impregnar(nueva,infusion,t,p.distance_to(destino))
	var tw: Tween = nueva.create_tween()
	tw.tween_method(_vuelo_vuelta.bind(nueva,nueva.global_position,tirador.global_position+Vector3.UP*tirador.altura*0.65,tirador),0.0,1.0,t)
	tw.tween_callback(_vuelta_llega.bind(nueva, tirador, infusion))
	flecha.queue_free()


## La flecha conserva la infusión capturada al bloquear, aunque la guardia baje.
static var RADIO_FLECHA_CASILLAS := 1.5

func _vuelo_vuelta(k: float, flecha: Node3D, inicio: Vector3, fin: Vector3, tirador: Combate3D) -> void:
	if not is_instance_valid(flecha):
		return
	var objetivo := fin
	if is_instance_valid(tirador) and not tirador.muerto and tirador.is_inside_tree():
		objetivo = tirador.global_position + Vector3.UP*tirador.altura*0.65
	var paso := inicio.lerp(objetivo,k)
	var dir := paso-flecha.global_position
	if Vector2(dir.x,dir.z).length_squared()>0.000001:
		flecha.look_at(paso,Vector3.UP)
	flecha.global_position = paso


func _vuelta_llega(flecha: Node3D, tirador: Combate3D, efecto: String = "") -> void:
	if not is_instance_valid(flecha) or not flecha.is_inside_tree():
		return
	var impacto := flecha.global_position
	flecha.queue_free()
	if not is_instance_valid(j) or not j.is_inside_tree() or not is_instance_valid(j.mundo):
		return
	var vivo := is_instance_valid(tirador) and not tirador.muerto and tirador.is_inside_tree()
	var centro_suelo := Vector3(impacto.x,Terreno3D.y_pies(Terreno3D.celda_de(impacto)),impacto.z)
	var nombre := ""
	var dano := 0.0
	if vivo:
		centro_suelo.y = tirador.global_position.y
		nombre = tirador.nombre
		dano = Combate3D.DANO_FLECHA * DANO_DEVUELTA_X
		tirador._num_golpe = true
		tirador._num_elemento = ""
		tirador._num_debil = false
		tirador.receive_damage(dano)
		tirador._num_golpe = false
	devueltas += 1
	# El estallido no depende de que el tirador sobreviva al daño directo.
	var radio := RADIO_FLECHA_CASILLAS*Terreno3D.casilla
	var afectados := 0
	var aplicado := false
	if ESTADO_ROTURA.has(efecto):
		for nodo in j.get_tree().get_nodes_in_group("combate3d"):
			var rival := nodo as Combate3D
			if not is_instance_valid(rival) or rival.mundo != j.mundo or not rival.is_inside_tree():
				continue
			if rival.global_position.distance_squared_to(centro_suelo)>radio*radio:
				continue
			if _estado_elemental(rival,efecto):
				afectados+=1
				if rival==tirador:
					aplicado=true
	var origen := Node3D.new()
	origen.name = "ImpactoDevuelto"
	j.mundo.add_child(origen)
	origen.global_position = centro_suelo
	origen.scale = Vector3(0.26,maxf(0.48,impacto.y-centro_suelo.y),0.26)
	_onda_rotura(origen,efecto,radio)
	_estallido(j.mundo.to_local(impacto))
	Sfx.play_en(j,"explosion",impacto,1.22,-7.0)
	if efecto!="":
		_reflejo_fx(j.mundo,j.mundo.to_local(impacto),efecto,0.46,2.1)
		_dispersar_infusion(origen,efecto)
	origen.queue_free()
	PlayLog.event("guardia_devuelve",{"quien":nombre,"dano":snappedf(dano,0.1),"efecto":efecto,"aplicado":aplicado,"afectados":afectados,"radio":radio})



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


func _estallido(p: Vector3, tinte: Color = Color.TRANSPARENT) -> void:
	var fx: Vfx3D = _fx()
	if fx != null:
		fx.golpe_estrella(p, "", 0.84 if tinte.a>0.0 else 1.6, 0.1, tinte)
		fx.temblor(0.5)


## =====================================================================================================
## Siete sectores de la bóveda proyectada desde el brazal. La colisión conserva el radio de guardia.
const ABANICO := preload("res://jugador/abanico.gdshader")
var _hojas: Array[ShaderMaterial] = []
var _apertura: float = 0.0

func _crear_visual() -> void:
	if j == null or not j.is_inside_tree():
		return
	_quitar_visual(true)
	_cupula = Node3D.new()
	_cupula.name = "CupulaGuardia"
	j.add_child(_cupula)
	_cupula.position.y = 0.012
	if is_instance_valid(j.pj):
		var f := j.pj.global_basis.z
		_cupula.rotation.y = atan2(f.x,f.z) - j.global_rotation.y
	var plano := PlaneMesh.new()
	plano.subdivide_width = 24
	plano.subdivide_depth = 32
	for i in 7:
		var hoja := MeshInstance3D.new()
		hoja.mesh = plano
		hoja.extra_cull_margin = 1.5
		hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = ABANICO
		m.set_shader_parameter("rotura",0.0)
		m.set_shader_parameter("hoja", float(i))
		m.set_shader_parameter("edad", 1.0)
		hoja.material_override = m
		_hojas.append(m)
		_cupula.add_child(hoja)
	_crear_hilo()
	_caras.clear()
	_red = null
	_material_red = null
	_n_marcas = 0
	_marcas.resize(MAX_MARCAS)
	_aviso_cristal = false
	_apertura = 0.0
	_actualizar_visual(0.0)


const CRISTAL := preload("res://jugador/fragmentos_guardia.gdshader")
## Un único mapa de caras para las fisuras visibles y los fragmentos.
## La proyección estereográfica coloca los impactos exactamente sobre la bóveda.
var _caras: Array[Vector3] = []
var _red: MeshInstance3D
var _material_red: ShaderMaterial

static func _disco(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)/(1.0+v.y)


static func _boveda(p: Vector2) -> Vector3:
	var d := p.length_squared()
	return Vector3(2.0*p.x,1.0-d,2.0*p.y)/(1.0+d)


func _primer_corte(con_golpe: bool) -> void:
	var puntos := PackedVector2Array()
	var azar := RandomNumberGenerator.new()
	azar.seed = 4193
	for i in 24:
		puntos.append(Vector2.from_angle(TAU*(i+azar.randf_range(-0.38,0.38))/24.0))
	if con_golpe:
		var sitio := _disco(_ancla)
		puntos.append(sitio)
		for i in 9:
			var p := sitio+Vector2.from_angle(TAU*(i+azar.randf_range(-0.2,0.2))/9.0)*azar.randf_range(0.055,0.185)
			if p.length()<0.94:
				puntos.append(p)
	for i in 49:
		var p := Vector2.from_angle(2.39996*i+azar.randf_range(-0.32,0.32))*sqrt((i+0.5)/49.0)*azar.randf_range(0.73,0.98)
		if not con_golpe or p.distance_to(_disco(_ancla))>0.18:
			puntos.append(p)
	var indices := Geometry2D.triangulate_delaunay(puntos)
	for idx in indices:
		_caras.append(_boveda(puntos[idx]))
	_agrupar(indices,azar)


func _nuevo_corte() -> void:
	if _caras.is_empty():
		_primer_corte(true)
		return
	# Subdividir solo la cara golpeada, conservando todos los cortes anteriores.
	for i in range(0,_caras.size(),3):
		var a := _caras[i]
		var b := _caras[i+1]
		var c := _caras[i+2]
		var abc := Basis(a,b,c)
		if absf(abc.determinant())<0.000001:
			continue
		var pesos := abc.inverse()*_ancla
		if minf(pesos.x,minf(pesos.y,pesos.z)) < -0.00001:
			continue
		if minf(a.distance_to(_ancla),minf(b.distance_to(_ancla),c.distance_to(_ancla)))<0.002:
			return
		var anterior := _grupos[i/3]
		for n in _grupos.size():
			if _grupos[n]==anterior:
				_grupos[n]=n
		_grupos.append(_grupos.size())
		_grupos.append(_grupos.size())
		_caras[i+2]=_ancla
		_caras.append_array([b,c,_ancla,c,a,_ancla])
		return


## Una pieza puede contener varias caras. El mismo grupo se usa en la bóveda y en vuelo.
var _grupos := PackedInt32Array()



func _agrupar(indices: PackedInt32Array, azar: RandomNumberGenerator) -> void:
	var lados := {}
	var vecinos: Array[Array] = []
	_grupos.resize(indices.size()/3)
	_grupos.fill(-1)
	for i in _grupos.size():
		vecinos.append([])
		for k in 3:
			var a := indices[3*i+k]
			var b := indices[3*i+(k+1)%3]
			var lado := Vector2i(mini(a,b),maxi(a,b))
			if lados.has(lado):
				var otro: int = lados[lado]
				vecinos[otro].append(i)
				vecinos[i].append(otro)
			else:
				lados[lado]=i
	for i in _grupos.size():
		if _grupos[i]>=0:
			continue
		_grupos[i]=i
		var grupo := [i]
		var limite := azar.randi_range(1,4)
		var ultimo := i
		for paso in range(1,limite):
			var opciones: Array = vecinos[ultimo].duplicate()
			if opciones.is_empty():
				break
			var inicio := azar.randi_range(0,opciones.size()-1)
			for k in opciones.size():
				var n: int = opciones[(inicio+k)%opciones.size()]
				if _grupos[n]>=0:
					continue
				var medio := (_caras[n*3]+_caras[n*3+1]+_caras[n*3+2])/3.0
				if medio.distance_to(_ancla)<0.28 or medio.distance_to(_caras[i*3])>0.71:
					continue
				_grupos[n]=i
				grupo.append(n)
				ultimo=n
				break
			if grupo.size()<=paso:
				break


func _tallar_cristal() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var azar := RandomNumberGenerator.new()
	azar.seed = 4193
	var piezas := {}
	var datos := {}
	var interiores := {}
	for i in _grupos.size():
		var grupo := _grupos[i]
		if not piezas.has(grupo):
			piezas[grupo]=[]
		piezas[grupo].append(i)
	for grupo in piezas:
		var bordes := {}
		var centro := Vector3.ZERO
		for i in piezas[grupo]:
			for k in 3:
				var a := _caras[3*i+(k+1)%3]
				var b := _caras[3*i+(k+2)%3]
				centro+=a
				var lado := [a,b] if a<b else [b,a]
				if bordes.has(lado):
					interiores[bordes[lado]]=true
					interiores[3*i+k]=true
				else:
					bordes[lado]=3*i+k
		centro/=float(3*piezas[grupo].size())
		var r := azar.randf()
		var k := azar.randf()
		var piso := 0.0
		datos[grupo]=[centro,Vector2(r,k),Vector2(centro.length(),piso)]
	for i in _grupos.size():
		var ficha: Array=datos[_grupos[i]]
		var centro: Vector3=ficha[0]
		st.set_normal(centro.normalized())
		st.set_uv(ficha[1])
		st.set_uv2(ficha[2])
		var mascara := 0
		for k in 3:
			if interiores.has(3*i+k):
				mascara |= 1<<k
		for k in 3:
			var color := Color(0,0,0,float(mascara)/255.0)
			color[k]=1.0
			st.set_color(color)
			st.add_vertex(_caras[3*i+k])
	return st.commit()



func _dibujar_cortes() -> void:
	_nuevo_corte()
	if not is_instance_valid(_red):
		_red = MeshInstance3D.new()
		_red.name = "CortesGuardia"
		_red.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material_red = ShaderMaterial.new()
		_material_red.shader = CRISTAL
		_material_red.render_priority = 2
		_material_red.set_shader_parameter("segundos",-1.0)
		_red.material_override = _material_red
		_cupula.add_child(_red)
	_red.mesh = _tallar_cristal()
	_material_red.set_shader_parameter("marcas",_marcas)
	_material_red.set_shader_parameter("total_marcas",mini(_n_marcas,MAX_MARCAS))


const FX_ROTURA := preload("res://jugador/rotura_elemental.gdshader")
const EFECTOS_ROTURA := {
	"ardiente": [84,2.4,"fuego_impacto",1.14,-3.0],
	"tierra": [32,2.4,"tierra_impacto",0.9,-4.0],
	"pegajosa": [34,3.2,"salpicadura",0.73,-5.5],
	"velada": [18,2.7,"viento_impacto",0.84,-5.0],
	"humeda": [60,4.2,"chapoteo",1.22,-2.0],
}


func _dispersar_infusion(c: Node3D, efecto: String) -> void:
	if not EFECTOS_ROTURA.has(efecto):
		return
	var cfg: Array = EFECTOS_ROTURA[efecto]
	var cantidad: int = cfg[0]
	var duracion: float = cfg[1]
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_custom_data = true
	lote.mesh = QuadMesh.new()
	lote.instance_count = cantidad
	var azar := RandomNumberGenerator.new()
	azar.seed = 7139 + ELEMENTOS[efecto]*107 + _n_marcas
	var radios := c.global_basis.get_scale()
	var origen := c.global_transform.orthonormalized()
	for i in cantidad:
		var a := i*2.39996323+azar.randf_range(-0.15,0.15)
		var h := azar.randf_range(0.10,0.93)
		var k := azar.randf()
		var suelo := 0.0
		if efecto in ["pegajosa","humeda","tierra"]:
			var alcance := radios.x*sqrt(1.0-h*h)+0.56+1.64*k
			var fin := origen*(Vector3(cos(a),0,sin(a))*alcance)
			suelo = Terreno3D.y_pies(Terreno3D.celda_de(fin))-origen.origin.y
		lote.set_instance_transform(i,Transform3D.IDENTITY)
		lote.set_instance_custom_data(i,Color(a,h,k,suelo))
	var fx := MultiMeshInstance3D.new()
	fx.name = "Explosion_"+efecto
	fx.multimesh = lote
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.extra_cull_margin = 6.0
	var mat := ShaderMaterial.new()
	mat.shader = FX_ROTURA
	mat.set_shader_parameter("tipo",ELEMENTOS[efecto])
	mat.set_shader_parameter("radios",radios)
	mat.set_shader_parameter("segundos",0.0)
	fx.material_override = mat
	j.get_parent().add_child(fx)
	fx.global_transform = origen
	var anim := fx.create_tween()
	anim.tween_property(mat,"shader_parameter/segundos",duracion,duracion)
	anim.tween_callback(fx.queue_free)
	Sfx.play_en(j,cfg[2],origen.origin,cfg[3],cfg[4])


const CHISPAS := preload("res://jugador/chispas_colapso.gdshader")

const COLAPSO := preload("res://jugador/colapso_elemental.gdshader")
const PARTICULAS_COLAPSO := [0,29,18,14,32]
const VIDA_COLAPSO := [0.,0.55,0.70,0.91,0.61]

func _rotura_visual(c: Node3D, efecto: String) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	Sfx.play(j,SONIDO_ROTA,0.0,-7.0)
	var tipo: int = ELEMENTOS.get(efecto,0)
	if tipo==5:
		Sfx.play(j,"tierra_impacto",0.78,-5.0)
		return
	if tipo==0:
		return
	var duracion: float = VIDA_COLAPSO[tipo]
	if tipo==2:
		Sfx.play(j,"burbuja_rota",0.78,-10.0)
	elif tipo!=1:
		Sfx.play(j,Engarces.SONIDOS[tipo-1],Engarces.TONOS[tipo-1],-10.0)
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_custom_data = true
	lote.mesh = QuadMesh.new()
	lote.instance_count = PARTICULAS_COLAPSO[tipo]
	var azar := RandomNumberGenerator.new()
	for i in lote.instance_count:
		var angulo := i*2.39996323+azar.randf_range(-0.15,0.15)
		lote.set_instance_transform(i,Transform3D.IDENTITY)
		lote.set_instance_custom_data(i,Color(angulo,azar.randf_range(-0.26,0.82),azar.randf(),azar.randf()))
	var fx := MultiMeshInstance3D.new()
	fx.name = "ColapsoElemental"
	fx.multimesh = lote
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.extra_cull_margin = 3.5
	var mat := ShaderMaterial.new()
	mat.shader = CHISPAS if tipo==1 else COLAPSO
	mat.set_shader_parameter("segundos",0.0)
	mat.set_shader_parameter("radios",c.global_basis.get_scale())
	if tipo==1:
		mat.set_shader_parameter("color_chispa",_v3(TINTES[efecto]))
	else:
		mat.set_shader_parameter("tipo",tipo)
	fx.material_override = mat
	j.get_parent().add_child(fx)
	fx.global_transform = c.global_transform.orthonormalized()
	var anim := fx.create_tween()
	anim.tween_property(mat,"shader_parameter/segundos",duracion,duracion)
	anim.tween_callback(fx.queue_free)


func _quitar_visual(ya: bool, rota: bool = false) -> void:
	_cerrar_envio()
	_rastro = null
	_hojas.clear()
	if not is_instance_valid(_cupula):
		return
	_hilo.queue_free()
	var c := _cupula
	_materia = null
	_edad_materia = 2.0
	_cupula = null
	c.name = "AbanicoRetirada"
	if ya or not c.is_inside_tree():
		c.queue_free()
		return
	var tw := c.create_tween()
	if rota:
		# La guardia ya ha cedido. Si un golpe la agota de una vez,
		# reservar un instante para oír el crujido y ver la última fractura.
		var margen := maxf(0.0,0.16-(_t_visual-_inicio_crujido))
		if margen > 0.0:
			tw.set_parallel()
			for malla in c.get_children():
				if malla != _hilo:
					tw.tween_property(malla.material_override,"shader_parameter/tiempo",_t_visual+margen,margen)
			tw.chain().tween_callback(_rotura_visual.bind(c,infusion))
			tw.chain()
		else:
			_rotura_visual(c,infusion)
	tw.set_parallel()
	for hoja in c.get_children():
		if hoja == _red:
			if rota:
				tw.tween_property(_material_red,"shader_parameter/apertura",0.0,0.055)
			else:
				hoja.visible = false
			continue
		if hoja == _hilo:
			continue
		if rota:
			tw.tween_property(hoja.material_override,"shader_parameter/rotura",1.0,0.18)
		else:
			tw.tween_property(hoja.material_override,"shader_parameter/apertura",0.0,0.15)
	tw.chain().tween_callback(c.queue_free)


var _hilo: MeshInstance3D
var _ancla: Vector3
var _t_hilo := 0.0
const TINTES := {"": Color(0.20,0.59,1.0), "ardiente": Color(1.,0.38,0.08), "tierra": Color(0.94,0.65,0.29), "pegajosa": Color(0.48,0.98,0.15), "velada": Color(0.69,0.50,0.98), "humeda": Color(0.05,0.98,0.89)}
const ELEMENTOS := {"":0,"ardiente":1,"pegajosa":2,"velada":3,"humeda":4,"tierra":5}

func _crear_hilo() -> void:
	_hilo = MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.radial_segments = 6
	tubo.rings = 0
	tubo.top_radius = 0.003
	tubo.bottom_radius = 0.006
	tubo.height = 1.0
	_hilo.mesh = tubo
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hilo.material_override = mat
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cupula.add_child(_hilo)
	_ancla = Vector3.BACK
	_t_hilo = 0.18


func _trazar_hilo(tono: Color, delta: float) -> void:
	_t_hilo -= delta
	_hilo.visible = _t_hilo > 0.0 and is_instance_valid(_brazal)
	if not _hilo.visible:
		return
	var a := _cupula.to_local(_brazal.global_position)
	var v := _ancla - a
	if v.length_squared() < 0.0001:
		_hilo.visible = false
		return
	var dir := v.normalized()
	var eje := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
	_hilo.transform = Transform3D(Basis(eje,v,eje.cross(dir)),(a+_ancla)*0.5)
	(_hilo.material_override as StandardMaterial3D).albedo_color = Color(tono.lightened(0.55),clampf(_t_hilo*7.0,0.,1.))


const CRUJIDO := preload("res://audio/brazal_fisuras.tres")
const MAX_MARCAS := 16
var _marcas := PackedVector4Array()
var _n_marcas := 0
var _aviso_cristal := false
var _inicio_crujido := -1.0

func _marcar_impacto() -> void:
	_marcas[_n_marcas % MAX_MARCAS] = Vector4(_ancla.x,_ancla.y,_ancla.z,_t_visual)
	_n_marcas += 1
	_dibujar_cortes()


func _crujir() -> void:
	if _aviso_cristal or not is_instance_valid(j) or not j.is_inside_tree():
		return
	_aviso_cristal = true
	_inicio_crujido = _t_visual
	var audio := AudioStreamPlayer.new()
	audio.name = "CrujidoGuardia"
	audio.stream = CRUJIDO
	audio.bus = Sfx3D.BUS_MUNDO
	audio.volume_db = -11.0
	j.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()



func _impacto_hoja(desde: Vector3, perfecta: bool) -> Vector3:
	if not is_instance_valid(_cupula):
		return centro()
	var d := _cupula.basis.orthonormalized().inverse() * (desde - j.position)
	if desde == Vector3.ZERO or Vector2(d.x,d.z).length_squared() < 0.00001:
		d = Vector3(0.,0.6,1.)
	var a := atan2(d.x,d.z)
	var i := clampi(int((a / TAU + 0.5) * 7.0),0,6)
	var y := clampf((d.y-_cupula.position.y) / _cupula.basis.y.length(),0.24,0.85)
	_ancla = Vector3(sin(a),0,cos(a))*sqrt(1.0-y*y)+Vector3.UP*y
	_marcar_impacto()
	_t_hilo = 0.21
	_apertura = 1.0
	_edad_materia = 0.0
	if SONIDO_LESMA.has(infusion):
		Sfx3D.play(j,"lesma_"+SONIDO_LESMA[infusion]+"_golpe",-3.0,1.08)
	for panel in _hojas:
		if panel != _hojas[i] and not SONIDO_LESMA.has(infusion):
			continue
		panel.set_shader_parameter("edad",0.0)
		panel.set_shader_parameter("golpe",_ancla)
		panel.set_shader_parameter("fuerza",1.9 if perfecta else 1.0)
	_actualizar_visual(0.0)
	return _cupula.transform * _ancla


# El efecto sigue al brazal hasta el contacto. La apertura de la guardia,
# los impactos y las grietas conservan sus propios relojes.
const VUELO := 0.30
const PASO_HOJA := 0.145
var _envio := -10.0
var _primera := 3
var _punto_entrada := Vector3.ZERO
var _rastro: MultiMeshInstance3D
var _tonos_previos: Array[Color] = []
var _elementos_previos := PackedInt32Array()
var _sonido_envio := false

func _iniciar_envio() -> void:
	if not is_instance_valid(_cupula) or _hojas.size()!=7:
		return
	_tonos_previos.clear()
	_elementos_previos.clear()
	for m in _hojas:
		var c: Vector3 = m.get_shader_parameter("tono")
		_tonos_previos.append(Color(c.x,c.y,c.z))
		_elementos_previos.append(int(m.get_shader_parameter("elemento")))
	_envio = _t_visual
	_sonido_envio = false
	# Elegir un panel visible, a un lado de la silueta de la jugadora.
	var cam := j.get_viewport().get_camera_3d()
	var dir := Vector3.BACK
	if cam!=null:
		dir = _cupula.global_basis.orthonormalized().inverse() * cam.global_basis.z
	var angulo := atan2(dir.x,dir.z)+0.87
	_primera = posmod(roundi(angulo*7.0/TAU)+3,7)
	var a := (_primera-3)*TAU/7.0
	_punto_entrada = Vector3(sin(a)*0.96,0.28,cos(a)*0.96)
	if not is_instance_valid(_rastro):
		_rastro = MultiMeshInstance3D.new()
		_rastro.name = "PulsoDelBrazal"
		_rastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var malla := QuadMesh.new()
		var mat := ShaderMaterial.new()
		mat.shader = MaterialPersonaje3D._shader_de("""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 luz;
void vertex(){
	luz = COLOR;
}
void fragment(){
	vec2 q = abs(UV*2.-1.);
	float d = length(q);
	float nucleo = exp(-48.*d*d);
	float halo = pow(max(0.,1.-d),3.);
	float cruz = exp(-54.*min(q.x,q.y))*pow(max(0.,1.-d),2.);
	ALBEDO = luz.rgb*(halo*2.7+nucleo)+vec3(nucleo*1.6+cruz);
	ALPHA = luz.a;
}
""")
		malla.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = malla
		mm.instance_count = 32
		_rastro.multimesh = mm
		# La geometría de cada panel se calcula en su shader. Su nodo mantiene
		# la misma transformación que la cúpula y se retira con ella.
		_cupula.get_child(0).add_child(_rastro)
	_rastro.hide()

func _dibujar_envio(edad: float, color: Color) -> void:
	if not is_instance_valid(_rastro):
		return
	_rastro.visible = edad>=0.0 and edad<VUELO+0.16 and is_instance_valid(_engarces)
	if not _rastro.visible:
		return
	if not _sonido_envio:
		_sonido_envio = true
		Sfx.play(j,"viento_carga",1.33,-2.0)
	var origen := _cupula.to_local(_engarces.to_global(_engarces._centro))
	var cam := j.get_viewport().get_camera_3d()
	var frente := Basis.IDENTITY
	if cam!=null:
		frente = _cupula.global_basis.orthonormalized().inverse()*cam.global_basis
	var curva := (origen+_punto_entrada)*0.5+Vector3.UP*0.26
	var mm := _rastro.multimesh
	var fase := clampf(edad/VUELO,0.0,1.0)
	var luz := 1.0-smoothstep(VUELO,VUELO+0.16,edad)
	for k in 32:
		var cola := k/32.0
		var u := clampf(fase-cola*0.56,0.0,1.0)
		var p := origen.bezier_interpolate(curva,curva,_punto_entrada,u)
		var radio := lerpf(0.115,0.024,cola)
		var alfa := luz*(1.0-cola)*smoothstep(0.0,0.08,u)
		if k==0:
			radio = 0.37+0.23*smoothstep(0.84,1.0,u)
			alfa = luz
		elif k%4==0:
			p += frente.y*sin(u*TAU+k)*0.045*sin(u*PI)
			radio *= 0.64
		mm.set_instance_transform(k,Transform3D(frente.scaled(Vector3.ONE*radio),p))
		mm.set_instance_color(k,Color(color,alfa))

func _cerrar_envio() -> void:
	_envio = -10.0
	if is_instance_valid(_rastro):
		_rastro.hide()


const MATERIA := preload("res://jugador/materia_brazal.gdshader")
const SONIDO_LESMA := {"ardiente":"fuego","humeda":"agua","tierra":"tierra"}
var _materia: MultiMeshInstance3D
var _edad_materia := 2.0

func _actualizar_materia(delta: float, edad_envio: float) -> void:
	_edad_materia += delta
	if not SONIDO_LESMA.has(infusion) or edad_envio < VUELO:
		if is_instance_valid(_materia):
			_materia.visible = false
		return
	if not is_instance_valid(_materia):
		# Una llamada de dibujo para toda la materia de la cúpula.
		var pieza := SphereMesh.new()
		pieza.radius = 1.0
		pieza.height = 2.0
		pieza.radial_segments = 5
		pieza.rings = 2
		var lote := MultiMesh.new()
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.use_custom_data = true
		lote.mesh = pieza
		lote.instance_count = 64
		var rng := RandomNumberGenerator.new()
		rng.seed = 2701
		for i in lote.instance_count:
			lote.set_instance_transform(i,Transform3D.IDENTITY)
			lote.set_instance_custom_data(i,Color(i*2.399963,-0.46+1.40*i/lote.instance_count,rng.randf(),rng.randf()))
		_materia = MultiMeshInstance3D.new()
		_materia.name = "MateriaBrazal"
		_materia.multimesh = lote
		_materia.extra_cull_margin = 2.0
		_materia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := ShaderMaterial.new()
		material.shader = MATERIA
		material.set_shader_parameter("rotura",0.0)
		_materia.material_override = material
		_cupula.add_child(_materia)
	_materia.visible = true
	var mat := _materia.material_override as ShaderMaterial
	mat.set_shader_parameter("elemento",ELEMENTOS[infusion])
	mat.set_shader_parameter("tiempo",_t_visual)
	mat.set_shader_parameter("apertura",minf(_apertura,(edad_envio-VUELO)/0.48))
	mat.set_shader_parameter("golpe",_ancla)
	mat.set_shader_parameter("edad",_edad_materia)


func _actualizar_visual(delta: float) -> void:
	_destello = maxf(0.0, _destello - delta / maxf(T_DESTELLO, 0.01))
	if not is_instance_valid(_cupula):
		return
	_apertura = minf(1.0,_apertura + delta/0.32)
	var alto: float = j.pj.alto_modelo()*j.pj.scale.y if is_instance_valid(j.pj) else 1.0
	var radio := radio_actual()
	var altura := maxf(alto*1.08,radio*1.12)
	_cupula.scale = Vector3(radio,altura,radio)*ESCALA_VISUAL
	_cupula.position.y = 0.012+alto*0.28
	if fraccion() <= 0.36:
		_crujir()
	var baja := 1.0-clampf(fraccion()*2.0,0.0,1.0)
	var tono: Color = TINTES.get(infusion,COLOR_CUPULA_MEDIO)
	tono = tono.lerp(COLOR_CUPULA_BAJA,baja if infusion=="" else baja*0.28)
	_trazar_hilo(tono,delta)
	if is_instance_valid(_red):
		_material_red.set_shader_parameter("tinte",_v3(TINTES.get(infusion,TINTES[""])))
		_material_red.set_shader_parameter("tiempo",_t_visual)
		_material_red.set_shader_parameter("apertura",_apertura)
		_material_red.set_shader_parameter("desgaste",clampf((0.55-fraccion())/0.55,0.0,1.0))
	var edad_envio := _t_visual-_envio-Engarces.VIAJE
	_actualizar_materia(delta,edad_envio)
	_dibujar_envio(edad_envio,tono)
	for i in _hojas.size():
		var m := _hojas[i]
		var distancia := posmod(i-_primera+3,7)-3
		var edad_hoja := edad_envio-VUELO-absi(distancia)*PASO_HOJA
		var tinte := tono
		var tipo: int = ELEMENTOS.get(infusion,0)
		if edad_hoja<0.16 and _tonos_previos.size()==7:
			tinte = _tonos_previos[i].lerp(tono,smoothstep(0.0,0.16,edad_hoja))
			if edad_hoja<0.055:
				tipo = _elementos_previos[i]
		m.set_shader_parameter("carga",edad_hoja)
		m.set_shader_parameter("sentido",float(signi(distancia)))
		m.set_shader_parameter("energia",_v3(tono))
		m.set_shader_parameter("tono",_v3(tinte))
		m.set_shader_parameter("elemento",tipo)
		m.set_shader_parameter("tiempo",_t_visual)
		m.set_shader_parameter("apertura",_apertura)
		var edad: float = m.get_shader_parameter("edad")
		if edad < 1.0:
			m.set_shader_parameter("edad", edad + delta)


## =====================================================================================================
##  El Brazal del Resguardo (9/12): la pieza del antebrazo izquierdo (Equipo3D.BRAZAL_ID). Se ve solo con la guardia activa, y su
##  PIEDRA (material «piedra» del GLB) dice el estado: apagada y lechosa en reposo, encendida en blanco azulado con la guardia
##  levantada (más con el destello de una parada), hacia coral con poco aguante y del color de la infusión mientras dura.
## =====================================================================================================

static var BRAZAL_LUZ_REPOSO: float = 0.0          ## energía de emisión de la piedra con la guardia baja y sin infusión
static var BRAZAL_LUZ_INFUSION: float = 0.6        ## ...con la guardia baja y una infusión puesta (que se vea que «la lleva cargada»)
static var BRAZAL_LUZ_ARRIBA: float = 2.2          ## ...con la guardia levantada
static var BRAZAL_LUZ_DESTELLO: float = 3.0        ## extra en el destello de una parada
static var BRAZAL_SUAVE: float = 10.0              ## rapidez con que la luz de la piedra sigue a su objetivo (1/s)
var _brazal: Node3D = null
var _brazal_mat: StandardMaterial3D = null
var _brazal_luz: float = 0.0
## 10/12 (Pablo, opción A): la pose de guardia del brazo izquierdo (GuardiaBrazo3D), que sube y baja con la guardia.
static var POSE_SUBE: float = 18.0                 ## rapidez (1/s) con que el brazo entra en la pose al alzar la guardia (~0,15 s)
static var POSE_BAJA: float = 10.0                 ## ...y con que vuelve al bajarla
var _pose: GuardiaBrazo3D = null
## 10/12: con 0,6 u y 0,5 el destello apenas se veía desde la cámara del juego; con esto tiñe la mano y la manga.
static var BRAZAL_LUZ_RADIO: float = 0.21           ## alcance (u) de la luz de la piedra
static var BRAZAL_LUZ_OMNI: float = 0.11            ## energía de esa luz por cada unidad de emisión de la piedra
var _brazal_omni: OmniLight3D = null


const Engarces = preload("res://jugador/engarces.gd")
var _engarces
var _pulso_gemas := 0.0

func _actualizar_brazal(delta: float) -> void:
	if j == null or j.pj == null:
		return
	if _brazal == null or not is_instance_valid(_brazal):
		_brazal = j.pj.pieza_equipo(Equipo3D.BRAZAL_ID) if j.pj.has_method("pieza_equipo") else null
		_brazal_mat = null
		if _brazal == null:
			return
		_engarces = Engarces.montar(_brazal)
		_brazal_mat = _engarces.central
		_crear_pose()
	_pulso_gemas += delta
	if is_instance_valid(_engarces):
		_engarces.iluminar(Engarces.EFECTOS.find(infusion),_pulso_gemas)
	_brazal.visible = _activa()
	if _pose != null and is_instance_valid(_pose):
		var quiere: float = 1.0 if (_activa() and levantada) else 0.0
		var vel: float = POSE_SUBE if quiere > _pose.influence else POSE_BAJA
		_pose.influence = move_toward(_pose.influence, quiere, delta * vel) if delta > 0.0 else quiere
	if _brazal_mat == null or not _activa():
		return
	var color: Color = TINTES[""] if levantada else COLOR_CUPULA_MEDIO
	var objetivo: float = BRAZAL_LUZ_REPOSO
	if levantada:
		objetivo = BRAZAL_LUZ_ARRIBA + BRAZAL_LUZ_DESTELLO * _destello
		color = color.lerp(COLOR_CUPULA_BAJA, 1.0 - clampf(fraccion() * 2.0, 0.0, 1.0))
	if infusion != "":
		color = Engarces.COLORES[_engarces.activo] if is_instance_valid(_engarces) and _engarces.activo >= 0 else color_infusion()
		objetivo = maxf(objetivo, BRAZAL_LUZ_INFUSION)
	_brazal_luz = lerpf(_brazal_luz, objetivo, clampf(delta * BRAZAL_SUAVE, 0.0, 1.0)) if delta > 0.0 else objetivo
	_brazal_mat.emission_enabled = _brazal_luz > 0.01
	_brazal_mat.emission = color
	var intensidad := _brazal_luz
	if infusion!="" and is_instance_valid(_engarces):
		intensidad *= 0.32*smoothstep(0.50,1.0,_engarces.fase)
		intensidad += _engarces.llegada*0.28
	_brazal_mat.emission_energy_multiplier = intensidad
	# 10/12: una luz pequeña en la piedra, para que el destello se lea desde la cámara del juego (la jugadora ocupa ~100 px; la piedra sola, 2 o 3).
	if _brazal_omni == null or not is_instance_valid(_brazal_omni):
		_brazal_omni = OmniLight3D.new()
		_brazal_omni.name = "LuzPiedra"
		_brazal_omni.omni_range = BRAZAL_LUZ_RADIO
		_brazal_omni.omni_attenuation = 0.32
		_brazal_omni.shadow_enabled = false
		_brazal_omni.position = _engarces.transform * _engarces._centro
		_brazal.add_child(_brazal_omni)
	_brazal_omni.light_color = color
	_brazal_omni.light_energy = intensidad * BRAZAL_LUZ_OMNI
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


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
