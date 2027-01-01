extends RefCounted
## QUÍMICA DEL ENTORNO (21/12/2026, docs/QUIMICA_ENTORNO_2026-12-21.md): las reglas que cruzan dos sistemas que ya existían y no se hablaban. Aquí no hay
## elementos ni estados nuevos: solo «esto que arde toca esto que prende». Sin nodos; se usa con `preload` (sin class_name, para no obligar a reimportar).
##
## REGLAS (cada una se puede apagar suelta con `apagadas`; `activa` = false las apaga todas y el juego queda como antes del 21/12):
##   tabla_manda       seto, tronco y barril responden lo que dice la tabla de su material (`Materia.reaccion`): decisión de Pablo del 17/12 (R2). La aplican
##                     `Reactivo3D._tabla_manda` y `Barril3D.reaccion_a`.
##   llama_prende_gas  una llama del mapa (seto ardiendo, brasero o fogata encendidos) o un enemigo que arde prenden la nube de veneno que los cubre.
##   gas_prende        la nube que arde prende lo inflamable, los barriles, las mechas y los enemigos que cubre (a la jugadora no: ya la envenena).
##   explosion_prende  la explosión del barril prende lo inflamable, el gas y la hierba de su radio (antes solo rompía y hería).
##   choque_muros      el muro agrietado normal también sufre el choque térmico (fuego y después agua o frío): vale por CHOQUE_GOLPES golpes de tierra.
##   fuego_cuece       22/12: la hierba y los arbustos que arden también alcanzan a las piezas del grupo GRUPO que tienen al lado: la seta se asa, las ramas dan
##                     carbón, la resina arde, la caja prende, la colmena se quema. Antes el incendio las rodeaba sin tocarlas.
##   jarron_prende     22/12: el jarrón de brasas o de resina prende lo que TOCA al romperse. Antes solo valía para lo que había en la casilla donde caía, y lanzado
##                     contra un seto se rompe en la de delante: la resina ardía a sus pies y el seto ni se enteraba.
##
##   22/12, segunda tanda (el agua; lo que mira el mapa está en `quimica_agua_3d.gd` y se explica allí): agua_inunda, agua_empapa, apagar_humea, llama_seca, resina_flota. Y en cada pieza:
##   agua_apaga_piezas   el agua (o el frío) apaga las ramas, la resina y la caja que arden; antes nada las paraba y la caja se rompía.
##   tierra_sofoca       la tierra apaga las ramas y la resina que arden, sin vapor.
##   agua_lava_gas       el agua se lleva la nube de veneno (no la permanente de un mapa), arda o no.
##   agua_enfria_cera    el agua enfría de golpe el sello de cera a medio fundir.
##   lava_prende         la lava enciende los barriles y alcanza a las piezas de al lado (setas, ramas, cajas). Antes buscaba los barriles en un grupo que no es el suyo.
##   bejin_estalla       el bejín revienta con fuego o un golpe de tierra: una nube de esporas en la que los enemigos te pierden de vista.
##   peso_cajas          22/12 (física y química, regla 9): una caja pesa 1 y un jarrón LLENO pesa 1 (vacío, nada; en brazos, nada hasta que se deja) en placa, plato, cesta y cuerda: lo cuenta
##                       `Peso3D.en_casilla`. Se apaga por nivel con `SIN_EN_NIVEL` o desde fuera con MS_QUIMICA_SIN=peso_cajas.
##
## CÓMO SE AÑADE UNA PIEZA O UNA INTERACCIÓN NUEVA (22/12, docs/QUIMICA_ENTORNO_2026-12-21.md, «Añadir una interacción»):
##   1. Una PIEZA nueva: `add_to_group(QUIMICA.GRUPO)` y un método `recibir_fuego(desde: Vector3, causa: String) -> bool` (true si le ha hecho algo). Ya la alcanzan la
##      explosión, el gas que arde, la hierba y los arbustos, sin tocar este archivo. El agua derramada le llega sola por `on_spell_hit`.
##   2. Una FUENTE nueva de fuego: que llame a `fuego_en(arbol, cubre, desde, causa)`. Una fuente nueva de agua: a `mojar(...)`.
##   3. Una REGLA nueva: una fila en REGLAS y preguntar `vale("<regla>")`. Con eso ya se puede apagar suelta o por nivel, y sale en el registro de la partida.
##
## LÍMITES (suelo legible y propagación controlada, Pablo 6/11): nada de esto crea fuego de la nada ni pinta el suelo; lo mojado no prende (`can_burn`); la
## nube PERMANENTE (el aura del mouro, el gas fijo de un mapa) no la prende una llama vecina, solo un hechizo o una explosión, para que no se gaste sola.
##
## Para comparar: variable de entorno MS_QUIMICA=0 (las pruebas y los comprobadores de puzles se pasan con ella para tener la referencia).

