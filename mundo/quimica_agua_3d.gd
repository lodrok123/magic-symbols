extends RefCounted
## QUÍMICA DEL AGUA (22/12/2026, docs/QUIMICA_ENTORNO_2026-12-21.md, «El agua»). Hasta hoy solo actuaba el agua LANZADA: la que corre, inunda o se derrama por la
## simulación (`AguaSim3D`) no apagaba ni mojaba nada, y salir ardiendo y meterse en el río no servía. Aquí está lo que mira el mapa cada TIC; lo que decide cada pieza al recibir
## un golpe está en su archivo. Las reglas y sus interruptores viven en `quimica_entorno_3d.gd` (REGLAS, `vale`).
##
##   agua_inunda     el agua que cubre SUELO NORMAL (≥ HONDO) apaga y moja lo que está encima o, si la pieza bloquea su casilla, pegado a ella. Los ríos, los cauces, los canales y los
##                   puentes no cuentan: un brasero en la orilla sigue encendido, y el agua en su sitio no es una inundación.
##   agua_empapa     quien arde y pisa agua se apaga (la jugadora y los enemigos), y el enemigo que la pisa queda mojado un momento: así no prende.
##   apagar_humea    apagar un fuego con agua, o enfriar lava, levanta vapor de verdad: 4 s de nube que corta la vista, como la caldera con `niebla=si` (Pablo, 15/12).
##   llama_seca      un brasero o una fogata encendidos secan antes el suelo, los setos, los barriles y los enemigos mojados que tienen al lado.
##   resina_flota    la resina que cae al agua flota ardiendo (`MANCHA`): la lleva la corriente, el agua lanzada la empuja en vez de apagarla y la tierra la hunde.
##
## COSTE: lo sano se mira por turnos (POR_TURNO piezas cada TIC), lo que arde siempre. Sin simulación de agua no se recorre nada de la inundación.

const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
const MANCHA = preload("res://objetos/mancha_resina_3d.gd")
const AGUA: RuneData = preload("res://nucleo/water_rune.tres")

const TIC: float = 0.25
const HONDO: float = 0.12               ## u de agua sobre el suelo a partir de las que inunda. La película de un hechizo (0,05) no llega
const POR_TURNO: int = 40
const EMPAPA_S: float = 1.0             ## s que sigue mojado el enemigo que sale del agua
const SECA_SUELO_X: float = 3.0         ## s de más que pierde el suelo mojado por cada segundo junto a la llama
const SECA_COSA_X: float = 2.0
const RADIO_SECA: float = 1.6           ## casillas
const VAPOR_VECINAS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static var _t: float = 0.0
static var _turno: int = 0


## El reloj, desde `Mundo3D._process`.
static func avanzar(delta: float, arbol: SceneTree) -> void:
	if arbol == null or not QUIMICA.activa:
		return
	_t += delta
	if _t < TIC:
		return
	_t = 0.0
	if Terreno3D.agua_sim != null and QUIMICA.vale("agua_inunda"):
		inundar(arbol)
	if QUIMICA.vale("agua_empapa"):
		empapar(arbol)
	if QUIMICA.vale("llama_seca"):
		secar(arbol)


# --- Dónde hay agua que no debería ---

## ¿Cubre el agua el suelo normal de `c`? No cuentan el río, el puente, el cauce ni el canal: ahí el agua está en su sitio.
static func agua_encima(c: Vector2i) -> bool:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) in ["~", "b"] or Terreno3D.es_cauce_seco(c) or Terreno3D.es_hueco_cauce(c) or Terreno3D.hielo_fisico(c):
		return false
	return sim.profundidad_casilla(c) >= HONDO


## Lo que bloquea su casilla es pared para la simulación: el agua nunca entra, se queda pegada. Por eso se miran las cuatro de al lado.
static func inundada(c: Vector2i) -> bool:
	if agua_encima(c):
		return true
	if not Terreno3D.bloqueada(c):
		return false
	for i in range(1, VAPOR_VECINAS.size()):
		if agua_encima(c + VAPOR_VECINAS[i]):
			return true
	return false


# --- agua_inunda ---

## Una mirada. Pública para las pruebas (`todo` = sin turnos).
static func inundar(arbol: SceneTree, todo: bool = false) -> void:
	var n: int = 0
	var punto := Vector3.ZERO
	var sanos: Array = []
	for o in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO) + arbol.get_nodes_in_group(Barril3D.GRUPO_BARRILES) + arbol.get_nodes_in_group(QUIMICA.GRUPO):
		if not is_instance_valid(o) or not (o is Node3D):
			continue
		if _arde(o):
			if inundada(Terreno3D.celda_de((o as Node3D).global_position)) and _apagar(o):
				n += 1
				punto = (o as Node3D).global_position
		elif _puede_empaparse(o):
			sanos.append(o)
	var cuantos: int = sanos.size() if todo else mini(POR_TURNO, sanos.size())
	for i in cuantos:
		var s: Node3D = sanos[(_turno + i) % sanos.size()]
		if inundada(Terreno3D.celda_de(s.global_position)):
			_golpe_de_agua(s)
			n += 1
			punto = s.global_position
	_turno = (_turno + cuantos) % maxi(1, sanos.size())
	QUIMICA._apuntar("agua_inunda", punto, n)
	_inundar_hierba()


