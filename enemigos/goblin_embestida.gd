class_name GoblinEmbestida
extends RefCounted
## 27/12/2026 · LA EMBESTIDA DEL GOBLIN GUERRERO (G1). La jugadora se apartaba andando, el guerrero cancelaba el golpe y volvía a perseguirla: nunca la alcanzaba. La embestida castiga eso.
## Calcada de `LobernoSalto`, pero por el suelo. Lo crea `Combate3D._ready` para todo goblin guerrero (`GoblinEmbestida.nuevo`) y se consulta en `_physics_process` (`tick`), `_ia`
## (`continuar` mientras dura e `intentar` en la rama «persigue»), `_cancelar_ataque` (`cancelar`) y `_animar` (`animar`).
## Interruptor: `GoblinEmbestida.ACTIVO`, ENCENDIDO de serie desde el 30/12/2026 (Pablo: «Sí enciéndela»). Lo mira `intentar` en cada llamada: se puede apagar y encender con el nivel ya cargado.
##
##  1. SE DISPARA a entre EMB_MIN y EMB_MAX u, a su nivel, con línea libre y ficha del coordinador, si ella SE ALEJA (EMB_V_ALEJA u/s sostenidos EMB_T_ALEJA s) o si lleva
##     EMB_T_PERSIGUE s persiguiéndola sin empezar ningún ataque.
##  2. AVISO: EMB_AVISO s quieto y encogido, con la franja en el suelo (parable) a lo largo de la dirección fijada al empezar (no corrige).
##  3. CARRERA: a EMB_VEL u/s por la franja (se para donde algo sólido corte el paso). Si la tiene a EMB_CONTACTO u dentro de la franja, le pega UNA vez, frena y acaba.
##  4. VENDIDO: ni ataca ni se aparta (la ventana para castigarlo).
##
## El aviso y el golpe van juntos: el golpe es «al contacto», así que el instante del aviso se AJUSTA cada fotograma al contacto previsto (`_ajustar_aviso`). Sin ese ajuste el
## aviso acababa en el final de la franja, ~0,3 s después del golpe, y la voltereta perfecta (los últimos 0,25 s) quedaba fuera de sitio.

## ---- Valores de diseño (Pablo los ajusta aquí) ----
static var ACTIVO: bool = true                  ## 30/12/2026 (Pablo: «Sí enciéndela»): encendida de serie; apagada, el guerrero es el de antes
static var EMB_MIN: float = 2.6                 ## u: más cerca no embiste (corre hacia ella y golpea como siempre)
static var EMB_MAX: float = 4.8                 ## u: más lejos tampoco
static var EMB_V_ALEJA: float = 0.8             ## u/s: velocidad con que ella tiene que alejarse de él
static var EMB_T_ALEJA: float = 0.3             ## s seguidos alejándose
static var EMB_T_PERSIGUE: float = 2.5          ## s seguidos persiguiéndola sin empezar ningún ataque (se le escapa dando vueltas)
static var EMB_AVISO: float = 0.6               ## s quieto y encogido, con el aviso en el suelo
static var EMB_VEL: float = 8.0                 ## u/s de carrera
static var EMB_PASADO: float = 1.5              ## u más allá de donde estaba ella al empezar el aviso
static var EMB_LARGO_MAX: float = 6.5           ## u de franja como mucho
static var EMB_ANCHO: float = 0.7               ## u: mitad del ancho de la franja
static var EMB_CONTACTO: float = 0.85           ## u: a esta distancia (y dentro de la franja) le pega
static var EMB_FRENADA: float = 0.5             ## u que aún avanza como mucho tras pegarle
static var EMB_SEPARA: float = 0.55             ## u: al frenar no se le mete más cerca que esto (que no acabe encima de ella)
static var EMB_DANO: float = 16.0               ## daño (bruto: la guardia gasta esto de aguante)
static var EMB_VENDIDO_FALLO: float = 1.2       ## s vendido si no la tocó
static var EMB_VENDIDO_ACIERTO: float = 0.6     ## s vendido si la tocó o la guardia lo paró
static var EMB_CD: float = 5.0                  ## s entre una embestida y otra, desde que acaba la carrera
static var EMB_CD_CORTADO: float = 1.5          ## s de enfriamiento si le cortan el aviso
static var EMB_PASO: float = 0.15               ## u: paso con que se comprueba el suelo al correr (que un muro fino no se salte)
static var EMB_CLIP_MAX: float = 3.0            ## tope de velocidad del clip de correr (el de andar normal, CLIP_ANDAR_MAX, es 2,2 y a 8 u/s patinaba más)

