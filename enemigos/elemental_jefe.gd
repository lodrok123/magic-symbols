class_name ElementalJefe
extends RefCounted
## EL ELEMENTAL DEL BOSQUE COMO JEFE (1/12/2026, Pablo aprobó docs/PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01.md, sección 1). OPT-IN: solo el elemental creado con
## `Combate3D.invocar_elemental_jefe` (o la pieza de mapa `elemental_jefe`) lo lleva (`Combate3D._jefe_elem`); el elemental normal no cambia en nada.
## Jefe «Guardián de la boca de la cueva», al salir de Cueva_Terrafina. La jugadora solo tiene fuego + flecha + línea vertical (muro) + línea horizontal (haz).
##
## Patrón de AsesinoSigilo y CanouroV2: Combate3D solo guarda `_jefe_elem` y lo llama en `_physics_process` (`tick`), en `_ia` (`ia`), en `_brotar_enredaderas`
## (`n_enredaderas`, `punto_enredadera`), en `_lanzar_raices` (`k_raices_cd`), en `_enredadera_arde` (`al_arder_enredadera`), en `EnlaceEnredadera.on_spell_hit`
## (`al_golpe_enredadera`) y en `_morir_elemental` (`al_morir`). Todo lo demás del V2 (enfurecido al arder, corteza delantera, tirantes, raíces, enredaderas que curan) se queda igual.
##
## REGLAS:
##  1. PRESENTACIÓN: `PresentacionJefe` (epíteto + nombre al ver a la jugadora por primera vez, y su barra). Sustituye a la barra grande de Combate3D (`_construir_barra_jefe`), que aquí se quita.
##  2. FASES por vida (solo avanzan, aunque beba y se cure): F1 100-60 %, F2 60-25 %, F3 < 25 %. `fase_cambiada`, PlayLog «elemental_jefe_fase» y un texto corto.
##  3. CHARCAS (F2 y F3): el agua que lo cura es la del escenario. Cada T_IR_A_CHARCA s, o al cruzar de fase, va a la casilla de agua más cercana a la que llegue en línea recta
##     (no rutea: el elemental no cabe por los pasos de una casilla), bebe T_BEBER s y entonces `_agua_elemental()` (cura y crece la primera vez). Lo aturden, lo congelan, lo empujan
##     o recibe un golpe de DANO_ABANDONA o más de una vez → lo deja. Sin agua en el mapa no hace nada.
##  4. EL MURO DE FUEGO LO ATURDE: si su cuerpo toca una casilla de un muro de fuego de la jugadora (la zona del `muro_geo` de fuego, `ZonaV2.sin_dano_propio`; o la solidez de una
##     barrera de fuego) se prende y queda ELEM_BARRERA_ATURDE s aturdido por el mismo camino que la barrera (`_aturdir_barrera`), con recarga T_RECARGA_MURO s. Cancela lo de la charca.
##     Además el muro de fuego quema las enredaderas que cubre.
##  5. F3: las raíces bajo la jugadora tienen la mitad de recarga y el conjuro saca 3 enredaderas EN FILA a lo largo de la recta él-jugadora (el haz las quema de una pasada).
##  6. LAS ENREDADERAS SON UNA DEFENSA (cambio de Pablo, mismo día): quemarlas YA NO le quita vida (en el elemental normal siguen costándole ELEM_DANO_ENREDADERA_ARDE). Paran lo que
##     no es línea: una flecha que cruza su casilla se detiene contra ella (el mecanismo de siempre: `EnlaceEnredadera` es un reactivo, y el proyectil se acaba en el primer reactivo que
##     golpea, `HechizoVivo._golpes_areas`); un hechizo con línea (haz, muro) las atraviesa. Aquí solo se les añade el aviso: texto «¡Enredadera!» y golpe seco.

static var JEFE_ELEMENTAL: bool = true          ## interruptor: false = `Combate3D.invocar_elemental_jefe` crea un elemental normal

## 8/12 (Pablo): el rótulo decía «Guardián de la frontera» / «Gigantón» (antes «Guardián de la boca de la cueva» / «Elemental del bosque»).
## 11/12 (recorrido nuevo de la Cueva de Terra Fina: «el jefe se llama Elemental del bosque»): el nombre vuelve a ser «Elemental del bosque».
const EPITETO: String = "Defensor de la frontera"
## 19/12 (Pablo: «el xiganton (antiguo elemental del bosque)»): el jefe vuelve a llamarse Xigantón.
const NOMBRE: String = "Xigantón"
const K_GOLPE_JEFE: float = 1.65                ## 7/12 (Pablo, opción A de ESCALA_MAPAS_Y_ARENAS): escala de SU puñetazo (alcance 2,8·1,65 = 4,6 u, 2,15 u a cada lado, empieza a pegar a 3,3 u); el normal usa la de su altura
const ESCALA_JEFE: float = 1.7                 ## 1/12 (Pablo): el jefe es un 70 % más grande que el elemental normal

## --- Fases (fracción de vida) ---
const F2_VIDA: float = 0.60                     ## por debajo de esta fracción de vida, fase 2 (va a beber)
const F3_VIDA: float = 0.25                     ## por debajo de esta, fase 3 (raíces al doble y enredaderas de tres en tres, en fila)

## --- Charcas ---
const T_IR_A_CHARCA: float = 12.0               ## s entre una salida a beber y la siguiente (en F2 y F3); además sale al entrar en cada fase
const T_BEBER: float = 2.5                      ## s quieto bebiendo (clip `cast`); al acabar, `_agua_elemental()`
const T_CAMINATA_MAX: float = 25.0             ## si no llega en tanto tiempo, lo deja
const T_ATASCO: float = 1.0                     ## s sin avanzar (choca con algo) y lo deja
const MARGEN_BEBER: float = 0.5                 ## u: bebe cuando el borde de su cuerpo está a esta distancia de la casilla de agua (su cuerpo no entra en el agua)
const DANO_ABANDONA: float = 40.0               ## un golpe de tanta vida o más de una vez mientras va a beber o bebe: lo deja
const RADIO_BUSQUEDA_CAS: int = 14              ## casillas a la redonda en las que busca agua
const MAX_CANDIDATAS: int = 16                  ## cuántas casillas de agua (de las más cercanas) comprueba hasta dar con una a la que llegue en línea recta
const FRENO_MURO: float = 0.4                   ## u por delante de su cuerpo a las que se frena ante un muro de fuego (no lo cruza andando a la charca)
const PASO_COMPROBAR: float = 0.4              ## u entre muestras al comprobar que el camino recto está libre

## --- Muro de fuego ---
const T_RECARGA_MURO: float = 4.0               ## s que tarda en poder volver a aturdirse con un muro de fuego (no se encadena)

## --- F3 ---
const RAICES_CD_F3: float = 0.5                 ## × ELEM_RAICES_CD
const RAICES_NUCLEO: int = 3               ## enredaderas del conjuro (2 normal)
const FILA_SEPARACION: float = 2.3              ## u entre enredaderas de la fila (una casilla: cada una en la suya)
const FILA_HUECO_JUGADORA: float = 1.2          ## u que dejan libres delante de la jugadora (no brotan encima de ella)

## --- Enredadera como defensa ---
const T_TEXTO_ENREDADERA: float = 1.2           ## s mínimos entre un «¡Enredadera!» y el siguiente (sin llenar la pantalla)

enum Modo { LIBRE, A_CHARCA, BEBIENDO }          ## (no se llama Estado: ese nombre es el autoload del juego)

signal fase_cambiada(fase: int)

var epiteto: String = EPITETO                   ## lo que se rotula (con «_» por espacios en el mapa); la receta lo guarda para recrearlo
var nombre_jefe: String = NOMBRE
const Corteza := preload("res://enemigos/corteza_xiganton.gd")
var corteza: Corteza
var fase: int = 1
var estado: Modo = Modo.LIBRE
var presentacion: PresentacionJefe = null
var titulos_mostrados: int = 0                  ## cuántas veces ha salido el rótulo (una)
var charcas_bebidas: int = 0                    ## cuántas veces ha acabado de beber (pruebas)
var no_pudo_beber: int = 0                      ## cuántas veces un muro de fuego le ha impedido beber (pruebas)
var abandonos: int = 0                         ## cuántas veces ha dejado lo de la charca (pruebas)
var sin_agua: bool = false                      ## la última búsqueda no encontró agua
var celda_charca: Vector2i = Vector2i(-1, -1)
var aturdidos_por_muro: int = 0
var paradas_enredadera: int = 0                 ## flechas (o lo que no es línea) que ha parado una enredadera suya (pruebas)

var _c: Combate3D = null
var _quiere: bool = false                       ## le toca ir a beber
var _t_charca: float = 0.0
var _t_camino: float = 0.0
var _t_atasco: float = 0.0
var _t_beber: float = 0.0
var _id_ataque: int = -1
var _cd_muro: float = 0.0
var _cd_texto: float = 0.0
var _cd_texto_beber: float = 0.0
var _vida_previa: float = -1.0
var _presentado: bool = false
var _titulo_en_curso: bool = false
var _muerto_visto: bool = false


## Convierte en jefe al elemental `c`. null si el interruptor está apagado o `c` no es un elemental. Quita su barra grande (la de la presentación la sustituye).
static func nuevo(c: Combate3D, epiteto: String = "", nombre: String = "") -> ElementalJefe:
	if not JEFE_ELEMENTAL or c == null or not c.elemental:
		return null
	var j := ElementalJefe.new()
	j._c = c
	j._vida_previa = c.health
	if c._jefe_capa != null and is_instance_valid(c._jefe_capa):
		c._jefe_capa.queue_free()               # que no salgan dos barras
	c._jefe_capa = null
	j.epiteto = epiteto if epiteto != "" else EPITETO
	j.nombre_jefe = nombre if nombre != "" else NOMBRE
	j.presentacion = PresentacionJefe.crear(c, j.epiteto, j.nombre_jefe)
	c.nombre = j.nombre_jefe.replace("_", " ")
	j._agrandar(ESCALA_JEFE)
	j._preparar_corteza()
	if PESADO:
		c.zancada_sonido *= ZANCADA_K               # 2/12 (Pablo): zancada del modelo grande (pisadas más separadas)
	j._a_camara(true)
	return j


## 1/12 (Pablo: «el modelo del elemental más grande, un 70 % más»): el modelo, su altura y su cápsula de choque. Su altura nueva pasa a ser la de base (la del agua crece
## desde ella), y lo que en Combate3D escala con `altura / ELEM_ALTO_REF` (alcance y golpe del puño, brotes, enredaderas) crece con él.
func _agrandar(k: float) -> void:
	var c: Combate3D = _c
	if c.pj == null or k <= 0.0 or is_equal_approx(k, 1.0):
		return
	var a: float = c.altura * k
	c.pj.set_alto(a)
	c.altura = a
	c._alto_base = a
	if c._col != null and c._col.shape is CapsuleShape3D:
		var forma := CapsuleShape3D.new()
		forma.radius = 0.7 * a / Combate3D.ELEM_ALTO_REF
		forma.height = maxf(a, 0.7)
		c._col.shape = forma
		c._col.position = Vector3(0.0, forma.height * 0.5, 0.0)
		c._col.scale = Vector3.ONE


## 1/12 (Pablo: «que el jefe sea visible siempre»): la cámara de la maqueta lo mantiene en pantalla junto a la jugadora mientras viva (prueba_test2 `camara_tambien_ver`).
func _a_camara(ver: bool) -> void:
	var m: Node = _c.mundo
	var n: Node3D = _c.pj if _c.pj != null else _c
	if m == null or not m.has_method("camara_tambien_ver") or n == null:
		return
	if ver:
		if _c.pj != null:
			n.set_meta("alto_camara", _c.pj.alto_modelo() * _c.pj.scale.y)
		n.set_meta("distancia_minima_encuadre", 12.5)
		m.call("camara_tambien_ver", n)
	else:
		n.remove_meta("distancia_minima_encuadre")
		m.call("camara_dejar_de_ver", n)


## 7/12: escala del puñetazo del jefe (`Combate3D._k_puno`): fija (no depende de su altura), más corta que la de su cuerpo (~2,5) y sin crecer con el agua.
func k_golpe() -> float:
	return K_GOLPE_JEFE


## Fracción de vida (0..1).
func _fraccion() -> float:
	return clampf(_c.health / maxf(_c.vida_max, 1.0), 0.0, 1.0)


## Lo llama `Combate3D._physics_process` cada fotograma (con la IA parada por hitstop no).
func tick(delta: float) -> void:
	var c: Combate3D = _c
	if c.muerto:
		return
	_inercia_tick(delta)                            # 2/12 (Pablo): movimiento pesado, remate del paso si la IA no anduvo el fotograma anterior
	_cd_muro = maxf(0.0, _cd_muro - delta)
	_cd_texto = maxf(0.0, _cd_texto - delta)
	_cd_texto_beber = maxf(0.0, _cd_texto_beber - delta)
	var caida: float = (_vida_previa - c.health) if _vida_previa >= 0.0 else 0.0
	_vida_previa = c.health
	if _durmiendo:
		_tick_dormido(delta, caida)
	_actualizar_presentacion()
	if _encuadrar_frontera and is_instance_valid(c.jugador) and is_instance_valid(c.pj):
		var minimo := maxf(12.5,c._dist(c.jugador.position)*1.31)
		c.pj.set_meta("distancia_minima_encuadre",minimo)
		if minimo<=12.5:
			_encuadrar_frontera = false
	_actualizar_fase()
	if is_instance_valid(corteza):
		corteza.avanzar(delta,fase,_fraccion())
	_tick_plantadas(delta)
	_tick_siembra(delta)
	_tick_barrido(delta)
	_tick_raices(delta)
	_tick_aliento(delta)
	if de_rodillas():
		return
	_vigilar_muro_de_fuego()
	if fase == 2:
		_t_charca += delta
		if not _quiere and estado == Modo.LIBRE and _t_charca >= T_IR_A_CHARCA:
			_quiere = true
	if estado != Modo.LIBRE:
		_vigilar_charca(delta, caida)


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Presentación
# ---------------------------------------------------------------------------------------------------------------------

func _actualizar_presentacion() -> void:
	var p: PresentacionJefe = presentacion
	if p == null or not is_instance_valid(p):
		return
	if secuencia != null:
		# 1/12 (Pablo): con secuencia, el rótulo y la cámara los manda SecuenciaJefe (`seq_*`); aquí solo la vida y la barra (visible desde que se abre el combate hasta que muere).
		p.fijar_vida(_fraccion())
		var ver_s: bool = _abierta and not _c.muerto
		if ver_s and not p.barra_visible:
			p.mostrar_barra()
		elif not ver_s and p.barra_visible:
			p.ocultar_barra()
		return
	if not _presentado and _c.objetivo != null:
		_presentado = true
		titulos_mostrados += 1
		_titulo_en_curso = true
		p.titulo_terminado.connect(_al_acabar_titulo)
		p.mostrar_titulo()
		PlayLog.event("elemental_jefe_presentacion", {"epiteto": EPITETO})
	p.fijar_vida(_fraccion())
	if _presentado and not _titulo_en_curso:
		var ver: bool = not _c.muerto and (_c.objetivo != null or _c._barra_t > 0.0)
		if ver and not p.barra_visible:
			p.mostrar_barra()
		elif not ver and p.barra_visible:
			p.ocultar_barra()


func _al_acabar_titulo() -> void:
	_titulo_en_curso = false


# ---------------------------------------------------------------------------------------------------------------------
#  1b · Secuencia de presentación (1/12, Pablo: «inspirada en Zelda»). OPT-IN: la pieza `elemental_jefe ... secuencia=si`.
#  El DIRECTOR genérico es SecuenciaJefe (disparo por fila, cierre de bocas, control, cámara guionizada, rótulo, soltar); aquí vive lo ESPECÍFICO del elemental: estar hundido
#  bajo el suelo con un montículo de vegetación encima, subir (o levantarse con la muerte al revés), girar hacia ella, rotular y abrir el combate con raíces.
# ---------------------------------------------------------------------------------------------------------------------

const MONTICULO_PIEZAS: Array = [["arbusto_frutos", Vector3(0.0, 0.0, 0.0), 2.0, 0.0], ["arbusto_hojas", Vector3(-1.0, 0.0, 0.5), 1.5, 0.9],
		["arbusto_hojas", Vector3(1.0, 0.0, -0.4), 1.6, -0.7], ["raiz_grande", Vector3(0.2, 0.0, 1.0), 1.3, 2.2]]   ## [pieza de PiezaBosque3D, desplazamiento, escala, giro]: el montículo provisional
const HUNDIMIENTO_EXTRA: float = 0.4            ## u por debajo del suelo (además de su altura) a las que espera hundido
const POLVO_APARICION: float = 2.2              ## radio del polvo al salir
const TEMBLOR_APARICION: float = 0.4            ## temblor de cámara al salir (0..1)

var secuencia: SecuenciaJefe = null             ## el director, si la pieza lleva `secuencia=si`
var op_secuencia: Dictionary = {}                ## 22/12/2026: las opciones con que se configuró la secuencia (para recrear al jefe con ella, y para el punto de reaparición)
const REAPARECE_CASILLAS: int = 2                ## casillas a las puertas de la arena, hacia fuera, donde reaparece ella
const REAPARECE_MARGEN: float = 2.0              ## u de más sobre el radio que despierta al jefe
var modo_aparicion: String = "suelo"            ## «suelo» (sube desde debajo del suelo) o «muerte» (el clip `death` AL REVÉS: de tumbado a de pie)
var _abierta: bool = false                      ## el combate está abierto (barra visible)
var _monticulo: Node3D = null
var _tw_aparicion: Tween = null
## --- Modo `dormido` (1/12, Pablo) ---
const DORMIDO_GIRO: float = 0.0                 ## ° de giro (eje Y) del modelo tumbado: de qué lado queda la cabeza (ver capturas; ajustable)
const DORMIDO_Y: float = 0.0                    ## u de ajuste vertical del modelo tumbado (si la pose lo deja hundido o flotando)
const DORMIDO_RESPIRA: float = 0.03             ## amplitud de la respiración (fracción de la escala vertical del modelo)
const DORMIDO_T_RESPIRA: float = 2.6            ## s por respiración
const DORMIDO_Z: bool = true                    ## false = sin las «Z» flotando
var _zetas: Array = []                          ## las «Z» vivas (se apagan al despertar)
const DORMIDO_T_Z: float = 1.6                  ## s entre una «Z» y la siguiente
const DORMIDO_Z_ALTO: float = 1.3               ## u sobre su casilla a las que nace cada «Z»
var _durmiendo: bool = false
var _escala_base: Vector3 = Vector3.ONE
var _t_resp: float = 0.0
var _t_z: float = 0.0
var _margen_entrada := 0.0
var _encuadrar_frontera := false
var _t_alerta: float = 0.0                      ## s que le quedan de ir tras ella aunque la vea más lejos de RADIO_SOLTAR (se pone al abrir la secuencia)
const T_PRIMERAS_RAICES: float = 1.5            ## s tras abrir el combate hasta sus primeras raíces (antes salían en el mismo fotograma en que ella recuperaba el control)
const T_ALERTA_APERTURA: float = 6.0           ## s tras abrir el combate en los que, si ella sigue lejos, él avanza hacia ella en vez de perderla de vista


## Activa la secuencia de presentación en este jefe (lo llama la pieza de mapa justo tras crearlo; la jugadora ya no ve a la cámara encuadrarlo hasta que la secuencia lo diga).
## `op`: «cierra» (Array de Vector2i: casillas de las bocas a cerrar), «aparicion» («suelo»/«muerte»), «clave» (nombre de la flag de «presentación vista», vacío = «jefes.elemental.presentado»).
func configurar_secuencia(op: Dictionary) -> SecuenciaJefe:
	op_secuencia = op.duplicate(true)            # 22/12/2026: la receta (`Combate3D.receta`) la guarda para recrear al jefe con su secuencia tras morir ella
	_a_camara(false)                             # `nuevo` ya lo apuntó a la cámara: con secuencia no se encuadra hasta abrir el combate
	modo_aparicion = String(op.get("aparicion", "suelo"))
	if modo_aparicion != "muerte" and modo_aparicion != "dormido" and modo_aparicion != "sentado":
		modo_aparicion = "suelo"
	secuencia = SecuenciaJefe.crear(_c, self, op)
	secuencia.disparada.connect(_al_disparar_secuencia)
	secuencia.disparada.connect(_fijar_reaparicion)
	return secuencia


## 22/12/2026: al empezar la presentación, si ella muere reaparece a las puertas de la arena y no en la entrada del nivel (a ~90 u). Es la casilla a REAPARECE_CASILLAS de la primera boca
## de `cierra`, en el lado contrario al jefe (Cueva_Terrafina: boca (70,8), jefe (77,4) → (68,8), suelo, a ~22,6 u de él: fuera de su radio de 16). Si no es suelo, no cambia nada.
func _fijar_reaparicion() -> void:
	var cierra: Array = op_secuencia.get("cierra", []) as Array
	var j: Variant = _c.jugador
	if cierra.is_empty() or not (j is Jugador3D) or not is_instance_valid(j):
		return
	var boca: Vector2i = cierra[0] as Vector2i
	var del_jefe: Vector2i = Terreno3D.celda_de(_c.casa)
	var d: Vector2i = boca - del_jefe
	var paso: Vector2i = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	var cel: Vector2i = boca + paso * REAPARECE_CASILLAS
	if not Terreno3D.en_mapa(cel) or Terreno3D.celda_solida(cel, 0):
		return
	var p: Vector3 = Terreno3D.centro_de(cel, Terreno3D.y_pies(cel))
	if Vector2(p.x - _c.casa.x, p.z - _c.casa.z).length() <= maxf(float(op_secuencia.get("radio", 0.0)), Combate3D.RADIO_SOLTAR) + REAPARECE_MARGEN:
		return                                      # dentro de su radio: la pelea empezaría al reaparecer
	(j as Jugador3D).puntos_inicio = p


## (anfitrión) Deja al jefe como espera: quieto, sin barra y, si es la primera vez, hundido bajo el suelo con un montículo en su casilla. `corta` = ya se vio la presentación (de pie).
func seq_preparar(corta: bool) -> void:
	var c: Combate3D = _c
	c.quieto = true
	_abierta = false
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.ocultar_barra()
	if corta or c.pj == null:
		return
	if modo_aparicion == "dormido":
		if _dormir():
			return
		modo_aparicion = "suelo"                     # sin clip `death`: se hunde como siempre
	elif modo_aparicion == "sentado":
		if _sentar():
			return
		modo_aparicion = "suelo"                     # sin los clips de Mixamo: se hunde como siempre
	c.pj.visible = false                        # además de hundido, oculto: nada se asoma por una esquina del suelo
	c.respingo = Vector3(0.0, -(c.altura + HUNDIMIENTO_EXTRA), 0.0)
	c.monitorable = false                        # no recibe golpes mientras duerme
	_monticulo = _crear_monticulo()


