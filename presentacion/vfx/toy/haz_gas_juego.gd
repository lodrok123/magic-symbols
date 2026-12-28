class_name HazGasJuego
extends Node

## EL HAZ DE GAS TOON EN EL JUEGO (9/11/2026; Pablo: «¿cómo podemos implementarlo en cualquier situación, es decir cuando choque con un sólido?»). El dibujo del haz de fuego
## (ᚲ + ᛁ…) y del chorro del dragón con la SIMULACIÓN de gas del port de la demo (presentacion/vfx/haz_gas/, HazGas en modo_juego + toon) contra los sólidos REALES del nivel.
## «La lógica decide, el VFX representa»: este nodo solo DIBUJA lo que HechizoVivo ya ha calculado (desde, hasta, largo, choques) y no toca daño, alcance ni ticks.
##
## CAMPO DE SÓLIDOS (`primitivas`): en coordenadas del dominio, la lista de primitivas que solido.glsl convierte en distancia con signo:
##   · las CASILLAS del nivel que caen en el dominio (la misma regla que la lógica, Terreno3D): bloqueadas (muros, rocas, árboles, hielo gordo, fuera del mapa) = caja de toda la
##     altura; con altura (cornisas, escalones, tierra apilada) = caja hasta y_pies(c). El suelo de la casilla de la mano es el suelo del dominio (cerrado).
##   · lo DINÁMICO: enemigos (grupo «combate3d»: su CapsuleShape3D) como cápsulas, bloques empujables (grupo «empujable»: su BoxShape3D) como cajas, y el TOPE de la lógica que la
##     rejilla no explica (una barrera ᛜ) como una caja fina en el punto del choque. Lo dinámico se vuelve a mirar cada fotograma y, si algo se ha movido, se rehace el campo.
## DOMINIO: HazGas.derivar_haz con la entrada del Hechizo real (largo = alcance, ancho y eje de FuegoToy.describir / la altura real de la mano) y el obstáculo «campo» a la
## distancia del primer TOPE (o «nada» si el haz acaba al aire). Caja orientada al haz, desde la mano hasta pasado el tope con margen para la masa y el humo.
## MOVIMIENTO: el haz de la lógica es FIJO desde que se lanza (origen y dirección de ese instante: no sigue a la jugadora mientras dura, ~0,9 s), así que el dominio tampoco se mueve:
## dibujo y daño coinciden. Un haz NUEVO que sale casi del mismo sitio y en la misma dirección (el dragón cada 0,8 s, o la jugadora quieta repitiendo) REUTILIZA el dominio vivo:
## la masa sigue y no parpadea. Si no coincide, nace otro dominio y el viejo se apaga solo.
## TOPE: MAX_INSTANCIAS a la vez; si se llega, `haz` devuelve null y quien llama dibuja el FuegoToy de siempre.

const AJUSTE: String = "magic_symbols/vfx_haz_gas"
## 10/11: el haz de AGUA (AguaToy HAZ) con el mismo gas en MODO AGUA (HazGas.PARAMS_AGUA: sin combustión, con peso; dibujo con los tonos del AguaToy). Ajuste aparte.
## El tope MAX_INSTANCIAS es de los dos elementos JUNTOS.
const AJUSTE_AGUA: String = "magic_symbols/vfx_haz_gas_agua"
const AGUA_DEFECTO: bool = true
## 11/11: los haces de VIENTO y de RAYO con el mismo gas (HazGas.PARAMS_VIENTO: bruma en hélice y polvo; HazGas.PARAMS_RAYO: aire cargado + trazo y arcos). Cada uno con
## su ajuste; ENCENDIDOS de serie desde el 11/11 (Pablo, tras la hoja de la 3070: «Sí, los dos»). Sin GPU o con el tope lleno sale el toy de siempre.
## El tope MAX_INSTANCIAS es de todos los elementos juntos.
const AJUSTE_VIENTO: String = "magic_symbols/vfx_haz_gas_viento"
const AJUSTE_RAYO: String = "magic_symbols/vfx_haz_gas_rayo"
const AJUSTES_ELEMENTO: Dictionary = {"viento": [AJUSTE_VIENTO, true], "rayo": [AJUSTE_RAYO, true]}
## 11/11 (3070): un haz de RAYO que vive esto o menos se dibuja como UN SOLO DESTELLO (HazGas.destello) en vez del trazo que se redibuja.
const DESTELLO_MAX_S: float = 0.2
## 11/11 (3070, pendiente del 468): el AGUA pasaba por encima del muro bajo del Bosque (la lógica la para en la casilla, pero su caja de sólido acababa por debajo
## de la mano). Para el agua, la casilla del TOPE sube al menos hasta la mano + esto (casillas). El fuego, el viento y el rayo no cambian.
const AGUA_TOPE_SOBRE_MANO_CAS: float = 0.3
const MAX_INSTANCIAS: int = 2
const RADIO_CUERPO_EXTRA: float = 0.3          ## radio (m) de la cápsula de un cuerpo `extra` (la jugadora ante el chorro de un enemigo)
const APAGADO_S: float = 2.5                   ## s que la masa tarda en deshacerse tras el último haz (se libera después)
const REUSO_DIST_CAS: float = 0.35             ## casillas: un haz nuevo reutiliza el dominio si sale a menos de esto del anterior...
const REUSO_ANG_DEG: float = 10.0              ## ...y apunta a menos de estos grados...
const REUSO_TOPE_CAS: float = 0.5              ## ...y su tope está a menos de esto
const ALTO_BLOQUEADA_CAS: float = 1.5          ## altura (casillas) de la caja de una casilla bloqueada (la lógica la toma como sólida a todas las alturas)

