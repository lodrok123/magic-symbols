class_name CeremoniaCofre3D
extends Node
## Director único de tapa, personaje, libro y recompensa. El laboratorio usa modo_prueba.
signal glifo_escrito
var gema := -1
var _vuelo_gema
var _vuelo_terminado := false
signal recompensa_lista
signal terminada

const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
const FLAG_VISTA := "global.cofre.legendario_visto"
const FLAG_HUECO_NUEVO := "global.grimorio.hueco_nuevo"      ## 26/12: hay un hueco de glifo sin estrenar: el libro lo hace latir la primera vez que se abre (`LibroRojo`)
const T_FIN := 5.35
const T_TRAVELLING := 0.85
const ORBITA_GRADOS := 55.0
const T_ONDA := 1.2
const T_ESCRIBE := 4.0
const T_AVISO_PISTA := 1.6
const TAM_PRIMER_PLANO := 6.4
const LUZ_ZONA_FRACCION := 0.75
const ROL_ANIMACION := "abrir_cofre"

## ANTICIPACIÓN B2 (6/12, Pablo aprobó el vídeo de referencia): solo cofre legendario con glifo, sin Mixamo ni `efectos_reducidos`. Mid va al FRENTE del cofre; la columna se hunde y la sala se oscurece;
## quietud; el cofre tiembla con destellos por las juntas; corte; estallido de luz y se abre la tapa. A false (static var: las pruebas lo cambian) la ceremonia es exactamente la de antes.
static var ANTICIPACION_B2 := true
const RITMO := 1.5                       ## 9.º encargo (Pablo: «muy apresurada»): UN SOLO MANDO de velocidad. Multiplica la duración de hundimiento, quietud, temblor, runa, travelling, libro, vuelo, escritura, destello y regreso. NO escala el estallido (destello, onda, golpe de luz), el empujón (EMPUJE_T), la apertura lenta ni la frecuencia del temblor
const T_HUNDE := 0.30 * RITMO                    ## s en que la columna (y su halo y luz) se hunden en el cofre y la sala baja a LUZ_ANTICIPACION
const T_QUIETO_FIN := 0.45 * RITMO               ## s: de T_HUNDE a aquí nada se mueve
const T_TEMBLOR_FIN := 1.45 * RITMO              ## s: el temblor va de T_QUIETO_FIN a aquí
const T_APERTURA_LENTA := 0.9            ## s REALES (no se multiplica por RITMO): al acabar el temblor la tapa se abre despacio y con esfuerzo de RENDIJA_GRADOS a APERTURA_GRADOS, con la luz creciendo por la rendija
const APERTURA_GRADOS := 22.0           ## ángulo al que llega la tapa justo antes del estallido (de ahí salta a abierta del todo)
const APERTURA_TEMBLOR_T := 0.15        ## s finales de la apertura lenta con un temblorcillo mínimo
const APERTURA_TEMBLOR_FRACCION := 0.3333   ## amplitud de ese temblorcillo respecto a la del temblor normal
const APERTURA_LUZ := 2.5               ## energía a la que llega el resplandor interior al final de la apertura lenta (sube desde 0 con el ángulo)
const T_CORTE := 0.05                   ## s quieto con la tapa a APERTURA_GRADOS justo antes del estallido
const T_ESTALLIDO := T_TEMBLOR_FIN + T_APERTURA_LENTA + T_CORTE                ## s: corte (T_TEMBLOR_FIN..T_ESTALLIDO, cofre en su transform original) y estallido: `ctrl.abrir(true)`. La runa sale T_RUNA_TRAS_TAPA s después (2,05 s)
const T_RUNA_TRAS_TAPA := 0.55 * RITMO           ## s entre el estallido (la tapa gira) y la runa: el margen de siempre entre tapa y runa
## Empujón (5.º encargo): el estallido lanza a Mid hacia atrás (cofre → Mid), con arco, frenando. Se comprueba antes que el recorrido esté libre y haya suelo; si no, se acorta.
const EMPUJE_DIST := 1.6                 ## m
const EMPUJE_T := 0.35                   ## s de vuelo
const EMPUJE_ALTURA := 0.35              ## m de arco vertical (despega y aterriza)
const EMPUJE_MARGEN := 0.35              ## m que se deja libres ante un obstáculo
const EMPUJE_PASO := 0.1                 ## m: resolución de la comprobación de suelo
const EMPUJE_ANIM := "hit"               ## rol de Pj3D (retroceso al recibir un impacto; solo la animación, sin daño ni invulnerabilidad)
const LUZ_ANTICIPACION := 0.45           ## fracción de sol y ambiente a oscuras (la normal de la ceremonia es LUZ_ZONA_FRACCION)
const T_LUZ_VUELTA := 0.5                ## s tras el estallido en que la sala vuelve de LUZ_ANTICIPACION a LUZ_ZONA_FRACCION
const TEMBLOR_LATERAL := 0.04            ## m (±4 cm) de desplazamiento lateral (eje x de pantalla)
const TEMBLOR_GIRO_GRADOS := 4.0         ## ± grados de balanceo (sobre el eje de la vista)
const TEMBLOR_SALTO := 0.02              ## m: saltito vertical en cada sacudida (repiquetea contra el suelo)
const TEMBLOR_HZ_INI := 6.0              ## sacudidas por segundo al empezar
const TEMBLOR_HZ_FIN := 14.0             ## y al acabar (amplitud constante)
const TEMBLOR_ABIERTA := 0.6             ## fracción de cada sacudida con la tapa levantándose; al acabarla se cierra de golpe (y es el golpe: salto, destello y polvo)
const RENDIJA_GRADOS := 7.0              ## cuánto levanta la tapa en cada sacudida
const DESTELLO_ENERGIA := 5.0            ## luz del destello por las juntas en cada sacudida (color de la calidad)
const DESTELLO_ALCANCE := 3.2
## Brillo del contorno de la tapa (7.º encargo, `BrilloTapa3D`): sustituye a la columna de reposo del legendario. Aquí solo se gobierna su `nivel` durante la anticipación.
const BRILLO_HUNDE_PICO := 2.6           ## nivel al que sube el brillo un instante al tocar el cierre (antes de apagarse hacia dentro en T_HUNDE)
const BRILLO_TEMBLOR := 0.7              ## nivel constante durante el temblor (el resplandor tenue)
const BRILLO_SACUDIDA := 1.8             ## nivel que se suma en cada sacudida (el destello sale por el contorno)
const RESPLANDOR_ENERGIA := 0.6          ## resplandor tenue y constante durante el temblor, para que se lea la silueta en la oscuridad
const POLVO_MOTAS := 7                   ## motas doradas que saltan de los herrajes en cada golpe (0 = sin polvo)
const FRENTE_DIST := 0.95                ## m entre el centro del cofre y Mid, hacia la cámara (a distancia de tocar el cierre)
const T_ACERCAR_FRENTE := 0.6 * RITMO            ## s que tarda Mid en colocarse (con la anticipación; sin ella, 0,35)
const ESTALLIDO_ANCHO := 1.8             ## factor del radio de la columna del estallido respecto a la de reposo
const ESTALLIDO_FUERZA := 2.5            ## factor de la energía del haz
const ESTALLIDO_LUZ := 7.0               ## energía de la luz del estallido (la de reposo es 1,2)
const ESTALLIDO_ALCANCE := 8.0
## FASE 2 (6.º encargo): una sola pausa, al FINAL. Sale la runa → travelling → se abre el libro → la runa vuela a la página → se ESCRIBE trazo a trazo → PAUSA (lámina con nombre y descripción + Continuar)
## → libro al cinto y vuelta al juego. A false: pausa tras el travelling e inscripción de golpe, como antes. Independiente de ANTICIPACION_B2. Solo legendario con glifo.
static var PAUSA_AL_FINAL := true
## 22/12/2026 (Pablo: «sí a reforzar la identidad»): LA RUNA NUEVA LA DIBUJA ELLA. Con el libro abierto la cámara se acerca a la página, la runa sale punteada y se repasa con el ratón (pulsado). No se puede
## fallar: solo avanza lo que va cerca de los puntos, se puede soltar y seguir, y cada trazo vale empezado por cualquiera de sus dos puntas. Queda con SU letra, también en la página donde se equipa.
## Con la tecla de interactuar (o sin tocar el ratón en T_OCIOSA) se escribe sola, como antes. A false: siempre sola.
static var DIBUJA_LA_JUGADORA := true
const GRUPO_DIBUJO := "dibujando_runa"           ## mientras dibuja: el modo de cámara A suelta el ratón
const TOLERANCIA := 0.20                         ## (caja de 1×1) lo que se puede alejar la pluma de los puntos
const VENTANA_AVANCE := 0.30                     ## cuánto recorrido puede adelantarse de una vez (cortar una esquina vale; saltarse un trazo, no)
const ENDEREZA := 0.35                           ## lo que se acerca su tinta a la guía: su pulso se ve, el temblor no
const T_ACERCA := 0.55                           ## s que tarda la cámara en llegar a la página
const PAGINA_EN_PANTALLA := 0.46                 ## parte del alto de la pantalla que ocupa la caja de la runa
const T_OCIOSA := 20.0
## El sello (31/12, agua de Monte Sumicio): es más pequeño que un glifo (va en el círculo del sello de la página), así que la cámara se acerca más y la tolerancia baja.
const ESCALA_SELLO := 0.55                        ## lo que ocupa su trazo dentro de la caja de un glifo
const TOLERANCIA_SELLO := 0.65                    ## factor de las tolerancias de la pluma
const PAGINA_EN_PANTALLA_SELLO := 0.72
const T_LIBRO_ABRE := 0.30 * RITMO               ## s que tarda el libro en abrirse tras el travelling (el vuelo empieza al acabar)
const T_VUELO_RUNA := 0.40 * RITMO               ## s de vuelo de la runa hasta la página (libro + vuelo = 0,7 s tras el travelling)
const T_ESCRITURA := 1.1 * RITMO                 ## s que tarda en escribirse la runa, trazo a trazo
const T_DESTELLO := 0.25 * RITMO                 ## s del destello al cerrar el último trazo, antes de la pausa (la tinta se funde con el glifo pintado)
const T_DIBUJA_HUECO := 0.8 * RITMO              ## 26/12: s que tarda en dibujarse en la página el hueco nuevo (cofre con engarce), antes de que el engarce vuele a él
const T_REGRESO := 1.0 * RITMO                   ## s desde «continuar» hasta devolver el control (el libro se cierra y va al cinto, la cámara vuelve)
## Ajustes del 7/12 (tarjeta «Cofre legendario: ajustes pendientes de la ceremonia»)
const RECENTRA_COFRE := 0.75             ## 7/12: el encuadre de la anticipación se centra en este punto entre Mid (0) y el cofre (1); antes seguía a Mid y el cofre quedaba en el cuarto de arriba
const RECENTRA_ALTO := 0.6               ## m sobre el suelo del punto del cofre que se centra (deja aire arriba para la columna del estallido)
const T_RECENTRA := 0.6 * RITMO          ## s que tarda el encuadre en deslizarse (mismo ritmo que Mid al colocarse; sin girar ni hacer zoom: solo se desplaza)
const LUCES_RADIO := 9.0                 ## 7/12: m alrededor del cofre en que las luces de la sala (receptor, antorchas…) se atenúan con la penumbra
const LUCES_PENUMBRA := 0.1              ## fracción de su energía que les queda a esas luces en la penumbra (vuelven al estallido, en T_LUZ_VUELTA)
const ESCALA_LIBRO := 1.3                ## 7/12: el libro de la ceremonia, más grande para que la runa escrita se lea (con LibroCeremonia3D.ESCRITURA_LADO 0,26 → 0,36)
const LIBRO_ALTO := 1.62                 ## m sobre los pies de Mid del libro (antes 1,5; sube con la escala para no taparle la cabeza)

