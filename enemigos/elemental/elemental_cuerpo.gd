# ElementalJefe, capa 1 de 10: base: señal, constantes y estado compartidos, y el cuerpo (tamaño, cámara, movimiento pesado).
extends RefCounted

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

var secuencia: SecuenciaJefe = null             ## el director, si la pieza lleva `secuencia=si`

var modo_aparicion: String = "suelo"            ## «suelo» (sube desde debajo del suelo) o «muerte» (el clip `death` AL REVÉS: de tumbado a de pie)

var _abierta: bool = false                      ## el combate está abierto (barra visible)

var _monticulo: Node3D = null

var _durmiendo: bool = false

var _margen_entrada := 0.0

var _encuadrar_frontera := false

var _t_alerta: float = 0.0                      ## s que le quedan de ir tras ella aunque la vea más lejos de RADIO_SOLTAR (se pone al abrir la secuencia)

var _sentado: bool = false

var _roca: Node3D = null

var _tw_guardia: Tween = null

func _ap_pj() -> AnimationPlayer:
	return _c.pj.get("_ap") as AnimationPlayer if _c.pj != null else null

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

## Radio de su cuerpo (el mismo que usa `Combate3D._cabe_con_cuerpo`).
func _radio() -> float:
	return 0.7 * _c.altura / Combate3D.ELEM_ALTO_REF

## Los puntos se reservan al levantar los brazos. El aviso y la colisión
## usan la misma posición, incluso si la jugadora se mueve durante el gesto.
const Semilla := preload("res://enemigos/semilla_xiganton.gd")

var _plantadas: Array[Semilla] = []

# Aliento del bosque. La dirección se fija al abrir el pecho. En la
# aspiración se puede cortar el ataque, al soltarlo solo queda esquivar.
const Trazos := preload("res://enemigos/trazos_xiganton.gd")

func sacudir(fuerza: float) -> void:
	if not is_instance_valid(_c.jugador):
		return
	var cerca := 1.0 - smoothstep(2.0, 15.0, _c._dist(_c.jugador.position))
	if cerca > 0.0:
		Sensacion3D.temblor_cuerpo_grande(_c, fuerza * cerca)

var heridas := 0

var raices_quemadas := 0

var _brasas: Array[TiranteEnredadera3D] = []

var _caida := 0.0

var _nucleo: MeshInstance3D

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
