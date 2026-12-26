class_name BloqueEmpujable3D
extends Area3D

## BLOQUE EMPUJABLE (27/10, docs/EMPUJAR_BLOQUES.md). Un bloque que la jugadora EMPUJA andando contra él (Jugador3D, 0,35 s apretando) o que el VIENTO se lleva. Ocupa una casilla y pesa:
## bloquea el paso (jugadora, enemigos, flechas: `Terreno3D.bloquear_celda`, la misma solidez que el muro agrietado), pisa las placas (grupo `peso`, como el bloque de tierra del hechizo) y está en el
## grupo `empujable`, por el que lo encuentra Jugador3D. No usa `Terreno3D.fijar_altura`: se mueve.
##
## PESO (28/10): nada de tweens con ease. La piedra arranca costosa (`T_ARRANQUE`), va a `VEL_EMPUJE` constante y solo frena (`T_FRENADO`) al final de la última casilla; si la jugadora sigue apretando encadena la
## siguiente sin parar. La jugadora va pegada al bloque mientras `acoplado` (lo gestiona Jugador3D).
## DOS MATERIALES
##   · `piedra`: avanza a `VEL_EMPUJE` (≈ 2,3 s por casilla). Modelo `bloque_enlace` (el bloque de la Cueva). Un bloque de piedra sobre el HUECO de una veta (`Pulso3D.enlaces`) lo
##     TIENDE: el pulso cruza (`piedra_en(c)` lo lee `Pulso3D.enlace_tendido`).
##   · `hielo`: arranca igual (media casilla pegado a la jugadora) y luego se suelta y RESBALA casilla a casilla (≈ 0,25 s cada una, `VEL_HIELO`) hasta que la siguiente no esté libre: se para en seco contra lo que sea (pared, otro bloque, una barrera de tierra, un
##     enemigo, la jugadora) y suena un golpe. No conduce el pulso. Cubo translúcido azulado.
##
## Cada paso bloquea la casilla DESTINO al empezar y libera la de origen al acabar: nunca hay un hueco por el que colarse. Mientras se mueve no acepta otro empujón. Al terminar un movimiento completo
## emite `movido(celda)`.
##
## `puede_moverse(dir)`: la casilla destino está en el mapa, no está bloqueada, no es agua ni lava, no está a otro nivel (una barrera de tierra la sube: obstáculo), y no hay otro bloque, ni un
## enemigo vivo, ni la jugadora.
##
## ENEMIGOS E HIELO (13/11, tarea 18; ver las `static var` de arriba): un bloque en marcha que va a entrar en la casilla de un enemigo se para antes (por defecto no lo golpea: `BLOQUE_EMPUJA_ENEMIGOS`), los enemigos no
## lo empujan, y la jugadora que resbala por el hielo contra uno de HIELO lo empuja (`EMPUJE_AL_RESBALAR`, `empujar(dir, false, true)`).
##
## VIENTO: un hechizo de viento (`on_spell_hit`) lo empuja en la dirección cardinal dominante del impacto (respeta `puede_moverse`). Los demás elementos no le hacen nada: no se rompe ni se funde.
##
## NO SE GUARDA su posición: al recargar el nivel vuelve a su casilla del mapa. Y para que NUNCA quede atascado sin remedio: un bloque que ya no se puede mover en ninguna dirección (contra una pared
## al final de una pista, tras pasarse de la placa) y que no está sirviendo (ni sobre una placa ni sobre un hueco de veta) se DESHACE a los `T_PERDIDO` s y vuelve a formarse en su casilla del mapa.
##
## SOBRE LAVA (20/11, Q15 «Lava con peso»): el bloque se empuja por encima de la roca de una lava enfriada (`Lava3D`, la casilla ya no es sólida). Si la lava VUELVE (`vuelve=`) con el bloque encima, `Lava3D._fundir` llama a `hundirse_en_lava()`: el bloque
## suelta sus casillas, se oculta entre vapor (`hundido_en_lava` = true; sin peso, sin empujón) y a los `T_HUNDIDO` s reaparece en su casilla del mapa (`origen`) si está libre. Señal `se_hundio`. Un bloque que ya llegó a una casilla fuera de la lava no se hunde.
##
## ROCA (5/11/2026, docs/ROCAS_EMPUJABLES_2026-11-05.md): tercer material, `roca`. Una roca estilizada MEDIANA o PEQUEÑA (`RocasEstilizadas.tamano_de`) que se empuja EXACTAMENTE igual que la piedra (mismo clip, mismo
## arranque, misma velocidad, mismo arrastre, mismo atasco/«perdido»), pero con el modelo de la roca (variante del bioma) y SU PESO: `peso_valor` = 2 la mediana, 1 la pequeña (la piedra cuadrada pesa 3, el hielo 1).
## Una placa con `peso=<n>` (Pulsador3D) solo se pisa si lo que hay encima suma `n` o más. La roca NO tiende los huecos de las vetas (eso es solo del bloque de piedra).
##
## Se coloca desde un mapa con `; pieza <id> bloque <x> <y> [material=piedra|hielo]` o `; pieza <id> roca_empujable <x> <y> tam=mediana|pequena [variante=musgo|neutra|magma] [forma=<n>]`
## (escenas/puzle.gd) o con `preparar` desde código.
## 25/12/2026: sin `forma=`, la roca se ve como una bola de granito (`ca_bola`) que rueda; con `forma=` (o de magma), la roca de siempre.
## 25/12/2026: la roca admite `aspecto=carro` (se dibuja como un carro de tablones) y `atascado=si` (no se mueve nunca; al empujarla, patina).

signal movido(celda: Vector2i)
signal paso_dado(celda: Vector2i, vel: float)      ## al llegar al centro de CADA casilla (también al encadenar sin parar); `vel` = u/s con que pasa
signal reaparecio
signal se_hundio_en_lava                                   ## 20/11: la lava volvió bajo él y se hundió (ver `hundirse`)
## 16/12 · ATADO AL VACÍO (Pablo: «un cubo con una cuerda que empujes al vacío»). Con `atado=si` el bloque lleva una cuerda (la dibuja la conexión:
## objetos/estructura_cuerda_3d.gd) y SÍ se puede empujar a una casilla de vacío (letra « »): al llegar al borde cae `CAIDA` u, acelerando, y se queda
## COLGANDO de su cuerda (`colgado`, señal `cuelga`): su peso tira de la cuerda. Ya no se empuja ni vuelve a su casilla.
signal cuelga
signal rellena_sima(hueco: Vector2i)                         ## 19/12 (tierra_identidad, lámina 3): cayó a la sima y la rellenó para siempre

const MODELO_PIEDRA: String = "bloque_enlace"
## --- PESO (28/10, Pablo: «movimientos lentos y sostenidos»): cifras para afinar de oído ---
const VEL_EMPUJE: float = 1.0           ## u/s a la que va la piedra (≈ 2,3 s por casilla; la jugadora anda a 1,6)
const T_ARRANQUE: float = 0.4           ## s que tarda en alcanzar VEL_EMPUJE desde parado
const T_FRENADO: float = 0.3            ## s de frenado suave al final de la última casilla
const VEL_HIELO: float = 9.2            ## u/s del hielo ya suelto (≈ 0,25 s por casilla)
const T_SUELTA_HIELO: float = 0.15      ## s que tarda el hielo en pasar de VEL_EMPUJE a VEL_HIELO al soltarse
const T_FRENADO_HIELO: float = 0.12     ## s de frenado «al chocar» del hielo
const MEDIA_CASILLA: float = 0.5        ## fracción de casilla que el hielo va pegado a la jugadora antes de soltarse
const VEL_MIN: float = 0.3              ## u/s: suelo de la velocidad al frenar (llega al centro de la casilla sin quedarse a arrastrarse)
const T_PERDIDO: float = 3.0            ## s que aguanta un bloque perdido antes de volver a formarse en su casilla
const T_HUNDIDO: float = 1.2            ## s que pasa hundido en la lava (invisible) antes de reaparecer en su casilla del mapa (si está libre; si no, reintenta cada segundo)
const ALTO: float = 1.5                 ## u: alto de la caja que se golpea con hechizos
const ESCALA_PIEDRA: Vector3 = Vector3(1.55, 1.9, 1.55)      ## el modelo mide 1,0 × 0,7 × 1,0 (una losa): se ensancha y se alza hasta parecer un bloque en una casilla de 2,3
const LADO_HIELO: float = 1.56
const LADO_MODELO_HIELO: float = 0.5    ## u: lado del cubo de `arte/piezas/cubo_hielo.tscn` (un cubo de 0,5 con la base en y = 0)
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## Registro de los bloques por casilla (la que ocupan o acaban de reservar). Solo para consultas entre bloques y para el pulso.
static var _ocupadas: Dictionary = {}       ## Vector2i -> BloqueEmpujable3D
static var _piedras: Dictionary = {}        ## Vector2i -> BloqueEmpujable3D (piedra en reposo en esa casilla)
static var rellenos: Dictionary = {}        ## 19/12: Vector2i -> BloqueEmpujable3D: casillas de sima que una roca rellenó para siempre (se pisan y se empuja por encima)
const HUNDE_EN_SIMA_K: float = 0.55         ## 19/12: cuánto (en casillas) queda la roca por debajo del borde al rellenar la sima: asoma la cara de arriba

