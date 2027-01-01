extends "res://escenas/canouro_circular_vfx.gd"
## 31/12/2026 · LOS ATAQUES ESPECIALES DEL CANOURO EN LA CUEVA DE LA RUTA. Pablo: «integra este combate como el combate del canouro mas actualizado».
## Es el mando de la versión D del lab (CanouroCircularVFX.tscn) sin nada de laboratorio: sin rótulo, sin teclas de prueba, sin telemetría en disco, sin libro ni amanecer
## propios y sin recargar la escena (de la muerte se ocupa canouro_ruta.gd y del final, canouro_desenlace.gd). Lo crea canouro_ruta.gd como hijo de la maqueta.
## Los ataques son los del lab (su daño, duración y efecto no se tocan aquí). La magia lo busca en `Engine.get_meta("can_lab")`: ese nombre no se cambia.
##
## 01/01/2027 · Pablo: «Final con el anillo, ataques que responden y más premio». Solo en la ruta:
##   · M4: cortar un ataque abre 5 s (en la fase 1 además se queda quieto ese rato);
##   · M1: la última llama es SIEMPRE el final: al 10 % de vida no baja más, ruge, apaga el fuego de ella y corre el anillo; prenderlo lo remata;
##   · M3: el ataque se elige por lo que ella está haciendo (`elegir`), no por rondas.
##
## 01/01/2027 · Fase 2, para que responda más:
##   · decide con lo que ella ha hecho desde la decisión anterior (`_olvidar_vuelta`) y, si le pegó de cerca caído, echa el aliento al levantarse;
##   · las vueltas pares no rugen solas; tras cegarlo con una antorcha se va a posar a la más lejana; la caída dura 3,5 s;
##   · la manada cambia de sitio con una copia y acaba en un salto de verdad, con su círculo de aviso; cortada a golpes, abre el premio;
##   · el rugido de la última llama apaga también lo que ella tenga volando o saliendo de la mano.

const Encuentro = preload("res://escenas/canouro_encuentro.gd")
const ToqueIman = preload("res://magia/toque_iman.gd")

## Sucesos que van al registro de la partida (además de los que empiezan por un prefijo de PREFIJOS). Nada de los de cada fotograma: llenarían el registro.
const SUCESOS: Array = ["bloqueo", "bloqueo_golpe", "espalda", "vinculo_cortado", "absorbidos", "anillo_prendido"]
const PREFIJOS: Array = ["inicia_", "fin_", "interrumpe_", "disipa_"]

# M4
const PREMIO_S: float = 5.0                        ## ventana tras cortar un ataque

# M1
const SUELO_LLAMA: float = Encuentro.VIDA * 0.10   ## de aquí no baja hasta que arda el anillo
const RUGIDO_S: float = 1.0                        ## el primer rugido al llegar al suelo
const RUGIDO_CORTO_S: float = 0.35                 ## los siguientes, antes de repetir el anillo
const RESPIRO_S: float = 0.8                       ## del anillo prendido a la muerte
const ARDE_TRAS_MORIR_S: float = 2.6               ## lo que aguanta el anillo ardiendo desde que prende entero
const HAZ_ANILLO_S: float = 0.8                    ## al empezar a correr el anillo, un haz no lo prende
const MIRA_FUEGO_S: float = 0.1                    ## cada cuánto mira si hay fuego de ella bajo la niebla del anillo

# M3
const HECHIZOS_PARA_ESCUDO: int = 2
const SEPARA_HECHIZOS_S: float = 0.35              ## los tics y copias de un mismo hechizo cuentan una vez
const CASILLAS_CERCO: int = 3                      ## casillas de fuego peligroso...
const RADIO_CERCO: float = 2.0                     ## ...a menos de estas casillas de él
const BRASEROS_ROBO: int = 3
const BRASEROS_VINCULOS: int = 2
const LEJOS_SALTO: float = 2.5                     ## casillas
const QUIETA_S: float = 2.0                        ## sin moverse más de...
const QUIETA_RADIO: float = 1.0                    ## ...estas casillas
const CERCA_ALIENTO: float = 6.0
const LEJOS_CARGAS: float = 3.0
const OLVIDO_ANTERIOR_S: float = 8.0               ## sin ataques este rato, se puede repetir el último (como `control` del lab): sin esto la fase 2 hace la manada una vez y se calla

