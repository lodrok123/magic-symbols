@abstract
# HechizoVivo · eventos, finales y momentos de los glifos, con el catálogo de acciones (daño en área, hijos, estado de suelo, pulso).
extends "res://magia/hechizo_vivo/hechizo_vivo_formas.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _aplicar_materia_en_el_sitio(pos: Vector3, dir: Vector3) -> void
@abstract func _materializar_haz(origen: Vector3, dir: Vector3) -> int
@abstract func _estallar(dir: Vector3) -> void
@abstract func _t_estallido() -> float
@abstract func _celdas_en(pos: Vector3, dir: Vector3) -> Array

## Dispara un evento del Hechizo: sus acciones, en el orden fijo de `Hechizo.ordenar_acciones` (paso y orden de tabla del glifo que las puso; las que no vienen de un glifo,
## paso 1 y orden 0, van primero y entre sí en el orden de la lista). `radio_explosion` > 0 añade DESPUÉS de todas a `al_golpear` una explosión de ese radio con el daño del hechizo.
func disparar_evento(nombre: String, pos: Vector3, dir: Vector3, extra: Dictionary = {}) -> void:
	var acciones: Array = _ordenadas(h.eventos.get(nombre, []) as Array)
	if nombre == "al_golpear" and h.radio_explosion > 0.0:
		acciones.append({"accion": "danar_area", "radio": h.radio_explosion, "dano": h.dano})
	if acciones.is_empty():
		return
	eventos_vistos.append(nombre)
	for a in acciones:
		_accion(a as Dictionary, pos, dir, extra)

## Copia de una lista de acciones de un evento en el orden fijo. Una acción sin `paso` ni `orden` (la que se escribió a mano o la puso el laboratorio) vale `Sigils.PASO_DEFECTO` y orden 0.
func _ordenadas(lista: Array) -> Array:
	var r: Array = []
	for i in range(lista.size()):
		var a: Dictionary = (lista[i] as Dictionary).duplicate()
		a["paso"] = int(a.get("paso", Sigils.PASO_DEFECTO))
		a["orden"] = int(a.get("orden", 0))
		a["i"] = i
		r.append(a)
	return Hechizo.ordenar_acciones(r)

## El FINAL de un tramo: salta UNO de los tres eventos (`Hechizo.EVENTOS_FINAL`) y, antes que él, el momento «final» de los glifos con las casillas dadas (vacías = sin momento).
## `causa` = `motivo_fin` del proyectil, o «extincion» si acaba la vida de lo que nace quieto. Un segundo final del mismo hechizo se ignora (`_final_hecho`).
func _disparar_final(evento: String, causa: String, pos: Vector3, dir: Vector3, celdas: Array) -> void:
	if _final_hecho:
		return
	_final_hecho = true
	finales_vistos.append(evento)
	if h.profundidad == 0 and not celdas.is_empty() and not h.acciones_en_fin(causa).is_empty():
		_momento(Sigils.MOMENTO_FINAL, celdas, causa)
	disparar_evento(evento, pos, dir, {"causa": causa})      # C3: la causa viaja con el final (el hijo de «al impactar» no nace al recoger un proyectil que vuelve)

## ᛃ sin flecha (31/10): el ECO. El mismo `Hechizo` vuelve a golpear donde impactó: su materia (`_aplicar_materia_en_el_sitio`) y su daño en el área que ocupa (`_danar_area`).
## Al lanzador solo le hiere `golpea_lanzador`, como siempre.
func _eco_de_retorno(origen: Vector3, dir: Vector3) -> void:
	if lanz == null or not lanz.is_inside_tree():
		return
	ecos_de_retorno += 1
	if h.haz:
		_materializar_haz(origen, dir)          # el haz golpea en TODO su recorrido: el eco es otro haz igual (dibujo, sonido, estados y un golpe a cada uno)
		return
	_aplicar_materia_en_el_sitio(origen, dir)
	_danar_area(maxf(maxf(float(g.get("x", 0.0)), float(g.get("z", 0.0))), 0.5), h.dano, origen, dir)

