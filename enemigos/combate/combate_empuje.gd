@abstract
# Combate3D, capa 6 de 9: construccion y equipo, choques y empuje contra cuerpos, recolocar, empujar y elevar, multiplicadores y velocidad base, patinar.
extends "res://enemigos/combate/combate_elemental.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _quitar_aviso() -> void

## G1 de PLAN_COMBATE (22/11, morir y reintentar): la RECETA de este enemigo tal como está al empezar el encuentro (lo justo para volver a crearlo igual con `recrear`).
## {} si es un tipo que no se sabe recrear (mouro, Santa Compaña, gatopedro): esos no se reponen.
func receta() -> Dictionary:
	# La lesma tiene cuerpo procedural y no necesita un Pj3D para reaparecer.
	var lesma := self is Limo3D
	if not lesma and not is_instance_valid(pj):
		return {}
	var r: Dictionary = {"id": "limo" if lesma else pj.id, "casa": casa, "nombre_nodo": String(name), "nombre": nombre, "debil": debil, "resiste": resiste, "fijo": fijo, "quieto": quieto,
		"premia_tinta": premia_tinta, "suelta_recogibles": suelta_recogibles, "puestos_disparo": puestos_disparo.duplicate(), "puesto_cubierto": puesto_cubierto, "arde_siempre": arde_siempre,
		"escudo": escudo != null and is_instance_valid(escudo), "escudo_material": escudo.material if escudo != null and is_instance_valid(escudo) else "",
		"coraza": coraza.material if coraza != null and is_instance_valid(coraza) else ""}
	var guion: Script = get_script()
	if self is Limo3D:
		r["clase"] = "limo"
		r["elemento"] = (self as Limo3D).elemento
		r["grande"] = (self as Limo3D).grande
		r["pequeno"] = (self as Limo3D).pequeno
	elif self is Golem3D:
		r["clase"] = "golem"
	elif self is Druida3D:                  # 27/12: antes que Chaman3D, del que hereda
		r["clase"] = "druida"
	elif self is Chaman3D:
		r["clase"] = "chaman"
	elif elemental:
		r["clase"] = "elemental"
		if _jefe_elem != null:
			r["clase"] = "elemental_jefe"                   # 1/12: sigue siendo jefe al recrearlo
			r["epiteto"] = _jefe_elem.epiteto
			r["nombre_jefe"] = _jefe_elem.nombre_jefe
			if not _jefe_elem.op_secuencia.is_empty():
				r["secuencia"] = _jefe_elem.op_secuencia.duplicate(true)       # 22/12/2026: sin ella el jefe recreado nacía quieto, sin boca que cerrar y con la cámara pegada a él
	elif guion == Combate3D:
		r["clase"] = "asesino" if pj.id.begins_with("goblin_asesino") else "combate"
	else:
		return {}
	return r

## G1: vuelve a crear un enemigo desde su `receta` (en su casilla de partida, sano y sin estados), colgado de `p_mundo`. null si no se pudo.
static func recrear(r: Dictionary, p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D) -> Combate3D:
	if r.is_empty() or p_mundo == null:
		return null
	var pos: Vector3 = r["casa"]
	var c: Combate3D = null
	match String(r.get("clase", "")):
		"limo":
			c = Limo3D.crear(p_mundo, pos, String(r["elemento"]), bool(r["grande"]), bool(r["pequeno"]))
		"golem":
			c = Golem3D.invocar_golem(p_mundo, pos, p_jugador, p_lanz)
		"chaman":
			c = Chaman3D.invocar_chaman(p_mundo, pos, p_jugador, p_lanz)
		"druida":
			c = Druida3D.invocar_druida(p_mundo, pos, p_jugador, p_lanz)
		"elemental":
			c = invocar_elemental(p_mundo, p_jugador, p_lanz, pos)
		"elemental_jefe":
			c = invocar_elemental_jefe(p_mundo, p_jugador, p_lanz, pos, String(r.get("epiteto", "")), String(r.get("nombre_jefe", "")))
		"asesino":
			c = invocar_asesino(p_mundo, p_jugador, p_lanz, pos)
		"combate":
			if not p_mundo.has_method("_personaje"):
				return null
			var modelo: Pj3D = p_mundo.call("_personaje", [String(r["id"])], pos)
			if modelo == null:
				return null
			var lista: Variant = p_mundo.get("_goblins")
			if lista is Array:
				(lista as Array).append(modelo)
			c = equipar(modelo, p_mundo, p_jugador, p_lanz)
	if c == null:
		return null
	c.name = String(r["nombre_nodo"])
	c.nombre = String(r["nombre"])
	c.casa = pos
	if String(r["debil"]) != c.debil or String(r["resiste"]) != c.resiste:
		c.fijar_debilidad(String(r["debil"]), String(r["resiste"]))
	c.fijo = bool(r["fijo"])
	c.quieto = bool(r["quieto"])
	if r.has("secuencia") and c._jefe_elem != null:
		# 22/12/2026: DESPUÉS de reponer `quieto` (la secuencia lo deja quieto y lo suelta al abrir). Con la flag de «presentado» ya puesta sale la versión corta.
		c._jefe_elem.configurar_secuencia(r["secuencia"] as Dictionary)
	if c._jefe_elem != null and c.is_inside_tree():
		for n in c.get_tree().get_nodes_in_group(ColumnaJefe3D.GRUPO):      # 22/12/2026: las columnas que tumbó en el intento anterior vuelven a estar en pie
			(n as ColumnaJefe3D).reponer()
	c.premia_tinta = bool(r["premia_tinta"])
	c.suelta_recogibles = bool(r["suelta_recogibles"])
	c.puestos_disparo.assign(r["puestos_disparo"] as Array)
	c.puesto_cubierto = r["puesto_cubierto"]
	if bool(r.get("arde_siempre", false)):           # 22/12: el que nace ardiendo (`goblin ardiendo=si`) vuelve ardiendo
		c.arde_siempre = true
		c.quemando = ARDE_SIEMPRE_MIN_S
	if bool(r["escudo"]):
		Escudo3D.equipar(c, true, String(r.get("escudo_material", Escudo3D.MATERIAL_MADERA)))      # 30/12: el de metal vuelve de metal
	if String(r["coraza"]) != "":
		CorazaElemento3D.equipar(c, String(r["coraza"]))
	PlayLog.event("enemigo_repuesto", {"nombre": c.nombre, "clase": String(r["clase"])})
	return c