# Fase 2
const CERCA_PEGAR: float = 3.0                     ## casillas: un golpe suyo desde aquí, con él sin velo, se contesta
const FRACCION_ANDANDO: float = 0.6                ## parte de la vuelta en movimiento para «no para»
const VEL_ANDANDO: float = 0.4                     ## casillas/s: por debajo no cuenta como moverse
const CAIDA_S: float = 3.5                         ## la caída por una antorcha
const PUESTOS_HUIDA: int = 3                       ## hasta cuántos puestos busca la antorcha más lejana de ella
const AVISO_MANADA_S: float = 1.6                  ## cuándo sale el círculo del salto de la manada
const SALTO_MANADA_S: float = 2.85                 ## cuándo salta (lo que dura la manada del lab)
const CORTE_MANADA_S: float = 0.4                  ## desde cuándo un golpe la corta
const LEJOS_SITIO: float = 1.5                     ## casillas: a esto de ella, como poco, se cambia por una copia

enum Remate { NADA, RUGE, ANILLO, CARGA, PRENDIDO, HECHO }

var _remate: int = Remate.NADA
var _t_remate: float = 0.0
var _t_mira: float = 0.0
var _rugidos: int = 0
var _marca_carga: int = 0
var _corrio: bool = false

var _recibidos: int = 0
var _vistos: Dictionary = {}                       ## id del Hechizo -> ya contado
var _t_recibido: float = -INF
var _t_haz: float = -INF                           ## último golpe de haz (para no contar varias veces el mismo haz mantenido)
var _fase_contada: int = 1
var _ancla: Vector3 = Vector3.INF
var _t_quieta: float = 0.0
var _t_ultimo_ataque: float = 0.0

# Fase 2: lo que ella ha hecho desde la última decisión
var _mem_pego: bool = false
var _mem_antorcha: bool = false
var _mem_rodo: bool = false
var _t_vuelta: float = 0.0
var _t_andando: float = 0.0
var _vida_antes: float = 0.0
var _sitio_antes: Vector3 = Vector3.INF
var _usadas: Dictionary = {}                       ## antorchas encendidas que ya lo cegaron
var _cegado: bool = false                          ## en la vuelta siguiente huye a la antorcha lejana
var _lejos_orilla: bool = false                    ## ataca sin estar en la orilla (manada cambiada o al levantarse)
var _salto_destino: Vector3 = Vector3.INF          ## adónde va a saltar la manada (INF = aún sin aviso)
var _salto_lanzado: Vector3 = Vector3.INF          ## salto de la manada en el aire, para el registro
var _aviso_manada: AvisoAtaque3D = null


func _ready() -> void:
	# Sin `super`: el del lab monta su rótulo, abre los archivos de telemetría, toca `fin_de_demo` y no se para con la pausa.
	process_mode = Node.PROCESS_MODE_INHERIT
	scene = get_parent()
	g = scene.get_node("CanouroJefe")
	conectar_arena()
	ver = "D"
	level = 3
	premio = PREMIO_S
	g.rugido_automatico = false
	g.exp_caida = CAIDA_S
	configurar_variante()
	Engine.set_meta("can_lab", self)
	add_child(visuals)
	add_child(fx)
	prepare_art()
	smoke_mat = mat(Color(0.10, 0.065, 0.17, 0.86))
	light_mat = mat(Color(0.49, 0.86, 1.0), 1.8)
	amber_mat = mat(Color(1.0, 0.43, 0.09), 2.2)
	hud.visible = false                               # la base escribe en él; suelto, sin padre, sería una fuga
	add_child(hud)


func _exit_tree() -> void:
	finish("salida")
	_soltar_meta()                                    # no vale el de la base: compara `false` con el nodo cuando el meta ya no está


func _input(_e: InputEvent) -> void:
	pass


func key(_k) -> void:
	pass


func _process(dt: float) -> void:
	art_update(dt)


