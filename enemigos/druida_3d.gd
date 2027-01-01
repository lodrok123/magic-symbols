class_name Druida3D
extends Chaman3D

## EL DRUIDA GOBLIN, el del veneno (27/12/2026, Pablo: el chamán se parte en dos para que cada uno obligue a la jugadora a hacer algo). El chamán se queda con los rituales
## (`Chaman3D.CHAMAN_APOYO`) y el veneno pasa aquí, con tres comportamientos a la vez:
##   A · «MUÉVETE Y LÁVATE»: flecha de veneno cuando la ve con tiro libre y bola en arco cuando ella lleva ≥ T_QUIETA s casi quieta o no la ve (las reglas de `Chaman3D.decidir_ataque`). La nube de SU
##       bola dura T_NUBE_DRUIDA s y sus pilas de veneno PILA_DRUIDA_S s (el agua y el antídoto las quitan como las demás).
##   B · «LIMPIA EL TERRENO»: donde cae una bola suya (no si la paran la guardia, la piedra o la burbuja) nace una seta venenosa (`Respiradero3D.sembrar`). El fuego la mata, el agua la atasca, y como mucho
##       hay MAX_SETAS vivas por druida. Al morir él se marchitan.
##   C · «RODEA Y ACÉRCATE»: busca un sitio donde algo sólido corte la línea con ella (a DIST_CUB_MIN..DIST_CUB_MAX u), va y desde ahí tira la bola por encima. Si ella lo flanquea, le tira una flecha
##       y se cambia de cobertura (como mucho una vez cada T_MIN_RECOLOCA s). A menos de DIST_HUIR u huye andando. No tiene cuerpo a cuerpo. Sin cobertura que valga, pelea como el chamán de antes (5–7 u).
## Hereda de `Chaman3D` el lanzamiento (flecha, bola, llama del bastón, línea de mira) y anula los rituales. OJO: `is Chaman3D` también es true para él: donde importe, mirar `Druida3D` antes.
## Estados (`c_estado`): vigila · cubriendose · cubierto · expuesto · sin_cobertura · lanzando · huyendo (muerto).
## Se pone desde un mapa con la pieza `druida` de Puzle3D o con `Druida3D.invocar_druida`.

signal seta_sembrada(seta: Respiradero3D)

const VIDA_DRUIDA: float = 30.0
const ORO_DRUIDA: int = 15
const PILA_DRUIDA_S: float = 30.0               ## s que dura cada pila de veneno SUYA (las demás, `Jugador3D.PILA_VENENO_S` = 10)
static var T_NUBE_DRUIDA: float = 6.0           ## s que dura la nube que deja su bola
static var CD_BOLA_DRUIDA: float = 5.0          ## s entre dos bolas
static var MAX_SETAS: int = 3                   ## setas vivas a la vez; la cuarta marchita la más vieja
static var T_MARCHITAR_MUERTE: float = 2.0      ## s que aguantan sus setas cuando él muere
static var DIST_CUB_MIN: float = 4.0            ## u: su cobertura queda al menos a esto de ella...
static var DIST_CUB_MAX: float = 9.0            ## u: ...y como mucho a esto (la bola alcanza 10)
static var T_MIN_RECOLOCA: float = 2.5          ## s mínimos entre dos elecciones de cobertura (la ventana para pegarle)
static var DIST_HUIR: float = 3.0               ## u: con ella más cerca que esto, huye andando
static var HOLGURA_HUIR: float = 0.5            ## u que se aleja de más antes de dejar de huir
static var ALTO_OBSTACULO: float = 2.0          ## u sobre su suelo que el arco de la bola salva al pasar por un muro o un pilar (la pared de cueva mide 1,72)
static var ALTO_ARCO_CUBIERTO_MAX: float = 4.0  ## u: tope de la subida del arco para salvar la cobertura
static var TINTE_DRUIDA: Color = Color(1.0, 1.0, 1.0)             ## tinte general: sin teñir (la piel, las plumas y el bastón se quedan). El verde lo ponen COLOR_GORRO y COLOR_ROPA (27/12/2026)
static var COLOR_GORRO_DRUIDA: Color = Color(0.36, 0.45, 0.16)    ## verde musgo de la lámina (provisional: aún no tiene modelo propio)
static var COLOR_ROPA_DRUIDA: Color = Color(0.40, 0.50, 0.20)     ## verde oliva de la lámina
static var COLOR_BASTON_DRUIDA: Color = Color(0.25, 0.85, 0.15)   ## el orbe del bastón, siempre verde veneno
static var ENERGIA_BASTON_DRUIDA: float = 1.2
static var LLAMA_ORBE_NUEVA: bool = true        ## 27/12/2026: su orbe lleva `LlamaOrbeDruida` mientras lanza; false = la llama de veneno del chamán
const T_BUSCAR: float = 0.5                     ## s entre dos búsquedas de cobertura cuando no encuentra
const LLEGADA_SITIO: float = 0.4
const MAX_RUTAS_PROBADAS: int = 12              ## cuántas casillas candidatas se comprueban con ruta en cada búsqueda