func _chocar_pared() -> void:
	var direccion_choque := _empuje.normalized()
	var v: float = _empuje.length()
	if Choques.ROCAS:
		_mover_roca(direccion_choque, v)
	var dano: float = DANO_PARED_MAX * clampf(v / V_PARED_REF, 0.0, 1.0)
	choques_pared += 1
	_empuje = Vector3.ZERO
	stun_timer = maxf(stun_timer, T_PARED_ATURDE)
	_cancelar_ataque()
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.CHOQUE, direccion_choque)
	Sensacion3D.golpe_sordo(self)
	if Sensacion3D.ACTIVA and mundo != null:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_CAIDA)
	PlayLog.event("choque_pared", {"nombre": nombre, "v": snappedf(v, 0.1), "dano": snappedf(dano, 0.1)})
	if dano > 0.0 and not muerto:
		receive_damage(dano)

func _paso_empuje(delta: float, con_pared: bool = true) -> void:
	_t_choque_cuerpo = maxf(_t_choque_cuerpo - delta, 0.0)
	if _empuje.length() <= 0.1:
		return
	var paso: Vector3 = _empuje * delta
	var choque: Dictionary = _cuerpo_en_camino(position, paso, _empuje, _gente_cerca(position, paso.length()))
	if not choque.is_empty():
		paso *= float(choque["u"])
	var se_movio: bool = _mover_paso(paso, true)          # empujado: SÍ puede acabar en el agua honda (y hundirse); andando por su cuenta, no
	if not choque.is_empty():
		_chocar_cuerpo(choque["otro"] as Combate3D, choque["dir"] as Vector3, float(choque["v"]))
	elif con_pared and not se_movio and _empuje.length() >= V_CHOQUE_PARED and CHOQUE_PARED:
		_chocar_pared()                          # D1 (22/11): se para en seco contra lo sólido
	_empuje = _empuje.lerp(Vector3.ZERO, clampf(DECAIMIENTO_EMPUJE * delta, 0.0, 1.0))

## El primer enemigo que toca al dar `paso` desde `desde` con la velocidad `e`: {otro, u (fracción del paso), dir (de este al otro, en el plano), v (u/s con que se acercan)} o {}.
## Cuenta la velocidad de los dos: los que salen juntos del mismo empujón no chocan entre ellos.
## `gente` = los que pueden estar en medio (`_gente_cerca`), para no buscarlos en cada paso de la previsión.
func _cuerpo_en_camino(desde: Vector3, paso: Vector3, e: Vector3, gente: Array) -> Dictionary:
	var r: Dictionary = {}
	for n in gente:
		var otro: Combate3D = n
		if absf(otro.position.y - desde.y) > maxf(altura, otro.altura):
			continue
		var u: float = Choques.toque(desde, paso, otro.position, _radio_cuerpo() + otro._radio_cuerpo())
		if u == INF or (not r.is_empty() and u >= float(r["u"])):
			continue
		var d: Vector3 = otro.position - (desde + paso * u)
		d.y = 0.0
		if d.length() < 0.01:
			continue
		d = d.normalized()
		var v: float = (e - otro._empuje).dot(d)
		if v > Choques.V_TOCA:
			r = {"otro": otro, "u": u, "dir": d, "v": v}
	return r

## Los enemigos vivos con los que podría chocar sin alejarse más de `alcance` de `desde`.
func _gente_cerca(desde: Vector3, alcance: float) -> Array:
	var r: Array = []
	if not Choques.GENTE or not is_inside_tree():
		return r
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not (n is Combate3D) or n is Gatopedro3D or (n as Combate3D).muerto:
			continue                                         # el gato se aparta: no paga los golpes de los demás
		var otro: Combate3D = n
		var tope: float = alcance + _radio_cuerpo() + otro._radio_cuerpo()
		if Vector2(otro.position.x - desde.x, otro.position.z - desde.z).length_squared() <= tope * tope:
			r.append(otro)
	return r

## ¿No lo mueve nadie? (el gólem, un ánima en su fila, uno agarrado por raíces): para el que llega es una pared.
func _plantado() -> bool:
	return enraizado > 0.0 or not empujable_golpe or self is Golem3D or _pesa_demasiado()

func _chocar_cuerpo(otro: Combate3D, dir: Vector3, v: float) -> void:
	choques_cuerpo += 1
	var fuerte: bool = v >= Choques.V_DANO
	if otro._plantado():
		if fuerte and CHOQUE_PARED:
			_empuje = dir * v
			_chocar_pared()
		else:
			_empuje -= dir * maxf(_empuje.dot(dir), 0.0)
		return
	var rep: Dictionary = Choques.reparto(v, masa, otro.masa)
	_empuje -= dir * float(rep["pierde"])
	otro.push(dir, float(rep["gana"]) * maxf(otro.masa, 0.05) / (MULT_EMPUJE * ESCALA_EMPUJE))      # por `push`: cada enemigo reacciona a su manera (el limo corta su salto)
	if not fuerte:
		return
	var dano: float = Choques.DANO_MAX * clampf(v / V_PARED_REF, 0.0, 1.0)
	FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.CHOQUE, dir)
	Sensacion3D.golpe_sordo(self)
	PlayLog.event("choque_cuerpo", {"nombre": nombre, "otro": otro.nombre, "v": snappedf(v, 0.1), "dano": snappedf(dano, 0.1)})
	for c in [self, otro]:
		(c as Combate3D)._doler_choque(dano)

func _doler_choque(dano: float) -> void:
	if muerto or _t_choque_cuerpo > 0.0:
		return
	_t_choque_cuerpo = Choques.T_ENTRE_DANOS
	stun_timer = maxf(stun_timer, Choques.T_ATURDE)
	_cancelar_ataque()
	receive_damage(dano)

## Lanzado contra una roca empujable: si lleva fuerza de sobra para su peso, la roca sale una casilla en esa dirección (y cae a la sima o al agua como siempre).
func _mover_roca(dir: Vector3, v: float) -> void:
	var d: Vector2i = BloqueEmpujable3D.dir_cardinal(dir)
	var b: BloqueEmpujable3D = BloqueEmpujable3D.en(Terreno3D.celda_de(position) + d)
	if b != null and is_instance_valid(b) and b.material == "roca" and Choques.mueve_roca(v, masa, b.peso_valor):
		b.golpear(d)
		return
	for n in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES) if is_inside_tree() else []:      # 22/12: y un barril sale rodando
		if n is Barril3D and is_instance_valid(n) and (n as Barril3D).celda == Terreno3D.celda_de(position) + d:
			preload("res://objetos/rodar_3d.gd").golpear(n as Barril3D, d)