func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if get_tree().paused or ended or not loaded or not is_instance_valid(boss) or boss.muerto:
		return
	if fase != _fase_contada:
		_fase_contada = fase
		_olvidar_hechizos()
		_olvidar_vuelta()
		_quitar_salto_manada()
		_cegado = false
		_lejos_orilla = false
		g.huida = -1
	if fase == 2:
		_recordar(dt)
	if _ancla == Vector3.INF or dist(mid.position, _ancla) > QUIETA_RADIO * u:
		_ancla = mid.position
		_t_quieta = 0.0
	else:
		_t_quieta += dt
	if action != "":
		_t_ultimo_ataque = elapsed
	# El encuentro pone `minimo = 0` al acabar la rotura: desde ahí el suelo es el de la última llama.
	if fase == 3 and _remate != Remate.HECHO and boss.minimo < SUELO_LLAMA:
		boss.minimo = SUELO_LLAMA
	# Se mata aquí y no en `turno`: tras `turno` el encuentro aún pinta al jefe.
	if _remate == Remate.PRENDIDO and _t_remate <= 0.0:
		_matar()


func _reintentar() -> void:
	pass


func _recargar(_variante) -> void:
	pass


func dawn() -> void:
	pass


## Sin pistas en pantalla (decisión vigente).
func msg(_s) -> void:
	pass


func event(tag: String, data: Dictionary = {}) -> void:
	if ended:
		return
	super.event(tag, data)                            # las chispas del rebote y la cuenta `total`; sin archivo abierto la base no escribe nada
	if SUCESOS.has(tag) or PREFIJOS.any(func(p: String) -> bool: return tag.begins_with(p)):
		_anotar(tag, data, action)


## El daño de un especial se mide alrededor de `run`, que es donde pega: el salto hace daño y termina en el mismo fotograma, así que para cuando
## la base ve el cambio de vida (`vida_mid`) `action` ya está vacío y no se sabría qué ataque fue.
func run(dt: float, speed: float) -> void:
	var ataque: String = action
	var antes: float = mid.vida
	super.run(dt, speed)
	if fase == 2 and action == "manada" and _salto_destino == Vector3.INF and age >= AVISO_MANADA_S:
		_avisar_salto_manada()
	if not ended and mid.vida < antes:
		_anotar("dano_especial", {"cantidad": snappedf(antes - mid.vida, 0.1)}, ataque)


func evento_arena(nombre) -> void:
	# Con el anillo ya prendido, ni la mota ni el destello lo cortan.
	if _anillo_en_llamas() and nombre in ["mota", "cegado_exterior"]:
		event(nombre)
		return
	if nombre in ["salto_cegado", "cegado_exterior"]:
		_anotar_ceguera()
	elif nombre in ["furia", "fin", "acecho"]:
		_quitar_salto_manada()
		_salto_lanzado = Vector3.INF
	elif _salto_lanzado != Vector3.INF and nombre in ["golpe_suelo", "caida_fuego"]:
		_anotar("salto_manada", {"destino": coords(_salto_lanzado), "golpea": nombre == "golpe_suelo" and dist(mid.position, boss.position) <= Encuentro.RADIO_CAIDA}, "manada")
		_salto_lanzado = Vector3.INF
	# Cegarlo en mitad de un especial de la fase 2 es cortarlo: el premio entero, no la ceguera corta.
	if nombre == "cegado_exterior" and fase == 2 and action != "" and level > 0:
		event(nombre)
		reward("¡Cegado!", premio)
		return
	super.evento_arena(nombre)


# ---------------------------------------------------------------------------------------------------------------- M4 · cortar un ataque
func reward(label: String, duration: float) -> void:
	if _remate == Remate.ANILLO and action == "circulo":
		_rematar()
		return
	var lejos: bool = fase == 2 and _lejos_orilla
	super.reward(label, duration)
	if lejos:
		# Lejos de la orilla cae al suelo y luego vuelve saltando: cegado echaría a andar por el río.
		g._indice = g._cercana(boss.position)
		g._estado(P.CAIDO, premio)
	if fase == 1:
		# Como cuando lo deslumbra un brasero, pero toda la ventana: si no, sale expuesto y sigue pegando.
		g._cancelar()
		boss.stun_timer = maxf(boss.stun_timer, premio)
		g._como_idle()