static func _arde(o: Node) -> bool:
	if o is Reactivo3D:
		return (o as Reactivo3D).esta_ardiendo()
	if o is Barril3D:
		return (o as Barril3D).encendido and not (o as Barril3D).explotado
	return o.has_method("apagar_fuego") and o.has_method("esta_ardiendo") and bool(o.call("esta_ardiendo"))


## La leña y los barriles sanos y secos: los que el agua lanzada moja. A lo demás (brotes, receptores, flores) la inundación no le hace nada: su puzle pide regarlo a propósito.
static func _puede_empaparse(o: Node) -> bool:
	if o is Barril3D:
		return (o as Barril3D).puede_prender()
	return o is Reactivo3D and (o as Reactivo3D).can_burn() and (o as Reactivo3D).reaccion_a(AGUA) in ["moja", "crece", "reverdece"]


static func _apagar(o: Node) -> bool:
	if o.has_method("apagar_fuego"):
		return bool(o.call("apagar_fuego"))
	if o.has_method("spell_reacts") and not bool(o.call("spell_reacts", AGUA)):
		return false
	_golpe_de_agua(o as Node3D)
	return not _arde(o)


## Como un hechizo de agua, pero dejando en paz los datos globales del último hechizo de verdad.
static func _golpe_de_agua(o: Node3D) -> void:
	var antes: Vector3 = Lanzador3D.ultimo_impacto
	Lanzador3D.ultimo_impacto = o.global_position
	o.call("on_spell_hit", AGUA)
	Lanzador3D.ultimo_impacto = antes


## La hierba es del autómata de la maqueta. Solo se mira la que arde y sus vecinas (hay un tope de casillas encendidas): el frente que llega al agua se para.
static func _inundar_hierba() -> void:
	var m: Object = Lanzador3D.mundo_s
	if m == null or not is_instance_valid(m) or not m.has_method("_apagar_area") or not (m.get("_hf") is Dictionary) or not (m.get("_mojada") is Dictionary):
		return
	var hf: Dictionary = m.get("_hf")
	for c: Vector2i in hf.keys():
		if not hf.has(c) or (hf[c] as Dictionary).get("fx") == null:
			continue                                   # sin llamas: brotada o ya ceniza
		if agua_encima(c):
			m.call("_apagar_area", c, Terreno3D.centro_de(c, Terreno3D.y_pies(c)))
			continue
		for i in range(1, VAPOR_VECINAS.size()):
			var q: Vector2i = c + VAPOR_VECINAS[i]
			if agua_encima(q):
				(m.get("_mojada") as Dictionary)[q] = float(m.get("_reloj_hierba")) + float(m.get("T_MOJADA_S"))


# --- agua_empapa ---

static func empapar(arbol: SceneTree) -> void:
	var n: int = 0
	var punto := Vector3.ZERO
	var pj: Node = arbol.get_first_node_in_group("player")
	var j: Jugador3D = pj.get("jugador") as Jugador3D if pj != null and pj.get("jugador") is Jugador3D else null
	if j != null and j.esta_quemada() and (j.nadando or j.pisa_agua() or j.esta_mojada()):
		j._t_quemada = 0.0
		_humito(j)
		n += 1
		punto = j.global_position
	for e in arbol.get_nodes_in_group("combate3d"):
		var g: Combate3D = e as Combate3D
		if g == null or not is_instance_valid(g) or g.muerto or g.elemental or g.arde_siempre or g.congelado > 0.0:
			continue
		var c: Vector2i = Terreno3D.celda_de(g.global_position)
		if not Terreno3D.es_agua(c) and not agua_encima(c):
			continue
		if g.quemando > 0.0:
			g.quemando = 0.0
			g._reaccionar(Mundo3D.R_APAGADO_AGUA)
			_humito(g)
			n += 1
			punto = g.global_position
		g.mojado = maxf(g.mojado, EMPAPA_S)
	QUIMICA._apuntar("agua_empapa", punto, n)


static func _humito(o: Node3D) -> void:
	if o.get_parent() is Node3D:
		VfxReaccion3D.vapor(o.get_parent() as Node3D, o.global_position + Vector3(0.0, 0.7, 0.0), 1.3)
	Sfx.play(o, "agua")


# --- apagar_humea ---