## --- 13/11 (tarea 18): el bloque frente a los enemigos y a la jugadora que resbala sobre hielo. Cada interruptor, a lo de antes con el valor contrario ---
## Un bloque en marcha (empujado o resbalando) que va a entrar en una casilla con un enemigo SE PARA antes de entrar (ya era así a ras de casilla: `_casilla_libre` mira `_hay_enemigo`). Los enemigos NO empujan
## bloques (nada de la IA llama a `empujar`) y la ruta de un enemigo (A*, `Caminos3D`) rodea la casilla del bloque porque `bloquear_celda` la marca sólida: lo comprueba `prueba_bloque_enemigos.gd`.
static var BLOQUE_EMPUJA_ENEMIGOS: bool = false   ## true = el bloque de HIELO que resbala y se para contra un enemigo le da un empujón de una casilla (`FUERZA_EMPUJE_ENEMIGO`) y `DANO_BLOQUE_HIELO` de daño; false = solo se para
static var DANO_BLOQUE_HIELO: float = 5.0         ## daño al enemigo contra el que se para el hielo (solo con BLOQUE_EMPUJA_ENEMIGOS); daño plano, sin defensa
static var FUERZA_EMPUJE_ENEMIGO: float = 2200.0  ## fuerza del empujón a ese enemigo: ≈ 1 casilla de recorrido (v0 = fuerza · MULT_EMPUJE · ESCALA_EMPUJE / masa, recorre v0 / DECAIMIENTO_EMPUJE ≈ 2,3 u para masa 1)
static var ENEMIGO_OCUPA_POR_CUERPO: bool = true  ## true = un enemigo ocupa la casilla también si su cuerpo (`Combate3D.RADIO_CUERPO_ENEMIGO`) toca la huella del bloque en ella (no solo si su centro está dentro); false = solo el centro
static var EMPUJE_AL_RESBALAR: bool = true        ## true = la jugadora que resbala sobre hielo y choca de frente contra un bloque de HIELO lo empuja (cuenta como un empujón y sale resbalando); false = se para como contra una pared
static var VEL_MIN_EMPUJE_RESBALANDO: float = 0.8 ## u/s: velocidad mínima con que ha de chocar para empujarlo (andando despacio por el hielo y rozándolo no lo mueve)

var celda: Vector2i = Vector2i.ZERO
var origen: Vector2i = Vector2i.ZERO    ## su casilla del mapa
var material: String = "piedra"         ## "piedra" | "hielo" | "roca"
var tam: String = ""                    ## solo `roca`: "mediana" | "pequena"
var variante: String = ""               ## solo `roca`: "musgo" | "neutra" | "magma" ("" = la del bioma)
var id_modelo: String = ""              ## solo `roca`: el id de pieza con el que se dibuja (`roca_est_musgo_1`…)
var peso_valor: int = 3                 ## lo que pesa sobre una placa con `peso=` (grupo `peso`): piedra 3 · roca mediana 2 · roca pequeña 1 · hielo 1
var moviendo: bool = false
## RF08 (15/12): bloque CONDUCTOR (`conductor=si` en el mapa): quieto, su casilla lleva la corriente (`Terreno3D.conductores`, como una pila mojada); en marcha u hundido, no.
var conductor: bool = false
var atado: bool = false                 ## 16/12: lleva cuerda: se puede empujar al vacío y queda colgando
var colgado: bool = false
var en_sima: bool = false               ## 19/12: cayó a una sima y la rellena (`rellenar_sima`): ya no se mueve ni pesa ni vuelve a su sitio
var _cayendo: bool = false
var _v_caida: float = 0.0
var _y_colgado: float = 0.0
const CAIDA: float = 1.05               ## u que baja bajo el borde hasta que la cuerda lo sujeta (asoma un poco: se ve colgando)
const ALTO_ATADO: float = 1.2           ## u: alto del contrapeso del bloque atado (la cuerda se ata en su argolla, arriba)
var _celda_conduce: Vector2i = SIN_CONDUCIR
const SIN_CONDUCIR: Vector2i = Vector2i(-9999, -9999)
var aspecto: String = ""                 ## 25/12: `aspecto=carro`: la roca se dibuja como un carro de tablones (objetos/carro_carga_3d.gd); solo el dibujo
var atascado: bool = false              ## 25/12: `atascado=si`: hundido en el barro, no se mueve nunca (ni viento ni golpes); al empujarlo, patina
var carro: Node3D = null                ## el dibujo del carro, si lo es
var hundido_en_lava: bool = false               ## true mientras está hundido en la lava (oculto, fuera de los grupos `peso` y `empujable`) hasta que reaparece en su casilla del mapa
var hundimientos: int = 0               ## veces que se ha hundido (las pruebas)
var _t_hundido: float = 0.0
var empujones: int = 0                 ## empujones aceptados (las pruebas)
var pasos: int = 0                      ## casillas recorridas en total (las pruebas)
var ultimo_paro: Vector2i = Vector2i.ZERO
var _dir: Vector2i = Vector2i.ZERO
var _destino: Vector2i = Vector2i.ZERO
var _cuerpo: Node3D = null
var _mundo: Node = null
var _t_perdido: float = 0.0
var _t_vigilar: float = 0.0
var vel: float = 0.0                    ## u/s actuales del bloque
const Choques = preload("res://nucleo/choques_3d.gd")
const Cuestas = preload("res://mundo/cuestas_3d.gd")
const VEL_CUESTA: float = 2.4           ## 22/12: u/s de una roca que se va sola cuesta abajo
const VEL_CAE: float = 3.4              ## u/s hacia delante mientras cae por un borde
var caidas: int = 0                    ## bordes por los que ha caído (las pruebas)
const VEL_SUBE: float = 0.75            ## u/s de una roca pequeña empujada cuesta arriba (en llano, VEL_EMPUJE)
var _vel_lento: float = VEL_EMPUJE      ## 21/12: u/s de crucero de la piedra y la roca en ESTE movimiento (más si sale de un golpe: `golpear`)
var acoplado: bool = false              ## la jugadora va pegada a él (Jugador3D pone su posición con la del bloque)
var _s: float = 0.0                     ## u recorridas dentro de la casilla en curso
var _x_total: float = 0.0               ## u recorridas desde que empezó el movimiento
var _con_jugadora: bool = false
var _decidido: bool = false
var _frenando: bool = false
var _a_freno: float = 0.0
var _sost_frame: int = -99
var _sost_dir: Vector2i = Vector2i.ZERO
var _sonido: AudioStreamPlayer3D = null
## 25/12/2026 · LA BOLA (Pablo: «lo que se empuja es redondo y encaja en un hueco redondo»): si el mapa no pide `forma`, la roca se dibuja con `ca_bola` y RUEDA lo que de verdad
## se desplaza. Solo aspecto: ni peso, ni huella, ni colisión. `_cuerpo` queda quieto en el suelo (lo sube y baja la báscula) y `_bola`, dentro, gira alrededor de su centro.
const RUTA_BOLA: String = "res://arte/bosque03/ca_bola.glb"
const DIAMETRO_GLB: float = 1.84        ## lo que mide el modelo
const DIAMETRO_BOLA: Dictionary = {"mediana": 1.26, "pequena": 0.75}
const ASOMA_EN_SIMA: float = 0.06       ## u que asoma la coronilla al rellenar una sima
const VEL_APOYO: float = 1.5            ## u/s a la que se acomoda en una cuna
var _forma_pedida: int = -1
var _bola: Node3D = null
var _radio_bola: float = 0.0
var _antes := Vector3.INF               ## dónde estaba el fotograma anterior (para rodar)
## 13/12 (Pablo, revisión de reactivos, roca de magma: «Debería quemarte»): la roca `variante=magma` está CALIENTE. Tocarla o empujarla quema a la jugadora
## (`Jugador3D.dano_ambiental`, el mismo daño y el mismo aviso que el suelo quemado: QUEMA_MAGMA cada T_QUEMA_MAGMA s mientras siga pegada) y se nota: una luz
## roja que late, ascuas que suben y calima. Hundida en la lava no quema.
const QUEMA_MAGMA: float = 2.0          ## = Jugador3D.QUEMADA_DANO
const T_QUEMA_MAGMA: float = 0.5        ## s entre dos quemaduras
const MARGEN_QUEMA: float = 0.42        ## u desde la cara de la roca a las que ya quema (el radio de la jugadora y un poco más)
var caliente: bool = false
var quemaduras: int = 0                 ## veces que ha quemado a la jugadora (las pruebas)
var _luz_calor: OmniLight3D = null
var _t_calor: float = 0.0


