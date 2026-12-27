extends Node3D
## 25/12/2026 · VÍBORA PROVISIONAL (nació en primitivas; ahora con su modelo, `pt_vibora_modelo.gd`) para contestar «¿se lee el surco con la cámara de ruinas?» (docs/conceptos/vibora/FICHA_VIBORA.md).
## Se la hiere y se la mata con los hechizos de verdad (lo que recibe: `pt_vibora_diana.gd`). La mueve y le da el turno `escenas/pt_vibora_surco.gd` (`coord`); aquí están su ciclo y su dibujo.
## Sin `class_name`: se usa con `preload`, para no depender de la caché de clases.
##
##   AL_SOL → (ella a ≤ DIST_DESPIERTA) SE_ENTIERRA → SURCO → ASOMA → MUERDE → TENDIDA → SE_ENTIERRA → APARTA → SURCO…
## 26/12: si el primer mordisco no quita vida y la jugadora sigue cerca, MUERDE → RECOGE → ASOMA → MUERDE → TENDIDA (un segundo mordisco por salida).
## 27/12 (terrazas de Gondemunde, `escenas/viboras_bancal.gd`): si el suelo se moja no puede excavar: sale, queda tendida y se RETIRA reptando a su piedra. Si la jugadora deja su bancal, vuelve a ella.
## Si bajo tierra pisa fuego vivo de un hechizo, la tierra prende (T_PRENDE) y sale ARDIENDO → SE_ENTIERRA; después respeta el fuego T_RESPETA s.

const Diana = preload("res://escenas/pt_vibora_diana.gd")
const Modelo = preload("res://escenas/pt_vibora_modelo.gd")
const Tierra = preload("res://escenas/pt_vibora_tierra.gd")       ## cómo se ve la tierra que remueve
const Fuego = preload("res://escenas/pt_vibora_fuego.gd")         ## las llamas del surco y del cuerpo (solo dibujo)
const SHADER_ARDIENDO: Shader = preload("res://presentacion/vfx/toy/ardiendo_cuerpo.gdshader")

# ---- Vida ----
const VIDA: float = 80.0                   ## era 50 (goblin): en la partida del 26/12 una sola flecha de fuego la mataba en 1 s. Defensa de goblin (`Dano.DEF_GOBLIN`); sin debilidades
const T_DESVANECE: float = 1.0             ## s que tarda la muerta en desaparecer
const PARTES_SEGMENTOS: Array = [2, 5, 8, 11, 14]       ## segmentos que llevan parte golpeable (más la cabeza y la boca del agujero)
const T_VENTANA_CONTINUO: float = 0.12     ## s: los tics de una zona sobre varias partes a la vez cuentan como uno

# ---- Ciclo (valores de partida de la ficha: Pablo los ajusta aquí) ----
const DIST_DESPIERTA: float = 5.0          ## casillas: al acercarse esto se entierra
# Surco (26/12, era 1,9 fija): de lejos va deprisa para no hacer esperar; al llegar frena, para que se la vea venir (la jugadora anda a 1,6 y corre a 3,0).
const VEL_SURCO_LEJOS: float = 3.4         ## u/s a DIST_LENTO casillas o más de la jugadora
const VEL_SURCO_CERCA: float = 2.1         ## u/s a DIST_CERCA casillas o menos
const DIST_LENTO: float = 4.0              ## casillas
const DIST_CERCA: float = 2.0              ## casillas
const ALCANCE_ASOMA: float = 1.25          ## casillas: a esta distancia (o menos) puede asomar. Era 1,4: corriendo de lado se salía de la franja (1,5 de largo) por lejos; con menos de 1,2 no llega a quien está en la losa
const T_AVISO: float = 0.65                ## s con medio cuerpo fuera y el aviso en el suelo, antes de lanzarse (era 0,55: ahora el aviso la sigue y hay que leer dónde se fija)
# Apunta por delante (26/12): el único mordisco de la partida se esquivó solo andando.
const GIRO_MAX: float = 140.0              ## °/s que puede girar el aviso: la sigue, pero un quiebro cerrado se le escapa
const T_FIJA: float = 0.5                  ## s antes del golpe en que deja de seguirla (borde blanco). Se pidió 0,32: medido, quien cambia de sentido al verlo tarda ~0,3 s en frenar y darse la vuelta y no salía de la franja
const VEL_J_MAX: float = 3.3               ## u/s: tope de la velocidad que se le supone (corre a 3,0): un empujón no manda el aviso lejos
const ACEL_J: float = 14.0                 ## u/s²: lo más que cambia la velocidad supuesta. Sigue su arranque (0 a 3 en 0,2 s) sin retraso y un tirón de un fotograma solo mueve 0,5 u/s
const SALTO_J: float = 1.2                 ## u en un fotograma: es un teletransporte, no velocidad
# Segundo mordisco: si el primero no le quita vida (salvo parado con la guardia: premio por parar).
const DIST_SEGUNDO: float = 1.7            ## casillas del agujero: más lejos no llega
const T_RECOGE: float = 0.25               ## s en volver a la S
const T_AVISO2: float = 0.45               ## s de aviso del segundo (ya se sabe dónde está: menos que el primero)
const T_FIJA2: float = 0.42                ## s antes del golpe en que se fija el segundo. Se pidió 0,30: medido, con eso el segundo no lo esquivaba nadie andando ni corriendo
const T_MORDIDA: float = 0.20              ## s que tarda en estirarse; el golpe se comprueba al final
const LARGO_FRANJA: float = 1.5            ## casillas
const MEDIO_ANCHO_FRANJA: float = 0.6      ## u (era 0,7: con el aviso siguiéndola, 0,7 no dejaba salir a quien cambia de sentido)
const DANO: float = 12.0
const VENENO_DPS: float = 3.0
const VENENO_S: float = 3.0
## s estirada en el suelo: la ventana para pegarle. Subida de 1,2 a 2,6 con la partida de Pablo del 25/12 (run_2026-12-25T16-50-53): del mordisco al primer hechizo
## directo soltado pasaron 1,42 · 0,89 · 1,75 · 1,31 · 0,99 s; con 1,2, tres de cinco llegaban tarde.
## A eso se suma lo que tarda la flecha en llegar (1,0 s a 2 casillas): con 2,0 la más lenta seguía sin dar.
const T_TENDIDA: float = 2.6
const T_REACCION: float = 0.7              ## s desde un golpe directo (tendida o ardiendo) hasta enterrarse: el siguiente hechizo ya no la pilla tumbada
const T_ENTIERRA: float = 0.4              ## s
const T_APARTA: float = 1.0                ## s bajo tierra apartándose antes de volver a por ella (era 1,5: con 80 de vida hay más salidas y la espera pesaba)
const DIST_APARTA: float = 3.2             ## casillas a las que se va mientras tanto

# ---- El fuego del suelo (26/12) ----
const T_PRENDE: float = 0.45               ## s desde que la tierra prende hasta que sale (se ve correr el reguero y ella sigue avanzando)
const T_ARDIENDO: float = 2.2              ## s fuera del agujero retorciéndose: la ventana que se gana con el fuego de suelo
const DANO_PRENDE: float = 6.0             ## al prender
const DANO_ARDE_MAX: float = 6.0           ## como mucho otro tanto de quemadura y zona mientras arde: el fuego la saca, pero el daño lo pone la jugadora
const T_RESPETA: float = 6.0               ## s que luego rodea el fuego vivo (dura más que un charco de flecha, ~3 s: no se encadena)
const DANO_ROCE: float = 5.0               ## tocar el cuerpo ardiendo
const T_ROCE: float = 0.8                  ## s entre roces
const RADIO_ROCE: float = 0.55             ## u: la cápsula de una parte (0,36) más el cuerpo de la jugadora
const T_APAGA: float = 0.3                 ## s que tarda la tierra en ahogar el fuego al enterrarse
const TOPE_ZONA: float = 10.0              ## lo más que le quita la zona de un hechizo en una salida (la zona de la flecha de fuego daba 40 de 57)
const TOPE_QUEMA: float = 6.0             ## lo más que le quita la quemadura en una salida: con fuego de suelo solo (zona 10 + 6) hacen falta 5 salidas o más
# Golpe directo de agua y tierra: medido, hacían 7,6 y 11,5 frente a los 27 del fuego (golpe, zona y quemadura): 11 y 7 salidas contra 4. Con esto, 4 las tres.
const FACTOR_DIRECTO: Dictionary = {"agua": 3.0, "tierra": 2.0}
const GRACIA_SACADA: float = 0.6           ## s tras sacarla en que el golpe del Pulso que la sacó no cuenta para enterrarse

# ---- Lo que se ve del surco: [Sutil, Normal, Marcado] ----
const NOMBRE_MODO: Array = ["Sutil", "Normal", "Marcado"]
const MONTICULO_ALTO: Array = [0.16, 0.26, 0.40]        ## u: de aquí sale la altura del cuerno (la tierra, en pt_vibora_tierra.gd)
const CUERNO_ASOMA: float = 0.45           ## u de cuerno por encima del montículo
const CUERNO_ESCALA: float = 2.0           ## el cuerno del modelo, entero y sin deformar; lo que sobra queda hundido

# ---- Aspecto ----
const C_PIEDRA := Color(0.44, 0.39, 0.33)          ## parda y apagada: que mande la víbora, no la losa
const SEGMENTOS: int = 15
const PASO_SEGMENTO: float = 0.22          ## u entre los puntos del cuerpo que siguen las dianas
const VISIBLE_BAJO: float = -0.09          ## u: un punto del cuerpo más hundido que esto ya no asoma
const RETRASO_NUCA: float = 0.33           ## u: la línea empieza en la nuca; así el morro llega donde llegaba la cabeza de la primera versión
const ALTO_PIEDRA: float = 0.16
const RADIO_PIEDRA: float = 0.90

