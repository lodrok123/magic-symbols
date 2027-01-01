@abstract
# HechizoVivo · zonas con pulsos: abre la zona de plasma, gas o campo y hace lo que toca en cada pulso.
extends "res://magia/hechizo_vivo/hechizo_vivo_eventos.gd"

## PLASMA: una zona que hiere mientras dura (`persiste` s) y deja su estado de suelo (`deja`). Prende lo que arda: los reactivos (Reactivo3D) de
## sus casillas reciben el golpe del elemento UNA vez. Quien entra recibe el golpe entero; luego, un pulso de `dano_periodico` × `intervalo` cada `intervalo`.
func _materia_plasma(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)

## GAS: un campo de empuje durante `persiste` s; cada pulso empuja a quien esté dentro con `FUERZA_EMPUJE × empuje` por segundo.
func _materia_gas(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)

## CAMPO: ralentiza durante `persiste` s lo que esté dentro (el `lento` de Combate3D).
func _materia_campo(ctx: Dictionary) -> int:
	return _abrir_zona(ctx)

## Abre la zona de un estado con pulsos (plasma, gas, campo): la vida es `persiste` y cada pulso llama al de PULSO_V2. Devuelve las casillas.
func _abrir_zona(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = lanz
	z.ajena = linaje != null and linaje.ajeno
	if h.muro_geo:
		z.set_meta("muro_movil_b", h.viaja)
		z.set_meta("muro_geo", true)   # Distinguir la pared del toque en el encuentro del Canouro.
	z.sin_dano_propio = h.muro_geo or h.toque          # 27/11 (experimental: muro por geometría): el muro que lanzas no te quema a ti. 7/12/2026 (Pablo: «revisa que el fuego propio no dañe»): el TOQUE básico tampoco, ni cuando nace a tus pies (pared delante) ni si entras en su casilla
	z.rune = rune
	z.elemento = String(ctx["elemento"])
	z.dir = ctx["dir"]
	z.origen = ctx["origen"]
	z.vida = maxf(_vida(ctx, 0.0), h.intervalo)
	z.intervalo = h.intervalo
	z.dano_periodico = h.dano_periodico
	if h.toque:
		z.set_meta("toque", true)
		# 27/12/2026 (MS-1020): una zona solo lleva la runa, así que su golpe de entrada es el de un hechizo sin glifos y la Carga no pegaría más. El toque cargado guarda su Hechizo para ese golpe (`pulso_plasma`).
		if h.glifos.has("retardo"):
			var cargado: Hechizo = h.copiar()
			cargado.eventos = {}
			z.set_meta("toque_cargado", cargado)
	z.set_meta("gesto", Materia.gesto(h))
	if Lanzador3D.MuroFuego.aplica(h) and not bool(ctx.get("impacto", false)):
		var pie := z.origen
		pie.y = float(ctx.get("suelo_muro", pie.y))
		z.muro = Lanzador3D.MuroFuego.new(h, pie, z.dir)
	z.metodo_pulso = String(PULSO_V2.get(String(ctx["estado"]), ""))
	z.tocados = ctx["tocados"]                              # compartido con el resto de tandas del hechizo: el golpe entero llega una vez
	if linaje != null:
		z.llama = linaje.llama                              # 27/12 R1
	z.set_meta("ligero", Combate3D.golpe_ligero(h))         # 27/12 R2/R5: para el empujón de los pulsos de gas
	for c in ctx["celdas"]:
		z.celdas[c] = true
		if rune.deja != "" and z.muro != null:
			z._marcas[c] = true
		elif rune.deja != "":
			_marcar(z.elemento, c as Vector2i)    # el estado de suelo (quemado…) se marca al nacer, una vez por casilla
	var l: Lanzador3D = lanz                               # el callback no puede capturar `self` (este nodo se borra al acabar sus eventos) ni el lanzador (puede morir antes que la zona)
	l.mundo.add_child(z)
	l._zonas_v2.append(z)
	SonidoPersistencia3D.registrar(z, z.elemento, linaje)
	z.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), z))
	if bool(ctx.get("impacto", false)):
		# la zona nace al PARARSE el proyectil: quien ya recibió su golpe no cobra además el pulso periódico en el mismo instante (sí los siguientes, si sigue dentro)
		var dp: float = z.dano_periodico
		z.dano_periodico = 0.0
		z.pulso()
		z.dano_periodico = dp
	else:
		z.pulso()                                          # el primer pulso es al nacer
	return (ctx["celdas"] as Array).size()