## `mundo` = la maqueta (da el modelo con su escala); sin ella se carga `arte/piezas/bloque_enlace.tscn`.
## `roca`: `p_tam` ("mediana"|"pequena"), `p_variante` ("" = la del bioma) y `p_forma` (índice del modelo, -1 = el de `RocasEstilizadas.FORMA_DEFECTO`; si no es del tamaño pedido se usa el de defecto).
func preparar(p_celda: Vector2i, p_material: String = "piedra", mundo: Node = null, p_tam: String = "", p_variante: String = "", p_forma: int = -1) -> void:
	_mundo = mundo
	celda = p_celda
	origen = p_celda
	material = p_material if (p_material == "hielo" or p_material == "roca") else "piedra"
	peso_valor = 1 if material == "hielo" else 3
	if material == "roca":
		tam = p_tam if p_tam == RocasEstilizadas.PEQUENA else RocasEstilizadas.MEDIANA
		variante = p_variante
		peso_valor = int(RocasEstilizadas.PESO_TAM[tam])
		id_modelo = _id_de_roca(p_forma)
		_forma_pedida = p_forma
	position = Terreno3D.centro_de(celda, Cuestas.y_centro(celda))
	Terreno3D.bloquear_celda(celda)
	_registrar(celda)


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("peso")
	add_to_group("empujable")
	var ancho: float = Terreno3D.casilla * 0.9
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho, ALTO, ancho)
	forma.shape = caja
	forma.position = Vector3(0.0, ALTO * 0.5, 0.0)
	add_child(forma)
	if atado and material == "piedra" and _poner_contrapeso():
		pass                                 # 16/12: el atado es el contrapeso de piedra de los mecanismos, con su argolla
	elif material == "roca" and aspecto == "carro":
		_poner_carro()
	elif material == "hielo":
		_poner_hielo()
	elif material == "roca":
		if not _poner_bola() and not _poner_roca():
			_poner_caja_piedra()
	elif not _poner_piedra():
		_poner_caja_piedra()
	if material == "roca" and variante == "magma":
		_poner_calor()


## La roca de magma: luz que late, ascuas, calima y el reloj que quema a quien la toca.
func _poner_calor() -> void:
	caliente = true
	var alto: float = 1.0
	if _cuerpo != null:
		alto = maxf(0.6, Pieza3D._caja(_cuerpo, Transform3D.IDENTITY).size.y)
	_luz_calor = OmniLight3D.new()
	_luz_calor.name = "luz_calor"
	_luz_calor.light_color = Color(1.0, 0.16, 0.03)
	_luz_calor.omni_range = Terreno3D.casilla * 1.3
	_luz_calor.light_energy = 1.1
	_luz_calor.shadow_enabled = false
	_luz_calor.position = Vector3(0.0, alto * 0.75, 0.6)
	add_child(_luz_calor)
	# Ascuas rojas y naranjas que suben despacio (nunca amarillas).
	var ascuas: GPUParticles3D = VfxPuzle3D._emisor(self, Vector3(0.0, alto * 0.55, 0.0), "", 10, 1.3, 0.11, 0.9,
		{"color": Color(1.0, 0.20, 0.03, 1.0), "hdr": 1.3, "gravedad": 0.9, "abanico": 35.0, "continuo": true, "radio_emision": 0.55})
	ascuas.name = "ascuas_calor"
	# Calima: humo oscuro y fino sobre la roca.
	var calima: GPUParticles3D = VfxPuzle3D._emisor(self, Vector3(0.0, alto, 0.0), "", 6, 1.6, 0.55, 0.5,
		{"color": Color(0.16, 0.10, 0.09, 0.42), "gravedad": 0.5, "abanico": 20.0, "continuo": true, "radio_emision": 0.3, "crece": true})
	calima.name = "calima_calor"
	var reloj := Timer.new()
	reloj.name = "reloj_calor"
	reloj.wait_time = 0.1
	reloj.autostart = true
	reloj.timeout.connect(_tic_calor)
	add_child(reloj)


## Cada 0,1 s: late la luz y, si la jugadora está pegada a la roca (o la va empujando), la quema cada T_QUEMA_MAGMA s.
func _tic_calor() -> void:
	_t_calor += 0.1
	if _luz_calor != null:
		_luz_calor.visible = not hundido_en_lava
		_luz_calor.light_energy = 1.1 + 0.4 * sin(_t_calor * 5.0)
	for nombre in ["ascuas_calor", "calima_calor"]:
		var em: GPUParticles3D = get_node_or_null(nombre) as GPUParticles3D
		if em != null:
			em.emitting = not hundido_en_lava
	if hundido_en_lava or not is_inside_tree():
		return
	var j: Jugador3D = Botin.jugador_de(self)
	if j == null or not is_instance_valid(j) or j.muerto:
		return
	var d: Vector3 = j.global_position - global_position
	var medio: float = Terreno3D.casilla * 0.5 + MARGEN_QUEMA
	var toca: bool = acoplado or (absf(d.x) <= medio and absf(d.z) <= medio and absf(d.y) < ALTO)
	if not toca:
		return
	if fmod(_t_calor, T_QUEMA_MAGMA) < 0.1:
		if j.dano_ambiental(QUEMA_MAGMA, "fuego") > 0.0:
			quemaduras += 1
			Sfx.play(self, "fuego")


func _exit_tree() -> void:
	conductor = false
	_poner_conduccion()
	if _sonido != null and is_instance_valid(_sonido):
		_sonido.queue_free()
	for c in _ocupadas.keys():
		if _ocupadas[c] == self:
			_ocupadas.erase(c)
	for c in _piedras.keys():
		if _piedras[c] == self:
			_piedras.erase(c)
	for c in rellenos.keys():
		if rellenos[c] == self:
			rellenos.erase(c)


## ¿Hay un bloque de PIEDRA quieto en esta casilla? (lo lee `Pulso3D.enlace_tendido`: sobre el hueco de una veta, la tiende.)
static func piedra_en(c: Vector2i) -> bool:
	return _piedras.has(c)