## 26/12/2026 · VIVA (docs/PLAN_PULIDO_ANIMACIONES_2026-12-26.md, fase 4): al sol respira, saca la lengua y vigila a quien se acerca; tendida jadea e intenta levantarse; al recibir,
## un latigazo le recorre el cuerpo; y muere retorciéndose hasta quedar panza arriba. Solo dibujo: las dianas siguen la postura quieta de siempre. false = como antes.
static var VIVA: bool = true
const DIST_VIGILA: float = 7.5             ## casillas: a esta distancia empieza a levantar la cabeza (a DIST_DESPIERTA se entierra)
const T_SACUDE: float = 0.45               ## s del latigazo de un golpe
const T_AGONIA: float = 1.1                ## s que se retuerce y cae antes de empezar a desvanecerse

const VEL_RETIRA: float = 2.5              ## u/s reptando a la vista hacia su piedra
const T_ENROSCA: float = 0.5               ## s en volver a enroscarse al llegar
const T_EMERGE: float = 0.45               ## s en salir por su piedra al volver bajo tierra

enum Estado { AL_SOL, SE_ENTIERRA, SURCO, ASOMA, MUERDE, TENDIDA, APARTA, ARDIENDO, RECOGE, RETIRA }
const NOMBRE_ESTADO: Array = ["al_sol", "se_entierra", "surco", "asoma", "muerde", "tendida", "aparta", "ardiendo", "recoge", "retira"]

var coord: Node = null                     ## pt_vibora_surco.gd
var casa: Vector3 = Vector3.ZERO           ## su piedra (a ras de suelo)
var casa_celda: Vector2i = Vector2i.ZERO
var estado: int = Estado.AL_SOL
var t: float = 0.0                         ## s en el estado
var rumbo: Vector3 = Vector3(0, 0, 1)      ## hacia dónde avanza o muerde
var meta: Vector3 = Vector3.ZERO           ## adónde va el surco (lo pone el coordinador)
var mordiscos: int = 0
var aciertos: int = 0                      ## mordiscos que han quitado vida
var ultimo_turno: int = 0                  ## cuándo mordió por última vez (número de turno): caza la que más lleva esperando
var muerta: bool = false
var maestra: Combate3D = null              ## la vida y los estados (`pt_vibora_diana.gd`)
var partes: Array[Combate3D] = []          ## lo golpeable a lo largo del cuerpo; la 0 es la boca del agujero

var _golpes_de: Dictionary = {}            ## clave del golpe -> parte que lo recibió (el mismo por otra parte no cuenta)
var _reloj: float = 0.0
var _cont_t: float = -1.0                  ## ventana del daño continuo: cuándo empezó, cuánto lleva cada parte y cuánto se ha aplicado
var _cont_suma: Dictionary = {}
var _cont_dado: float = 0.0
var _ultimo_elemento: String = ""
var _ultimos_glifos: Array = []
var _via: String = ""                      ## por dónde llegó el último daño (para el registro): golpe, golpe_f, zona, quemadura, veneno
var _t_muerte: float = 0.0
var _materiales: Array[StandardMaterial3D] = []
var _primera_vez: bool = true              ## el primer entierro (desde la piedra) no lleva la espera apartándose
var _aviso: AvisoAtaque3D = null
var _t_fijado: float = 0.0
var _origen: Vector3 = Vector3.ZERO        ## boca del agujero al asomar
var _pose_al_entrar: int = Estado.AL_SOL   ## de qué postura se está enterrando
var _tierra: Node3D = null                 ## pt_vibora_tierra.gd
var _agujero_abierto: bool = false

var mordisco_n: int = 1                    ## cuál de los dos mordiscos de la salida (1 o 2)
var fijado: bool = false                   ## el aviso ya no la sigue
var _jp_antes: Vector3 = Vector3.INF
var _vel_j: Vector3 = Vector3.ZERO         ## velocidad suavizada de la jugadora (para apuntar por delante)
var _fuego: Node3D = null                  ## reguero del surco
var _fuego_cuerpo: Node3D = null           ## llamas sobre el cuerpo mientras arde
var _capa: ShaderMaterial = null           ## el cuerpo incandescente
var _capa_k: float = 0.0
var _rastro := PackedVector3Array()        ## por dónde ha pasado bajo tierra
var _t_prende: float = -1.0                ## < 0: no está prendiendo
var _t_respeta: float = 0.0
var _t_reaccion: float = -1.0              ## < 0: no le han dado en esta salida (tendida o ardiendo)
var _t_roce: float = 0.0
var _sacada: bool = false
var _zona_dada: float = 0.0                ## lo que las zonas le han quitado en esta salida
var _arde_dado: float = 0.0                ## quemadura y zona desde que prendió
var _quema_dada: float = 0.0               ## quemadura de esta salida
var _gastadas: Dictionary = {}             ## instance_id de los charcos de fuego que ya la quemaron: esos no la vuelven a sacar
var atascada: bool = false                 ## bajo tierra, rodeada de fuego y esperando

var _vigila: float = 0.0                   ## 0..1: cuánto ha levantado la cabeza para mirarla
var _hacia_j: Vector3 = Vector3.ZERO       ## hacia dónde está ella (en planta)
var _sacude_t: float = -1.0                ## s desde el último golpe (< 0: ninguno)
var _sacude_f: float = 0.0                 ## su fuerza: 1 un golpe, menos la quemadura o el veneno
var _t_tendida: float = 0.0                ## s que llevaba tendida al empezar a enterrarse
var _al_morir := PackedVector3Array()      ## cómo tenía el cuerpo al morir
var _en_piedra: bool = false               ## ha muerto sobre su piedra: no hay agujero

var _emerge: float = 0.0                   ## 1..0: saliendo por su piedra
var _huella := PackedVector3Array()        ## por dónde ha pasado la cabeza al retirarse (lo último, al final)
var _t_enrosca: float = -1.0
var _de_piedra: bool = false               ## muerde desde su piedra, sin excavar (todo mojado alrededor)
var _sin_agujero: bool = false             ## está fuera sin haber salido de la tierra
var _rosca := PackedVector3Array()         ## los huesos de la postura enroscada sobre su piedra
var _suelta := PackedVector3Array()        ## los huesos al empezar a enroscarse

var _cuerpo: Node3D
var _modelo: Node3D                        ## pt_vibora_modelo.gd
var _centro_rosca: Vector3 = Vector3.ZERO  ## centro en planta de la postura enroscada, para ponerla sobre la piedra
var _segmentos: Array[Node3D] = []
var _cabeza: Node3D
var _surco_nodo: Node3D
var _cuerno_surco: Node3D


func montar(p_coord: Node, celda: Vector2i) -> void:
	coord = p_coord
	casa_celda = celda
	casa = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	_construir()
	_construir_dianas()
	volver_a_casa()


func volver_a_casa() -> void:
	_quitar_aviso()
	estado = Estado.AL_SOL
	t = 0.0
	position = casa
	meta = casa
	rumbo = Vector3(0, 0, 1)
	_primera_vez = true
	ultimo_turno = 0
	_agujero_abierto = false
	mordisco_n = 1
	fijado = false
	_jp_antes = Vector3.INF
	_vel_j = Vector3.ZERO
	_rastro.clear()
	_t_prende = -1.0
	_t_respeta = 0.0
	_t_reaccion = -1.0
	_sacada = false
	_zona_dada = 0.0
	_quema_dada = 0.0
	_arde_dado = 0.0
	_gastadas.clear()
	atascada = false
	_vigila = 0.0
	_emerge = 0.0
	_t_enrosca = -1.0
	_de_piedra = false
	_sin_agujero = false
	_sacude_t = -1.0
	_en_piedra = false
	_modelo.matiz = {}
	_fuego.limpiar()
	_fuego_cuerpo.limpiar()
	_capa_k = 0.0
	_modelo.poner_capa(null)
	_tierra.limpiar()
	_curar()
	_dibujar()
	_modelo.poner_postura("enroscada", Vector3(0.0, ALTO_PIEDRA, 0.0) - _centro_rosca)
	_rosca = _modelo.origenes.duplicate()
	_actualizar_dianas()


func bajo_tierra() -> bool:
	return estado == Estado.SURCO or estado == Estado.APARTA


func atacando() -> bool:
	return estado == Estado.ASOMA or estado == Estado.MUERDE or estado == Estado.RECOGE


func prendiendo() -> bool:
	return _t_prende >= 0.0


## ¿Puede sacarla ahora el fuego del suelo?
func puede_prender() -> bool:
	return not muerta and bajo_tierra() and _t_prende < 0.0 and _t_respeta <= 0.0