## 26/12/2026 · REACTIVIDAD ACOTADA (Pablo: «me gusta la reacción del haz de gas y cómo se adapta a la forma, pero es muy exagerado. Salvo choques grandes me parece
## una reacción muy grande. Lo que haría sería preparar una reactividad más acotada en función del objeto e intensidad»).
## Cada haz lleva una REACCIÓN de 0 a 1 (HazGas.reaccion → REAC en gas_comun.glslinc): cuánta masa deja el choque. 1 = la de siempre. Sale de dos cosas:
##   reacción = peso del OBJETO golpeado × INTENSIDAD del hechizo   (entre REACCION_MIN y 1)
##   · OBJETO (`objeto_de`, REACCION_OBJETO): lo que para el haz según la lógica. Un MURO (pared corrida: la casilla bloqueada del choque tiene otra sólida a un
##     lado, o es el borde del mapa) pesa 1; un PILAR (una casilla bloqueada suelta: un árbol, una roca, un poste), una BARRERA ᛜ, un ESCALÓN o cornisa (sube hacia
##     el muro cuanto más alto), un BLOQUE empujable y un ENEMIGO que corta el haz pesan menos. El enemigo sube con su `masa` (goblin 1 → REACCION_OBJETO.enemigo;
##     de REACCION_MASA_GRANDE en adelante cuenta como un muro: gólem, elemental).
##   · INTENSIDAD (`intensidad_de`, REACCION_POTENCIA): el nivel de potencia del hechizo (Dano.LIGERA / MEDIA / ALTA, por su nº de glifos), más REACCION_SOBRECARGA
##     si va sobrecargado (Hechizo.potencia > 1).
## Así el choque grande de antes queda para lo grande: un hechizo de potencia alta (o sobrecargado) contra un muro. Un haz básico contra un bloque solo lo lame.
## Un haz que acaba al aire no tiene choque: reacción 1 (su punta no cambia). Solo dibujo: la lógica (daño, alcance, choques) no lee nada de esto.
## Se apaga con el ajuste `magic_symbols/vfx_haz_gas_reaccion_acotada` = false (todo vuelve a la reacción de siempre). Los pesos son `static var` para afinarlos
## desde el lab o una prueba sin tocar el código.
const AJUSTE_REACCION: String = "magic_symbols/vfx_haz_gas_reaccion_acotada"
static var REACCION_OBJETO: Dictionary = {"muro": 1.0, "pilar": 0.75, "barrera": 0.7, "escalon": 0.6, "bloque": 0.55, "enemigo": 0.45, "escudo": 0.25}
static var REACCION_POTENCIA: Array = [0.4, 0.7, 1.0]          ## Dano.LIGERA (1 glifo), MEDIA (2-3), ALTA (4 o más)
static var REACCION_SOBRECARGA: float = 0.25
static var REACCION_MIN: float = 0.15
const REACCION_MASA_GRANDE: float = 3.0        ## `Combate3D.masa` desde la que un enemigo pesa como un muro (elemental 3,3; gólem 6)
const REACCION_BLOQUE_CAS: float = 0.75        ## casillas: un empujable a menos de esto del punto del choque es lo que paró el haz

var creados: int = 0
var reusados: int = 0
var rechazados: int = 0
var _mundo: Node3D = null
# La punta y la boquilla avanzan con el delta de la escena. El gas del
# borde también, aunque la primera compilación tarde más que el disparo.
var _ms_bosque := 0.0
var _gases: Array = []                         ## [{g: HazGas, desde: Vector3, dir: Vector3, d_tope: float, fin_haz: int ms, fin_todo: int ms, est: PackedFloat32Array, firma: int, tope: Dictionary}]
var _cam: Camera3D = null
var _comp_previo: Compositor = null
var _comp: Compositor = null
var _n_efectos: int = -1


## ¿Se puede usar? Ajuste `magic_symbols/vfx_haz_gas` (fuego, true por defecto) o `magic_symbols/vfx_haz_gas_agua` (agua, AGUA_DEFECTO), y un RenderingDevice
## (Forward+ / Mobile; no Compatibility ni --headless).
static func disponible(elemento: String = "fuego") -> bool:
	if AJUSTES_ELEMENTO.has(elemento):
		if not bool(ProjectSettings.get_setting(AJUSTES_ELEMENTO[elemento][0], AJUSTES_ELEMENTO[elemento][1])):
			return false
	elif elemento == "agua":
		if not bool(ProjectSettings.get_setting(AJUSTE_AGUA, AGUA_DEFECTO)):
			return false
	elif not bool(ProjectSettings.get_setting(AJUSTE, true)):
		return false
	if RenderingServer.get_rendering_device() == null:
		return false
	return String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus")) != "gl_compatibility"


static var _precompilado: bool = false


static func conectar(mundo: Node3D) -> HazGasJuego:
	var n := HazGasJuego.new()
	n.name = "HazGasJuego"
	n._mundo = mundo
	mundo.add_child(n)
	if not _precompilado:
		HazGasSolver.precompilar()                  # el primer haz no da tirón: los shaders se compilan al cargar el nivel
		_precompilado = true
	return n


func vivos() -> int:
	return _gases.size()


func gases() -> Array:
	return _gases.map(func(e: Dictionary) -> HazGas: return e["g"])