## 1/12 (Pablo, «que el elemental esté DORMIDO cerca de la salida»): modo `aparicion=dormido`. Está a la vista, TUMBADO (la última pose del clip `death`, que aquí se ve como dormido porque respira
## y le salen «Z») junto a la salida, quieto, sin barra y sin que la cámara lo encuadre. La pose es el clip `death` AL REVÉS congelado en su primer instante (velocidad de animación 0): así, al
## levantarse, se reproduce el mismo clip invertido desde ahí sin saltos (ver `Pj3D.jugar_invertido`). Sigue siendo golpeable: si ella le PEGA, el golpe NO le quita vida (se le devuelve) y
## despierta a la secuencia (`SecuenciaJefe.despertar`). Devuelve false si no hay clip `death`.
func _dormir() -> bool:
	var c: Combate3D = _c
	c.pj.set_velocidad_animacion(1.0)
	if c.pj.jugar_invertido("death", 1.0) <= 0.0:
		return false
	_durmiendo = true
	_escala_base = c.pj.scale
	_t_z = 0.0
	c.pj.rotation.y = deg_to_rad(DORMIDO_GIRO)
	c.respingo = Vector3(0.0, DORMIDO_Y, 0.0)
	_congelar_pose()
	return true


## 1/12 (Pablo, «que esté sentado»): modo `aparicion=sentado`. Está a la vista SENTADO (clip de Mixamo en bucle: ya trae su respiración) junto a la salida; sin «Z» ni escala. Un golpe: lo mismo
## que dormido (sin daño, despierta a la secuencia). Cuando toca, se INCORPORA con el clip de levantarse de su pareja (se acelera si pasa de T_LEVANTARSE_MAX), pasa a idle con una mezcla larga
## y sigue la secuencia (primer plano, rótulo, combate). Clips: arte/meshy/elemental_mixamo_clips.glb (ClipsFamilia.FUENTE_ELEMENTAL_SENTADO), sin tocar Pj3D (se piden al árbol de animación).
## SENTADO_PAREJAS: [sentado, levantarse, ¿con roca?]. La 0 (ELEGIDA) es Sitting_Dazed + Stand_Up_2: sentado en el SUELO con las piernas abiertas y la cabeza caída, adormilado: se lee clarísimo como «sentado reposando»;
## su levantarse (8,3 s) se acelera hasta T_LEVANTARSE_MAX y empalma menos limpio (empieza encogido, con polvo que lo tapa). La 1 (alternativa) es Sitting_Idle_3 + Sit_To_Stand: empalman al milímetro (0,5° de media)
## y el levantarse dura 2,3 s, pero el sentado es un chair-sit (en cuclillas, sin silla): se lee como «agachado», y la roca baja que se le pone detrás casi no se ve desde la cámara.
## Cada pareja: [clip sentado, clip levantarse, ¿roca?, desde, hasta (s del clip de levantarse a usar; hasta 0 = entero), mezcla cruzada del sentado al levantarse (s)].
## 1/12 (Pablo, «arréglalo»): Stand_Up_2 parte TUMBADO y sus primeros ~4 s son un arrastrarse (cadera a 0,09 con el sentado a 0,17: el cuerpo se hundía a la mitad de la altura de la cadera sentado). Se usa solo el tramo 4,0-6,2 s
## (cadera 0,24 → 0,97: ya nunca por debajo del sentado) con una mezcla cruzada de 0,5 s desde el sentado. Medido en `docs/capturas/jefe_elemental/sentado_cand_par_*`.
const SENTADO_PAREJAS: Array = [["Mixamo_ElemSentado", "Mixamo_ElemIncorpora", false, 4.0, 6.2, 0.5], ["Mixamo_ElemSentado2", "Mixamo_ElemIncorpora2", true, 0.0, 0.0, 0.15]]
static var SENTADO_PAREJA: int = 0              ## cuál de SENTADO_PAREJAS se usa (0 = sentado en el suelo, elegida; 1 = cuclillas sobre una roca, alternativa)
const SENTADO_GIRO: float = 0.0                 ## ° de giro del modelo sentado (0 = mira al sur, hacia la entrada de la arena)
const T_LEVANTARSE_MAX: float = 3.0             ## s: tope de lo que dura el levantarse (más largo se acelera)
const POLVO_SENTADO: float = 0.6                ## radio del golpe de polvo al empezar a levantarse sentado (0 = sin polvo; el grande de los otros modos lo tapaba entero)
const SENTADO_MEZCLA_IDLE: float = 0.35         ## s de mezcla del final del levantarse al idle de pie
const ROCA_PIEZA: String = "roca_musgo_g"       ## PiezaBosque3D de la roca baja (1,2 × 0,8 × 0,94)
const ROCA_ESCALA: float = 1.9                  ## × su tamaño (a 1,9 queda con ~1,5 u de alto y 2,3 de ancho: asoma por los lados del cuerpo en cuclillas)
const ROCA_DETRAS: float = 0.45                 ## u detrás de él (en dirección contraria a su mirada)
## 6/12 (Pablo; DIARIO 6/12, MS-207): el DESPERTAR sigue TRAMO A TRAMO el vídeo de referencia (Downloads\kling_20261206_VIDEO_A_large_fo_5072_0.mp4; hojas en
## Documents\magic-symbols\referencia_elemental\): dormido → levanta la cabeza → se incorpora apoyando los puños → pausa AGACHADO con las manos abajo → se YERGUE del todo →
## cae EN GUARDIA (de frente, piernas abiertas, puños arriba con los codos doblados) y el rótulo entra con el golpe de la guardia. Siempre de frente: sin rugidos ni giros.
## Los clips son de Mixamo (ClipsFamilia.FUENTE_ELEMENTAL_SENTADO); la cabeza levantada y la guardia no existen en ninguna librería: son poses propias (PosesElemental).
## GUARDIA = false: lo de antes (levantarse, idle y rótulo tras T_PRIMER_PLANO).
static var GUARDIA: bool = true
## El guion desde que EMPIEZA A LEVANTARSE (acabado el cierre de las bocas). Cada tramo: [s de entrada, estado del árbol, clip, desde, hasta (s del clip; 0 = entero),
## velocidad, mezcla de entrada (s), bucle (Animation.LoopMode)]. Entre paréntesis, el instante del vídeo al que corresponde (el vídeo empieza 2,0 s antes: dormido y despertar).
static var GUION: Array = [
	[0.00, "idle_incorpora", "Elem_Despertar", 0.0, 0.0, 1.0, 0.3, Animation.LOOP_NONE],            # (2,0-7,3) TODO el despertar en un solo clip continuo (sin empalmes)
	[5.30, "idle_guardia", "Elem_Guardia", 0.0, 0.0, 1.0, 0.35, Animation.LOOP_LINEAR],             # (7,3…) aguanta la guardia
]
static var GUION_T_PRIMER_PLANO: float = 2.55   ## s del guion en que la cámara cierra el zoom (ya agachado): acaba la fase APARICIÓN de la secuencia
static var GUION_T_GOLPE: float = 4.78          ## s del guion del pisotón de la guardia (temblor y polvo): el golpe más fuerte del audio del vídeo (6,78 s)
static var GUION_T_ROTULO: float = 5.3          ## s del guion en que entra el rótulo (ya asentado en guardia)
## 7/12 (Pablo: «usa el sonido del vídeo para tener un punto de partida»): los TIEMPOS salen de los golpes del audio del vídeo de referencia (medidos con un detector de
## ataques; s del vídeo): 2,74 planta el puño de lado · 3,50 carga el peso · 3,82 planta el otro puño · 4,55 asienta los pies agachado · 6,78 pisotón al caer en guardia.
## Entre 4,55 y 5,8 hay silencio (aguanta agachado) y de 5,8 a 6,6 un sonido que crece (se encoge y sube). El guion empieza en el 2,0 del vídeo (`VIDEO_T_GUION`).
## Apoyos que se MARCAN con polvo y un golpe sordo: [s del guion, radio del polvo, cuál ("lado" = el puño del apoyo lateral, "otro" = el otro puño, "dos", "pies"), dB].
static var GUION_APOYOS: Array = [[0.74, 0.35, "lado", -8.0], [1.50, 0.22, "lado", -14.0], [1.82, 0.35, "otro", -8.0], [2.55, 0.45, "pies", -5.0]]
static var VIDEO_T_GUION: float = 2.0           ## s del vídeo en que empieza a moverse el cuerpo (= el 0 del guion)
## El audio del vídeo de referencia, tal cual, como pista PROVISIONAL del despertar (para oír que cada golpe cae con su gesto). Con él sonando no suenan los golpes propios.
## false (o sin el archivo) = suenan los golpes propios de `GUION_APOYOS` y `GUION_T_GOLPE`.
static var SONIDO_REFERENCIA: bool = true
static var SONIDO_REFERENCIA_RUTA: String = "res://audio/referencia/elemental_despertar_ref.wav"
static var SONIDO_REFERENCIA_DB: float = -3.0
## Los instantes (s del guion) de las poses clave del clip único «Elem_Despertar». Entre paréntesis, el s del vídeo.
static var DESPERTAR_T: Dictionary = {
	"apoya": 0.74,        # (2,74) el puño de lado TOCA el suelo
	"vuelca": 1.32,       # (3,3) volcado hacia delante sobre ese puño, el otro brazo arriba, cabeza baja
	"reverencia": 1.82,   # (3,82) el otro puño TOCA: los dos puños en el suelo, cabeza metida, lomo arriba
	"cuatro": 2.2,        # (4,2) sube la cadera y recoge las piernas, a cuatro patas
	"agachado": 2.55,     # (4,55) pies asentados, cabeza arriba
	"respira": 3.2,       # (5,2) quieto: solo respira
	"quieto": 3.7,        # (5,7) fin de la pausa
	"encoge": 4.02,       # (6,02) anticipación: se hunde un poco
	"sube": 4.4,          # (6,4) ya derecho, brazos colgando abiertos
	"alto": 4.62,         # (6,62) lo más alto, puños arriba y abiertos, pies casi en el aire
	"hundido": 4.84,      # (6,84) pisotón (el golpe suena en GUION_T_GOLPE) y lo más hundido
	"guardia": 5.3,       # (7,3) asentado en guardia
}
## 6/12 (Pablo: «el erguirse es muy brusco… retocar el ajuste y los between»; lo mismo al incorporarse): los dos movimientos ya NO son trozos de clips de librería
## empalmados con mezclas, sino clips PROPIOS hechos de poses clave con los intermedios horneados y suavizados (PosesElemental.clip_de_claves): empiezan y acaban EXACTAMENTE en la pose
## del tramo vecino, así que no hay salto. Cada clave: [s, …]. Los intermedios del incorporarse salen de fotogramas de Stand_Up_2 (`INCORPORA_CLIP`).
static var INCORPORA_CLIP: String = "Mixamo_ElemIncorpora"
## 6/12 (Pablo, lista de cinco cambios; MS-207): los CONTACTOS se fijan con IK (PosesElemental.ik): el puño se queda clavado en el suelo mientras el cuerpo se carga encima.
## Medidas en unidades del esqueleto (1 u = 1,47 m con el jefe a 2,5 de alto; suelo en y = 0; +X su izquierda, +Z delante). Los valores son los del lado IZQUIERDO.
static var PUNO_SUELO_Y: float = 0.28             ## altura de la MUÑECA con los nudillos apoyados (el puño mide ~0,35 u)
static var INCORPORA_LADO: float = 1.0            ## 1 = apoya el puño izquierdo, -1 = el derecho
## 7/12 (revisión: «el codo sube mucho… parece que coloca el brazo detrás de la pierna»): el puño va DELANTE de la cadera, junto a la rodilla y por fuera (a la vista), y el
## codo apunta atrás y abajo (brazo que empuja), no arriba.
static var INCORPORA_PUNO: Vector2 = Vector2(0.68, 0.37)   ## (x, z) del suelo donde planta el puño
static var INCORPORA_PUNO_DIR: Vector3 = Vector3(0.1, -1.0, 0.2)    ## hacia dónde miran los nudillos
static var INCORPORA_CODO: Vector3 = Vector3(0.4, -0.3, -1.0)       ## hacia dónde apunta el codo
static var INCORPORA_LADEO: float = 12.0          ## ° que se ladea el tronco hacia el puño
static var INCORPORA_APOYA_TORSO: float = 18.0    ## ° que se vuelca hacia delante a la vez (sale del respaldo y pone el hombro sobre el puño)
static var INCORPORA_APOYA_CADERA: float = 0.05  ## u que la cadera se va hacia el puño al plantarlo
## Intermedios sacados de Stand_Up_2: [s del clip propio, s de Stand_Up_2, u que la cadera se desplaza hacia el puño, ° de ladeo]. La transferencia de peso es continua:
## asiento → puño de apoyo → los dos puños → pies. El puño de apoyo sigue clavado hasta INCORPORA_SUELTA_T; el otro puño se planta en INCORPORA_OTRO_T y ya no se mueve.
static var INCORPORA_CADERA_RECTA: bool = true   ## (sin uso desde el 7/12: la cadera la pone DESPERTAR_CADERA)
static var SUAVIZADO: float = 0.12                ## s de suavizado del paso por las poses clave (PosesElemental.clip_de_claves)
## Erguirse (vídeo 5,6-7,1; aquí 2,05 s porque en 1,5 «pasaba de agachado a casi erguido en un tramo corto»): se encoge, se ESTIRA hacia arriba con los puños por delante y
## AGUANTA arriba un instante, cae hundiéndose de más y se asienta en guardia.
static var ERGUIDO_TORSO: float = -5.0            ## ° (negativo = pecho fuera, estirado)
static var ERGUIDO_CLIP: String = "Mixamo_ElemErguirse"
static var ERGUIDO_T: float = 1.9
static var ERGUIDO_PUNO: Vector3 = Vector3(0.3, -0.04, 0.26)     ## muñeca respecto al hombro: puños arriba y delante
static var ERGUIDO_CODO: Vector3 = Vector3(1.0, -0.3, -0.4)
static var ERGUIDO_PUNO_DIR: Vector3 = Vector3(-0.2, 0.5, 0.85)
## 6/12 (Pablo, punto 5): la cámara más abierta y más baja mientras se levanta, para no esconder los contactos ni cortar el cuerpo en el primer plano.
## 7/12, octava pasada (Pablo: «muy de sopetón y no se parece a la referencia»): poses nuevas del vídeo que faltaban. Giros en ° (positivo = hacia delante/abajo).
static var VUELCA_CLIP_T: float = 2.25             ## fotograma de `INCORPORA_CLIP` del que salen las piernas de esta pose
static var VUELCA_LADEO: float = 16.0
static var VUELCA_TORSO: float = 72.0
static var VUELCA_CADERA: float = 0.2            ## (sin uso desde el 7/12: la cadera la pone DESPERTAR_CADERA)
static var VUELCA_CABEZA: float = 35.0
static var VUELCA_PUNO: Vector3 = Vector3(0.31, -0.02, 0.43)  ## el segundo puño pasa por delante del hombro sin rebasar la cabeza
static var VUELCA_CODO: Vector3 = Vector3(1.0, 0.14, -0.52)
static var VUELCA_PUNO_DIR: Vector3 = Vector3(-0.08, -0.94, 0.34)
static var REVERENCIA_CLIP_T: float = 2.5
static var REVERENCIA_LADEO: float = 6.0
static var REVERENCIA_TORSO: float = 55.0
static var REVERENCIA_CADERA: float = 0.08
static var REVERENCIA_CABEZA: float = 45.0        ## cabeza metida: se le ve la coronilla
static var CUATRO_CLIP_T: float = 2.7
static var CUATRO_TORSO: float = 25.0
static var CUATRO_CABEZA: float = 20.0
static var INCORPORA_SUELTA_T: float = 1.95       ## s: el puño de apoyo se levanta para ir a su sitio del agachado…
static var INCORPORA_VUELVE_T: float = 2.3        ## …y a estos s vuelve a estar apoyado
static var RESPIRA_CADERA: float = 0.015          ## u que sube la cadera al inspirar durante la pausa agachado
static var RESPIRA_TORSO: float = -2.5
static var ENCOGE_CADERA: float = -0.07
static var ENCOGE_TORSO: float = 5.0
static var SUBE_CADERA: float = 0.05
static var SUBE_TORSO: float = 4.0
static var SUBE_PUNO: Vector3 = Vector3(0.26, -0.42, 0.14)       ## muñeca respecto al hombro: brazos colgando abiertos
static var SUBE_CODO: Vector3 = Vector3(1.0, -0.1, -0.5)
static var SUBE_PUNO_DIR: Vector3 = Vector3(0.0, -0.7, 0.7)
static var ALTO_SALTO: float = 0.035              ## u que sube el cuerpo entero en lo más alto (los pies dejan el suelo un instante antes del pisotón)
static var HUNDIDO_CADERA: float = -0.1
static var HUNDIDO_TORSO: float = 6.0
static var CURVA_GOLPE: float = 1.6               ## >1 = el tramo ACELERA hacia la clave (cae con peso); se usa al plantar los puños y en el pisotón
## 7/12, décima pasada (revisión de Pablo en seis causas; MS-207). Punto 2: la cadera ya no va en línea recta del sentado al agachado sin avanzar (z se quedaba en 0,08
## de principio a fin y eran los pies los que venían hacia atrás). Ahora se SIENTA MÁS ATRÁS (`SENTADO_ATRAS`: se aplica al bucle sentado y al despierto) y al incorporarse
## la cadera PRIMERO avanza baja sobre los pies y el puño de apoyo y DESPUÉS sube. Cada clave: [avance en planta 0-1 de la cadera del sentado a la del agachado,
## u hacia el puño de apoyo, u que sube sobre la del sentado]. «reverencia» pasa de 1: el pecho va por delante, encima de los puños, y en «cuatro» se recoge.
static var SENTADO_ATRAS: float = 0.3
static var DESPERTAR_CADERA: Dictionary = {
	"apoya": Vector3(0.15, 0.05, 0.0),
	"vuelca": Vector3(0.65, 0.17, 0.03),
	"reverencia": Vector3(1.0, 0.06, 0.08),
	"cuatro": Vector3(1.0, 0.0, 0.2),
}
## Punto 1: las piernas se RECOGEN a la vez que el cuerpo vuelca (antes seguían estiradas delante hasta los 3,8 s). Fracción del camino de cada pie entre donde está sentado
## y donde queda agachado, y cuánto se levanta del suelo al recogerse (u).
static var DESPERTAR_PIES: Dictionary = {"apoya": Vector2(0.05, 0.0), "vuelca": Vector2(0.5, 0.05), "reverencia": Vector2(0.9, 0.02), "cuatro": Vector2(1.0, 0.0)}
static var PIES_RODILLA: Vector3 = Vector3(0.35, 0.75, 0.6)     ## hacia dónde apuntan las rodillas al recoger las piernas (izquierda; la derecha, en espejo)
static var VUELCA_GIRO: float = 22.0               ## ° que el tronco gira hacia el puño de apoyo al volcarse (el vídeo se vuelve hacia ese lado)
static var VUELCA_CABEZA_LADO: float = 10.0
## Punto 3: un apoyo nunca puede quedar fuera del alcance del brazo. Si el puño previsto queda más lejos que `ALCANCE_MAX` × el largo del brazo, se acerca el cuerpo (la cadera)
## en vez de dejar que el IK se quede corto. En 3,82 s el puño derecho estaba a 1,22 × su alcance.
static var ALCANCE_MAX: float = 0.9
## Punto 5: los pies también se FIJAN en el clip (antes solo las manos): sentados hasta que empiezan a recogerse, plantados todo el agachado hasta que despega y plantados
## de nuevo desde el pisotón. [desde, hasta] en s del guion.
static var PIES_SENTADO_HASTA: float = 0.95
static var PIES_AGACHADO: Vector2 = Vector2(2.2, 4.5)
static var PIES_GUARDIA_DESDE: float = 4.8
## Punto 6: guardia asimétrica como en el vídeo: los puños proyectados hacia delante (no abiertos a los lados), el puño adelantado algo más alto y metido, el otro más fuera y
## más bajo; el pie del lado adelantado un poco delante, el peso cargado sobre la pierna de atrás y el tronco algo girado y echado hacia delante.
static var GUARDIA_ADELANTA: float = 1.0          ## 1 = adelanta el lado izquierdo, -1 = el derecho
static var GUARDIA_PUNO_DELANTE: Vector3 = Vector3(0.06, -0.1, 0.48)    ## muñeca del puño adelantado respecto a su hombro (x hacia fuera)
static var GUARDIA_PUNO_ATRAS: Vector3 = Vector3(0.16, -0.18, 0.4)    ## la del otro
static var GUARDIA_PIE_DELANTE: float = 0.09      ## u que se adelanta el pie del lado adelantado…
static var GUARDIA_PIE_ATRAS: float = -0.05       ## …y que se retrasa el otro
static var GUARDIA_PESO: float = 0.035            ## u que la cadera se va hacia la pierna de atrás
static var GUARDIA_GIRO: float = -8.0             ## ° que gira el tronco (negativo = el hombro adelantado va delante)
static var GUION_ZOOM_PRIMER_PLANO: float = 6.4   ## `_camara.size` del primer plano con guion (SecuenciaJefe.ZOOM_PRIMER_PLANO = 5,0 cortaba pies y manos)
static var GUION_FOCO_ALTO: float = 0.42          ## a qué fracción de su altura mira la cámara (sin guion, 0,55)
static var TEMBLOR_GUARDIA: float = 0.35        ## temblor de cámara al caer en guardia (0 = sin él)
## Despertar SENTADO (durante el cierre de las bocas): levanta la cabeza. s desde el disparo, mezcla y grados que suben pecho, cuello y cabeza respecto al sentado dormido.
static var DESPIERTA_T: float = 0.25
static var DESPIERTA_MEZCLA: float = 0.75
static var DESPIERTO_PECHO: float = 8.0
static var DESPIERTO_CUELLO: float = 16.0
static var DESPIERTO_CABEZA: float = 26.0
## Las poses de pie salen del mismo fotograma (`POSE_BASE_CLIP` en `POSE_BASE_T`: de frente, piernas abiertas y rodillas dobladas). Al bajar la cadera los PIES no se mueven
## (IK de piernas) y las MUÑECAS van a un punto concreto (IK de brazos). Giros en °: positivo = hacia delante.
static var POSE_BASE_CLIP: String = "Mixamo_ElemAgachado"
static var POSE_BASE_T: float = 0.5
## AGACHADO (vídeo 4,75-5,6): pecho bajo, hombros adelantados, la cabeza mirando al frente y los DOS puños apoyados en el suelo.
static var AGACHADO_CADERA: float = -0.17
static var AGACHADO_TORSO: float = 36.0
static var AGACHADO_CABEZA: float = -52.0
static var AGACHADO_PUNO: Vector2 = Vector2(0.36, 0.64)        ## (x, z) del suelo donde apoya cada puño
static var AGACHADO_CODO: Vector3 = Vector3(1.0, 0.2, -0.4)
static var AGACHADO_PUNO_DIR: Vector3 = Vector3(-0.08, -1.0, 0.12)
static var AGACHADO_RESPIRA_CADERA: float = 0.012   ## u que sube y baja la cadera al respirar agachado (los puños y los pies NO se mueven: cargan el peso)
## GUARDIA (vídeo 7,1 en adelante): tronco erguido, codos fuera y abajo, puños adelantados y cerca del pecho con los nudillos al frente.
static var GUARDIA_CADERA: float = 0.0
static var GUARDIA_TORSO: float = 9.0
static var GUARDIA_CABEZA: float = -9.0
static var GUARDIA_PUNO: Vector3 = Vector3(0.22, -0.02, 0.36)   ## muñeca respecto al hombro
static var GUARDIA_CODO: Vector3 = Vector3(1.0, -0.8, -0.2)
static var GUARDIA_PIES: float = 0.07               ## u que se abre cada pie respecto a la pose base (el vídeo cae con las piernas bien abiertas)
static var GUARDIA_PUNO_DIR: Vector3 = Vector3(-0.1, 0.15, 1.0)
## 7/12 (revisión: «muñecas y antebrazos todavía rígidos»): en la guardia los puños no están clavados al pecho: suben y bajan un poco, cada uno a su ritmo, y el cuerpo
## respira sobre las piernas con los pies quietos.
static var GUARDIA_VAIVEN: Vector3 = Vector3(0.004, 0.02, 0.012)
static var GUARDIA_DESFASE: float = 1.3           ## rad entre un puño y el otro
static var GUARDIA_RESPIRA_CADERA: float = 0.014
var _sentado: bool = false
var _roca: Node3D = null
var _tw_guardia: Tween = null
## 6/12 (Pablo: «los ojos, estoy de acuerdo»; vídeo 0,5-2,0): al despertar se le ENCIENDEN los ojos y la gema del pecho. Son destellos aditivos pegados a los huesos
## (la textura del modelo no se toca): suben, aguantan y bajan hasta un resto. Posiciones en el espacio del hueso (ojo IZQUIERDO; el derecho, en espejo de X).
static var LUCES: bool = true
static var LUZ_COLOR: Color = Color(0.5, 1.0, 0.3)
static var LUZ_OJO: Vector3 = Vector3(0.047, 0.097, 0.215)     ## en mixamorig_Head
static var LUZ_OJO_TAM: float = 0.15
## 7/12 (Pablo: «revisa la posición del brillo verde de los ojos»): medido con cámaras ortográficas sobre la malla (antes estaba 0,08 u por DETRÁS de la cara: con la cámara alta
## del juego caía sobre la boca, y de lado flotaba fuera de la cabeza) y más pequeño (antes ~5 veces el ojo). Cada destello mira hacia `LUZ_*_NORMAL` (en el espacio del hueso)
## y se apaga cuando esa cara no mira a la cámara (`LUZ_CARA_*`, coseno): sin esto el ojo del otro lado se veía a través de la cabeza.
static var LUZ_OJO_NORMAL: Vector3 = Vector3(0.5, 0.3, 0.8)    ## del ojo izquierdo; el derecho, en espejo
static var LUZ_GEMA_NORMAL: Vector3 = Vector3(0.0, 0.0, 1.0)
static var LUZ_CARA_DESDE: float = 0.2
static var LUZ_CARA_HASTA: float = 0.45
static var LUZ_GEMA: Vector3 = Vector3(0.0, -0.03, 0.27)      ## en mixamorig_Spine2
static var LUZ_GEMA_TAM: float = 0.36
static var LUZ_T: float = 0.3                   ## s desde el disparo en que empiezan a encenderse (con la cabeza)
static var LUZ_SUBE: float = 0.45
static var LUZ_AGUANTA: float = 0.9
static var LUZ_BAJA: float = 1.4
static var LUZ_PICO: float = 1.0                ## intensidad en lo más alto (0-1 o más)
static var LUZ_RESTO: float = 0.0               ## intensidad con la que se quedan (0 = se apagan del todo; ojo: el destello se ve a través del cuerpo, de espaldas se notaría)
var _luces: Array = []
var _audio_ref: AudioStreamPlayer = null
var _ref_sonando: bool = false