var cofre: Node3D
var ctrl: Cofre3D
var mundo: Object
var glifo := ""
## 26/12 (Pablo: «el tercer hueco de glifo es la recompensa del elemental»): > 0 = el cofre da un engarce que abre el hueco `hueco` de cada página. La ceremonia es la del
## glifo, con otro final: el grimorio se abre por el círculo del conjuro con los huecos que ya hay, el nuevo se dibuja a trazo y el engarce vuela hasta encajar en él.
var hueco: int = 0
var tras_hueco: String = ""                        ## lo demás que traía el cofre, para anunciarlo al cerrarse la ceremonia («Fragmento de savia (+1)…»)
var tras_hueco_icono: String = ""
var calidad := "legendario"
var nivel_libro: int = 0
var objeto_presentado: String = "oro"
var modo_prueba := false
## H6 (23/11): lo que el cofre pide para la PISTA de uso inmediato (claves `reto=` y `reto_en=` del mapa; ver `PistaGlifo`). `reto` = la flag que resuelve la sala (si no, la pista se va al primer
## lanzamiento con el glifo); `reto_en` = la casilla (Vector2i) donde el suelo enseña el marcador. Vacíos = sin ellos.
var reto: String = ""
var reto_en: Variant = null
var pagina_equipada: int = -1                      ## la página donde `Grimorio.equipar_glifo_nuevo` dejó el glifo (-1 = no cabía o no era nuevo)
var glifo_nuevo: bool = false
var pista: PistaGlifo = null
var efectos_reducidos := false
var usar_mixamo := false
## Contacto calibrable: no reutiliza el instante del clip Meshy para Mixamo.
var contacto_mixamo := 1.77
var duracion_mixamo := 8.93
var saltable := false
var saltada := false
var activa := false
var hecha := false
var esperando_input := false
var _continuado := false
var _t_continuar := -1.0
var _cam_juego: Camera3D
var _cam_inicio := Transform3D.IDENTITY
var _orbita_centro := Vector3.ZERO
var _orbita_foco := Vector3.ZERO
var _orbita_angulo := 0.0
var _orbita_radio := 3.5
var _orbita_altura := 1.0
var _cam_tamano := 3.0
var _aviso_continuar: CanvasLayer
var escrito := false
var fase := ""
var t := 0.0
var luz_baja := 1.0
var pj_explicito: Pj3D
var jugador_explicito: Node3D
var camara_explicita: Camera3D
var _pj: Pj3D
var _jugador: Node3D
var _cam: Camera3D
var _env: Environment
var _sol: DirectionalLight3D
var _lanz: Node
var _visuales: Node3D
var _libro: LibroCeremonia3D
var _runa: MeshInstance3D
var _aro: MeshInstance3D
var _abanico: MeshInstance3D
var _onda: MeshInstance3D
var _estela: Array[MeshInstance3D] = []
var _nombre: Label3D
var _lamina: LaminaGlifo
var _tex: Texture2D
var _origen := Vector3.ZERO
var _alto := Vector3.ZERO
var _color := Color.WHITE
var _tam0 := 0.0
var _tam_mundo0: Variant = null
var _libro_pos := Vector3.ZERO
var _acercar_de := Vector3.ZERO
var _acercar_a := Vector3.ZERO
var _h0 := 0.0
var _v0 := 0.0
var _sol0 := 1.0
var _amb0 := 1.0
var _externa0 := false
var _bloqueado0 := false
var _confirmada := false
var _restaurado := false
var _eventos: Dictionary = {}
## Anticipación B2
var _anticipa := false
var fase_anticipacion := ""                         ## "hunde" | "quieto" | "tiembla" | "corte" | "estallido" (las pruebas)
var _columna: Node3D = null                         ## la columna de reposo del cofre (la apaga CofrePuzle: aquí solo se hunde)
var _vis: Node3D = null                             ## la parte visual del cofre (no la colisión)
var _vis_t0 := Transform3D.IDENTITY
var _tapa_nodo: Node3D = null
var _tapa_q0 := Quaternion.IDENTITY
var _tapa_eje := Vector3.RIGHT
var _lateral := Vector3.RIGHT
var _eje_giro := Vector3.FORWARD
var _destello: OmniLight3D = null
var _resplandor: OmniLight3D = null
var _polvo_ciclo := -1
var _brillo: BrilloTapa3D = null                    ## la tira de luz de la tapa que lleva la anticipación (la de reposo del cofre se esconde y la apaga CofrePuzle)
var _mid_final := Vector3.ZERO                      ## dónde acaba Mid (tras el empujón con la anticipación; si no, `_acercar_a`): lo usan la órbita, el libro y la restauración
var sello := ""                                     ## id del elemento que da el cofre ("agua"): se escribe como un glifo, pero en el círculo del sello y con su tinta
var _tol := 1.0
var _tinta_sello := LibroCeremonia3D.ESCRITURA_TINTA
var _guia: Array = []                                ## trazos del glifo en el orden en que se dibuja (vacío = sin datos: se funde como antes)
var escritura := 0.0                                ## 0..1 lo escrito de la runa (las pruebas)
var _pausa_fin := false
var dibujo := ""                                    ## "" · "dibujando" · "suyo" (la acabó ella) · "sola" (se escribe sola)
var dibujo_en_prueba := false                       ## las pruebas lo encienden: con `modo_prueba` o sin ventana se escribe sola
var _trazo_i := 0                                   ## por qué trazo de `_guia` va
var _trazo_s := 0.0                                 ## y cuánto lleva recorrido de él
var _mios: Array = []                               ## [PackedVector2Array] lo dibujado por ella, un trazo por cada uno de la guía
var _pluma_abajo := false
var _pluma_q := Vector2.ZERO
var _pluma_px := 0.0                                ## recorrido desde el último fotograma (para el sonido)
var _pluma_sonido: AudioStreamPlayer = null
var _t_dibujo := 0.0
var _t_sin_pluma := 0.0
var _acerca := 0.0                                  ## 0..1 la cámara sobre la página
var _aviso_dibujo: CanvasLayer = null
var _recentrado := Vector3.ZERO                     ## 7/12: desplazamiento (en el plano de la cámara) que lleva el centro del encuadre al cofre durante la anticipación
var _luces: Array = []                              ## 7/12: [luz, energía base, última escrita] de las luces cercanas que se atenúan en la penumbra
var _empuje_dir := Vector3.BACK
var empuje_dist := 0.0                              ## lo que se la lanza de verdad (las pruebas)

static func velocidad_abrir() -> float:
	return clampf(Pj3D.instante_clip(ROL_ANIMACION) / T_ONDA, 0.5, 2.0)

func iniciar(p_cofre: Node3D, p_ctrl: Object, p_mundo: Object, p_glifo: String) -> bool:
	if activa or hecha or p_cofre == null or get_tree().get_first_node_in_group("ceremonia_cofre_activa") != null:
		return false
	add_to_group("ceremonia_cofre_activa")
	cofre = p_cofre
	ctrl = p_ctrl as Cofre3D
	mundo = p_mundo
	glifo = p_glifo
	_color = Objetos.CALIDADES.get(calidad, Objetos.CALIDADES["comun"])["color"]
	_tex = Sigils.GLYPHS.get(glifo) as Texture2D
	if hueco > 0:
		_tex = HuecoGrimorio.engarce()
	elif not sello.is_empty():
		_color = LaminaGlifo.color_de(sello)
		_tinta_sello = _color.darkened(0.45)
		_tex = load("res://art/ui/glyphs/%s.png" % sello) as Texture2D
		_tol = TOLERANCIA_SELLO
	elif glifo.is_empty():
		_tex = Objetos.icono(objeto_presentado)
	activa = true
	saltable = modo_prueba or Flags.i().tiene(FLAG_VISTA)
	_buscar()
	_pausa_fin = (PAUSA_AL_FINAL and not (glifo.is_empty() and sello.is_empty())) or hueco > 0
	if hueco > 0:
		_guia = HuecoGrimorio.guia(hueco)
	elif _pausa_fin and not sello.is_empty():
		for linea: PackedVector2Array in TrazosRectos.guia_polilineas(TrazosRectos.texto_guia(sello, true)):
			var chica := PackedVector2Array()
			for p: Vector2 in linea:
				chica.append(Vector2(0.5, 0.5) + (p - Vector2(0.5, 0.5)) * ESCALA_SELLO)
			_guia.append(chica)
	elif _pausa_fin:
		var texto: String = TrazosRectos.texto_guia(glifo, false)
		_guia = TrazosRectos.guia_polilineas(texto).duplicate() if texto != "" else []
	_anticipa = ANTICIPACION_B2 and _con_libro() and not usar_mixamo and not efectos_reducidos and ctrl != null and _cam != null
	if _anticipa:
		process_priority = 1000          # se procesa DESPUÉS de la jugadora: su _vertical (gravedad/suelo) no se come el arco del empujón
		_preparar_anticipacion()
		_buscar_luces()                  # 7/12: las luces de la sala que la penumbra apaga
	if ctrl != null:
		ctrl.gesto_externo = true
	if _pj != null:
		_pj.iniciar_ceremonia_libro()
	if _jugador != null:
		_acercar_de = _jugador.global_position
		var d: Vector3 = _acercar_de - cofre.global_position
		d.y = 0
		_acercar_a = _acercar_de
		if d.length() > 1.0:
			var destino: Vector3 = cofre.global_position + d.normalized()
			destino.y = _acercar_de.y
			var consulta := PhysicsRayQueryParameters3D.create(_acercar_de + Vector3.UP * 0.4, destino + Vector3.UP * 0.4)
			if _jugador is CollisionObject3D:
				consulta.exclude = [(_jugador as CollisionObject3D).get_rid()]
			if cofre.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty():
				_acercar_a = destino
		if _anticipa and _jugador != null:
			# B2: Mid al FRENTE del cofre (el lado que da a la cámara), centrada con él. Si el rayo choca se conserva lo de arriba.
			var delante: Vector3 = cofre.global_position + _frente_cofre() * FRENTE_DIST
			delante.y = _acercar_de.y
			var rayo := PhysicsRayQueryParameters3D.create(_acercar_de + Vector3.UP * 0.4, delante + Vector3.UP * 0.4)
			if _jugador is CollisionObject3D:
				rayo.exclude = [(_jugador as CollisionObject3D).get_rid()]
			if cofre.get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
				_acercar_a = delante
		_externa0 = bool(_jugador.get("animacion_externa"))
		_bloqueado0 = bool(_jugador.get("bloqueado"))
		_jugador.set("animacion_externa", true)
		if _jugador.has_method("bloquear"):
			_jugador.call("bloquear", true)
		if _jugador.has_method("mirar_hacia"):
			_jugador.call("mirar_hacia", cofre.global_position - _jugador.global_position)
	_mid_final = _acercar_a
	if _anticipa and _jugador != null:
		_calcular_empuje()
	_mirar_cofre()
	if _pj != null:
		_pj.animacion_actual = ""
		if usar_mixamo:
			_pj.jugar("Mixamo_AbrirTapa", true, 1.0)
		else:
			# con la anticipación el contacto de la mano del clip (Pj3D.instante_clip) cae en T_ESTALLIDO, no en T_ONDA
			var vel: float = clampf(Pj3D.instante_clip(ROL_ANIMACION) / T_ESTALLIDO, 0.5, 2.0) if _anticipa else velocidad_abrir()
			_pj.jugar(ROL_ANIMACION, true, vel if _con_libro() else 1.85)
	_crear_visuales()
	_preparar_travelling()
	fase = "anticipacion"
	return true