## Lo que NACE QUIETO se extingue al acabar su vida (`persiste` + `permanencia`, o lo que dura el haz o el viaje del volumen): ahí saltan `al_expirar` y el momento «final» de los glifos
## (los de momento «final» o «extincion»), con las casillas del volumen. Un proyectil no pasa por aquí: su final lo dispara `_terminar`.
func _programar_extincion(origen: Vector3, dir: Vector3) -> void:
	if proyectil:
		return
	if h.estalla and h.profundidad == 0 and not seco:
		# 3/11 · R5 (decisión de Pablo: «ᚷ + agua = explosión»): el volumen líquido que ha crecido ESTALLA al acabar su vida (lo que dibuja `AguaToy.area_al_impactar`): daño en área de su tamaño final
		_despues(h.retardo + _t_estallido(), func() -> void: _estallar(dir))
	if h.retorna and not h.viaja and not h.orbita and h.profundidad == 0 and not seco:
		# 31/10 (REV 01, ᛃ sin flecha): al acabar (el haz es instantáneo: al nacer; el volumen quieto, al expirar) y RETORNO_ECO_S después, el impacto se repite en su sitio (`_eco_de_retorno`)
		# 3/11 (R2/R3): lo que viaja ya VUELVE (`eventos_de`) y lo que orbita ya da vueltas (`_materializar_orbita`): el eco es solo para el ᛃ sin camino ni copias
		var hasta_r: float = 0.0 if h.haz else maxf(h.persiste, 0.0) + h.permanencia
		_despues(maxf(hasta_r, 0.0) + RETORNO_ECO_S, func() -> void: _eco_de_retorno(origen, dir))
	var momento: bool = h.profundidad == 0 and not h.glifos.is_empty() and not h.acciones_en_fin("extincion").is_empty()
	if not momento and not h.eventos.has("al_expirar"):
		return
	# §0.3: lo que viaja expira al llegar + `permanencia`; lo que nace quieto, a `persiste` + `permanencia`
	var hasta: float = (Hechizo.HAZ_DURA_S if h.haz else (_t_viaje if h.viaja else maxf(h.persiste, 0.0))) + h.permanencia
	if h.orbita:
		hasta = _vida_orbita                              # 3/11 (R3): los orbes viven lo que dura la órbita
	_despues(maxf(hasta, 0.0), func() -> void: _disparar_final("al_expirar", "extincion", origen, dir, _celdas_del_momento(origen) if momento else []))


## =====================================================================================================
##  MOMENTO DE EJECUCIÓN (23/10, Pulso resonante fase 2; PLAN_PULSO_RESONANTE §10 bis, GLIFOS_RECETA §2.4 bis)
## =====================================================================================================
## Los glifos con `accion` (hoy ᚱ) hacen algo en el punto de la vida del hechizo que dice su dato `momento` (resuelto con `Hechizo.momento_de`):
##   inicio    al nacer el volumen (`crear`), una vez
##   continuo  mientras vive, cada `Sigils.PERIODO_MIN_CONTINUO_S` (o su `intervalo`, si es mayor), con tope `Sigils.MAX_DISPAROS_CONTINUOS`; el primero, al nacer
##   final     al acabarse: un proyectil, al pararse (alcance, choque, suelo, golpe); lo que nace quieto, al acabar su vida (persiste + permanencia, o el tiempo del haz).
##             H2 (29/10): el final son TRES eventos (`al_impactar`: lo paró un golpe · `al_detenerse`: se paró sin golpear · `al_expirar`: se extingue lo que nace quieto) y un hechizo dispara UNO por
##             tramo (`_disparar_final`). Un glifo con `momento` «final» actúa en los tres; con «impacto», «detencion» o «extincion», solo en el suyo (`Hechizo.acciones_en_fin`).
##             En la ida y vuelta de `retorna` solo cuenta el final de la VUELTA: al acabar la ida el proyectil da la vuelta (`_fin_de_ida`) y no dispara nada; el de la vuelta (motivo «retorno» al recogerse,
##             o el que sea si choca) es el único, sin momento «final» si es «retorno» (el pulso no sale al volver a la mano).
## UN SOLO DESPACHADOR Y UN SOLO CATÁLOGO: `_momento` no tiene catálogo propio, llama a `_accion` con {accion, celdas} y `Hechizo.ACCIONES` (que incluye `emitir_pulso`) es el único. Un solo orden:
## las acciones de un momento salen en el de `Hechizo.acciones_en` / `acciones_en_fin` (el `paso` de cada glifo y la tabla), y las de un evento en el de `Hechizo.ordenar_acciones` (`_ordenadas`), no en el de dibujo.
## SIN REENTRADAS: «inicio» y «final» disparan una vez por hechizo, y mientras corren las acciones de un momento (`_en_momento`) ningún otro momento de este hechizo puede dispararse. Un hijo (`crear_hijo`)
## no repite los efectos de su padre. Los demás glifos (flecha, barrera, repetición, rebote, crecer, permanencia) no tienen `accion`: su `momento` describe lo que ya hacen dentro del ciclo de vida.