## Dibuja un haz con gas. Devuelve el HazGas (nuevo o reutilizado) o null si no puede (tope de instancias): entonces se dibuja el toy de siempre (FuegoToy / AguaToy).
## `elemento`: «fuego» o «agua» (HazGas en modo agua). Un dominio vivo solo se reutiliza para un haz del MISMO elemento.
func haz(h: Hechizo, hz: Dictionary, suelo: float, vida: float, elemento: String = "fuego") -> HazGas:
	var desde: Vector3 = hz["desde"] as Vector3
	var hasta: Vector3 = hz["hasta"] as Vector3
	var dir: Vector3 = Vector3(hasta.x - desde.x, 0.0, hasta.z - desde.z)
	if dir.length() < 0.01:
		return null
	dir = dir.normalized()
	var tope: Dictionary = tope_de(hz, desde, dir)
	# En el bosque el límite del gas es el contacto medido, incluso en
	# un hueco donde termina el trazo sin salpicadura de impacto.
	if hz.has("bosque") and (tope.is_empty() or tope.punto.is_equal_approx(hz.bosque.punto)):
		var p: Vector3 = hz.bosque.punto
		tope = {"d": (p - desde).dot(dir), "punto": p, "normal": hz.bosque.normal, "bosque": hz.bosque.celdas.duplicate()}
	elif tope.has("cuerpo_id"):
		# La casilla del enemigo no es una pared. Cerrar a la distancia del contacto.
		tope.bosque = {}
	if tope.has("bosque"):
		# La trayectoria ya ha resuelto la línea libre hasta la superficie.
		var pasos := maxi(1, ceili(desde.distance_to(tope.punto) / 0.1))
		for paso in range(pasos):
			var celda := Terreno3D.celda_de(desde.lerp(tope.punto, float(paso) / pasos))
			if Terreno3D.en_mapa(celda) and not Terreno3D.cubre_hielo(celda) and Terreno3D.altura_en(celda) == 0:
				tope.bosque[celda] = true
	var d_tope: float = float(tope.get("d", -1.0))
	var simulado := hz.has("omitidos") or tope.has("bosque") or (hz.get("choques", []) as Array).any(func(c: Dictionary) -> bool: return c.has("cuerpo_id"))
	var ahora: int = int(_ms_bosque) if simulado else Time.get_ticks_msec()
	var cas: float = Terreno3D.casilla
	var k: float = HazGas.escala_de(h) if h != null else HazGas.ESCALA_MAX
	var en_hueco: bool = tope.has("bosque") and tope.normal == Vector3.ZERO          # el trazo acaba en un hueco, sin choque: cuenta como al aire
	var objeto: Dictionary = objeto_de({} if en_hueco else tope, dir, suelo, _mundo)          # 26/12 (REACTIVIDAD ACOTADA): qué para el haz y cuánto reacciona el choque
	var reac: float = reaccion_de(h, objeto)
	for e in _gases:
		var g0: HazGas = e["g"]
		if not is_instance_valid(g0) or String(e.get("elemento", "fuego")) != elemento:
			continue
		if simulado != e.simulado or tope.get("cuerpo_id", 0) != e.tope.get("cuerpo_id", 0):
			continue
		if (tope.has("bosque") or e.tope.has("bosque")) and (not tope.has("bosque") or not e.tope.has("bosque") or tope.punto.distance_to(e.tope.punto) > 0.1):
			continue
		if (e["desde"] as Vector3).distance_to(desde) < REUSO_DIST_CAS * cas and rad_to_deg((e["dir"] as Vector3).angle_to(dir)) < REUSO_ANG_DEG \
				and absf(float(e["d_tope"]) - d_tope) < REUSO_TOPE_CAS * cas and absf(float(e.get("k", 1.0)) - k) < 0.01:      # 12/11: y del mismo tamaño (HazGas.escala_de)
			e["fin_haz"] = ahora + int(maxf(vida, 0.3) * 1000.0)
			e["fin_todo"] = int(e["fin_haz"]) + int(APAGADO_S * 1000.0)
			e["omitidos"] = hz.get("omitidos", {})
			e["extra"] = hz.get("cuerpos_solidos", [])
			e["objeto"] = objeto
			g0.tapa = 1.0 if tope.get("escudo", false) else 0.0
			g0.reaccion = reac                           # 26/12: es un uniforme: el dominio reutilizado toma la reacción del haz nuevo sin rehacer nada
			g0.chorro(true)
			_rayo_al_lanzar(g0, e, hz, vida)
			reusados += 1
			return g0
	# Dar prioridad al impacto nuevo frente a una estela que lleva
	# medio segundo apagada. Nunca cortar otro chorro activo.
	if _gases.size() >= MAX_INSTANCIAS and tope.has("cuerpo_id") and elemento == "agua":
		for i in range(_gases.size()):
			var viejo: Dictionary = _gases[i]
			var reloj := int(_ms_bosque) if viejo.simulado else Time.get_ticks_msec()
			if reloj - int(viejo.fin_haz) >= 500:
				if is_instance_valid(viejo.g):
					viejo.g.queue_free()
				_gases.remove_at(i)
				_n_efectos = -1  # cambia la identidad del efecto aunque el total sea el mismo
				break
	if _gases.size() >= MAX_INSTANCIAS:
		rechazados += 1
		return null
	var g := HazGas.new()
	g.name = "HazGas%d" % creados
	g.modo_juego = true
	g.toon = true
	g.elemento = elemento
	g.haz_cfg = cfg_de(h, hz, suelo, tope)
	g.haz_cfg["reaccion"] = reac
	g.haz_cfg["tapa"] = 1.0 if tope.get("escudo", false) else 0.0
	_mundo.add_child(g)                              # _ready: configurar_haz (dominio, rejilla, solver)
	if not g.listo():
		g.queue_free()
		rechazados += 1
		return null
	g.colocar(desde, dir, suelo)
	if tope.has("bosque") and tope.normal != Vector3.ZERO and (elemento == "fuego" or (tope.has("cuerpo_id") and d_tope >= 0.25)):
		# La simulación apunta algo más allá de la cara para que el chorro
		# se abra. Conservar ese fondo, ajustando la altura y el lateral.
		var local := g.to_local(tope.punto)
		var boquilla: Vector3 = g.params.nozzle
		var objetivo: Vector3 = g.params.target
		var escala := (objetivo.x - boquilla.x) / minf(-0.01, local.x - boquilla.x)
		g._target_base = boquilla.lerp(local, escala)
		g.params.target = g._target_base
	var e2: Dictionary = {"simulado": simulado, "g": g, "desde": desde, "dir": dir, "d_tope": d_tope, "fin_haz": ahora + int(maxf(vida, 0.3) * 1000.0), "tope": tope, "suelo": suelo,
		"elemento": elemento, "k": k, "objeto": objeto}
	e2["fin_todo"] = int(e2["fin_haz"]) + int(APAGADO_S * 1000.0)
	e2["est"] = primitivas_estaticas(g, tope, dir, suelo, desde.y + AGUA_TOPE_SOBRE_MANO_CAS * cas if elemento == "agua" else -INF)
	e2["omitidos"] = hz.get("omitidos", {})
	e2["firma"] = -1
	e2["extra"] = hz.get("cuerpos_solidos", [])              # 28/11: cuerpos que solo son obstáculo de este haz (la jugadora, en el chorro de la Coca)
	_gases.append(e2)
	_actualizar_dinamicas(e2, true)
	_rayo_al_lanzar(g, e2, hz, vida)
	creados += 1
	return g