## 18/12/2026 · LA FILA (Pablo acepta «Las dos rocas en fila»): empuja una casilla, a la vez, los bloques de `fila` (de cerca a lejos en la línea), empezando por el más
## lejano para que los de detrás puedan seguirlo (`empujar(…, en_tren = true)`). Lo usa el haz de púas (`HechizoVivo._haz_empuja_rocas`). Devuelve cuántos se movieron.
## 19/12/2026 (tierra_identidad, lámina 0): con `lz` (el lanzador del haz), la roca de la punta que tiene AGUA delante se hunde (`hundirse_en_agua`) en vez de pararse en la orilla.
static func empujar_fila(fila: Array, dir: Vector2i, lz: Lanzador3D = null) -> int:
	var n: int = 0
	var vistos: Dictionary = {}
	for i in range(fila.size() - 1, -1, -1):
		var b: Variant = fila[i]
		if b == null or not is_instance_valid(b) or vistos.has(b):
			continue
		vistos[b] = true
		var bb: BloqueEmpujable3D = b as BloqueEmpujable3D
		if bb.atascado:
			bb.empujar(dir)                    # solo patina
			continue
		var delante: Vector2i = bb.celda + dir
		# 19/12 (lámina 3): con la sima delante (vacío sin losa), la roca cae y la rellena para siempre.
		if lz != null and not bb.moviendo and bb.material != "hielo" and not bb.atado and not bb.en_sima and Terreno3D.en_mapa(delante) and Terreno3D.es_vacio(delante) \
				and not Terreno3D.plataformas_tierra.has(delante) and not lz.losa_en_camino(delante):
			bb.rellenar_sima(delante)
			n += 1
			continue
		if lz != null and not bb.moviendo and bb.material != "hielo" and not bb.atado and Terreno3D.en_mapa(delante) and Terreno3D.es_agua(delante) \
				and not lz.pozas_tapables.has(delante) and not Terreno3D.plataformas_tierra.has(delante):
			bb.hundirse_en_agua(delante, lz)
			n += 1
			continue
		if bb.empujar(dir, false, false, true):
			n += 1
	return n


## ¿Puede seguir al bloque de delante? Este ya va en `dir` y deja la casilla: se ocupa a la vez. El resto de reglas, las de `_casilla_libre` (sin la casilla bloqueada ni ocupada por él).
func _puede_en_tren(dir: Vector2i) -> bool:
	if hundido_en_lava or colgado or _cayendo or absi(dir.x) + absi(dir.y) != 1:
		return false
	var c: Vector2i = celda + dir
	var otro: Variant = _ocupadas.get(c, null)
	if otro == null or otro == self or not is_instance_valid(otro):
		return false
	var o: BloqueEmpujable3D = otro as BloqueEmpujable3D
	if not o.moviendo or o._dir != dir or o.celda != c:
		return false
	if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.altura_en(c) != Terreno3D.altura_en(celda):
		return false
	return not _hay_enemigo(c) and not _jugadora_en(c)


## El bloque (cualquiera) que ocupa o ha reservado esta casilla, o null.
static func en(c: Vector2i) -> BloqueEmpujable3D:
	return _ocupadas.get(c, null) as BloqueEmpujable3D


func _registrar(c: Vector2i) -> void:
	_ocupadas[c] = self
	if material == "piedra" and not moviendo:
		_piedras[c] = self


func _olvidar(c: Vector2i) -> void:
	if _ocupadas.get(c, null) == self:
		_ocupadas.erase(c)
	if _piedras.get(c, null) == self:
		_piedras.erase(c)


# ---------------------------------------------------------------------------------------------------------------------
#  Aspecto
# ---------------------------------------------------------------------------------------------------------------------

## El bloque de la Cueva (`bloque_enlace`) con el material común (que lo oscurece y lo desvanece como el resto de piezas). false si no hay modelo.
func _poner_piedra() -> bool:
	var n: Node3D = null
	if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("_pieza"):
		n = _mundo.call("_pieza", MODELO_PIEDRA) as Node3D
	if n == null and ResourceLoader.exists("res://arte/piezas/%s.tscn" % MODELO_PIEDRA):
		var escena: PackedScene = load("res://arte/piezas/%s.tscn" % MODELO_PIEDRA) as PackedScene
		n = escena.instantiate() as Node3D if escena != null else null
	if n == null:
		return false
	n.name = "bloque"
	n.scale = ESCALA_PIEDRA
	add_child(n)
	_cuerpo = n
	Ocluso3D.convertir_nodo(n)
	return true


## El id de pieza de la roca: `roca_est_<n>` (mediana) o `piedra_est_<n>` (pequeña) con la variante pedida o la del bioma. Si `p_forma` no da una roca del tamaño pedido, el de FORMA_DEFECTO.
func _id_de_roca(p_forma: int) -> String:
	var neutro: String = String(RocasEstilizadas.FORMA_DEFECTO[tam])
	if p_forma >= 0:
		var cand: String = ("roca_est_%d" if tam == RocasEstilizadas.MEDIANA else "piedra_est_%d") % p_forma
		if RocasEstilizadas.tamano_de(cand) == tam:
			neutro = cand
	return RocasEstilizadas.id_de(neutro, variante)


## La roca estilizada (la misma pieza que el decorado, con su variante) con el material común. false si no hay modelo.
func _poner_roca() -> bool:
	var n: Node3D = null
	if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("_pieza"):
		n = _mundo.call("_pieza", id_modelo) as Node3D
	if n == null:
		n = Pieza3D.crear_visual(id_modelo)
	if n == null:
		return false
	n.name = "bloque"
	add_child(n)
	_cuerpo = n
	Ocluso3D.convertir_nodo(n)
	return true


## 25/12: la bola de granito. false (y se dibuja la roca de antes) con `forma=` en el mapa, la variante de magma o sin el modelo.
func _poner_bola() -> bool:
	if _forma_pedida >= 0 or variante == "magma" or not ResourceLoader.exists(RUTA_BOLA):
		return false
	var escena: PackedScene = load(RUTA_BOLA) as PackedScene
	var m: Node3D = escena.instantiate() as Node3D if escena != null else null
	if m == null:
		return false
	var diametro: float = float(DIAMETRO_BOLA[tam])
	_radio_bola = diametro * 0.5
	var apoyo := Node3D.new()
	apoyo.name = "bloque"
	add_child(apoyo)
	_bola = Node3D.new()
	_bola.name = "bola"
	_bola.position.y = _radio_bola
	apoyo.add_child(_bola)
	m.scale = Vector3.ONE * (diametro / DIAMETRO_GLB)
	_bola.add_child(m)
	_cuerpo = apoyo
	set_meta("bola", _radio_bola)
	Ocluso3D.convertir_nodo(apoyo)
	return true


## Rueda lo que se ha desplazado desde el fotograma anterior (eje horizontal, perpendicular al avance; ángulo = distancia / radio) y se acomoda: dentro de la cuna de una placa,
## o, en una sima rellenada, con la coronilla asomando. Un salto (reaparecer en su sitio) no la hace girar.
func _rodar(delta: float) -> void:
	if _bola == null or not is_inside_tree():
		return
	var aqui: Vector3 = global_position
	if _antes != Vector3.INF and visible and get("en_brazos") != true:
		var d := Vector3(aqui.x - _antes.x, 0.0, aqui.z - _antes.z)
		var largo: float = d.length()
		if largo > 0.0005 and largo < Terreno3D.casilla * 0.6:
			var eje: Vector3 = Vector3.UP.cross(d / largo).normalized()
			var padre: Basis = (_bola.get_parent() as Node3D).global_basis.orthonormalized()
			_bola.basis = (Basis((padre.inverse() * eje).normalized(), largo / _radio_bola) * _bola.basis).orthonormalized()
	_antes = aqui
	var meta: float = 0.0
	if en_sima:
		meta = Terreno3D.casilla * HUNDE_EN_SIMA_K + ASOMA_EN_SIMA - _radio_bola * 2.0
	else:
		for n in get_tree().get_nodes_in_group("cuna_bola"):
			var a: float = float(n.call("apoyo_bola", aqui))
			if a != 0.0:
				meta = a
				break
	var alto: float = _bola.position.y - _radio_bola
	_bola.position.y = _radio_bola + move_toward(alto, meta, VEL_APOYO * delta)


## 16/12 · El bloque ATADO: el contrapeso de piedra de los conjuntos mecánicos (`bloque_encaje`, Meshy) con una argolla de hierro arriba, donde se ata la cuerda.
func _poner_contrapeso() -> bool:
	var n: Node3D = preload("res://objetos/mecanismos/assets_conjuntos.gd").pieza(self, "bloque_encaje", ALTO_ATADO, 1)
	if n == null:
		return false
	n.name = "bloque"
	_cuerpo = n
	Ocluso3D.convertir_nodo(n)
	var ar := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.07
	t.outer_radius = 0.12
	ar.mesh = t
	ar.material_override = preload("res://objetos/mecanismos/geometria_mecanismos.gd").comun("hierro")
	ar.rotation.x = PI * 0.5
	ar.position = Vector3(0.0, ALTO_ATADO + 0.08, 0.0)
	add_child(ar)
	return true