## Un fotograma. `j` = Jugador3D.
func paso(delta: float, j: Jugador3D) -> void:
	_reloj += delta
	_medir_velocidad(j, delta)
	if muerta:
		_desvanecer(delta)
		return
	_t_respeta = maxf(0.0, _t_respeta - delta)
	_t_roce = maxf(0.0, _t_roce - delta)
	_estados(delta)
	if muerta:
		return                              # la ha matado el fuego o el veneno
	t += delta
	var al_j: Vector3 = j.position - position
	al_j.y = 0.0
	_hacia_j = al_j
	var cerca: bool = estado == Estado.AL_SOL and al_j.length() < DIST_VIGILA * Terreno3D.casilla
	_vigila = move_toward(_vigila, 1.0 if cerca else 0.0, delta / 0.45)
	if _sacude_t >= 0.0:
		_sacude_t = _sacude_t + delta if _sacude_t < T_SACUDE else -1.0
	match estado:
		Estado.AL_SOL:
			_emerge = maxf(0.0, _emerge - delta / T_EMERGE)
			if _toca_recortar(delta) and coord.puede_salir(self):
				_log("entierra", {"desde": "golpe"})
				_enterrar()
			elif al_j.length() <= DIST_DESPIERTA * Terreno3D.casilla and coord.presa_dentro() and coord.puede_salir(self):
				_log("entierra", {"distancia": snappedf(al_j.length(), 0.1), "desde": "piedra"})
				_enterrar()
		Estado.SE_ENTIERRA:
			if t >= T_ENTIERRA:
				_cambiar(Estado.SURCO if _primera_vez else Estado.APARTA)
				_primera_vez = false
		Estado.SURCO:
			_avanzar(delta, al_j.length())
			_fuego_del_suelo(delta)
			_suelo_del_bancal()
		Estado.APARTA:
			_avanzar(delta, al_j.length())
			if t >= T_APARTA:
				_cambiar(Estado.SURCO)
			_fuego_del_suelo(delta)
			_suelo_del_bancal()
		Estado.ASOMA:
			_apuntar(j, delta)
			var aviso: float = _t_aviso()
			if t >= aviso:
				var sobra: float = t - aviso        # lo que se pasa del fotograma: el golpe cae a la vez que el aviso
				_cambiar(Estado.MUERDE)
				t = sobra
		Estado.MUERDE:
			if t >= T_MORDIDA:
				if _golpear(j):
					_log("recoge", {})
					_cambiar(Estado.RECOGE)
				else:
					_cambiar(Estado.TENDIDA)
		Estado.RECOGE:
			if t >= T_RECOGE:
				_segundo_aviso()
		Estado.TENDIDA:
			var corta: bool = _toca_recortar(delta)
			if (corta or t >= T_TENDIDA) and (_de_piedra or coord.mojada(Terreno3D.celda_de(_origen))):
				_retirarse()
			elif corta:
				_log("recorta", {"desde": "tendida"})
				_enterrar()
			elif t >= T_TENDIDA:
				_log("entierra", {"desde": "tendida"})
				_enterrar()
		Estado.RETIRA:
			_reptar(delta)
		Estado.ARDIENDO:
			_roce(j)
			if _toca_recortar(delta):
				_log("recorta", {"desde": "ardiendo"})
				_enterrar()
			elif t >= T_ARDIENDO:
				_log("entierra", {"desde": "ardiendo"})
				_enterrar()
	_dibujar()
	_tierra.paso(delta)
	_actualizar_dianas()
	_dibujar_vida(delta)
	_dibujar_fuego(delta)


## Bajo tierra: si la tierra se ha mojado, la echa fuera. Si está en su piedra y la jugadora ya no está en el bancal (o el agua le cierra la salida), sube a tomar el sol.
func _suelo_del_bancal() -> void:
	if muerta or not bajo_tierra() or prendiendo():
		return
	if coord.mojada(Terreno3D.celda_de(position)):
		sacar("agua")
	elif (not coord.presa_dentro() or not coord.puede_salir(self)) and Vector2(position.x - casa.x, position.z - casa.z).length() < 0.3:
		_tierra.cerrar(position)
		position = casa
		_emerge = 1.0
		_primera_vez = true
		coord.suelta_turno(self)
		_cambiar(Estado.AL_SOL)
		_log("vuelve", {"por": "sola"})


## No puede excavar: se va reptando, a la vista y sin morder, hasta su piedra seca.
func _retirarse() -> void:
	var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
	_huella = PackedVector3Array()
	for k in 0 if _de_piedra else 8:                   # lo que aún no ha salido viene por detrás del agujero, bajo el labio
		_huella.append(Vector3(position.x, -0.5 + 0.07 * k, position.z) + h * (-0.8 + 0.1 * k))
	var linea: PackedVector3Array = _modelo.origenes
	for i in range(linea.size() - 1, -1, -1):
		if linea[i].y > 0.05:
			var q := Vector3(position.x + linea[i].x, Modelo.ALTO_EJE, position.z + linea[i].z)
			if _huella.is_empty() or q.distance_to(_huella[_huella.size() - 1]) > 0.04:
				_huella.append(q)
	if _huella.is_empty():
		_huella.append(Vector3(position.x, Modelo.ALTO_EJE, position.z))
	if not _de_piedra:
		_tierra.cerrar(_origen)
	_de_piedra = false
	_sin_agujero = true
	_t_enrosca = -1.0
	_golpes_de.clear()
	_t_reaccion = -1.0
	_cambiar(Estado.RETIRA)
	var nuca: Vector3 = _huella[_huella.size() - 1]
	position = Vector3(nuca.x, casa.y, nuca.z)
	_log("retira", {})


func _reptar(delta: float) -> void:
	if _t_enrosca >= 0.0:
		_t_enrosca += delta
		if _t_enrosca >= T_ENROSCA:
			_t_enrosca = -1.0
			_primera_vez = true
			_cambiar(Estado.AL_SOL)
			_log("vuelve", {"por": "agua"})
		return
	var d: Vector3 = casa - position
	d.y = 0.0
	if d.length() < 0.75:
		_suelta = PackedVector3Array()
		for p in _modelo.origenes:
			_suelta.append(p + position - casa)
		position = casa
		_t_enrosca = 0.0
		return
	var lado := Vector3(-d.z, 0.0, d.x).normalized()
	rumbo = (d.normalized() + lado * 0.75 * cos(t * 6.5)).normalized()           # serpentea
	position += rumbo * VEL_RETIRA * delta
	_huella.append(Vector3(position.x, Modelo.ALTO_EJE, position.z))
	if _huella.size() > 160:
		_huella = _huella.slice(_huella.size() - 160)


## El cuerpo sigue por donde pasó la cabeza; al llegar, se enrosca.
func _linea_retira() -> PackedVector3Array:
	var linea := PackedVector3Array()
	if _t_enrosca >= 0.0:
		var k: float = smoothstep(0.0, 1.0, _t_enrosca / T_ENROSCA)
		var a: PackedVector3Array = _a_largos(_suelta)
		var b: PackedVector3Array = _a_largos(_rosca)
		for i in a.size():
			linea.append(a[i].lerp(b[i], k) + Vector3(0.0, 0.12 * sin(PI * k), 0.0))
		return linea
	for i in range(_huella.size() - 1, -1, -1):
		linea.append(_huella[i] - Vector3(position.x, 0.0, position.z))
	return linea


func _toca_recortar(delta: float) -> bool:
	if _t_reaccion < 0.0:
		return false
	_t_reaccion += delta
	return _t_reaccion >= T_REACCION


## La velocidad de la jugadora, recortada y sin saltos.
func _medir_velocidad(j: Jugador3D, delta: float) -> void:
	var p: Vector3 = j.position
	if _jp_antes.is_finite() and delta > 0.0:
		var d: Vector3 = p - _jp_antes
		d.y = 0.0
		if d.length() > SALTO_J:
			_vel_j = Vector3.ZERO
		else:
			_vel_j = _vel_j.move_toward((d / delta).limit_length(VEL_J_MAX), ACEL_J * delta)
	_jp_antes = p


func _t_aviso() -> float:
	return T_AVISO if mordisco_n == 1 else T_AVISO2


## El rumbo sigue a donde estará la jugadora cuando caiga el golpe, con giro limitado, y se fija T_FIJA antes.
func _apuntar(j: Jugador3D, delta: float) -> void:
	if fijado:
		return
	var queda: float = _t_aviso() - t + T_MORDIDA
	var d: Vector3 = j.position + _vel_j * queda - _origen
	d.y = 0.0
	if d.length() > 0.05:
		var giro: float = rumbo.signed_angle_to(d.normalized(), Vector3.UP)
		var tope: float = deg_to_rad(GIRO_MAX) * delta
		rumbo = rumbo.rotated(Vector3.UP, clampf(giro, -tope, tope)).normalized()
	if queda <= (T_FIJA if mordisco_n == 1 else T_FIJA2) + 0.001:
		fijado = true
		_t_fijado = t
	_colocar_aviso()


## La franja dibujada es la que golpea: el aviso se mueve con `rumbo` y `_origen`, que es lo que mira `en_franja`.
func _colocar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.dir = rumbo
		_aviso.centro = _origen
		_aviso._colocar()


func _sacar_aviso() -> void:
	_quitar_aviso()
	fijado = false
	_t_fijado = 0.0
	_aviso = AvisoAtaque3D.rectangulo(coord.mundo, _origen, rumbo, LARGO_FRANJA * Terreno3D.casilla, MEDIO_ANCHO_FRANJA, _t_aviso() + T_MORDIDA, self, 0.0)
	_aviso.ventana = T_FIJA if mordisco_n == 1 else T_FIJA2        # el borde se pone blanco justo cuando deja de seguirla


func _segundo_aviso() -> void:
	mordisco_n = 2
	_cambiar(Estado.ASOMA)
	_sacar_aviso()


## Bajo tierra: si pisa fuego vivo, la tierra prende; el reguero corre por su rastro mientras ella sigue, y sale.
func _fuego_del_suelo(delta: float) -> void:
	if _rastro.is_empty() or _rastro[_rastro.size() - 1].distance_to(position) > 0.08:
		_rastro.append(position)
		if _rastro.size() > 30:
			_rastro = _rastro.slice(_rastro.size() - 30)
	if _t_prende < 0.0:
		if puede_prender() and fuego_en(position):
			prender("hechizo")
		return
	_t_prende += delta
	var linea := PackedVector3Array()
	var desde: int = maxi(0, _rastro.size() - 6 - int(_t_prende * 12.0))
	for i in range(desde, _rastro.size()):
		linea.append(_rastro[i])
	linea.append(position)
	_fuego.seguir(linea)
	if _t_prende >= T_PRENDE:
		_salir_ardiendo()


## ¿Hay fuego vivo de un hechizo en el suelo de `p`? Los charcos que ya la quemaron en una salida no cuentan.
func fuego_en(p: Vector3) -> bool:
	var c: Vector2i = Terreno3D.celda_de(p)
	for z in coord.zonas_de_fuego():
		if _gastadas.has(z.get_instance_id()):
			continue
		if (z.toca_muro(p, 0.2) if z.muro != null else z.celdas.has(c)):
			return true
	return false