## RAYO (11/11, 3070): un hechizo de ≤ DESTELLO_MAX_S se dibuja como UN SOLO DESTELLO; y las ramas saltan a los CUERPOS que golpea la lógica (choques «enemigo» /
## «objeto»: el Combate3D más cercano a cada punto, con su cápsula). Los nodos se guardan y sus posiciones se pasan al dibujo cada fotograma (_cuerpos_rayo).
func _rayo_al_lanzar(g: HazGas, e: Dictionary, hz: Dictionary, vida: float) -> void:
	if g.elemento != "rayo" and g.elemento != "viento" and g.elemento != "fuego":
		return
	if g.elemento == "fuego":
		# 27/12/2026 (GOLPE DIBUJADO): el fuego atraviesa a los enemigos; el dibujo recibe los que cruza (solo enemigos: contra roca o bloque ya choca el gas)
		var cruzados: Array = []
		for ch in (hz.get("choques", []) as Array):
			if cruzados.size() >= 2:
				break
			if String((ch as Dictionary).get("tipo", "")) != "enemigo" or not ch.has("cuerpo_id"):
				continue
			var en := instance_from_id(ch.cuerpo_id) as Node3D
			if is_instance_valid(en) and en.is_inside_tree() and en.is_in_group("combate3d") and not cruzados.has(en):
				cruzados.append(en)
		e["cuerpos"] = cruzados
		_cuerpos_rayo(e)
		return
	if g.elemento == "rayo":
		g.destello(vida if vida <= DESTELLO_MAX_S else 0.0)
	# 13/11: el VIENTO también busca el cuerpo que golpea: sus lazos del choque lo envuelven (HazGas.rayo_cuerpos, raymarch_toon_viento.glsl)
	var nodos: Array = []
	for ch in (hz.get("choques", []) as Array):
		var tipo: String = String((ch as Dictionary).get("tipo", ""))
		if nodos.size() >= 2:
			break
		if ch.has("cuerpo_id"):
			var cuerpo := instance_from_id(ch.cuerpo_id) as Node3D
			if is_instance_valid(cuerpo) and cuerpo.is_inside_tree() and not nodos.has(cuerpo):
				nodos.append(cuerpo)
			continue
		if tipo == "muro" or (tipo == "objeto" and hz.has("bosque")):
			continue
		var p: Vector3 = (ch as Dictionary)["punto"]
		var mejor: Node3D = null
		var d_mejor: float = Terreno3D.casilla * 1.2
		for n in get_tree().get_nodes_in_group("combate3d"):
			if n is Node3D and (n as Node3D).is_inside_tree() and not nodos.has(n) and not hz.get("omitidos", {}).has(n.get_instance_id()):
				var dd: float = Vector2((n as Node3D).global_position.x - p.x, (n as Node3D).global_position.z - p.z).length()
				if dd < d_mejor:
					d_mejor = dd
					mejor = n
		if mejor != null:
			nodos.append(mejor)
	e["cuerpos"] = nodos
	_cuerpos_rayo(e)


## Centro y radio (en el dominio) de los cuerpos del rayo que siguen vivos y dentro del dominio.
func _cuerpos_rayo(e: Dictionary) -> void:
	var g: HazGas = e["g"]
	var inv: Transform3D = g.global_transform.affine_inverse()
	var r: Array[Vector4] = []
	for n in (e.get("cuerpos", []) as Array):
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			continue
		var radio: float = Combate3D.RADIO_CUERPO_ENEMIGO
		var centro: Vector3 = (n as Node3D).global_position + Vector3(0, 0.5, 0)
		var col: Variant = n.get("_col")
		if col is CollisionShape3D and is_instance_valid(col) and (col as CollisionShape3D).shape is CapsuleShape3D:
			radio = ((col as CollisionShape3D).shape as CapsuleShape3D).radius * (col as Node3D).global_basis.get_scale().x
			centro = (col as Node3D).global_position
		if n is Combate3D:
			var pose := HechizoVivo.postura_loberno(n)
			if not pose.is_empty():
				centro = pose[1]
		var cd: Vector3 = inv * centro
		var lo: Vector3 = g.mundo_lo
		var hi: Vector3 = g.mundo_lo + g.mundo_tam
		if cd.x < lo.x or cd.x > hi.x or cd.y < lo.y or cd.y > hi.y or cd.z < lo.z or cd.z > hi.z:
			continue
		r.append(Vector4(cd.x, cd.y, cd.z, radio / g.metros_por_unidad))
	g.rayo_cuerpos = r


## El primer tope de la lógica (choques tipo «muro»: casilla sólida o barrera): {d (m a lo largo, en el plano), punto, normal}. Vacío si el haz acaba al aire.
static func tope_de(hz: Dictionary, desde: Vector3, dir: Vector3) -> Dictionary:
	for ch in (hz.get("choques", []) as Array):
		if String((ch as Dictionary).get("tipo", "")) == "muro":
			var p: Vector3 = (ch as Dictionary)["punto"]
			var tope := {"d": Vector3(p.x - desde.x, 0.0, p.z - desde.z).dot(dir), "punto": p, "normal": (ch as Dictionary)["normal"],
				"corte": bool((ch as Dictionary).get("corte", false))}          # 26/12: `corte` = lo que para el haz es un ENEMIGO, no un sólido (HechizoVivo.HAZ_CORTA_EN_ENEMIGO)
			if ch.get("escudo", false):
				tope.escudo = true                                               # 28/12: lo para un ESCUDO (HechizoVivo.HAZ_CORTA_EN_ESCUDO)
			if ch.has("cuerpo_id"):
				tope.cuerpo_id = ch.cuerpo_id
			return tope
	return {}


## 26/12 (REACTIVIDAD ACOTADA): ¿está encendida? (ajuste `magic_symbols/vfx_haz_gas_reaccion_acotada`, true de serie)
static func reaccion_acotada() -> bool:
	return bool(ProjectSettings.get_setting(AJUSTE_REACCION, true))