const VENTANA_VEL: float = 0.1                  ## s sobre los que se mide la velocidad de la jugadora (sin tocar Jugador3D)
const V_TELETRANSPORTE: float = 15.0            ## u/s: más que esto es un teletransporte (reaparición), no que se aleje

enum Fase { LIBRE, AVISO, CARRERA, VENDIDO }

var fase: Fase = Fase.LIBRE
var cd: float = 0.0                             ## s de enfriamiento que quedan
var embestidas: int = 0                         ## carreras que han acabado (pruebas)
var aciertos: int = 0                           ## carreras que la han tocado, las parase o no la guardia (pruebas)
var cortadas: int = 0                           ## cortadas en el aviso o en la carrera, antes de tocarla (pruebas)
var paradas_por_muro: int = 0                   ## carreras que acabaron antes por algo sólido (pruebas)
var recorrido: float = 0.0                      ## u recorridas en la última carrera
var largo: float = 0.0                          ## u de la franja del último aviso
var dir: Vector3 = Vector3.ZERO                 ## hacia dónde embiste (fijado al empezar el aviso)
var origen: Vector3 = Vector3.ZERO              ## de dónde sale

var _c: Combate3D = null
var _t: float = 0.0
var _tocada: bool = false                       ## ya le pegó en esta carrera
var _esquivada: bool = false                    ## la atravesó mientras era invulnerable (voltereta): ya no le pega en esta carrera
var _freno: float = 0.0                         ## u de frenada que quedan
var _vendido_s: float = 0.0
var _t_aleja: float = 0.0
var _t_persigue: float = 0.0
var _muestras: Array = []                       ## [t acumulado, posición de la jugadora] de los últimos VENTANA_VEL s
var _t_muestras: float = 0.0


## Crea la embestida de `c` si es un goblin guerrero (con el interruptor encendido o no); null en otro caso.
static func nuevo(c: Combate3D) -> GoblinEmbestida:
	if c == null or not c._es_guerrero_goblin():
		return null
	var s := GoblinEmbestida.new()
	s._c = c
	return s


func activo() -> bool:
	return fase != Fase.LIBRE


## Cada fotograma (desde `Combate3D._physics_process`): el enfriamiento, cuánto lleva ella alejándose y cuánto lleva él persiguiendo sin atacar.
func tick(delta: float) -> void:
	cd = maxf(0.0, cd - delta)
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if not ACTIVO or j == null or not is_instance_valid(j) or j.muerto:
		_muestras.clear()
		_t_aleja = 0.0
		_t_persigue = 0.0
		return
	_medir_alejamiento(delta, j)
	if fase == Fase.LIBRE and c.estado == "persigue" and c.objetivo != null and c._ataque <= 0.0 and c._carga <= 0.0 and not c._golpe_pendiente:
		_t_persigue += delta
	else:
		_t_persigue = 0.0


func _medir_alejamiento(delta: float, j: Jugador3D) -> void:
	var p: Vector3 = j.position
	if not _muestras.is_empty():
		var u: Vector3 = p - (_muestras[-1][1] as Vector3)
		if Vector2(u.x, u.z).length() > V_TELETRANSPORTE * maxf(delta, 1.0 / 30.0):
			_muestras.clear()
			_t_aleja = 0.0
	_t_muestras += delta
	_muestras.append([_t_muestras, p])
	# Se mide sobre una ventana y no de un fotograma al anterior: la jugadora y el goblin no se mueven al mismo ritmo de fotogramas.
	while _muestras.size() > 2 and _t_muestras - float(_muestras[1][0]) >= VENTANA_VEL:
		_muestras.pop_front()
	var dt: float = _t_muestras - float(_muestras[0][0])
	var radial: float = 0.0
	var a_ella: Vector3 = p - _c.position
	a_ella.y = 0.0
	if dt >= VENTANA_VEL * 0.5 and a_ella.length() > 0.01:
		var v: Vector3 = (p - (_muestras[0][1] as Vector3)) / dt
		v.y = 0.0
		radial = v.dot(a_ella.normalized())
	_t_aleja = _t_aleja + delta if radial >= EMB_V_ALEJA else 0.0


## La rama «persigue» de `_ia`, a `distancia` u (horizontal) de la jugadora: ¿empieza una embestida? true = sí (este fotograma ya es suyo).
func intentar(distancia: float) -> bool:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if not ACTIVO or fase != Fase.LIBRE or cd > 0.0 or j == null or not is_instance_valid(j) or j.muerto:
		return false
	if c.va_corriendo:
		return false                                 # 30/12/2026: la embestida es la respuesta a que andando no la alcanza. El que ya corre (el goblin de «El cebo», `va_corriendo`) no la necesita, y su aviso de 0,6 s lo retrasaba
	if distancia < EMB_MIN or distancia > EMB_MAX:
		return false
	if _t_aleja < EMB_T_ALEJA and _t_persigue < EMB_T_PERSIGUE:
		return false
	if absf(j.position.y - c.position.y) >= Terreno3D.ALTO_NIVEL * 0.9:
		return false
	if not Terreno3D.linea_libre(c.position, j.position) or (c.lanz != null and c.lanz.muro_entre(c.position, j.position)):
		return false
	if c._coordinable() and not CoordinadorEncuentro.puede(c):
		return false                                 # ya hay bastantes atacando: sigue con su conducta de siempre
	_empezar(j)
	return true