## 25/12 · El carro de tablones: grande el de peso 2, pequeño el de peso 1.
func _poner_carro() -> void:
	carro = preload("res://objetos/carro_carga_3d.gd").new()
	add_child(carro)
	carro.call("montar", tam == RocasEstilizadas.MEDIANA, atascado)
	_cuerpo = carro


## ¿Avanza como la piedra (lento, constante, con arrastre)? Todo menos el hielo.
func _es_lento() -> bool:
	return material != "hielo"


## Sin modelo: una caja gris.
func _poner_caja_piedra() -> void:
	var m := MeshInstance3D.new()
	m.name = "bloque"
	var b := BoxMesh.new()
	b.size = Vector3(LADO_HIELO, ALTO, LADO_HIELO)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.5, 0.52)
	mat.roughness = 0.95
	b.material = mat
	m.mesh = b
	m.position = Vector3(0.0, ALTO * 0.5, 0.0)
	add_child(m)
	_cuerpo = m


## El hielo: un cubo translúcido azulado, liso y con un fulgor frío (no hay textura de hielo en `arte/suelo_meshy`).
func _poner_hielo() -> void:
	# 13/12 (Pablo, revisión de reactivos: «revisar el asset»; era una caja lisa azul clara, sin aristas ni grietas: se leía como una losa de color, no como hielo).
	# Ahora el `cubo_hielo` de Meshy (el mismo bloque de hielo de las piezas), a escala uniforme hasta LADO_HIELO de lado. Sin modelo, la caja de siempre.
	var ruta: String = "res://arte/piezas/cubo_hielo.tscn"
	if ResourceLoader.exists(ruta):
		var escena: PackedScene = load(ruta) as PackedScene
		var n: Node3D = escena.instantiate() as Node3D if escena != null else null
		if n != null:
			var cuerpo_pieza: Node = n.get_node_or_null("cuerpo")      # la colisión de la pieza de decorado: aquí la da el propio bloque
			if cuerpo_pieza != null:
				n.remove_child(cuerpo_pieza)
				cuerpo_pieza.free()
			n.name = "bloque"
			n.scale = Vector3.ONE * (LADO_HIELO / LADO_MODELO_HIELO)
			add_child(n)
			_cuerpo = n
			return
	var m := MeshInstance3D.new()
	m.name = "bloque"
	var b := BoxMesh.new()
	b.size = Vector3(LADO_HIELO, LADO_HIELO, LADO_HIELO)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.86, 1.0, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	mat.metallic_specular = 0.9
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.65, 1.0)
	mat.emission_energy_multiplier = 0.25
	mat.rim_enabled = true
	mat.rim = 0.6
	mat.rim_tint = 0.5
	b.material = mat
	m.mesh = b
	m.position = Vector3(0.0, LADO_HIELO * 0.5, 0.0)
	add_child(m)
	_cuerpo = m


# ---------------------------------------------------------------------------------------------------------------------
#  Empujar (28/10: sensación de PESO, Pablo; ver docs/EMPUJAR_BLOQUES.md)
# ---------------------------------------------------------------------------------------------------------------------

## ¿Cabe el bloque en la casilla vecina en esa dirección cardinal?
func puede_moverse(dir: Vector2i) -> bool:
	if atascado or hundido_en_lava or colgado or _cayendo or absi(dir.x) + absi(dir.y) != 1:
		return false
	return _casilla_libre(celda + dir, celda)


## `ref` = la casilla desde la que se mira (la altura no puede cambiar respecto a ella).
func _casilla_libre(c: Vector2i, ref: Vector2i) -> bool:
	if atado and Terreno3D.en_mapa(c) and Terreno3D.es_vacio(c):          # 16/12: el atado, al vacío
		return not (_ocupadas.has(c) and _ocupadas[c] != self)
	if rellenos.has(c) and Terreno3D.plataformas_tierra.has(c):          # 19/12: una sima rellenada por una roca se pisa y se empuja por encima, para siempre
		return not (_ocupadas.has(c) and _ocupadas[c] != self) and not _hay_enemigo(c) and not _jugadora_en(c)
	if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Terreno3D.es_agua(c):
		return false
	# Una barrera de tierra (altura ≥ 1) o una cornisa: otro nivel. No se sube ni se cae. 22/12: con cuestas en el mapa, se sube por la rampa (la pequeña) y se cae por el borde.
	if Cuestas.caidas:
		if not _paso_de_cuesta(c, ref):
			return false
	elif Terreno3D.altura_en(c) != Terreno3D.altura_en(ref):
		return false
	if _ocupadas.has(c) and _ocupadas[c] != self:
		return false
	if Choques.CAIDAS and _cae(ref, c):                                  # lo que haya abajo no la sostiene: le cae encima
		return true
	if _hay_enemigo(c) or _jugadora_en(c) or _ella_la_sujeta(ref, c):
		return false
	return true


## 22/12 (cuestas): la va subiendo y se queda pegada debajo, aún dentro de la casilla `ref`: la sujeta con el cuerpo, no le pasa por encima.
func _ella_la_sujeta(ref: Vector2i, c: Vector2i) -> bool:
	if not Cuestas.activo or not _jugadora_en(ref):
		return false
	var j: Node3D = get_tree().get_first_node_in_group("spellcaster").get("jugador") as Node3D if get_tree().get_first_node_in_group("spellcaster") != null else null
	if j == null:
		return false
	var a: Vector3 = j.global_position - Terreno3D.centro_de(ref)
	return a.x * float(c.x - ref.x) + a.z * float(c.y - ref.y) > Terreno3D.casilla * 0.2


## ¿De `ref` a `c` hay un borde sin rampa por el que cae?
func _cae(ref: Vector2i, c: Vector2i) -> bool:
	return Cuestas.caidas and Cuestas.escalon(ref, c) < -Choques.H_CAIDA


## 22/12/2026 (cuestas): ¿se puede llevar esta roca de `ref` a su vecina `c`? Un escalón de subida, nunca. Cuesta arriba, solo la roca pequeña. Cuesta abajo y por un borde, todas.
func _paso_de_cuesta(c: Vector2i, ref: Vector2i) -> bool:
	if Cuestas.escalon(ref, c) > Cuestas.ESCALON:
		return false
	var d: Vector2i = c - ref
	var sube: bool = (Cuestas.es_rampa(c) and Cuestas.subida(c) == d) or (Cuestas.es_rampa(ref) and Cuestas.subida(ref) == d)
	return not sube or (peso_valor <= Cuestas.PESO_SUBE and material != "hielo")


## ¿Va cuesta abajo? Entonces no hace falta que nadie apriete: sigue hasta el llano.
func _cuesta_abajo() -> bool:
	return Cuestas.activo and moviendo and Cuestas.es_rampa(_destino) and Cuestas.subida(_destino) == -_dir


func _hay_enemigo(c: Vector2i) -> bool:
	return _enemigo_en(c) != null


## El enemigo vivo que ocupa la casilla `c` (su centro dentro, o, con ENEMIGO_OCUPA_POR_CUERPO, su cuerpo tocando la huella del bloque en ella), o null.
func _enemigo_en(c: Vector2i) -> Combate3D:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and n is Combate3D and not (n as Combate3D).muerto:
			var p: Vector3 = (n as Combate3D).global_position
			if Terreno3D.celda_de(p) == c or (ENEMIGO_OCUPA_POR_CUERPO and _toca_huella(p, c)):
				return n as Combate3D
	return null


## ¿El cuerpo de un enemigo en `p` toca la huella que tendría este bloque en la casilla `c` (un cuadrado de `Terreno3D.casilla · 0,9` centrado en ella)?
func _toca_huella(p: Vector3, c: Vector2i) -> bool:
	var ctr: Vector3 = Terreno3D.centro_de(c)
	var mitad: float = Terreno3D.casilla * 0.45
	var dx: float = maxf(absf(p.x - ctr.x) - mitad, 0.0)
	var dz: float = maxf(absf(p.z - ctr.z) - mitad, 0.0)
	return dx * dx + dz * dz < Combate3D.RADIO_CUERPO_ENEMIGO * Combate3D.RADIO_CUERPO_ENEMIGO