## Lo que para el haz según la lógica y lo que pesa en la reacción: {tipo: «aire» | «muro» | «pilar» | «escalon» | «barrera» | «bloque» | «enemigo», peso: 0..1}.
## `mundo`: para buscar el enemigo del corte y los bloques empujables (null = no se buscan: enemigo de masa 1, y un tope fuera de casilla es una barrera).
static func objeto_de(tope: Dictionary, dir: Vector3, suelo: float, mundo: Node = null) -> Dictionary:
	if tope.is_empty():
		return {"tipo": "aire", "peso": 1.0}
	var cas: float = Terreno3D.casilla
	var p: Vector3 = tope["punto"]
	var arbol: SceneTree = mundo.get_tree() if mundo != null and mundo.is_inside_tree() else null
	if bool(tope.get("escudo", false)):
		return {"tipo": "escudo", "peso": float(REACCION_OBJETO["escudo"])}
	if bool(tope.get("corte", false)):
		var masa: float = 1.0
		var d_mejor: float = cas * 1.2
		if arbol != null:
			for n in arbol.get_nodes_in_group("combate3d"):
				if n is Node3D and (n as Node3D).is_inside_tree():
					var dd: float = Vector2((n as Node3D).global_position.x - p.x, (n as Node3D).global_position.z - p.z).length()
					if dd < d_mejor:
						d_mejor = dd
						masa = maxf(float(n.get("masa")) if n.get("masa") != null else 1.0, 0.05)
		return {"tipo": "enemigo", "peso": peso_enemigo(masa), "masa": masa}
	var cel: Vector2i = Terreno3D.celda_de(p + dir * cas * 0.3)
	if not Terreno3D.en_mapa(cel) or Terreno3D.bloqueada(cel) or Terreno3D.cubre_hielo(cel):
		if arbol != null and Terreno3D.en_mapa(cel) and _empujable_en(arbol, p + dir * cas * 0.3) != null:
			return {"tipo": "bloque", "peso": float(REACCION_OBJETO["bloque"])}          # un bloque empujable bloquea su casilla: es el bloque, no un muro
		# ¿pared corrida o una casilla suelta? Se miran las dos casillas de los lados (a lo ancho del haz)
		var perp: Vector3 = dir.cross(Vector3.UP).normalized()
		var suelta: bool = Terreno3D.en_mapa(cel)
		for lado in [-1.0, 1.0]:
			var cl: Vector2i = Terreno3D.celda_de(p + dir * cas * 0.3 + perp * cas * lado)
			if cl != cel and Terreno3D.celda_solida(cl, 0):
				suelta = false
		var tipo_m: String = "pilar" if suelta else "muro"
		return {"tipo": tipo_m, "peso": float(REACCION_OBJETO[tipo_m])}
	if Terreno3D.celda_solida(cel, 0):
		# casilla con altura (cornisa, escalón, tierra apilada): pesa más cuanto más alta, hasta el muro con ALTO_BLOQUEADA_CAS casillas
		var alto: float = maxf(Terreno3D.y_pies(cel) - suelo, 0.0)
		var t: float = clampf(alto / (ALTO_BLOQUEADA_CAS * cas), 0.0, 1.0)
		return {"tipo": "escalon", "peso": lerpf(float(REACCION_OBJETO["escalon"]), float(REACCION_OBJETO["muro"]), t * t), "alto": alto}
	if arbol != null and _empujable_en(arbol, p + dir * cas * 0.3) != null:
		return {"tipo": "bloque", "peso": float(REACCION_OBJETO["bloque"])}
	return {"tipo": "barrera", "peso": float(REACCION_OBJETO["barrera"])}


## El peso de un enemigo que corta el haz: REACCION_OBJETO.enemigo hasta masa 1 (goblin) y sube hasta el del muro con REACCION_MASA_GRANDE.
static func peso_enemigo(masa: float) -> float:
	var t: float = clampf((masa - 1.0) / maxf(REACCION_MASA_GRANDE - 1.0, 0.01), 0.0, 1.0)
	return lerpf(float(REACCION_OBJETO["enemigo"]), float(REACCION_OBJETO["muro"]), t)


static func _empujable_en(arbol: SceneTree, p: Vector3) -> Node3D:
	var lim: float = REACCION_BLOQUE_CAS * Terreno3D.casilla
	for n in arbol.get_nodes_in_group("empujable"):
		if n is Node3D and (n as Node3D).is_inside_tree() \
				and Vector2((n as Node3D).global_position.x - p.x, (n as Node3D).global_position.z - p.z).length() < lim:
			return n
	return null


## La intensidad del hechizo para la reacción (0..1): su nivel de potencia (por nº de glifos) y la sobrecarga. Sin hechizo (un haz suelto sin receta), 1.
static func intensidad_de(h: Hechizo) -> float:
	if h == null:
		return 1.0
	var i: float = float(REACCION_POTENCIA[clampi(h.nivel_potencia, 0, REACCION_POTENCIA.size() - 1)])
	if h.potencia > 1.001:
		i += REACCION_SOBRECARGA
	return clampf(i, 0.0, 1.0)


## La REACCIÓN del choque de un haz (0..1; HazGas.reaccion): peso del objeto × intensidad, nunca menos de REACCION_MIN. Al aire, o con el ajuste apagado, 1.
static func reaccion_de(h: Hechizo, objeto: Dictionary) -> float:
	if not reaccion_acotada() or String(objeto.get("tipo", "aire")) == "aire":
		return 1.0
	return clampf(float(objeto.get("peso", 1.0)) * intensidad_de(h), REACCION_MIN, 1.0)


## La entrada de HazGas.derivar_haz desde el Hechizo real y lo que dice la lógica.
static func cfg_de(h: Hechizo, hz: Dictionary, suelo: float, tope: Dictionary) -> Dictionary:
	var cas: float = Terreno3D.casilla
	var desde: Vector3 = hz["desde"] as Vector3
	var d: Dictionary = FuegoToy.describir(h, cas) if h != null else {"x": float(hz.get("largo", 3.0)) * 0.5, "z": Hechizo.HAZ_ANCHO * cas * 0.5}
	var alcance: float = maxf(float(d["x"]) * 2.0, float(hz.get("largo", 0.0)))
	var c: Dictionary = {"largo": maxf(alcance, 0.5), "ancho": float(d["z"]), "alto": maxf(desde.y - suelo, 0.2), "juego": true, "tam": cas * 0.5,
		"escala": float(d.get("escala", 1.0))}      # 12/11: tamaño del haz (HazGas.escala_de); el ancho ya llega × k
	if tope.is_empty() or (tope.has("bosque") and tope.normal == Vector3.ZERO):
		if not tope.is_empty():
			alcance = maxf(0.5, float(tope.d))
			c["largo"] = alcance
		c["obstaculo"] = "nada"
		c["dist"] = alcance
	else:
		c["obstaculo"] = "campo"
		c["dist"] = maxf(float(tope["d"]), 0.1)
		var p: Vector3 = tope["punto"]
		var dir: Vector3 = Vector3((hz["hasta"] as Vector3).x - desde.x, 0.0, (hz["hasta"] as Vector3).z - desde.z).normalized()
		var cel: Vector2i = Terreno3D.celda_de(p + dir * cas * 0.3)
		var alto: float = ALTO_BLOQUEADA_CAS * cas
		if Terreno3D.en_mapa(cel) and Terreno3D.altura_en(cel) > 0 and not Terreno3D.bloqueada(cel):
			alto = Terreno3D.y_pies(cel) - suelo
		c["alto_solido"] = maxf(alto, 0.3)
	return c