## Vapor de verdad donde el agua acaba de apagar o enfriar algo: la casilla y las cuatro de al lado, con su nube visible. `quien` = lo apagado: un enemigo no levanta pantalla (ya humea en
## su casilla), porque mojar a uno que arde no puede dejar ciegos a los demás; tampoco su escudo (28/12: apagar la madera levantaba cinco casillas de humo que tapaban al goblin). Una casilla que ya humea (la caldera pone la suya) no se repite.
static func humear(punto: Vector3, quien: Node = null) -> bool:
	if quien is Combate3D or quien is Escudo3D or Terreno3D.estados == null or not Terreno3D.hay_mundo() or not QUIMICA.vale("apagar_humea"):
		return false
	var c: Vector2i = Terreno3D.celda_de(punto)
	if CalidadPresentacion.sin_vapor:                 # sin nube a la vista no hay pantalla que tape (estornudo del Gatipedro)
		return false
	if not Terreno3D.en_mapa(c) or Terreno3D.estados.tiene(c, EstadosSuelo3D.VAPOR):
		return false
	for d in VAPOR_VECINAS:
		var q: Vector2i = c + d
		if not Terreno3D.en_mapa(q) or Terreno3D.letra_de(q) == "#" or Terreno3D.altura_en(q) != Terreno3D.altura_en(c):
			continue
		Terreno3D.estados.mantener(q, EstadosSuelo3D.VAPOR)
		CoberturaVapor.marcar_pantalla(q)
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol != null and DisplayServer.get_name() != "headless":
		JarronCargado.nube_humo(arbol, Terreno3D.centro_de(c, punto.y - 0.5), Terreno3D.casilla * 1.2, EstadosSuelo3D.VAPOR_S - 1.6, VAPOR_COLORES)
	QUIMICA._apuntar("apagar_humea", punto, 1)
	return true

const VAPOR_COLORES: Dictionary = {"claro": Color(0.97, 0.98, 1.0), "sombra": Color(0.80, 0.86, 0.91), "viejo": Color(0.86, 0.90, 0.94), "opacidad": 0.8}


# --- llama_seca ---

static func secar(arbol: SceneTree) -> void:
	var llamas: Array[Vector3] = []
	for o in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(o) and o is Reactivo3D and (o as Reactivo3D).is_lit and (o as Reactivo3D).tiene_papel(Reactivo3D.P_FUENTE_FUEGO):
			llamas.append((o as Node3D).global_position)
	if llamas.is_empty():
		return
	var radio: float = RADIO_SECA * Terreno3D.casilla
	if Terreno3D.estados != null:
		for c: Vector2i in Terreno3D.estados.celdas(EstadosSuelo3D.MOJADA):
			var q: float = Terreno3D.estados.queda(c, EstadosSuelo3D.MOJADA)
			if q > TIC and not agua_encima(c) and _cerca(llamas, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), radio):
				Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true, Terreno3D.estados.intensidad(c, EstadosSuelo3D.MOJADA), maxf(0.05, q - SECA_SUELO_X * TIC))
	for o in arbol.get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if is_instance_valid(o) and o is Reactivo3D and (o as Reactivo3D).esta_mojado() and _cerca(llamas, (o as Node3D).global_position, radio):
			(o as Reactivo3D)._mojado_s = maxf(0.01, (o as Reactivo3D)._mojado_s - SECA_COSA_X * TIC)
	for b in arbol.get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if is_instance_valid(b) and b is Barril3D and (b as Barril3D).mojado_s > 0.0 and _cerca(llamas, (b as Node3D).global_position, radio):
			(b as Barril3D).mojado_s = maxf(0.01, (b as Barril3D).mojado_s - SECA_COSA_X * TIC)
	for g in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and g is Combate3D and (g as Combate3D).mojado > 0.0 and _cerca(llamas, (g as Node3D).global_position, radio):
			(g as Combate3D).mojado = maxf(0.01, (g as Combate3D).mojado - SECA_COSA_X * TIC)


static func _cerca(llamas: Array[Vector3], p: Vector3, radio: float) -> bool:
	for l in llamas:
		if Vector2(l.x - p.x, l.z - p.z).length() <= radio and absf(l.y - p.y) <= Terreno3D.ALTO_NIVEL * 0.75:
			return true
	return false


# --- resina_flota ---

## Resina en llamas que cae en `punto`: si hay agua, flota ardiendo. Devuelve false si ahí no hay agua (y entonces hace lo de siempre). La llama `JarronCargado.romper_en`.
static func verter_resina(arbol: SceneTree, punto: Vector3) -> bool:
	if arbol == null or Terreno3D.agua_sim == null or not QUIMICA.vale("resina_flota"):
		return false
	var c: Vector2i = Terreno3D.celda_de(punto)
	if not Terreno3D.es_agua(c) and not agua_encima(c):
		return false
	var m: Node3D = MANCHA.new()
	(arbol.current_scene if arbol.current_scene != null else arbol.root).add_child(m)
	m.call("caer", punto)
	QUIMICA._apuntar("resina_flota", punto, 1)
	return true