## La jugadora (su muñeco `pj`, el que anda de verdad: ver Pulsador3D._alguien_encima) en esa casilla.
func _jugadora_en(c: Vector2i) -> bool:
	if not is_inside_tree():
		return false
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanz == null:
		lanz = get_tree().get_first_node_in_group("player")
	if lanz == null or lanz.get("jugador") == null:
		return false
	var j: Node3D = lanz.get("jugador") as Node3D
	var quien: Node3D = (j.get("pj") as Node3D) if j.get("pj") != null else j
	return Terreno3D.celda_de(quien.global_position) == c


## 21/12/2026 (choques, `nucleo/choques_3d.gd`): lo mueve un GOLPE (un cuerpo lanzado, una explosión): una casilla, como un empujón, pero sale de golpe y más deprisa.
func golpear(dir: Vector2i) -> bool:
	if not empujar(dir):
		return false
	if moviendo and _es_lento():
		_vel_lento = Choques.VEL_ROCA_GOLPE
		vel = _vel_lento
	return true


## Lo empuja en `dir`. false si no puede o ya se está moviendo. `con_jugadora`: la empuja Jugador3D, que va PEGADA a él mientras `acoplado` (ella pone su posición con la del bloque).
## Perfil de la piedra: arranca desde 0 durante `T_ARRANQUE` s hasta `VEL_EMPUJE`, sigue a esa velocidad y solo frena (`T_FRENADO` s) al final de una casilla si ya nadie aprieta o la
## siguiente no está libre; si sigue apretando y hay sitio, ENCADENA la siguiente casilla sin parar. El hielo arranca igual (media casilla pegado a ella) y luego se suelta y resbala a `VEL_HIELO`.
## `impulso` (13/11, tarea 18): el empujón lo da la jugadora que choca resbalando (no es un empujón con peso): el hielo sale ya suelto, a `VEL_HIELO` (sin la media casilla pegado a ella).
## `en_tren` (18/12/2026, las púas de tierra empujan la fila): también vale si delante hay otro bloque que ya va en la misma dirección (`_puede_en_tren`): entra en su casilla a la vez que él la deja.
func empujar(dir: Vector2i, con_jugadora: bool = false, impulso: bool = false, en_tren: bool = false) -> bool:
	if atascado:
		if carro != null and absi(dir.x) + absi(dir.y) == 1:
			carro.call("intento", dir)
		return false
	# 19/12 (tierra_identidad, lámina 3): empujada andando contra el borde de una sima, la roca cae y la rellena para siempre (como con el haz de púas, `empujar_fila`).
	if not moviendo and not hundido_en_lava and not en_sima and not atado and material != "hielo" and absi(dir.x) + absi(dir.y) == 1:
		var hueco: Vector2i = celda + dir
		if Terreno3D.en_mapa(hueco) and Terreno3D.es_vacio(hueco) and not Terreno3D.plataformas_tierra.has(hueco) and not _hay_enemigo(hueco):
			empujones += 1
			rellenar_sima(hueco)
			return true
		# 21/12 (choques): y contra el agua se hunde, como con las púas (`empujar_fila`), y vuelve a su casilla del mapa. Las pozas que se tapan con muro, no.
		if Choques.ROCA_AGUA and Terreno3D.en_mapa(hueco) and Terreno3D.es_agua(hueco) and not Terreno3D.plataformas_tierra.has(hueco) and not _hay_enemigo(hueco):
			var lz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
			if lz == null or not lz.pozas_tapables.has(hueco):
				empujones += 1
				hundirse_en_agua(hueco, lz)
				return true
	# 22/12 (choques): un jarrón o una caja no para a una roca: la rompe al pasar.
	if Choques.ROMPE and is_inside_tree() and not moviendo and not hundido_en_lava and not en_sima and material != "hielo" and absi(dir.x) + absi(dir.y) == 1:
		for n in get_tree().get_nodes_in_group("rompible"):
			if n is Rompible3D and is_instance_valid(n) and not (n as Rompible3D).roto_ya and not (n as Rompible3D).en_brazos and (n as Rompible3D).celda == celda + dir:
				(n as Rompible3D).golpear(global_position)
	if moviendo or not (puede_moverse(dir) or (en_tren and _puede_en_tren(dir))):
		return false
	empujones += 1
	moviendo = true
	_dir = dir
	_t_perdido = 0.0
	_con_jugadora = con_jugadora
	acoplado = con_jugadora
	_vel_lento = VEL_EMPUJE
	vel = 0.0
	_x_total = 0.0
	if impulso and not _es_lento():
		vel = VEL_HIELO
		_x_total = MEDIA_CASILLA * Terreno3D.casilla
	_iniciar_casilla(0.0)
	if _es_lento():
		_sonido = Sfx3D.ambiente(self, "arrastre")      # un arrastre en bucle mientras se mueve
	else:
		Sfx.play(self, "rodar")
	return true


## El empujón sostenido: Jugador3D lo llama cada fotograma mientras sigue apretando hacia donde va el bloque. Sin esto, la casilla en curso se acaba frenando.
func sostener(dir: Vector2i) -> void:
	_sost_frame = Engine.get_process_frames()
	_sost_dir = dir


func _sostenido() -> bool:
	return Engine.get_process_frames() - _sost_frame <= 2 and _sost_dir == _dir


func _iniciar_casilla(resto: float) -> void:
	if _cuerpo != null and not has_signal("choca"):
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_cuerpo,0.035)
	_destino = celda + _dir
	Terreno3D.bloquear_celda(_destino)      # el destino se bloquea ANTES de mover: nadie se cuela
	_ocupadas[_destino] = self
	_piedras.erase(celda)                   # en marcha ya no tiende ningún hueco
	_s = resto
	_decidido = false
	_frenando = false


func _libre_mas_alla() -> bool:
	return _casilla_libre(_destino + _dir, _destino)


## RF08: mantiene `Terreno3D.conductores` al día con dónde está PARADO el bloque conductor. Solo escribe cuando cambia.
func _poner_conduccion() -> void:
	var quiere: Vector2i = celda if (conductor and not moviendo and not hundido_en_lava) else SIN_CONDUCIR
	if quiere == _celda_conduce:
		return
	if _celda_conduce != SIN_CONDUCIR:
		NexoRayo3D.poner_conductor(_celda_conduce, false)
	_celda_conduce = quiere
	if quiere != SIN_CONDUCIR:
		NexoRayo3D.poner_conductor(quiere, true)


func _process(delta: float) -> void:
	_rodar(delta)
	if conductor or _celda_conduce != SIN_CONDUCIR:
		_poner_conduccion()
	if hundido_en_lava:
		_t_hundido += delta
		if _t_hundido >= T_HUNDIDO:
			_volver_del_hundimiento()
		return
	if _cayendo:
		_caer(minf(delta, 0.05))
		return
	if colgado or en_sima:
		return
	if moviendo:
		_mover(minf(delta, 0.1))
		return
	if celda == origen:
		_t_perdido = 0.0
		return
	_t_vigilar -= delta
	if _t_vigilar > 0.0:
		return
	_t_vigilar = 0.25
	if (_perdido() or _abajo_y_lejos()) and not _sirviendo():
		_t_perdido += 0.25
		if _t_perdido >= T_PERDIDO:
			_reaparecer()
	else:
		_t_perdido = 0.0