## Las primitivas que no se mueven: casillas del nivel en el dominio y el tope que la rejilla no explica (barrera). En coordenadas del dominio.
## `y_min_tope` (11/11, solo el agua): la casilla del TOPE de la lógica llega al menos hasta esta altura de mundo (la lógica para el haz ahí: el agua no pasa por encima).
static func primitivas_estaticas(g: HazGas, tope: Dictionary, dir: Vector3, suelo: float, y_min_tope: float = -INF) -> PackedFloat32Array:
	var r: PackedFloat32Array = PackedFloat32Array()
	var cas: float = Terreno3D.casilla
	var xf: Transform3D = g.global_transform
	var inv: Transform3D = xf.affine_inverse()
	var lo: Vector3 = g.mundo_lo
	var hi: Vector3 = g.mundo_lo + g.mundo_tam
	var mn: Vector3 = Vector3(INF, INF, INF)
	var mx: Vector3 = -mn
	for i in 8:
		var q: Vector3 = xf * Vector3(lo.x if i & 1 == 0 else hi.x, lo.y if i & 2 == 0 else hi.y, lo.z if i & 4 == 0 else hi.z)
		mn = mn.min(q)
		mx = mx.max(q)
	var c0: Vector2i = Terreno3D.celda_de(mn)
	var c1: Vector2i = Terreno3D.celda_de(mx)
	var alto_b: float = ALTO_BLOQUEADA_CAS * cas
	var cel_tope: Vector2i = Vector2i(-99999, -99999)
	if not tope.is_empty() and y_min_tope > -INF:
		cel_tope = Terreno3D.celda_de((tope["punto"] as Vector3) + dir * cas * 0.3)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var c: Vector2i = Vector2i(cx, cz)
			if tope.has("bosque") and tope.bosque.has(c):
				continue
			var y1: float
			if not Terreno3D.en_mapa(c) or (Terreno3D.bloqueada(c) and Terreno3D.letra_de(c) != "~") or Terreno3D.cubre_hielo(c):      # 28/12: el agua honda cierra el paso a pie, no al haz (como `celda_solida`): el chorro no se veía sobre ella
				y1 = suelo + alto_b
			else:
				y1 = Terreno3D.y_pies(c)
				if c == cel_tope:
					y1 = maxf(y1, y_min_tope)            # agua: el muro bajo que para el haz no se salta por encima
				if y1 <= suelo + 0.05:
					continue                           # a ras (o más bajo: agua, foso): el suelo del dominio ya está cerrado
			var y0: float = suelo - cas
			var cen: Vector3 = Vector3((cx + 0.5) * cas, (y0 + y1) * 0.5, (cz + 0.5) * cas)
			_caja(r, inv, cen, Vector3(cas * 0.5, (y1 - y0) * 0.5, cas * 0.5), Vector3.RIGHT, Vector3.BACK)
	if not tope.is_empty():
		var p: Vector3 = tope["punto"]
		var cel: Vector2i = Terreno3D.celda_de(p + dir * cas * 0.3)
		if tope.has("bosque"):
			# Una lámina fina dejaba al solver volver a encender el chorro detrás
			# del tronco. Cerrar el dominio desde la cara tocada hasta su fondo.
			if tope.normal != Vector3.ZERO:
				var fondo := g.mundo_tam.length() * g.metros_por_unidad
				var emp: Node3D = _empujable_en(g.get_tree(), p + dir * cas * 0.3) if g.is_inside_tree() else null
				if emp != null:
					# 26/12/2026 (Pablo: «que el impacto sobre los distintos objetos sea consistente»): contra una ROCA o un BLOQUE empujable el cierre era
					# una pared sin fin (a lo ancho y a lo alto): el fuego se cortaba en un plano recto delante del objeto y no lo envolvía (pasa la cara 0 %,
					# cuando contra muro, barrera y cornisa pasa el 73-91 %). Ahora el cierre mide lo que el objeto: desde la cara tocada, su ancho y su alto.
					# El gas lo rodea por los lados y por encima como a cualquier otro sólido.
					var semi_e: Vector3 = Vector3.ONE * cas * 0.45
					var top_e: float = suelo + cas * 0.9
					for k in emp.find_children("*", "CollisionShape3D", true, false):
						if (k as CollisionShape3D).shape is BoxShape3D:
							semi_e = ((k as CollisionShape3D).shape as BoxShape3D).size * 0.5 * (k as Node3D).global_basis.get_scale()
							top_e = (k as Node3D).global_position.y + semi_e.y
							break
					var lat_e: float = minf(maxf(semi_e.x, semi_e.z), cas * 0.5)
					var y0_e: float = suelo - cas
					_caja(r, inv, Vector3(p.x, (y0_e + top_e) * 0.5, p.z) + dir * lat_e, Vector3(lat_e, (top_e - y0_e) * 0.5, lat_e), dir, dir.cross(Vector3.UP))
				else:
					_caja(r, inv, p + dir * fondo * 0.5, Vector3(fondo * 0.5, fondo, fondo), dir, dir.cross(Vector3.UP))
		elif Terreno3D.en_mapa(cel) and not Terreno3D.celda_solida(cel, 0):
			# el haz se paró contra algo que no es una casilla (una barrera ᛜ): una pared fina en el punto del choque
			var perp: Vector3 = dir.cross(Vector3.UP).normalized()
			_caja(r, inv, Vector3(p.x, suelo + 0.6 * cas * 0.5, p.z) + dir * cas * 0.1, Vector3(cas * 0.1, 0.6 * cas * 0.5 + cas * 0.5, cas * 0.6), dir, perp)
	return r