func _buscar() -> void:
	_lanz = get_tree().get_first_node_in_group("spellcaster")
	_jugador = jugador_explicito
	if _jugador == null and _lanz != null:
		_jugador = _lanz.get("jugador") as Node3D
	_pj = pj_explicito
	if _pj == null and _jugador != null:
		_pj = _jugador.get("pj") as Pj3D
	_cam = camara_explicita
	if _cam == null and mundo != null:
		_cam = mundo.get("_camara") as Camera3D
	if _cam == null:
		_cam = get_viewport().get_camera_3d()
	if mundo != null:
		_env = mundo.get("_env") as Environment
		_sol = mundo.get("_sol") as DirectionalLight3D
		_tam_mundo0 = mundo.get("_tam_camara")
	if _cam != null:
		_tam0 = _cam.size
		_h0 = _cam.h_offset
		_v0 = _cam.v_offset
	if not sello.is_empty() and _cam != null and _cam.environment != null:
		_env = _cam.environment                       # un interior (la torre) lleva su ambiente en la cámara: es ese el que se oscurece
	if _env != null:
		_amb0 = _env.ambient_light_energy
	if _sol != null:
		_sol0 = _sol.light_energy

func _crear_visuales() -> void:
	_visuales = Node3D.new()
	_visuales.name = "CeremoniaVisual"
	add_child(_visuales)
	_origen = cofre.global_position + Vector3.UP * 0.7
	if ctrl != null:
		var caja: AABB = ctrl._caja()
		_origen = ctrl.to_global(Vector3(caja.get_center().x, caja.end.y, caja.get_center().z))
	_alto = _origen + Vector3.UP * 1.0
	_abanico = CofreCeremoniaVfx3D.abanico(_color)
	_visuales.add_child(_abanico)
	_abanico.global_position = _origen
	if _cam != null:
		_abanico.global_basis = _cam.global_basis
	_abanico.visible = false
	_onda = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.94
	toro.outer_radius = 1.0
	_onda.mesh = toro
	var onda_mat := StandardMaterial3D.new()
	onda_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	onda_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	onda_mat.albedo_color = _color
	_onda.material_override = onda_mat
	_visuales.add_child(_onda)
	_onda.global_position = cofre.global_position + Vector3.UP * 0.035
	_onda.visible = false
	for i in 10:
		var trazo := MeshInstance3D.new()
		var punto := SphereMesh.new()
		punto.radius = 0.018
		punto.height = 0.036
		trazo.mesh = punto
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.albedo_color = _color
		trazo.material_override = tinta
		_visuales.add_child(trazo)
		trazo.visible = false
		_estela.append(trazo)
	_runa = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.70, 0.70)
	_runa.mesh = q
	if _tex == null:
		var moneda := CylinderMesh.new()
		moneda.top_radius = 0.20
		moneda.bottom_radius = 0.20
		moneda.height = 0.06
		moneda.radial_segments = 24
		_runa.mesh = moneda
		if objeto_presentado != "oro":
			var objeto := SphereMesh.new()
			objeto.radius = 0.22
			objeto.height = 0.44
			_runa.mesh = objeto
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = (Color(0.95, 0.65, 0.10) if _tex == null else Color.WHITE) if glifo.is_empty() and sello.is_empty() else _color          # (el engarce trae sus colores: blanco)
	if _tex == null and glifo.is_empty() and objeto_presentado != "oro":
		mat.albedo_color = Objetos.DATOS.get(objeto_presentado, {}).get("color", _color)
	mat.albedo_texture = _tex
	mat.emission_enabled = true
	mat.emission = _color
	mat.emission_energy_multiplier = 0.5
	if _tex != null:
		mat.emission_texture = _tex
	_runa.material_override = mat
	_visuales.add_child(_runa)
	_runa.visible = false
	_aro = CofreCeremoniaVfx3D.aro(_color)
	_visuales.add_child(_aro)
	_aro.visible = false
	_nombre = Label3D.new()
	_nombre.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nombre.font_size = 32
	_nombre.pixel_size = 0.006
	_nombre.modulate = _color
	_nombre.text = Sigils.nombre_visible(glifo) if not glifo.is_empty() else ("Sello del " + sello if not sello.is_empty() else Objetos.nombre(objeto_presentado))
	_visuales.add_child(_nombre)
	_nombre.global_position = _alto + Vector3.UP * 0.55
	_nombre.visible = false
	if _con_libro():
		_libro = GrimorioArticulado3D.new()                # 9/12: el grimorio del cinto, que se abre (antes, el libro de cajas)
		_visuales.add_child(_libro)
		_libro.preparar(nivel_libro if nivel_libro > 0 else Equipo3D.nivel_grimorio)
		var base: Vector3 = _mid_final if _jugador != null else (_pj.global_position if _pj != null else cofre.global_position + Vector3(0, 0, 1.0))
		_libro.global_position = base + Vector3(0, LIBRO_ALTO, 0)          # 7/12: antes 1,5 (el libro es ahora ESCALA_LIBRO veces mayor)
		if _cam != null:
			_libro.global_position += _cam.global_basis.x * 0.3
		# La página mira hacia la cámara conservando profundidad y las dos tapas visibles.
		if _cam != null:
			_libro.global_basis = _cam.global_basis * Basis(Vector3.RIGHT, PI * 0.33)
		_libro_pos = _libro.global_position
		_libro.visible = false

## ¿Sale el grimorio? El glifo se escribe en él; el engarce encaja en él.
func _con_libro() -> bool:
	return not glifo.is_empty() or not sello.is_empty() or hueco > 0


## Duración del travelling: con la anticipación B2 (flujo del cofre legendario) lleva RITMO; el resto de ceremonias, la de siempre.
func _trav() -> float:
	return T_TRAVELLING * (RITMO if _anticipa else 1.0)

func _evento(id: String, cuando: float) -> bool:
	if t < cuando or _eventos.has(id):
		return false
	_eventos[id] = true
	return true