## G2 de PLAN_COMBATE (22/11): ¿entra en el reparto de fichas de ataque (`CoordinadorEncuentro`)? Los goblins de cuerpo a cuerpo y los arqueros que se mueven; no el elemental,
## ni los canouros (sus propios turnos), ni los arqueros de puesto, ni las clases con IA propia (limo, gólem, chamán).
func _coordinable() -> bool:
	return not elemental and _cv2 == null and not fijo and get_script() == Combate3D and jugador != null and is_instance_valid(jugador)

## G2: sin ficha de ataque, NO se queda quieto. Con un chamán cerca se pone entre la jugadora y él (lo protege); si no, la rodea por su lado, al borde de su alcance (así no
## sale del rango y entra en cuanto le toque) o, si es arquero (`arquero_`), se mueve de lado a la misma distancia buscando otra línea.
func _recolocar(delta: float, arquero_: bool = false) -> void:
	_carga = 0.0
	var j: Vector3 = jugador.position
	var desde: Vector3 = position - j
	desde.y = 0.0
	if desde.length() < 0.05:
		desde = Vector3(1.0, 0.0, 0.0)
	var meta: Vector3
	var ch: Node3D = null if arquero_ else _chaman_cerca()
	var arq: Node3D = _arquero_amenazado() if ch == null and not arquero_ and CUBRE_ARQUERO else null
	var sitio: float = _angulo_flanqueo() if ch == null and arq == null and not arquero_ and FLANQUEO_REAL else INF
	if ch != null:
		var hacia_j: Vector3 = j - ch.position
		hacia_j.y = 0.0
		meta = ch.position + (hacia_j.normalized() if hacia_j.length() > 0.05 else desde.normalized()) * 1.3
	elif arq != null:
		# 27/12/2026: en la línea entre ella y el arquero, a 1,3 u de él como con el chamán, pero sin salirse de su propio alcance: más lejos, la perseguía otra vez y
		# volvía aquí, sin parar (el arquero amenazado está a ≤ 3,5 u de ella, así que sigue estando entre los dos).
		var a_arq: Vector3 = arq.position - j
		a_arq.y = 0.0
		meta = j + (a_arq.normalized() if a_arq.length() > 0.05 else desde.normalized()) * clampf(a_arq.length() - 1.3, 0.6, _rango_ataque() * 1.1)
	elif sitio != INF:
		var falta: float = angle_difference(atan2(desde.x, desde.z), sitio)
		if absf(falta) < deg_to_rad(FLANQUEO_TOLERANCIA):
			meta = position                            # ya está en su sitio: quieto, mirándola
		else:
			var tramo: float = clampf(falta, -deg_to_rad(RECOLOCA_ANGULO), deg_to_rad(RECOLOCA_ANGULO))
			meta = j + desde.normalized().rotated(Vector3.UP, tramo) * (_rango_ataque() * 1.1)
	else:
		var lado: float = 1.0 if get_instance_id() % 2 == 0 else -1.0
		var r: float = desde.length() if arquero_ else _rango_ataque() * 1.1
		meta = j + desde.normalized().rotated(Vector3.UP, deg_to_rad(RECOLOCA_ANGULO) * lado) * r
	var hacia: Vector3 = meta - position
	hacia.y = 0.0
	var a_ella: Vector3 = j - position
	a_ella.y = 0.0
	if a_ella.length() > 0.05:
		mirada = a_ella.normalized()                # se mueve sin dejar de mirarla
	if hacia.length() < 0.15:
		moviendo = 0
		return
	recolocaciones += 1
	moviendo = 1
	_v_avance = v_base("run") * RECOLOCA_VEL * vel_mult()
	_mover_paso(hacia.normalized() * minf(_v_avance * delta, hacia.length()), false, true)

func _chaman_cerca() -> Node3D:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Chaman3D and not (n is Druida3D) and not (n as Combate3D).muerto and (n as Node3D).position.distance_to(position) <= RADIO_PROTEGE_CHAMAN:      # 27/12: al druida no lo cubren
			return n as Node3D
	return null

## 27/12/2026 (CUBRE_ARQUERO): el arquero aliado más cercano que se mueve, está peleando y la tiene encima.
func _arquero_amenazado() -> Node3D:
	if not is_inside_tree():
		return null
	var mejor: Node3D = null
	var mejor_d: float = RADIO_PROTEGE_ARQUERO
	for n in get_tree().get_nodes_in_group("combate3d"):
		var a: Combate3D = n as Combate3D
		if a == null or a == self or a.muerto or not a.arquero or a.fijo or a.objetivo == null:
			continue
		var d: float = a.position.distance_to(position)
		if d <= mejor_d and Vector2(a.position.x - jugador.position.x, a.position.z - jugador.position.z).length() <= ARQUERO_AMENAZADO:
			mejor = a
			mejor_d = d
	return mejor

## 27/12/2026 (FLANQUEO_REAL): el ángulo (rad, en el plano, visto desde la jugadora) donde le toca esperar: el contrario a la media de quienes tienen ficha. Si esperan varios, se reparten
## por orden de `get_instance_id()` (estable): 180°, +90°, −90°, +135°, −135°. INF = nadie tiene ficha (se recoloca como siempre).
func _angulo_flanqueo() -> float:
	var j: Vector3 = jugador.position
	var suma := Vector3.ZERO
	var primero := Vector3.ZERO
	for n in CoordinadorEncuentro.nodos():
		if n == self or not n is Node3D:
			continue
		var v: Vector3 = (n as Node3D).position - j
		v.y = 0.0
		if v.length() < 0.05:
			continue
		if primero == Vector3.ZERO:
			primero = v.normalized()
		suma += v.normalized()
	if primero == Vector3.ZERO:
		return INF
	if suma.length() < 0.1:
		suma = primero.rotated(Vector3.UP, PI * 0.5)       # la tienen cogida por los dos lados opuestos: el hueco está de costado (su contrario, el otro costado)
	var esperan: Array = []
	for n in get_tree().get_nodes_in_group("combate3d"):
		var g: Combate3D = n as Combate3D
		if g != null and not g.muerto and not g.arquero and g._coordinable() and g.objetivo != null and not CoordinadorEncuentro.tiene(g):
			esperan.append(g.get_instance_id())
	esperan.sort()
	const REPARTO: Array = [180.0, 90.0, -90.0, 135.0, -135.0]
	return atan2(suma.x, suma.z) + deg_to_rad(float(REPARTO[maxi(esperan.find(get_instance_id()), 0) % REPARTO.size()]))

