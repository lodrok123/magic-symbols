class_name ArqueroTactica
extends RefCounted
## 27/12/2026 · LA TÁCTICA DEL GOBLIN ARQUERO que se mueve (A1, A2 y A3). El arquero se quedaba clavado disparando como una torreta, retrocedía en línea recta hasta la pared y disparaba
## siempre a donde ella ESTABA (andando en línea recta se le escapaba casi todo).
## Lo crea `Combate3D._ready` para todo goblin arquero (`ArqueroTactica.nuevo`); el de puesto (`fijo`) se descarta en cada llamada, porque `fijo` se pone después de crearlo. Se consulta en
## `_physics_process` (`tick`), `_ia` (`continuar` mientras brinca), `_ia_arquero` (`retroceder`), `_soltar_flecha` (`tras_flecha`), `_apunte_vivo` y `_avisar_ataque` (`apunte`,
## `punto_suelo`), `_cancelar_ataque` (`cancelar`) y `_animar` (`animar`).
## Interruptores ENCENDIDOS de serie desde el 30/12/2026 (Pablo: «Sí enciéndela») y mirados en cada llamada: se pueden apagar y encender con el nivel ya cargado.
##
##  A1 RECOLOCA: tras soltar la flecha brinca de lado a otro punto con línea de tiro (misma distancia a ella), alternando el lado.
##  A2 HUIDA: al retroceder elige un DESTINO (lejos, con línea de tiro, con un guerrero por delante, sin meterse en un rincón) en vez de andar en línea recta.
##     ESCAPE: con ella encima, un brinco largo hacia el mejor de esos sitios.
##  A3 ADELANTO: solo si ella lleva un rato andando en línea recta, apunta por delante. El círculo y la línea de mira enseñan ese punto: lo que se ve es lo que pega.

## ---- Valores de diseño (Pablo los ajusta aquí) ----
static var RECOLOCA: bool = true                ## A1. 30/12/2026: encendido de serie
static var HUIDA: bool = true                   ## A2. 30/12/2026: encendido de serie
static var ESCAPE: bool = true                  ## A2, el brinco de escape. 30/12/2026: encendido de serie
static var ADELANTO: bool = true                ## A3. 30/12/2026: encendido de serie

static var RECOLOCA_CADA: int = 1               ## flechas entre un brinco lateral y otro
static var BRINCO_DIST: float = 1.4             ## u del brinco lateral
static var BRINCO_T: float = 0.3                ## s en el aire
static var BRINCO_ALTO: float = 0.35            ## u de altura del arco
static var BRINCO_POSA: float = 0.15            ## s de recuperación al caer

static var HUIDA_RADIOS: Array = [2.5, 4.0]     ## u: anillos donde busca sitio
static var HUIDA_DIRECCIONES: int = 12          ## direcciones por anillo
static var HUIDA_ANGULO_MIN: float = 70.0       ## grados: un rumbo que forme menos que esto con el rumbo hacia ella no vale
static var HUIDA_REPIENSA: float = 0.5          ## s entre una elección de destino y otra (o al llegar o atascarse)
static var HUIDA_DE_ESPALDAS: float = 60.0      ## grados desde «hacia atrás»: dentro de esto anda mirándola; fuera, mira hacia donde va
static var HUIDA_LEJOS_MAX: float = 5.0         ## u: más lejos de ella ya no suma
static var PESO_LEJOS: float = 1.0              ## puntos por u de distancia a ella
static var PESO_LINEA: float = 1.5              ## puntos si desde el sitio tiene línea de tiro
static var PESO_ESCOLTA: float = 2.0            ## puntos si queda un guerrero aliado entre ella y el sitio
static var PESO_RINCON: float = 2.0             ## puntos que resta un sitio totalmente encajonado (en proporción a sus lados cerrados)
static var ESCOLTA_ANCHO: float = 1.2           ## u: cuánto puede apartarse el guerrero de la línea ella-sitio y seguir contando