func _process(delta: float) -> void:
	if not activa or esperando_input:
		return
	if not is_instance_valid(cofre):
		cancelar()
		return
	if is_instance_valid(_vuelo_gema) and not _vuelo_terminado:
		_vuelo_terminado = _vuelo_gema.avanzar(delta)
		return
	var tiempo_anterior: float = t
	t += delta
	if is_instance_valid(_jugador):
		_jugador.global_position = _acercar_de.lerp(_acercar_a, smoothstep(0, T_ACERCAR_FRENTE if _anticipa else 0.35, t))
		if _anticipa and t >= T_ESTALLIDO:
			_jugador.global_position = _posicion_empujada()
			# 7/12 (arco medido ~0,2 m de 0,35): Jugador3D copia su posición al modelo ANTES que esta ceremonia (process_priority 1000) y su _vertical la va bajando
			# con gravedad; se veía el arco del fotograma anterior ya recortado. El modelo visible se coloca aquí también, así el arco que se ve es EMPUJE_ALTURA entero.
			if is_instance_valid(_pj) and not _jugador.is_ancestor_of(_pj):
				_pj.global_position = _jugador.global_position
	_mirar_cofre()
	if _anticipa:
		_actualizar_anticipacion()
	var legendario: bool = _con_libro()
	var fin: float = T_FIN if legendario else 2.2
	var tapa: float = 0.8 if legendario else 0.35
	var sale: float = 1.75 if legendario else 1.3
	if _anticipa:
		tapa = T_ESTALLIDO                              # la tapa gira YA en el estallido (sin los 0,4 s de anticipación de Cofre3D)
		sale = T_ESTALLIDO + T_RUNA_TRAS_TAPA           # la runa sale con el margen de siempre tras la tapa; el resto de la ceremonia se desplaza con `retraso`
	if usar_mixamo:
		fin = maxf(fin, duracion_mixamo + 0.25)
		tapa = maxf(contacto_mixamo - Cofre3D.T_ANTICIPA, 0.0)
		sale = maxf(sale, contacto_mixamo + 0.55)
	var retraso: float = maxf(sale - (1.75 if legendario else 1.3), 0)
	var abre_libro: float = _t_continuar if _continuado else INF
	var vuelo: float = 3.05 + retraso + _trav() - 0.65
	var inscribe: float = 3.8 + retraso + _trav() - 0.65
	var confirma: float = 4.5 + retraso + _trav() - 0.65 if legendario else (sale+0.4 if gema>=0 else 1.9)
	fin = maxf(fin, confirma + 0.65 if legendario else fin)
	if _continuado:
		fin = maxf(fin, _t_continuar + 0.65)
	var presentacion_en: float = sale + _trav()
	var escribe_fin: float = 0.0
	if _pausa_fin:
		abre_libro = sale + _trav()
		vuelo = abre_libro + T_LIBRO_ABRE
		inscribe = vuelo + T_VUELO_RUNA
		escribe_fin = inscribe + T_ESCRITURA
		if hueco > 0:                                   # primero se dibuja el hueco; después vuela el engarce y encaja
			vuelo += T_DIBUJA_HUECO
			inscribe = vuelo + T_VUELO_RUNA
			escribe_fin = inscribe
		confirma = escribe_fin
		presentacion_en = escribe_fin + T_DESTELLO
		fin = (_t_continuar if _continuado else presentacion_en) + T_REGRESO
		if dibujo == "" and t >= inscribe and _puede_dibujar():
			_empezar_dibujo()
		if dibujo == "dibujando":
			t = inscribe                                 # el reloj de la ceremonia espera; `escritura` la lleva ella
			_paso_dibujo(delta)
			if dibujo == "suyo":
				t = escribe_fin
			elif dibujo == "sola":
				t = inscribe + escritura * T_ESCRITURA       # sigue por donde iba
		elif dibujo != "":
			_acerca = 1.0 - smoothstep(escribe_fin, presentacion_en, t)
	if not _continuado and t >= presentacion_en:
		t = maxf(tiempo_anterior, presentacion_en)
	_actualizar_travelling(sale, fin)
	if _evento("tapa", tapa):
		if _anticipa:
			_cortar_temblor()
			_quitar_brillo()
			_estallido()
			if empuje_dist > 0.05 and is_instance_valid(_pj) and _pj.duracion(EMPUJE_ANIM) > 0.0:
				_pj.animacion_actual = ""
				_pj.jugar(EMPUJE_ANIM, true)            # solo el clip de retroceso: ni daño, ni invulnerabilidad, ni estado de combate
		if ctrl != null:
			ctrl.abrir(_anticipa)
			if _anticipa:
				_sostener_tapa_estallido()           # la tapa sale de APERTURA_GRADOS, no de cerrada
		fase = "apertura"
	if gema>=0 and not efectos_reducidos and is_instance_valid(_pj) and is_instance_valid(_cam) and _evento("gema",sale):
		_vuelo_gema = preload("res://objetos/vuelo_gema_3d.gd").new()
		_visuales.add_child(_vuelo_gema)
		if _vuelo_gema.iniciar(_pj,_cam,_origen,gema):
			fase = "engarce"
			_pj.animacion_actual = ""
			_pj.jugar("idle")
			return
		_vuelo_gema.queue_free()
		_vuelo_gema = null
	if _evento("sale", sale):
		_runa.visible = true
		_abanico.visible = not efectos_reducidos
		Sfx.play(cofre, "logro_acierto" if legendario else "logro_brillo")
		fase = "runa" if legendario else "recompensa"
		if _pj != null and not usar_mixamo:
			_pj.animacion_actual = ""
			_pj.jugar("idle")
	if _libro != null:
		_libro.visible = (_continuado or _pausa_fin) and t >= abre_libro
		var abre: float = smoothstep(abre_libro, vuelo if hueco == 0 else abre_libro + T_LIBRO_ABRE, t) if (_continuado or _pausa_fin) else 0.0
		var cierra: float = 1.0 - smoothstep(fin - 0.4, fin, t) if _continuado else 1.0
		_libro.poner_apertura(abre * cierra)
		var recogida: float = smoothstep(fin - 0.4, fin, t) if _continuado else 0.0
		var cinto: Vector3 = _pj.punto_ceremonia_libro() if _pj != null else _libro_pos - Vector3.UP * 0.6
		_libro.global_position = _libro_pos.lerp(cinto, recogida)
		_libro.scale = Vector3.ONE * lerpf(ESCALA_LIBRO, 0.25, recogida)          # 7/12: ESCALA_LIBRO (antes 1,0), para que la runa escrita se lea
		if _evento("libro", abre_libro):
			Sfx.play(cofre, "libro_abre")
		if hueco > 0:
			_dibujar_hueco(abre_libro + T_LIBRO_ABRE, escribe_fin)
		elif not sello.is_empty():
			_libro.lamina("circulo_sello", HuecoGrimorio.circulo_sello(), Vector2(0.5, 0.5), 1.0, 1.0)
		if _evento("vuelo", vuelo):
			fase = "vuelo"
		if t >= vuelo:
			var k: float = smoothstep(vuelo, inscribe, t)
			var destino: Vector3 = _libro.pagina.global_position if hueco == 0 else _libro.punto(HuecoGrimorio.centro(hueco))
			_runa.global_position = _alto.lerp(destino, k) + Vector3.UP * sin(k * PI) * 0.3
			var q0: Quaternion = _cam.global_basis.get_rotation_quaternion() if _cam != null else Quaternion.IDENTITY
			var q1: Quaternion = (_libro.pagina.global_basis * Basis(Vector3.RIGHT, -PI / 2)).get_rotation_quaternion()
			_runa.global_basis = Basis(q0.slerp(q1, k)).scaled(Vector3.ONE * lerpf(1.0, _escala_final(), k))      # 7/12: llega del tamaño de la runa escrita (libro y caja mayores)
			for i in _estela.size():
				var h: float = k - (i + 1) * 0.035
				_estela[i].visible = h > 0 and t < inscribe and not efectos_reducidos
				_estela[i].global_position = _alto.lerp(destino, maxf(h, 0)) + Vector3.UP * sin(maxf(h, 0) * PI) * 0.3
				_estela[i].scale = Vector3.ONE * (1.0 - i / 12.0)
			if t >= inscribe and hueco > 0:
				fase = "regreso" if _continuado else "inscripcion"
				_runa.visible = false                      # ya está en la página (`_dibujar_hueco`)
			elif t >= inscribe:
				fase = "regreso" if (_pausa_fin and _continuado) else "inscripcion"
				var tinta_v: float = smoothstep(inscribe, inscribe + 0.18, t)
				if _pausa_fin and not (dibujo in ["dibujando", "suyo"]):
					escritura = clampf((t - inscribe) / T_ESCRITURA, 0.0, 1.0)
				if dibujo in ["dibujando", "suyo"]:
					# la tinta es la suya y se queda: no se funde con el glifo de imprenta
					if dibujo == "dibujando":
						fase = "dibujo"
					tinta_v = 0.0
					_runa.visible = false
					_escribir_en_pagina(_mios, 1.0, false)
					_libro.puntear(_guia, 1.0 if dibujo == "dibujando" else 1.0 - smoothstep(escribe_fin, escribe_fin + T_DESTELLO, t))
					if dibujo == "dibujando":
						_libro.marcar(_punto_guia(_trazo_i, _trazo_s), _color, 1.15 + 0.35 * sin(_t_dibujo * 6.0))
					elif not efectos_reducidos:
						_libro.destello(clampf((t - escribe_fin) / T_DESTELLO, 0.0, 1.0), _color)
				elif _pausa_fin and not _guia.is_empty():
					# escritura trazo a trazo: la tinta sigue el orden del trazo; al acabar se funde con el glifo pintado durante el destello
					tinta_v = smoothstep(escribe_fin, escribe_fin + T_DESTELLO, t)
					_runa.visible = false
					_escribir_en_pagina(_guia, escritura, not efectos_reducidos)
					if tinta_v >= 1.0 and sello.is_empty():           # el sello no tiene runa pintada en la que fundirse: se queda la tinta
						_libro.borrar_escritura()
					if not efectos_reducidos:
						_libro.destello(clampf((t - escribe_fin) / T_DESTELLO, 0.0, 1.0) if t >= escribe_fin else 0.0, _color)
				else:
					_runa.visible = tinta_v < 1.0
					(_runa.material_override as StandardMaterial3D).albedo_color.a = 1.0 - tinta_v
				if sello.is_empty():
					_libro.inscribir(_tex, tinta_v)
				_nombre.global_position = _libro.global_position + Vector3.UP * 0.65
		if _evento("inscribir", inscribe):
			Sfx.play(cofre, "pulso_resonante")
		if _continuado and _evento("cierra", fin - 0.4):
			Sfx.play(cofre, "libro_cierra")
	if t < vuelo or not legendario:
		_runa.global_position = _origen.lerp(_alto, smoothstep(sale, sale + 0.4, t))
		if _cam != null:
			_runa.global_basis = _cam.global_basis * Basis(Vector3.FORWARD, sin(t * 2) * 0.10)
			if _tex == null and objeto_presentado == "oro":
				_runa.rotate_object_local(Vector3.RIGHT, PI / 2)
	_aro.visible = legendario and t >= sale and t < vuelo and not efectos_reducidos
	_aro.global_position = _runa.global_position - (_cam.global_basis.z * 0.03 if _cam != null else Vector3.ZERO)
	if _cam != null:
		_aro.global_basis = _cam.global_basis * Basis(Vector3.FORWARD, t * 0.15)
	_aro.scale = Vector3.ONE * smoothstep(sale, sale + 0.45, t)
	(_aro.material_override as ShaderMaterial).set_shader_parameter("progreso", smoothstep(sale, sale + 0.6, t))
	var onda_t: float = clampf((t - tapa - (0.0 if _anticipa else Cofre3D.T_ANTICIPA)) / 0.85, 0, 1)
	_onda.visible = legendario and onda_t > 0 and onda_t < 1 and not efectos_reducidos
	_onda.scale = Vector3.ONE * lerpf(0.25, 2.1, onda_t)
	(_onda.material_override as StandardMaterial3D).albedo_color.a = (1.0 - onda_t) * 0.35
	_abanico.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(sale, sale + 0.8, t))
	_nombre.visible = t >= (inscribe if legendario else sale) and not _pausa_fin
	var entrada: float = smoothstep(0, 0.55, t)
	var salida: float = 1.0 - smoothstep(fin - 0.65, fin, t) if _continuado else 1.0
	var cine: float = entrada * salida if not efectos_reducidos else 0.0
	luz_baja = lerpf(1.0, LUZ_ZONA_FRACCION, cine)
	if _anticipa:
		# a oscuras de golpe (0 → T_HUNDE), así hasta el estallido; luego vuelve a la penumbra de siempre
		var fraccion: float = lerpf(1.0, LUZ_ANTICIPACION, smoothstep(0.0, T_HUNDE, t))
		if t > T_ESTALLIDO:
			fraccion = lerpf(LUZ_ANTICIPACION, LUZ_ZONA_FRACCION, smoothstep(T_ESTALLIDO, T_ESTALLIDO + T_LUZ_VUELTA, t))
		luz_baja = lerpf(1.0, fraccion, salida)
		# 7/12: la penumbra también apaga las luces de la sala (el receptor de al lado dejaba un charco amarillo en pleno temblor); vuelven con el estallido.
		var penumbra: float = smoothstep(0.0, T_HUNDE, t)
		if t > T_ESTALLIDO:
			penumbra *= 1.0 - smoothstep(T_ESTALLIDO, T_ESTALLIDO + T_LUZ_VUELTA, t)
		_atenuar_luces(lerpf(1.0, LUCES_PENUMBRA, penumbra * salida))
	if _sol != null:
		_sol.light_energy = _sol0 * luz_baja
	if _env != null:
		_env.ambient_light_energy = _amb0 * luz_baja
	if _evento("confirmar", confirma):
		_confirmar()
	if not _continuado and t >= presentacion_en:
		_esperar_confirmacion()
	elif saltada or (_continuado and t >= fin):
		_finalizar()

## ---- Anticipación B2 ----

## El lado del cierre del cofre: el que mira a la cámara de juego (horizontal).
func _frente_cofre() -> Vector3:
	var f: Vector3 = _cam.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.BACK


func _preparar_anticipacion() -> void:
	_vis = ctrl.get("_raiz") as Node3D
	if _vis == null:
		_vis = cofre
	_vis_t0 = _vis.transform
	_tapa_nodo = ctrl.get("_tapa") as Node3D
	if _tapa_nodo != null:
		_tapa_q0 = ctrl.get("_q_reposo")
		_tapa_eje = (ctrl.get("_giro_abrir") as Quaternion).get_axis()
	_columna = cofre.get("columna") as Node3D if "columna" in cofre else null
	if BrilloTapa3D.BRILLO_TAPA_LEGENDARIO and _tapa_nodo != null and (_columna == null or _columna is BrilloTapa3D):
		if _columna != null:
			_columna.visible = false                  # el brillo de reposo se va apagando solo (CofrePuzle); la ceremonia lleva el suyo
		_columna = null
		_brillo = BrilloTapa3D.crear(ctrl, _color)
	var lat: Vector3 = _cam.global_basis.x
	lat.y = 0.0
	_lateral = lat.normalized() if lat.length_squared() > 0.0001 else Vector3.RIGHT
	_eje_giro = _frente_cofre()