## Programa los momentos «inicio», «continuo» y «final» de un hechizo que acaba de nacer (el «final» no: lo dispara `_terminar` en un proyectil y `_programar_extincion` en lo que nace quieto).
func _arrancar_momentos(origen: Vector3, dir: Vector3) -> void:
	if h.profundidad > 0 or h.glifos.is_empty():
		return
	var celdas: Array = _celdas_del_momento(origen)
	if not h.acciones_en(Sigils.MOMENTO_INICIO).is_empty():
		_momento(Sigils.MOMENTO_INICIO, celdas)
	var continuas: Array = h.acciones_en(Sigils.MOMENTO_CONTINUO)
	if not continuas.is_empty():
		var vida: float = _vida_continua()
		var periodo: float = maxf(h.intervalo, Sigils.PERIODO_MIN_CONTINUO_S)
		var n: int = mini(1 + int(floorf(vida / periodo)), Sigils.MAX_DISPAROS_CONTINUOS)
		for k in range(n):
			if k == 0:
				_momento(Sigils.MOMENTO_CONTINUO, celdas)
			else:
				_despues(float(k) * periodo, func() -> void: _momento(Sigils.MOMENTO_CONTINUO, _celdas_del_momento(origen)))

## ᚱ con una materia SÓLIDA (hielo, tierra) y el volumen bajo los pies de quien lanza (24/10, fase 3): el bloque no se puede levantar donde está la jugadora (`casillas` = 0), pero el glifo no
## tiene por qué quedarse mudo: el pulso sale UNA vez desde esas casillas, sea cual sea su momento (el periodo del continuo no tiene sentido sin un volumen que dure). Sin esto, ᚱ + hielo
## no hacía nada si no se le añadía una flecha, y las estatuas de C1 (que piden hielo) no se podían hacer con el glifo solo.
func _pulso_sin_volumen(origen: Vector3) -> void:
	var celdas: Array = _celdas_del_momento(origen)
	for momento in [Sigils.MOMENTO_INICIO, Sigils.MOMENTO_CONTINUO, Sigils.MOMENTO_FINAL]:
		if not _acciones_del(momento, "extincion").is_empty():
			_momento(momento, celdas)
			return

## Cuánto vive lo que nace quieto (s) para los disparos continuos: su `persiste` + `permanencia` (con el suelo de la solidez), sin pasar del límite global. Un proyectil vive lo que viaje.
func _vida_continua() -> float:
	var v: float = h.persiste + h.permanencia
	if h.solidez > 0.0:
		v = maxf(v, VIDA_MIN_SOLIDEZ_V2)
	if proyectil:
		v = maxf(_max_recorrido / maxf(h.velocidad * Terreno3D.casilla, 0.001), 0.0)
	return clampf(v, 0.0, Hechizo.LIM_VIDA_S)

## Las casillas de las que sale un efecto de momento: las del volumen que nació; un proyectil, las que ocupa donde está; sin ninguna, la del origen.
func _celdas_del_momento(origen: Vector3) -> Array:
	if proyectil:
		return _celdas_en(p, v.normalized() if v.length() > 0.001 else Vector3.RIGHT)
	if not _celdas_volumen.is_empty():
		return _celdas_volumen
	return [Terreno3D.celda_de(origen)]

## Las acciones de glifo de un momento: «final» incluye las del momento fino de `causa` (`Hechizo.acciones_en_fin`).
func _acciones_del(momento: String, causa: String) -> Array:
	return h.acciones_en_fin(causa) if momento == Sigils.MOMENTO_FINAL else h.acciones_en(momento)