## Lo que hace una zona en cada pulso: la ZonaV2 pide aquí el método de su estado (PULSO_V2).
static func pulsar(metodo: String, lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	match metodo:
		"pulso_plasma":
			pulso_plasma(lanzador, z)
		"pulso_gas":
			pulso_gas(lanzador, z)
		"pulso_campo":
			pulso_campo(lanzador, z)

## PULSO DE PLASMA: el golpe entero a quien entra (los reactivos arden una vez); a los que siguen dentro, un trozo del daño.
static func _en_plasma(l: Lanzador3D, z: Lanzador3D.ZonaV2, grupo: String) -> Array:
	if z.muro == null:
		return nodos_en(l, grupo, z.celdas)
	var dentro: Array = []
	for n in l.get_tree().get_nodes_in_group(grupo):
		if not n is Node3D or fuera_de_juego(n):
			continue
		var radio := 0.0
		var alto := 0.0
		if n is Combate3D:
			radio = n._radio_cuerpo()
			alto = n.altura
		elif n is Reactivo3D and is_instance_valid(n._forma_cuerpo) and n._forma_cuerpo.shape is BoxShape3D:
			var caja := (n._forma_cuerpo.shape as BoxShape3D).size
			radio = minf(caja.x, caja.z) * 0.5
			alto = caja.y
		if z.toca_muro(n.global_position, radio, alto):
			dentro.append(n)
	return dentro

static func pulso_plasma(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2, solo_cuerpos: bool = false) -> void:
	if z.muro != null and z.tramo <= 0.0:
		return
	if not solo_cuerpos:
		_objetos_plasma(lanzador, z)
		if z.muro != null:
			return
	var d: Vector3 = z.dir
	for e in _en_plasma(lanzador, z, "combate3d"):
		if not is_instance_valid(e) or bool(e.get("muerto")):
			continue
		if z.muro != null:
			var id: int = e.get_instance_id()
			if z.edad < float(z._siguiente.get(id, 0.0)):
				continue
			z._siguiente[id] = z.edad + z.intervalo - 0.00001
		if z.tocados.has(e.get_instance_id()):
			# El impacto que el escudo paró deja su zona, y sus pulsos entran por aquí directos a `receive_damage` (no por `on_spell_hit`): sin esta
			# consulta el escudo ardiendo no protegía de su propio campo de llamas (el goblin perdía 10 cada 0,25 s). Si el escudo cubre de frente, no hay daño.
			if e.has_method("escudo_cubre") and bool(e.call("escudo_cubre", d)):
				continue
			# E1 (28/10): el limo teñido de ESTE elemento no se quema en su propia llama (si ya es grande, le cura).
			if e.has_method("absorbe_pulso") and bool(e.call("absorbe_pulso", z.elemento, z.dano_periodico * z.intervalo)):
				continue
			var r_pulso: float = float(e.call("multiplicador", z.elemento)) if e.has_method("multiplicador") else 1.0       # 29/10 (DANO_Y_TINTA): el daño continuo pasa por R, no por la defensa
			_quemar(z, e, Dano.continuo(z.dano_periodico * z.intervalo, r_pulso))
		else:
			z.tocados[e.get_instance_id()] = true
			if z.has_meta("muro_geo") and z.elemento == "fuego" and e is Node3D:
				preload("res://presentacion/vfx/impactos_demo_b.gd").emitir(lanzador.mundo, z.elemento, (e as Node3D).global_position + Vector3.UP * 0.65, d, preload("res://presentacion/vfx/impactos_demo_b.gd").Tipo.MOVIL if z.get_meta("muro_movil_b", false) else preload("res://presentacion/vfx/impactos_demo_b.gd").Tipo.FIJO)
			lanzador._golpear(e, z.rune, d, (e as Node3D).global_position, 0, false, z.origen, (z.get_meta("toque_cargado") as Hechizo) if z.has_meta("toque_cargado") else null)      # 27/12/2026 (MS-1020)
	if z.dano_periodico > 0.0 and not z.ajena and not z.sin_dano_propio:
		var quitado: float = golpe_propio(lanzador, z.celdas, z.elemento, z.edad, not z.avisada_jugadora)
		if quitado > 0.0:
			z.avisada_jugadora = true

## 27/12: el daño de un pulso de plasma a un enemigo. R1: la llama con tope (`LLAMA_TOPE` por enemigo y lanzamiento; no los jefes). R2: con `DERRIBO_FIRME` es daño continuo (no corta, y huye del fuego).
static func _quemar(z: Lanzador3D.ZonaV2, e: Node, puntos: float) -> void:
	var llama: bool = z.elemento == "fuego" or z.elemento == "magma"
	var con_tope: bool = llama and Balance.LLAMA_CON_TOPE and e.has_method("llama_con_tope") and bool(e.call("llama_con_tope"))
	var id: int = e.get_instance_id()
	var antes: float = 0.0
	if con_tope:
		var queda: float = Balance.LLAMA_TOPE - float(z.llama.get(id, 0.0))
		if queda <= 0.001:
			return
		puntos = minf(puntos, queda / maxf(float(e.call("factor_llama")), 0.001))
		antes = float(e.get("health"))
	var continua: bool = llama and Balance.DERRIBO_FIRME and e.has_method("llama_continua") and bool(e.call("llama_continua"))
	if continua:
		e.set("_dano_continuo", true)
	e.call("receive_damage", puntos)
	if continua:
		e.set("_dano_continuo", false)
	if con_tope:
		z.llama[id] = float(z.llama.get(id, 0.0)) + maxf(0.0, antes - float(e.get("health")))      # solo cuenta lo que se aplica

static func _objetos_plasma(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	var d: Vector3 = z.dir
	# 28/10 (Gruta Batida): también lo inflamable que no es Reactivo3D (la cuerda que sostiene un puente, un barril): la llama que nace encima lo prende.
	var objetos: Array = _en_plasma(lanzador, z, "reactivo3d")
	for grupo in [Reactivo3D.GRUPO_ARDE, GRUPO_TOCABLE]:
		for obj in _en_plasma(lanzador, z, grupo):
			if not objetos.has(obj) and obj.has_method("on_spell_hit"):
				objetos.append(obj)
	for obj in objetos:
		if z.tocados.has(obj.get_instance_id()):
			continue
		z.tocados[obj.get_instance_id()] = true
		_golpe_de_zona(lanzador, z, obj, d)

## 21/12: el golpe de una zona a un objeto. La zona no lleva el Hechizo, solo su forma (meta `gesto`, `_abrir_zona`): se deja dicha para que el objeto la lea (`Lanzador3D.gesto_del_golpe`).
static func _golpe_de_zona(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2, obj: Node, d: Vector3) -> void:
	Lanzador3D.ultimo_gesto = String(z.get_meta("gesto", ""))
	lanzador._golpear(obj, z.rune, d, (obj as Node3D).global_position, 0, false, z.origen)
	Lanzador3D.ultimo_gesto = ""

## PULSO DE GAS: empuja con `empuje` (0-1) × FUERZA_EMPUJE por segundo, en la dirección de la mirada. Los reactivos (no los enemigos: ya se empujan
## aquí) reciben el golpe del elemento una vez.
static func pulso_gas(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	var sopla: bool = Materia.sopla(Materia.de(z.rune))
	for e in nodos_en(lanzador, "combate3d", z.celdas):
		if e.has_method("push"):
			e.set("_empuje_ligero", bool(z.get_meta("ligero", true)))      # 27/12 R2/R5
			e.call("push", z.dir, Lanzador3D.FUERZA_EMPUJE * z.rune.empuje * z.intervalo)
			e.set("_empuje_ligero", false)
			if sopla:
				VfxToyJuego.aura_viento(e, maxf(0.65, z.intervalo + 0.22))
	for obj in nodos_en(lanzador, "reactivo3d", z.celdas) + nodos_en(lanzador, GRUPO_TOCABLE, z.celdas):
		if z.tocados.has(obj.get_instance_id()):
			continue
		z.tocados[obj.get_instance_id()] = true
		_golpe_de_zona(lanzador, z, obj, z.dir)

## PULSO DE CAMPO: ralentiza (el `lento` de Combate3D dura un poco más que el pulso, así no parpadea entre uno y otro).
static func pulso_campo(lanzador: Lanzador3D, z: Lanzador3D.ZonaV2) -> void:
	for e in nodos_en(lanzador, "combate3d", z.celdas):
		e.set("lento", maxf(float(e.get("lento")), z.intervalo * 2.0))