# ---------------------------------------------------------------------------------------------------------------- M3 · qué ataque toca
func impact(who, h, d: Vector3) -> bool:
	if loaded and not ended and who == boss and h != null:
		_contar(h)
		if action == "manada" and fase == 2 and age >= CORTE_MANADA_S:
			super.impact(who, h, d)
			reward("¡Manada rota!", premio)
			return false                              # ya sin velo: el golpe que la corta también pega
	return super.impact(who, h, d)


func _contar(h: Object) -> void:
	# El haz mantenido golpea sin parar con hechizos nuevos: mientras no se suelte, es UNO.
	if h is Hechizo and h.haz:
		var sigue: bool = elapsed - _t_haz < SEPARA_HECHIZOS_S
		_t_haz = elapsed
		if sigue:
			return
	var id_h: int = h.get_instance_id()
	if _vistos.has(id_h):
		return
	_vistos[id_h] = true
	if elapsed - _t_recibido >= SEPARA_HECHIZOS_S:
		_recibidos += 1
		_t_recibido = elapsed


func _olvidar_hechizos() -> void:
	_recibidos = 0
	_vistos.clear()
	_t_recibido = -INF


func begin(op: String) -> void:
	_olvidar_hechizos()
	_quitar_salto_manada()
	super.begin(op)
	if op == "manada" and fase == 2:
		_cambiarse_por_una_copia()


func stop(why: String) -> void:
	if action == "":
		return
	if why != "carga_real":
		_quitar_salto_manada()
	super.stop(why)
	g.levantandose = false
	# Lo delató otra luz estando fuera de la orilla: cae donde está, para volver saltando.
	if why == "luz" and fase == 2 and _lejos_orilla:
		g._indice = g._cercana(boss.position)
		g._estado(P.CAIDO, maxf(0.1, float(boss._cv2._t_niebla)))


func trace(a: Vector3, b: Vector3, beam: bool) -> void:
	# Un haz que ya venía sostenido no prende el anillo nada más empezar a correr.
	if beam and action == "circulo" and age < HAZ_ANILLO_S:
		return
	super.trace(a, b, beam)


# ---------------------------------------------------------------------------------------------------------------- fase 2 · al levantarse, la antorcha lejana y la manada
## El encuentro pregunta al acabar una caída, antes de saltar a la orilla.
func al_levantarse() -> bool:
	if fase != 2 or level < 2 or not loaded or ended or action != "" or mid.muerto or not _mem_pego:
		return false
	_olvidar_anterior()
	if not can_do("aliento"):
		return false
	_anotar("elige", {"ataque": "aliento", "motivo": "le_pego_de_cerca"}, "aliento")
	_olvidar_vuelta()
	_lejos_orilla = true
	begin("aliento")
	g.levantandose = true
	return true


## El encuentro avisa antes de elegir rumbo para una vuelta nueva.
func al_empezar_vuelta() -> void:
	_lejos_orilla = false
	if not _cegado or fase != 2:
		return
	_cegado = false
	var mejor: int = -1
	var lejos: float = -1.0
	for i in g.exteriores.size():
		if absi(i - g._indice) > PUESTOS_HUIDA or g.rotas.has(g.exteriores[i]):
			continue
		var d: float = dist(g.exteriores[i].global_position, mid.position)
		if d > lejos:
			lejos = d
			mejor = i
	g.huida = mejor
	_anotar("huye_lejos", {"indice": mejor}, "")


func _anotar_ceguera() -> void:
	_cegado = true
	_mem_antorcha = false
	for r in g.exteriores:
		if r.is_lit:
			_usadas[r] = true