## Dispara las acciones de un momento (ver arriba) por el despachador único `_accion`. Devuelve cuántas hizo. `causa` solo importa en «final» (por defecto, la extinción).
func _momento(momento: String, celdas: Array, causa: String = "extincion") -> int:
	if _en_momento or h.profundidad > 0:
		return 0
	if momento != Sigils.MOMENTO_CONTINUO:
		if _momento_hecho.has(momento):
			return 0
		_momento_hecho[momento] = true
	var hechas: int = 0
	_en_momento = true
	for a in _acciones_del(momento, causa):
		if not Hechizo.ACCIONES.has(String(a["accion"])):
			continue                                          # los datos nunca rompen el juego
		if _accion({"accion": String(a["accion"])}, p, Vector3.RIGHT, {"celdas": celdas}):
			hechas += 1
		momentos_vistos.append({"momento": momento, "glifo": String(a["glifo"]), "accion": String(a["accion"]), "t": reloj_vida})
	_en_momento = false
	return hechas

## ᚱ: suelta un Pulso3D desde las casillas dadas, con el elemento de la receta (sin elemento, el azul claro del base) y `resuena` casillas de alcance. Es del jugador.
func _soltar_pulso(celdas: Array) -> bool:
	var alcance: int = int(roundf(h.resuena))
	if alcance <= 0 or celdas.is_empty() or lanz == null or not lanz.is_inside_tree():
		return false
	var cont: Node = lanz.mundo if lanz.mundo != null else lanz
	pulsos_soltados.append(Pulso3D.emitir(cont, celdas, elemento, alcance, null, Callable(), true))
	if not seco and elemento=="fuego" and Engine.has_meta("can_lab") and Engine.get_meta("can_lab").level >= 2: Engine.get_meta("can_lab").pulse(celdas,alcance)
	return true

## El despachador único y el catálogo cerrado de acciones (`Hechizo.ACCIONES`), para los eventos y para los momentos de los glifos. Una acción que no está en él se ignora: los datos nunca rompen el juego.
## Devuelve si hizo algo (solo `emitir_pulso` puede no hacerlo: sin alcance, sin casillas o sin mundo).
func _accion(a: Dictionary, pos: Vector3, dir: Vector3, extra: Dictionary) -> bool:
	match String(a.get("accion", "")):
		"danar_area":
			_danar_area(float(a.get("radio", 1.0)), float(a.get("dano", h.dano)), pos, dir)
		"crear_hijo":
			_crear_hijo(a, pos, dir, extra)
		"estado_suelo":
			_estado_suelo(String(a.get("estado", elemento)), float(a.get("radio", 0.0)), pos)
		"sonido":
			lanz._sonar_fase_v2(String(a.get("nombre", "impacto")), elemento, "", pos)
		"vfx":
			lanz.vfx_hechizo.emit(String(a.get("nombre", "")), pos, elemento)
		"emitir_pulso":
			return _soltar_pulso(extra["celdas"] as Array if extra.has("celdas") else _celdas_del_momento(pos))
		_:
			return false
	return true

## Daño en área: a cada enemigo y reactivo a menos de `radio` casillas de `pos` le llega el golpe del elemento con ese `dano` (estados y empuje radial incluidos);
## al lanzador, solo si `golpea_lanzador`.
func _danar_area(radio: float, dano: float, pos: Vector3, dir: Vector3) -> void:
	var alcance: float = radio * Terreno3D.casilla
	var hd: Hechizo = h.copiar()
	hd.dano = dano
	hd.eventos = {}
	for grupo in ["combate3d", "reactivo3d"]:
		for obj in lanz.get_tree().get_nodes_in_group(grupo):
			if fuera_de_juego(obj):
				continue
			var c: Vector3 = (obj as Node3D).global_position + Vector3(0.0, CENTRO_ENEMIGO_U, 0.0)
			var plano: Vector3 = c - pos
			plano.y = 0.0
			if plano.length() > alcance + RADIO_ENEMIGO_U or absf(c.y - pos.y) > alcance + VENTANA_Y_U + RADIO_ENEMIGO_U:
				continue
			var radial: Vector3 = plano.normalized() if plano.length() > 0.01 else dir
			lanz._golpear(obj, data, radial, (obj as Node3D).global_position, 0, false, pos, hd)
	if h.golpea_lanzador and lanz.jugador != null and is_instance_valid(lanz.jugador) and lanz.jugador.has_method("recibir_dano"):
		var al_j: Vector3 = lanz.jugador.global_position - pos
		al_j.y = 0.0
		if al_j.length() <= alcance + RADIO_ENEMIGO_U:
			lanz.jugador.call("recibir_dano", dano, pos)
			if elemento == "viento":
				VfxToyJuego.aura_viento(lanz.jugador, 0.85)