static var ESCAPE_DIST: float = 1.5             ## u: con ella más cerca que esto, brinca
static var ESCAPE_CD: float = 6.0               ## s entre un brinco de escape y otro
static var ESCAPE_LARGO: float = 2.4            ## u del brinco de escape
static var ESCAPE_T: float = 0.35               ## s en el aire
static var ESCAPE_ANGULO_MIN: float = 60.0      ## grados: si no hay sitio a HUIDA_ANGULO_MIN, se permite acercarse hasta aquí (salir de un rincón)

static var ADELANTO_V_MIN: float = 0.8          ## u/s: por debajo se la da por parada
static var ADELANTO_GIRO: float = 25.0          ## grados de cambio de rumbo que rompen la línea recta
static var ADELANTO_T: float = 0.6              ## s en línea recta antes de adelantar el tiro
static var ADELANTO_MAX: float = 2.5            ## u de adelanto como mucho
## s antes de soltar en que la línea se FIJA cuando el tiro va adelantado. Más que AvisoAtaque3D.T_FIJADO (0,4): con 0,4 y a corta distancia, andando recorre en lo que queda menos que el radio
## de la flecha (0,75 u), y pararse al fijarse la línea no la libraba.
static var ADELANTO_FIJADO: float = 0.55

const VENTANA_VEL: float = 0.2                  ## s sobre los que se mide la velocidad de la jugadora
const V_TELETRANSPORTE: float = 15.0            ## u/s: más que esto es un teletransporte (reaparición)
const PASO_SUELO: float = 0.2                   ## u: paso con que se comprueba que un tramo es andable (que un muro no se salte)
const SQUASH_VUELO: Vector3 = Vector3(0.9, 1.14, 0.9)
const SQUASH_CAIDA: Vector3 = Vector3(1.16, 0.84, 1.16)

enum Fase { LIBRE, BRINCO, POSA }

var fase: Fase = Fase.LIBRE
var cd: float = 0.0                             ## s de enfriamiento del brinco de escape
var brincos: int = 0                            ## brincos laterales empezados (pruebas)
var escapes: int = 0                            ## brincos de escape empezados (pruebas)
var cortados: int = 0                           ## brincos cortados por un golpe (pruebas)
var replanes: int = 0                           ## destinos de huida elegidos (pruebas)
var adelantadas: int = 0                        ## flechas soltadas con adelanto (pruebas)
var destino: Vector3 = Vector3.ZERO             ## adonde va el brinco
var meta: Vector3 = Vector3.INF                 ## destino de la huida (INF = ninguno)
var adelanto: Vector3 = Vector3.ZERO            ## u que va por delante de ella el último apunte

var _c: Combate3D = null
var _t: float = 0.0
var _origen: Vector3 = Vector3.ZERO
var _t_vuelo: float = 0.3
var _lado: float = -1.0                         ## lado del último brinco (el primero sale al otro)
var _flechas: int = 0
var _t_plan: float = 0.0
var _muestras: Array = []                       ## [t acumulado, posición de la jugadora] de los últimos VENTANA_VEL s
var _t_muestras: float = 0.0
var _vel: Vector3 = Vector3.ZERO                ## velocidad de la jugadora (u/s)
var _rumbo: Vector3 = Vector3.ZERO              ## rumbo con que empezó la línea recta
var _t_recta: float = 0.0


## Crea la táctica de `c` si es un goblin arquero (con los interruptores encendidos o no); null en otro caso.
static func nuevo(c: Combate3D) -> ArqueroTactica:
	if c == null or not c.arquero or c.get_script() != Combate3D:
		return null
	var s := ArqueroTactica.new()
	s._c = c
	return s


func activo() -> bool:
	return fase != Fase.LIBRE


## Cada fotograma (desde `Combate3D._physics_process`): el enfriamiento y cómo se está moviendo ella.
func tick(delta: float) -> void:
	cd = maxf(0.0, cd - delta)
	var j: Jugador3D = _c.jugador
	if not ADELANTO or _c.fijo or j == null or not is_instance_valid(j) or j.muerto:
		_olvidar_marcha()
		return
	_medir_marcha(delta, j.position)


func _olvidar_marcha() -> void:
	_muestras.clear()
	_vel = Vector3.ZERO
	_t_recta = 0.0