## ¿Esta vez sigue el guion? (modo sentado, interruptor puesto y todos sus clips en el modelo, con las dos poses propias ya creadas).
func _con_guardia() -> bool:
	if not GUARDIA or modo_aparicion != "sentado":
		return false
	var ap: AnimationPlayer = _ap_pj()
	if ap == null:
		return false
	_crear_poses()
	for tramo in GUION:
		if not ap.has_animation(String(tramo[2])):
			return false
	return true


## Crea (una vez por modelo) las dos poses propias y las añade a su AnimationPlayer: «Elem_SentadoDespierto» (el sentado con la cabeza levantada) y «Elem_Guardia».
func _crear_poses() -> void:
	var ap: AnimationPlayer = _ap_pj()
	if ap != null:
		crear_poses(ap, _c.pj.get("_modelo") as Node3D, String(_clips_sentado()[0]))


## Lo mismo para cualquier AnimationPlayer del elemental (`modelo`: la raíz de su malla; `clip_sentado`: el clip del que sale la cabeza levantada). Lo usan también las herramientas de captura.
static func crear_poses(ap: AnimationPlayer, modelo: Node3D, clip_sentado: String) -> void:
	if ap == null or modelo == null or ap.has_animation("Elem_Guardia"):
		return
	var sks: Array[Node] = modelo.find_children("*", "Skeleton3D", true, false)
	var lib: AnimationLibrary = ap.get_animation_library("")
	if sks.is_empty() or lib == null or not ap.has_animation(clip_sentado) or not ap.has_animation(POSE_BASE_CLIP):
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	_sentar_atras(ap.get_animation(clip_sentado), sk)
	# Poses clave
	var despierto: Dictionary = PosesElemental.muestrear(sk, ap.get_animation(clip_sentado), 0.0)
	PosesElemental.girar(sk, despierto, "mixamorig_Spine2", Vector3.RIGHT, -DESPIERTO_PECHO)
	PosesElemental.girar(sk, despierto, "mixamorig_Neck", Vector3.RIGHT, -DESPIERTO_CUELLO)
	PosesElemental.girar(sk, despierto, "mixamorig_Head", Vector3.RIGHT, -DESPIERTO_CABEZA)
	var base: Animation = ap.get_animation(POSE_BASE_CLIP)
	var suelo: Vector3 = Vector3(AGACHADO_PUNO.x, PUNO_SUELO_Y, AGACHADO_PUNO.y)
	var agachado: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA, AGACHADO_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
	var guardia: Dictionary = _pose_guardia(sk, base, 0.0, 0.0, 0.0)
	lib.add_animation("Elem_SentadoDespierto", PosesElemental.animacion(sk, despierto, 3.0, 1.2))
	# Bucles con los contactos fijos: agachado, puños y pies clavados mientras respira; guardia, pies clavados y puños con un vaivén leve.
	var fijas_ag: Array = _pies_fijos(sk, agachado)
	var fijas_gu: Array = _pies_fijos(sk, guardia)
	var k: int = 0
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var e: Vector3 = Vector3(float(l[1]), 1.0, 1.0)
		fijas_ag.append(_fija_mano(String(l[0]), suelo * e, AGACHADO_CODO * e, AGACHADO_PUNO_DIR * e))
		var fg: Dictionary = _fija_mano(String(l[0]), PosesElemental.posicion(sk, guardia, "mixamorig_%sHand" % l[0]), GUARDIA_CODO * e, GUARDIA_PUNO_DIR * e)
		fg["vaiven"] = GUARDIA_VAIVEN * e
		fg["fase"] = GUARDIA_DESFASE * float(k)
		fijas_gu.append(fg)
		k += 1
	lib.add_animation("Elem_Agachado", PosesElemental.animacion(sk, agachado, 2.8, 1.3, {"cadera": AGACHADO_RESPIRA_CADERA, "fijas": fijas_ag}))
	lib.add_animation("Elem_Guardia", PosesElemental.animacion(sk, guardia, 2.6, 1.6, {"cadera": GUARDIA_RESPIRA_CADERA, "fijas": fijas_gu}))
	# TODO el despertar en UN clip (7/12): antes eran tres clips empalmados y casi todo el movimiento caía en 0,4 s. Ahora cada pose clave cae en su golpe del audio del vídeo.
	if ap.has_animation(INCORPORA_CLIP) and ap.has_animation(ERGUIDO_CLIP):
		var tt: Dictionary = DESPERTAR_T
		var s: float = 1.0 if INCORPORA_LADO >= 0.0 else -1.0
		var lado: String = "Left" if s > 0.0 else "Right"
		var otro: String = "Right" if s > 0.0 else "Left"
		var e_lado: Vector3 = Vector3(s, 1.0, 1.0)
		var e_otro: Vector3 = Vector3(-s, 1.0, 1.0)
		var punto: Vector3 = Vector3(INCORPORA_PUNO.x * s, PUNO_SUELO_Y, INCORPORA_PUNO.y)
		var fin_lado: Vector3 = suelo * e_lado                       # donde queda ese puño en el agachado
		var fin_otro: Vector3 = suelo * e_otro
		var inc: Animation = ap.get_animation(INCORPORA_CLIP)
		var t_ag: float = float(tt["agachado"])
		# 7/12, décima pasada: cada pose del incorporarse se monta en este orden: cadera en su sitio de la trayectoria (DESPERTAR_CADERA) → giros del tronco → si algún
		# puño previsto no se alcanza, se acerca la cadera (ALCANCE_MAX) → pies a medio recoger (IK, DESPERTAR_PIES) → puños plantados (IK).
		var cad_s: Vector3 = despierto["cadera"] as Vector3
		var cad_a: Vector3 = agachado["cadera"] as Vector3
		var pies_s: Array = [PosesElemental.posicion(sk, despierto, "mixamorig_LeftFoot"), PosesElemental.posicion(sk, despierto, "mixamorig_RightFoot")]
		var pies_a: Array = [PosesElemental.posicion(sk, agachado, "mixamorig_LeftFoot"), PosesElemental.posicion(sk, agachado, "mixamorig_RightFoot")]
		var sitio := func(clave: String) -> Vector3:
			var c: Vector3 = DESPERTAR_CADERA[clave] as Vector3
			return Vector3(lerpf(cad_s.x, cad_a.x, c.x) + c.y * s, cad_s.y + c.z, lerpf(cad_s.z, cad_a.z, c.x))
		# planta el puño de lado
		var apoya: Dictionary = PosesElemental.copia(despierto)
		apoya["cadera"] = sitio.call("apoya")
		_ladear(sk, apoya, INCORPORA_LADEO * s, INCORPORA_APOYA_TORSO, 0.0)
		_colocar(sk, apoya, pies_s, pies_a, DESPERTAR_PIES["apoya"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado]])
		# se vuelca sobre él: el pecho va por encima del puño, la cabeza baja por delante de la cadera, el otro brazo arriba y las piernas empiezan a recogerse
		var vuelca: Dictionary = _intermedio(sk, inc, VUELCA_CLIP_T, sitio.call("vuelca"))
		_ladear(sk, vuelca, VUELCA_LADEO * s, VUELCA_TORSO, 0.0)
		PosesElemental.girar(sk, vuelca, "mixamorig_Spine1", Vector3.UP, VUELCA_GIRO * s)
		PosesElemental.girar(sk, vuelca, "mixamorig_Head", Vector3.RIGHT, VUELCA_CABEZA)
		PosesElemental.girar(sk, vuelca, "mixamorig_Head", Vector3.BACK, VUELCA_CABEZA_LADO * s)
		_colocar(sk, vuelca, pies_s, pies_a, DESPERTAR_PIES["vuelca"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado]])
		_plantar(sk, vuelca, otro, PosesElemental.posicion(sk, vuelca, "mixamorig_%sArm" % otro) + VUELCA_PUNO * e_otro, VUELCA_CODO * e_otro, VUELCA_PUNO_DIR * e_otro)
		# los dos puños en el suelo, cabeza metida
		var reverencia: Dictionary = _intermedio(sk, inc, REVERENCIA_CLIP_T, sitio.call("reverencia"))
		_ladear(sk, reverencia, REVERENCIA_LADEO * s, REVERENCIA_TORSO, 0.0)
		PosesElemental.girar(sk, reverencia, "mixamorig_Spine1", Vector3.UP, VUELCA_GIRO * 0.4 * s)
		PosesElemental.girar(sk, reverencia, "mixamorig_Head", Vector3.RIGHT, REVERENCIA_CABEZA)
		_colocar(sk, reverencia, pies_s, pies_a, DESPERTAR_PIES["reverencia"] as Vector2, [[lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado],
			[otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro]])
		# a cuatro patas: las piernas ya debajo, la cadera empieza a subir
		var cuatro: Dictionary = _intermedio(sk, inc, CUATRO_CLIP_T, sitio.call("cuatro"))
		_ladear(sk, cuatro, 0.0, CUATRO_TORSO, 0.0)
		PosesElemental.girar(sk, cuatro, "mixamorig_Head", Vector3.RIGHT, CUATRO_CABEZA)
		_colocar(sk, cuatro, pies_s, pies_a, DESPERTAR_PIES["cuatro"] as Vector2, [[lado, fin_lado, AGACHADO_CODO * e_lado, AGACHADO_PUNO_DIR * e_lado],
			[otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro]])
		# pausa agachado (respira), anticipación, subida, pisotón y guardia
		var respira: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA + RESPIRA_CADERA, AGACHADO_TORSO + RESPIRA_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		var encoge: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, AGACHADO_CADERA + ENCOGE_CADERA, AGACHADO_TORSO + ENCOGE_TORSO, AGACHADO_CABEZA, suelo, false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		var sube: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, SUBE_CADERA, SUBE_TORSO, 0.0, SUBE_PUNO, true, SUBE_CODO, SUBE_PUNO_DIR)
		var alto: Dictionary = PosesElemental.muestrear(sk, ap.get_animation(ERGUIDO_CLIP), ERGUIDO_T)
		PosesElemental.girar(sk, alto, "mixamorig_Spine", Vector3.RIGHT, ERGUIDO_TORSO)
		PosesElemental.copiar_brazos(sk, alto, guardia)
		_brazos(sk, alto, ERGUIDO_PUNO, true, ERGUIDO_CODO, ERGUIDO_PUNO_DIR)
		PosesElemental.subir_cadera(alto, ALTO_SALTO)
		var hundido: Dictionary = _pose_guardia(sk, base, HUNDIDO_CADERA, HUNDIDO_TORSO, -0.05)
		# Las claves marcadas (true) conservan su amplitud al suavizar (punto 4): los dos puños que se plantan, el hundirse antes de subir, lo más alto y el pisotón.
		var claves: Array = [[0.0, despierto], [float(tt["apoya"]), apoya, CURVA_GOLPE, true], [float(tt["vuelca"]), vuelca], [float(tt["reverencia"]), reverencia, CURVA_GOLPE, true],
			[float(tt["cuatro"]), cuatro], [t_ag, agachado], [float(tt["respira"]), respira], [float(tt["quieto"]), agachado], [float(tt["encoge"]), encoge, 1.0, true],
			[float(tt["sube"]), sube], [float(tt["alto"]), alto, 1.0, true], [float(tt["hundido"]), hundido, CURVA_GOLPE, true], [float(tt["guardia"]), guardia]]
		# Contactos fijos (IK fotograma a fotograma). Cada puño llega a pesar 1 justo en su golpe.
		var f1: Dictionary = _fija_mano(lado, punto, INCORPORA_CODO * e_lado, INCORPORA_PUNO_DIR * e_lado)
		f1.merge({"t0": float(tt["apoya"]) - 0.3, "t1": INCORPORA_SUELTA_T + 0.15, "entra": 0.3, "sale": 0.3})
		var f2: Dictionary = _fija_mano(otro, fin_otro, AGACHADO_CODO * e_otro, AGACHADO_PUNO_DIR * e_otro)
		f2.merge({"t0": float(tt["reverencia"]) - 0.22, "t1": float(tt["encoge"]) + 0.3, "entra": 0.22, "sale": 0.3})
		var f3: Dictionary = _fija_mano(lado, fin_lado, AGACHADO_CODO * e_lado, AGACHADO_PUNO_DIR * e_lado)
		f3.merge({"t0": INCORPORA_VUELVE_T - 0.3, "t1": float(tt["encoge"]) + 0.3, "entra": 0.3, "sale": 0.3})
		var fijas: Array = [f1, f2, f3]
		# Pies (punto 5): sentados, plantados agachado y plantados en guardia.
		var dur: float = float(tt["guardia"])
		for par_ in [[despierto, -1.0, PIES_SENTADO_HASTA, 0.01, 0.35], [agachado, PIES_AGACHADO.x, PIES_AGACHADO.y, 0.25, 0.12], [guardia, PIES_GUARDIA_DESDE, dur + 1.0, 0.04, 0.01]]:
			for fp in _pies_fijos(sk, par_[0] as Dictionary):
				(fp as Dictionary).merge({"t0": float(par_[1]), "t1": float(par_[2]), "entra": float(par_[3]), "sale": float(par_[4])})
				fijas.append(fp)
		lib.add_animation("Elem_Despertar", PosesElemental.clip_de_claves(sk, claves, SUAVIZADO, fijas))


## El fotograma `t_clip` de `clip` (solo los giros de sus huesos) con la cadera en `cadera` (7/12: la pone la trayectoria DESPERTAR_CADERA, ya no una línea recta).
static func _intermedio(sk: Skeleton3D, clip: Animation, t_clip: float, cadera: Vector3) -> Dictionary:
	var p: Dictionary = PosesElemental.muestrear(sk, clip, t_clip)
	p["cadera"] = cadera
	return p


## Retrasa `SENTADO_ATRAS` u la cadera del clip sentado (una sola vez por recurso: se marca con metadatos). Así, al incorporarse, el cuerpo AVANZA sobre los pies y acaba donde siempre.
static func _sentar_atras(an: Animation, sk: Skeleton3D) -> void:
	if an == null or absf(SENTADO_ATRAS) < 0.0005 or an.has_meta("ms_sentado_atras"):
		return
	an.set_meta("ms_sentado_atras", SENTADO_ATRAS)
	for i in an.get_track_count():
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).get_slice(":", 1) == PosesElemental.CADERA:
			for k in an.track_get_key_count(i):
				an.track_set_key_value(i, k, (an.track_get_key_value(i, k) as Vector3) + Vector3(0.0, 0.0, -SENTADO_ATRAS))


## Largo del brazo `lado` (hombro → muñeca).
static func _largo_brazo(sk: Skeleton3D, lado: String) -> float:
	return sk.get_bone_rest(sk.find_bone("mixamorig_%sForeArm" % lado)).origin.length() + sk.get_bone_rest(sk.find_bone("mixamorig_%sHand" % lado)).origin.length()


## Monta una pose del incorporarse: acerca la cadera si algún puño de `manos` ([[lado, punto, codo, dir], …]) no se alcanza, lleva los pies a la fracción `pie.x` del camino
## entre `pies_s` y `pies_a` levantados `pie.y`, y planta los puños.
static func _colocar(sk: Skeleton3D, p: Dictionary, pies_s: Array, pies_a: Array, pie: Vector2, manos: Array) -> void:
	for _i in 4:
		var mueve: Vector3 = Vector3.ZERO
		for m in manos:
			var hombro: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sArm" % m[0])
			var hacia: Vector3 = (m[1] as Vector3) - hombro
			var sobra: float = hacia.length() - ALCANCE_MAX * _largo_brazo(sk, String(m[0]))
			if sobra > 0.0:
				var d: Vector3 = hacia.normalized() * sobra
				d.y *= 0.5
				if d.length() > mueve.length():
					mueve = d
		if mueve.length() < 0.002:
			break
		p["cadera"] = (p["cadera"] as Vector3) + mueve
	var i: int = 0
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var obj: Vector3 = (pies_s[i] as Vector3).lerp(pies_a[i] as Vector3, pie.x) + Vector3(0.0, pie.y, 0.0)
		PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l[0], "mixamorig_%sLeg" % l[0], "mixamorig_%sFoot" % l[0], obj, PIES_RODILLA * Vector3(float(l[1]), 1.0, 1.0), true)
		i += 1
	for m in manos:
		_plantar(sk, p, String(m[0]), m[1] as Vector3, m[2] as Vector3, m[3] as Vector3)


## La guardia del vídeo (punto 6 de la revisión del 7/12): asimétrica, puños proyectados hacia delante, un pie adelantado y el peso en la pierna de atrás.
## `cadera`, `torso` y `puno_dy` se suman a los de la guardia (para el hundido del pisotón).
static func _pose_guardia(sk: Skeleton3D, base: Animation, cadera: float, torso: float, puno_dy: float) -> Dictionary:
	var p: Dictionary = _pose_de_pie(sk, base, POSE_BASE_T, GUARDIA_CADERA + cadera, GUARDIA_TORSO + torso, GUARDIA_CABEZA, Vector3(0.22, -0.02, 0.36), true, GUARDIA_CODO, GUARDIA_PUNO_DIR)
	var sd: float = 1.0 if GUARDIA_ADELANTA >= 0.0 else -1.0
	var delante: String = "Left" if sd > 0.0 else "Right"
	var atras: String = "Right" if sd > 0.0 else "Left"
	# pies: abiertos, uno delante y otro detrás, sin mover la cadera; después la cadera se carga sobre la pierna de atrás con los pies quietos
	var pies: Dictionary = {}
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var z: float = GUARDIA_PIE_DELANTE if String(l[0]) == delante else GUARDIA_PIE_ATRAS
		pies[l[0]] = PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l[0]) + Vector3(GUARDIA_PIES * float(l[1]), 0.0, z)
	p["cadera"] = (p["cadera"] as Vector3) + Vector3(-GUARDIA_PESO * sd, 0.0, 0.0)
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var polo: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l[0]) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l[0]) + Vector3(GUARDIA_PIES * float(l[1]), 0.0, 0.0)
		PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l[0], "mixamorig_%sLeg" % l[0], "mixamorig_%sFoot" % l[0], pies[l[0]] as Vector3, polo, true)
	PosesElemental.girar(sk, p, "mixamorig_Spine1", Vector3.UP, GUARDIA_GIRO * sd)
	# puños: el adelantado más delante y metido, el otro más fuera y más bajo
	for l in [[delante, GUARDIA_PUNO_DELANTE], [atras, GUARDIA_PUNO_ATRAS]]:
		var e: Vector3 = Vector3(1.0 if String(l[0]) == "Left" else -1.0, 1.0, 1.0)
		var punto: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sArm" % l[0]) + (l[1] as Vector3) * e + Vector3(0.0, puno_dy, 0.0)
		_plantar(sk, p, String(l[0]), punto, GUARDIA_CODO * e, GUARDIA_PUNO_DIR * e)
	return p