func _recordar(dt: float) -> void:
	var lejos: float = dist(mid.position, boss.position) / u
	if boss.health < _vida_antes - 0.001 and cv.expuesto() and lejos <= CERCA_PEGAR:
		_mem_pego = true
	_vida_antes = boss.health
	for r in g.exteriores:
		if not r.is_lit:
			_usadas.erase(r)
		elif not _usadas.has(r) and not g.rotas.has(r):
			_mem_antorcha = true
	if float(mid.get("_t_roll")) > 0.0:
		_mem_rodo = true
	if _sitio_antes != Vector3.INF:
		_t_vuelta += dt
		if dist(mid.position, _sitio_antes) > VEL_ANDANDO * u * dt:
			_t_andando += dt
	_sitio_antes = mid.position


func _olvidar_vuelta() -> void:
	_mem_pego = false
	_mem_antorcha = false
	_mem_rodo = false
	_t_vuelta = 0.0
	_t_andando = 0.0
	_sitio_antes = Vector3.INF
	_vida_antes = boss.health if is_instance_valid(boss) else 0.0


func _no_para() -> bool:
	return _mem_rodo or (_t_vuelta > 0.0 and _t_andando / _t_vuelta >= FRACCION_ANDANDO)


## El de verdad ocupa el sitio de una copia (al azar) y en el suyo queda una silueta quieta.
func _cambiarse_por_una_copia() -> void:
	if bodies.size() < 2:
		return
	for b in bodies:
		b.n.scale = boss.pj.scale                     # del tamaño del jefe: las del lab miden 1 m y se sabría cuál es el de verdad
	var primero: int = randi() % 2
	for k in 2:
		var b: Dictionary = bodies[(primero + k) % 2]
		var sitio: Vector3 = g._seguro(b.p)
		if dist(sitio, mid.position) < LEJOS_SITIO * u:
			continue
		var antes: Vector3 = boss.position
		_humo(antes)
		_humo(sitio)
		boss.position = sitio
		b.start = antes
		b.p = antes
		b.delay = INF
		b.n.position = antes
		if dist(antes, target) > 0.01:
			b.n.look_at(target, Vector3.UP, true)
		origin = sitio
		face = xz(target - sitio).normalized()
		g._mirar(target)
		_lejos_orilla = true
		return


func _humo(p: Vector3) -> void:
	Encuentro.Impactos.velo(g._m, p + Vector3.UP * Encuentro.Tamano.de_antes(1.0), face, false)
	ripples(p, 1.3 * u, 0.5, true)
	sparks(p + Vector3.UP * 0.5, 14, false)


func _avisar_salto_manada() -> void:
	_salto_destino = g._seguro(mid.position)
	_aviso_manada = AvisoAtaque3D.circulo(g._m, _salto_destino, Encuentro.RADIO_CAIDA, maxf(0.0, SALTO_MANADA_S - age) + Encuentro.VUELO, boss)


func _quitar_salto_manada() -> void:
	if is_instance_valid(_aviso_manada):
		_aviso_manada.cancelar()
	_aviso_manada = null
	_salto_destino = Vector3.INF


## Al acabar la manada (`run` del lab): salta donde marcó el aviso. El salto es el de la emboscada (daño y retirada), sin su cuenta ni su aro.
func cargar_tras_accion() -> void:
	if fase != 2 or _salto_destino == Vector3.INF:
		super.cargar_tras_accion()
		return
	var destino: Vector3 = _salto_destino
	_salto_destino = Vector3.INF
	_aviso_manada = null                              # se borra solo al caer
	_salto_lanzado = destino
	g._indice = g._cercana(destino)
	g._saltar(destino, P.GARRA)


## El anillo lo lleva `turno` (M1), no la rueda de ataques.
func toca_anillo() -> bool:
	return false


func elegir(lista: Array) -> String:
	_olvidar_anterior()
	for par in _motivos():
		var op: String = par[0]
		if lista.has(op) and can_do(op):
			_anotar("elige", {"ataque": op, "motivo": par[1]}, op)
			if fase == 2:
				_olvidar_vuelta()
			return op
	return ""


func _olvidar_anterior() -> void:
	if elapsed - _t_ultimo_ataque > OLVIDO_ANTERIOR_S:
		previous = ""