## Cada fotograma: hundimiento, quietud, temblor con destellos y corte. El estallido lo dispara el evento de la tapa.
func _actualizar_anticipacion() -> void:
	if not is_instance_valid(_columna):
		_columna = null
	if t < T_HUNDE:
		fase_anticipacion = "hunde"
	elif t < T_QUIETO_FIN:
		fase_anticipacion = "quieto"
	elif t < T_TEMBLOR_FIN:
		fase_anticipacion = "tiembla"
	elif t < T_TEMBLOR_FIN + T_APERTURA_LENTA:
		fase_anticipacion = "abre_lenta"
	elif t < T_ESTALLIDO:
		fase_anticipacion = "corte"
	else:
		fase_anticipacion = "estallido"
	if _columna != null and t <= T_HUNDE + 0.05:
		var k: float = smoothstep(0.0, T_HUNDE, t)
		_columna.scale = Vector3(1.0, maxf(1.0 - k, 0.001), 1.0)            # baja desde arriba hasta desaparecer en el cofre
		var halo := _columna.get_node_or_null("halo") as Node3D
		if halo != null:
			halo.scale = Vector3.ONE * maxf(1.0 - k, 0.001)
		var luz := _columna.get_node_or_null("luz") as OmniLight3D
		if luz != null:
			luz.light_energy = minf(luz.light_energy, VfxCalidad3D.LUZ_ENERGIA * (1.0 - k))
		if k >= 1.0:
			_columna.visible = false
	if _brillo != null:
		if not is_instance_valid(_brillo):
			_brillo = null
		elif t < T_HUNDE:
			var kb: float = t / T_HUNDE                # sube un instante y se apaga hacia dentro
			_brillo.nivel = lerpf(1.0, BRILLO_HUNDE_PICO, kb / 0.35) if kb < 0.35 else BRILLO_HUNDE_PICO * (1.0 - smoothstep(0.35, 1.0, kb))
		elif t < T_QUIETO_FIN or t >= T_TEMBLOR_FIN:
			_brillo.nivel = 0.0
	if _destello == null and is_instance_valid(_visuales):
		_destello = OmniLight3D.new()
		_destello.light_color = _color
		_destello.light_energy = 0.0
		_destello.omni_range = DESTELLO_ALCANCE
		_destello.shadow_enabled = false
		_visuales.add_child(_destello)
		_destello.global_position = _origen - Vector3.UP * 0.2
		_resplandor = OmniLight3D.new()
		_resplandor.light_color = _color
		_resplandor.light_energy = 0.0
		_resplandor.omni_range = DESTELLO_ALCANCE
		_resplandor.shadow_enabled = false
		_visuales.add_child(_resplandor)
		_resplandor.global_position = _origen
	if t >= T_TEMBLOR_FIN and _evento("corte", T_TEMBLOR_FIN):
		_cortar_temblor()                              # corte: el cofre exactamente en su transform, inmóvil y oscuro
	if t >= T_QUIETO_FIN and t < T_TEMBLOR_FIN and is_instance_valid(_vis):
		var tau: float = t - T_QUIETO_FIN
		var dur: float = T_TEMBLOR_FIN - T_QUIETO_FIN
		var fase_hz: float = TEMBLOR_HZ_INI * tau + 0.5 * (TEMBLOR_HZ_FIN - TEMBLOR_HZ_INI) / dur * tau * tau       # ciclos acumulados: la frecuencia sube, la amplitud no
		var frac: float = fposmod(fase_hz, 1.0)
		var s: float = sin(TAU * fase_hz)
		var golpe: float = 0.0                                                   # 0..1 en el tramo final de cada sacudida: la tapa ya se ha cerrado de golpe
		if frac >= TEMBLOR_ABIERTA:
			golpe = (frac - TEMBLOR_ABIERTA) / (1.0 - TEMBLOR_ABIERTA)
		var padre := _vis.get_parent() as Node3D
		var inv: Basis = padre.global_basis.inverse() if padre != null else Basis.IDENTITY
		var eje_local: Vector3 = (inv * _eje_giro).normalized()
		var giro := Basis(eje_local, deg_to_rad(TEMBLOR_GIRO_GRADOS) * sin(TAU * fase_hz + 1.3))
		var salto: Vector3 = inv * Vector3.UP * (TEMBLOR_SALTO * sin(PI * golpe))
		_vis.transform = Transform3D(giro * _vis_t0.basis, _vis_t0.origin + inv * _lateral * (TEMBLOR_LATERAL * s) + salto)
		if _tapa_nodo != null:
			var rendija: float = pow(frac / TEMBLOR_ABIERTA, 0.6) if frac < TEMBLOR_ABIERTA else 0.0          # se va levantando y se cierra de golpe
			_tapa_nodo.quaternion = Quaternion(_tapa_eje, deg_to_rad(RENDIJA_GRADOS) * rendija) * _tapa_q0
		if _destello != null:
			_destello.light_energy = DESTELLO_ENERGIA * pow(maxf(1.0 - absf(frac - TEMBLOR_ABIERTA) / 0.2, 0.0), 2.0)     # el destello brota por la juntura al cerrarse
		if _brillo != null:
			_brillo.nivel = BRILLO_TEMBLOR + BRILLO_SACUDIDA * pow(maxf(1.0 - absf(frac - TEMBLOR_ABIERTA) / 0.2, 0.0), 2.0)       # el destello sale por el contorno de la tapa
		if _resplandor != null:
			_resplandor.light_energy = 0.0 if _brillo != null else RESPLANDOR_ENERGIA
		var ciclo: int = int(floor(fase_hz))
		if frac >= TEMBLOR_ABIERTA and ciclo != _polvo_ciclo:
			_polvo_ciclo = ciclo
			if POLVO_MOTAS > 0 and not efectos_reducidos and is_instance_valid(cofre):
				VfxCalidad3D.motas(cofre, _origen, _color, POLVO_MOTAS, 0.5, 0.05, 1.1, 0.4)
	_apertura_lenta()
	_sostener_tapa_estallido()


## Apertura lenta (9.º encargo): entre el fin del temblor y el estallido el cofre queda quieto de golpe y la tapa sube despacio y con esfuerzo de RENDIJA_GRADOS a APERTURA_GRADOS
## (arranca lenta), con el resplandor interior y el brillo de la tapa creciendo con el ángulo y, en los últimos APERTURA_TEMBLOR_T s, un temblorcillo mínimo.
func _apertura_lenta() -> void:
	if t < T_TEMBLOR_FIN or t >= T_ESTALLIDO or not is_instance_valid(_tapa_nodo) or ctrl == null or ctrl.estado_nombre() != &"cerrado":
		return
	var a: float = clampf((t - T_TEMBLOR_FIN) / T_APERTURA_LENTA, 0.0, 1.0)
	var grados: float = lerpf(RENDIJA_GRADOS, APERTURA_GRADOS, pow(a, 2.2))        # easing lento al principio
	_tapa_nodo.quaternion = Quaternion(_tapa_eje, deg_to_rad(grados)) * _tapa_q0
	if is_instance_valid(_resplandor):
		_resplandor.light_energy = APERTURA_LUZ * pow(a, 1.6)
	if is_instance_valid(_brillo):
		_brillo.nivel = lerpf(BRILLO_TEMBLOR, BRILLO_TEMBLOR + BRILLO_SACUDIDA, a)
	var tr: float = t - (T_TEMBLOR_FIN + T_APERTURA_LENTA - APERTURA_TEMBLOR_T)
	if is_instance_valid(_vis):
		if tr > 0.0 and a < 1.0:
			var fase_hz: float = TEMBLOR_HZ_FIN * tr
			var padre := _vis.get_parent() as Node3D
			var inv: Basis = padre.global_basis.inverse() if padre != null else Basis.IDENTITY
			var eje_local: Vector3 = (inv * _eje_giro).normalized()
			var giro := Basis(eje_local, deg_to_rad(TEMBLOR_GIRO_GRADOS) * APERTURA_TEMBLOR_FRACCION * sin(TAU * fase_hz + 1.3))
			var salto: Vector3 = inv * Vector3.UP * (TEMBLOR_SALTO * APERTURA_TEMBLOR_FRACCION * maxf(sin(TAU * fase_hz), 0.0))
			_vis.transform = Transform3D(giro * _vis_t0.basis, _vis_t0.origin + inv * _lateral * (TEMBLOR_LATERAL * APERTURA_TEMBLOR_FRACCION * sin(TAU * fase_hz)) + salto)
		else:
			_vis.transform = _vis_t0


## Justo tras el estallido el clip de apertura arranca de la tapa cerrada: se sostiene a APERTURA_GRADOS hasta que el clip la pasa, para que no caiga a 0º y vuelva a subir.
func _sostener_tapa_estallido() -> void:
	if t < T_ESTALLIDO or t > T_ESTALLIDO + 0.6 or not is_instance_valid(_tapa_nodo) or ctrl == null or ctrl.estado_nombre() == &"cerrado":
		return
	var ang: float = (_tapa_nodo.quaternion * _tapa_q0.inverse()).get_angle()
	if ang > PI:
		ang = TAU - ang
	if ang < deg_to_rad(APERTURA_GRADOS) - 0.01 and ctrl.estado_nombre() == &"abriendo":
		_tapa_nodo.quaternion = Quaternion(_tapa_eje, deg_to_rad(APERTURA_GRADOS)) * _tapa_q0

## Corte: el cofre exactamente en su transform y su tapa en reposo; sin destello. Idempotente (también lo usan saltar y cancelar).
func _cortar_temblor() -> void:
	if is_instance_valid(_vis):
		_vis.transform = _vis_t0
	if is_instance_valid(_tapa_nodo) and ctrl != null and ctrl.estado_nombre() == &"cerrado":
		_tapa_nodo.quaternion = _tapa_q0
	if is_instance_valid(_destello):
		_destello.light_energy = 0.0
	if is_instance_valid(_resplandor):
		_resplandor.light_energy = 0.0
	if is_instance_valid(_brillo):
		_brillo.nivel = 0.0


## Quita la tira de la anticipación (al abrirse, al terminar o al salir del árbol): tras abrirse no hay brillo.
func _quitar_brillo() -> void:
	if is_instance_valid(_brillo):
		_brillo.queue_free()
	_brillo = null