## G1: quita este enemigo de la escena del todo (vivo, muerto o a medio morir), con su modelo y su cuerpo. Lo usa el reinicio del encuentro.
func retirar() -> void:
	CoordinadorEncuentro.soltar(self)
	_quitar_aviso()
	if elemental:
		_soltar_conjuros()                          # 22/12/2026: cuelgan del mundo, no de él
		if _jefe_elem != null:
			_jefe_elem.recoger()
	muerto = true
	remove_from_group("combate3d")
	remove_from_group("goblins")
	if mundo != null:
		var lista: Variant = mundo.get("_goblins")
		if lista is Array:
			(lista as Array).erase(pj)
	var cuerpo_v: Variant = get("cuerpo")
	if cuerpo_v is Node and is_instance_valid(cuerpo_v):
		(cuerpo_v as Node).queue_free()
	if pj != null and is_instance_valid(pj):
		pj.queue_free()
	queue_free()

## G1: la jugadora reapareció y este enemigo (suelto, fuera de un encuentro) seguía vivo: deja de perseguirla, recupera la vida y vuelve a su sitio.
func olvidar_pelea() -> void:
	if muerto:
		return
	_cancelar_ataque()
	_quitar_aviso()
	_carga = 0.0
	health = vida_max
	objetivo = null
	estado = "vuelve"                             # (la barra sigue a `health` sola en cada fotograma)

## Crea el combate de `modelo` y lo cuelga del mundo.
static func equipar(modelo: Pj3D, p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, c: Combate3D = null) -> Combate3D:
	if c == null:
		c = Combate3D.new()
	c.name = "Combate_" + modelo.id
	c.pj = modelo
	# A2: los enemigos usan un grafo de animación reducido (idle, andar, correr, atacar, lanzar, golpeado, muerto): lo que no está ahí no se reproduce.
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	c.mundo = p_mundo
	c.jugador = p_jugador
	c.lanz = p_lanz
	c.position = modelo.position
	c.casa = modelo.position
	c.altura = modelo.alto_modelo() * modelo.scale.y
	var def_nivel: Dictionary = debilidad_defecto_de(p_mundo)       # ANTES de add_child: lo que ajusten luego `_ready` o el tipo de enemigo (elemental, canouro) manda sobre el defecto
	c.debil = String(def_nivel.get("debil", ""))
	c.resiste = String(def_nivel.get("resiste", ""))
	p_mundo.add_child(c, true)
	return c

## 6/11 (bloque A2): la debilidad de goblin por defecto del nivel de `p_mundo` ({debil, resiste}; vacía si el nivel no tiene fila en `DEBILIDAD_GOBLIN_POR_NIVEL`).
static func debilidad_defecto_de(p_mundo: Node) -> Dictionary:
	if p_mundo == null:
		return {}
	var nivel: Variant = p_mundo.get("nivel")
	if nivel == null:
		return {}
	for clave in DEBILIDAD_GOBLIN_POR_NIVEL:
		if String(nivel).begins_with(String(clave)):
			return DEBILIDAD_GOBLIN_POR_NIVEL[clave]
	return {}

## 6/11 (bloque A2): fija la debilidad y la resistencia de ESTE enemigo (la pieza `vigia` con `debil=` / `resiste=`) y repinta lo que ya se dibujó con las anteriores: el rombo sobre la cabeza
## y el borde brillante del modelo. Sin repintar, el rombo seguía del color de la debilidad vieja (o blanco).
func fijar_debilidad(p_debil: String, p_resiste: String) -> void:
	debil = p_debil
	resiste = p_resiste
	if _marca_debil != null and is_instance_valid(_marca_debil):
		_marca_debil.modulate = COLORES.get(debil, Color.WHITE)
	if pj != null and is_instance_valid(pj):
		pj.set_rol_visual("enemigo", (COLORES.get(debil, Pj3D.RIM_ENEMIGO) as Color).lerp(Color.WHITE, 0.25))