func prender(por: String) -> void:
	if not puede_prender():
		return
	_t_prende = 0.0
	_fuego.limpiar()
	_fuego.prender(position)
	_log("prende", {"por": por, "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})


func _salir_ardiendo() -> void:
	_t_prende = -1.0
	_origen = position
	rumbo = _rumbo_sobre_tierra()
	_cambiar(Estado.ARDIENDO)
	_nueva_salida()
	_sacada = true
	_arde_dado = 0.0
	_t_roce = 0.0
	atascada = false
	_tierra.reventon(position, 1.2)
	_fuego.reventon(position)
	coord.suelta_turno(self)
	maestra.quemando = T_ARDIENDO + 0.05
	maestra._tick_fuego = 0.5
	_log("ardiendo", {"celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
	_dibujar()
	_actualizar_dianas()
	maestra.position = partes[1].position
	_via = "prende"
	_ultimos_glifos = []
	_ultimo_elemento = "fuego"
	_tic(DANO_PRENDE, "fuego")


func _nueva_salida() -> void:
	_zona_dada = 0.0
	_quema_dada = 0.0
	_t_reaccion = -1.0
	_sacada = false


## Tocar el cuerpo ardiendo quema, por la vía normal (guardia, voltereta e invulnerabilidad valen).
func _roce(j: Jugador3D) -> void:
	if _t_roce > 0.0 or j.muerto:
		return
	for d in partes:
		if d.activa and Vector2(d.position.x - j.position.x, d.position.z - j.position.z).length() <= RADIO_ROCE:
			_t_roce = T_ROCE
			var antes: float = j.vida
			j.recibir_dano(DANO_ROCE, d.position)
			_log("roce", {"dio": j.vida < antes - 0.001})
			return


func _apagar_fuego(motivo: String) -> void:
	_log("apaga", {"por": motivo})
	_fuego.apagar(T_APAGA, true)
	_fuego_cuerpo.apagar(T_APAGA, true)


## Las llamas sobre el cuerpo y el brillo incandescente.
func _dibujar_fuego(delta: float) -> void:
	var arde: bool = estado == Estado.ARDIENDO and not muerta
	if arde and maestra.quemando <= 0.0 and _capa_k > 0.5:
		_apagar_fuego("agua")                          # un golpe que apaga (agua, hielo…) también apaga lo que se ve
		_capa_k = 0.45
		return
	if arde and maestra.quemando > 0.0:
		var linea := PackedVector3Array()
		for i in range(9):
			var p: Vector3 = _modelo.punto_del_cuerpo(float(8 - i) * 0.36 + 0.02)
			if p.y > VISIBLE_BAJO:
				linea.append(position + p + Vector3(0.0, -0.06, 0.0))
		if linea.size() >= 2:
			_fuego_cuerpo.seguir(linea)
		_capa_k = minf(1.0, _capa_k + delta / 0.15)
	else:
		_capa_k = maxf(0.0, _capa_k - delta / T_APAGA)
	if _capa_k > 0.0 and maestra._destello > 0.0 and maestra._destello_continuo:
		maestra._destello = 0.0                        # los tics de la quemadura no parpadean: las llamas ya lo cuentan
	if _capa_k > 0.0 and maestra._destello <= 0.0:     # con un golpe, el destello limpio de siempre (los dos juntos daban un rosa plano)
		_capa.set_shader_parameter("intensidad", _capa_k)
		_modelo.poner_capa(_capa)
	else:
		_modelo.poner_capa(null)

## Lo llama el coordinador cuando tiene el turno y está a tiro.
## Con todo mojado alrededor no puede excavar, pero se defiende: muerde desde su piedra, queda tendida y vuelve a ella reptando.
func morder_desde_la_piedra(jp: Vector3) -> void:
	_de_piedra = true
	_t_reaccion = -1.0
	asomar(jp)


func asomar(jp: Vector3) -> void:
	var d: Vector3 = jp - position
	d.y = 0.0
	rumbo = d.normalized() if d.length() > 0.05 else rumbo
	_origen = position
	mordisco_n = 1
	_nueva_salida()
	_cambiar(Estado.ASOMA)
	_sacar_aviso()
	_sin_agujero = _de_piedra
	if not _de_piedra:
		_tierra.reventon(_origen)
	_log("asoma", {"distancia": snappedf(d.length(), 0.1), "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})


func en_franja(p: Vector3) -> bool:
	var rel: Vector3 = p - _origen
	rel.y = 0.0
	var delante: float = rel.dot(rumbo)
	var lado: float = absf(rel.dot(Vector3(-rumbo.z, 0.0, rumbo.x)))
	return delante >= 0.0 and delante <= LARGO_FRANJA * Terreno3D.casilla and lado <= MEDIO_ANCHO_FRANJA


## Devuelve si toca un segundo mordisco.
func _golpear(j: Jugador3D) -> bool:
	_aviso = null                       # el aviso acaba solo en su instante (destello)
	mordiscos += 1
	var dentro: bool = not j.muerto and en_franja(j.position)
	var rodaba: bool = float(j.get("_t_roll")) > 0.0
	var antes: float = j.vida
	var paradas: int = _paradas(j)
	if dentro:
		j.recibir_dano(DANO, position)
	var entro: bool = j.vida < antes - 0.001           # ni guardia, ni voltereta, ni barrera: ha quitado vida de verdad
	if entro:
		aciertos += 1
		j.envenenar(VENENO_DPS, VENENO_S)
	var paro: bool = _paradas(j) > paradas
	_log("muerde", {"dio": entro, "en_franja": dentro, "rodaba": rodaba, "paro": paro, "numero": mordisco_n})
	var lejos: float = Vector2(j.position.x - _origen.x, j.position.z - _origen.z).length()
	return mordisco_n == 1 and not entro and not paro and not j.muerto and lejos <= DIST_SEGUNDO * Terreno3D.casilla


func _paradas(j: Jugador3D) -> int:
	if j.guardia == null:
		return 0
	return j.guardia.paradas + j.guardia.perfectas + j.guardia.rotas


func _enterrar() -> void:
	_sin_agujero = false
	_pose_al_entrar = estado
	_t_tendida = t
	_golpes_de.clear()                   # la próxima vez que asome, todo vuelve a contar
	if estado == Estado.ARDIENDO or maestra.quemando > 0.0:
		_apagar_fuego("tierra")          # enterrarse apaga siempre: la tierra ahoga la quemadura
	maestra.quemando = 0.0
	if estado == Estado.ARDIENDO:
		_t_respeta = T_RESPETA
	# El charco de fuego que ya la quemó en esta salida no la vuelve a sacar al meterse (si no, una flecha valía por dos).
	for z in coord.zonas_de_fuego():
		if z.muro == null:
			for d in partes:
				if z.tocados.has(d.get_instance_id()):
					_gastadas[z.get_instance_id()] = true
	_rastro.clear()
	_cambiar(Estado.SE_ENTIERRA)
	_tierra.cerrar(position if _pose_al_entrar == Estado.AL_SOL else _origen)


func _cambiar(nuevo: int) -> void:
	estado = nuevo
	t = 0.0


func _quitar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null


func _log(que: String, datos: Dictionary) -> void:
	datos["que"] = que
	datos["vibora"] = String(name)
	datos["modo"] = NOMBRE_MODO[coord.modo]
	PlayLog.event("vibora_surco", datos)


# ---- Vida: partes golpeables, daño y muerte ----

func _construir_dianas() -> void:
	maestra = Diana.new()
	maestra.name = "Vida"
	maestra.vibora = self
	maestra.mundo = coord.mundo
	maestra.jugador = coord.jugador
	maestra.lanz = coord.lanz
	for m in _materiales:                              # así el destello y el tinte son los de los enemigos
		maestra._materiales.append(m)
		maestra._bases.append(m.albedo_color)
	maestra.vida_max = VIDA
	maestra.health = VIDA
	add_child(maestra)
	for i in range(PARTES_SEGMENTOS.size() + 2):
		var d: Combate3D = Diana.new()
		d.name = "Parte%d" % i
		d.vibora = self
		d.maestra = maestra
		d.parte = i
		d.mundo = coord.mundo
		d.jugador = coord.jugador
		d.lanz = coord.lanz
		add_child(d)
		partes.append(d)


## Cada parte sigue a su trozo visible del cuerpo; bajo tierra, o si ese trozo no asoma, no existe para los hechizos.
func _actualizar_dianas() -> void:
	var fuera: bool = not muerta and not bajo_tierra()
	var trozos: Array = [null, _cabeza]
	for i in PARTES_SEGMENTOS:
		trozos.append(_segmentos[i])
	for k in range(partes.size()):
		var d: Combate3D = partes[k]
		var si: bool = fuera
		var p: Vector3 = position
		if k == 0:
			si = si and _agujero_abierto
		else:
			var trozo: Node3D = trozos[k]
			si = si and trozo.visible
			p = position + trozo.position
		d.position = Vector3(p.x, position.y, p.z)
		d.activar(si)


func _dibujar_vida(delta: float) -> void:
	var p: Vector3 = position + (_cabeza.position if not bajo_tierra() else Vector3.ZERO)
	maestra.position = Vector3(p.x, position.y, p.z)
	maestra._dibujar_estado(delta)
	if bajo_tierra():
		maestra.poner_barra_visible(false)             # enterrada no enseña dónde está


## Los relojes y el daño con el tiempo de cualquier enemigo (quemadura y veneno siguen aunque se entierre).
func _estados(delta: float) -> void:
	var m: Combate3D = maestra
	m._barra_t = maxf(0.0, m._barra_t - delta)
	m._destello = maxf(0.0, m._destello - delta)
	m._hitstop = 0.0
	m.stun_timer = maxf(0.0, m.stun_timer - delta)
	m.interrupcion = maxf(0.0, m.interrupcion - delta)
	m.mojado = maxf(0.0, m.mojado - delta)
	m.congelado = maxf(0.0, m.congelado - delta)
	m.lento = maxf(0.0, m.lento - delta)
	m.costra = maxf(0.0, m.costra - delta)
	m.enraizado = maxf(0.0, m.enraizado - delta)
	m.cegado = maxf(0.0, m.cegado - delta)
	if m.quemando > 0.0:
		m.quemando = maxf(0.0, m.quemando - delta)
		m._tick_fuego -= delta
		if m._tick_fuego <= 0.0:
			m._tick_fuego = 0.5
			_ultimos_glifos = []
			_via = "quemadura"
			var quema: float = 3.0 * m.multiplicador("fuego")
			var antes: float = maestra.health
			var tope: float = TOPE_QUEMA - _quema_dada
			if estado == Estado.ARDIENDO:
				tope = minf(tope, DANO_ARDE_MAX - _arde_dado)
			_con_tope(maxf(0.0, tope), _tic.bind(quema, "fuego"), false)
			_quema_dada += maxf(0.0, antes - maestra.health)
	if m.envenenado > 0.0 and not muerta:
		m.envenenado = maxf(0.0, m.envenenado - delta)
		m._tick_veneno -= delta
		if m._tick_veneno <= 0.0:
			m._tick_veneno = Combate3D.TICK_VENENO
			_ultimos_glifos = []
			_via = "veneno"
			_tic(m._dps_veneno * Combate3D.TICK_VENENO, "veneno")
	if not muerta and not bajo_tierra():
		m.position = position
		m._reaccion_suelo()                            # el suelo quemado o electrificado bajo su boca, como a un goblin
		m._aguante_zona(delta)


func _tic(dano: float, elemento: String) -> void:
	maestra._num_elemento = elemento
	maestra._dano_continuo = true
	maestra.receive_damage(dano)
	maestra._dano_continuo = false


## Un golpe directo en una parte. `clave` identifica el hechizo (o la zona): por otra parte distinta, el mismo no vuelve a contar.
func golpe_en(d: Combate3D, clave: String, h: Hechizo, dir: Vector3, de_zona: bool = false) -> void:
	if muerta or not d.activa:
		return
	var lanz: Lanzador3D = coord.lanz
	if lanz._haz_sost.is_empty():
		_golpes_de.erase("haz")
	elif h.haz:
		clave = "haz"                                  # el haz sostenido saca un Hechizo nuevo en cada paso
	if _golpes_de.has(clave) and int(_golpes_de[clave]) != int(d.parte):
		return
	_golpes_de[clave] = d.parte
	_ultimo_elemento = h.elemento
	_ultimos_glifos = h.glifos.keys()
	_via = "golpe"
	maestra.position = d.position                      # el número y la chispa salen donde se le ha dado
	maestra.contacto_haz = d.contacto_haz
	var antes: float = maestra.health
	if de_zona:
		_con_tope(_queda_zona(), func() -> void: maestra.golpe(h, dir), true)
	else:
		maestra.factor = float(FACTOR_DIRECTO.get(h.elemento, 1.0))
		maestra.golpe(h, dir)
		maestra.factor = 1.0
		# No cuentan para enterrarse: la trampa ni el Pulso que la acaban de sacar (si no, sacarla no serviría de nada).
		if not h.suelo and not (_sacada and t < GRACIA_SACADA and h.glifos.has("raido")):
			_dado_directo(antes)
	maestra.contacto_haz = Vector3.INF


## Un golpe directo estando tendida o ardiendo: se va a enterrar.
func _dado_directo(antes: float) -> void:
	if muerta or maestra.health >= antes:
		return
	if estado == Estado.ARDIENDO:
		_log("remate", {"dano": snappedf(antes - maestra.health, 0.1), "vida": snappedf(maestra.health, 0.1)})
	if (estado == Estado.TENDIDA or estado == Estado.ARDIENDO or (estado == Estado.AL_SOL and coord.despierta_al_darle())) and _t_reaccion < 0.0:
		_t_reaccion = 0.0


## Lo que las zonas pueden quitarle todavía en esta salida (y, si arde, lo que le queda al fuego).
func _queda_zona() -> float:
	var q: float = TOPE_ZONA - _zona_dada
	if estado == Estado.ARDIENDO:
		q = minf(q, DANO_ARDE_MAX - _arde_dado)
	return maxf(q, 0.0)


## Hace `que` sin que le quite más de `tope`, y lo apunta en las cuentas.
func _con_tope(tope: float, que: Callable, de_zona: bool) -> void:
	var antes: float = maestra.health
	maestra.tope = tope
	que.call()
	maestra.tope = INF
	var dado: float = maxf(0.0, antes - maestra.health)
	if de_zona:
		_zona_dada += dado
	if estado == Estado.ARDIENDO:
		_arde_dado += dado


## La zona que deja un hechizo (el charco de la flecha de fuego) da su golpe de entrada una vez a cada cuerpo, y no a quien ya recibió el impacto (`ZonaV2.tocados`,
## compartido con el golpe directo). La víbora son varias partes y un solo cuerpo: si la zona ya cuenta otra de sus partes, esta entrada no vuelve a pegar.
func ya_dado_por_zona(d: Combate3D, rune: Variant) -> bool:
	for z in coord.lanz._zonas_v2:
		if z.rune != rune or not z.tocados.has(d.get_instance_id()):
			continue
		for otra in partes:
			if otra != d and z.tocados.has(otra.get_instance_id()):
				return true
	return false


func golpe_f_en(d: Combate3D, dir: Vector3, dano: float, fuerza: float) -> Dictionary:
	var clave: String = "F%d" % Engine.get_process_frames()
	if muerta or not d.activa or (_golpes_de.has(clave) and int(_golpes_de[clave]) != int(d.parte)):
		return {"escudo": false, "dano": 0.0, "v0": 0.0, "roto": false}
	_golpes_de[clave] = d.parte
	_ultimo_elemento = "golpe"
	_ultimos_glifos = []
	_via = "golpe_f"
	maestra.position = d.position
	var antes: float = maestra.health
	var res: Dictionary = maestra.recibir_golpe_cuerpo(dir, dano, fuerza)
	_dado_directo(antes)
	return res


## El daño que llega directo (pulsos de zona, arcos): dentro de una ventana corta se aplica el de la parte que más lleve, no la suma de todas.
func continuo_en(d: Combate3D, cantidad: float) -> void:
	if muerta or not d.activa:
		return
	if _cont_t < 0.0 or _reloj - _cont_t > T_VENTANA_CONTINUO:
		_cont_t = _reloj
		_cont_suma.clear()
		_cont_dado = 0.0
	_cont_suma[d.parte] = float(_cont_suma.get(d.parte, 0.0)) + cantidad
	var falta: float = float(_cont_suma[d.parte]) - _cont_dado
	if falta <= 0.0001:
		return
	_cont_dado = float(_cont_suma[d.parte])
	maestra.position = d.position
	_via = "zona"
	_con_tope(_queda_zona(), _tic.bind(falta, _ultimo_elemento), true)


func registrar_herida(dano: float, elemento: String) -> void:
	if _via.begins_with("golpe"):
		_sacude_t = 0.0
		_sacude_f = 1.0
	elif _sacude_t < 0.0:                              # la quemadura y las zonas llegan a tics: no se encadenan
		_sacude_t = 0.0
		_sacude_f = 0.4
	_log("herida", {"dano": snappedf(dano, 0.1), "vida": snappedf(maestra.health, 0.1), "estado": NOMBRE_ESTADO[estado],
			"elemento": elemento, "glifos": _ultimos_glifos.duplicate(), "via": _via})


## La saca de debajo la trampa o el pulso: queda tendida, sin morder.
func sacar(por: String) -> void:
	if muerta or not bajo_tierra():
		return
	if prendiendo():
		_salir_ardiendo()                # ya iba a salir ardiendo
		return
	_origen = position
	rumbo = _rumbo_sobre_tierra()
	_nueva_salida()
	_sacada = true
	atascada = false
	mordisco_n = 1
	_cambiar(Estado.TENDIDA)
	_tierra.reventon(position, 1.2)
	coord.suelta_turno(self)
	_log("sacada", {"por": por, "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
	_dibujar()
	_actualizar_dianas()                               # ya: la trampa tiene que encontrarla en su próximo paso


## Hacia dónde tenderse sin echarse sobre la losa: el rumbo que traía o el giro más pequeño que deje todo el largo en tierra.
func _rumbo_sobre_tierra() -> Vector3:
	for giro in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
		var h: Vector3 = rumbo.rotated(Vector3.UP, deg_to_rad(float(giro)))
		var s: float = 0.0
		var bien: bool = true
		while s <= LARGO_FRANJA * Terreno3D.casilla and bien:
			bien = coord.casilla_excavable(Terreno3D.celda_de(position + h * s))
			s += 0.3
		if bien:
			return h
	return rumbo


func morir() -> void:
	if muerta:
		return
	muerta = true
	_quitar_aviso()                                    # si iba a morder, ya no muerde
	if estado == Estado.ARDIENDO or prendiendo() or maestra.quemando > 0.0:
		_apagar_fuego("muerte")
	_t_prende = -1.0
	if VIVA:
		_en_piedra = estado == Estado.AL_SOL or (estado == Estado.SE_ENTIERRA and _pose_al_entrar == Estado.AL_SOL)
		var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
		_al_morir = _a_largos(_linea_asomada(h, 0.0, 1.3) if bajo_tierra() else _modelo.origenes)
	if estado != Estado.TENDIDA:
		_origen = position
		rumbo = _rumbo_sobre_tierra()
		_cambiar(Estado.TENDIDA)
	_t_muerte = 0.0
	coord.suelta_turno(self)
	if coord.da_botin():
		maestra.position = Vector3(position.x, Terreno3D.y_pies(Terreno3D.celda_de(position)), position.z)
		maestra.soltar_lo_suyo()
	_log("muere", {})
	_dibujar()
	_actualizar_dianas()                               # fuera del grupo y sin colisión
	maestra.poner_barra_visible(false)
	maestra._destello_pintar(false)


func _desvanecer(delta: float) -> void:
	_t_muerte += delta
	_tierra.paso(delta)
	_dibujar_fuego(delta)
	if VIVA:
		_dibujar_agonia()
	var alfa: float = clampf(1.0 - (_t_muerte - (T_AGONIA if VIVA else 0.0)) / T_DESVANECE, 0.0, 1.0)
	for m in _materiales:
		if alfa >= 1.0:
			break
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS     # sin ver por dentro las vueltas del cuerpo
		m.albedo_color.a = alfa
	if alfa <= 0.0:
		_cuerpo.visible = false
		_surco_nodo.visible = false
		_tierra.agujero(false, _origen, rumbo)         # la tierra no se desvanece: se cierra y baja


## Vida entera, sin estados y con el cuerpo otra vez opaco.
func _curar() -> void:
	muerta = false
	_golpes_de.clear()
	_cont_t = -1.0
	var m: Combate3D = maestra
	m._destello_pintar(false)
	m.muerto = false
	m.health = m.vida_max
	m._vida_mostrada = 1.0
	for campo in ["_barra_t", "_barra_destello", "_destello", "quemando", "envenenado", "mojado", "congelado", "lento", "costra", "enraizado", "cegado",
			"stun_timer", "interrupcion", "_tick_fuego", "_tick_veneno", "_dps_veneno"]:
		m.set(campo, 0.0)
	m._aplicar_tinte(Color.WHITE)
	for mat in _materiales:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color.a = 1.0
	m.poner_barra_visible(false)


# ---- Movimiento bajo tierra ----

## u/s bajo tierra según lo lejos que esté la jugadora (`dist` en u).
func vel_surco(dist: float) -> float:
	return lerpf(VEL_SURCO_CERCA, VEL_SURCO_LEJOS, smoothstep(DIST_CERCA, DIST_LENTO, dist / Terreno3D.casilla))


## Las casillas que ahora mismo son obstáculo: mientras respeta el fuego, las que arden (si ya está dentro de una, ninguna: tiene que poder salir).
func veto() -> Dictionary:
	var v: Dictionary = coord.celdas_mojadas().duplicate()
	if _t_respeta <= 0.0:
		return v
	v.merge(coord.celdas_de_fuego())
	return {} if v.has(Terreno3D.celda_de(position)) else v


## (Pruebas) un paso con ese cerco como si fuera fuego.
func _avanzar_con(cerco: Dictionary) -> void:
	_avanzar(1.0 / 30.0, INF, cerco)


func _avanzar(delta: float, dist_j: float = INF, cerco: Dictionary = {}) -> void:
	var queda: float = vel_surco(dist_j) * delta
	var no: Dictionary = veto()
	no.merge(cerco)
	var punto: Vector3 = coord.siguiente_punto(position, meta, no)
	var d: Vector3 = punto - position
	d.y = 0.0
	atascada = not no.is_empty() and d.length() < 0.04
	if d.length() < 0.04:
		return
	var v: Vector3 = d.normalized()
	var destino: Vector3 = position + v * minf(queda, d.length())
	if not coord.excavable_en(destino, coord.MARGEN, no):
		destino = _bordear(destino, queda, no)
		if destino == position:
			atascada = not no.is_empty()
			return                          # nunca pisa losa ni sólido
		v = (destino - position).normalized()
	_tierra.avanzar(position, destino)
	position = destino
	rumbo = v


## El paso recto rozaría losa o muro: resbala por un eje y, si tampoco, vuelve hacia el centro de su casilla (que siempre se puede).
func _bordear(destino: Vector3, queda: float, no: Dictionary = {}) -> Vector3:
	var centro: Vector3 = Terreno3D.centro_de(Terreno3D.celda_de(position), position.y)
	for p in [Vector3(destino.x, position.y, position.z), Vector3(position.x, position.y, destino.z), position.move_toward(centro, queda)]:
		var q: Vector3 = p
		if q.distance_to(position) > 0.005 and coord.excavable_en(q, coord.MARGEN, no):
			return q
	return position


# ---------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------

func _mat(color: Color, rugosidad: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	return m


func _cono(base: float, punta: float, alto: float, mat: Material, padre: Node3D) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.bottom_radius = base
	cm.top_radius = punta
	cm.height = alto
	cm.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _construir() -> void:
	_cuerpo = Node3D.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	_modelo = Modelo.new()
	_cuerpo.add_child(_modelo)
	_materiales.assign(_modelo.materiales)           # el destello, los tintes y el desvanecido pasan por aquí
	for i in range(SEGMENTOS):                       # sin malla: siguen al modelo y los usan las dianas
		var n := Node3D.new()
		_cuerpo.add_child(n)
		_segmentos.append(n)
	_cabeza = Node3D.new()
	_cuerpo.add_child(_cabeza)

	# La piedra, lo bastante ancha para la rosca.
	var planta: Array = _modelo.planta_de("enroscada")
	_centro_rosca = planta[0]
	var radio_piedra: float = maxf(RADIO_PIEDRA, (float(planta[1]) + 0.2) / 0.86)
	var piedra := Node3D.new()
	piedra.name = "Piedra"
	piedra.top_level = true
	add_child(piedra)
	var losa := _cono(radio_piedra, radio_piedra * 0.86, ALTO_PIEDRA, _mat(C_PIEDRA, 0.95), piedra)
	losa.position.y = ALTO_PIEDRA * 0.5
	piedra.global_position = casa

	_surco_nodo = Node3D.new()
	_surco_nodo.name = "Surco"
	add_child(_surco_nodo)
	_cuerno_surco = _modelo.malla_cuerno()
	_surco_nodo.add_child(_cuerno_surco)

	_tierra = Tierra.new()
	_tierra.name = "Tierra"
	add_child(_tierra)
	_tierra.montar(coord, casa_celda.x * 7919 + casa_celda.y * 104729 + 1)

	_fuego = Fuego.new()
	_fuego.name = "Fuego"
	add_child(_fuego)
	_fuego_cuerpo = Fuego.new()
	_fuego_cuerpo.name = "FuegoCuerpo"
	_fuego_cuerpo.sobre_cuerpo = true
	add_child(_fuego_cuerpo)
	_capa = ShaderMaterial.new()
	_capa.shader = SHADER_ARDIENDO
	# Menos cubriente que en un goblin: el cuerpo es delgado y tiene que seguir leyéndose como la víbora.
	_capa.set_shader_parameter("alfa_frio", 0.42)
	_capa.set_shader_parameter("alfa_base", 0.62)
	_capa.set_shader_parameter("alfa_borde", 0.8)


func _dibujar() -> void:
	var bajo: bool = bajo_tierra()
	_cuerpo.visible = not bajo
	_surco_nodo.visible = bajo
	_agujero_abierto = estado == Estado.ASOMA or estado == Estado.MUERDE or estado == Estado.TENDIDA \
			or estado == Estado.ARDIENDO or estado == Estado.RECOGE \
			or (estado == Estado.SE_ENTIERRA and _pose_al_entrar != Estado.AL_SOL)
	if _sin_agujero or (muerta and _en_piedra):
		_agujero_abierto = false
	if bajo:
		_dibujar_surco()
	else:
		_dibujar_cuerpo()
	_tierra.poner(position, rumbo, coord.modo, bajo)
	_tierra.agujero(_agujero_abierto, _origen, rumbo)


func _dibujar_surco() -> void:
	var m: int = coord.modo
	var alto: float = float(MONTICULO_ALTO[m])
	var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
	var lado := Vector3(-h.z, 0.0, h.x)
	_surco_nodo.basis = Basis(lado, Vector3.UP, -h)          # -Z = adelante
	# El cuerno: la punta queda CUERNO_ASOMA por encima del montículo (ya viene curvado hacia delante; -Z del surco = adelante).
	_cuerno_surco.scale = Vector3.ONE * CUERNO_ESCALA
	_cuerno_surco.rotation = Vector3(0.0, PI, 0.0)
	_cuerno_surco.position = Vector3(0.0, alto + CUERNO_ASOMA - float(_cuerno_surco.get_meta("alto")) * CUERNO_ESCALA, 0.0)


## Pone el modelo según el estado y hace que la cabeza y los segmentos (vacíos) lo sigan.
func _dibujar_cuerpo() -> void:
	_modelo.matiz = {}
	if muerta and VIVA:
		_dibujar_agonia()
		return
	_poner_cuerpo()
	_cabeza.position = _modelo.centro_cabeza()
	_cabeza.visible = _cabeza.position.y > -0.2
	for i in range(SEGMENTOS):
		var p: Vector3 = _modelo.punto_del_cuerpo(float(i + 1) * PASO_SEGMENTO + 0.12)
		_segmentos[i].position = p
		_segmentos[i].visible = p.y > VISIBLE_BAJO
	if VIVA:
		_avivar()


func _poner_cuerpo() -> void:
	var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
	var largo: float = LARGO_FRANJA * Terreno3D.casilla
	match estado:
		Estado.AL_SOL:
			_modelo.poner_postura("enroscada", Vector3(0.0, ALTO_PIEDRA, 0.0) - _centro_rosca)
		Estado.SE_ENTIERRA:
			if _pose_al_entrar != Estado.AL_SOL:
				# Se cuela por su agujero: la cabeza retrocede y el cuerpo que sobra baja.
				_modelo.poner_en_linea(_linea_estirada(h, largo * (1.0 - t / T_ENTIERRA)), h)
			else:
				var hunde: float = 1.1 * clampf(t / T_ENTIERRA, 0.0, 1.0)
				_modelo.poner_postura("enroscada", Vector3(0.0, ALTO_PIEDRA - hunde, 0.0) - _centro_rosca)
		Estado.ASOMA:
			var k: float = clampf(t / 0.18, 0.0, 1.0) if mordisco_n == 1 else 1.0
			# Al fijarse, la cabeza se queda quieta: es la señal de que ya no la sigue.
			var t_pose: float = _t_fijado if fijado else t
			var aviso: float = clampf(t_pose / maxf(_t_aviso() + T_MORDIDA - (T_FIJA if mordisco_n == 1 else T_FIJA2), 0.01), 0.0, 1.0)
			var linea: PackedVector3Array = _linea_asomada(h, aviso * 0.25, (1.0 - k) * 1.3)           # se va echando atrás
			if _de_piedra:                                 # se desenrosca, no sale de la tierra
				linea = _linea_asomada(h, aviso * 0.25, 0.0)
				if k < 1.0:
					var enroscada: PackedVector3Array = _a_largos(_rosca)
					linea = _a_largos(linea)
					for i in linea.size():
						linea[i] = enroscada[i].lerp(linea[i], k)
			var mira: Vector3 = (h + Vector3(0.0, -0.18, 0.0)).normalized()
			_modelo.poner_en_linea(linea, mira, smoothstep(0.1, 0.9, aviso), smoothstep(0.65, 1.0, aviso))
		Estado.MUERDE:
			# De la S levantada a estirada: cada punto viaja del uno al otro y a la vez salta.
			var k2: float = clampf(t / T_MORDIDA, 0.0, 1.0)
			var de: PackedVector3Array = _a_largos(_linea_asomada(h, 0.25, 0.0))
			var a: PackedVector3Array = _a_largos(_linea_estirada(h, largo))
			for i in range(de.size()):
				var s: float = float(i) / float(de.size() - 1)
				de[i] = de[i].lerp(a[i], k2) + Vector3(0.0, 0.55 * sin(PI * k2) * (1.0 - s), 0.0)
			var cierra: float = 1.0 - smoothstep(0.6, 1.0, k2)
			_modelo.poner_en_linea(de, (h + Vector3(0.0, -0.18 * (1.0 - k2), 0.0)).normalized(), cierra, cierra)
		Estado.TENDIDA:
			_modelo.poner_en_linea(_linea_estirada(h, largo), h)
		Estado.RECOGE:
			# De estirada a la S.
			var k3: float = smoothstep(0.0, 1.0, clampf(t / T_RECOGE, 0.0, 1.0))
			var de3: PackedVector3Array = _a_largos(_linea_estirada(h, largo))
			var a3: PackedVector3Array = _a_largos(_linea_asomada(h, 0.0, 0.0))
			for i in range(de3.size()):
				de3[i] = de3[i].lerp(a3[i], k3)
			_modelo.poner_en_linea(de3, h)
		Estado.ARDIENDO:
			var cabeza: Vector3 = _linea_ardiendo(h, largo)[0]
			var cuello: Vector3 = _linea_ardiendo(h, largo)[2]
			var mira4: Vector3 = (cabeza - cuello).normalized()
			_modelo.poner_en_linea(_linea_ardiendo(h, largo), mira4, 0.5 + 0.5 * sin(t * 13.0), 0.6)
		Estado.RETIRA:
			_modelo.poner_en_linea(_linea_retira(), Vector3(0.0, 0.0, 1.0) if _t_enrosca >= T_ENROSCA * 0.5 else rumbo)


# ---- Viva: lo que se ve encima de la postura (las dianas ya están puestas) ----

## Vuelve a poner el cuerpo con lo que lo hace vivo, si a este estado le toca.
func _avivar() -> void:
	var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
	var largo: float = LARGO_FRANJA * Terreno3D.casilla
	var golpe: float = _sacude_f * _curva(_sacude_t, 0.0, 0.06, T_SACUDE) if _sacude_t >= 0.0 else 0.0
	match estado:
		Estado.AL_SOL:
			_al_sol(1.0, golpe, 1.1 * _emerge)
		Estado.SE_ENTIERRA:
			if _pose_al_entrar == Estado.AL_SOL:
				_al_sol(1.0 - clampf(t / T_ENTIERRA, 0.0, 1.0), golpe, 1.1 * clampf(t / T_ENTIERRA, 0.0, 1.0))
			elif _pose_al_entrar == Estado.TENDIDA and (t < 0.12 or golpe > 0.0):
				_tendida(_linea_estirada(h, largo * (1.0 - t / T_ENTIERRA)), h, _t_tendida, 1.0 - clampf(t / 0.12, 0.0, 1.0), golpe)
		Estado.TENDIDA:
			_tendida(_linea_estirada(h, largo), h, t, 1.0, golpe)
		Estado.ASOMA, Estado.RECOGE:
			if golpe > 0.0:                                # solo el cuerpo: la cabeza sigue diciendo hacia dónde va a morder
				var linea: PackedVector3Array = _modelo.origenes.duplicate()
				var mira: Vector3 = _modelo.frente
				var boca: float = _modelo.apertura() / Modelo.GRADOS_MANDIBULA
				_modelo.poner_en_linea(_latigazo(linea, h, golpe * 0.5), mira, maxf(boca, golpe * 0.6), maxf(boca, golpe * 0.4))


## Sobre la piedra: los costados suben y bajan, saca la lengua cada tanto y, si ella se acerca, levanta la cabeza y la sigue con la mirada.
func _al_sol(peso: float, golpe: float, hunde: float) -> void:
	var reloj: float = _reloj + float(casa_celda.x) * 1.7            # cada una a su aire
	var ve: float = smoothstep(0.0, 1.0, _vigila) * peso
	var calma: Vector3 = _modelo.frente
	var yaw: float = rad_to_deg(Vector3(calma.x, 0.0, calma.z).signed_angle_to(_hacia_j, Vector3.UP)) if _hacia_j.length() > 0.1 else 0.0
	var toque: float = fposmod(reloj, lerpf(3.4, 1.5, roundf(ve)))
	var tiempo: float = _sacude_t * TAU * 6.0
	_modelo.matiz = {"respira": 0.075 * peso, "fase": reloj * lerpf(0.34, 0.75, roundf(ve)), "alza": 0.03 * sin(reloj * TAU * 0.34) * peso + 0.30 * ve + 0.16 * golpe,
		"giro": 6.0 * sin(reloj * 0.8) * (1.0 - ve) * peso + clampf(yaw, -65.0, 65.0) * ve + 16.0 * sin(tiempo) * golpe, "baja": 4.0 * sin(reloj * TAU * 0.34 + 0.6) * peso - 6.0 * ve - 22.0 * golpe,
		"ladeo": 20.0 * sin(tiempo + 1.0) * golpe, "tiembla": 0.07 * golpe, "boca": 0.9 * golpe, "parpado": clampf(0.75 * (1.0 - ve) + golpe, 0.0, 1.0),
		"lengua": _lenguetazo(toque) * peso * (1.0 - golpe)}
	_modelo.poner_postura("enroscada", Vector3(0.0, ALTO_PIEDRA - hunde, 0.0) - _centro_rosca)


## Dos toques rápidos de lengua en 0,5 s.
static func _lenguetazo(s: float) -> float:
	return sin(PI * s / 0.5) * (0.72 + 0.28 * cos(s * TAU * 4.0)) if s < 0.5 else 0.0


## Tendida: la cabeza rebota al caer, jadea por los costados (la boca, cerrada: abierta es que muerde), a media ventana intenta levantarse y no puede, y al final se recoge para enterrarse.
func _tendida(linea: PackedVector3Array, h: Vector3, tt: float, peso: float, golpe: float) -> void:
	var lado := Vector3(-h.z, 0.0, h.x)
	var bota: float = 0.20 * sin(PI * clampf(tt / 0.24, 0.0, 1.0))
	var intenta: float = _curva(tt, T_TENDIDA * 0.38, T_TENDIDA * 0.50, T_TENDIDA * 0.60)
	var recoge: float = smoothstep(T_TENDIDA - 0.40, T_TENDIDA - 0.05, tt)
	for i in range(linea.size()):
		if linea[i].y < 0.1:
			break
		var a: float = linea[i].dot(h)
		var cabeza: float = clampf(a / maxf(linea[0].dot(h), 0.01), 0.0, 1.0)          # 1 en la nuca, 0 en el agujero
		linea[i] += (lado * 0.06 * sin(a * 3.2 - tt * 2.6) * cabeza + Vector3(0.0, (bota + 0.42 * intenta + 0.24 * recoge) * pow(cabeza, 2.4), 0.0)) * peso
	_modelo.matiz = {"respira": 0.10 * peso, "fase": tt * 1.5, "parpado": clampf(0.45 * (1.0 - intenta - recoge) * peso + golpe, 0.0, 1.0),
		"lengua": _lenguetazo(tt - (T_TENDIDA - 0.5)) * peso if tt > T_TENDIDA - 0.5 else 0.0}
	var mira: Vector3 = (h + Vector3(0.0, (0.25 * intenta + 0.10 * recoge - 0.5 * bota) * peso + 0.5 * golpe, 0.0) + lado * 0.5 * golpe * sin(_sacude_t * TAU * 5.0)).normalized()
	_modelo.poner_en_linea(_latigazo(linea, h, golpe), mira, golpe, golpe)


## El golpe recorre el cuerpo: una onda de la nuca a la cola que se apaga, y la cabeza salta. `fuerza` 0..1.
func _latigazo(linea: PackedVector3Array, h: Vector3, fuerza: float) -> PackedVector3Array:
	if fuerza <= 0.0:
		return linea
	var lado := Vector3(-h.z, 0.0, h.x)
	var s: float = 0.0
	for i in range(linea.size()):
		if i > 0:
			s += linea[i].distance_to(linea[i - 1])
		if linea[i].y < 0.0:
			break
		var suelta: float = smoothstep(0.0, 0.5, Vector2(linea[i].x, linea[i].z).length())           # en la boca del agujero no se mueve
		linea[i] += (lado * 0.18 * sin(s * 5.0 - _sacude_t * 30.0) + Vector3(0.0, 0.30 * exp(-s * 2.2), 0.0)) * fuerza * suelta
	return linea


## Muere: se yergue con la boca abierta retorciéndose, se desploma y queda panza arriba. Luego se desvanece (`_desvanecer`).
func _dibujar_agonia() -> void:
	var tt: float = _t_muerte
	var h: Vector3 = Vector3(rumbo.x, 0.0, rumbo.z).normalized()
	if _en_piedra:
		h = Vector3(0.0, 0.0, 1.0)
	var lado := Vector3(-h.z, 0.0, h.x)
	var alto: PackedVector3Array = _a_largos(_linea_rosca(h, true) if _en_piedra else _linea_asomada(h, -0.35, 0.0))
	var fin: PackedVector3Array = _a_largos(_linea_rosca(h, false) if _en_piedra else _linea_muerta(h, LARGO_FRANJA * Terreno3D.casilla))
	var sube: float = smoothstep(0.0, 0.26, tt)
	var cae: float = pow(clampf((tt - 0.48) / 0.24, 0.0, 1.0), 2.0)
	var bota: float = 0.10 * sin(PI * clampf((tt - 0.72) / 0.16, 0.0, 1.0))
	var pelea: float = smoothstep(0.0, 0.12, tt) * (1.0 - smoothstep(0.62, 0.95, tt))
	var linea := PackedVector3Array()
	for i in range(_al_morir.size()):
		var s: float = float(i) / float(_al_morir.size() - 1)
		var p: Vector3 = _al_morir[i].lerp(alto[i], sube).lerp(fin[i], cae)
		if p.y > 0.0:
			p += lado * 0.20 * sin(s * 11.0 - tt * 26.0) * pelea * sin(PI * clampf(s * 1.6 + 0.12, 0.0, 1.0)) + Vector3(0.0, bota * (1.0 - s), 0.0)
		linea.append(p)
	var vuelco: float = PI * 0.94 * smoothstep(0.55, 0.98, tt)
	_modelo.matiz = {"vuelco": vuelco, "parpado": smoothstep(0.8, 1.05, tt), "lengua": 0.85 * smoothstep(0.7, 0.95, tt)}
	var boca: float = lerpf(smoothstep(0.0, 0.12, tt), 0.4, smoothstep(0.75, 1.0, tt))
	_modelo.poner_en_linea(linea, (linea[0] - linea[2]).normalized(), boca, boca * (1.0 - cae))


## Muerta y tendida: una S floja desde el agujero, con la cabeza vencida hacia un lado.
func _linea_muerta(h: Vector3, largo: float) -> PackedVector3Array:
	var lado := Vector3(-h.z, 0.0, h.x)
	var d: float = largo * 0.78 - RETRASO_NUCA
	var res := PackedVector3Array()
	for i in range(15):
		var k: float = float(i) / 14.0                               # 0 = nuca, 1 = boca del agujero
		var a: float = lerpf(d, 0.25, k)
		res.append(h * a + lado * (0.42 * sin(k * 5.2 + 0.5) * (1.0 - k * k)) + Vector3(0.0, Modelo.ALTO_EJE, 0.0))
	res.append_array(PackedVector3Array([h * 0.02 + Vector3(0.0, 0.05, 0.0), h * -0.14 + Vector3(0.0, -0.4, 0.0), h * -0.2 + Vector3(0.0, -4.0, 0.0)]))
	return res


## Muerta sobre su piedra: la rosca se afloja y la cabeza se yergue (`erguida`) o cuelga por delante hasta la tierra.
func _linea_rosca(h: Vector3, erguida: bool) -> PackedVector3Array:
	var lado := Vector3(-h.z, 0.0, h.x)
	var y: float = ALTO_PIEDRA + Modelo.ALTO_EJE
	var res := PackedVector3Array()
	if erguida:
		res.append_array(PackedVector3Array([h * 0.25 + Vector3(0.0, y + 0.95, 0.0), h * 0.0 + Vector3(0.0, y + 0.72, 0.0), h * 0.05 + Vector3(0.0, y + 0.35, 0.0)]))
	else:
		res.append_array(PackedVector3Array([h * 1.10 + lado * 0.22 + Vector3(0.0, Modelo.ALTO_EJE + 0.03, 0.0), h * 0.86 + lado * 0.10 + Vector3(0.0, y - 0.03, 0.0)]))
	for i in range(13):
		var ang: float = float(i) / 12.0 * TAU * 0.92
		res.append(h * cos(ang) * 0.50 + lado * sin(ang) * 0.56 + Vector3(0.0, y, 0.0))
	return res


## Sube de 0 a 1 entre `a` y `b` y vuelve a 0 en `c`.
static func _curva(x: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(b, c, x)) if x < c else 0.0


## Medio cuerpo erguido saliendo del agujero (`position`), de la nuca a la cola. `atras` = cuánto se ha echado atrás; `baja` = lo que le falta por salir.
func _linea_asomada(h: Vector3, atras: float, baja: float) -> PackedVector3Array:
	var lado := Vector3(-h.z, 0.0, h.x)
	var res := PackedVector3Array()
	for p in [Vector2(-0.05 - RETRASO_NUCA - atras, 1.22), Vector2(-0.62 - atras, 1.06), Vector2(-0.68 - atras, 0.78),
			Vector2(-0.48 - atras * 0.5, 0.50), Vector2(-0.24, 0.27), Vector2(-0.13, 0.0), Vector2(-0.13, -0.5), Vector2(-0.16, -3.0)]:
		var v: Vector2 = p
		var onda: float = sin(v.y * 4.0) * 0.12 * clampf(1.2 - v.y, 0.0, 1.0)
		res.append(h * v.x + lado * onda + Vector3(0.0, v.y - baja, 0.0))
	return _cola_en_la_piedra(res) if _de_piedra else res


## Mordiendo desde la piedra, lo que iría bajo tierra se queda enroscado encima de ella.
func _cola_en_la_piedra(linea: PackedVector3Array) -> PackedVector3Array:
	var res := PackedVector3Array()
	var y: float = ALTO_PIEDRA + Modelo.ALTO_EJE
	for p in linea:
		if p.y < 0.06:
			break
		var cerca: float = 1.0 - smoothstep(0.7, 1.1, Vector2(p.x, p.z).length())
		res.append(Vector3(p.x, maxf(p.y, lerpf(Modelo.ALTO_EJE, y, cerca)), p.z))
	var fin: Vector3 = res[res.size() - 1]
	var ang: float = atan2(fin.z, fin.x)
	for k in range(1, 22):
		var r: float = lerpf(Vector2(fin.x, fin.z).length(), 0.46, minf(float(k) / 5.0, 1.0))
		res.append(Vector3(cos(ang + 0.42 * k) * r, y, sin(ang + 0.42 * k) * r))
	return res


## Estirada desde la boca del agujero (`position`): la cabeza a `largo` u hacia `h`; lo que no cabe queda bajo tierra.
func _linea_estirada(h: Vector3, largo: float) -> PackedVector3Array:
	var lado := Vector3(-h.z, 0.0, h.x)
	var res := PackedVector3Array()
	var d: float = maxf(largo, 0.0) - RETRASO_NUCA        # la nuca
	const BOCA_AGUJERO: float = 0.25
	if d <= BOCA_AGUJERO:                                  # ya se mete la cabeza
		var y: float = Modelo.ALTO_EJE - (BOCA_AGUJERO - d) * 1.6
		res.append_array(PackedVector3Array([h * d + Vector3(0.0, y, 0.0), h * -0.2 + Vector3(0.0, y - 0.5, 0.0), h * -0.25 + Vector3(0.0, -4.0, 0.0)]))
		return res
	var n: int = 14
	for i in range(n + 1):
		var a: float = lerpf(d, BOCA_AGUJERO, float(i) / float(n))
		var k: float = a / maxf(d, 0.001)
		var onda: float = sin(a * 2.6) * 0.20 * clampf(1.0 - k, 0.0, 1.0) * 1.4
		res.append(h * a + lado * onda + Vector3(0.0, Modelo.ALTO_EJE, 0.0))
	res.append(h * 0.02 + Vector3(0.0, 0.05, 0.0))
	res.append(h * -0.14 + Vector3(0.0, -0.4, 0.0))
	res.append(h * -0.2 + Vector3(0.0, -4.0, 0.0))
	return _cola_en_la_piedra(res) if _de_piedra else res


## Retorciéndose: medio cuerpo fuera que ondula deprisa, se levanta y golpea el suelo con la cabeza, barriendo de lado a lado.
func _linea_ardiendo(h: Vector3, largo: float) -> PackedVector3Array:
	var entra: float = smoothstep(0.0, 0.25, t)
	var gira: Vector3 = h.rotated(Vector3.UP, sin(t * 4.6) * 0.45 * entra)
	var lado := Vector3(-gira.z, 0.0, gira.x)
	var latigazo: float = pow(absf(sin(t * 6.3)), 0.6)            # sube y cae de golpe
	var d: float = lerpf(0.4, largo * 0.95, entra) - RETRASO_NUCA
	var res := PackedVector3Array()
	var n: int = 16
	for i in range(n + 1):
		var k: float = float(i) / float(n)                        # 0 = nuca, 1 = boca del agujero
		var a: float = lerpf(d, 0.2, k)
		var onda: float = sin(a * 4.4 - t * 15.0) * 0.34 * sin(PI * clampf(k * 0.85 + 0.12, 0.0, 1.0))
		var alza: float = latigazo * 0.85 * pow(1.0 - k, 2.0) + maxf(0.0, sin(a * 3.0 - t * 10.0)) * 0.32 * sin(PI * k)
		res.append(gira * a + lado * onda + Vector3(0.0, Modelo.ALTO_EJE + alza * entra, 0.0))
	res.append(h * 0.02 + Vector3(0.0, 0.05, 0.0))
	res.append(h * -0.14 + Vector3(0.0, -0.4, 0.0))
	res.append(h * -0.2 + Vector3(0.0, -4.0, 0.0))
	return res


## La línea en 25 puntos, uno cada 0,14 u desde la nuca (algo más que el cuerpo), para poder mezclar dos.
func _a_largos(linea: PackedVector3Array) -> PackedVector3Array:
	var res := PackedVector3Array([linea[0]])
	var j: int = 0
	var p: Vector3 = linea[0]
	for _i in range(24):
		var queda: float = 0.14
		while j < linea.size() - 2 and p.distance_to(linea[j + 1]) <= queda:
			queda -= p.distance_to(linea[j + 1])
			p = linea[j + 1]
			j += 1
		p = p.move_toward(linea[j + 1], queda)
		res.append(p)
	return res