## 7/12: lo que alumbra la sala a menos de LUCES_RADIO m del cofre: las luces (omni y focos; el sol ya lo lleva `luz_baja`) y el brillo de las piezas del pulso
## (receptor, prisma, cristal): su emisión y su mancha de luz en el suelo (`BrilloPulso3D`, aditiva: el suelo de la cueva casi no responde a las luces, y era esa
## mancha amarilla del receptor la que no dejaba la sala a oscuras). Fuera quedan el propio cofre (brillo, columna, estallido: los gobierna la ceremonia), la
## ceremonia y Mid. Cada entrada: [luz o material, parámetro ("" = light_energy), energía base, última escrita].
func _buscar_luces() -> void:
	_luces.clear()
	if not is_inside_tree() or not is_instance_valid(cofre):
		return
	var centro: Vector3 = cofre.global_position
	var vistos: Dictionary = {}
	for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		var v := n as Node3D
		if not v.is_inside_tree() or v.global_position.distance_to(centro) > LUCES_RADIO:
			continue
		if cofre.is_ancestor_of(v) or is_ancestor_of(v):
			continue
		if (is_instance_valid(_jugador) and _jugador.is_ancestor_of(v)) or (is_instance_valid(_pj) and _pj.is_ancestor_of(v)):
			continue
		if v is Light3D:
			var l := v as Light3D
			if not l is DirectionalLight3D and l.light_energy > 0.0:
				_luces.append([l, "", l.light_energy, l.light_energy])
		elif v is MeshInstance3D:
			var mi := v as MeshInstance3D
			var mats: Array = [mi.material_override]
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					mats.append(mi.get_surface_override_material(s))
			for m in mats:
				var sm := m as ShaderMaterial
				if sm == null or sm.shader == null:
					continue
				var params: Array = []
				if sm.shader.code == BrilloPulso3D.CODIGO_SUELO:
					params = ["energia"]
				elif sm.shader.code == BrilloPulso3D.CODIGO:
					params = ["energia", "energia_reposo"]
				for p: String in params:
					var valor: Variant = sm.get_shader_parameter(p)
					var clave: String = "%d:%s" % [sm.get_instance_id(), p]
					if valor == null or vistos.has(clave):            # un material compartido por varias mallas se atenúa una sola vez
						continue
					vistos[clave] = true
					_luces.append([sm, p, float(valor), float(valor)])


## Pone lo que alumbra la sala a `f` de su energía. Si su dueño la ha cambiado entretanto (una luz que late, el destello del receptor), se toma la nueva como base.
func _atenuar_luces(f: float) -> void:
	for e: Array in _luces:
		if not is_instance_valid(e[0]):
			continue
		var param: String = e[1]
		var actual: float = (e[0] as Light3D).light_energy if param == "" else float((e[0] as ShaderMaterial).get_shader_parameter(param))
		if not is_equal_approx(actual, float(e[3])):
			e[2] = actual
		var nueva: float = float(e[2]) * f
		if param == "":
			(e[0] as Light3D).light_energy = nueva
		else:
			(e[0] as ShaderMaterial).set_shader_parameter(param, nueva)
		e[3] = nueva


## Empujón: dónde acaba Mid (cofre → Mid, EMPUJE_DIST m) comprobando obstáculos y suelo; si no cabe se acorta hasta donde quepa (0 = no se mueve).
func _calcular_empuje() -> void:
	_empuje_dir = _acercar_a - cofre.global_position
	_empuje_dir.y = 0.0
	_empuje_dir = _empuje_dir.normalized() if _empuje_dir.length_squared() > 0.0001 else _frente_cofre()
	var dist: float = EMPUJE_DIST
	var desde: Vector3 = _acercar_a + Vector3.UP * 0.4
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + _empuje_dir * (EMPUJE_DIST + EMPUJE_MARGEN))
	if _jugador is CollisionObject3D:
		consulta.exclude = [(_jugador as CollisionObject3D).get_rid()]
	var choque: Dictionary = cofre.get_world_3d().direct_space_state.intersect_ray(consulta)
	if not choque.is_empty():
		dist = minf(dist, maxf((choque["position"] as Vector3).distance_to(desde) - EMPUJE_MARGEN, 0.0))
	var k: int = 1
	while float(k) * EMPUJE_PASO <= dist + 0.0001:       # el suelo debe existir en TODO el recorrido (sin vacío, agua ni pared)
		if not _suelo_ok(_acercar_a + _empuje_dir * (float(k) * EMPUJE_PASO)):
			dist = float(k - 1) * EMPUJE_PASO
			break
		k += 1
	empuje_dist = maxf(dist, 0.0)
	_mid_final = _acercar_a + _empuje_dir * empuje_dist


func _suelo_ok(p: Vector3) -> bool:
	if Terreno3D.hay_mundo():
		var c: Vector2i = Terreno3D.celda_de(p)
		var propia: bool = c == Terreno3D.celda_de(_acercar_a) or c == Terreno3D.celda_de(cofre.global_position)       # la celda del cofre (que ocupa) y la de partida de Mid cuentan como libres
		return not Terreno3D.es_vacio(c) and not Terreno3D.es_agua(c) and (propia or not Terreno3D.bloqueada(c)) and absf(Terreno3D.y_pies(c) - _acercar_a.y) < 0.35
	var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.6)
	if _jugador is CollisionObject3D:
		rayo.exclude = [(_jugador as CollisionObject3D).get_rid()]
	var suelo: Dictionary = cofre.get_world_3d().direct_space_state.intersect_ray(rayo)
	return not suelo.is_empty() and absf((suelo["position"] as Vector3).y - _acercar_a.y) < 0.35


## Dónde está Mid durante el empujón (t >= T_ESTALLIDO): sale despedida por el arco, frenando, hasta `_mid_final`.
func _posicion_empujada() -> Vector3:
	var k: float = clampf((t - T_ESTALLIDO) / EMPUJE_T, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - k, 3.0)                       # frena al final
	return _acercar_a + _empuje_dir * (empuje_dist * e) + Vector3.UP * (EMPUJE_ALTURA * sin(PI * k) if empuje_dist > 0.05 else 0.0)

## Estallido: la luz dorada sale de golpe, más ancha y fuerte que la columna de reposo, y se apaga en T_APAGAR (la columna de reposo no vuelve: CofrePuzle ya la dio por apagada).
func _estallido() -> void:
	if not is_instance_valid(cofre) or not (cofre is Node3D):
		return
	var col: Node3D = VfxCalidad3D.columna_luz(cofre, _color)
	var haz := col.get_node_or_null("haz") as MeshInstance3D
	if haz != null:
		haz.scale = Vector3(ESTALLIDO_ANCHO, 1.0, ESTALLIDO_ANCHO)
		(haz.material_override as ShaderMaterial).set_shader_parameter("energia", VfxCalidad3D.ENERGIA_COLUMNA * ESTALLIDO_FUERZA)
	var luz := col.get_node_or_null("luz") as OmniLight3D
	if luz != null:
		luz.light_energy = ESTALLIDO_LUZ
		luz.omni_range = ESTALLIDO_ALCANCE
	VfxCalidad3D.apagar(col)


## 26/12: lo que se ve en la página con `hueco`: el círculo con los huecos de antes, el trazo del nuevo (de `desde` a T_DIBUJA_HUECO después) y, al encajar el engarce
## (`encaja`), su destello.
func _dibujar_hueco(desde: float, encaja: float) -> void:
	_libro.lamina("circulo", HuecoGrimorio.circulo(hueco - 1), Vector2(0.5, 0.5), 1.0, 1.0)
	if t < desde:
		return
	if _evento("traza_hueco", desde):
		fase = "escritura"
		Sfx.play(cofre, "pulso_resonante")
	escritura = clampf((t - desde) / T_DIBUJA_HUECO, 0.0, 1.0)
	if t < encaja:
		_libro.escribir(_guia, escritura, _color, not efectos_reducidos, LibroCeremonia3D.ESCRITURA_GROSOR * 0.4)
		return
	_libro.borrar_escritura()
	_libro.lamina("engarce", HuecoGrimorio.engarce(), HuecoGrimorio.centro(hueco), HuecoGrimorio.R_HUECO * 2.0, 1.0)
	if not efectos_reducidos:
		# un halo redondo sobre el hueco (el `destello` de las runas es un cuadro del tamaño de la página: aquí se saldría del libro)
		_libro.lamina("halo", HuecoGrimorio.halo(), HuecoGrimorio.centro(hueco), HuecoGrimorio.R_HALO * 2.0, 1.0 - clampf((t - encaja) / T_DESTELLO, 0.0, 1.0))


## Con qué escala llega a la página lo que ha salido del cofre: la de la runa escrita (7/12) o la del hueco en el que encaja el engarce.
func _escala_final() -> float:
	if hueco > 0:
		return HuecoGrimorio.R_HUECO * 2.0 * LibroCeremonia3D.ESCRITURA_LADO * ESCALA_LIBRO / 0.70          # 0,70 = lo que mide `_runa`
	return 0.45 * ESCALA_LIBRO * LibroCeremonia3D.ESCRITURA_LADO / 0.26


## La tinta de la página: la de siempre para los glifos; el sello, con su color y algo más fina (es más pequeño).
func _escribir_en_pagina(trazos: Array, progreso: float, con_punta: bool) -> void:
	if sello.is_empty():
		_libro.escribir(trazos, progreso, _color, con_punta)
	else:
		_libro.escribir(trazos, progreso, _color, con_punta, LibroCeremonia3D.ESCRITURA_GROSOR * 0.75, _tinta_sello)


func _confirmar() -> void:
	if _confirmada:
		return
	_confirmada = true
	escrito = true
	if not modo_prueba and not glifo.is_empty():
		glifo_nuevo = Repertoire.conseguir_sigil(glifo)
		Flags.i().poner(Puzle3D.FLAG_GLIFO_GANADO + glifo)
		if glifo_nuevo:
			pagina_equipada = _equipar()
			_guardar_letra()
	elif not modo_prueba and not sello.is_empty() and _lanz != null and _lanz.has_method("equipar_sello_nuevo"):
		# El elemento ya lo ha dado quien abre el cofre (antes del espectáculo): aquí solo se deja escrito en una página libre.
		pagina_equipada = int(_lanz.call("equipar_sello_nuevo", sello))
		_guardar_letra()
	if not glifo.is_empty():
		glifo_escrito.emit()
	recompensa_lista.emit()
	_limpiar_gema()

func _limpiar_gema() -> void:
	if is_instance_valid(_vuelo_gema):
		_vuelo_gema.limpiar()
		_vuelo_gema = null

func saltar() -> bool:
	if esperando_input:
		return continuar()
	if not activa or not saltable or saltada:
		return false
	saltada = true
	_finalizar()
	return true

func _finalizar() -> void:
	if hecha:
		return
	_confirmar()
	if _anticipa:
		_cortar_temblor()
		_quitar_brillo()
	if ctrl != null and is_instance_valid(ctrl):
		ctrl.abrir_ya()
	_cerrar_lamina()
	_restaurar()
	activa = false
	esperando_input = false
	remove_from_group("ceremonia_cofre_activa")
	hecha = true
	fase = "fin"
	if not modo_prueba and not glifo.is_empty():
		Flags.i().poner(FLAG_VISTA)
		if is_instance_valid(_lanz):
			AvisoObjeto.mostrar_texto(_lanz, "Runa inscrita: " + Sigils.nombre_visible(glifo), calidad, "glifo:" + glifo)
		_mostrar_pista()
	elif not modo_prueba and not sello.is_empty():
		Flags.i().poner(FLAG_VISTA)
		if is_instance_valid(_lanz):
			AvisoObjeto.mostrar_texto(_lanz, "Sello del " + sello + " inscrito" + (" (página %d)" % (pagina_equipada + 1) if pagina_equipada >= 0 else ""), calidad, "")
	elif not modo_prueba and hueco > 0:
		Flags.i().poner(FLAG_VISTA)
		Flags.i().poner(FLAG_HUECO_NUEVO)
		if is_instance_valid(_lanz):
			AvisoObjeto.mostrar_texto(_lanz, tras_hueco if tras_hueco != "" else HuecoGrimorio.nombre(hueco), calidad, tras_hueco_icono)
	terminada.emit()
	if not modo_prueba:
		get_tree().create_timer(2.6).timeout.connect(queue_free)