const CHOQUE_GOLPES: int = 2           ## golpes de tierra que vale un choque térmico: rompe el muro de serie (2); el de 3 o más aguanta, solo se agrieta
const TIC: float = 0.25                ## s entre mirada y mirada a las nubes (sin nubes vivas no se recorre nada)

## Las reglas, con lo que hace cada una en una frase. `vale` avisa si se le pregunta por una que no está aquí (para cazar erratas).
const REGLAS: Dictionary = {
	"tabla_manda": "seto, tronco y barril responden lo que dice la tabla de su material",
	"llama_prende_gas": "una llama del mapa o un enemigo que arde prenden el gas que los cubre",
	"gas_prende": "el gas que arde prende lo que cubre",
	"explosion_prende": "la explosión del barril prende lo inflamable, el gas y la hierba de su radio",
	"choque_muros": "fuego y después agua o frío parten el muro agrietado",
	"fuego_cuece": "la hierba y los arbustos que arden alcanzan a las piezas de al lado",
	"jarron_prende": "el jarrón de brasas o de resina prende lo que toca al romperse",
	"agua_inunda": "el agua que cubre el suelo apaga y moja lo que hay en él",
	"agua_empapa": "quien arde se apaga al entrar en el agua, y el enemigo que la pisa sale mojado",
	"apagar_humea": "apagar un fuego con agua o enfriar lava levanta vapor que corta la vista",
	"llama_seca": "un brasero o una fogata secan antes lo mojado que tienen al lado",
	"resina_flota": "la resina que cae al agua flota ardiendo y se la lleva la corriente",
	"agua_apaga_piezas": "el agua apaga las ramas, la resina y la caja que arden",
	"tierra_sofoca": "la tierra apaga las ramas y la resina que arden",
	"agua_lava_gas": "el agua se lleva la nube de veneno",
	"agua_enfria_cera": "el agua enfría la cera a medio fundir",
	"lava_prende": "la lava enciende los barriles y alcanza a las piezas de al lado",
	"bejin_estalla": "el bejín revienta con fuego o tierra en una nube de esporas que ciega",
	"peso_cajas": "una caja pesa 1 y un jarrón lleno pesa 1 en placas, platos, cestas y cuerdas (`nucleo/peso_3d.gd`); el jarrón vacío y lo que se lleva en brazos, nada",
}
## nivel -> [reglas que no valen allí]. Para quitar un atajo de un nivel sin tocar la regla en los demás.
static var SIN_EN_NIVEL: Dictionary = {}
const GRUPO: String = "quimica3d"      ## las piezas con `recibir_fuego(desde, causa)`: ver la cabecera
const FUEGO: RuneData = preload("res://nucleo/fire_rune.tres")
const ALCANCE_JARRON: float = 0.95     ## casillas entre el sitio donde se rompe un jarrón y el centro de lo que prende: lo que tiene delante, no la casilla de más allá
const JARRON_CAE: float = 2.6           ## u por debajo del golpe a las que aún llega: el jarrón revienta en lo alto de un seto (a 2,2 u) y el fuego le cae encima
const ALCANCE_VECINA: float = 1.1      ## casillas: la propia y las cuatro de al lado (la hierba que arde)