## Lo que se mueve: enemigos (cápsulas) y bloques empujables (cajas) dentro del dominio.
## `extra` (28/11, el chorro de la Coca): cuerpos que solo cuentan para ESTE haz (la jugadora, cuando el haz es de un enemigo: en sus propios haces no puede ser un obstáculo, nacen en su mano).
static func primitivas_dinamicas(g: HazGas, mundo: Node, extra: Array = [], contacto: Dictionary = {}, omitidos: Dictionary = {}) -> PackedFloat32Array:
	var r: PackedFloat32Array = PackedFloat32Array()
	if mundo == null or not mundo.is_inside_tree():
		return r
	var inv: Transform3D = g.global_transform.affine_inverse()
	var lo: Vector3 = g.mundo_lo - Vector3.ONE
	var hi: Vector3 = g.mundo_lo + g.mundo_tam + Vector3.ONE
	for n in extra:
		var cuerpo: Node3D = n as Node3D
		if cuerpo == null or not is_instance_valid(cuerpo) or not cuerpo.is_inside_tree():
			continue
		var alto_c: float = float(cuerpo.call("alto_modelo")) * cuerpo.scale.y if cuerpo.has_method("alto_modelo") else 1.2
		var radio_c: float = RADIO_CUERPO_EXTRA
		var centro_c: Vector3 = cuerpo.global_position + Vector3(0, alto_c * 0.5, 0)
		var cdc: Vector3 = inv * centro_c
		if cdc.x < lo.x or cdc.x > hi.x or cdc.z < lo.z or cdc.z > hi.z:
			continue
		var media_c: float = maxf(alto_c * 0.5 - radio_c, 0.0)
		var ac: Vector3 = inv * (centro_c - Vector3(0, media_c, 0))
		var bc: Vector3 = inv * (centro_c + Vector3(0, media_c, 0))
		r.append_array([ac.x, ac.y, ac.z, 1.0, bc.x, bc.y, bc.z, radio_c / g.metros_por_unidad, 0, 0, 0, 0])
	for n in mundo.get_tree().get_nodes_in_group("combate3d"):
		if omitidos.has(n.get_instance_id()):
			continue
		if not (n is Node3D) or not (n as Node3D).is_inside_tree():
			continue
		var radio: float = Combate3D.RADIO_CUERPO_ENEMIGO
		var alto: float = 1.0
		var centro: Vector3 = (n as Node3D).global_position + Vector3(0, 0.5, 0)
		var col: Variant = n.get("_col")
		if col is CollisionShape3D and is_instance_valid(col) and (col as CollisionShape3D).shape is CapsuleShape3D:
			var cs: CapsuleShape3D = (col as CollisionShape3D).shape as CapsuleShape3D
			radio = cs.radius * (col as Node3D).global_basis.get_scale().x
			alto = cs.height * (col as Node3D).global_basis.get_scale().y
			centro = (col as Node3D).global_position
		if n is Combate3D and is_instance_valid(n.pj) and n.pj.id == "elemental_bosque" and contacto.has("bosque"):
			radio = minf(radio, n.altura * HechizoVivo.RADIO_TRONCO_HAZ)
		var cd: Vector3 = inv * centro
		if cd.x < lo.x or cd.x > hi.x or cd.z < lo.z or cd.z > hi.z:
			continue
		if n is Combate3D:
			var pose := HechizoVivo.postura_loberno(n)
			if not pose.is_empty():
				var lomo: Vector3 = inv * pose[0]
				var cabeza: Vector3 = inv * pose[2]
				r.append_array([lomo.x, lomo.y, lomo.z, 1.0, cabeza.x, cabeza.y, cabeza.z, n.altura * 0.24 / g.metros_por_unidad, 0, 0, 0, 0])
				continue
		var media: float = maxf(alto * 0.5 - radio, 0.0)
		var a: Vector3 = inv * (centro - Vector3(0, media, 0))
		var b: Vector3 = inv * (centro + Vector3(0, media, 0))
		r.append_array([a.x, a.y, a.z, 1.0, b.x, b.y, b.z, radio / g.metros_por_unidad, 0, 0, 0, 0])
	for n in mundo.get_tree().get_nodes_in_group("empujable"):
		if not (n is Node3D):
			continue
		# La cara medida ya detiene el chorro. La caja de empuje es más
		# ancha y cortaría la llama antes de llegar al punto de las chispas.
		if contacto.has("bosque") and contacto.normal != Vector3.ZERO and contacto.bosque.has(n.get("celda")):
			continue
		var caja: CollisionShape3D = null
		for k in (n as Node).find_children("*", "CollisionShape3D", true, false):
			if (k as CollisionShape3D).shape is BoxShape3D:
				caja = k
				break
		var cen: Vector3 = (n as Node3D).global_position + Vector3(0, Terreno3D.casilla * 0.25, 0)
		var semi: Vector3 = Vector3.ONE * Terreno3D.casilla * 0.25
		var bas: Basis = (n as Node3D).global_basis.orthonormalized()
		if caja != null:
			cen = caja.global_position
			semi = (caja.shape as BoxShape3D).size * 0.5 * caja.global_basis.get_scale()
			bas = caja.global_basis.orthonormalized()
		var cd2: Vector3 = inv * cen
		if cd2.x < lo.x or cd2.x > hi.x or cd2.z < lo.z or cd2.z > hi.z:
			continue
		_caja(r, inv, cen, semi, bas.x, bas.z)
	return r


## Una caja de mundo (centro, semiejes en sus ejes ex / ez horizontales) en coordenadas del dominio: 12 floats (ver solido.glsl).
static func _caja(r: PackedFloat32Array, inv: Transform3D, cen: Vector3, semi: Vector3, ex: Vector3, ez: Vector3) -> void:
	var s: float = 1.0 / inv.basis.get_scale().x                # metros por unidad (escala uniforme)
	var c: Vector3 = inv * cen
	var exd: Vector3 = (inv.basis * Vector3(ex.x, 0.0, ex.z)).normalized()
	var ezd: Vector3 = (inv.basis * Vector3(ez.x, 0.0, ez.z)).normalized()
	r.append_array([c.x, c.y, c.z, 0.0, semi.x / s, semi.y / s, semi.z / s, 0.0, exd.x, exd.z, ezd.x, ezd.z])