func _restaurar() -> void:
	if _restaurado:
		return
	_restaurado = true
	_cerrar_dibujo()
	if is_instance_valid(_cam_juego):
		_cam_juego.make_current()
		_cam = _cam_juego
	if is_instance_valid(_aviso_continuar):
		_aviso_continuar.queue_free()
	if is_instance_valid(_cam):
		_cam.size = _tam0
		_cam.h_offset = _h0
		_cam.v_offset = _v0
	if is_instance_valid(mundo) and _tam_mundo0 != null:
		mundo.set("_tam_camara", _tam_mundo0)
	if is_instance_valid(_sol):
		_sol.light_energy = _sol0
	if is_instance_valid(_env):
		_env.ambient_light_energy = _amb0
	_atenuar_luces(1.0)                                   # 7/12: las luces de la sala, a su energía
	_luces.clear()
	if is_instance_valid(_pj):
		_pj.terminar_ceremonia_libro()
		_pj.animacion_actual = ""
		_pj.jugar("idle")
	if is_instance_valid(_jugador):
		if _anticipa and _jugador.is_inside_tree():
			_jugador.global_position = _mid_final                 # tras saltar/cancelar a mitad de vuelo: en suelo válido, donde habría aterrizado
		_jugador.set("animacion_externa", _externa0)
		if _jugador.has_method("bloquear"):
			_jugador.call("bloquear", _bloqueado0)
	if is_instance_valid(ctrl):
		ctrl.gesto_externo = false
	if is_instance_valid(_visuales):
		_visuales.queue_free()

func cancelar() -> void:
	# Una interacción ya aceptada debe dejar cofre y progreso concordantes incluso al salir.
	if activa:
		_finalizar()

func _exit_tree() -> void:
	_limpiar_gema()
	_cerrar_dibujo()
	if activa:
		# 7/12: al cerrar el juego con la ceremonia en marcha, la entrega (recompensa_lista → CofrePuzle._al_abrirse) creaba las motas de apertura con un add_child
		# sobre un padre que está quitando hijos («Parent node is busy…»). Se entrega igual (botín y flags), pero sin motas.
		VfxCalidad3D.sin_motas = true
		_confirmar()
		VfxCalidad3D.sin_motas = false
		if _anticipa:
			_cortar_temblor()
			_quitar_brillo()
		_cerrar_lamina()
		_restaurar()
		activa = false

func _input(ev: InputEvent) -> void:
	if not activa:
		return
	if dibujo == "dibujando" and ev is InputEventMouse:
		_raton_dibujo(ev)
		get_viewport().set_input_as_handled()
		return
	var nueva: bool = false
	if ev is InputEventKey:
		nueva = ev.pressed and not ev.echo and (ev.keycode in [KEY_E, KEY_ENTER, KEY_SPACE] or ev.is_action_pressed("interactuar") or ev.is_action_pressed("ui_accept"))
	elif ev is InputEventJoypadButton:
		nueva = ev.pressed and (ev.button_index == JOY_BUTTON_A or ev.is_action_pressed("ui_accept") or ev.is_action_pressed("interactuar"))
	if dibujo == "dibujando" and nueva:
		dibujo = "sola"
		_cerrar_dibujo()
		get_viewport().set_input_as_handled()
	elif esperando_input and nueva and _pulsar_continuar():
		get_viewport().set_input_as_handled()
	elif not esperando_input and saltable and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		if saltar():
			get_viewport().set_input_as_handled()

func continuar() -> bool:
	if not activa or not esperando_input:
		return false
	esperando_input = false
	_continuado = true
	_cerrar_lamina()
	_t_continuar = t
	fase = ("regreso" if _pausa_fin else "libro") if _libro != null else "recompensa"
	if is_instance_valid(_aviso_continuar):
		_aviso_continuar.visible = false
	return true

func _esperar_confirmacion() -> void:
	esperando_input = true
	fase = "presentacion"
	if _con_libro():
		_lamina = LaminaGlifo.mostrar_hueco(self, hueco) if hueco > 0 else LaminaGlifo.mostrar(self, glifo if sello.is_empty() else sello, true, false)      # la ficha de la runa (23/11): trae su propio nombre, así que se oculta el rótulo 3D
		var zona_libro: Rect2 = _rect_libro_pantalla()
		if zona_libro.has_area():
			_lamina.dejar_libre(zona_libro)                         # 7/12: la lámina centrada tapaba el libro con la runa recién escrita: se aparta y no lo oscurece
		_nombre.visible = false
	else:
		_nombre.visible = true
	_nombre.global_position = _alto + Vector3.UP * 0.52
	_mirar_cofre()
	if _aviso_continuar == null:
		_aviso_continuar = CanvasLayer.new()
		_aviso_continuar.layer = 80
		add_child(_aviso_continuar)
		var panel := Control.new()
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aviso_continuar.add_child(panel)
		var boton := Button.new()
		boton.text = "Continuar  ·  E / Espacio / Intro / A"
		boton.focus_mode = Control.FOCUS_NONE
		panel.add_child(boton)
		boton.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		boton.offset_left = -230
		boton.offset_right = 230
		boton.offset_top = -72
		boton.offset_bottom = -24
		boton.pressed.connect(_pulsar_continuar)

func _preparar_travelling() -> void:
	if _cam == null:
		return
	_cam_juego = _cam
	_cam_inicio = _cam.global_transform
	var cine := Camera3D.new()
	cine.name = "CamaraTesoro"
	cine.projection = _cam.projection
	cine.fov = _cam.fov
	cine.size = _cam.size
	cine.near = minf(_cam.near, 0.05)
	cine.far = _cam.far
	cine.keep_aspect = _cam.keep_aspect
	cine.cull_mask = _cam.cull_mask
	if not sello.is_empty():
		cine.environment = _cam.environment
	_visuales.add_child(cine)
	cine.global_transform = _cam_inicio
	cine.h_offset = _h0
	cine.v_offset = _v0
	var base: Vector3 = _mid_final if _jugador != null else (_pj.global_position if _pj != null else cofre.global_position)
	_orbita_centro = base + Vector3.UP * 0.9
	_orbita_foco = (base + Vector3.UP * 0.75 + _alto) * 0.5
	var relativo: Vector3 = _cam_inicio.origin - _orbita_centro
	_orbita_radio = maxf(Vector2(relativo.x, relativo.z).length(), 0.1)
	_orbita_altura = relativo.y
	_orbita_angulo = atan2(relativo.x, relativo.z)
	_cam_tamano = clampf(_tam0 * 0.55, 2.6, 3.6)
	_cam = cine
	cine.make_current()
	# 7/12: en la anticipación la cámara de juego venía centrada en Mid y el cofre (y su columna) quedaba arriba, cortado. Se calcula cuánto hay que
	# desplazar el encuadre, sin girarlo, para que el centro de la pantalla caiga entre Mid y el cofre (RECENTRA_COFRE). Lo aplica _actualizar_travelling.
	_recentrado = Vector3.ZERO
	if _anticipa:
		var mid_pie: Vector3 = _acercar_a if _jugador != null else cofre.global_position
		var foco: Vector3 = (mid_pie + Vector3.UP * 0.8).lerp(cofre.global_position + Vector3.UP * RECENTRA_ALTO, RECENTRA_COFRE)
		var b: Basis = _cam_inicio.basis.orthonormalized()
		var rel: Vector3 = foco - _cam_inicio.origin
		var dx: float = rel.dot(b.x) - _h0                # el centro del cuadro ya está corrido h_offset / v_offset
		var dy: float = rel.dot(b.y) - _v0
		_recentrado = b.x * dx + b.y * dy               # (en perspectiva también vale: desplazar la cámara en su plano lleva el punto al eje de la vista)

func _actualizar_travelling(sale: float, fin: float) -> void:
	if not is_instance_valid(_cam) or not is_instance_valid(_cam_juego):
		return
	var k: float = smoothstep(sale, sale + _trav(), t) if not efectos_reducidos else 0.0
	var regreso: float = smoothstep(fin - 0.65, fin, t) if _continuado else 0.0
	var pose: Transform3D = _pose_orbita(k * (1.0 - regreso))
	# 7/12: recentrado suave en la anticipación (entra con Mid colocándose; se lo va comiendo el travelling, que ya encuadra a los dos). Solo traslada: ni gira ni hace zoom.
	pose.origin += _recentrado * smoothstep(0.0, T_RECENTRA, t) * (1.0 - k) * (1.0 - regreso)
	var tam: float = lerpf(_tam0, _cam_tamano, k)
	_cam.global_transform = pose.interpolate_with(_cam_juego.global_transform, regreso)
	_cam.size = lerpf(tam, _tam0, regreso)
	_cam.h_offset = lerpf(_h0, 0.0, k * (1.0 - regreso))
	_cam.v_offset = lerpf(_v0, 0.0, k * (1.0 - regreso))
	if _acerca > 0.0 and _libro != null and is_instance_valid(_libro.pagina):
		# Solo se traslada (el libro toma su giro de la cámara): la página al centro, a la distancia que da PAGINA_EN_PANTALLA.
		var alto: float = LibroCeremonia3D.ESCRITURA_LADO * ESCALA_LIBRO / (PAGINA_EN_PANTALLA if sello.is_empty() else PAGINA_EN_PANTALLA_SELLO)
		var dist: float = alto * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) if _cam.projection == Camera3D.PROJECTION_PERSPECTIVE else 2.0
		var sobre: Vector3 = _libro.pagina.global_position + _cam.global_basis.z.normalized() * dist
		_cam.global_position = _cam.global_position.lerp(sobre, _acerca)
		_cam.size = lerpf(_cam.size, alto, _acerca)
	if _libro != null and not _continuado:
		_libro.global_basis = _cam.global_basis * Basis(Vector3.RIGHT, PI * 0.33)

## ---- La runa la dibuja ella (22/12/2026) ----

func _puede_dibujar() -> bool:
	return DIBUJA_LA_JUGADORA and not _guia.is_empty() and _libro != null and is_instance_valid(_cam) and not saltada \
		and (dibujo_en_prueba or (not modo_prueba and DisplayServer.get_name() != "headless"))


func _empezar_dibujo() -> void:
	dibujo = "dibujando"
	fase = "dibujo"
	add_to_group(GRUPO_DIBUJO)
	_mios.clear()
	for i in range(_guia.size()):
		_guia[i] = (_guia[i] as PackedVector2Array).duplicate()          # se les puede dar la vuelta: que no sean las de la caché de guías
		_mios.append(PackedVector2Array())
	_aviso_dibujo = CanvasLayer.new()
	_aviso_dibujo.layer = 80
	add_child(_aviso_dibujo)
	var l := Label.new()
	l.text = "Mantén pulsado el ratón y sigue los puntos\n%s: que se escriba sola" % Controles.texto_teclas("interactuar")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", TemaInterfaz.fuente())
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_outline_color", Color(0.13, 0.09, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_dibujo.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)          # arriba: abajo están las páginas del HUD
	l.offset_left = -420
	l.offset_right = 420
	l.offset_top = 98
	l.offset_bottom = 166