func _empezar(j: Jugador3D) -> void:
	var c: Combate3D = _c
	var al_j: Vector3 = j.position - c.position
	al_j.y = 0.0
	dir = al_j.normalized() if al_j.length() > 0.01 else c.mirada
	origen = c.position
	largo = minf(al_j.length() + EMB_PASADO, EMB_LARGO_MAX)
	recorrido = 0.0
	_tocada = false
	_esquivada = false
	var por_alejarse: bool = _t_aleja >= EMB_T_ALEJA
	_t_aleja = 0.0
	_t_persigue = 0.0
	fase = Fase.AVISO
	_t = 0.0
	c.mirada = dir
	c.moviendo = 0
	c._carga = 0.0
	c._golpe_pendiente = true                        # mantiene la ficha del coordinador y deja claro que hay un golpe en camino
	c._quitar_aviso()
	if Combate3D.AVISAR_ATAQUES and c.mundo != null and c.is_inside_tree():
		c._aviso = AvisoAtaque3D.rectangulo(c.mundo, c.position, dir, largo, EMB_ANCHO, EMB_AVISO + largo / EMB_VEL, c, 0.0)
		c._aviso.ventana = AvisoAtaque3D.VENTANA_CUERPO       # la esquiva perfecta: los últimos 0,25 s antes del golpe
		c.avisos_dados += 1
	c._sostener_anticipacion(EMB_AVISO)
	Sfx3D.play(c, c.snd_alerta)
	PlayLog.event("goblin_embestida_aviso", {"distancia": snappedf(al_j.length(), 0.1), "largo": snappedf(largo, 0.1), "aleja": por_alejarse})


## Mientras dura (aviso, carrera o vendido), en lugar de la IA normal.
func continuar(delta: float) -> void:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if j == null or not is_instance_valid(j) or j.muerto:
		cancelar()
		return
	match fase:
		Fase.AVISO:
			c.moviendo = 0
			c.mirada = dir
			_t += delta
			_ajustar_aviso(j)
			if _t >= EMB_AVISO:
				_arrancar()
		Fase.CARRERA:
			_correr(delta, j)
		Fase.VENDIDO:
			c.moviendo = 0
			var a: Vector3 = j.position - c.position
			a.y = 0.0
			if a.length() > 0.05:
				c.mirada = a.normalized()
			_t += delta
			if _t >= _vendido_s:
				fase = Fase.LIBRE


## ¿Está `p` dentro de la franja que pinta el aviso? (Lo que se ve es lo que pega.)
func _en_franja(p: Vector3) -> bool:
	var rel: Vector3 = p - origen
	rel.y = 0.0
	var delante: float = rel.dot(dir)
	return delante >= 0.0 and delante <= largo and absf(rel.dot(Vector3(-dir.z, 0.0, dir.x))) <= EMB_ANCHO


## El aviso acaba cuando se prevé el golpe: el contacto con ella si sigue en la franja; si no, el final de la franja.
func _ajustar_aviso(j: Jugador3D) -> void:
	var av: AvisoAtaque3D = _c._aviso
	if av == null or not is_instance_valid(av) or av.cancelado:
		return
	var hasta: float = largo
	if _en_franja(j.position):
		var rel: Vector3 = j.position - origen
		rel.y = 0.0
		var lado: float = rel.dot(Vector3(-dir.z, 0.0, dir.x))
		hasta = maxf(rel.dot(dir) - sqrt(maxf(EMB_CONTACTO * EMB_CONTACTO - lado * lado, 0.0)), 0.0)
	var falta: float = maxf(EMB_AVISO - _t, 0.0) if fase == Fase.AVISO else 0.0
	av.ajustar(falta + maxf(hasta - recorrido, 0.0) / maxf(EMB_VEL, 0.1))


func _arrancar() -> void:
	var c: Combate3D = _c
	fase = Fase.CARRERA
	_t = 0.0
	c._squash_sostenido = false
	c._cancelar_squash()
	c.moviendo = 2
	c._v_avance = EMB_VEL
	PlayLog.event("goblin_embestida", {"largo": snappedf(largo, 0.1)})