## Abre (o cierra, negativo) cada pie `dx` u hacia fuera sin mover la cadera (IK de piernas).
static func _abrir_pies(sk: Skeleton3D, p: Dictionary, dx: float) -> void:
	if absf(dx) < 0.0005:
		return
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var pie: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l[0])
		var polo: Vector3 = PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l[0]) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l[0]) + Vector3(dx * float(l[1]), 0.0, 0.0)
		PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l[0], "mixamorig_%sLeg" % l[0], "mixamorig_%sFoot" % l[0], pie + Vector3(dx * float(l[1]), 0.0, 0.0), polo, true)


## La fijación (para PosesElemental) de la muñeca `lado` en `punto`, con el codo hacia `codo` y los nudillos hacia `dir`.
static func _fija_mano(lado: String, punto: Vector3, codo: Vector3, dir: Vector3) -> Dictionary:
	return {"raiz": "mixamorig_%sArm" % lado, "medio": "mixamorig_%sForeArm" % lado, "punta": "mixamorig_%sHand" % lado, "objetivo": punto, "polo": codo,
		"hijo": "mixamorig_%sHandMiddle4" % lado, "dir": dir}


## Las fijaciones de los dos pies donde están en la pose `p` (para que no resbalen cuando la cadera sube y baja).
static func _pies_fijos(sk: Skeleton3D, p: Dictionary) -> Array:
	var res: Array = []
	for l in ["Left", "Right"]:
		res.append({"raiz": "mixamorig_%sUpLeg" % l, "medio": "mixamorig_%sLeg" % l, "punta": "mixamorig_%sFoot" % l, "objetivo": PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l),
			"polo": PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l), "conservar": true})
	return res


## Ladea la pose `p` `ladeo`° (positivo = hacia su izquierda), la vuelca `torso`° hacia delante y desplaza la cadera `dx` u hacia ese lado. La cabeza se queda más derecha.
static func _ladear(sk: Skeleton3D, p: Dictionary, ladeo: float, torso: float, dx: float) -> void:
	p["cadera"] = (p["cadera"] as Vector3) + Vector3(dx, 0.0, 0.0)
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, torso)
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.BACK, -ladeo)
	PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.BACK, ladeo * 0.6)


## Lleva la muñeca del lado `lado` («Left»/«Right») al punto `punto` (IK) con el codo hacia `codo` y los nudillos hacia `dir`.
static func _plantar(sk: Skeleton3D, p: Dictionary, lado: String, punto: Vector3, codo: Vector3, dir: Vector3) -> void:
	PosesElemental.ik(sk, p, "mixamorig_%sArm" % lado, "mixamorig_%sForeArm" % lado, "mixamorig_%sHand" % lado, punto, codo)
	PosesElemental.apuntar(sk, p, "mixamorig_%sHand" % lado, "mixamorig_%sHandMiddle4" % lado, dir)


## Los dos brazos a la vez: muñecas en `puno` (del izquierdo; el derecho, en espejo). `relativo`: el punto se mide desde el hombro; si no, es un punto del espacio del esqueleto.
static func _brazos(sk: Skeleton3D, p: Dictionary, puno: Vector3, relativo: bool, codo: Vector3, dir: Vector3) -> void:
	for l in [["Left", 1.0], ["Right", -1.0]]:
		var e: Vector3 = Vector3(float(l[1]), 1.0, 1.0)
		var punto: Vector3 = puno * e
		if relativo:
			punto += PosesElemental.posicion(sk, p, "mixamorig_%sArm" % l[0])
		_plantar(sk, p, String(l[0]), punto, codo * e, dir * e)


## El fotograma `t` de `base` con la cadera `cadera` u más abajo (−) SIN mover los pies (IK de piernas), el tronco girado `torso`°, la cabeza `cabeza`° y los brazos de `_brazos`.
static func _pose_de_pie(sk: Skeleton3D, base: Animation, t: float, cadera: float, torso: float, cabeza: float, puno: Vector3, relativo: bool, codo: Vector3, dir: Vector3) -> Dictionary:
	var p: Dictionary = PosesElemental.muestrear(sk, base, t)
	if absf(cadera) > 0.0005:
		var pies: Array = []
		for l in ["Left", "Right"]:
			pies.append([PosesElemental.posicion(sk, p, "mixamorig_%sFoot" % l), PosesElemental.posicion(sk, p, "mixamorig_%sLeg" % l) - PosesElemental.posicion(sk, p, "mixamorig_%sUpLeg" % l)])
		PosesElemental.subir_cadera(p, cadera)
		var i: int = 0
		for l in ["Left", "Right"]:
			PosesElemental.ik(sk, p, "mixamorig_%sUpLeg" % l, "mixamorig_%sLeg" % l, "mixamorig_%sFoot" % l, (pies[i] as Array)[0] as Vector3, (pies[i] as Array)[1] as Vector3, true)
			i += 1
	PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, torso)
	PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.RIGHT, cabeza)
	_brazos(sk, p, puno, relativo, codo, dir)
	return p


## (anfitrión) Lo que dura el primer plano hasta el rótulo. -1 = que mande SecuenciaJefe.T_PRIMER_PLANO.
func seq_duracion_primer_plano() -> float:
	return maxf(GUION_T_ROTULO - GUION_T_PRIMER_PLANO, 0.1) if _con_guardia() else -1.0


## Pide el tramo `tramo` de GUION al árbol de animación.
func _pedir_tramo(tramo: Array) -> void:
	var c: Combate3D = _c
	if c == null or not is_instance_valid(c) or c.pj == null or c.pj.arbol() == null:
		return
	c._t_anim = 1.0e9                            # `_animar` no le pide nada hasta que se abre el combate (`seq_abrir` lo pone a cero)
	c.pj.set_velocidad_animacion(1.0, false)
	c.pj.arbol().pedir(String(tramo[1]), String(tramo[2]), {"desde": float(tramo[3]), "hasta": float(tramo[4]), "vel": float(tramo[5]), "mezcla": float(tramo[6]), "bucle": int(tramo[7])})   # SIN «reiniciar»: con él `ArbolAnimPj._viajar` corta en seco y la mezcla no se aplica (7/12)
	c.pj.animacion_actual = String(tramo[1]).trim_prefix("idle_")


## Lanza el guion entero (cada tramo a su hora) y el golpe de la guardia.
func _tocar_guion() -> void:
	var c: Combate3D = _c
	if _tw_guardia != null and _tw_guardia.is_valid():
		_tw_guardia.kill()
	_tw_guardia = c.create_tween().set_parallel(true)
	for tramo in GUION:
		if float(tramo[0]) <= 0.0:
			_pedir_tramo(tramo)
		else:
			_tw_guardia.tween_callback(_pedir_tramo.bind(tramo)).set_delay(float(tramo[0]))
	_tw_guardia.tween_callback(func() -> void:
		if TEMBLOR_GUARDIA > 0.0:
			Sensacion3D.temblor_cuerpo_grande(c, TEMBLOR_GUARDIA)
		_marcar_apoyo(POLVO_SENTADO, "pies", -2.0)).set_delay(GUION_T_GOLPE)
	for ap_ in GUION_APOYOS:
		_tw_guardia.tween_callback(_marcar_apoyo.bind(float(ap_[1]), String(ap_[2]), float(ap_[3]))).set_delay(float(ap_[0]))


## Polvo y golpe sordo donde apoya (`cual`: "lado" = el puño del apoyo lateral; "otro" = el otro puño; "dos" = los dos; "pies"). El sitio se lee del hueso en ese instante.
func _marcar_apoyo(radio: float, cual: String, db: float = -9.0) -> void:
	var c: Combate3D = _c
	if c == null or not is_instance_valid(c) or c.pj == null:
		return
	var sks: Array[Node] = (c.pj.get("_modelo") as Node3D).find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var izq: bool = INCORPORA_LADO >= 0.0
	var huesos: Array = []
	match cual:
		"lado": huesos = ["mixamorig_%sHand" % ("Left" if izq else "Right")]
		"otro": huesos = ["mixamorig_%sHand" % ("Right" if izq else "Left")]
		"dos": huesos = ["mixamorig_LeftHand", "mixamorig_RightHand"]
		_: huesos = ["mixamorig_LeftFoot", "mixamorig_RightFoot"]
	for h in huesos:
		var b: int = sk.find_bone(String(h))
		if b < 0:
			continue
		var m: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
		Sensacion3D.polvo(c.mundo, Vector3(m.x, c.position.y, m.z), radio)
	if not _ref_sonando:
		Sfx3D.play(c, "elemental_presentacion_peso", db)


## Pone a sonar el audio del vídeo de referencia desde el instante que corresponde al disparo de la secuencia. Devuelve si suena.
func _tocar_referencia() -> bool:
	var c: Combate3D = _c
	if not SONIDO_REFERENCIA or c == null:
		return false
	var s: AudioStream = null
	if ResourceLoader.exists(SONIDO_REFERENCIA_RUTA):
		s = load(SONIDO_REFERENCIA_RUTA) as AudioStream
	elif FileAccess.file_exists(SONIDO_REFERENCIA_RUTA):
		s = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(SONIDO_REFERENCIA_RUTA))
	if s == null:
		return false
	if _audio_ref == null or not is_instance_valid(_audio_ref):
		_audio_ref = AudioStreamPlayer.new()
		_audio_ref.bus = &"Mundo"     # 7/12 (mezcla A): antes iba a Master y el menú no la bajaba
		c.add_child(_audio_ref)
	_audio_ref.stream = s
	_audio_ref.volume_db = SONIDO_REFERENCIA_DB
	var desde: float = VIDEO_T_GUION - SecuenciaJefe.T_CIERRE      # el guion empieza al acabar el cierre de las bocas
	if desde >= 0.0:
		_audio_ref.play(desde)
	else:
		c.create_tween().tween_callback(_audio_ref.play).set_delay(-desde)
	return true


## Los nudillos quedan plantados al final del despertar. Ambos brazos
## comparten tiempos y objetivos en espejo hasta el contacto con el suelo.
func _crear_golpe_frontera(ap: AnimationPlayer) -> void:
	if ap.has_animation("Elem_GolpeFrontera"):
		return
	var sk := _c.pj._esqueleto()
	var base := ap.get_animation(POSE_BASE_CLIP)
	var apoyo := PosesElemental.muestrear(sk,ap.get_animation("Elem_Despertar"),2.55)
	var carga := _pose_de_pie(sk,base,POSE_BASE_T,-0.09,19,-9,
		Vector3(0.54,0.69,0.82),false,Vector3(0.8,-0.32,-0.41),Vector3(-0.09,-0.56,0.82))
	var sube := _pose_de_pie(sk,base,POSE_BASE_T,0.01,-2,-6,
		Vector3(0.67,1.19,0.68),false,Vector3(0.74,-0.48,-0.42),Vector3(-0.13,0.17,0.92))
	var alza := _pose_de_pie(sk,base,POSE_BASE_T,0.03,-12,-4,
		Vector3(0.52,1.61,0.49),false,Vector3(0.82,0.10,-0.31),Vector3(-0.18,0.53,0.67))
	var golpe := _pose_de_pie(sk,base,POSE_BASE_T,-0.24,61,-36,
		Vector3(0.51,PUNO_SUELO_Y,0.72),false,AGACHADO_CODO,AGACHADO_PUNO_DIR)
	var guardia := _pose_guardia(sk,base,0,0,0)
	var claves := [[0.0,apoyo],[0.40,apoyo],[0.63,carga],[0.86,sube],[1.16,alza],
		[1.30,alza],[1.64,golpe,CURVA_GOLPE,true],[1.84,golpe],[2.25,guardia]]
	ap.get_animation_library("").add_animation("Elem_GolpeFrontera",PosesElemental.clip_de_claves(sk,claves,0.065))