func _medir_marcha(delta: float, p: Vector3) -> void:
	if not _muestras.is_empty() and _plano(p, _muestras[-1][1] as Vector3) > V_TELETRANSPORTE * maxf(delta, 1.0 / 30.0):
		_olvidar_marcha()
	_t_muestras += delta
	_muestras.append([_t_muestras, p])
	while _muestras.size() > 2 and _t_muestras - float(_muestras[1][0]) >= VENTANA_VEL:
		_muestras.pop_front()
	var dt: float = _t_muestras - float(_muestras[0][0])
	if dt < VENTANA_VEL * 0.5:
		return
	_vel = (p - (_muestras[0][1] as Vector3)) / dt
	_vel.y = 0.0
	if _vel.length() < ADELANTO_V_MIN:
		_t_recta = 0.0
		_rumbo = Vector3.ZERO
	elif _rumbo == Vector3.ZERO or _rumbo.angle_to(_vel) > deg_to_rad(ADELANTO_GIRO):
		_rumbo = _vel.normalized()
		_t_recta = 0.0
	else:
		_t_recta += delta


# ---------------------------------------------------------------------------------------------------------------------
#  A3 · Adelanto
# ---------------------------------------------------------------------------------------------------------------------

## ¿Tiene que seguir el círculo de aviso a `punto_suelo` en vez de a ella?
func apunta_por_delante() -> bool:
	return ADELANTO and not _c.fijo


## Adonde apuntar: `recto` (donde está, a la altura del pecho) o, si lleva un rato en línea recta, donde estará cuando llegue la flecha. También ajusta cuándo se fija la línea.
func apunte(recto: Vector3) -> Vector3:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if not apunta_por_delante():
		adelanto = Vector3.ZERO
		return recto                                 # apagado (o de puesto): ni toca la línea de mira
	adelanto = _calcular_adelanto(j)
	if c._linea != null and is_instance_valid(c._linea) and not c._linea.fijada:
		var fijado: float = ADELANTO_FIJADO if adelanto != Vector3.ZERO else AvisoAtaque3D.T_FIJADO
		c._linea.fijado_s = minf(fijado, c._linea.t_impacto * 0.7)
	return recto + adelanto


## El punto del suelo donde va el círculo de aviso mientras tensa.
func punto_suelo() -> Vector3:
	var j: Jugador3D = _c.jugador
	if j == null or not is_instance_valid(j):
		return _c._apunte_fijado
	return j.position + (_calcular_adelanto(j) if apunta_por_delante() else Vector3.ZERO)


func _calcular_adelanto(j: Jugador3D) -> Vector3:
	var c: Combate3D = _c
	if not apunta_por_delante() or _t_recta < ADELANTO_T or j == null or not is_instance_valid(j):
		return Vector3.ZERO
	var falta: float = _hasta_soltar()
	var origen: Vector3 = c._origen_flecha()
	var pecho: Vector3 = j.position + Vector3(0.0, 0.8, 0.0)
	# lo que falta para soltar más el vuelo (dos pasadas: la distancia cambia al adelantar)
	var t: float = falta + maxf(origen.distance_to(pecho) / Combate3D.VEL_FLECHA, 0.1)
	t = falta + maxf(origen.distance_to(pecho + _vel * t) / Combate3D.VEL_FLECHA, 0.1)
	var d: Vector3 = (_vel * t).limit_length(ADELANTO_MAX)
	var p: Vector3 = j.position + d
	if not Terreno3D.linea_libre(c.position, p) or (c.lanz != null and c.lanz.muro_entre(c.position, p)) or not _suelo_de_ella(j.position, p):
		return Vector3.ZERO
	return d


## s que faltan para que salga la flecha que está tensando (o la que va a empezar a tensar).
func _hasta_soltar() -> float:
	var c: Combate3D = _c
	var momento: float = c.pj.momento_golpe("attack")
	if c._ataque > 0.0 and c._golpe_pendiente:
		var cola: float = c.pj.duracion("attack") * (1.0 - momento) / (maxf(c._ataque_vel, 0.01) * maxf(c.ritmo(), 0.01))
		return maxf(c._ataque - cola, 0.0)
	return maxf(Combate3D.PREPARAR_FLECHA - c._carga, 0.0) + c._t_hasta_golpe(Combate3D.VEL_ANIM_ARQUERO, momento, c._soltar_flecha)