## Crea un elemental de bosque en `pos` (un modelo nuevo + su combate). Lo usa la tecla F8 del Jugador3D y servirá a cualquier
## marcador del nivel que lo pida. Devuelve null si falta el modelo.
static func invocar_elemental(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", [ID_ELEMENTAL], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)

## 28/12 (Pablo: «por pesos no debería poder empujar al Xigantón»): la masa del jefe (el elemental normal, 3,3).
const MASA_JEFE_ELEMENTAL: float = 8.0
const Peso3D = preload("res://nucleo/peso_3d.gd")

## 28/12: ¿pesa tanto que nada de la jugadora lo desplaza? (el gólem queda fuera: tiene sus propias reglas, resbala sobre hielo)
func _pesa_demasiado() -> bool:
	return masa >= Peso3D.MASA_MUY_PESADO and not self is Golem3D

## 1/12: el elemental como JEFE (ElementalJefe: presentación, tres fases, charcas, muro de fuego). `epiteto` y `nombre` vacíos = los de serie. Con ElementalJefe.JEFE_ELEMENTAL = false sale normal.
static func invocar_elemental_jefe(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3, epiteto: String = "", nombre: String = "") -> Combate3D:
	var c: Combate3D = invocar_elemental(p_mundo, p_jugador, p_lanz, pos)
	if c != null:
		c._jefe_elem = ElementalJefe.nuevo(c, epiteto, nombre)
		if c._jefe_elem != null:
			c.masa = MASA_JEFE_ELEMENTAL
	return c

## Crea un goblin asesino en `pos` (banco de pruebas: Alt+F11 en el Jugador3D; ningún nivel lo coloca todavía). Mismo comportamiento cuerpo a cuerpo que el guerrero.
## Si falta su modelo sale un goblin guerrero. Devuelve null si no hay ninguno de los dos.
static func invocar_asesino(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", ["goblin_asesino", "goblin_warrior_chibi"], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)

## 5/12: un loberno (emberheart.glb + MarchaCuadrupedo3D) en `pos`, con su salto (LobernoSalto). Lo usa la pieza `loberno` de los mapas (`escenas/puzle.gd`); los niveles hechos a mano lo siguen creando con `; marcador loberno`.
## Es un Combate3D normal: el vigía lo cuenta y el reintento (G1) lo recrea (`recrear`, clase «combate», id «loberno»). Devuelve null si falta su modelo.
static func invocar_loberno(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D, pos: Vector3) -> Combate3D:
	var modelo: Pj3D = p_mundo.call("_personaje", ["loberno"], pos)
	if modelo == null:
		return null
	var lista: Variant = p_mundo.get("_goblins")
	if lista is Array:
		(lista as Array).append(modelo)
	return equipar(modelo, p_mundo, p_jugador, p_lanz)

## 6/11: ¿lo puede elegir la asistencia de apuntado (el `busca` de los proyectiles)? El canouro con niebla no: solo lo alcanza lo que llegue físicamente hasta él.
func apuntable() -> bool:
	if _sigilo != null and _sigilo.oculto():
		return false                                # 1/12: el asesino oculto no atrae la asistencia de apuntado
	return _cv2 == null or _cv2.apuntable()

func _ultima_celda_ok() -> void:
	ultima_pos = position


## =====================================================================================================
##  Contrato on_spell_hit, push y niveles
## =====================================================================================================

func nivel_altura() -> int:
	return 1

## El contrato con los reactivos sigue recibiendo un RuneData (HC3: no se toca); el enemigo lo convierte en el `Hechizo` del elemento (sin glifos), que es lo que lee `golpe`.
## `hechizo` (HC4): si el que golpea ya tiene su Hechizo (HechizoVivo), se usa ese y no se reconstruye desde el RuneData.
func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var h: Hechizo = hechizo if hechizo != null else Hechizo.construir(rune_data, {})
	if h == null:
		return                                              # runa cinemática sin su Hechizo: no es un golpe del jugador
	# A5: único punto de consulta del escudo. Si está y el disparo viene de frente, lo recibe él y el goblin no se entera (por la espalda o el lado, pasa).
	if escudo != null and is_instance_valid(escudo) and escudo.para(direccion, h):
		return
	# B1 (22/11): la coraza de elemento cubre por todos los lados; si está entera, el golpe es suyo (lo rompe, la cambia o rebota).
	if coraza != null and is_instance_valid(coraza) and coraza.para(direccion, h):
		if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
			objetivo = jugador
		return
	golpe(h, direccion)
	if escudo != null and is_instance_valid(escudo) and not muerto:
		escudo.cubrirse(direccion)  # 21/11 (Pablo: «que se gire a cubrirse»): le dieron por la espalda o el costado: se gira y pone el escudo de cara al golpe
	if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
		objetivo = jugador          # un golpe te hace mirar a quien viene

## 27/12/2026: el haz sostenido avisa cada fotograma a lo que toca (`HechizoVivo._registrar_calor` / `Lanzador3D._calentar_tocados`). Al goblin solo le importa si lleva un escudo activo
## y la jugadora le queda de frente: entonces planta la guardia tras el escudo (`Escudo3D.aguantar`). No calienta nada: el metal que se pone al rojo está sin decidir.
func calentar(segundos: float, elemento: String) -> void:
	if escudo == null or not is_instance_valid(escudo) or jugador == null or not is_instance_valid(jugador):
		return
	if escudo.esta_activo() and escudo.es_de_frente(position - jugador.position):
		escudo.aguantar(segundos, elemento)

## ¿Le cubre el escudo de lo que viaja en `direccion`, sin que el escudo lo «reciba»? Consulta pura (no cuenta bloqueo ni prende nada). La usa el daño por pulsos de
## una zona (`HechizoVivo.pulso_plasma`), que no pasa por `on_spell_hit`: lo que deja el impacto que el escudo paró (el campo de llamas) tampoco le llega al goblin.
func escudo_cubre(direccion: Vector3) -> bool:
	if coraza != null and is_instance_valid(coraza) and coraza.activa():
		return true                               # B1: la coraza entera cubre de todo lo que deja el impacto, venga de donde venga
	return escudo != null and is_instance_valid(escudo) and escudo.esta_activo() and escudo.es_de_frente(direccion)

## 28/10 · C1 (golpe cuerpo a cuerpo de la jugadora, `GolpeCuerpo`): daño plano `dano` (sin debilidades ni elementos) y un empujón FUERTE `fuerza` en `dir` por el `push` de siempre, así que si acaba en agua
## honda se hunde y da tinta por C2. Interrumpe el ataque que tuviera en curso. Con un escudo ACTIVO de frente (entero o ardiendo; `Escudo3D.esta_activo` ya excluye el quemado o roto) el golpe se para en él:
## sin daño y con `factor_escudo` del empuje; con el escudo quemado o roto, lo tumba como a cualquiera. Un enemigo con `empujable_golpe` false (el gólem, `Golem3D`) recibe el daño pero NO se mueve.
## Devuelve {escudo: bool, dano: float, v0: float}.
func recibir_golpe_cuerpo(dir: Vector3, dano: float, fuerza: float, factor_escudo: float = 0.5) -> Dictionary:
	var r: Dictionary = {"escudo": false, "dano": 0.0, "v0": 0.0, "roto": false}
	var d := Vector3(dir.x, 0.0, dir.z)
	if muerto or d.length() < 0.01:
		return r
	d = d.normalized()
	var parado: bool = not _de_arriba and escudo != null and is_instance_valid(escudo) and escudo.esta_activo() and escudo.es_de_frente(d)
	if parado:
		r["escudo"] = true
		escudo.bloqueos += 1
		escudo.bloqueado.emit(global_position + Vector3(0.0, altura * 0.5, 0.0))
		escudo.mostrar_bloqueo()
	elif not _de_arriba and escudo != null and is_instance_valid(escudo):
		escudo.cubrirse(d)          # 21/11: un golpe F por la espalda también lo hace girarse a cubrirse
	# Se interrumpe aunque no llegue a volar: el golpe le corta el ataque y la carga (como un hechizo con daño).
	_cancelar_ataque()
	_carga = 0.0
	interrupcion = maxf(interrupcion, INTERRUPCION_GOLPE)
	# B1 (6/11): el golpe F sobre un congelado lo ROMPE (daño ×X_ROTO, se acaba el hielo y el empujón de abajo lo tira). Con el escudo de frente no: el escudo para el golpe y el hielo aguanta.
	# 21/11 (triángulo de la demo): la costra de tierra cocida también se rompe con el golpe F.
	var roto: bool = (congelado > 0.0 or costra > 0.0) and not parado
	if roto:
		r["roto"] = true
		var era_costra := costra > 0.0
		congelado = 0.0
		costra = 0.0
		dano *= Dano.X_ROTO
		_mostrar_rotura(era_costra)
		_reaccionar(Mundo3D.R_ROTO)
	if empujable_golpe and not _pesa_demasiado():
		var f: float = fuerza * (factor_escudo if parado else 1.0)
		r["v0"] = v0_de_empuje(f, true)
		push(d, f, true)
	if not parado and dano > 0.0:
		var cz: Dictionary = corteza_contra(d)           # ELEMENTAL V2: la corteza delantera también vale para el golpe F (por la espalda: DEF 0 y ×1,5)
		if _de_arriba and escudo != null and is_instance_valid(escudo):
			cz["defensa"] = minf(float(cz["defensa"]), escudo._defensa_previa)      # la que tendría sin escudo
		dano = Dano.tras_defensa(dano, float(cz["defensa"])) * float(cz["mult"])         # 29/10 (DANO_Y_TINTA): el golpe F también pasa por la defensa y su suelo (F = 5: goblin 2 → 3 · escudo 5 → 1)
		r["dano"] = dano
		_num_golpe = true
		_num_elemento = ""
		_num_debil = false
		receive_damage(dano)
		_num_golpe = false
		var hs: float = Sensacion3D.hitstop_de(dano, false)
		_hitstop_compartido(hs)
		if not muerto:
			_iniciar_hitstop(hs)
		_impacto_visual("", false, d)
	_k_golpe = 1.0
	iniciar_destello("", false)                          # golpe F: blanco corto, sin fase de color
	if objetivo == null and jugador != null and not muerto and _ve(RADIO_SOLTAR):
		objetivo = jugador                                  # un golpe te hace mirar a quien viene
	PlayLog.event("golpe_cuerpo_recibido", {"nombre": nombre, "dano": snappedf(float(r["dano"]), 0.1), "vida": snappedf(health, 0.1), "escudo": parado,
		"v0": snappedf(float(r["v0"]), 0.1)})
	return r

## 31/12/2026 (MS-1134, Pablo: «lo que cae desde arriba se salta el escudo»): el mismo golpe, pero de algo que ha caído de un nivel superior (una roca, un barril, otro enemigo, o el barril
## encendido que explota al caer). El escudo ni lo para ni le suma defensa: duele igual que a uno sin escudo, mire hacia donde mire. La defensa propia (goblin 2, gólem 10) sí cuenta.
func recibir_golpe_de_arriba(dir: Vector3, dano: float, fuerza: float) -> Dictionary:
	_de_arriba = true
	var r: Dictionary = recibir_golpe_cuerpo(dir, dano, fuerza)
	_de_arriba = false
	return r

## `suelo` = es un golpe con daño: no recorre menos de EMPUJE_MIN_CASILLAS casillas (v0 mínima = casillas × tamaño × DECAIMIENTO, porque el
## empuje decae con lerp(…, 7·dt) y recorre v0 / 7). El suelo también se divide por `masa` (si no, el elemental pegaría igual que un goblin).
## Tarea P (31/10): `dano` y `debil` del golpe escalan el empuje (`v0_de_empuje`); viento/atracción llaman sin ellos (defaults).
func push(direccion: Vector3, fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> void:
	var d := Vector3(direccion.x, 0.0, direccion.z)
	if d.length() < 0.01 or muerto or _pesa_demasiado():
		return
	if enraizado > 0.0:
		return                     # R3: las raíces lo agarran al suelo; ni se mueve ni cae (y no es un «empujado» que avisar)
	if _empuje_ligero and _salto_no_se_corta():
		return                     # 27/12 R5: un hechizo ligero no desplaza al loberno agazapado o en el aire
	var v0: float = v0_de_empuje(fuerza, suelo, dano, debil)
	_k_golpe = clampf(v0 / Sensacion3D.V0_REF, 0.6, 1.6)
	_empuje += d.normalized() * v0
	_reaccionar(Mundo3D.R_EMPUJADO)                        # una vez por empujón (cada llamada a push), no por fotograma de desplazamiento
	if v0 >= EMPUJADO_V0_MIN:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_EMPUJE * _k_golpe)     # gamefeel lote 2: los pies levantan polvo al salir despedido
	_empezar_empujado(d, v0)

func elevar(altura_u: float, _dt: float = 0.0) -> void:
	if muerto or _pesa_demasiado():
		return
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_salto_y = maxf(altura_u, 0.0)
	_t_elev = ELEVAR_RETENCION_S

func _bajar_de_la_elevacion() -> void:
	if _tw_salto != null and _tw_salto.is_valid():
		_tw_salto.kill()
	_tw_salto = create_tween()
	_tw_salto.tween_property(self, "_salto_y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## 28/10 · A2: la velocidad inicial (u/s) de un empujón de `fuerza`; `suelo` = es un golpe con daño (no recorre menos de EMPUJE_MIN_CASILLAS). Lo usan `push` y la previsión.
## Tarea P: × k_dano(dano, debil) / masa (ver K_EMPUJE_MIN…K_EMPUJE_DEBIL); el suelo también se divide por masa. `dano` < 0 (el defecto) = «sin escalar por daño» (k = 1): viento, atracción y el golpe F (empujón de fuerza, no de daño).
func v0_de_empuje(fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> float:
	var m: float = maxf(masa, 0.05)
	var k: float = 1.0
	if dano >= 0.0:
		k = lerpf(K_EMPUJE_MIN, K_EMPUJE_MAX, clampf(dano / maxf(DANO_EMPUJE_MAX, 0.001), 0.0, 1.0)) * (K_EMPUJE_DEBIL if debil else 1.0)
	var v0: float = fuerza * MULT_EMPUJE * ESCALA_EMPUJE * k / m
	if suelo:
		v0 = maxf(v0, EMPUJE_MIN_CASILLAS * Terreno3D.casilla * DECAIMIENTO_EMPUJE / m)
	return v0

## 28/10 · A2: adónde llegaría este enemigo con los empujones `empujes` (Vector3 = dirección × v0, los que sumaría `push` a `_empuje`), SIN moverlo. Repite el bucle de `_ia`
## (`_mover_paso` con `empujado = true`, y el lerp de DECAIMIENTO_EMPUJE) con la misma `_puede_estar` (que mira desde la posición simulada), a pasos de `dt`. Si el cuerpo entra en
## agua honda, `_ajustar_al_suelo` lo hundiría en ese mismo fotograma: ahí se para y `hundira` es true. Devuelve {destino: Vector3, recorrido: float (u), hundira: bool, celda_agua}.
func prever_empuje(empujes: Array, dt: float = 1.0 / 60.0, desde: Vector3 = Vector3.INF) -> Dictionary:
	var e := Vector3.ZERO
	for v in empujes:
		e += v as Vector3
	var pos: Vector3 = position if desde == Vector3.INF else desde
	var res: Dictionary = {"destino": pos, "recorrido": 0.0, "hundira": false, "celda_agua": Vector2i(-9999, -9999)}
	if _pesa_demasiado():
		return res
	var c_ini: Vector2i = Terreno3D.celda_de(pos)
	var recorrido: float = 0.0
	var n: int = 0
	var gente: Array = _gente_cerca(pos, e.length() / DECAIMIENTO_EMPUJE + 0.5)      # 21/12: quién puede estar en medio, una sola vez
	while e.length() > 0.1 and n < 600:
		n += 1
		var paso: Vector3 = e * dt
		var choque: Dictionary = _cuerpo_en_camino(pos, paso, e, gente) if not gente.is_empty() else {}      # 21/12: la misma regla que `_paso_empuje`: el choque con otro lo frena
		if not choque.is_empty():
			paso *= float(choque["u"])
			var contra: Combate3D = choque["otro"]
			var dc: Vector3 = choque["dir"]
			res["choca_con"] = contra
			e -= dc * (maxf(e.dot(dc), 0.0) if contra._plantado() else float(Choques.reparto(float(choque["v"]), masa, contra.masa)["pierde"]))
		for v in [paso, Vector3(paso.x, 0.0, 0.0), Vector3(0.0, 0.0, paso.z)]:
			var vv: Vector3 = v
			if vv.length() < 0.0001:
				continue
			var destino: Vector3 = pos + vv
			if _puede_estar_desde(pos, destino, true, false):
				pos.x = destino.x
				pos.z = destino.z
				recorrido += Vector2(vv.x, vv.z).length()
				break
		var c: Vector2i = Terreno3D.celda_de(pos)
		if c != c_ini and Terreno3D.es_agua(c) and _es_agua_honda(c):
			res["hundira"] = true                      # `_ajustar_al_suelo` lo hunde en el mismo fotograma en que pisa el agua honda
			res["celda_agua"] = c
			break
		e = e.lerp(Vector3.ZERO, clampf(DECAIMIENTO_EMPUJE * dt, 0.0, 1.0))
	res["destino"] = pos
	res["recorrido"] = recorrido
	return res

## 28/10 · A2: qué le pasaría a este enemigo si este hechizo le diera AHORA (misma regla que `on_spell_hit` → `golpe`), sin aplicar nada. `dir` = hacia dónde viaja el golpe;
## `empuje_previo` = empuje que `Lanzador3D._golpear` aplica ANTES del golpe (viento, atracción): {dir, fuerza} o {}. Devuelve:
##   cubierto   el escudo de frente lo para: entonces `escudo` lleva su reacción (`Escudo3D.reaccion_a`) y el goblin no recibe nada de lo demás (salvo el empuje previo, que no pasa por el escudo)
##   + todo lo de `decidir_golpe` (mult, dano, mojado/quemando/congelado nuevos, avisos…)
##   empujes    [{v0, dir}] los empujones que recibiría (el previo y el del golpe);  empuje  el resultado de `prever_empuje` con todos juntos ({} si no hay)
##   cae_al_agua  true si el empuje lo mete en agua honda
func prever_golpe(hechizo: Hechizo, dir: Vector3, empuje_previo: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"cubierto": false, "escudo": "", "muerto": muerto, "curado": false, "mult": 1.0, "dano": 0.0, "avisos": [], "empujes": [], "empuje": {}, "cae_al_agua": false,
		"aturde": false, "vapor": false, "arco": false}
	if muerto or hechizo == null:
		return r
	var empujes: Array = []
	var d := Vector3(dir.x, 0.0, dir.z)
	if not empuje_previo.is_empty():
		var dp: Vector3 = empuje_previo["dir"]
		var vp: float = v0_de_empuje(float(empuje_previo["fuerza"]), false)
		empujes.append({"v0": vp, "dir": dp.normalized()})
	if escudo != null and is_instance_valid(escudo) and escudo.cubre(dir, hechizo):
		r["cubierto"] = true
		r["escudo"] = escudo.reaccion_a(hechizo)
	elif coraza != null and is_instance_valid(coraza) and coraza.cubre(dir, hechizo):
		r["cubierto"] = true                      # B1: la previsión enseña lo que le hará a la coraza, no al enemigo
		r["coraza"] = coraza.reaccion_a(hechizo)
	else:
		_dir_decision = dir                           # ELEMENTAL V2: la corteza delantera necesita saber de dónde viene el golpe
		var dec: Dictionary = decidir_golpe(hechizo)
		_dir_decision = Vector3.ZERO
		for k in dec:
			r[k] = dec[k]
		if not bool(dec["curado"]) and d.length() > 0.01 and hechizo.fuerza_golpe > 0.0:
			empujes.append({"v0": v0_de_empuje(hechizo.fuerza_golpe, float(dec["dano"]) > 0.0, float(dec["dano"]), float(dec["mult"]) > 1.0), "dir": d.normalized()})
	r["empujes"] = empujes
	if not empujes.is_empty():
		var vs: Array = []
		for em in empujes:
			vs.append((em["dir"] as Vector3) * float(em["v0"]))
		r["empuje"] = prever_empuje(vs)
		r["cae_al_agua"] = bool((r["empuje"] as Dictionary)["hundira"])
	return r

## ¿Está volando o levantándose tras un empujón? (no anda ni ataca; el escudo va con el cuerpo)
func en_empujado() -> bool:
	return _fase_empuje != FASE_NINGUNA

func fase_empuje() -> int:
	return _fase_empuje

## Arranca el vuelo si el empujón es fuerte, el modelo trae los clips y no estaba ya en ello (los empujones seguidos del gas no lo reinician).
func _empezar_empujado(d: Vector3, v0: float) -> void:
	if not EMPUJADO_ACTIVO or elemental or muerto or _fase_empuje != FASE_NINGUNA or v0 < EMPUJADO_V0_MIN:
		return
	if pj == null or not is_instance_valid(pj) or not pj.tiene_empujado():
		return
	if Balance.DERRIBO_FIRME and _t_firme > 0.0 and _empuje_ligero:
		return                     # 27/12 R2: firme: el empujón ligero lo mueve pero no lo tumba
	_fase_empuje = FASE_VOLANDO
	_t_fase_empuje = pj.duracion("empujado")
	_cancelar_ataque()
	_carga = 0.0
	_dir_previa = Vector3(sin(pj.rotation.y), 0.0, cos(pj.rotation.y))     # hacia dónde miraba: al levantarse vuelve a mirar ahí (mirada, y con ella el cono del escudo, no se toca)
	pj.mirar(-d, 1.0)             # el clip lo tira hacia atrás: de espaldas a donde va (de cara a quien lo empuja)
	anim_orden = ""
	pj.animacion_actual = ""      # que `jugar` no lo tome por «ya está puesto» si el último clip fue otro
	PlayLog.event("goblin_empujado", {"nombre": nombre, "v0": snappedf(v0, 0.1)})
	# Gamefeel lote 2: el polvo de la caída, hacia la mitad del clip de vuelo (cuando el cuerpo da en el suelo). Con hitstop o congelado el clip se para, el polvo no espera.
	if Sensacion3D.ACTIVA and is_inside_tree():
		var tw: Tween = create_tween()                 # un tween del nodo: si se libera antes, se va con él
		tw.tween_interval(maxf(_t_fase_empuje * 0.5, 0.05))
		tw.tween_callback(_polvo_caida)


## =====================================================================================================
##  Daño y efectos (la tabla de debilidades, heredada del 2D pero propia de este archivo)
## =====================================================================================================

## Las reacciones de `REACCIONES` que ESTE enemigo tiene de verdad (leído de `golpe`, `_ia` y `_ajustar_al_suelo`, no supuesto):
##   · quemado, congelado, electrocutado, empujado y cae_al_agua: todos (el elemental también; pesa: masa 3,3, su empuje se divide por ella).
##   · mojado y aturdido: todos MENOS el elemental. El agua no lo moja: lo cura y lo agranda (`_agua_elemental`); y `golpe`/`_ia` ignoran el aturdimiento
##     de un elemental (pesa demasiado). Decisión de diseño anterior a A3, que se respeta y se declara aquí.
func reacciones_soportadas() -> PackedStringArray:
	var r := PackedStringArray()
	for nombre in REACCIONES:
		if elemental and (nombre == "mojado" or nombre == "aturdido"):
			continue
		r.append(nombre)
	return r

## 29/10 · PASO DE LOS GOBLINS (Pablo eligió «más pausado»): el AVANCE de un goblin es el que hace que su clip de andar o correr vaya a ×PASO_GOBLIN con su zancada medida: v = PASO_GOBLIN · zancada / duración del clip,
## por modelo y por clip (guerrero: andar ≈ 0,49 u/s, correr ≈ 1,25). `v_base("walk")` es lo que antes era VEL_PATRULLA y `v_base("run")` lo que era VEL_PERSEGUIR; los demás enemigos (elemental…) siguen con esas dos constantes.
## El ritmo (RITMO_GOBLIN) ya no entra en el avance: queda para el resto de los clips (idle, ataque, lanzar…).
func v_base(clip: String) -> float:
	if arquero and clip == "run":
		return v_base("walk") * ARQUERO_PASO_MAX     # 6/12 (Pablo): el arquero no corre; su «correr» es andar algo más deprisa
	if _marcha != null:
		return _marcha.v_base(clip)          # 4/11: animal con marcha propia (MarchaCuadrupedo3D.PERFILES)
	if es_goblin and pj != null and is_instance_valid(pj):
		var d: float = pj.duracion(clip)
		var z: float = zancada_goblin(clip)
		if d > 0.0 and z > 0.0:
			# 5/12: perseguir más deprisa (CARRERA_GOBLIN); el clip de correr se acelera lo mismo porque su velocidad sale de `_v_avance` (`_animar`). Ni el chamán ni el andar.
			var carrera: float = CARRERA_GOBLIN if clip == "run" and pj.id != "goblin_chaman" else 1.0
			return PASO_GOBLIN * z / d * carrera
	return VEL_PERSEGUIR if clip == "run" else VEL_PATRULLA

## u por ciclo medidos del clip `clip` ("walk" o "run") de este goblin (los del guerrero si el modelo no está en la tabla); 0 si no es goblin.
func zancada_goblin(clip: String) -> float:
	if not es_goblin or pj == null:
		return 0.0
	return float((ZANCADA_GOBLIN.get(pj.id, ZANCADA_GOBLIN["goblin_warrior_chibi"]) as Dictionary).get(clip, 0.0))

## Velocidad (u/s) por encima de la cual un goblin usa `run` aunque su estado sea «andando»: la media geométrica entre su andar y su correr (mojado persigue a 0,75 · v_correr y sigue con `run`).
func umbral_correr() -> float:
	return sqrt(v_base("walk") * v_base("run"))

## 28/10: el ritmo de este enemigo (RITMO_GOBLIN si es de la familia goblin; 1 el elemental, el limo, el gólem y el resto).
func ritmo() -> float:
	return RITMO_GOBLIN if es_goblin else 1.0

## ᛒ suelo (18/11): ¿puede patinar ahora? Pequeño o mediano (`masa` ≤ MASA_MAX_PATINA), vivo, sin patinar ya ni estar en su agarre posterior, y no preso (congelado, enraizado).
func puede_patinar() -> bool:
	return not muerto and masa <= MASA_MAX_PATINA and patina <= 0.0 and _t_patina_inmune <= 0.0 and congelado <= 0.0 and enraizado <= 0.0

## ᛒ suelo: lo hace patinar `T_PATINA` s hacia `dir` (plano; sin dirección, hacia su objetivo o hacia donde mira). Devuelve si patinó (false si es grande o ya patina).
func patinar(dir: Vector3 = Vector3.ZERO) -> bool:
	if not puede_patinar():
		return false
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01 and objetivo != null and is_instance_valid(objetivo):
		d = Vector3(objetivo.position.x - position.x, 0.0, objetivo.position.z - position.z)
	if d.length() < 0.01:
		d = Vector3(mirada.x, 0.0, mirada.z)
	if d.length() < 0.01:
		d = Vector3(0.0, 0.0, 1.0)
	_dir_patina = d.normalized()
	patina = T_PATINA
	return true

func _rango_ataque() -> float:
	if _jefe_elem != null:
		return ELEM_RANGO * _k_puno() + _jefe_elem.rango_extra()      # 2/12 (Pablo, MS-206): con ella escondida tras una columna pega desde más lejos (ElementalJefe)
	var corte: Dictionary = _corte_arma()
	if not corte.is_empty():
		return float(corte["rango"])
	return ELEM_RANGO * _k_puno() if elemental else RANGO_ATAQUE

## La ficha de CORTE_ARMA del arma con que pega, o SIN_CORTE (el arquero, el elemental, el canouro y quien no lleve un arma de la tabla).
func _corte_arma() -> Dictionary:
	if elemental or arquero or _cv2 != null or pj == null or not is_instance_valid(pj):
		return SIN_CORTE
	return CORTE_ARMA.get(Equipo3D.arma_de_corte(pj.id), SIN_CORTE)