static var activa: bool = OS.get_environment("MS_QUIMICA") != "0"
static var apagadas: Dictionary = _apagadas_de_entorno()   ## regla -> true


## 22/12/2026: MS_QUIMICA_SIN="peso_cajas,otra" apaga ESAS reglas al arrancar (y solo esas), para medir una regla encendida y apagada sobre el mismo código
## (`MS_QUIMICA=0` apaga todas). Una regla que no existe se ignora.
static func _apagadas_de_entorno() -> Dictionary:
	var r: Dictionary = {}
	for nombre in OS.get_environment("MS_QUIMICA_SIN").split(",", false):
		r[nombre.strip_edges()] = true
	return r
static var _t: float = 0.0


static func vale(regla: String) -> bool:
	if not REGLAS.has(regla):
		push_warning("QuimicaEntorno: la regla «%s» no está en REGLAS" % regla)
		return false
	return activa and not apagadas.has(regla) and not (SIN_EN_NIVEL.get(Cartografia.nivel, []) as Array).has(regla)


## Al registro de la partida (`playtest_logs/run_*.jsonl`), una línea por reacción: qué regla, dónde y a cuántas cosas alcanzó. Sirve para ver en un playtest qué se
## descubre y si alguna se salta un puzle.
static func _apuntar(regla: String, punto: Vector3, cuantas: int) -> void:
	if cuantas <= 0:
		return
	var c: Vector2i = Terreno3D.celda_de(punto)
	PlayLog.event("quimica", {"regla": regla, "celda": [c.x, c.y], "alcanza": cuantas})


## El reloj: lo lleva `Mundo3D._process` (en pausa no corre).
static func avanzar(delta: float, arbol: SceneTree) -> void:
	if NubeVeneno3D.vivas.is_empty() or arbol == null:
		_t = 0.0
		return
	_t += delta
	if _t < TIC:
		return
	_t = 0.0
	mirar_gas(arbol)


## Una mirada a todas las nubes. Pública para las pruebas.
static func mirar_gas(arbol: SceneTree) -> void:
	for v in NubeVeneno3D.vivas.duplicate():
		if not is_instance_valid(v):
			continue
		var nube: NubeVeneno3D = v
		if not nube.ardiendo and not nube.permanente and vale("llama_prende_gas") and _hay_llama(arbol, nube):
			nube.quemar(float(BD.estado_mundo("veneno").get("consume_s", 4)))
			_apuntar("llama_prende_gas", nube._pos(), 1)
		if nube.ardiendo and vale("gas_prende"):
			_prender_lo_cubierto(arbol, nube)


## ¿Hay una llama dentro de la nube? Otra nube que arde y la toca también cuenta (el gas es una mecha).
static func _hay_llama(arbol: SceneTree, nube: NubeVeneno3D) -> bool:
	for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).emite_fuego_por_contacto() and nube.dentro((n as Node3D).global_position):
			return true
	for n in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and n is Combate3D and (n as Combate3D).esta_ardiendo() and nube.dentro((n as Node3D).global_position):
			return true
	for v in NubeVeneno3D.vivas:
		if not is_instance_valid(v) or v == nube or not (v as NubeVeneno3D).ardiendo:
			continue
		var d: Vector3 = (v as NubeVeneno3D)._pos() - nube._pos()
		if Vector2(d.x, d.z).length() <= ((v as NubeVeneno3D).radio_actual() + nube.radio_actual()) * Terreno3D.casilla:
			return true
	return false