func _mover(dt: float) -> void:
	var S: float = Terreno3D.casilla
	var piedra: bool = _es_lento()
	var obj: float = _vel_lento if piedra else (VEL_EMPUJE if _x_total < MEDIA_CASILLA * S else VEL_HIELO)
	if piedra and Cuestas.es_rampa(celda if _s < S * 0.5 else _destino):
		if Cuestas.subida(celda if _s < S * 0.5 else _destino) == _dir:
			obj = VEL_SUBE
		else:
			obj = VEL_CUESTA
			_con_jugadora = false                 # se le va de las manos
	var cae: bool = piedra and _cae(celda, _destino)
	if cae and _s > S * 0.5:                      # el centro ha pasado el borde: ya no la empuja nadie
		vel = maxf(vel, VEL_CAE)
		_con_jugadora = false
	elif _frenando:
		vel = maxf(sqrt(maxf(2.0 * _a_freno * (S - _s), 0.0)), VEL_MIN)      # deceleración constante: la velocidad sale de lo que queda hasta el centro
	elif vel < obj:
		var acel: float = VEL_EMPUJE / T_ARRANQUE if obj <= VEL_EMPUJE else (VEL_HIELO - VEL_EMPUJE) / T_SUELTA_HIELO
		vel = minf(vel + acel * dt, obj)
	acoplado = _con_jugadora and (piedra or _x_total < MEDIA_CASILLA * S)
	var ds: float = vel * dt
	_s += ds
	_x_total += ds
	# ¿Hay que empezar a frenar? Se decide una vez por casilla, justo antes de llegar al final.
	if not _decidido and not _frenando:
		var t_f: float = T_FRENADO if piedra else T_FRENADO_HIELO
		if _s + vel * dt * 1.5 >= S - vel * t_f * 0.5:
			_decidido = true
			if not cae and not (_libre_mas_alla() and (not piedra or _sostenido() or _cuesta_abajo())):
				_frenando = true
				_a_freno = vel * vel / (2.0 * maxf(S - _s, 0.02))
	if _s >= S - 0.0005:
		var resto: float = maxf(_s - S, 0.0)
		var h: float = -Cuestas.escalon(celda, _destino) if cae else 0.0
		_acabar_casilla()
		if cae:
			_parar()
			caidas += 1
			Choques.suena_caida(self, peso_valor)
			var dados: int = Choques.aplastar(self, global_position, peso_valor, h, Vector3(_dir.x, 0.0, _dir.y))
			PlayLog.event("roca_cae", {"celda": [celda.x, celda.y], "niveles": Choques.niveles(h), "peso": peso_valor, "aplasta": dados})
			return
		if atado and Terreno3D.es_vacio(celda):
			_empezar_caida()
			return
		if _frenando or not puede_moverse(_dir):
			_golpear_enemigo_delante()
			_parar()
			return
		_iniciar_casilla(resto)
	_colocar()


## 13/11 (tarea 18): con BLOQUE_EMPUJA_ENEMIGOS, el hielo que resbala y se para contra un enemigo (en la casilla de delante) le da un empujón de una casilla y `DANO_BLOQUE_HIELO` de daño. Por defecto no hace nada:
## el bloque solo se para antes de entrar. La piedra (lenta) nunca golpea.
func _golpear_enemigo_delante() -> void:
	if not BLOQUE_EMPUJA_ENEMIGOS or _es_lento():
		return
	var e: Combate3D = _enemigo_en(celda + _dir)
	if e == null:
		return
	e.push(Vector3(float(_dir.x), 0.0, float(_dir.y)), FUERZA_EMPUJE_ENEMIGO, true)
	e.receive_damage(DANO_BLOQUE_HIELO)


func _colocar() -> void:
	var d := Vector3(float(_dir.x), 0.0, float(_dir.y))
	var a: Vector3 = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	var f: float = clampf(_s / Terreno3D.casilla, 0.0, 1.0)
	position = a + d * _s
	position.y = a.y if (atado and Terreno3D.es_vacio(_destino)) else lerpf(a.y, Terreno3D.y_pies(_destino), f)
	if Cuestas.caidas:
		# por un borde sin rampa no baja hasta que su centro lo pasa; en lo demás, el suelo que pisa
		position.y = Cuestas.y_en(position) if Cuestas.escalon(celda, _destino) > -Cuestas.ESCALON else lerpf(Cuestas.y_lado(celda, _dir), Cuestas.y_centro(_destino), clampf((f - 0.5) * 2.4, 0.0, 1.0) ** 2)


func _acabar_casilla() -> void:
	var anterior: Vector2i = celda
	celda = _destino
	pasos += 1
	var otro: Variant = _ocupadas.get(anterior, null)
	if otro == null or otro == self or not is_instance_valid(otro):
		Terreno3D.liberar_celda(anterior)       # la casilla que deja queda libre para ella justo cuando el bloque ya ha pasado a la siguiente
	# 18/12/2026: si otro bloque de la fila ya la reservó (lo sigue en tren), sigue bloqueada: es suya
	_olvidar(anterior)
	_ocupadas[celda] = self
	paso_dado.emit(celda, vel)


## 16/12 · El atado ha llegado sobre el vacío: cae acelerando hasta que la cuerda lo sujeta (`_caer`).
func _empezar_caida() -> void:
	vel = 0.0
	acoplado = false
	moviendo = false
	_cayendo = true
	_v_caida = 0.0
	_y_colgado = position.y - CAIDA
	if _sonido != null:
		Sfx3D.parar(_sonido)
		_sonido = null
	remove_from_group("peso")
	remove_from_group("empujable")


func _caer(dt: float) -> void:
	_v_caida += 9.8 * dt
	position.y -= _v_caida * dt
	if position.y > _y_colgado:
		return
	position.y = _y_colgado
	_cayendo = false
	colgado = true
	if _cuerpo != null:
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_cuerpo, 0.05)
	Sfx.play(self, "clavar")                # el tirón seco de la cuerda
	cuelga.emit()


func _parar() -> void:
	if _cuerpo != null and not has_signal("choca"):
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_cuerpo,0.025)
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.05,"polvo",Color(0.55,0.52,0.45),4,0.7)
	vel = 0.0
	acoplado = false
	moviendo = false
	ultimo_paro = celda
	position = Terreno3D.centro_de(celda, Cuestas.y_centro(celda))
	_registrar(celda)
	if _sonido != null:
		Sfx3D.parar(_sonido)
		_sonido = null
	if material == "hielo":
		Sfx.play(self, "clavar")            # el golpe seco al pararse
		if get_parent() is Node3D:
			VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, 0.1, 0.0), 0.35)
	movido.emit(celda)


# ---------------------------------------------------------------------------------------------------------------------
#  Contrato con los hechizos: solo el viento
# ---------------------------------------------------------------------------------------------------------------------

## 28/10 · A2 (previsión): qué le haría este hechizo al bloque AHORA, sin moverlo: {} si nada (no es viento, no hay dirección, se está moviendo o no cabe), o
## {reaccion: "mueve", dir: Vector2i, destino: Vector2i (la casilla en que acabaría: una más; el HIELO resbala hasta que algo lo para)}. `on_spell_hit` empuja con esto.
func reaccion_a(rune_data: RuneData, direccion: Vector3, hechizo: Hechizo = null) -> Dictionary:
	if rune_data == null or not Materia.sopla(Materia.de(hechizo if hechizo != null else rune_data)) or moviendo:
		return {}
	var d: Vector2i = dir_cardinal(direccion)
	if d == Vector2i.ZERO or not puede_moverse(d):
		return {}
	var destino: Vector2i = celda + d
	if material == "hielo":
		while _casilla_libre(destino + d, destino):
			destino += d
	return {"reaccion": "mueve", "dir": d, "destino": destino}


## 26/12: un hechizo que no lo mueve. Lo que rueda (`choca`: barril, vagoneta) lleva su propio giro y no se toca.
func contacto_sin_efecto() -> void:
	if moviendo or hundido_en_lava or en_sima or has_signal("choca") or not is_instance_valid(_cuerpo) or not _cuerpo.is_inside_tree():
		return
	preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_cuerpo, 0.016)


func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	var r: Dictionary = reaccion_a(rune_data, direccion, hechizo)
	if not r.is_empty():
		empujar(r["dir"] as Vector2i)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return rune_data != null and Materia.sopla(Materia.de(hechizo if hechizo != null else rune_data))


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


## La dirección cardinal dominante (la componente mayor, en X o en Z) de un vector del mundo. ZERO si es nulo.
static func dir_cardinal(v: Vector3) -> Vector2i:
	if Vector2(v.x, v.z).length() < 0.01:
		return Vector2i.ZERO
	if absf(v.x) >= absf(v.z):
		return Vector2i(1 if v.x > 0.0 else -1, 0)
	return Vector2i(0, 1 if v.z > 0.0 else -1)


# ---------------------------------------------------------------------------------------------------------------------
#  Que nunca quede atascado sin remedio
# ---------------------------------------------------------------------------------------------------------------------