var setas: Array = []                           ## sus setas vivas (Respiradero3D), la más vieja primero
var setas_sembradas: int = 0                    ## cuántas ha sembrado en total (pruebas)
var coberturas: int = 0                         ## veces que ha elegido un sitio cubierto (pruebas)
var sitio: Vector3 = Vector3.INF                ## la cobertura a la que va o en la que está (INF = ninguna)
var _t_desde_sitio: float = 99.0
var _t_buscar: float = 0.0
var _tiro_flanco: bool = false                  ## ya ha tirado su disparo desde que lo vieron en esta cobertura
var _en_sitio: bool = false                     ## llegó a su cobertura (si ahora lo ven, es que lo han flanqueado)


## Crea un druida en `pos` (el modelo del chamán teñido + su combate) y lo cuelga del mundo. Devuelve null si falta el modelo.
static func invocar_druida(p_mundo: Node3D, pos: Vector3, p_jugador: Jugador3D = null, p_lanz: Lanzador3D = null) -> Druida3D:
	var modelo: Pj3D = p_mundo.call("_personaje", [ID], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	var c := Druida3D.new()
	c.name = "Druida_" + str(modelo.get_instance_id())
	c.pj = modelo
	c.mundo = p_mundo
	c.jugador = p_jugador
	c.lanz = p_lanz
	c.position = pos
	c.casa = pos
	c.altura = modelo.alto_modelo() * modelo.scale.y
	p_mundo.add_child(c, true)
	return c


func _ready() -> void:
	super()
	nombre = "Druida goblin"
	vida_max = VIDA_DRUIDA
	health = VIDA_DRUIDA
	oro = ORO_DRUIDA
	tabla_botin = "druida"
	tinte = TINTE_DRUIDA
	_cd_flecha = 0.0
	_aplicar_tinte(tinte)
	_vestir_de_druida()
	_tintar_baston_druida()


## 27/12/2026: gorro y ropa verdes en el shader del cuerpo (MaterialPersonaje3D.druida); el equipo (bastón) no pasa por aquí.
func _vestir_de_druida() -> void:
	if pj == null or not is_instance_valid(pj):
		return
	var pares: Variant = pj.get("_juguete")
	if not (pares is Array):
		return
	for par in (pares as Array):
		var m: ShaderMaterial = par[1] as ShaderMaterial
		if m != null:
			m.set_shader_parameter("druida", true)
			m.set_shader_parameter("druida_gorro", COLOR_GORRO_DRUIDA)
			m.set_shader_parameter("druida_ropa", COLOR_ROPA_DRUIDA)


func _tintar_baston_druida() -> void:
	if pj != null and is_instance_valid(pj):
		pj.teñir_baston(COLOR_BASTON_DRUIDA, ENERGIA_BASTON_DRUIDA)


## =====================================================================================================
##  Sin rituales
## =====================================================================================================

func _apoya() -> bool:
	return false


func decidir_accion() -> String:
	return "atacar"


func _empezar_ritual() -> void:
	pass


## =====================================================================================================
##  IA
## =====================================================================================================

func _ia(delta: float) -> void:
	_t_estado += delta
	_cd_bola = maxf(0.0, _cd_bola - delta)
	_cd_flecha = maxf(0.0, _cd_flecha - delta)
	_t_desde_sitio += delta
	_t_buscar -= delta
	_seguir_quietud(delta)
	_paso_empuje(delta, false)
	if _fase_empuje != FASE_NINGUNA or stun_timer > 0.0 or congelado > 0.0 or interrupcion > 0.0:
		if stun_timer > 0.0:
			stun_timer -= delta
		elif interrupcion > 0.0 and _fase_empuje == FASE_NINGUNA and congelado <= 0.0:
			interrupcion -= delta
		_interrumpir_todo()
		moviendo = 0
		return
	if quieto or jugador == null or not is_instance_valid(jugador) or jugador.muerto:
		objetivo = null
		moviendo = 0
		return
	if c_estado == "lanzando":
		_ia_lanzando(delta)
		return
	_decidir(delta)


func _decidir(delta: float) -> void:
	var d: Vector3 = _plano(jugador.position - position)
	var dist: float = d.length()
	var ve: bool = _ve(DIST_VER)
	var recien_vista: bool = false
	if ve:
		if objetivo == null:
			recien_vista = true
			flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
			Sfx3D.play(self, snd_alerta)
		objetivo = jugador
		vista_perdida = 0.0
	elif objetivo != null:
		# A propósito NO la olvida por tener un muro en medio (se esconde él): solo si además se ha ido lejos.
		vista_perdida = vista_perdida + delta if dist > DIST_VER else 0.0
		if vista_perdida > TIEMPO_PERDER:
			objetivo = null
	if objetivo == null:
		moviendo = 0
		sitio = Vector3.INF
		c_estado = "vigila"
		return
	if d.length() > 0.05:
		mirada = d.normalized()
	var tiro: bool = ve and not (combate_tactico and lanz != null and lanz.muro_entre(position, jugador.position))
	# 1) la tiene encima: huye andando, sin atacar
	if dist < DIST_HUIR or (c_estado == "huyendo" and dist < DIST_HUIR + HOLGURA_HUIR):
		c_estado = "huyendo"
		sitio = Vector3.INF
		_v_avance = v_base("walk")
		moviendo = 1 if _huir_de_ella(_v_avance * delta) else 0
		return
	if c_estado == "huyendo":
		c_estado = "vigila"
	# 2) al verla por primera vez, le tira antes de ir a cubrirse
	if recien_vista and tiro and _tirar(dist, true):
		return
	# 3) la cobertura
	if sitio != Vector3.INF:
		var falta: float = _plano(sitio - position).length()
		var cubierto: bool = _cubierto_en(position)
		if _en_sitio or (falta <= LLEGADA_SITIO and (cubierto or falta <= 0.08)):
			_en_sitio = true
			if cubierto and dist <= ALCANCE_BOLA:
				c_estado = "cubierto"
				moviendo = 0
				_tiro_flanco = false
				if _cd_bola <= 0.0 and _puede_lobear():
					_empezar_lanzar("bola")
				return
			# flanqueado (la ve) o ya no le llega desde aquí
			if tiro and not _tiro_flanco and _tirar(dist, true):
				_tiro_flanco = true
				return
			if _t_desde_sitio < T_MIN_RECOLOCA:
				c_estado = "expuesto"
				moviendo = 0
				return
			sitio = Vector3.INF
			_t_buscar = 0.0
		elif _t_desde_sitio >= T_MIN_RECOLOCA and (not _cubierto_en(sitio) or _t_desde_sitio > T_IR_MAX):
			sitio = Vector3.INF
			_t_buscar = 0.0
	if sitio == Vector3.INF and _t_buscar <= 0.0:
		_t_buscar = T_BUSCAR
		sitio = _buscar_cobertura()
		_en_sitio = false
		if sitio != Vector3.INF:
			_t_desde_sitio = 0.0
			_tiro_flanco = false
			coberturas += 1
	if sitio != Vector3.INF:
		c_estado = "cubriendose"
		moviendo = 1
		_v_avance = v_base("run")
		var hacia: Vector3 = _dir_hacia(sitio, delta)
		if hacia.length() > 0.01:
			mirada = hacia.normalized()
			pj.mirar(mirada, 0.1)
		if not _mover_paso(hacia * minf(_v_avance * delta, _plano(sitio - position).length()), false, true):
			moviendo = 0
		return
	# 4) no hay cobertura que valga: como el chamán de antes (mantiene DIST_MIN..DIST_MAX y dispara)
	c_estado = "sin_cobertura"
	moviendo = 0
	if dist < DIST_MIN:
		_v_avance = v_base("run")
		moviendo = 1 if _huir_de_ella(_v_avance * delta) else 0
	elif dist > DIST_MAX:
		moviendo = 1
		_v_avance = v_base("walk")
		_mover_paso(_dir_hacia(jugador.position, delta) * _v_avance * delta, false, true)
	_tirar(dist, tiro)


## Tira lo que toque según `Chaman3D.decidir_ataque`; false si aún no hay nada listo.
func _tirar(dist: float, tiro: bool) -> bool:
	var ataque: String = decidir_ataque(dist, tiro)
	if ataque == "" or (ataque == "bola" and not tiro and not _puede_lobear()):
		return false
	_empezar_lanzar(ataque)
	return true


## Por encima de un muro sí lobea; cegado, a oscuras o con vapor por medio, no sabe dónde está.
func _puede_lobear() -> bool:
	return motivo_no_ve == "" or motivo_no_ve == "pared" or motivo_no_ve == "lejos"


func _empezar_lanzar(tipo: String = "bola") -> void:
	super(tipo)
	if tipo != "flecha":
		_cd_bola = CD_BOLA_DRUIDA


func _terminar_lanzar() -> void:
	super()
	_tintar_baston_druida()


## =====================================================================================================
##  Cobertura
## =====================================================================================================

## ¿Está escondido ahora? (algo sólido corta la línea recta entre él y la jugadora, también con el ancho de su cuerpo)
func esta_cubierto() -> bool:
	return jugador != null and is_instance_valid(jugador) and _cubierto_en(position)


func _cubierto_en(p: Vector3) -> bool:
	var j: Vector3 = jugador.position
	var recta: Vector3 = _plano(j - p)
	if recta.length() < 0.05:
		return false
	var lado: Vector3 = Vector3(-recta.z, 0.0, recta.x).normalized() * RADIO_CAPSULA
	for o in [Vector3.ZERO, lado, -lado]:
		if Terreno3D.linea_libre(p + o, j):
			return false
	return true


## El sitio cubierto a DIST_CUB_MIN..DIST_CUB_MAX u de ella al que menos hay que andar (sin pasar pegado a ella); INF si no hay ninguno.
func _buscar_cobertura() -> Vector3:
	var c_yo: Vector2i = Terreno3D.celda_de(position)
	var c_j: Vector2i = Terreno3D.celda_de(jugador.position)
	var nivel: int = Terreno3D.altura_en(c_yo)
	var r: int = int(ceil(DIST_CUB_MAX / Terreno3D.casilla)) + 1
	var candidatas: Array = []          ## [distancia en línea recta desde él, punto, casilla]
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c: Vector2i = c_j + Vector2i(dx, dy)
			if not Terreno3D.pisable(c, nivel, false, nivel, false):
				continue
			for o in [Vector2.ZERO, Vector2(0.25, 0.0), Vector2(-0.25, 0.0), Vector2(0.0, 0.25), Vector2(0.0, -0.25)]:
				var p: Vector3 = Terreno3D.centro_de(c, position.y) + Vector3(o.x, 0.0, o.y) * Terreno3D.casilla
				var dj: float = _plano(p - jugador.position).length()
				if dj < DIST_CUB_MIN or dj > DIST_CUB_MAX or not _cubierto_en(p):
					continue
				candidatas.append([_plano(p - position).length(), p, c])
	candidatas.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var mejor: Vector3 = Vector3.INF
	var mejor_coste: float = INF
	var probadas: Dictionary = {}       ## casilla -> coste de llegar
	for cand in candidatas:
		var recta: float = float(cand[0])
		if recta >= mejor_coste:
			break
		var c: Vector2i = cand[2]
		if not probadas.has(c):
			if probadas.size() >= MAX_RUTAS_PROBADAS:
				break
			probadas[c] = _coste_camino(c_yo, c, cand[1] as Vector3)
		var coste: float = maxf(float(probadas[c]), recta)
		if coste < mejor_coste:
			mejor_coste = coste
			mejor = cand[1]
	return mejor


## u de camino hasta la casilla `c` (INF si no se llega). Pasar a menos de DIST_HUIR de ella sale caro.
func _coste_camino(desde: Vector2i, c: Vector2i, p: Vector3) -> float:
	if c == desde:
		return _plano(p - position).length()
	var ruta: Array[Vector2i] = Caminos3D.camino(desde, c, _obstaculos_ruta(p))
	if ruta.is_empty() or ruta[ruta.size() - 1] != c:
		return INF
	var coste: float = float(ruta.size() - 1) * Terreno3D.casilla
	for i in range(1, ruta.size()):
		var q: Vector3 = Terreno3D.centro_de(ruta[i], position.y)
		if _plano(q - jugador.position).length() < DIST_HUIR:
			coste += 20.0
			break
	return coste


## =====================================================================================================
##  La bola y las setas
## =====================================================================================================

func _soltar_bola() -> void:
	super()
	var b: BolaVeneno3D = ultima_bola
	b.t_nube = T_NUBE_DRUIDA
	b.pila_s = PILA_DRUIDA_S
	b.alto_arco = alto_del_arco(b.origen, b.destino)
	b.cayo.connect(_sembrar)
	b.vestir_druida()                            # 27/12: aviso de tres anillos e impacto de veneno


func _duracion_pila() -> float:
	return PILA_DRUIDA_S


## =====================================================================================================
##  Aspecto (27/12/2026): clips, llama del orbe y dardo. No cambia ninguna regla.
## =====================================================================================================

func _rol_propio() -> String:
	if c_estado == "huyendo" and moviendo > 0:
		return "retirada"
	if c_estado == "cubriendose" and moviendo > 0:
		return "correr_agachado"
	if c_estado == "cubierto" and _cd_bola <= AnimacionesChamanDruida.INSTANTE_ASOMAR / maxf(ritmo(), 0.1) and _puede_lobear():
		return "asomar"
	return ""


## La bola: `lanzar_alto`, suelta en su instante. La flecha: `disparar`, frenado para soltar CUANDO SIEMPRE (la línea de mira dura lo mismo).
func _lanzamiento(tipo: String) -> Dictionary:
	if tipo == "flecha":
		if pj.duracion("disparar") <= 0.0:
			return super(tipo)
		var suelta: float = AnimacionesChaman.INSTANTE_LANZAR
		var dur: float = AnimacionesChaman.DUR_LANZAR
		var vel: float = AnimacionesChamanDruida.INSTANTE_DISPARAR / suelta
		var tras: float = (AnimacionesChamanDruida.DUR_DISPARAR - AnimacionesChamanDruida.INSTANTE_DISPARAR) / (dur - suelta) / vel
		return {"clip": "disparar", "suelta": suelta, "dur": dur, "vel": vel, "tras": tras}
	if pj.duracion("lanzar_alto") <= 0.0:
		return super(tipo)
	return {"clip": "lanzar_alto", "suelta": AnimacionesChamanDruida.INSTANTE_LANZAR_ALTO, "dur": AnimacionesChamanDruida.DUR_LANZAR_ALTO, "vel": 1.0, "tras": 1.0}


func _encender_llama_baston() -> void:
	if not LLAMA_ORBE_NUEVA:
		super()                                  # la llama de veneno del chamán
		return
	_apagar_llama_baston()
	if not LLAMA_VENENO or mundo == null:
		return
	llama_baston = LlamaOrbeDruida.crear(mundo)
	_seguir_llama_baston()


## La flecha de siempre sigue volando (daño, velocidad, guardia, rebotes), pero lo que se ve es un dardo de veneno colgado de ella.
func _vestir_flecha(flecha: Node3D, _origen: Vector3) -> void:
	for n in flecha.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = false
	var estela: Node3D = flecha.get_node_or_null("Estela") as Node3D
	if estela != null:
		estela.visible = false
	DardoVeneno.crear(flecha)


func _despedir_flecha(flecha: Node3D, parada: bool, destino: Vector3) -> void:
	var dardo: DardoVeneno = flecha.get_node_or_null("DardoVeneno") as DardoVeneno
	if dardo == null or mundo == null:
		return
	dardo.reparent(mundo)
	if parada or jugador == null or not is_instance_valid(jugador):
		dardo.apagar()
	else:
		dardo.impactar(Vector3(destino.x, jugador.position.y, destino.z))


## La altura del arco de `origen` a `destino` para pasar por encima de lo sólido que haya en medio (la de la bola de siempre si no hay nada).
func alto_del_arco(origen: Vector3, destino: Vector3) -> float:
	var h: float = minf(BolaVeneno3D.ALTURA_ARCO * origen.distance_to(destino), BolaVeneno3D.ALTURA_ARCO_MAX)
	var c0: Vector2i = Terreno3D.celda_de(origen)
	var nivel: int = Terreno3D.altura_en(c0)
	var tope_y: float = Terreno3D.y_pies(c0) + ALTO_OBSTACULO
	for i in range(1, 40):
		var k: float = float(i) / 40.0
		var p: Vector3 = origen.lerp(destino, k)
		var c: Vector2i = Terreno3D.celda_de(p)
		if c == c0:
			continue
		if not ((Terreno3D.bloqueada(c) and Terreno3D.letra_de(c) != "~") or Terreno3D.altura_en(c) > nivel):
			continue
		if tope_y > p.y:
			h = maxf(h, (tope_y - p.y) / (4.0 * k * (1.0 - k)))
	return minf(h, ALTO_ARCO_CUBIERTO_MAX)


## Siembra una seta donde ha caído una bola suya, si la casilla se pisa y no hay otra a menos de una casilla.
func _sembrar(donde: Vector3) -> void:
	if muerto or not is_inside_tree() or mundo == null:
		return
	var c: Vector2i = Terreno3D.celda_de(donde)
	var nivel: int = Terreno3D.altura_en(c)
	if not Terreno3D.pisable(c, nivel, false, nivel, false):
		return
	for n in get_tree().get_nodes_in_group("respiradero"):
		var otra: Respiradero3D = n as Respiradero3D
		if otra != null and Vector2(otra.position.x - donde.x, otra.position.z - donde.z).length() < Terreno3D.casilla:
			return
	_limpiar_setas()
	while setas.size() >= maxi(MAX_SETAS, 1):
		(setas.pop_front() as Respiradero3D).marchitar()
	var cont: Variant = mundo.get("_props")
	var padre: Node = cont as Node if cont is Node else mundo
	var seta: Respiradero3D = Respiradero3D.sembrar(padre, Vector3(donde.x, Terreno3D.y_pies(c), donde.z), mundo)
	setas.append(seta)
	setas_sembradas += 1
	PlayLog.event("druida_seta", {"celda": [c.x, c.y]})
	seta_sembrada.emit(seta)


func _limpiar_setas() -> void:
	setas = setas.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not (s as Respiradero3D).marchita)


func _marchitar_setas(retraso: float) -> void:
	_limpiar_setas()
	for s in setas:
		(s as Respiradero3D).marchitar(retraso)


func _morir(ahogado: bool = false) -> void:
	if muerto:
		return
	super(ahogado)
	_marchitar_setas(T_MARCHITAR_MUERTE)


## Reinicio del encuentro (G1): sus setas se van con él, sin esperar.
func retirar() -> void:
	_marchitar_setas(0.0)
	super()