## Los ataques que tienen motivo ahora, por orden de preferencia: [[ataque, motivo], ...].
func _motivos() -> Array:
	var r: Array = []
	var lejos: float = dist(mid.position, boss.position) / u
	match fase:
		1:
			var fuego: Dictionary = _fuego_peligroso(boss)
			if not fuego.is_empty() and boss._celdas_entre(boss.position, mid.position, fuego):
				r.append(["salto", "fuego_en_medio"])
			var cerca: int = 0
			for celda in fuego:
				if dist(boss.position, Terreno3D.centro_de(celda, boss.position.y)) < RADIO_CERCO * u:
					cerca += 1
			if cerca >= CASILLAS_CERCO:
				r.append(["cerco", "rodeado_de_fuego"])
			if _recibidos >= HECHIZOS_PARA_ESCUDO:
				r.append(["escudo", "le_llueven_hechizos"])
			var luces: int = _braseros(true).size()
			if luces >= BRASEROS_ROBO:
				r.append(["robo", "braseros"])
			if luces >= BRASEROS_VINCULOS:
				r.append(["vinculos", "braseros"])
			if lejos >= LEJOS_SALTO:
				r.append(["salto", "ella_lejos"])
		2:
			if _mem_pego and lejos <= CERCA_ALIENTO:
				r.append(["aliento", "le_pego_de_cerca"])
			if _mem_antorcha or g.exteriores.any(func(a) -> bool: return a.is_lit and not g.rotas.has(a)):
				r.append(["aullido", "antorcha_encendida"])
			if _t_quieta >= QUIETA_S and lejos <= CERCA_ALIENTO:
				r.append(["aliento", "ella_quieta"])
			r.append(["manada", "no_para" if _no_para() else "sin_otro_motivo"])
		3:
			if _recibidos >= HECHIZOS_PARA_ESCUDO:
				r.append(["escudo", "le_llueven_hechizos"])
			if not g._muros().is_empty():
				r.append(["cargas", "muro_vivo"])
			elif lejos >= LEJOS_CARGAS:
				r.append(["cargas", "ella_lejos"])
			r.append(["sombra", "sin_otro_motivo"])
			r.append(["cargas", "sombra_no_puede"])
	return r


# ---------------------------------------------------------------------------------------------------------------- M1 · la última llama
func turno(dt: float) -> bool:
	if not loaded or not started or changing or ended or level == 0:
		return false
	if fase != 3:
		return super.turno(dt)
	match _remate:
		Remate.NADA:
			if boss.health > SUELO_LLAMA + 0.01:
				return super.turno(dt)
			if action != "":
				stop("suelo")
			if not _cortable():
				return false
			_rugir()
			return true
		Remate.RUGE:
			_t_remate -= dt
			_apagar_fuego()                           # tampoco vale lo que aterrice mientras ruge
			boss.moviendo = 0
			g.actuacion.advance(dt)
			if _t_remate <= 0.0:
				_abrir_anillo()
			return true
		Remate.ANILLO:
			if action != "circulo":
				_fallar_anillo()
				return false
			_t_mira -= dt
			if _t_mira <= 0.0:
				_t_mira = MIRA_FUEGO_S
				# Lo que deje en el suelo un haz sostenido espera lo mismo que el propio haz.
				if age >= HAZ_ANILLO_S or mid.lanz._haz_sost.is_empty():
					_prender_con_fuego_del_suelo()
			if _anillo_en_llamas() and cv.expuesto():
				g._velo()
			return super.turno(dt)
		Remate.CARGA:
			if g.paso == P.CORRE:
				_corrio = true
			if not _cortable():
				return false
			if cv.expuesto():
				# Sin velo en el suelo de vida no se le puede hacer nada: en vez de una ventana vacía, el anillo (con una carga por medio).
				if not _corrio:
					g._alejar()
					_marca_carga = g._carga
					return false
			elif not (_corrio and g._carga > _marca_carga):
				return false
			_rugir()
			return true
		Remate.PRENDIDO:
			_t_remate -= dt
			boss.moviendo = 0
			g.actuacion.advance(dt)
			return true
	return true