## ¿Puede ELLA ir de `a` a `b` en línea recta por su nivel?
func _suelo_de_ella(a: Vector3, b: Vector3) -> bool:
	var n: int = maxi(1, ceili(_plano(a, b) / PASO_SUELO))
	var inicio: Vector2i = Terreno3D.celda_de(a)
	var nivel: int = Terreno3D.altura_en(inicio)
	for i in range(1, n + 1):
		var p: Vector3 = a.lerp(b, float(i) / n)
		var celda: Vector2i = Terreno3D.celda_de(p)
		if celda == inicio:
			continue
		var parcial: bool = Terreno3D.es_parcial(celda)
		if not Terreno3D.pisable(celda, nivel, false, nivel, false, parcial) or (parcial and Terreno3D.choca_huella(celda, p)):
			return false
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Terreno para él
# ---------------------------------------------------------------------------------------------------------------------

## ¿Puede ir de donde está a `b` en línea recta, por pasos (sin atravesar muros, caer al agua o a una sima ni pisar suelo peligroso)?
func _tramo_andable(b: Vector3) -> bool:
	var c: Combate3D = _c
	var a: Vector3 = c.position
	var n: int = maxi(1, ceili(_plano(a, b) / PASO_SUELO))
	var antes: Vector3 = a
	for i in range(1, n + 1):
		var p: Vector3 = a.lerp(b, float(i) / n)
		p.y = antes.y
		if not c._puede_estar_desde(antes, p) or c._peligro_suelo(Terreno3D.celda_de(p)):
			return false
		var celda: Vector2i = Terreno3D.celda_de(p)
		if celda != Terreno3D.celda_de(antes):
			p.y = Terreno3D.y_pies(celda)                # ha cambiado de casilla: su altura es la de la nueva
		antes = p
	return true


func _linea_de_tiro(desde: Vector3, hasta: Vector3) -> bool:
	return Terreno3D.linea_libre(desde, hasta) and not (_c.lanz != null and _c.lanz.muro_entre(desde, hasta))


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---------------------------------------------------------------------------------------------------------------------
#  A1 · El brinco lateral
# ---------------------------------------------------------------------------------------------------------------------

## Acaba de salir la flecha (desde `_soltar_flecha`).
func tras_flecha() -> void:
	var c: Combate3D = _c
	if adelanto != Vector3.ZERO and ADELANTO:
		adelantadas += 1
		PlayLog.event("arquero_adelanto", {"u": snappedf(adelanto.length(), 0.01)})
	if not RECOLOCA or c.fijo or fase != Fase.LIBRE:
		return
	_flechas += 1
	if _flechas < RECOLOCA_CADA:
		return
	var sitio: Vector3 = _sitio_lateral()
	if sitio == Vector3.INF:
		return
	_flechas = 0
	brincos += 1
	# Se corta la cola del clip (0,15 s de «ya he soltado», unos 0,12 s al ritmo del goblin): el brinco es la recogida del disparo.
	c._ataque = 0.0
	c._t_anim = 0.0
	_empezar(sitio, BRINCO_T, "lado")


## El punto del brinco lateral (misma distancia a ella), alternando el lado; INF si ninguno de los dos vale.
func _sitio_lateral() -> Vector3:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if j == null or not is_instance_valid(j) or j.muerto:
		return Vector3.INF
	var desde: Vector3 = c.position - j.position
	desde.y = 0.0
	var r: float = desde.length()
	if r < BRINCO_DIST * 0.5:
		return Vector3.INF
	var giro: float = 2.0 * asin(BRINCO_DIST / (2.0 * r))        # la cuerda del arco alrededor de ella mide BRINCO_DIST
	for lado: float in [-_lado, _lado]:
		var v: Vector3 = desde.rotated(Vector3.UP, giro * lado)
		var p := Vector3(j.position.x + v.x, c.position.y, j.position.z + v.z)
		var d: float = v.length()
		if d < Combate3D.ARQUERO_MIN * Combate3D.ARQUERO_HISTERESIS or d > Combate3D.ARQUERO_ALCANCE + 0.001:
			continue
		if not _tramo_andable(p) or not _linea_de_tiro(p, j.position):
			continue
		_lado = lado
		return p
	return Vector3.INF