static func _prender_lo_cubierto(arbol: SceneTree, nube: NubeVeneno3D) -> void:
	_apuntar("gas_prende", nube._pos(), fuego_en(arbol, func(p: Vector3) -> bool: return nube.dentro(p), nube._pos(), "gas"))
	for n in arbol.get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if is_instance_valid(n) and n is Barril3D and nube.dentro((n as Node3D).global_position):
			(n as Barril3D).calentar_mecha()
	for n in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and n is Combate3D and nube.dentro((n as Node3D).global_position):
			(n as Combate3D).prender_por_contacto()


## La explosión de un barril en `punto` (radio en u). Lo que rompe y a quién hiere lo sigue decidiendo `Barril3D`; esto es solo el fuego.
static func explosion(arbol: SceneTree, punto: Vector3, radio: float) -> void:
	if arbol == null or not vale("explosion_prende"):
		return
	var n: int = fuego_en(arbol, func(p: Vector3) -> bool: return Vector2(p.x - punto.x, p.z - punto.z).length() <= radio and absf(p.y - punto.y) <= Barril3D.ALTO_AFECTA, punto, "explosion")
	n += NubeVeneno3D.quemar_en(punto, radio / Terreno3D.casilla, float(BD.estado_mundo("veneno").get("consume_s", 4)))
	_apuntar("explosion_prende", punto, n)
	# La hierba es del autómata de la maqueta, por la misma puerta que usa un seto que arde (`Reactivo3D.hierba_cerca`): respeta lo mojado y su tope de casillas.
	var m: Object = Lanzador3D.mundo_s
	if m != null and is_instance_valid(m) and m.has_method("_hierba_cerca"):
		m.call("_hierba_cerca", punto, radio, Vector3.ZERO)


## Un jarrón con fuego dentro se rompe en `punto`: prende lo que toca (lo mojado no, como siempre). La llama `JarronCargado.romper_en`. Devuelve a cuántas cosas.
static func jarron(arbol: SceneTree, punto: Vector3) -> int:
	if arbol == null or not vale("jarron_prende"):
		return 0
	var radio: float = ALCANCE_JARRON * Terreno3D.casilla
	var n: int = fuego_en(arbol, func(p: Vector3) -> bool:
		return Vector2(p.x - punto.x, p.z - punto.z).length() <= radio and p.y <= punto.y + Terreno3D.ALTO_NIVEL * 0.75 and p.y >= punto.y - JARRON_CAE, punto, "jarron")
	_apuntar("jarron_prende", punto, n)
	return n


## La hierba de la casilla `c` ya arde de verdad (la llama `ReaccionesSuelo3D.sincronizar_hierba`, UNA vez por casilla, al pasar a `quemada`): prende el gas que la cubre y
## alcanza a las piezas de al lado. Los arbustos y los braseros de mecha siguen siendo cosa del frente de la hierba, no de aquí.
static func hierba_arde(arbol: SceneTree, c: Vector2i) -> void:
	if arbol == null or not activa:
		return
	var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	if vale("llama_prende_gas"):
		for v in NubeVeneno3D.vivas.duplicate():
			if is_instance_valid(v) and not (v as NubeVeneno3D).ardiendo and not (v as NubeVeneno3D).permanente and (v as NubeVeneno3D).dentro(punto):
				(v as NubeVeneno3D).quemar(float(BD.estado_mundo("veneno").get("consume_s", 4)))
				_apuntar("llama_prende_gas", punto, 1)
	llama_vecina(arbol, punto, ALCANCE_VECINA * Terreno3D.casilla, "hierba")


## Algo que arde en `punto` alcanza a las piezas de GRUPO a `radio` u o menos (la hierba y `Reactivo3D._contagiar`). Con `viento`, solo a las de su cono.
static func llama_vecina(arbol: SceneTree, punto: Vector3, radio: float, causa: String, viento: Vector3 = Vector3.ZERO) -> void:
	if arbol == null or not vale("fuego_cuece"):
		return
	_apuntar("fuego_cuece", punto, _avisar_piezas(arbol, func(p: Vector3) -> bool:
		var d := Vector3(p.x - punto.x, 0.0, p.z - punto.z)
		if d.length() > radio or absf(p.y - punto.y) > Terreno3D.ALTO_NIVEL * 0.75:
			return false
		return viento == Vector3.ZERO or d.length() < 0.01 or d.normalized().dot(viento.normalized()) >= Reactivo3D.PUNTO_VIENTO, punto, causa))