## ¿Se le puede cortar ahora? No en mitad de un salto, una carga o su golpe contra el muro, ni en la entrada de la fase.
func _cortable() -> bool:
	return not g.paso in [P.DERRAPE, P.CORRE, P.FRENA, P.FIJA_CARGA, P.SALTO, P.FURIA, P.BARRIDO, P.ROTURA, P.RESUELLO, P.FINAL]


func _rugir() -> void:
	var dura: float = RUGIDO_S if _rugidos == 0 else RUGIDO_CORTO_S
	_rugidos += 1
	_remate = Remate.RUGE
	_t_remate = dura
	recuperacion = 0.0
	g._cancelar()
	g._velo()                                         # se cierra la ventana y se le va el aturdimiento
	g._quemado_por_muro = false
	g._segunda = false
	g._estado(P.RESUELLO, dura)
	g.trazado.guia.hide()
	g._mostrar_quemadura()
	_quitar_rastro()
	_apagar_fuego()
	g._oleada()
	pose("Aullido", dura)
	ripples(boss.position, 3.8 * u, 1.0, true)
	sparks(muzzle(), 18, false)
	_anotar("rugido_suelo", {"vez": _rugidos}, "circulo")


func _abrir_anillo() -> void:
	_apagar_fuego()
	_quitar_rastro()
	g._alejar()
	ring_done = false
	_remate = Remate.ANILLO
	_t_mira = 0.0
	begin("circulo")


## Acabó la vuelta (o lo cortó una luz) sin prender: una carga de las de siempre y se repite.
func _fallar_anillo() -> void:
	ring_done = false
	_remate = Remate.CARGA
	_corrio = false
	g._alejar()
	_marca_carga = g._carga


func _anillo_en_llamas() -> bool:
	return _remate == Remate.ANILLO and action == "circulo" and hits.has("anillo")


## Además de la flecha y el haz (`trace`), prende cualquier fuego suyo que toque la niebla: un muro, el suelo ardiendo.
func _prender_con_fuego_del_suelo() -> void:
	var celdas: Dictionary = _fuego_peligroso(boss)
	for i in rastro.size():
		var tr: Dictionary = rastro[i]
		if tr.fuego >= 0 or tr.has("carga"):
			continue
		if celdas.has(Terreno3D.celda_de(tr.p)) or _muro_toca(tr.p):
			prender(i)


func _muro_toca(p: Vector3) -> bool:
	for zona in mid.lanz._zonas_v2:
		if is_instance_valid(zona) and not zona.is_queued_for_deletion() and not zona.ajena and zona.vida > 0.0 and zona.elemento == "fuego" \
				and zona.get_meta("muro_geo", false) and zona.toca_muro(p, 0.38 * u, boss.altura):
			return true
	return false


## Retira el fuego de ella que quede en el suelo, con su llama dibujada.
func _apagar_fuego() -> void:
	var l: Lanzador3D = mid.lanz
	if l == null or not is_instance_valid(l):
		return
	_apagar_lanzados(l)
	var celdas: Dictionary = {}
	var muros: Array = []
	for z in l._zonas_v2.duplicate():
		if is_instance_valid(z) and not z.is_queued_for_deletion() and not z.ajena and Combate3D.ZONAS_QUE_ARDEN.has(String(z.elemento)):
			celdas.merge(z.celdas)
			if z.muro != null:
				muros.append(z.muro.centro)
			z.vida = 0.0
			SonidoPersistencia3D.retirar(z, true)
			z.queue_free()
	for s in l._solideces_v2.duplicate():
		if is_instance_valid(s) and not s.is_queued_for_deletion() and Combate3D.ZONAS_QUE_ARDEN.has(String(s.elemento)):
			celdas.merge(s.celdas)
			SonidoPersistencia3D.retirar(s, true)
			s.queue_free()
	if celdas.is_empty() and muros.is_empty():
		return
	for efecto in l.mundo.get_children():
		if not (efecto is FuegoToy) or efecto.figura == FuegoToy.Figura.HAZ:
			continue
		var p: Vector3 = efecto.global_position
		if celdas.has(Terreno3D.celda_de(p)) or muros.any(func(c: Vector3) -> bool: return dist(p, c) < 0.35):
			efecto.morir()