func _empezar(p: Vector3, t_vuelo: float, tipo: String) -> void:
	var c: Combate3D = _c
	_origen = c.position
	destino = p
	_t_vuelo = maxf(t_vuelo, 0.05)
	_t = 0.0
	fase = Fase.BRINCO
	meta = Vector3.INF
	c.moviendo = 0
	c._cancelar_squash()
	PlayLog.event("arquero_brinco", {"tipo": tipo, "u": snappedf(_plano(_origen, p), 0.01)})


## Mientras brinca y se recupera, en lugar de la IA normal. Sigue mirándola.
func continuar(delta: float) -> void:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if j == null or not is_instance_valid(j):
		cancelar()
		return
	c.moviendo = 0
	c._carga = 0.0
	var a: Vector3 = j.position - c.position
	a.y = 0.0
	if a.length() > 0.05:
		c.mirada = a.normalized()
	_t += delta
	if fase == Fase.BRINCO:
		var k: float = clampf(_t / _t_vuelo, 0.0, 1.0)
		var p: Vector3 = _origen.lerp(destino, k)
		p.y = c.position.y
		if c._puede_estar(p):
			c.position.x = p.x
			c.position.z = p.z
		else:
			k = 1.0                                      # algo se ha puesto en medio: cae aquí
		_altura(BRINCO_ALTO * sin(PI * k) if k < 1.0 else 0.0)        # en el suelo, 0 exacto (sin(PI) deja un resto)
		_encoger(Vector3.ONE.lerp(SQUASH_VUELO, sin(PI * k)))
		if k >= 1.0:
			fase = Fase.POSA
			_t = 0.0
	else:
		var k_posa: float = clampf(_t / maxf(BRINCO_POSA, 0.01), 0.0, 1.0)
		_encoger(SQUASH_CAIDA.lerp(Vector3.ONE, k_posa))
		if k_posa >= 1.0:
			fase = Fase.LIBRE
			_encoger(Vector3.ONE)


func _altura(y: float) -> void:
	if _c._t_elev <= 0.0:                                # si un pilar lo tiene en alto, la altura es suya
		_c._salto_y = y


func _encoger(f: Vector3) -> void:
	if Sensacion3D.ACTIVA:
		_c._poner_squash(f)


## Pone el clip del brinco (desde `Combate3D._animar`). false = los de siempre. El modelo no trae salto ni esquiva: reposo, y el brinco lo hacen el arco y el encoger-estirar.
func animar() -> bool:
	if fase == Fase.LIBRE:
		return false
	var c: Combate3D = _c
	c.pj.jugar("idle")
	c.pj.mirar(c.mirada, 0.05)
	return true


## Lo llama `Combate3D._cancelar_ataque` (golpe, aturdimiento, hielo, empuje...). Idempotente. Cae donde esté.
func cancelar() -> void:
	meta = Vector3.INF
	if fase == Fase.LIBRE:
		return
	fase = Fase.LIBRE
	cortados += 1
	var c: Combate3D = _c
	if c != null and is_instance_valid(c):
		_altura(0.0)
		c._cancelar_squash()
	PlayLog.event("arquero_brinco_cortado")


# ---------------------------------------------------------------------------------------------------------------------
#  A2 · Huida y escape
# ---------------------------------------------------------------------------------------------------------------------