static func _avisar_piezas(arbol: SceneTree, cubre: Callable, desde: Vector3, causa: String) -> int:
	var hechas: int = 0
	for n in arbol.get_nodes_in_group(GRUPO):
		if is_instance_valid(n) and n is Node3D and n.has_method("recibir_fuego") and bool(cubre.call((n as Node3D).global_position)) and bool(n.call("recibir_fuego", desde, causa)):
			hechas += 1
	return hechas


## El agua derramada (tinaja, jarrón) llega a lo que hay en `celdas`, a la altura de `punto`. Cada receptor conserva su regla: el barro se ablanda, la brasa se rompe, la madera mojada no
## prende, un limo de agua la absorbe, el muro al rojo se parte. Estaba escrito dos veces (`TinajaFragil3D.romper` y `JarronCargado.derramar`). Devuelve {alcanzados, enemigos}.
static func mojar(arbol: SceneTree, celdas: Array, punto: Vector3, runa: RuneData, agua: Hechizo, salvo: Node = null) -> Dictionary:
	var vistos: Dictionary = {}
	var res: Dictionary = {"alcanzados": 0, "enemigos": 0}
	for grupo in ["combate3d", "reactivo3d", "barriles_polvora", MuroAgrietado3D.GRUPO_MURO, GRUPO]:
		for n in arbol.get_nodes_in_group(grupo):
			if n is Rompible3D:
				# La caja sana no se rompe con un derrame; la que arde se apaga.
				if (n as Rompible3D).ardiendo and celdas.has(Terreno3D.celda_de((n as Node3D).global_position)) and (n as Rompible3D).apagar_fuego():
					res["alcanzados"] += 1
				continue
			if not (n is Node3D) or n == salvo or vistos.has(n) or not n.has_method("on_spell_hit"):
				continue
			vistos[n] = true
			if not celdas.has(Terreno3D.celda_de(n.global_position)) or absf(n.global_position.y - punto.y) > Terreno3D.ALTO_NIVEL * 0.5:
				continue
			if n is MuroAgrietado3D:
				(n as MuroAgrietado3D).causa_externa = {"por": "agua_derramada", "elemento": "agua"}      # MS-858: para el registro
			n.on_spell_hit(runa, n.global_position - punto, agua)
			res["alcanzados"] += 1
			if grupo == "combate3d":
				res["enemigos"] += 1
	for v in NubeVeneno3D.vivas.duplicate():
		if is_instance_valid(v) and celdas.any(func(c: Vector2i) -> bool: return (v as NubeVeneno3D).cubre_celda(c)) and (v as NubeVeneno3D).lavar():
			res["alcanzados"] += 1
	return res


## El fuego llega a todo lo que `cubre` (Callable: Vector3 → bool): lo inflamable, igual que el contagio de un seto (`Reactivo3D._contagiar`), mechas incluidas, y las piezas de GRUPO.
## Devuelve a cuántas cosas ha hecho algo.
static func fuego_en(arbol: SceneTree, cubre: Callable, desde: Vector3, causa: String) -> int:
	var hechas: int = 0
	for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if not is_instance_valid(n) or not (n is Node3D) or not n.has_method("can_burn") or not bool(cubre.call((n as Node3D).global_position)):
			continue
		if n is Reactivo3D and (n as Reactivo3D).enciende_por_hierba:
			(n as Reactivo3D).encender_llama()
			hechas += 1
		elif bool(n.call("can_burn")):
			n.call("ignite", desde)
			hechas += 1
	return hechas + _avisar_piezas(arbol, cubre, desde, causa)