## Al dispararse la secuencia (aún sentado, mientras se cierran las bocas): levanta la cabeza.
func _al_disparar_secuencia() -> void:
	if not _sentado or not _con_guardia():
		return
	var c: Combate3D = _c
	var ap: AnimationPlayer = _ap_pj()
	if ap == null or not ap.has_animation("Elem_SentadoDespierto"):
		return
	# La puerta identifica la arena de la ruta. Los demás mapas conservan su guion.
	var puerta := c.mundo.find_child("jefe1_puerta",true,false) as Node3D
	if not secuencia.corta and puerta != null and c.get_viewport().get_camera_3d() != null:
		_crear_golpe_frontera(ap)
		secuencia.frontera = preload("res://enemigos/intro_frontera.gd").new()
		secuencia.add_child(secuencia.frontera)
		secuencia.frontera.preparar(c, puerta)
		return
	_ref_sonando = _tocar_referencia()
	var tw: Tween = c.create_tween()
	tw.tween_interval(DESPIERTA_T)
	tw.tween_callback(func() -> void:
		if _sentado and c.pj != null and c.pj.arbol() != null:
			c.pj.arbol().pedir("idle_despierto", "Elem_SentadoDespierto", {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "mezcla": DESPIERTA_MEZCLA}))   # sin «reiniciar»: la cabeza sube con la mezcla, no de golpe
	if LUCES:
		if _luces.is_empty():
			_luces = crear_luces(c.pj.get("_modelo") as Node3D)
		var tl: Tween = c.create_tween()
		tl.tween_interval(LUZ_T)
		tl.tween_method(func(v: float) -> void: poner_luces(_luces, v), 0.0, LUZ_PICO, LUZ_SUBE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tl.tween_interval(LUZ_AGUANTA)
		tl.tween_method(func(v: float) -> void: poner_luces(_luces, v), LUZ_PICO, LUZ_RESTO, LUZ_BAJA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Los destellos de ojos y gema del `modelo` (apagados): [MeshInstance3D, …]. Estática para que la usen también las herramientas de captura.
static func crear_luces(modelo: Node3D) -> Array:
	var res: Array = []
	if modelo == null:
		return res
	var sks: Array[Node] = modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return res
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var esp: Vector3 = Vector3(-1.0, 1.0, 1.0)
	for d in [["mixamorig_Head", LUZ_OJO, LUZ_OJO_TAM, LUZ_OJO_NORMAL], ["mixamorig_Head", LUZ_OJO * esp, LUZ_OJO_TAM, LUZ_OJO_NORMAL * esp], ["mixamorig_Spine2", LUZ_GEMA, LUZ_GEMA_TAM, LUZ_GEMA_NORMAL]]:
		if sk.find_bone(String(d[0])) < 0:
			continue
		var ba := BoneAttachment3D.new()
		ba.bone_name = String(d[0])
		sk.add_child(ba)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(d[2])
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _shader_luz()
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("color", Color(LUZ_COLOR.r, LUZ_COLOR.g, LUZ_COLOR.b, 0.0))
		m.set_shader_parameter("normal_local", (d[3] as Vector3).normalized())
		m.set_shader_parameter("cara", Vector2(LUZ_CARA_DESDE, LUZ_CARA_HASTA))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = d[1] as Vector3
		mi.visible = false
		ba.add_child(mi)
		res.append(mi)
	return res


## Intensidad `v` (0 = apagados) de los destellos de `crear_luces`.
static func poner_luces(luces: Array, v: float) -> void:
	for l in luces:
		if not is_instance_valid(l):
			continue
		var mi: MeshInstance3D = l as MeshInstance3D
		mi.visible = v > 0.005
		(mi.material_override as ShaderMaterial).set_shader_parameter("color", Color(LUZ_COLOR.r * v, LUZ_COLOR.g * v, LUZ_COLOR.b * v, clampf(v, 0.0, 1.0)))


static var _shader_luz_cache: Shader = null
## El destello: billboard aditivo SIN prueba de profundidad (los ojos están hundidos en la cara y la propia cabeza se lo comería) que se apaga cuando su cara
## (`normal_local`, en el espacio del hueso) deja de mirar a la cámara.
static func _shader_luz() -> Shader:
	if _shader_luz_cache == null:
		_shader_luz_cache = Shader.new()
		_shader_luz_cache.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec4 color : source_color = vec4(0.5, 1.0, 0.3, 0.0);
uniform vec3 normal_local = vec3(0.0, 0.0, 1.0);
uniform vec2 cara = vec2(0.2, 0.45);
varying float mira;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(normal_local, 0.0)).xyz);
	vec3 a_cam = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	mira = smoothstep(cara.x, cara.y, dot(n, a_cam));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = color.rgb * t.rgb;
	ALPHA = color.a * t.a * mira;
}
"""
	return _shader_luz_cache


func _clips_sentado() -> Array:
	return SENTADO_PAREJAS[clampi(SENTADO_PAREJA, 0, SENTADO_PAREJAS.size() - 1)]


func _ap_pj() -> AnimationPlayer:
	return _c.pj.get("_ap") as AnimationPlayer if _c.pj != null else null


## Sienta al jefe en su casilla (bucle del clip sentado, una roca baja detrás si la pareja la lleva). false si faltan los clips.
func _sentar() -> bool:
	var c: Combate3D = _c
	var ap: AnimationPlayer = _ap_pj()
	var par: Array = _clips_sentado()
	if ap == null or c.pj.arbol() == null or not ap.has_animation(String(par[0])) or not ap.has_animation(String(par[1])):
		return false
	if GUARDIA:
		_crear_poses()                               # 7/12: antes de sentarlo, para que el bucle sentado ya esté retrasado (SENTADO_ATRAS)
	c.pj.set_velocidad_animacion(1.0, false)
	c.pj.rotation.y = deg_to_rad(SENTADO_GIRO)
	c.pj.arbol().pedir("idle_sentado", String(par[0]), {"bucle": Animation.LOOP_LINEAR, "vel": 1.0, "reiniciar": true})
	c.pj.animacion_actual = "sentado"
	_durmiendo = true
	_sentado = true
	_escala_base = c.pj.scale
	c.respingo = Vector3.ZERO
	c._t_anim = 1.0e9
	if bool(par[2]):
		_roca = PiezaBosque3D.crear(ROCA_PIEZA)
		if _roca != null:
			c.mundo.add_child(_roca)
			var atras: Vector3 = -Vector3(sin(c.pj.rotation.y), 0.0, cos(c.pj.rotation.y)) * ROCA_DETRAS
			_roca.position = Vector3(c.position.x + atras.x, Terreno3D.y_pies(Terreno3D.celda_de(c.position)), c.position.z + atras.z)
			_roca.scale = Vector3.ONE * ROCA_ESCALA
			_roca.rotation.y = deg_to_rad(SENTADO_GIRO) + 0.4
	return true


## (anfitrión) Lo que dura el levantarse en la secuencia: el clip de levantarse de la pareja (tope T_LEVANTARSE_MAX). -1 = que mande SecuenciaJefe.T_APARICION (los demás modos).
func seq_duracion_aparicion() -> float:
	if modo_aparicion != "sentado":
		return -1.0
	if _con_guardia():
		return GUION_T_PRIMER_PLANO              # 6/12: con guion, la aparición acaba cuando la cámara cierra el zoom
	var ap: AnimationPlayer = _ap_pj()
	var par: Array = _clips_sentado()
	if ap == null or not ap.has_animation(String(par[1])):
		return -1.0
	var largo_tramo: float = (float(par[4]) if float(par[4]) > 0.0 else ap.get_animation(String(par[1])).length) - float(par[3])
	return minf(largo_tramo, T_LEVANTARSE_MAX)

func _congelar_pose() -> void:
	var c: Combate3D = _c
	c._t_anim = 1.0e9                            # `_animar` no le pide nada mientras duerme
	c.anim_orden = ""                            # ni un «hit» pendiente
	if not _sentado:
		c.pj.set_velocidad_animacion(0.0)        # clip congelado en su primer instante (tumbado); sentado respira con su propio clip


## Cada fotograma mientras duerme: pose congelada, respiración (escala del modelo), «Z» y el golpe que lo despierta.
func _tick_dormido(delta: float, caida: float) -> void:
	var c: Combate3D = _c
	_congelar_pose()
	_t_resp += delta
	if not _sentado:
		var k: float = 1.0 + DORMIDO_RESPIRA * sin(TAU * _t_resp / DORMIDO_T_RESPIRA)
		c.pj.scale = _escala_base * Vector3(1.0, k, 1.0)
	if DORMIDO_Z and not _sentado:
		_t_z -= delta
		if _t_z <= 0.0:
			_t_z = DORMIDO_T_Z
			_lanzar_z()
	if caida > 0.0 and secuencia != null:
		c.health += caida                        # el golpe no le hace daño: solo lo despierta
		_vida_previa = c.health
		secuencia.despertar()


## Una «Z» que sube y se desvanece sobre su cabeza (Label3D con billboard).
func _lanzar_z() -> void:
	var c: Combate3D = _c
	var l := Label3D.new()
	l.text = "Z"
	l.font_size = 96
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.85, 0.92, 1.0, 0.0)
	l.outline_modulate = Color(0.1, 0.12, 0.25, 0.0)
	l.outline_size = 12
	l.no_depth_test = true
	c.mundo.add_child(l)
	var p0: Vector3 = c.position + Vector3(0.0, DORMIDO_Z_ALTO, 0.0) + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	l.position = p0
	_zetas.append(l)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "position:y", p0.y + 1.4, 2.2)
	tw.parallel().tween_property(l, "modulate:a", 0.9, 0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.9, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(1.3)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.9).set_delay(1.3)
	tw.tween_callback(l.queue_free)


## Deja de estar dormido (se levanta o se reconfigura): escala y animación normales.
func _despertar_pose() -> void:
	if not _durmiendo:
		return
	_durmiendo = false
	_sentado = false
	# Las «Z» que aún flotan se quitan: que no sigan sobre él mientras se levanta (su tween se va con el nodo).
	for z in _zetas:
		if is_instance_valid(z):
			(z as Node).queue_free()
	_zetas.clear()
	var c: Combate3D = _c
	c.pj.scale = _escala_base
	c.pj.set_velocidad_animacion(1.0)
	c._t_anim = 0.0


## (pruebas y herramientas) Vuelve a dejar al jefe esperando en otro modo de aparición (por si el mapa lo trae en otro). Colóquese antes donde se quiera que espere.
func reconfigurar(modo: String) -> void:
	_despertar_pose()
	if _monticulo != null and is_instance_valid(_monticulo):
		_monticulo.queue_free()
	_monticulo = null
	if _roca != null and is_instance_valid(_roca):
		_roca.queue_free()
	_roca = null
	_c.respingo = Vector3.ZERO
	_c.pj.visible = true
	_c.pj.animacion_actual = ""
	modo_aparicion = modo
	seq_preparar(secuencia != null and secuencia.corta)


## El montículo provisional: arbustos y raíces del bosque (PiezaBosque3D) apilados en su casilla. Si faltan las láminas, una enredadera normal viva (vale como provisional).
func _crear_monticulo() -> Node3D:
	var c: Combate3D = _c
	var raiz := Node3D.new()
	raiz.name = "MonticuloJefe"
	c.mundo.add_child(raiz)
	raiz.position = Vector3(c.position.x, Terreno3D.y_pies(Terreno3D.celda_de(c.position)), c.position.z)
	var n: int = 0
	for d in MONTICULO_PIEZAS:
		var m: MeshInstance3D = PiezaBosque3D.crear(String(d[0]))
		if m == null:
			continue
		m.position = d[1]
		m.scale = Vector3.ONE * float(d[2])
		m.rotation.y = float(d[3])
		raiz.add_child(m)
		n += 1
	if n == 0:
		var e := Enredadera3D.new()
		raiz.add_child(e)
		e.preparar(c.mundo.get("_fx") as Vfx3D, 2.0)
		e.brotar()
	return raiz


## (anfitrión) Dónde mira la cámara en el primer plano: el centro del cuerpo del jefe.
func seq_foco_camara() -> Vector3:
	return _c.position + Vector3(0.0, _c.altura * (GUION_FOCO_ALTO if _con_guardia() else 0.55), 0.0)


## (anfitrión) Zoom del primer plano. -1 = el de SecuenciaJefe. Con el guion, más abierto: que se vean pies y puños hasta que acaba la guardia.
func seq_zoom_primer_plano() -> float:
	return GUION_ZOOM_PRIMER_PLANO if _con_guardia() else -1.0


## (anfitrión) Sale del suelo en `dur` s con polvo y temblor; el montículo desaparece a la vez. «suelo»: el modelo sube desde debajo del suelo. «muerte»: el clip `death` al revés.
## EB18 B: el brote acompaña al cierre; los apoyos de peso se sincronizan con la aparición.
func seq_sonido_cierre(fuerte: bool) -> bool:
	Sfx3D.play(_c, "elemental_presentacion_raices", 0.0 if fuerte else -4.0)
	return true

func seq_aparecer(dur: float) -> void:
	var c: Combate3D = _c
	if c.pj == null:
		return
	c.pj.visible = true
	Sensacion3D.polvo(c.mundo, c.position, POLVO_SENTADO if modo_aparicion == "sentado" else POLVO_APARICION)
	Sensacion3D.temblor_cuerpo_grande(c, TEMBLOR_APARICION)
	Sfx3D.play(c, "elemental_presentacion_peso")
	if _tw_aparicion != null and _tw_aparicion.is_valid():
		_tw_aparicion.kill()
	_tw_aparicion = c.create_tween()
	c._t_anim = dur + 0.1                        # que `_animar` no lo pase a idle a mitad de la subida
	if _durmiendo:
		_despertar_pose()
		c._t_anim = dur + 0.1
	if modo_aparicion == "sentado":
		c.respingo = Vector3.ZERO
		c.pj.animacion_actual = ""
		c.pj.set_velocidad_animacion(1.0, false)
		var par: Array = _clips_sentado()
		var ap: AnimationPlayer = _ap_pj()
		if _con_guardia():
			# 6/12: el guion entero (incorporarse, agachado, erguirse, guardia): ver GUION. No pasa por el idle hasta que se abre el combate.
			_tocar_guion()
		else:
			var largo: float = (float(par[4]) if float(par[4]) > 0.0 else ap.get_animation(String(par[1])).length) - float(par[3])
			c.pj.arbol().pedir("idle_incorpora", String(par[1]), {"bucle": Animation.LOOP_NONE, "vel": largo / maxf(dur, 0.1), "mezcla": float(par[5]), "reiniciar": true, "desde": float(par[3]), "hasta": float(par[4])})
			c.pj.animacion_actual = "incorpora"
			# Al acabar el clip se mezcla despacio con el idle de pie (el último fotograma del levantarse no es la pose del idle: sin esto, un tirón).
			_tw_aparicion.tween_callback(func() -> void:
				c.pj.arbol().pedir("idle", "idle", {"mezcla": SENTADO_MEZCLA_IDLE})
				c.pj.animacion_actual = "idle"
				c._t_anim = 0.0).set_delay(dur)
	if modo_aparicion == "muerte" or modo_aparicion == "dormido":
		c.respingo = Vector3.ZERO
		c.pj.animacion_actual = ""
		c.pj.set_velocidad_animacion(1.0)
		if c.pj.jugar_invertido("death", dur) <= 0.0:
			modo_aparicion = "suelo"             # sin clip `death` (o sin árbol): se sube desde el suelo
			c.respingo = Vector3(0.0, -(c.altura + HUNDIMIENTO_EXTRA), 0.0)
	if modo_aparicion == "suelo":
		_tw_aparicion.tween_property(c, "respingo:y", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tw_aparicion.tween_interval(dur)
	if modo_aparicion != "sentado":
		_tw_aparicion.parallel().tween_callback(func() -> void: Sensacion3D.polvo(c.mundo, c.position, POLVO_APARICION * 0.7)).set_delay(dur * 0.5)
	if _monticulo != null and is_instance_valid(_monticulo):
		var mt: Node3D = _monticulo
		_monticulo = null
		var tm: Tween = mt.create_tween()
		tm.tween_property(mt, "scale", Vector3.ONE * 0.05, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tm.parallel().tween_property(mt, "position:y", mt.position.y - 0.6, dur)
		tm.tween_callback(mt.queue_free)


## (anfitrión) Gira hacia la jugadora (cada fotograma mientras dura el primer plano).
func seq_mirar(delta: float) -> void:
	var c: Combate3D = _c
	if c.jugador == null or not is_instance_valid(c.jugador) or c.pj == null:
		return
	var d: Vector3 = c.jugador.position - c.position
	d.y = 0.0
	if d.length() < 0.01:
		return
	c.mirada = d.normalized()
	c.pj.mirar(c.mirada, delta)


## (anfitrión) El rótulo con los tiempos de la secuencia (entra / se queda / sale, en s). Cuenta como «presentado».
func seq_rotulo(entra: float, dura: float, sale: float) -> void:
	_presentado = true
	titulos_mostrados += 1
	PlayLog.event("elemental_jefe_presentacion", {"epiteto": epiteto, "secuencia": true})
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.mostrar_titulo(entra, dura, sale)


## (anfitrión) Abre el combate: la cámara pasa al encuadre de combate (suave), barra, ya no está quieto y su primera acción es un ataque: las RAÍCES bajo la jugadora (recarga a cero y objetivo
## puesto: `_quiere_raices` las lanza en cuanto toque). `corta`: la versión corta (no se había hundido ni hay primer plano).
func seq_abrir(_corta: bool) -> void:
	var c: Combate3D = _c
	_abierta = true
	if _tw_guardia != null and _tw_guardia.is_valid():
		_tw_guardia.kill()                       # si aún estaba abriendo la guardia, el combate manda
	c.monitorable = true
	c.quieto = false
	c._t_anim = 0.0
	if c.pj != null:
		c.pj.animacion_actual = ""
		c.pj.visible = true
	c.respingo = Vector3.ZERO
	if c.jugador != null and is_instance_valid(c.jugador):
		c.objetivo = c.jugador
		c.estado = "persigue"
		c.vista_perdida = 0.0
		c.ultima_pos = c.jugador.position
	c._cd_raices = T_PRIMERAS_RAICES             # su primera acción: las raíces (con su aviso), pero no en el mismo instante en que ella recupera el control
	_t_alerta = T_ALERTA_APERTURA
	_a_camara(true)
	if secuencia != null and secuencia.frontera != null:
		_margen_entrada = 1.0
		_encuadrar_frontera = true
		c._t_anim = _margen_entrada
		return
	if is_instance_valid(c.jugador) and c._dist(c.jugador.position) > Combate3D.ELEM_CONJURO_MAX:
		var frente: Vector3 = c.jugador.position - c.position
		frente.y = 0.0
		c.mirada = frente.normalized()
		c.pj.mirar(c.mirada, 1.0)
		c._conjurar()
		c._cd_raices = maxf(c._cd_raices, c._t_conjuro + 0.6)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Fases
# ---------------------------------------------------------------------------------------------------------------------

func _preparar_corteza() -> void:
	if is_instance_valid(corteza) or not is_instance_valid(_c.pj) or _c.pj._modelo == null:
		return
	var piel := Corteza.new()
	if not piel.montar(_c.pj):
		piel.free()
		return
	corteza = piel
	corteza.name = "CortezaXiganton"
	_c.add_child(corteza)


func _actualizar_fase() -> void:
	var fr: float = _fraccion()
	var nueva: int = 3 if fr < F3_VIDA else (2 if fr < F2_VIDA else 1)
	nueva = maxi(nueva, mini(3, 1 + heridas))
	if nueva <= fase:
		return                                   # las fases solo avanzan: beber no lo devuelve a la anterior
	fase = nueva
	if is_instance_valid(corteza):
		# Las grietas ya emiten luz. Conservar las llamas sin tapar la madera.
		_c.set_meta(&"intensidad_capa_fuego", 0.48 if fase == 2 else 0.26)
	_c.texto("El bosque despierta" if fase == 2 else "Última brasa", Color(0.95, 0.8, 0.45), 0.3)
	PlayLog.event("elemental_jefe_fase", {"fase": fase, "vida": snappedf(_c.health, 0.1)})
	if fase >= 2:
		_quiere = true                           # cruzar el umbral lo manda a beber (si hay agua)
		_t_charca = 0.0
	if fase >= 3:
		_abandonar("última brasa")
		_quiere = false
		_c._cd_raices = minf(_c._cd_raices, Combate3D.ELEM_RAICES_CD * RAICES_CD_F3)
	fase_cambiada.emit(fase)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Charcas
# ---------------------------------------------------------------------------------------------------------------------

## Radio de su cuerpo (el mismo que usa `Combate3D._cabe_con_cuerpo`).
func _radio() -> float:
	return 0.7 * _c.altura / Combate3D.ELEM_ALTO_REF


## Distancia (en el suelo) de `p` al rectángulo de la casilla `celda`.
func _distancia_a_celda(p: Vector3, celda: Vector2i) -> float:
	var cas: float = Terreno3D.casilla
	var x0: float = float(celda.x) * cas
	var z0: float = float(celda.y) * cas
	var dx: float = maxf(maxf(x0 - p.x, p.x - (x0 + cas)), 0.0)
	var dz: float = maxf(maxf(z0 - p.z, p.z - (z0 + cas)), 0.0)
	return Vector2(dx, dz).length()


func _llegado(desde: Vector3, celda: Vector2i) -> bool:
	return _distancia_a_celda(desde, celda) <= _radio() + MARGEN_BEBER


## ¿Puede ir en línea recta hasta beber en `celda`? Comprueba cada PASO_COMPROBAR u con las mismas reglas con las que anda (`_puede_estar_desde`).
func _camino_libre(celda: Vector2i) -> bool:
	var c: Combate3D = _c
	var meta: Vector3 = Terreno3D.centro_de(celda, c.position.y)
	var largo: float = Vector2(meta.x - c.position.x, meta.z - c.position.z).length()
	var pasos: int = maxi(1, int(ceil(largo / PASO_COMPROBAR)))
	var previo: Vector3 = c.position
	for i in range(1, pasos + 1):
		var s: Vector3 = Vector3(lerpf(c.position.x, meta.x, float(i) / float(pasos)), c.position.y, lerpf(c.position.z, meta.z, float(i) / float(pasos)))
		if _llegado(s, celda):
			return true
		if not c._puede_estar_desde(previo, s, false, false):
			return false
		previo = s
	return true


## Busca la casilla de agua más cercana a la que llegue en línea recta. Devuelve false (y `sin_agua = true`) si no hay ninguna.
func _planear() -> bool:
	var c: Combate3D = _c
	var lado: int = Terreno3D.lado_del_mapa()
	var yo: Vector2i = Terreno3D.celda_de(c.position)
	var cand: Array = []
	for y in range(maxi(0, yo.y - RADIO_BUSQUEDA_CAS), mini(lado, yo.y + RADIO_BUSQUEDA_CAS + 1)):
		for x in range(maxi(0, yo.x - RADIO_BUSQUEDA_CAS), mini(lado, yo.x + RADIO_BUSQUEDA_CAS + 1)):
			var q := Vector2i(x, y)
			if Terreno3D.es_agua(q):
				cand.append([_distancia_a_celda(c.position, q), q])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var probadas: int = 0
	for k in cand:
		if probadas >= MAX_CANDIDATAS:
			break
		probadas += 1
		if _camino_libre(k[1] as Vector2i):
			celda_charca = k[1] as Vector2i
			sin_agua = false
			return true
	sin_agua = true
	return false


## ¿Está yendo a beber (o bebiendo)? Combate3D le deja la IA aunque de camino pierda de vista a la jugadora («busca»).
func en_marcha() -> bool:
	return estado != Modo.LIBRE


## Lo llama `Combate3D._ia` en «persigue»: devuelve true si él lleva el movimiento este fotograma (va hacia la charca) y false si sigue la IA de siempre.
func ia(delta: float, vel: float) -> bool:
	var c: Combate3D = _c
	if _margen_entrada > 0.0:
		_margen_entrada = maxf(0.0,_margen_entrada-delta)
		c.moviendo = 0
		if _margen_entrada <= 0.0 and is_instance_valid(c.jugador):
			seq_mirar(1.0)
			c._conjurar()
			c._cd_raices = maxf(c._cd_raices,c._t_conjuro+0.6)
		return true
	if anclado() and is_instance_valid(c.jugador) and c._dist(c.jugador.position) > Combate3D.RADIO_SOLTAR:
		c.moviendo = 0
		_parar_pesado()
		return true
	if _t_alerta > 0.0 and estado == Modo.LIBRE and c.jugador != null and is_instance_valid(c.jugador):
		# 1/12 (Pablo, apertura de la presentación): ella puede estar más lejos de RADIO_SOLTAR (la fila de disparo está a ~11,5 u): sin esto la perdería de vista en el acto y volvería a casa.
		# Durante T_ALERTA_APERTURA s, o hasta que esté a tiro de su IA de siempre, la sigue andando hacia ella (y las raíces, con recarga a cero, salen en cuanto la tenga a RADIO_SOLTAR).
		_t_alerta -= delta
		if c._dist(c.jugador.position) > Combate3D.RADIO_SOLTAR - 1.0:
			c.objetivo = c.jugador
			c.estado = "persigue"
			c.vista_perdida = 0.0
			var d_a: Vector3 = c.jugador.position - c.position
			d_a.y = 0.0
			var dir_a: Vector3 = d_a.normalized()
			c.mirada = dir_a
			c._carga = 0.0
			c.moviendo = 1
			c._v_avance = c.v_base("run") * vel
			c._modo_marcha = ""
			c._mover_paso(dir_a * c._v_avance * delta, false, false)
			return true
		_t_alerta = 0.0
	if estado == Modo.LIBRE:
		if fase != 2 or not _quiere:
			return false
		if not _planear():
			_quiere = false                      # sin agua (o sin camino): nada raro; lo vuelve a intentar dentro de T_IR_A_CHARCA s
			_t_charca = 0.0
			return false
		estado = Modo.A_CHARCA
		_t_camino = 0.0
		_t_atasco = 0.0
		c.texto("¡Va a beber!", Color(0.45, 0.8, 1.0), 0.3)
		PlayLog.event("elemental_jefe_va_a_beber", {"celda": [celda_charca.x, celda_charca.y], "vida": snappedf(c.health, 0.1)})
	if estado != Modo.A_CHARCA:
		return estado == Modo.BEBIENDO
	_t_camino += delta
	if _t_camino > T_CAMINATA_MAX:
		_abandonar("tarda")
		return false
	var muros: Dictionary = celdas_de_muro_de_fuego()
	if _llegado(c.position, celda_charca):
		if _muro_en_el_trago(muros):
			_no_puede_beber()                    # un muro de fuego cubre la charca o el sitio donde bebe: se queda ahí plantado hasta que se apague (o se canse)
			c.moviendo = 0
			return true
		_empezar_a_beber()
		return true
	var meta: Vector3 = Terreno3D.centro_de(celda_charca, c.position.y)
	var d: Vector3 = meta - c.position
	d.y = 0.0
	var dir: Vector3 = d.normalized()
	c.mirada = dir
	c._carga = 0.0
	if not muros.is_empty() and not muros.has(Terreno3D.celda_de(c.position)) and muros.has(Terreno3D.celda_de(c.position + dir * (_radio() + FRENO_MURO))):
		c.moviendo = 0                           # frenado delante del muro de fuego: no lo cruza por su propio pie
		_t_atasco = 0.0
		_no_puede_beber()
		return true
	c.moviendo = 1                               # el elemental anda siempre (no tiene clip de correr)
	c._v_avance = c.v_base("run") * vel
	c._modo_marcha = ""
	var antes: Vector3 = c.position
	c._mover_paso(dir * c._v_avance * delta, false, false)
	if antes.distance_to(c.position) < c._v_avance * delta * 0.25:
		_t_atasco += delta
		if _t_atasco > T_ATASCO:
			_abandonar("atascado")
			return false
	else:
		_t_atasco = 0.0
	return true


func _empezar_a_beber() -> void:
	var c: Combate3D = _c
	estado = Modo.BEBIENDO
	var meta: Vector3 = Terreno3D.centro_de(celda_charca, c.position.y)
	var d: Vector3 = meta - c.position
	d.y = 0.0
	if d.length() > 0.01:
		c.mirada = d.normalized()
	c.moviendo = 0
	c._ataque = T_BEBER + 0.05                   # el mismo bloqueo que el conjuro: ni anda ni pega mientras bebe
	c._t_anim = T_BEBER + 0.05
	c.anim_orden = "cast"
	c._ataque_id += 1
	_id_ataque = c._ataque_id
	_t_beber = T_BEBER
	c.get_node("SonidoElemental").call("empezar_bebida")


## Mientras va a beber o bebe: ¿algo lo interrumpe?
func cortar_bebida() -> void:
	if estado == Modo.BEBIENDO:
		_abandonar("flecha de fuego")
		_c._aturdido_v2 = true
		_c._aturdir(1.2)


func _vigilar_charca(delta: float, caida: float) -> void:
	var c: Combate3D = _c
	if c.stun_timer > 0.0 or c.congelado > 0.0 or c._fase_empuje != Combate3D.FASE_NINGUNA or c.interrupcion > 0.0:
		_abandonar("aturdido")
		return
	if caida >= DANO_ABANDONA:
		_abandonar("golpe")
		return
	if estado == Modo.A_CHARCA:
		if c.estado != "persigue" and c.estado != "busca":
			_abandonar("sin objetivo")             # la perdió del todo (vuelve a casa)
		return
	# BEBIENDO
	if c._ataque_id != _id_ataque:
		_abandonar("cortado")                    # algo canceló el clip (`_cancelar_ataque` cambia el id)
		return
	_t_beber -= delta
	if _t_beber <= 0.0:
		if _muro_en_el_trago(celdas_de_muro_de_fuego()):
			_no_puede_beber()
			_abandonar("muro de fuego")          # le han puesto el muro mientras bebía: no se cura
			return
		estado = Modo.LIBRE
		_quiere = false
		_t_charca = 0.0
		charcas_bebidas += 1
		c.get_node("SonidoElemental").call("parar_bebida")
		c._agua_elemental()                      # cura ELEM_CURA_AGUA y crece la primera vez
		PlayLog.event("elemental_jefe_bebe", {"vida": snappedf(c.health, 0.1), "celda": [celda_charca.x, celda_charca.y]})


func _abandonar(motivo: String) -> void:
	if estado == Modo.LIBRE:
		return
	var c: Combate3D = _c
	var bebiendo: bool = estado == Modo.BEBIENDO
	c.get_node("SonidoElemental").call("parar_bebida")
	estado = Modo.LIBRE
	_quiere = false
	_t_charca = 0.0                              # no insiste hasta dentro de T_IR_A_CHARCA s
	abandonos += 1
	if bebiendo:
		c._cancelar_ataque()
		c.texto("¡Interrumpido!", Color(0.9, 0.9, 1.0), 0.3)
	PlayLog.event("elemental_jefe_abandona_charca", {"motivo": motivo})


# ---------------------------------------------------------------------------------------------------------------------
#  4 · Muro de fuego
# ---------------------------------------------------------------------------------------------------------------------

## Las casillas de los muros de fuego vivos de la jugadora (Dictionary Vector2i -> true): la zona del `muro_geo` de fuego (`sin_dano_propio`: el flag que solo ponen los muros de la
## jugadora, no las explosiones de una flecha ni las zonas ajenas) y la solidez de una barrera de fuego. No cuentan el suelo quemado ni las llamas de las enredaderas.
func celdas_de_muro_de_fuego() -> Dictionary:
	var r: Dictionary = {}
	var l: Lanzador3D = _c.lanz
	if l == null or not is_instance_valid(l):
		return r
	for z in l._zonas_v2:
		if is_instance_valid(z) and not (z as Node).is_queued_for_deletion() and String(z.elemento) == "fuego" and bool(z.sin_dano_propio) and float(z.vida) > 0.0 and not z.has_meta("toque") and (z.muro == null or z.tramo > 0.0):
			r.merge(z.celdas)
	for s in l._solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and String(s.elemento) == "fuego" and not s.retraida():
			r.merge(s.celdas)
	return r


## ¿Hay una casilla de `muros` en la recta de `a` a `b` (sin contar la de `a`)? Se muestrea a un cuarto de casilla.
func _muro_entre(muros: Dictionary, a: Vector3, b: Vector3) -> bool:
	if muros.is_empty():
		return false
	var inicio: Vector2i = Terreno3D.celda_de(a)
	var pasos: int = maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length() / (Terreno3D.casilla * 0.25)))
	for i in range(1, pasos + 1):
		var cq: Vector2i = Terreno3D.celda_de(a.lerp(b, float(i) / float(pasos)))
		if cq != inicio and muros.has(cq):
			return true
	return false


## ¿Un muro de fuego le impide beber? Si cubre la casilla de la charca, la suya o alguna de la recta entre las dos (donde bebe).
func _muro_en_el_trago(muros: Dictionary) -> bool:
	if muros.is_empty():
		return false
	var c: Combate3D = _c
	return muros.has(celda_charca) or muros.has(Terreno3D.celda_de(c.position)) or _muro_entre(muros, c.position, Terreno3D.centro_de(celda_charca, c.position.y))


func _no_puede_beber() -> void:
	if _cd_texto_beber > 0.0:
		return
	no_pudo_beber += 1                           # una vez por aviso (no por fotograma)
	_cd_texto_beber = T_TEXTO_ENREDADERA
	_c.texto("¡No puede beber!", Color(1.0, 0.55, 0.25), 0.3)
	PlayLog.event("elemental_jefe_no_bebe", {"motivo": "muro de fuego"})


## ¿Esta enredadera suya no lo cura porque un muro de fuego corta la recta entre los dos? (su tirante se corta mientras tanto). Vale con el muro puesto sobre ella o entre medias.
func enredadera_cortada(vid: Enredadera3D) -> bool:
	if vid == null or not is_instance_valid(vid):
		return false
	var muros: Dictionary = celdas_de_muro_de_fuego()
	if muros.is_empty():
		return false
	var p: Vector3 = vid.global_position
	return muros.has(Terreno3D.celda_de(p)) or _muro_entre(muros, _c.position, p)


func _contacto_muro(p: Vector3, radio: float) -> bool:
	for z: Lanzador3D.ZonaV2 in _c.lanz._zonas_v2:
		if not is_instance_valid(z) or z.is_queued_for_deletion() or z.elemento != "fuego" or not z.sin_dano_propio or z.vida <= 0.0:
			continue
		if z.muro != null:
			if z.toca_muro(p, radio, radio * 2.0):
				return true
			continue
		if z.has_meta("toque"):
			continue
		for o in [Vector3.ZERO, Vector3.RIGHT * radio, Vector3.LEFT * radio, Vector3.FORWARD * radio, Vector3.BACK * radio]:
			if z.celdas.has(Terreno3D.celda_de(p + o)):
				return true
	for sol in _c.lanz._solideces_v2:
		if is_instance_valid(sol) and not sol.is_queued_for_deletion() and sol.elemento == "fuego" and not sol.retraida():
			for o in [Vector3.ZERO, Vector3.RIGHT * radio, Vector3.LEFT * radio, Vector3.FORWARD * radio, Vector3.BACK * radio]:
				if sol.celdas.has(Terreno3D.celda_de(p + o)):
					return true
	return false


func _vigilar_muro_de_fuego() -> void:
	var c: Combate3D = _c
	var celdas: Dictionary = celdas_de_muro_de_fuego()
	if celdas.is_empty():
		return
	# El muro quema las enredaderas que cubre (la zona golpea lo que está en sus casillas, pero la enredadera no es un Reactivo3D).
	for v in c._vides:
		if is_instance_valid(v) and (v as Enredadera3D).fase in [Enredadera3D.Fase.VIVA, Enredadera3D.Fase.BROTANDO] \
				and _contacto_muro((v as Node3D).global_position, 0.35):
			(v as Enredadera3D).quemar()
	if _cd_muro > 0.0 or c.congelado > 0.0:
		return
	if _contacto_muro(c.global_position, _radio() * 0.8):
		_aturdir_por_muro()


func _aturdir_por_muro() -> void:
	var c: Combate3D = _c
	_cd_muro = T_RECARGA_MURO
	aturdidos_por_muro += 1
	c.prender_por_contacto()                     # se prende (quemando) si puede: mojado o congelado no
	_abandonar("muro")
	c._aturdir_barrera()                         # el mismo aturdimiento de la barrera (`_aturdido_v2`, ELEM_BARRERA_ATURDE s)
	PlayLog.event("elemental_jefe_muro_fuego", {"s": Combate3D.ELEM_BARRERA_ATURDE})


# ---------------------------------------------------------------------------------------------------------------------
#  5 · F3: raíces y enredaderas
# ---------------------------------------------------------------------------------------------------------------------

## × la recarga de las raíces (0,5 en F3).
func k_raices_cd() -> float:
	return RAICES_CD_F3 if fase >= 3 else 1.0


## Completa las tres raíces si alguna no pudo brotar en el conjuro anterior.
func n_enredaderas(_base: int) -> int:
	return RAICES_NUCLEO - raices_quemadas - _brasas.size()


## Los puntos se reservan al levantar los brazos. El aviso y la colisión
## usan la misma posición, incluso si la jugadora se mueve durante el gesto.
const Semilla := preload("res://enemigos/semilla_xiganton.gd")
var _plantadas: Array[Semilla] = []
var _siembra: Array[Dictionary] = []
var _id_siembra := -1
var _reloj_siembra := 0.0
const PASO_BROTES := 0.22


## Ambos conjuros comparten el momento de brote, pero se distinguen
## desde la primera pose. El lanzamiento coincide con la salida de las manos.
const SOLTAR := 0.46
const IMPACTO := 0.58


func animar_siembra(dur: float) -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	var frutos := fase == 2
	var clip := "Elem_Bellotas" if frutos else "Elem_Enraizar"
	if not ap.has_animation(clip):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk,base,0,0,0)
		var claves := [[0.0,guardia]]
		var tiempo := dur*Combate3D.ELEM_MOMENTO_CONJURO
		if frutos:
			var junta := _pose_guardia(sk,base,-0.16,18.0,0)
			_brazos(sk,junta,Vector3(0.30,0.69,0.76),false,Vector3(0.85,-0.36,-0.18),Vector3(-0.3,0.19,0.42))
			var lanza := _pose_guardia(sk,base,0.045,-12,0)
			_brazos(sk,lanza,Vector3(0.17,0.51,0.42),true,Vector3(0.65,-0.29,-0.15),Vector3(0.18,0.68,0.58))
			var guia := _pose_guardia(sk,base,-0.06,9.0,0)
			_brazos(sk,guia,Vector3(0.19,0.02,0.63),true,Vector3(0.78,-0.54,0.1),Vector3(0.06,-0.19,0.72))
			claves.append_array([[tiempo*0.19,junta],[tiempo*0.34,junta],[tiempo*0.59,lanza],[tiempo*0.81,lanza],[tiempo*1.14,guia]])
		else:
			var alza := _pose_guardia(sk,base,0.04,-17,0)
			_brazos(sk,alza,Vector3(0.1,0.66,0.13),true,Vector3(0.63,0.33,-0.18),Vector3(-0.14,0.7,0.23))
			var golpe := _pose_guardia(sk,base,-0.24,56,0)
			_brazos(sk,golpe,Vector3(0.43,0.15,0.68),false,AGACHADO_CODO,AGACHADO_PUNO_DIR)
			PosesElemental.girar(sk,golpe,"mixamorig_Head",Vector3.RIGHT,-17)
			claves.append_array([[tiempo*0.29,alza],[tiempo*0.42,alza],[tiempo*IMPACTO,golpe],[tiempo*1.23,golpe]])
		claves.append([dur,guardia])
		ap.get_animation_library("").add_animation(clip,PosesElemental.clip_de_claves(sk,claves,0.045))
	_c.anim_orden = ""
	_c.pj.mirar(_c.mirada,1.0)
	_c.pj.set_velocidad_animacion(1.0,false)
	_c.pj.arbol().pedir("atacar_"+clip,clip,{"bucle":Animation.LOOP_NONE,"mezcla":0.1,"reiniciar":true})
	_c.pj.animacion_actual = clip


func _palmas() -> Vector3:
	var izq: Variant = _c.pj.hueso_ahora("mixamorig_LeftHand")
	var der: Variant = _c.pj.hueso_ahora("mixamorig_RightHand")
	if izq is Transform3D and der is Transform3D:
		return (izq.origin+der.origin)*0.5 + Vector3.UP*0.39 + _c.mirada*0.49
	return _c.global_position + Vector3.UP*_c.altura*0.7


func anticipar_brote(p: Vector3, frente: Vector3, n: int, tiempo: float) -> void:
	if _siembra.is_empty():
		_id_siembra = _c._ataque_id
		_reloj_siembra = 0.0
		_parar_pesado()
		_c.texto("¡Semillas!" if fase == 2 else "¡Raíces vinculadas!", Color(0.82, 1.0, 0.48), 0.35)
	var punto: Node3D
	var raiz: TiranteEnredadera3D
	var semilla: Semilla
	var grieta: Trazos
	if fase == 2:
		semilla = Semilla.new()
		punto = semilla
	else:
		punto = Node3D.new()
	_c.mundo.add_child(punto)
	punto.global_position = p
	if semilla != null:
		semilla.preparar(frente, n)
		semilla.quemada.connect(_quemar_semilla.bind(semilla), CONNECT_ONE_SHOT)
	else:
		raiz = TiranteEnredadera3D.crear(punto, punto, _c)
		raiz.set_process(false)
		raiz.anunciar(0.0)
		grieta = Trazos.new()
		punto.add_child(grieta)
	_siembra.append({"punto": punto, "grieta":grieta, "raiz": raiz, "frente": frente, "n": n, "semilla": semilla,
		"lateral": (_siembra.size()-(n-1)*0.5)*0.56, "inicio": PASO_BROTES * _siembra.size(), "duracion": tiempo})


func _cancelar_siembra() -> void:
	for s in _siembra:
		if is_instance_valid(s.punto):
			s.punto.queue_free()
	_siembra.clear()


## Después del aterrizaje cada semilla usa su propio reloj. Cambiar de
## ataque no cancela lo ya plantado ni permite sembrar otra tanda encima.
func hay_siembra() -> bool:
	return not _siembra.is_empty() or not _plantadas.is_empty() or not _brasas.is_empty()


func _quemar_semilla(semilla: Semilla) -> void:
	if not _plantadas.has(semilla):
		return
	_plantadas.erase(semilla)
	var hilo := TiranteEnredadera3D.crear(_c.mundo, semilla, _c)
	hilo.tree_exiting.connect(semilla.queue_free, CONNECT_ONE_SHOT)
	hilo.prender()
	_brasas.append(hilo)
	PlayLog.event("xiganton_semilla_quemada", {"quedan": _plantadas.size()})


func _retirar_plantadas() -> void:
	for semilla in _plantadas:
		if is_instance_valid(semilla):
			semilla.retirar()
			semilla.queue_free()
	_plantadas.clear()


func _tick_plantadas(delta: float) -> void:
	for i in range(_plantadas.size() - 1, -1, -1):
		var semilla := _plantadas[i]
		if not is_instance_valid(semilla):
			_plantadas.remove_at(i)
			continue
		if not semilla.avanzar(delta):
			continue
		_plantadas.remove_at(i)
		var pos := semilla.global_position
		var celda := Terreno3D.celda_de(pos)
		if not Terreno3D.bloqueada(celda) and not Terreno3D.es_agua(celda):
			Sensacion3D.polvo(_c.mundo, pos, 0.62)
			_brote_visual(pos)
			_c._crear_enredadera(pos, semilla.frente, semilla.cantidad)
			PlayLog.event("xiganton_semilla_brota", {"celda": celda})
		semilla.queue_free()


func _brote_visual(pos: Vector3) -> void:
	var espiral := Trazos.new()
	_c.mundo.add_child(espiral)
	espiral.global_position = pos
	espiral.brotar()
	Trazos.saltar(_c,pos+Vector3.UP*0.36,true)


func _tick_siembra(delta: float) -> void:
	if _siembra.is_empty():
		return
	if _id_siembra != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		_cancelar_siembra()
		_c._t_conjuro = 0.0
		return
	var antes := _reloj_siembra
	_reloj_siembra += delta
	var primera := _siembra[0]
	var palmas := _palmas() if primera.semilla != null else Vector3.ZERO
	var impacto: float = primera.duracion*IMPACTO
	if primera.semilla == null and antes < impacto and _reloj_siembra >= impacto:
		var centro := _c.global_position + _c.mirada*_c.altura*0.39
		sacudir(0.13)
		Sfx3D.play(_c,"elemental_golpe_suelo",-4.0)
		Sensacion3D.polvo(_c.mundo,centro,1.35)
		for lado in [-1,1]:
			Trazos.saltar(_c,centro+_c.mirada.cross(Vector3.UP)*lado*0.98)
	for i in range(_siembra.size() - 1, -1, -1):
		var s := _siembra[i]
		var k := clampf((_reloj_siembra - s.inicio) / s.duracion, 0.0, 1.0)
		var punto: Node3D = s.punto
		var semilla: Semilla = s.semilla
		if semilla != null:
			var suelta: float = s.duracion*SOLTAR + s.inicio*0.32
			var vuelo := clampf((_reloj_siembra-suelta)/(s.duracion+s.inicio-suelta),0,1)
			var origen := palmas+_c.mirada.cross(Vector3.UP)*float(s.lateral)
			if absf(s.lateral)<0.1 and s.n>1:
				origen.y += 0.21
			semilla.volar(origen,vuelo,smoothstep(0.03,0.22,_reloj_siembra))
		else:
			var avance := clampf((_reloj_siembra-impacto)/(s.duracion+s.inicio-impacto),0,1)
			var lado := _c.mirada.cross(Vector3.UP)*float(s.lateral)
			s.grieta.fisura(_c.global_position+_c.mirada*_c.altura*0.39+lado,avance)
			s.raiz.anunciar(avance)
		if k < 1.0:
			continue
		var pos := punto.global_position
		var celda := Terreno3D.celda_de(pos)
		if not Terreno3D.bloqueada(celda) and not Terreno3D.es_agua(celda):
			if semilla != null:
				_plantadas.append(semilla)
				semilla.plantar()
				_siembra.remove_at(i)
				continue
			Sensacion3D.polvo(_c.mundo, pos, 0.52)
			_brote_visual(pos)
			_c._crear_enredadera(pos, s.frente, s.n)
		punto.queue_free()
		_siembra.remove_at(i)
	if _siembra.is_empty() and not _plantadas.is_empty():
		PlayLog.event("xiganton_semillas_plantadas", {"n": _plantadas.size()})
	elif _siembra.is_empty():
		PlayLog.event("elemental_enredaderas", {"n": _c._vides.size()})


# Aliento del bosque. La dirección se fija al abrir el pecho. En la
# aspiración se puede cortar el ataque, al soltarlo solo queda esquivar.
const Trazos := preload("res://enemigos/trazos_xiganton.gd")
var _estela: Trazos
const VientoBosque := preload("res://enemigos/aliento_bosque.gd")
const T_ASPIRAR := 2.6
const T_RAFAGA := 0.55
const FIN_ALIENTO := T_ASPIRAR + 1.15
const ATURDE_ALIENTO := 1.8
var _viento: VientoBosque
var _id_aliento := -1
var _t_aliento := 0.0
var _cd_aliento := 0.0
var _dir_aliento := Vector3.ZERO
var _golpe_aliento := false
var _pecho_aliento := Vector3.ZERO


func en_aliento() -> bool:
	return _id_aliento >= 0


func aspirando() -> bool:
	return en_aliento() and _t_aliento < T_ASPIRAR


func puede_aspirar(dist: float) -> bool:
	if fase < 2 or not _plantadas.is_empty() or estado != Modo.LIBRE or _cd_aliento > 0.0 or de_rodillas() or en_aliento():
		return false
	if _c._ataque > 0.0 or _c._descanso > 0.0 or _c._t_raices > 0.0 or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		return false
	if fase == 2 and (_quiere or _t_charca + FIN_ALIENTO >= T_IR_A_CHARCA):
		return false
	# Una flecha sencilla debe poder llegar. Las raíces y la piedra dan cobertura.
	return dist >= 2.0 and dist <= 5.6 and is_instance_valid(_c.jugador) and Terreno3D.linea_libre(_c.position, _c.jugador.position) and columna_que_la_esconde() == null


func iniciar_aliento() -> void:
	_parar_pesado()
	_c.moviendo = 0
	_c._carga = 0.0
	_c._ataque_id += 1
	_id_aliento = _c._ataque_id
	_c._ataque = FIN_ALIENTO
	_c._t_anim = FIN_ALIENTO
	_c._descanso = FIN_ALIENTO + 0.65
	_c._cd_raices = maxf(_c._cd_raices, FIN_ALIENTO + 0.65)
	_c.anim_orden = ""
	_t_aliento = 0.0
	_golpe_aliento = false
	_cd_aliento = 11.0 if fase == 3 else 14.0
	_dir_aliento = Vector3(_c.mirada.x, 0, _c.mirada.z).normalized()
	_c.pj.mirar(_dir_aliento, 1.0)
	_animar_aliento()
	_mostrar_nucleo()
	_viento = VientoBosque.new()
	_c.add_child(_viento)
	_viento.preparar(_dir_aliento)
	_actualizar_aspiracion()
	Combate3D.flotante(_c.mundo, _c.position + Vector3.UP * (_c.altura * 0.9), "¡Aliento! Fuego + flecha", Color(1.0,0.92,0.67), 1.25)
	Sfx.play_en(_c, "viento_carga", _c.position)
	PlayLog.event("xiganton_aspira", {"fase": fase})


func _animar_aliento() -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	if not ap.has_animation("Elem_Aliento"):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk, base, 0.0, 0.0, 0.0)
		var abre := _pose_guardia(sk, base, 0.045, -16.0, 0.08)
		_brazos(sk, abre, Vector3(0.69,-0.11,0.05), true, Vector3(0.42,-0.68,-0.38), Vector3(0.32,0.76,0.26))
		var carga := PosesElemental.copia(abre)
		PosesElemental.girar(sk, carga, "mixamorig_Spine1", Vector3.RIGHT, -9.0)
		PosesElemental.girar(sk, carga, "mixamorig_Head", Vector3.RIGHT, -7.0)
		var soplo := _pose_guardia(sk, base, -0.23, 49.0, -0.14)
		_brazos(sk, soplo, Vector3(0.55,0.18,0.77), false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		PosesElemental.girar(sk, soplo, "mixamorig_Head", Vector3.RIGHT, -25.0)
		var claves := [[0.0, guardia], [0.72, abre], [T_ASPIRAR - 0.15, carga],
			[T_ASPIRAR + 0.12, soplo], [T_ASPIRAR + 0.43, soplo], [FIN_ALIENTO, guardia]]
		ap.get_animation_library("").add_animation("Elem_Aliento", PosesElemental.clip_de_claves(sk, claves, 0.07))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("atacar_aliento", "Elem_Aliento", {"bucle": Animation.LOOP_NONE, "mezcla": 0.16, "reiniciar": true})
	_c.pj.animacion_actual = "aliento"


func _actualizar_aspiracion() -> void:
	var k := _t_aliento / T_ASPIRAR
	var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
	var centro: Vector3 = pecho.origin if pecho is Transform3D else _c.global_position + Vector3.UP * _c.altura * 0.57
	_pecho_aliento = centro + _dir_aliento * _c.altura * 0.19
	_nucleo.global_position = _pecho_aliento
	_nucleo.scale = Vector3.ONE * (0.76 + 0.36*k + 0.09*sin(18.0*k + 12.0*k*k))
	_viento.mover(_pecho_aliento, k, -1.0)


func _tick_aliento(delta: float) -> void:
	_cd_aliento = maxf(0.0, _cd_aliento - delta)
	if not en_aliento():
		return
	var jug := _c.jugador
	if _id_aliento != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0 or not is_instance_valid(jug) or jug.muerto:
		cancelar_aliento()
		return
	var antes := _t_aliento
	_t_aliento += delta
	if aspirando():
		_actualizar_aspiracion()
		return
	if antes < T_ASPIRAR:
		_ocultar_nucleo()
		Sfx.play_en(_c, "viento_impacto", _c.position)
		sacudir(0.09)
		PlayLog.event("xiganton_sopla", {"fase": fase})
	var onda := (_t_aliento - T_ASPIRAR) / T_RAFAGA
	var cabeza: Variant = _c.pj.hueso_ahora("mixamorig_Head")
	var boca: Vector3 = cabeza.origin if cabeza is Transform3D else _pecho_aliento
	_viento.mover(boca + _dir_aliento*0.24, 1.0, onda)
	if not _golpe_aliento and antes < T_ASPIRAR + T_RAFAGA:
		var v := jug.global_position - _c.global_position
		var misma_altura := absf(v.y) < Terreno3D.ALTO_NIVEL * 0.85
		v.y = 0.0
		var r := v.length() / VientoBosque.RADIO
		var previa := maxf(0.0, (antes - T_ASPIRAR) / T_RAFAGA)
		if misma_altura and r <= minf(1.0, onda) and r >= previa - 0.09 and v.normalized().dot(_dir_aliento) >= cos(VientoBosque.ANGULO):
			if Terreno3D.linea_libre(_c.position, jug.position) and columna_que_la_esconde() == null:
				_golpe_aliento = true
				var vida := jug.vida
				jug.recibir_dano(28.0, _c.position)
				if jug.vida < vida and not jug.muerto:
					jug.push(_dir_aliento, 7.0)
	if _t_aliento >= FIN_ALIENTO:
		cancelar_aliento()


func interrumpir_aliento() -> void:
	if not aspirando():
		return
	_c._cancelar_ataque()
	_c._descanso = ATURDE_ALIENTO
	_c._aturdido_v2 = true
	_c._aturdir(ATURDE_ALIENTO)
	_c.texto_grande("¡Aliento cortado!", Combate3D.COLORES["fuego"])
	Sensacion3D.ping_debil(_c)
	PlayLog.event("xiganton_aliento_interrumpido", {"fase": fase})


func cancelar_aliento() -> void:
	if not en_aliento():
		return
	_id_aliento = -1
	_ocultar_nucleo()
	if is_instance_valid(_viento):
		_viento.queue_free()
	_viento = null


# Barrido de ramas. El abanico queda fijo al preparar el golpe. La punta
# recorre los mismos ángulos que la prueba de daño, incluso con pocos FPS.
const RADIO_BARRIDO := 5.5
const ANGULO_BARRIDO := 0.68
const PREPARAR_BARRIDO := 1.15
const PASADA := 0.48
const FIN_BARRIDO := 2.25
const RECARGA_BARRIDO := 6.5
var _cd_barrido := 0.0
var _id_barrido := -1
var _tiempo_barrido := 0.0
var _frente_barrido := Vector3.ZERO
var _base_barrido := Vector3.ZERO
var _toco_jugadora := false
var _rama: Node3D
var _abanico: MeshInstance3D
var rotas_barrido := 0
var _rotas_antes := 0


func sacudir(fuerza: float) -> void:
	if not is_instance_valid(_c.jugador):
		return
	var cerca := 1.0 - smoothstep(2.0, 15.0, _c._dist(_c.jugador.position))
	if cerca > 0.0:
		Sensacion3D.temblor_cuerpo_grande(_c, fuerza * cerca)


## Solo las casillas bloqueadas por sus propios brotes son transparentes
## para el jefe. La colisión y el recorrido de los proyectiles se mantienen.
func ve_tras_raices(p: Vector3) -> bool:
	if _c._dist(p) > RADIO_BARRIDO:
		return false
	var propias: Dictionary = {}
	for v in _c._vides:
		if not is_instance_valid(v) or v.fase != Enredadera3D.Fase.VIVA:
			continue
		for enlace in v.get_children():
			if enlace is Combate3D.EnlaceEnredadera and enlace._bloqueando:
				propias[enlace.celda] = true
	return not propias.is_empty() and Terreno3D.linea_libre(_c.position, p, propias)


func puede_barrer(dist: float) -> bool:
	if _cd_barrido > 0.0 or _c._descanso > 0.0 or _c._ataque > 0.0 or dist > RADIO_BARRIDO or dist < 0.2:
		return false
	if estado != Modo.LIBRE or de_rodillas() or _c._t_raices > 0.0 or columna_que_la_esconde() != null:
		return false
	for v in _c._vides:
		if is_instance_valid(v) and v.fase == Enredadera3D.Fase.VIVA:
			return true
	return false


func _dir_barrido(a: float) -> Vector3:
	return _frente_barrido.rotated(Vector3.UP, a)


func iniciar_barrido() -> void:
	_parar_pesado()
	_c.moviendo = 0
	_c._carga = 0.0
	_c._ataque_id += 1
	_id_barrido = _c._ataque_id
	_c._ataque = FIN_BARRIDO
	_c._t_anim = FIN_BARRIDO
	_c._descanso = FIN_BARRIDO + 0.65
	_c._cd_raices = maxf(_c._cd_raices, FIN_BARRIDO + 0.4)
	_c.anim_orden = ""
	_frente_barrido = Vector3(_c.mirada.x, 0, _c.mirada.z).normalized()
	_base_barrido = _c.global_position
	_tiempo_barrido = 0.0
	_toco_jugadora = false
	_rotas_antes = rotas_barrido
	_cd_barrido = RECARGA_BARRIDO
	_c.pj.mirar(_frente_barrido, 1.0)
	Combate3D.flotante(_c.mundo, _base_barrido + Vector3.UP * 1.65, "¡Barrido!", Color(1.0, 0.75, 0.32), 1.3)
	Sfx.play_en(_c, "elemental_aviso", _base_barrido, 0.0, -4.0)
	_animar_barrido()
	_dibujar_barrido()
	_colocar_rama(0.0)
	PlayLog.event("xiganton_barrido", {"fase": fase})


func _animar_barrido() -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	if not ap.has_animation("Elem_Barrido"):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk, base, 0.0, 0.0, 0.0)
		var claves := [[0.0, guardia]]
		# La cadera baja con los pies fijos. El torso carga hacia la izquierda
		# y la muñeca describe el arco, con el codo por detrás.
		for par in [[0.68, 1.27], [PREPARAR_BARRIDO, ANGULO_BARRIDO], [PREPARAR_BARRIDO + PASADA * 0.5, 0.0], [PREPARAR_BARRIDO + PASADA, -ANGULO_BARRIDO], [1.77, -0.83]]:
			var a := float(par[1])
			var pose := _pose_guardia(sk, base, -0.12, 16.0, -0.04)
			PosesElemental.girar(sk, pose, "mixamorig_Spine", Vector3.UP, rad_to_deg(a)*1.12 - 23.0)
			PosesElemental.girar(sk, pose, "mixamorig_Head", Vector3.UP, -rad_to_deg(a)*0.63)
			_plantar(sk,pose,"Right",Vector3(-0.65,1.02,0.72 if a>0.1 else -0.30),Vector3(-0.65,-0.21,-0.4),Vector3(-0.35,0.02,0.75))
			var radial := Vector3(sin(a), 0, cos(a))
			_plantar(sk, pose, "Left", radial * 0.98 + Vector3.UP * (0.44+0.28*smoothstep(0.68,1.27,a)), Vector3(0.79, 0.35, -0.3), radial)
			claves.append([par[0], pose])
		claves.append([FIN_BARRIDO, guardia])
		ap.get_animation_library("").add_animation("Elem_Barrido", PosesElemental.clip_de_claves(sk, claves, 0.06))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("atacar_barrido", "Elem_Barrido", {"bucle": Animation.LOOP_NONE, "mezcla": 0.16, "reiniciar": true})
	_c.pj.animacion_actual = "barrido"


func _dibujar_barrido() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, i / 32.0))
		var b := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, (i + 1) / 32.0))
		var r := RADIO_BARRIDO - 0.10
		# 27/12 (R6): el barrido atraviesa la guardia: el morado de «imparable» (antes naranja, como lo que se puede parar).
		st.set_color(Color(AvisoAtaque3D.COLOR_IMPARABLE, 0.22))
		for p in [Vector3.ZERO, a * r, b * r]:
			st.add_vertex(p)
		st.set_color(Color(AvisoAtaque3D.COLOR_IMPARABLE, 0.95))
		for p in [a*r, a*RADIO_BARRIDO, b*r, b*r, a*RADIO_BARRIDO, b*RADIO_BARRIDO]:
			st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true                  # 27/12 (R6): para que se vea el mismo morado que el de los avisos (su shader lo toma como sRGB)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_abanico = MeshInstance3D.new()
	_abanico.mesh = st.commit()
	_abanico.material_override = m
	_abanico.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_c.add_child(_abanico)
	_abanico.global_position = _base_barrido + Vector3.UP * 0.16
	_estela = Trazos.new()
	_c.add_child(_estela)
	_estela.global_position = _base_barrido
	_estela.rotation.y = atan2(_frente_barrido.x,_frente_barrido.z)
	_rama = Node3D.new()
	_c.add_child(_rama)
	var corteza := ShaderMaterial.new()
	corteza.shader = _shader_rama()                # 22/12/2026: un Shader compartido y un material por ataque (antes un Shader nuevo, y su compilación, en cada barrido)
	TiranteEnredadera3D.vestir_madera(corteza)
	# Espolones y horqueta terminal, en el espacio de la rama (Z de 0 a 1).
	for tramo in [[Vector3.ZERO, Vector3(0.06,0.10,0.54),0.28,0.19],
			[Vector3(0.06,0.10,0.54),Vector3(0,0,1),0.20,0.085],
			[Vector3(0.06,0.1,0.53),Vector3(0.44,0.28,0.87),0.105,0.015],
			[Vector3(0.02,0.04,0.78),Vector3(-0.41,0.22,0.96),0.09,0.012],
			[Vector3(0.03,0.06,0.33),Vector3(-0.27,0.36,0.49),0.085,0.01]]:
		var palo := CylinderMesh.new()
		palo.bottom_radius = tramo[2]
		palo.top_radius = tramo[3]
		palo.height = 1.0
		palo.radial_segments = 40
		palo.rings = 32
		var mi := MeshInstance3D.new()
		mi.mesh = palo
		mi.material_override = corteza
		_rama.add_child(mi)
		mi.set_meta("tramo", tramo)


func _colocar_rama(k: float) -> void:
	var mano: Variant = _c.pj.hueso_ahora("mixamorig_LeftHand")
	var dir := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, k))
	var inicio := _c.global_position + dir + Vector3.UP
	if mano is Transform3D:
		inicio = mano.origin
	var punta := _base_barrido + dir * RADIO_BARRIDO + Vector3.UP * 0.42
	var eje := punta - inicio
	var x := Vector3.UP.cross(eje).normalized()
	var y := eje.normalized().cross(x)
	var largo := smoothstep(0.12, 0.98, _tiempo_barrido) * (1.0 - smoothstep(1.68, 2.16, _tiempo_barrido))
	_rama.visible = largo > 0.01
	if _rama.visible:
		_rama.global_transform = Transform3D(Basis(x, y, eje.normalized()), inicio)
		var proporcion := Vector3(largo, largo, eje.length() * largo)
		for mi in _rama.get_children():
			var tramo: Array = mi.get_meta("tramo")
			var u: Vector3 = tramo[0] * proporcion
			var v: Vector3 = tramo[1] * proporcion
			var eje_local := v - u
			var base := Basis(Quaternion(Vector3.UP, eje_local.normalized()))
			mi.transform = Transform3D(base.scaled_local(Vector3(largo, eje_local.length(), largo)), (u + v) * 0.5)


func _alcanza(p: Vector3, desde: float, hasta: float) -> bool:
	var v := p - _base_barrido
	if absf(v.y) > Terreno3D.ALTO_NIVEL * 0.85:
		return false
	v.y = 0.0
	if v.length() > RADIO_BARRIDO:
		return false
	var a := _frente_barrido.signed_angle_to(v, Vector3.UP)
	return a <= desde + 0.001 and a >= hasta - 0.001


func _tick_barrido(delta: float) -> void:
	_cd_barrido = maxf(0.0, _cd_barrido - delta)
	if _id_barrido < 0:
		return
	if _id_barrido != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		cancelar_barrido()
		return
	var antes := _tiempo_barrido
	_tiempo_barrido += delta
	var k := clampf((_tiempo_barrido - PREPARAR_BARRIDO) / PASADA, 0.0, 1.0)
	_colocar_rama(k)
	_estela.barrer((_tiempo_barrido-PREPARAR_BARRIDO)/PASADA,RADIO_BARRIDO,ANGULO_BARRIDO)
	if antes < PREPARAR_BARRIDO + PASADA*0.42 and k >= 0.42:
		Trazos.saltar(_c, _base_barrido + _frente_barrido*4.25 + Vector3.UP*0.55, true)
	_abanico.visible = k < 1.0
	if antes < PREPARAR_BARRIDO and _tiempo_barrido >= PREPARAR_BARRIDO:
		Sfx3D.play(_c, "elemental_golpe_suelo", -5.0)
		sacudir(0.11)
	if k > 0.0 and antes < PREPARAR_BARRIDO + PASADA:
		var inicio := clampf((antes - PREPARAR_BARRIDO) / PASADA, 0.0, 1.0)
		var a := lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, inicio)
		var b := lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, k)
		var jug := _c.jugador
		if not _toco_jugadora and is_instance_valid(jug) and not jug.muerto and _alcanza(jug.global_position,a,b):
			_toco_jugadora = true
			jug.recibir_dano(30.0, _base_barrido, true)
		for v in _c._vides:
			if not is_instance_valid(v) or v.fase != Enredadera3D.Fase.VIVA or not _alcanza(v.global_position,a,b):
				continue
			for hijo in v.get_children():
				if hijo is Combate3D.EnlaceEnredadera:
					hijo.liberar()
			Trazos.saltar(_c, v.global_position+Vector3.UP*0.42)
			v.deshacer()
			Sensacion3D.polvo(_c.mundo, v.global_position, 0.78)
			rotas_barrido += 1
			raices_quemadas += 1
		if k >= 1.0 and rotas_barrido > _rotas_antes:
			Combate3D.flotante(_c.mundo, _base_barrido + _frente_barrido * 2.2 + Vector3.UP, "Raíces %d/3" % raices_quemadas, Color(1.0, 0.78, 0.34), 1.2)
			PlayLog.event("xiganton_raices_rotas", {"rotas": rotas_barrido - _rotas_antes, "total": raices_quemadas})
	if _tiempo_barrido >= FIN_BARRIDO:
		cancelar_barrido()


func cancelar_barrido() -> void:
	_id_barrido = -1
	if is_instance_valid(_estela):
		_estela.queue_free()
	_estela = null
	if is_instance_valid(_rama):
		_rama.queue_free()
	if is_instance_valid(_abanico):
		_abanico.queue_free()
	_rama = null
	_abanico = null


func anclado() -> bool:
	if fase != 1:
		return false
	for v in _c._vides:
		if is_instance_valid(v) and v.fase in [Enredadera3D.Fase.VIVA, Enredadera3D.Fase.BROTANDO]:
			return true
	return false


## Proyectar desde el centro del fruto hacia la cámara, también en ortográfica.
## Reservar la posición tapada solo si no existe alternativa en el anillo.
func _semilla_visible(p: Vector3, cam: Camera3D, columnas: Array) -> bool:
	var centro := p + Vector3.UP*0.42
	if not cam.is_position_in_frustum(centro):
		return false
	var ojo := cam.project_ray_origin(cam.unproject_position(centro))
	for col in columnas:
		var pie: Vector3 = col.global_position
		var par := Geometry3D.get_closest_points_between_segments(centro, ojo, pie, pie + Vector3.UP*MuroAgrietado3D.ALTO_COLUMNA)
		if par[0].distance_to(par[1]) < 1.04:
			return false
	return true


## Si el punto elegido cae en agua, junto a la jugadora o en otra raíz,
## buscar otro sitio del mismo anillo antes de perder una raíz de la tanda.
func sitio_raiz(p: Vector3, ocupadas: Dictionary) -> Vector3:
	var radio := p - _c.position
	var cam := _c.get_viewport().get_camera_3d() if fase == 2 and _c.is_inside_tree() else null
	var columnas := _columnas_en_pie() if cam != null else []
	var reserva := Vector3.INF
	for paso in range(16):
		var giro := ceilf(paso * 0.5) * (1.0 if paso % 2 == 0 else -1.0)
		var candidato := _c.position + radio.rotated(Vector3.UP, giro * TAU / 16.0)
		var celda := Terreno3D.celda_de(candidato)
		if ocupadas.has(celda) or not Terreno3D.en_mapa(celda) or Terreno3D.es_agua(celda) or Terreno3D.bloqueada(celda) or Terreno3D.altura_en(celda) > 0:
			continue
		if is_instance_valid(_c.jugador) and (Terreno3D.celda_de(_c.jugador.position) == celda or candidato.distance_to(_c.jugador.position) < FILA_HUECO_JUGADORA):
			continue
		if cam != null and not _semilla_visible(candidato,cam,columnas):
			if reserva == Vector3.INF:
				reserva = candidato
			continue
		ocupadas[celda] = true
		return candidato
	if reserva != Vector3.INF:
		ocupadas[Terreno3D.celda_de(reserva)] = true
	return reserva


## Dónde brota la enredadera `i` de `n`. Antes de F3 se queda donde la dejaba el conjuro (`p_defecto`). En F3 van EN FILA a lo largo de la recta él-jugadora (delante de él, sin
## pasar de la jugadora). Si no caben, las restantes se abren a los lados.
func punto_enredadera(i: int, n: int, p_defecto: Vector3) -> Vector3:
	if fase < 3:
		return p_defecto
	var c: Combate3D = _c
	var f := Vector3(c.mirada.x, 0.0, c.mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var d0: float = Combate3D.ELEM_ALTO_REF * c._k_ref()
	var tope: float = 1.0e9
	if c.jugador != null and is_instance_valid(c.jugador):
		tope = c._dist(c.jugador.position) - FILA_HUECO_JUGADORA
	var sep: float = FILA_SEPARACION
	if n > 1 and tope < 1.0e8:
		sep = clampf((tope - d0) / float(n - 1), 1.0, FILA_SEPARACION)
	var dist: float = d0 + sep * float(i)
	if dist > tope:
		return c.position + f.rotated(Vector3.UP, (1.0 if i % 2 == 0 else -1.0) * (2.4 if i == 2 else 1.25)) * d0
	return c.position + f * dist


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Las enredaderas, una defensa
# ---------------------------------------------------------------------------------------------------------------------

## Cada raíz entrega una brasa al pecho. Solo cuentan las llegadas.
const T_VIAJE := 0.85
const T_CAIDA := 0.45
const T_NUCLEO := 5.0
const DANO_NUCLEO := 1.0 / 3.0
const RESISTENCIA_FUEGO := 0.1
const TOPE_CORTEZA := 5.0
var heridas := 0
var raices_quemadas := 0
var _brasas: Array[TiranteEnredadera3D] = []
var _caida := 0.0
var _nucleo: MeshInstance3D


func al_arder_enredadera(vid: Enredadera3D) -> void:
	if de_rodillas() or raices_quemadas + _brasas.size() >= RAICES_NUCLEO:
		return
	var id := vid.get_instance_id()
	var hilo: TiranteEnredadera3D = _c._tirantes.get(id)
	_c._tirantes.erase(id)
	if not is_instance_valid(hilo):
		hilo = TiranteEnredadera3D.crear(_c.mundo, vid, _c)
	hilo.t = 0.0
	hilo.prender()
	_brasas.append(hilo)


func de_rodillas() -> bool:
	return _caida > 0.0


func acierta_nucleo(h: Hechizo, dir: Vector3) -> bool:
	if not is_instance_valid(_nucleo) or h.elemento != "fuego" or not h.proyectil or int(h.glifos.get("flecha", 0)) < 1:
		return false
	return -Vector3(dir.x, 0, dir.z).normalized().dot(_c.mirada) > 0.5


## Solo se consume al resolver el impacto, nunca al previsualizar la trayectoria.
func herir_nucleo() -> void:
	heridas += 1
	# El golpe letal conserva el núcleo hasta que se apague.
	_caida = minf(_caida, 0.85)
	_c.stun_timer = _caida
	PlayLog.event("xiganton_nucleo", {"heridas": heridas})


func limite_cura() -> float:
	if fase == 3:
		return _c.health
	return maxf(0.0, _c.vida_max - heridas * ceilf(_c.vida_max * DANO_NUCLEO))


func _tick_raices(delta: float) -> void:
	if de_rodillas():
		var antes := _caida
		_caida = maxf(0.0, _caida - delta)
		if _caida <= 0.0:
			_cerrar_nucleo()
			_c._cd_conjuro = 3.0
			_cd_aliento = maxf(_cd_aliento, 2.0)
			return
		_c.stun_timer = maxf(_c.stun_timer, _caida)
		if antes > T_NUCLEO and _caida <= T_NUCLEO:
			sacudir(0.16)
			Sensacion3D.polvo(_c.mundo, _c.position, POLVO_APARICION)
			_c.texto_grande("¡Núcleo! Fuego + flecha", Combate3D.COLORES["fuego"])
			_mostrar_nucleo()
		if is_instance_valid(_nucleo):
			var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
			if pecho is Transform3D:
				_nucleo.global_position = (pecho as Transform3D).origin + _c.mirada * (_c.altura * 0.16)
			_nucleo.scale = Vector3.ONE * (1.0 + 0.12 * sin(_caida * 9.0))
		return
	var previas := raices_quemadas
	for i in range(_brasas.size() - 1, -1, -1):
		var hilo := _brasas[i]
		if not is_instance_valid(hilo):
			_brasas.remove_at(i)
			continue
		hilo.avanzar_fuego(minf(1.0, (hilo.t + delta) / T_VIAJE))
		hilo.t += delta
		if hilo.t >= T_VIAJE:
			_brasas.remove_at(i)
			hilo.queue_free()
			raices_quemadas += 1
	if raices_quemadas >= RAICES_NUCLEO:
		if _id_barrido < 0 or _tiempo_barrido >= PREPARAR_BARRIDO + PASADA:
			_caer()
	elif previas != raices_quemadas:
		_c.texto("Raíces %d/3" % raices_quemadas, Combate3D.COLORES["fuego"], 0.3)


func _caer() -> void:
	_retirar_plantadas()
	_cancelar_siembra()
	_abandonar("raíces")
	_parar_pesado()
	_c._cancelar_ataque()
	_c._cancelar_raices()
	_c._t_conjuro = 0.0
	_c._t_anim = 0.0
	_c.anim_orden = ""
	_caida = T_CAIDA + T_NUCLEO
	_c._aturdido_v2 = true
	_c._aturdir(_caida)
	PlayLog.event("xiganton_rodillas", {"fase": fase})
	if is_instance_valid(_c.jugador):
		var frente: Vector3 = _c.jugador.position - _c.position
		frente.y = 0.0
		if frente.length_squared() > 0.01:
			_c.mirada = frente.normalized()
			_c.pj.mirar(_c.mirada, 1.0)
	_pose_rodillas()


func _pose_rodillas(final: bool = false) -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		_c.pj.jugar("idle")
		return
	var clip := "Elem_Derrumbe" if final else "Elem_Rodillas"
	if not ap.has_animation(clip):
		var p := PosesElemental.muestrear(sk, ap.get_animation(POSE_BASE_CLIP), POSE_BASE_T)
		for lado in ["Left", "Right"]:
			var prefijo := "mixamorig_%s" % lado
			var signo := 1.0 if lado == "Left" else -1.0
			PosesElemental.apuntar(sk, p, prefijo + "UpLeg", prefijo + "Leg", Vector3(0.22 * signo, -1, 0.55))
			PosesElemental.apuntar(sk, p, prefijo + "Leg", prefijo + "Foot", Vector3(0, 0.06, -1))
		PosesElemental.subir_cadera(p, 0.09 - PosesElemental.posicion(sk, p, "mixamorig_LeftLeg").y)
		PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, 15.0)
		_brazos(sk, p, Vector3(0.48, PUNO_SUELO_Y, 0.45), false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		if final:
			PosesElemental.girar(sk, p, "mixamorig_Spine1", Vector3.RIGHT, 11.0)
			PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.RIGHT, 24.0)
			PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.BACK, -7.0)
		ap.get_animation_library("").add_animation(clip, PosesElemental.animacion(sk, p, 2.2, 0.0 if final else 1.5))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("idle_derrumbe" if final else "idle_rodillas", clip, {"mezcla": 0.64 if final else T_CAIDA, "bucle": Animation.LOOP_LINEAR, "reiniciar": true})
	_c.pj.animacion_actual = "rodillas"


static var _shader_rama_cache: Shader = null
static var _shader_nucleo_cache: Shader = null


## 22/12/2026: la corteza de la rama del barrido. Un solo Shader para todos los ataques (Godot trata cada `Shader.new()` como uno distinto y lo compila de nuevo: tirón en cada aviso).
static func _shader_rama() -> Shader:
	if _shader_rama_cache == null:
		_shader_rama_cache = Shader.new()
		_shader_rama_cache.code = "shader_type spatial;\n" + TiranteEnredadera3D.MADERA + """
		varying float fibra;
		void vertex(){
			float a = atan(VERTEX.z, VERTEX.x);
			float t = VERTEX.y + 0.5;
			fibra = 0.5 + 0.5*cos(5.0*a + 4.0*t+sin(t*9.0));
			VERTEX.xz *= 0.95 + 0.22*fibra + 0.09*sin(17.0*t+a);
			VERTEX.x += 0.047*sin(6.283*t);
			VERTEX.z += 0.038*sin(3.14159*t);
		}
		void fragment(){
			float nudo = sin(UV.y*26.0 + 1.8*fibra);
			vec3 nm;
			vec3 madera_rama = vetas(UV*vec2(1.0,1.8), nm);
			NORMAL_MAP = nm;
			ALBEDO = madera_rama * (0.72+0.49*fibra+0.045*nudo);
			EMISSION = madera_rama * (0.17+0.16*fibra);
			ROUGHNESS = 0.91;
		}"""
	return _shader_rama_cache


## 22/12/2026: el núcleo que se enseña con el jefe de rodillas (mismo motivo que `_shader_rama`).
static func _shader_nucleo() -> Shader:
	if _shader_nucleo_cache == null:
		_shader_nucleo_cache = Shader.new()
		_shader_nucleo_cache.code = """shader_type spatial;
		render_mode unshaded;
		uniform float latido = 1.0;
		void fragment(){
			float luz = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
			float veta = sin(luz*34.0+2.0*sin(UV.y*26.0)+sin(UV.x*31.416));
			vec3 piel = mix(vec3(0.55,0.025,0.003),vec3(1.28,0.27,0.016),luz);
			ALBEDO = mix(piel,vec3(1.8,1.10,0.30),smoothstep(0.62,0.98,luz+0.052*veta));
			ALBEDO = mix(vec3(0.048,0.023,0.015), ALBEDO, latido);
		}"""
	return _shader_nucleo_cache


## Los shaders de código de este jefe y de sus ataques, para que el calentador los estrene detrás del velo de carga.
static func shaders_de_codigo() -> Array[Shader]:
	var out: Array[Shader] = [_shader_rama(), _shader_nucleo(), RaicesElemental3D.shader_garra(), VientoBosque.shader_aviso()]
	return out


func _mostrar_nucleo() -> void:
	_nucleo = MeshInstance3D.new()
	_nucleo.name = "Nucleo"
	var esfera := SphereMesh.new()
	esfera.radius = _c.altura * 0.085
	esfera.height = esfera.radius * 2.0
	_nucleo.mesh = esfera
	var mat := ShaderMaterial.new()
	mat.shader = _shader_nucleo()                  # 22/12/2026: compartido (ver `_shader_rama`)
	_nucleo.material_override = mat
	_c.add_child(_nucleo)
	_nucleo.position = (Vector3.UP * 0.39 + _c.mirada * 0.23) * _c.altura
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.28, 0.05)
	luz.omni_range = _c.altura * 0.55
	luz.light_energy = 1.55
	_nucleo.add_child(luz)


func _ocultar_nucleo() -> void:
	if is_instance_valid(_nucleo):
		_nucleo.queue_free()
	_nucleo = null


func _cerrar_nucleo() -> void:
	_ocultar_nucleo()
	_caida = 0.0
	raices_quemadas = 0


## Algo golpea una enredadera suya (`EnlaceEnredadera.on_spell_hit`). Lo que no es línea se queda ahí (la flecha se acaba contra ella: eso ya lo hace el proyectil); aquí solo
## se hace que se lea: texto corto y golpe seco, con pausa. La línea (haz, muro) pasa de largo y no avisa de nada.
func al_golpe_enredadera(vid: Enredadera3D, hechizo: Hechizo) -> void:
	# La voz pertenece al elemento del hechizo; las flechas ya suenan al detenerse.
	if hechizo != null and not hechizo.proyectil and is_instance_valid(vid) and vid.is_inside_tree():
		var sfx: String = "%s_impacto" % hechizo.elemento
		if Sfx.CATALOGO.has(sfx):
			Sfx.play_en(vid, sfx, vid.global_position)
	if hechizo != null and hechizo.glifos_linea() > 0:
		return
	if vid == null or not is_instance_valid(vid) or not vid.is_inside_tree():
		return
	paradas_enredadera += 1
	if _cd_texto > 0.0:
		return
	_cd_texto = T_TEXTO_ENREDADERA
	var p: Vector3 = vid.global_position
	Combate3D.flotante(_c.mundo, p + Vector3(0.0, 1.2, 0.0), "¡Enredadera!", Color(0.55, 0.85, 0.35))
	Sensacion3D.polvo(_c.mundo, p, Sensacion3D.POLVO_CAIDA)


const FIN_MUERTE := 4.35
var _derrumbe: Tween


func _muerte_bosque(arrodillado: bool) -> void:
	if not arrodillado:
		_pose_rodillas()
	if not is_instance_valid(_nucleo):
		_mostrar_nucleo()
	corteza._apagando = true
	_derrumbe = _c.create_tween()
	var tw := _derrumbe
	tw.tween_method(_ultimo_latido, 0.0, T_CAIDA, T_CAIDA)
	tw.tween_callback(func():
		if not arrodillado:
			sacudir(0.17)
			Sensacion3D.polvo(_c.mundo, _c.position, POLVO_APARICION)
		_pose_rodillas(true))
	tw.tween_method(_ultimo_latido, T_CAIDA, 1.35, 1.35 - T_CAIDA)
	tw.tween_callback(_ocultar_nucleo)
	tw.tween_callback(func(): sacudir(0.09))
	tw.tween_method(corteza.desmoronar, 0.0, 1.0, 0.88)
	tw.tween_callback(_c.pj.hide)


func _ultimo_latido(t: float) -> void:
	var k := smoothstep(T_CAIDA, 1.35, t)
	var luz := (1.0-k) * (1.0 + 0.45 * sin(PI*k*3.0))
	corteza.apagar(1.0-smoothstep(0.12,1.08,t))
	if not is_instance_valid(_nucleo):
		return
	var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
	if pecho is Transform3D:
		_nucleo.global_position = (pecho as Transform3D).origin + _c.mirada * (_c.altura * 0.16)
	_nucleo.scale = Vector3.ONE * (0.32 + 0.68*luz)
	_nucleo.material_override.set_shader_parameter("latido", luz)
	(_nucleo.get_child(0) as OmniLight3D).light_energy = luz*1.55


func _apagar_brasas() -> void:
	for hilo in _brasas:
		if is_instance_valid(hilo):
			hilo.queue_free()
	_brasas.clear()


## 22/12/2026: lo llama `Combate3D.retirar` (ella murió y al jefe se le recrea): quita del mundo lo que él colgó allí, sin la animación de muerte. Si no, las semillas plantadas se quedaban
## en la arena para siempre, porque su reloj lo llevaba él. La roca y el montículo solo se quitan si no llegó a despertar: el nuevo pone los suyos.
func recoger() -> void:
	_retirar_plantadas()
	cancelar_aliento()
	cancelar_barrido()
	_cancelar_siembra()
	_apagar_brasas()
	if is_instance_valid(_c.pj):
		_a_camara(false)
	if _abierta:
		return
	for n in [_roca, _monticulo]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_roca = null
	_monticulo = null


func al_morir() -> void:
	if _muerto_visto:
		return
	_muerto_visto = true
	var derrumbe := not _c.se_hundio and is_instance_valid(corteza)
	var arrodillado := de_rodillas()
	_retirar_plantadas()
	cancelar_aliento()
	cancelar_barrido()
	_cancelar_siembra()
	if derrumbe:
		_caida = 0.0
		_muerte_bosque(arrodillado)
	else:
		_cerrar_nucleo()
	_apagar_brasas()
	estado = Modo.LIBRE
	_a_camara(false)
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.ocultar_barra()
	_parar_pesado()


# ---------------------------------------------------------------------------------------------------------------------
#  9 · Movimiento pesado (2/12, Pablo: «haz que el elemental tenga un movimiento pesado»). Solo el jefe.
#  Inercia (arranca poco a poco, no frena en seco, giro limitado), pisadas que se notan (temblor de cámara y polvo, solo si ella está cerca) y animación de andar al ritmo real.
#  Combate3D solo llama: `paso_pesado` (en `_mover_paso`), `al_pisada` (en `_sonar_pasos`), `deslizando` y `vel_anim` (en `_animar`). El elemental normal no pasa por nada de esto.
# ---------------------------------------------------------------------------------------------------------------------

const PESADO: bool = true                       ## false = el jefe se mueve como el elemental normal (comparar a ojo)
const K_VEL: float = 0.9                        ## × la velocidad que pide la IA (el normal: 0,7 × goblin; el jefe, ~1,5 u/s): algo menor, que pese pero no sea un caracol
const T_ARRANQUE: float = 0.9                   ## s que tarda en pasar de parado a su velocidad de marcha
const T_FRENADO: float = 0.45                   ## s que tarda en pararse del todo desde su velocidad de marcha (remata el paso; corto)
const GIRO_MAX_GRADOS_S: float = 110.0          ## ° por segundo que puede girar su rumbo al andar (media vuelta en ~1,6 s)
const V_MIN_DESLIZ: float = 0.05                ## u/s por debajo de los cuales se da por parado
const ZANCADA_K: float = ESCALA_JEFE            ## la zancada del clip `walk` crece con el modelo (ELEM_ZANCADA_WALK × esto) y la distancia entre pisadas también
const ANIM_MIN: float = 0.2                     ## velocidad mínima de la animación de andar (al arrancar)
const ANIM_MAX: float = 2.5
const TEMBLOR_PASO: float = 0.085                ## temblor de cámara (0..1) de una pisada con la jugadora pegada a él (la caída de un cuerpo grande es 0,3)
const RADIO_TEMBLOR_PASO: float = 14.0          ## u: a esta distancia o más de la jugadora la pisada no sacude la cámara; entre medias baja linealmente
const POLVO_PASO: float = 0.55                  ## radio (u) del polvo a ras de suelo en el pie que pisa (0 = sin polvo)
const RADIO_POLVO_PASO: float = 16.0            ## u: más lejos de la jugadora no se levanta polvo (no se ve)
const PIE_LADO: float = 0.55                    ## u a un lado del eje del cuerpo a las que cae cada pie (alternando izquierdo y derecho)
const PIE_ADELANTE: float = 0.4                 ## u por delante del centro
const V_MIN_PISADA: float = 0.3                 ## u/s: por debajo, al arrancar o rematar, el paso no es una pisada con peso (suena la de siempre)
const TONO_PASO: float = 0.78                   ## × el tono de `elemental_paso` solo para el jefe (más grave)
const DB_PASO: float = 2.0                      ## dB de más del paso del jefe

var pisadas: int = 0                            ## cuántas pisadas con peso ha dado (pruebas)
var temblores_paso: int = 0                     ## cuántas con temblor de cámara pedido (pruebas)
var polvos_paso: int = 0                        ## cuántas con polvo pedido (pruebas)
var ultimo_temblor_paso: float = 0.0            ## la intensidad de la última pisada (pruebas)
var velocidad: float = 0.0                      ## u/s que lleva ahora (inercia)
var rumbo: Vector3 = Vector3.ZERO               ## hacia dónde anda ahora (ZERO = parado)
var _dt: float = 1.0 / 60.0
var _ticks: int = 0
var _paso_tick: int = -1                        ## el `tick` en que `paso_pesado` movió por última vez
var _largo_paso: float = 0.0
var _en_deslizo: bool = false
var _pie: float = 1.0


## Velocidad de marcha de referencia (u/s) con la que se mide la aceleración: la persecución normal del jefe.
static func velocidad_marcha() -> float:
	return Combate3D.VEL_PERSEGUIR * Combate3D.ELEM_VEL * K_VEL


## ¿Puede moverse con peso ahora? No en la presentación, sentado o dormido, bebiendo, aturdido, congelado, empujado, muerto…
func _pesado_activo() -> bool:
	var c: Combate3D = _c
	if not PESADO or c == null or c.muerto or c.quieto:
		return false
	if _durmiendo or _sentado or (secuencia != null and not _abierta) or estado == Modo.BEBIENDO:
		return false
	if c.stun_timer > 0.0 or c.congelado > 0.0 or c._fase_empuje != Combate3D.FASE_NINGUNA or c.interrupcion > 0.0:
		return false
	return true


func _parar_pesado() -> void:
	velocidad = 0.0
	rumbo = Vector3.ZERO
	_largo_paso = 0.0


## Cada fotograma, ANTES de la IA (lo llama `tick`): cuenta el fotograma y, si no puede pesar ahora (aturdido, sentado…), suelta la inercia.
func _inercia_tick(delta: float) -> void:
	_dt = delta
	_ticks += 1
	if not _pesado_activo():
		_parar_pesado()


## Cada fotograma, DESPUÉS de la IA (`Combate3D._physics_process`): si la IA no ha andado este fotograma (atacando, en rango, charca…), remata el paso frenando poco a poco.
func post_ia(delta: float) -> void:
	if not _pesado_activo():
		return
	if velocidad <= 0.0 or _paso_tick == _ticks:
		return
	velocidad = maxf(0.0, velocidad - velocidad_marcha() / T_FRENADO * delta)
	if velocidad < V_MIN_DESLIZ:
		_parar_pesado()
		return
	_en_deslizo = true
	_c._mover_paso(rumbo * velocidad * delta, false, false)
	_en_deslizo = false


## Lo llama `Combate3D._mover_paso` con el paso que pide la IA (dirección × velocidad × delta): devuelve el que da de verdad (acelerando, con el giro limitado).
func paso_pesado(paso: Vector3, delta: float) -> Vector3:
	if _en_deslizo or not _pesado_activo():
		return paso
	var plano := Vector3(paso.x, 0.0, paso.z)
	if plano.length() < 0.0001:
		return paso
	if delta <= 0.0:
		delta = _dt
	var dir: Vector3 = plano.normalized()
	if _paso_tick == _ticks:
		return dir * _largo_paso                  # segunda llamada del mismo fotograma (rodear un obstáculo): misma longitud, la dirección que pide
	_paso_tick = _ticks
	var v_obj: float = plano.length() / delta * K_VEL
	if rumbo == Vector3.ZERO or velocidad < V_MIN_DESLIZ:
		rumbo = dir                                # parado: arranca ya mirando hacia donde va (el giro limitado es para cambiar de rumbo andando)
	else:
		var ang: float = rumbo.angle_to(dir)
		var tope: float = deg_to_rad(GIRO_MAX_GRADOS_S) * delta
		if ang > tope:
			var lado: float = 1.0 if rumbo.cross(dir).y >= 0.0 else -1.0
			rumbo = rumbo.rotated(Vector3.UP, lado * tope).normalized()
		else:
			rumbo = dir
	if v_obj > velocidad:
		velocidad = minf(v_obj, velocidad + velocidad_marcha() / T_ARRANQUE * delta)
	else:
		velocidad = maxf(v_obj, velocidad - velocidad_marcha() / T_FRENADO * delta)
	_largo_paso = velocidad * delta
	_c.mirada = rumbo                             # el cuerpo mira hacia donde anda de verdad (si no, giraría de golpe aunque el rumbo no)
	return rumbo * _largo_paso


## `_animar`: mientras remata el paso (la IA ya no pide andar) el clip de andar sigue.
func deslizando() -> bool:
	return PESADO and velocidad >= V_MIN_DESLIZ and _paso_tick != _ticks and _pesado_activo()


## Velocidad de la animación de `walk` (duración `dur` s) para que los pies no patinen con la velocidad que lleva ahora.
func vel_anim(dur: float) -> float:
	var v: float = velocidad
	if not PESADO or (v < V_MIN_DESLIZ and not _pesado_activo()):
		v = velocidad_marcha()                    # sin inercia (interruptor apagado, o anda sin que cuente: aturdido…): la de marcha
	return clampf(v * dur / (Combate3D.ELEM_ZANCADA_WALK * ZANCADA_K), ANIM_MIN, ANIM_MAX)


## `Combate3D._sonar_pasos`, en cada pisada (por distancia recorrida: `zancada_sonido`, igual que la zancada del clip). Devuelve true si el sonido ya lo ha dado él (más grave y fuerte);
## false = que suene el de siempre (parado, arrancando o rematando un paso demasiado flojo para pesar).
func al_pisada() -> bool:
	var c: Combate3D = _c
	if not _pesado_activo() or velocidad < V_MIN_PISADA:
		return false
	_pie = -_pie
	pisadas += 1
	Sfx3D.play(c, c.snd_paso, DB_PASO, TONO_PASO)
	var d: float = RADIO_TEMBLOR_PASO + RADIO_POLVO_PASO
	if c.jugador != null and is_instance_valid(c.jugador):
		d = c._dist(c.jugador.position)
	var fuerza: float = clampf(velocidad / velocidad_marcha(), 0.5, 1.0)
	var k: float = clampf(1.0 - d / RADIO_TEMBLOR_PASO, 0.0, 1.0)
	ultimo_temblor_paso = TEMBLOR_PASO * k * fuerza
	if ultimo_temblor_paso > 0.0:
		temblores_paso += 1
		Sensacion3D.temblor_cuerpo_grande(c, ultimo_temblor_paso)
	if POLVO_PASO > 0.0 and d <= RADIO_POLVO_PASO:
		var dir: Vector3 = rumbo if rumbo != Vector3.ZERO else Vector3(0.0, 0.0, 1.0)
		var lado := Vector3(-dir.z, 0.0, dir.x)
		polvos_paso += 1
		Sensacion3D.polvo(c.mundo, c.position + lado * PIE_LADO * _pie + dir * PIE_ADELANTE, POLVO_PASO)
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  10 · Puzle de la columna (2/12, Pablo, MS-206 «B: columna»). Combate3D solo llama: `rango_extra` (en `_rango_ataque`) y `columna_golpeada` (en `_golpe_elemental`).
#  La pieza es ColumnaJefe3D (`; pieza <id> columna <x> <y> jefe=si`): si la jugadora se esconde detrás de una, en línea con él, su puñetazo da en la columna (no en ella), la columna
#  se tumba HACIA él y, si su cuerpo queda bajo la caída, `al_aplastar`: daño grande y aturdimiento. Un solo uso por columna.
# ---------------------------------------------------------------------------------------------------------------------

const COLUMNA_DANO: float = 0.15                ## fracción de su vida máxima que le quita la columna al aplastarlo
const T_ATURDIDO_COLUMNA: float = 4.0           ## s aturdido (el mismo aturdimiento que el muro de fuego y la barrera: `_aturdido_v2`; el de la barrera dura 1,5)
const RANGO_EXTRA_COLUMNA: float = 2.0          ## u de más en su rango de golpe cuando ella está escondida tras una columna (él no puede acercarse: la casilla de la columna lo frena a ~2,3 u de su centro)
const LADO_ESCONDITE: float = 1.4               ## u: ella está «detrás» de la columna si su centro queda a esto o menos del eje él-columna
const LADO_COLUMNA: float = 1.5                 ## u a cada lado del eje de su puño en que da a una columna (como mucho el ancho del puño)
const MARGEN_ALCANCE_COLUMNA: float = 0.5       ## u de más sobre lo que la columna le alcanza al caer (ALTO_COLUMNA + su radio): más lejos el puñetazo no cuenta como golpe a la columna

var columnas_golpeadas: int = 0                 ## cuántas columnas ha tumbado con su puñetazo (pruebas)
var aplastado_veces: int = 0                    ## cuántas veces le ha caído una encima (pruebas)


## Las columnas del puzle que siguen en pie.
func _columnas_en_pie() -> Array:
	var r: Array = []
	for n in _c.get_tree().get_nodes_in_group(ColumnaJefe3D.GRUPO):
		if is_instance_valid(n) and n is ColumnaJefe3D and not (n as ColumnaJefe3D).roto_ya:
			r.append(n)
	return r


## ¿Hay una columna en pie entre él y ella, con ella escondida detrás (a ≤ LADO_ESCONDITE del eje)? Devuelve la columna o null.
func columna_que_la_esconde() -> ColumnaJefe3D:
	var c: Combate3D = _c
	if c.jugador == null or not is_instance_valid(c.jugador) or c.jugador.muerto:
		return null
	var hacia: Vector3 = c.jugador.position - c.position
	hacia.y = 0.0
	var dist: float = hacia.length()
	if dist < 0.1:
		return null
	var f: Vector3 = hacia / dist
	var lat := Vector3(-f.z, 0.0, f.x)
	for col in _columnas_en_pie():
		var rel: Vector3 = (col as Node3D).global_position - c.position
		rel.y = 0.0
		var delante: float = rel.dot(f)
		if delante > 0.5 and delante < dist and absf(rel.dot(lat)) <= LADO_ESCONDITE:
			return col
	return null


## `Combate3D._rango_ataque`: con ella escondida tras una columna pega desde más lejos (si no, la casilla de la columna le impediría acercarse lo bastante y nunca pegaría).
func rango_extra() -> float:
	return RANGO_EXTRA_COLUMNA if columna_que_la_esconde() != null else 0.0


## `Combate3D._golpe_elemental`, al caer el puño (`f` = hacia dónde mira, `k` = su escala): si una columna en pie queda en el área del puñetazo y ella NO está delante de ella,
## el puño da en la columna: la tumba hacia él y el puñetazo no llega a la jugadora (devuelve true: Combate3D no le hace daño). Si ella está más cerca que la columna, se lo lleva ella.
func columna_golpeada(f: Vector3, k: float) -> bool:
	var c: Combate3D = _c
	var lat := Vector3(-f.z, 0.0, f.x)
	var delante_j: float = INF
	if c.jugador != null and is_instance_valid(c.jugador) and not c.jugador.muerto:
		var rj: Vector3 = c.jugador.position - c.position
		rj.y = 0.0
		var dj: float = rj.dot(f)
		if dj >= -0.3 and dj <= Combate3D.ELEM_ALCANCE_GOLPE * k and absf(rj.dot(lat)) <= Combate3D.ELEM_ANCHO_GOLPE * k:
			delante_j = dj
	var tope: float = minf(Combate3D.ELEM_ALCANCE_GOLPE * k, MuroAgrietado3D.ALTO_COLUMNA + _radio() + MARGEN_ALCANCE_COLUMNA)
	var mejor: ColumnaJefe3D = null
	var d_mejor: float = INF
	for col in _columnas_en_pie():
		var rel: Vector3 = (col as Node3D).global_position - c.position
		rel.y = 0.0
		var delante: float = rel.dot(f)
		if delante < 0.0 or delante > tope or absf(rel.dot(lat)) > minf(Combate3D.ELEM_ANCHO_GOLPE * k, LADO_COLUMNA):
			continue
		if delante_j < delante - 0.3:
			continue                                 # ella está por delante de la columna: el puño la alcanza a ella primero
		if delante < d_mejor:
			d_mejor = delante
			mejor = col
	if mejor == null or not mejor.golpeada_por_jefe(c):
		return false
	columnas_golpeadas += 1
	PlayLog.event("elemental_jefe_golpea_columna", {"distancia": snappedf(d_mejor, 0.1)})
	return true


## La columna le ha caído encima: daño grande y aturdido (por el camino del muro de fuego/barrera: `_aturdido_v2`).
func al_aplastar(_col: ColumnaJefe3D) -> void:
	var c: Combate3D = _c
	if c.muerto:
		return
	aplastado_veces += 1
	_abandonar("columna")                            # si iba a beber o bebía, lo deja
	c.receive_damage(c.vida_max * COLUMNA_DANO)
	PlayLog.event("elemental_jefe_aplastado", {"vida": snappedf(c.health, 0.1), "s": T_ATURDIDO_COLUMNA})
	if c.muerto:
		return
	c._cancelar_ataque()
	c._aturdido_v2 = true
	c._aturdir(T_ATURDIDO_COLUMNA)
	c._cancelar_raices()
	c.texto_grande("¡Aplastado!", Color(1.0, 0.7, 0.3), 0.2)