## Hijos: `cuantos` copias del hechizo (con `cambios` encima y SIN eventos, salvo que los traigan en «eventos»), repartidas en un abanico de `abanico` grados
## alrededor de la dirección. Profundidad ≤ Hechizo.MAX_PROFUNDIDAD y ≤ Hechizo.MAX_VIVOS vivos por lanzamiento. No repiten el golpe del padre.
func _crear_hijo(a: Dictionary, pos: Vector3, dir: Vector3, extra: Dictionary) -> void:
	if h.profundidad >= Hechizo.MAX_PROFUNDIDAD:
		return
	if (a.get("salvo", []) as Array).has(String(extra.get("causa", ""))):
		return                                         # C3: «salvo» = causas de fin con las que este hijo NO nace (retorno: el proyectil vuelve a la mano)
	var cuantos: int = maxi(int(a.get("cuantos", 1)), 1)
	var abanico: float = float(a.get("abanico", 0.0))
	var ya: Dictionary = golpeados.duplicate()
	if extra.has("obj") and is_instance_valid(extra["obj"]):
		ya[(extra["obj"] as Object).get_instance_id()] = true
	var d0: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	for i in range(cuantos):
		if linaje.vivos >= Hechizo.MAX_VIVOS:
			break
		var hijo: Hechizo = _hijo_de_pagina(a) if a.has("glifos_hijo") else h.copiar()
		if hijo == null:
			continue
		if not a.has("glifos_hijo"):
			hijo.eventos = {}
		hijo.profundidad = h.profundidad + 1
		if not a.has("glifos_hijo"):
			hijo.con(a.get("cambios", {}) as Dictionary)
		var grados: float = 0.0 if cuantos == 1 else lerpf(-abanico * 0.5, abanico * 0.5, float(i) / float(cuantos - 1))
		var d: Vector3 = d0.rotated(Vector3.UP, deg_to_rad(grados))
		HechizoVivo.crear(hijo, pos + d * DESPLAZA_HIJO_U, d, lanz, linaje, ya, manual)

## C3 (6/11/2026) · el hijo del glifo «al impactar» (⧖ `retardo` entre dos formas; ver `Hechizo.DISPARADOR`): NO es una copia del padre con cambios, es la SIGUIENTE forma de la página, construida desde sus glifos (`glifos_hijo`, con su
## orden de dibujo) y con el elemento del padre: la flecha + ⧖ + barrera deja una BARRERA, no una flecha gruesa. Hereda del padre la potencia (sobrecarga) y la proporción del pigmento de daño (el
## `dano *= mult_dano` del lanzador se aplica después de construir; sin esto el hijo saldría sin pigmento). Su coste de tinta no se cobra aparte: lo paga el padre con `Dano.K_HIJO`.
func _hijo_de_pagina(a: Dictionary) -> Hechizo:
	var hijo: Hechizo = Hechizo.construir(h.fuente, a["glifos_hijo"] as Dictionary, h.calidad, false, a.get("orden_hijo", []) as Array)
	if hijo == null:
		return null
	hijo.potencia = h.potencia
	hijo.haz_de_jugadora = h.haz_de_jugadora        # 27/12: el hijo de un hechizo de la jugadora sigue siendo suyo (`HAZ_CORTO`)
	if Dano.tiene_tabla(h.elemento):
		var base: float = Dano.base_elemental(h._contar_glifos_dano(), h.elemento)
		if base > 0.0:
			hijo.dano *= h.dano / base
	return hijo

## Marca el suelo con el estado de un elemento en un círculo de `radio` casillas (0 = solo la casilla de `pos`).
func _estado_suelo(estado_: String, radio: float, pos: Vector3) -> void:
	var c0: Vector2i = Terreno3D.celda_de(pos)
	var r: int = int(ceilf(radio))
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if Vector2(dx, dy).length() <= radio + 0.001:
				_marcar(estado_, c0 + Vector2i(dx, dy))


## ---------------------------------------------------------------------------------------------------
##  El proyectil
## ---------------------------------------------------------------------------------------------------