func _actualizar_dinamicas(e: Dictionary, forzar: bool) -> void:
	var g: HazGas = e["g"]
	var din: PackedFloat32Array = primitivas_dinamicas(g, _mundo, e.get("extra", []) as Array, e.tope, e.omitidos)
	var firma: int = 0
	for i in din.size():
		firma = (firma * 31 + int(round(din[i] * 20.0))) & 0x7FFFFFFF
	if not forzar and firma == int(e["firma"]):
		return
	e["firma"] = firma
	var todo: PackedFloat32Array = (e["est"] as PackedFloat32Array).duplicate()
	todo.append_array(din)
	g.prims_dom = todo
	g.rehacer_solido()


# Solo el dibujo del agua acompaña el retroceso. Nunca volver a golpear,
# perseguir fuera de la franja o pasar una pieza del escenario.
func _seguir_agua(e: Dictionary) -> void:
	var ob := instance_from_id(e.tope.cuerpo_id) as Combate3D
	if not is_instance_valid(ob) or ob.muerto or not ob.is_inside_tree():
		return
	var g: HazGas = e.g
	var desde: Vector3 = e.desde
	var dir: Vector3 = e.dir
	var ch := {}
	HechizoVivo._ajustar_contacto_haz(ch, ob, desde, dir)
	if not ch.has("punto"):
		return
	var p: Vector3 = ch.punto
	var d := (p - desde).dot(dir)
	if d < 0.25 or d > minf(e.d_tope + 1.35, g.haz_cfg.largo) or absf((p - desde).dot(dir.cross(Vector3.UP))) > 0.45:
		return
	if p.distance_squared_to(e.tope.punto) < 0.0025:
		return
	var c := Terreno3D.celda_de(p)
	if not Terreno3D.en_mapa(c) or Terreno3D.celda_solida(c, 0):
		return
	var local := g.to_local(p)
	var boquilla: Vector3 = g.params.nozzle
	var fondo: float = float(g.haz_der.target.x) + float(g.haz_der.d_u)
	var escala := (local.x + fondo - boquilla.x) / minf(-0.01, local.x - boquilla.x)
	g._target_base = boquilla.lerp(local, escala)
	g.params.target = g._target_base
	e.tope.punto = p
	e.est = primitivas_estaticas(g, e.tope, dir, e.suelo, desde.y + AGUA_TOPE_SOBRE_MANO_CAS * Terreno3D.casilla)
	e.firma = -1


func _process(delta: float) -> void:
	_ms_bosque += delta * 1000.0
	var reloj_real: int = Time.get_ticks_msec()
	var quedan: Array = []
	for e in _gases:
		var g: HazGas = e["g"]
		if not is_instance_valid(g):
			continue
		var ahora: int = int(_ms_bosque) if e.simulado else reloj_real
		if ahora >= int(e["fin_todo"]):
			g.queue_free()
			continue
		if ahora >= int(e["fin_haz"]) and float(g.params["beamOn"]) > 0.5:
			g.chorro(false)
		if ahora < int(e.fin_haz) and e.elemento == "agua" and e.tope.has("cuerpo_id"):
			_seguir_agua(e)
		_actualizar_dinamicas(e, false)
		if e.has("cuerpos"):
			_cuerpos_rayo(e)
		quedan.append(e)
	_gases = quedan
	_poner_compositor()


## Los efectos de raymarch de los gases vivos en la cámara actual (un solo Compositor; los efectos que ya tuviera la cámara se conservan detrás).
func _poner_compositor() -> void:
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var efectos: Array[CompositorEffect] = []
	for e in _gases:
		var g: HazGas = e["g"]
		if is_instance_valid(g) and g.efecto != null:
			efectos.append(g.efecto)
	if cam != _cam:
		_soltar_camara()
		_cam = cam
		_comp_previo = cam.compositor if cam != null else null
		_n_efectos = -1
	if _cam == null or not is_instance_valid(_cam):
		return
	if efectos.size() == _n_efectos and _cam.compositor == _comp:
		return
	_n_efectos = efectos.size()
	if efectos.is_empty():
		_cam.compositor = _comp_previo
		return
	_comp = Compositor.new()
	var todos: Array[CompositorEffect] = efectos.duplicate()
	if _comp_previo != null:
		todos.append_array(_comp_previo.compositor_effects)
	_comp.compositor_effects = todos
	_cam.compositor = _comp


func _soltar_camara() -> void:
	if _cam != null and is_instance_valid(_cam) and _cam.compositor == _comp:
		_cam.compositor = _comp_previo
	_cam = null


func _exit_tree() -> void:
	_soltar_camara()


## El AguaToy HAZ que acompaña al gas de agua: no tiene luz propia, así que no se ve nada de él (el chorro, la lámina, el abanico y las gotas los dibuja el gas).
## Sigue vivo (su vida y su «morir» de siempre) para que VfxToyJuego lo cuente y lo retire igual que sin gas.
static func ocultar_toy(t: Node3D) -> void:
	t.visible = false


## El RayoToy HAZ que acompaña al gas de rayo: se queda con sus luces (el destello); el trazo, los arcos y las chispas los dibuja el gas.
static func solo_luces(t: Node3D) -> void:
	for n in t.find_children("*", "", true, false):
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).visible = false


## El FuegoToy HAZ que acompaña al gas: se queda SOLO con su luz (la mancha del suelo, `luz_suelo_haz`, y su OmniLight «Luz», con su vida y su latido de siempre);
## el chorro, las láminas, la salpicadura y las chispas de las láminas los dibuja el gas.
static func solo_luz(t: Node3D) -> void:
	for n in t.find_children("*", "", true, false):
		if n is GPUParticles3D:
			(n as GPUParticles3D).emitting = false
			(n as GPUParticles3D).visible = false
		elif n is GeometryInstance3D and not (n as Node).is_in_group(FuegoToy.HAZ_GRUPO_LUZ_SUELO):
			(n as GeometryInstance3D).visible = false