## ¿Ya no hay manera de moverlo? Hace falta, en alguna dirección, casilla libre delante Y sitio detrás donde plantarse. Lo temporal (una barrera de tierra) no cuenta como pared.
func _perdido() -> bool:
	if Cuestas.activo and Cuestas.es_rampa(celda):      # 22/12: en una cuesta solo está sujeta: en cuanto se quite el calzo, baja
		return false
	for d in DIRS:
		if _libre_de_obra(celda + d) and _libre_de_obra(celda - d):
			return false
	return true


func _libre_de_obra(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c):
		return false
	if Terreno3D.altura_en(c) >= 1 and not (Cuestas.caidas and Cuestas.escalon(celda, c) <= Cuestas.ESCALON):
		return Terreno3D.altura_en(c) == Terreno3D.altura_en(celda)      # una barrera de tierra pasa: lo que la hace pared es otra cosa
	if Terreno3D.bloqueada(c):
		return false
	return not (_ocupadas.has(c) and _ocupadas[c] != self)


## ¿Está donde tiene que estar? Sobre el hueco de una veta (piedra) o sobre una placa de presencia.
## 22/12 (cuestas y caídas): se ha quedado en un nivel más bajo que el suyo y ella se ha ido: nadie la va a subir. Vuelve a su sitio, como el barril que rodó.
func _abajo_y_lejos() -> bool:
	if not Cuestas.caidas or Cuestas.y_centro(celda) > Cuestas.y_centro(origen) - Choques.H_CAIDA:
		return false
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lz.get("jugador") as Node3D if lz != null else null
	return j != null and Vector2(j.global_position.x - global_position.x, j.global_position.z - global_position.z).length() > 7.0 * Terreno3D.casilla


func _sirviendo() -> bool:
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("plato_peso"):
			if n.has_method("plato_en") and n.call("plato_en", celda) != null:
				return true
	if material == "piedra" and Pulso3D.enlaces.has(celda):
		return true
	var padre: Node = get_parent()
	if padre != null:
		for n in padre.get_children():
			if n is Pulsador3D and (n as Pulsador3D).cubre(celda) and (n as Pulsador3D).modo == "presencia":
				return true
	return false


## Se deshace (polvo o escarcha) y vuelve a formarse en su casilla del mapa, si está libre; si no, lo reintenta.
func _reaparecer() -> void:
	if not _casilla_de_origen_libre():
		_t_perdido = T_PERDIDO - 1.0
		return
	var aqui: Vector3 = global_position
	var viejo: Vector2i = celda
	Terreno3D.liberar_celda(viejo)
	_olvidar(viejo)
	celda = origen
	position = Terreno3D.centro_de(celda, Cuestas.y_centro(celda))
	Terreno3D.bloquear_celda(celda)
	_registrar(celda)
	_t_perdido = 0.0
	if get_parent() is Node3D:
		VfxPuzle3D.polvo(get_parent() as Node3D, aqui + Vector3(0.0, 0.1, 0.0), 0.8)
		VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, 0.1, 0.0), 0.8)
	Sfx.play(self, "derrumbe")
	reaparecio.emit()


## LAVA QUE VUELVE (20/11, Q15): `Lava3D._fundir` llama a esto si la roca enfriada bajo el bloque vuelve a ser lava. El bloque suelta las casillas que tenía (la suya y, si iba en marcha, la de destino; la lava bloquea
## la suya justo después), deja de ser empujable y de pesar (sale de los grupos `peso` y `empujable`: una placa de peso no lo cuenta), se oculta entre vapor y a los `T_HUNDIDO` s reaparece en su casilla del mapa
## (`_volver_del_hundimiento`). Pasa lo mismo con la piedra, la roca y el hielo.
func hundirse_en_lava(en_agua: bool = false) -> void:
	if hundido_en_lava:
		return
	hundido_en_lava = true
	hundimientos += 1
	_t_hundido = 0.0
	var aqui: Vector3 = global_position if is_inside_tree() else position
	var reservadas: Array[Vector2i] = [celda]
	if moviendo and _destino != celda:
		reservadas.append(_destino)
	for c in reservadas:
		Terreno3D.liberar_celda(c)
		_olvidar(c)
	moviendo = false
	acoplado = false
	vel = 0.0
	_con_jugadora = false
	if _sonido != null:
		Sfx3D.parar(_sonido)
		_sonido = null
	celda = origen
	collision_layer = 0
	remove_from_group("peso")
	remove_from_group("empujable")
	visible = false
	if en_agua:
		return                                  # 19/12: el dibujo del hundimiento en el agua lo pone `hundirse_en_agua` (TierraHundida); no es lava
	if is_inside_tree() and get_parent() is Node3D:
		VfxPuzle3D.vapor(get_parent() as Node3D, aqui + Vector3(0.0, 0.3, 0.0), 1.6)
		Sfx.play(self, "congelar")
	se_hundio_en_lava.emit()


## 19/12/2026 (tierra_identidad, lámina 0): el haz de púas empuja una roca o una piedra contra el AGUA: no flota ni hace puente, SE HUNDE (`TierraHundida`) y,
## como con la lava, vuelve a formarse en su casilla del mapa a los `T_HUNDIDO` s. El hielo no se hunde (no lo llama `empujar_fila`).
## 19/12/2026 (tierra_identidad, lámina 3 «Rocas a la sima», aceptada): el haz de púas empuja la roca a una casilla de SIMA: cae dentro y la RELLENA PARA SIEMPRE. La casilla
## pasa a pisable a la cota del borde (`Terreno3D.plataformas_tierra`, sin caducidad: no entra en la lista de losas del lanzador) y la roca se queda encajada con la cara de arriba
## a ras del suelo. Deja de empujarse, de pesar y de volver a su sitio (`en_sima`).
func rellenar_sima(hueco: Vector2i) -> void:
	if en_sima or hundido_en_lava or moviendo:
		return
	en_sima = true
	var cota: float = Terreno3D.y_pies(celda)
	var viejo: Vector2i = celda
	Terreno3D.liberar_celda(viejo)
	_olvidar(viejo)
	celda = hueco
	Terreno3D.plataformas_tierra[hueco] = cota
	rellenos[hueco] = self
	collision_layer = 0
	remove_from_group("peso")
	remove_from_group("empujable")
	var destino: Vector3 = Terreno3D.centro_de(hueco, cota - Terreno3D.casilla * HUNDE_EN_SIMA_K)
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(self, "position", Terreno3D.centro_de(hueco, cota), 0.18)
		tw.tween_property(self, "position", destino, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		if get_parent() is Node3D:
			var padre: Node3D = get_parent() as Node3D
			tw.tween_callback(func() -> void:
				VfxPuzle3D.polvo(padre, Terreno3D.centro_de(hueco, cota) + Vector3(0.0, 0.1, 0.0), 0.9)
				GlifoSueloVfx.anillo_losa(padre, Terreno3D.centro_de(hueco, cota), Terreno3D.casilla))
		Sfx.play(self, "derrumbe")
	else:
		position = destino
	PlayLog.event("roca_rellena_sima", {"celda": [hueco.x, hueco.y], "cota": snappedf(cota, 0.01)})
	rellena_sima.emit(hueco)


func hundirse_en_agua(agua: Vector2i, lz: Lanzador3D = null) -> void:
	if hundido_en_lava or material == "hielo":
		return
	TierraHundida.hundir(lz, agua, Terreno3D.casilla * 0.75, "roca", true, false)      # 20/12 (F6): la roca vuelve a su sitio: no desplaza agua
	hundirse_en_lava(true)


## Termina el hundimiento: reaparece en su casilla del mapa si está libre (si no, lo reintenta cada segundo).
func _volver_del_hundimiento() -> void:
	if not _casilla_de_origen_libre():
		_t_hundido = T_HUNDIDO - 1.0
		return
	hundido_en_lava = false
	celda = origen
	position = Terreno3D.centro_de(celda, Cuestas.y_centro(celda))
	Terreno3D.bloquear_celda(celda)
	_registrar(celda)
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("peso")
	add_to_group("empujable")
	visible = true
	if get_parent() is Node3D:
		VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, 0.1, 0.0), 0.8)
	Sfx.play(self, "derrumbe")
	reaparecio.emit()


func _casilla_de_origen_libre() -> bool:
	return not Terreno3D.bloqueada(origen) and not (_ocupadas.has(origen) and _ocupadas[origen] != self) and not _hay_enemigo(origen) and not _jugadora_en(origen)