## La rama «retrocede» de `_ia_arquero`, a `dist` u de ella. true = este fotograma ya es suyo; false = lo de siempre (recto hacia atrás y, acorralado, pegar con el arco).
func retroceder(delta: float, vel: float, dist: float) -> bool:
	var c: Combate3D = _c
	if c.fijo:
		return false
	if ESCAPE and cd <= 0.0 and dist < ESCAPE_DIST:
		var salida: Vector3 = _mejor_sitio([ESCAPE_LARGO], HUIDA_ANGULO_MIN)
		if salida == Vector3.INF:
			salida = _mejor_sitio([ESCAPE_LARGO], ESCAPE_ANGULO_MIN)
		if salida != Vector3.INF:
			cd = ESCAPE_CD
			escapes += 1
			_empezar(salida, ESCAPE_T, "escape")
			return true
	if not HUIDA:
		meta = Vector3.INF
		return false
	_t_plan -= delta
	if _t_plan <= 0.0 or meta == Vector3.INF or _plano(c.position, meta) < 0.2:
		_replanear()
	if meta == Vector3.INF:
		return false
	var rumbo: Vector3 = meta - c.position
	rumbo.y = 0.0
	var falta: float = rumbo.length()
	rumbo = rumbo.normalized()
	var a_ella: Vector3 = c.jugador.position - c.position
	a_ella.y = 0.0
	a_ella = a_ella.normalized()
	c.moviendo = 1
	c._v_avance = c.v_base("run") * vel
	# 30/12: con holgura, porque hay destinos a 60° justos (rumbos cada 30°) y sin ella la mirada cambiaba de un fotograma a otro (y el clip no salía de reposo).
	c.mirada = a_ella if rumbo.angle_to(-a_ella) <= deg_to_rad(HUIDA_DE_ESPALDAS + 0.5) else rumbo
	if not c._mover_paso(rumbo * minf(c._v_avance * delta, falta)):
		c.moviendo = 0
		meta = Vector3.INF                               # atascado: elige otro en el fotograma siguiente
		return false
	return true


func _replanear() -> void:
	_t_plan = HUIDA_REPIENSA
	meta = _mejor_sitio(HUIDA_RADIOS, HUIDA_ANGULO_MIN)
	if meta != Vector3.INF:
		replanes += 1


## El mejor sitio en anillo (`radios` × HUIDA_DIRECCIONES) cuyo rumbo forme al menos `angulo_min` grados con el rumbo hacia ella. INF = ninguno.
func _mejor_sitio(radios: Array, angulo_min: float) -> Vector3:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	var a_ella: Vector3 = j.position - c.position
	a_ella.y = 0.0
	if a_ella.length() < 0.01:
		a_ella = c.mirada
	a_ella = a_ella.normalized()
	var guerreros: Array = _guerreros()
	var mejor: Vector3 = Vector3.INF
	var mejor_p: float = -INF
	for i in range(HUIDA_DIRECCIONES):
		var rumbo: Vector3 = a_ella.rotated(Vector3.UP, TAU * i / HUIDA_DIRECCIONES)
		if rad_to_deg(rumbo.angle_to(a_ella)) < angulo_min - 0.01:
			continue
		for radio in radios:
			var p: Vector3 = c.position + rumbo * float(radio)
			if not _tramo_andable(p):
				continue
			var puntos: float = puntuar(p, guerreros)
			if puntos > mejor_p:
				mejor_p = puntos
				mejor = p
	return mejor


## Los puntos de un sitio `p` (cuanto más, mejor).
func puntuar(p: Vector3, guerreros: Array) -> float:
	var j: Jugador3D = _c.jugador
	var d: float = _plano(p, j.position)
	var puntos: float = PESO_LEJOS * minf(d, HUIDA_LEJOS_MAX)
	if _linea_de_tiro(p, j.position):
		puntos += PESO_LINEA
	var a_sitio := Vector2(p.x - j.position.x, p.z - j.position.z)
	for g in guerreros:
		var w := Vector2((g as Combate3D).position.x - j.position.x, (g as Combate3D).position.z - j.position.z)
		var k: float = w.dot(a_sitio) / maxf(a_sitio.length_squared(), 0.0001)
		if w.length() < d and k > 0.1 and k < 0.9 and (w - a_sitio * k).length() <= ESCOLTA_ANCHO:
			puntos += PESO_ESCOLTA
			break
	var cerrados: int = 0
	for i in range(8):
		var q: Vector3 = p + Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 8.0) * Terreno3D.casilla * 0.6
		if not _c._puede_estar_desde(p, q):
			cerrados += 1
	return puntos - PESO_RINCON * cerrados / 8.0


## Los goblins de cuerpo a cuerpo vivos.
func _guerreros() -> Array:
	var r: Array = []
	if not _c.is_inside_tree():
		return r
	for n in _c.get_tree().get_nodes_in_group("combate3d"):
		var g: Combate3D = n as Combate3D
		if g != null and g != _c and not g.muerto and g.es_goblin and not g.arquero and g._coordinable():
			r.append(g)
	return r