func _correr(delta: float, j: Jugador3D) -> void:
	var c: Combate3D = _c
	c.mirada = dir
	c.moviendo = 2
	c._v_avance = EMB_VEL
	if not _tocada:
		_probar_contacto(j)
		if fase != Fase.CARRERA:
			return                                   # el propio golpe lo ha cortado (guardia perfecta)
	var queda: float = minf(EMB_VEL * delta, _freno if _tocada else largo - recorrido)
	while queda > 0.0001:
		var paso: float = minf(EMB_PASO, queda)
		var destino: Vector3 = c.position + dir * paso
		if _tocada:
			var antes: float = Vector2(j.position.x - c.position.x, j.position.z - c.position.z).length()
			var despues: float = Vector2(j.position.x - destino.x, j.position.z - destino.z).length()
			if despues < EMB_SEPARA and despues < antes:
				_freno = 0.0
				break
		if not c._puede_estar(destino):
			paradas_por_muro += 1
			c._quitar_aviso()                        # contra el muro: el golpe ya no puede llegar
			_acabar()
			return
		c.position.x = destino.x
		c.position.z = destino.z
		recorrido += paso
		queda -= paso
		if _tocada:
			_freno -= paso
		else:
			_probar_contacto(j)
			if fase != Fase.CARRERA:
				return
			if _tocada:
				break                                # lo que quede de este fotograma ya es frenada
	if _tocada:
		if _freno <= 0.0001 or recorrido >= largo - 0.0001:
			_acabar()
		return
	if recorrido >= largo - 0.0001:
		_acabar()
		return
	if not _esquivada:
		_ajustar_aviso(j)


func _probar_contacto(j: Jugador3D) -> void:
	var c: Combate3D = _c
	if _tocada or _esquivada or j.muerto:
		return
	if Vector2(j.position.x - c.position.x, j.position.z - c.position.z).length() > EMB_CONTACTO or not _en_franja(j.position) \
			or absf(j.position.y - c.position.y) >= Terreno3D.ALTO_NIVEL * 0.9:
		return
	c._quitar_aviso()                                # pegue o no, desde aquí el aviso ya no anuncia nada
	if j._t_inv > 0.0:
		_esquivada = true                            # la atraviesa rodando: cuenta como fallo
		return
	_tocada = true
	_freno = minf(EMB_FRENADA, maxf(largo - recorrido, 0.0))
	aciertos += 1
	Sfx3D.play(c, "maza_impacto")
	j.recibir_dano(EMB_DANO, c.position)


## Fin de la carrera: suelta la ficha y queda vendido.
func _acabar() -> void:
	var c: Combate3D = _c
	c.moviendo = 0
	c._golpe_pendiente = false                       # la ficha del coordinador pasa a otro
	c._aviso = null                                  # si no se quitó antes, acaba solo en su instante (destello)
	c._aviso_carga = false
	fase = Fase.VENDIDO
	_t = 0.0
	_vendido_s = EMB_VENDIDO_ACIERTO if _tocada else EMB_VENDIDO_FALLO
	cd = EMB_CD
	embestidas += 1
	PlayLog.event("goblin_embestida_fin", {"recorrido": snappedf(recorrido, 0.1), "dio": _tocada})


## Pone el clip de la fase (desde `Combate3D._animar`). false = los de siempre. Hace falta porque el guerrero chibi persigue con `walk02` y la carrera tiene que verse corriendo.
func animar() -> bool:
	if fase == Fase.LIBRE:
		return false
	var c: Combate3D = _c
	if fase == Fase.CARRERA:
		var dur: float = c.pj.duracion("run")
		var zanc: float = c.zancada_goblin("run")
		if dur > 0.0 and zanc > 0.0:
			c.pj.set_velocidad_animacion(clampf(EMB_VEL * dur / zanc, Combate3D.CLIP_ANDAR_MIN, EMB_CLIP_MAX), false)
		c.pj.jugar("run")
	else:
		c.pj.jugar("idle")
	c.pj.mirar(c.mirada, 0.05)
	return true


## Lo llama `Combate3D._cancelar_ataque` (golpe, aturdimiento, hielo, empuje...). Idempotente. Sin armadura: un golpe durante el aviso la corta.
func cancelar() -> void:
	var c: Combate3D = _c
	match fase:
		Fase.LIBRE:
			return
		Fase.AVISO, Fase.CARRERA:
			if not _tocada:
				cortadas += 1
			cd = maxf(cd, EMB_CD_CORTADO if fase == Fase.AVISO else EMB_CD)
			if c != null and is_instance_valid(c):
				c._golpe_pendiente = false
				c._quitar_aviso()
			PlayLog.event("goblin_embestida_cortada", {"fase": int(fase)})
	fase = Fase.LIBRE