## El fuego de ella que aún no ha llegado: lo que está saliendo de la mano (se le devuelve lo pagado) y lo que vuela (se deshace sin impacto ni materia).
## El haz se queda: lo para `trace`. Lo ajeno (trampas) no se toca.
func _apagar_lanzados(l: Lanzador3D) -> void:
	if l.conjurando and String(l._conjuro_pago.get("elemento", "")) == "fuego":
		l.cancelar_conjuro(false)
	for n in l.get_children():
		var vivo := n as HechizoVivo
		if vivo == null or vivo.is_queued_for_deletion() or vivo.elemento != "fuego" or vivo.h == null or vivo.h.haz or (vivo.linaje != null and vivo.linaje.ajeno):
			continue
		var imantado: bool = vivo.get_children().any(func(x: Node) -> bool: return x.get_script() == ToqueIman)
		if not (vivo.proyectil and vivo.activo) and not imantado:
			continue
		if vivo.proyectil:
			vivo.terminado.emit("alcance", vivo.p, -vivo.v.normalized(), "")      # el dibujo se encoge y se va, como al agotar su alcance
		vivo.activo = false
		vivo._parar_sonido_vuelo()
		vivo.queue_free()


func _quitar_rastro() -> void:
	for tr in rastro:
		if is_instance_valid(tr.nodo):
			tr.nodo.queue_free()
	rastro.clear()


## El anillo ha prendido entero: la rotura de siempre, un respiro y muere.
func _rematar() -> void:
	event("interrumpe_circulo")
	flash(boss.position)
	stop("interrumpido")
	for tr in rastro:
		tr.t = maxf(tr.t, ARDE_TRAS_MORIR_S)
	_remate = Remate.PRENDIDO
	_t_remate = RESPIRO_S
	g._exponer(RESPIRO_S + 1.0)
	g._estado(P.ATURDIDO, RESPIRO_S + 1.0)
	pose("Rotura", RESPIRO_S)
	# Si ella muere durante el respiro, el anillo ya estaba ganado: caen los dos («mueren a la vez», canouro_ruta.gd). Si no, el encuentro se daría
	# por terminado con él vivo.
	mid.murio.connect(_matar, CONNECT_ONE_SHOT)


func _matar() -> void:
	if _remate != Remate.PRENDIDO or boss.muerto:
		return
	_remate = Remate.HECHO
	boss.minimo = -1.0                                # por debajo de cero: un redondeo no puede dejarlo vivo
	g._exponer(1.0)
	_anotar("remate", {}, "circulo")
	boss.receive_damage(99999.0)


# ---------------------------------------------------------------------------------------------------------------- cierre
func finish(motivo) -> void:
	if ended:
		return
	ended = true
	action = ""
	forced = ""
	_quitar_salto_manada()
	clear_fx()
	# Muerto por el anillo, las brasas se consumen solas (`_physics_process` de la base las sigue caducando).
	_limpiar_sueltos(motivo == "victoria" and (_remate == Remate.PRENDIDO or _remate == Remate.HECHO))
	_soltar_meta()


## Lo que el ataque deja fuera de `visuals`: el rastro que arde, las chispas, las ondas y el hilo de la luz robada.
func _limpiar_sueltos(conservar_rastro: bool = false) -> void:
	var quedan: Array = []
	if conservar_rastro:
		for tr in rastro:
			quedan.append(tr.nodo)
	else:
		rastro.clear()
	wisps.clear()
	lamp_fx = null
	for n in fx.get_children():
		if not quedan.has(n):
			n.queue_free()


func _soltar_meta() -> void:
	if Engine.has_meta("can_lab") and is_same(Engine.get_meta("can_lab"), self):
		Engine.remove_meta("can_lab")


func _anotar(suceso: String, datos: Dictionary, ataque: String) -> void:
	var linea: Dictionary = {"suceso": suceso, "fase": g.fase, "ataque": ataque, "datos": datos}
	if is_instance_valid(boss):
		linea["vida_jefe"] = snappedf(boss.health, 0.1)
	if is_instance_valid(mid):
		linea["vida"] = snappedf(mid.vida, 0.1)
	PlayLog.event("canouro_especial", linea)