func _cerrar_dibujo() -> void:
	if is_in_group(GRUPO_DIBUJO):
		remove_from_group(GRUPO_DIBUJO)
	_pluma_abajo = false
	TintaViva.parar_pluma(_pluma_sonido)
	_pluma_sonido = null
	if is_instance_valid(_aviso_dibujo):
		_aviso_dibujo.queue_free()
	_aviso_dibujo = null
	if dibujo != "suyo" and _libro != null and is_instance_valid(_libro):
		_libro.puntear(_guia, 0.0)


func _paso_dibujo(delta: float) -> void:
	_t_dibujo += delta
	_acerca = smoothstep(0.0, 1.0, minf(_t_dibujo / T_ACERCA, 1.0)) if not efectos_reducidos else 1.0
	_pluma_sonido = TintaViva.sonar_pluma(self, _pluma_sonido, _pluma_px / maxf(delta, 0.001), delta)
	_pluma_px = 0.0
	_t_sin_pluma = 0.0 if _pluma_abajo else _t_sin_pluma + delta
	if _trazo_i >= _guia.size():
		dibujo = "suyo"
		escritura = 1.0
		_cerrar_dibujo()
	elif _t_sin_pluma > T_OCIOSA:
		dibujo = "sola"
		_cerrar_dibujo()


func _raton_dibujo(ev: InputEventMouse) -> void:
	var q: Variant = _libro.punto_de_rayo(_cam.project_ray_origin(ev.position), _cam.project_ray_normal(ev.position))
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_pluma_abajo = (ev as InputEventMouseButton).pressed
		if _pluma_abajo and q != null:
			_pluma_q = q
			_repasar(q)
	elif ev is InputEventMouseMotion and _pluma_abajo and q != null:
		_pluma_px += (ev as InputEventMouseMotion).relative.length()
		var n: int = maxi(1, ceili(_pluma_q.distance_to(q) / 0.03))          # un ratón rápido salta: se recorre lo de en medio
		for i in range(1, n + 1):
			_repasar(_pluma_q.lerp(q, float(i) / n))
		_pluma_q = q


## La pluma pasa por `p` (caja de 1×1): avanza por la guía si va cerca de lo que toca.
func _repasar(p: Vector2) -> void:
	if _trazo_i >= _guia.size():
		return
	var mio: PackedVector2Array = _mios[_trazo_i]
	if mio.is_empty():
		_elegir_trazo(p)
	var linea: PackedVector2Array = _guia[_trazo_i]
	var largo: float = LibroCeremonia3D.longitud_guia([linea])
	if _trazo_s < 0.15 * _tol and linea[0].distance_to(linea[linea.size() - 1]) < 0.15 * _tol and _cerca_desde(p, linea, true) < _cerca_desde(p, linea, false) - 0.04 * _tol:
		linea.reverse()                                  # una runa cerrada (las dos puntas juntas) y ha tirado para el otro lado
		_guia[_trazo_i] = linea
		_trazo_s = 0.0
	var mejor: float = -1.0
	var d_mejor: float = TOLERANCIA * _tol
	var s: float = _trazo_s
	while s <= minf(_trazo_s + (VENTANA_AVANCE if not mio.is_empty() else 0.06) * _tol, largo) + 0.0001:
		var d: float = p.distance_to(_punto_guia(_trazo_i, s))
		if d < d_mejor:
			d_mejor = d
			mejor = s
		s += 0.02
	if mejor < 0.0:
		return
	_trazo_s = maxf(_trazo_s, mejor)
	var puesto: Vector2 = p.lerp(_punto_guia(_trazo_i, mejor), ENDEREZA)
	if not mio.is_empty():
		puesto = mio[mio.size() - 1].lerp(puesto, 0.6)          # suaviza el temblor del ratón
	if mio.is_empty() or mio[mio.size() - 1].distance_to(puesto) > 0.016:
		mio.append(puesto)
		_mios[_trazo_i] = mio
	if _trazo_s >= largo - 0.05 * _tol:
		_trazo_i += 1
		_trazo_s = 0.0
		Sfx.play(cofre, "trazo")
	var hecho: float = _trazo_s
	for i in range(_trazo_i):
		hecho += LibroCeremonia3D.longitud_guia([_guia[i]])
	escritura = clampf(hecho / maxf(LibroCeremonia3D.longitud_guia(_guia), 0.001), 0.0, 1.0)


## Empieza un trazo: el que quede con una punta más cerca de la pluma, en cualquier orden y por cualquiera de las dos.
func _elegir_trazo(p: Vector2) -> void:
	var mejor: float = INF
	var cual: int = _trazo_i
	var vuelta: bool = false
	for j in range(_trazo_i, _guia.size()):
		var l: PackedVector2Array = _guia[j]
		for fin_l in [false, true]:
			var d: float = p.distance_to(l[l.size() - 1] if fin_l else l[0]) + (0.0 if j == _trazo_i and not fin_l else 0.02)          # a igualdad, el que toca y por donde toca
			if d < mejor:
				mejor = d
				cual = j
				vuelta = fin_l
	if mejor > TOLERANCIA * _tol:
		return
	var elegida: PackedVector2Array = _guia[cual]
	_guia[cual] = _guia[_trazo_i]
	if vuelta:
		elegida.reverse()
	_guia[_trazo_i] = elegida
	_trazo_s = 0.0


## Lo cerca que pasa de `p` el primer tramo de la línea (o el último, `del_final`).
func _cerca_desde(p: Vector2, linea: PackedVector2Array, del_final: bool) -> float:
	var l: PackedVector2Array = linea.duplicate()
	if del_final:
		l.reverse()
	var menor: float = INF
	var s: float = 0.0
	for j in range(1, l.size()):
		menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[j - 1], l[j])))
		s += l[j].distance_to(l[j - 1])
		if s > VENTANA_AVANCE * _tol:
			break
	return menor


func _punto_guia(i: int, s: float) -> Vector2:
	if i >= _guia.size():
		return Vector2(0.5, 0.5)
	var linea: PackedVector2Array = _guia[i]
	for j in range(1, linea.size()):
		var largo: float = linea[j].distance_to(linea[j - 1])
		if s <= largo:
			return linea[j - 1].lerp(linea[j], s / maxf(largo, 0.0001))
		s -= largo
	return linea[linea.size() - 1]


## Lo que ha dibujado es la letra de esa runa en la página donde se ha equipado (`equipar_glifo_nuevo` la deja seleccionada).
func _guardar_letra() -> void:
	if dibujo != "suyo" or pagina_equipada < 0 or not (_lanz is Grimorio):
		return
	var g := _lanz as Grimorio
	var suyos: Array = TintaViva.a_numeros(TintaViva.normalizar(_mios.filter(func(t2: PackedVector2Array) -> bool: return t2.size() >= 2)))
	if not sello.is_empty():
		if g.page == pagina_equipada:
			g.poner_letra("sello", sello, suyos)
		return
	for comp in (g.pages[pagina_equipada]["components"] as Array):
		for s in (comp["sigils"] as Array):
			if Sigils.repertorio_de(String(s)) == Sigils.repertorio_de(glifo) and g.page == pagina_equipada:
				g.poner_letra(Grimorio.clave_letra(comp["direction"]), String(s), suyos)


## Espiral en coordenadas polares: el centro es el personaje, no la cámara.
func _pose_orbita(k: float) -> Transform3D:
	var avance: float = clampf(k, 0.0, 1.0)
	var angulo: float = _orbita_angulo + deg_to_rad(ORBITA_GRADOS) * avance
	var radio: float = lerpf(_orbita_radio, 3.3, avance)
	var altura: float = lerpf(_orbita_altura, 1.05, avance)
	var posicion: Vector3 = _orbita_centro + Vector3(sin(angulo) * radio, altura, cos(angulo) * radio)
	var mirada := Basis.looking_at(_orbita_foco - posicion, Vector3.UP)
	var giro: Quaternion = _cam_inicio.basis.get_rotation_quaternion().slerp(mirada.get_rotation_quaternion(), avance)
	return Transform3D(Basis(giro), posicion)

## Mirar usa también el yaw interno de Pj3D; tocar solo rotation deja el gesto girado al repetir.
func _mirar_cofre() -> void:
	if not is_instance_valid(_pj) or not is_instance_valid(cofre):
		return
	var desde: Vector3 = _jugador.global_position if is_instance_valid(_jugador) else _pj.global_position
	var hacia: Vector3 = cofre.global_position - desde
	hacia.y = 0.0
	if hacia.length_squared() < 0.0001:
		return
	if is_instance_valid(_jugador) and _jugador.has_method("mirar_hacia"):
		_jugador.call("mirar_hacia", hacia)
	_pj.mirar(hacia, 1.0)


## Una pulsación de «continuar» (E, Espacio, Intro, A o el botón): si la ficha de la runa aún se está escribiendo, la completa de golpe; si no, sigue como siempre.
func _pulsar_continuar() -> bool:
	if is_instance_valid(_lamina) and not _lamina.texto_completo():
		_lamina.completar_texto()
		return true
	return continuar()


## 7/12: el rectángulo (px del viewport, con margen) que ocupa en pantalla el libro abierto; vacío si no hay libro o cámara.
func _rect_libro_pantalla() -> Rect2:
	if _libro == null or not is_instance_valid(_cam) or not _libro.is_inside_tree():
		return Rect2()
	var r := Rect2()
	var primero: bool = true
	for m in _libro.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.get_aabb()
		for i in 8:
			var p: Vector3 = mi.global_transform * bb.get_endpoint(i)
			if _cam.is_position_behind(p):
				continue
			var q: Vector2 = _cam.unproject_position(p)
			if primero:
				r = Rect2(q, Vector2.ZERO)
				primero = false
			else:
				r = r.expand(q)
	return r.grow(24.0) if not primero else Rect2()


func _cerrar_lamina() -> void:
	if is_instance_valid(_lamina):
		_lamina.cerrar()
	_lamina = null


## H6 (23/11): el glifo NUEVO se deja escrito en una página y esa página queda seleccionada (`Grimorio.equipar_glifo_nuevo`; el libro sigue anotándolo en su cola `_por_escribir`).
## Devuelve la página o -1 (no cabe en ninguna, o no hay libro: no se toca nada).
func _equipar() -> int:
	if _lanz == null or not _lanz.has_method("equipar_glifo_nuevo"):
		return -1
	return int(_lanz.call("equipar_glifo_nuevo", glifo))


## Al cerrarse la ceremonia: si el glifo se equipó, la pista de uso inmediato (HUD + marcador, `PistaGlifo`); si no cupo en ninguna página, el aviso de siempre. No sale en `modo_prueba`.
func _mostrar_pista() -> void:
	if modo_prueba or glifo.is_empty() or not glifo_nuevo or not is_instance_valid(_lanz):
		return
	if pagina_equipada >= 0:
		var celda: Variant = reto_en if reto_en is Vector2i else null
		pista = PistaGlifo.crear(_lanz, glifo, pagina_equipada, reto, celda)
	else:
		if _lanz.has_method("avisar"):
			# Del lanzador, no de la ceremonia (que ya se está yendo); si el nivel se cierra antes, no salta. Corre también en pausa, como el temporizador de antes.
			_lanz.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS) \
					.tween_callback(_lanz.call.bind("avisar", "Escríbelo en el libro (%s)" % Controles.texto_teclas("libro"), Color(1.0, 0.9, 0.6))).set_delay(2.4)
