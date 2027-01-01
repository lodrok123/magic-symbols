class_name SueloAvanza
extends Node3D

## 31/12/2026 (Pablo: «Flecha mueve el suelo; Haz y Muro le dan forma») · interruptor `GlifoSuelo.SUELO_AVANZA`, encendido de serie desde que Pablo jugó sus cuatro salas ese día.
## Suelo + Flecha ya no deja una fila quieta: avanza. Un nodo por lanzamiento, con el reloj del juego (`Lanzador3D._avanzar_caducidades`), sin timers ni tweens en la lógica.
## La figura son CARRILES independientes: Haz = 1 carril de largo n; Muro = n carriles de largo 1; sin raya = 1 de 1. Cada carril guarda el camino de centros por los que pasa su cabeza (`camino[i]` = la casilla a
## `i` casillas del arranque), y su pieza `k` va `k` casillas por detrás EN ESE CAMINO: así gira y rebota como una serpiente.
##   · fuego, agua y «lo demás»: la pieza es la trampa de siempre en movimiento. Toca cada casilla que pisa; con un enemigo dentro, explota; al parar se queda como la trampa normal.
##   · tierra: la pieza es una losa que sale bajo los pies y lleva a quien va encima (mismas ideas que `LosaMontada`, que no se toca).

const VEL_CAS: float = 2.5           ## casillas/s de crucero
const T_ARRANQUE: float = 0.3        ## s hasta coger la velocidad (arranque suave)
const T_SUBE: float = 0.25           ## s que tarda la losa en asomar bajo los pies
const T_DESHACE: float = 0.35        ## s que tarda en hundirse una losa que se deshace
const ALCANCE_BASE_CAS: int = 4      ## si el hechizo con Suelo no trae `distancia_max`: 4 casillas + 1 por flecha de más
const ALTO: float = LosaMontada.ALTO


class Carril:
	var camino: Array[Vector2i] = []      ## [0] = arranque (sin Posición, la fila de sus pies)
	var paso: Vector2i = Vector2i(0, -1)
	var s: float = 0.0                    ## casillas recorridas por la cabeza
	var largo: int = 1
	var alcance: int = 4
	var base: float = 0.0                 ## cota del suelo de salida
	var origen: Vector2i = Vector2i.ZERO  ## la casilla de salida del lanzamiento (para las alturas y para volver si se hunde)
	var rebotes: int = 0
	var losa: bool = false
	var cruzo: bool = false               ## la cabeza de la losa ya ha pasado sobre el vacío
	var parado: bool = false
	var motivo: String = ""
	var objeto_en: Vector2i = Vector2i.ZERO
	var piezas: Array = []                ## [{viva: bool, nodo: Node3D}] ; la 0 es la cabeza
	var golpeados: Dictionary = {}        ## losa: ids de los enemigos ya empujados


## Casillas que alguna losa en marcha mantiene pisables (compartidas entre lanzamientos): {casilla: {n, antes}}.
static var _marcas: Dictionary = {}

var lanz: Lanzador3D = null
var hechizo: Hechizo = null
var carriles: Array[Carril] = []
var losa: bool = false
var posicion: bool = false
var grupo: int = 0
var _t: float = 0.0
var _vel: float = 0.0
var _mias: Dictionary = {}
var _deshaciendo: Array = []             ## [{nodo, t, y}]
var _llevaba: Node3D = null              ## la losa que lleva a la jugadora
var _acabado: bool = false


# ---------------------------------------------------------------------------------------------------------------- la figura

## Casillas que recorre la cabeza: lo mismo que la flecha.
static func alcance(h: Hechizo) -> int:
	if h.distancia_max > 0.0:
		return roundi(h.distancia_max)
	return ALCANCE_BASE_CAS + maxi(int(h.glifos.get("flecha", 1)) - 1, 0)


## {largo, ancho} de la figura: Muro (criterio de `GlifoSuelo.es_de_traves`), Haz o una sola pieza.
static func figura(h: Hechizo) -> Dictionary:
	var n: int = GlifoSuelo.largo_tramo(h) if h.elemento == "tierra" else GlifoSuelo.largo_reguero(h)
	if GlifoSuelo.de_muro(h):
		return {"largo": 1, "ancho": n}
	if h.glifos_linea() > 0:
		return {"largo": n, "ancho": 1}
	return {"largo": 1, "ancho": 1}


## Los carriles en su arranque (el central el primero), sin mirar todavía si caben.
static func _arranques(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Array[Carril]:
	var res: Array[Carril] = []
	var c0: Vector2i = GlifoSuelo.celda_de_plantar(lanzador, h, origen)
	if not Terreno3D.en_mapa(c0):
		return res
	var paso: Vector2i = GlifoSuelo.paso_de(dir)
	var f: Dictionary = figura(h)
	var lat := Vector2i(-paso.y, paso.x)
	for off in GlifoSuelo.orden_de_traves(lanzador, h, origen, c0, paso, int(f["ancho"])):
		var k := Carril.new()
		k.camino = [c0 + lat * int(off)]
		k.paso = paso
		k.largo = int(f["largo"])
		k.alcance = alcance(h)
		k.base = Terreno3D.y_pies(c0)
		k.origen = c0
		k.rebotes = h.rebotes
		k.losa = h.elemento == "tierra"
		res.append(k)
	return res


## Por qué el carril no puede ni salir (""= sale). Un objeto reactivo delante NO impide salir: se le golpea.
static func _motivo_salida(h: Hechizo, k: Carril) -> String:
	var con_pos: bool = h.glifos.has("posicion")
	var c: Vector2i = k.camino[0] if con_pos else k.camino[0] + k.paso
	if k.losa:
		var suelo: String = que_hay(k.camino[0], k.origen)
		if suelo == "tope" or suelo == "agua":
			return "no hay dónde sacar la losa"
		return "hay una pared delante" if que_hay(c, k.origen) == "tope" else ""
	var motivo: String = GlifoSuelo._motivo_casilla_reguero(h, c, k.base)
	if motivo != "" and Terreno3D.en_mapa(c) and Terreno3D.bloqueada(c) and not _objetos_en_de(c).is_empty():
		return ""
	return motivo


static func rechazo(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> String:
	var lista: Array[Carril] = _arranques(lanzador, h, origen, dir)
	if lista.is_empty():
		return "fuera del mapa"
	if h.elemento == "tierra":
		var m: String = GlifoSuelo._motivo_origen_tramo(lista[0].origen)
		if m != "":
			return m
	return _motivo_salida(h, lista[0])


# ---------------------------------------------------------------------------------------------------------------- el camino

## Qué hay en `c` para una losa que salió de `origen`: "vacio" (se cruza), "agua" (se hunde), "lava" (se cubre), "firme" o "tope" (pared).
static func que_hay(c: Vector2i, origen: Vector2i) -> String:
	if not Terreno3D.en_mapa(c):
		return "tope"
	var ajena: bool = Terreno3D.plataformas_tierra.has(c) and not _marcas.has(c)
	if Terreno3D.es_vacio(c):
		return "vacio"
	if Terreno3D.es_agua(c):
		return "vacio" if ajena else "agua"
	if Terreno3D.es_hueco_cauce(c):
		return "vacio"
	if Lava3D.en(c) != null:
		return "lava"
	if Terreno3D.bloqueada(c) or Terreno3D.altura_en(c) != Terreno3D.altura_en(origen) or Lanzador3D.celda_solida(c, 0):
		return "tope"
	return "firme"


static func _objetos_en(arbol: SceneTree, c: Vector2i) -> Array:
	var res: Array = []
	for n in arbol.get_nodes_in_group("reactivo3d"):
		if n is Node3D and not HechizoVivo.fuera_de_juego(n) and Terreno3D.celda_de((n as Node3D).global_position) == c:
			res.append(n)
	return res


static func _objetos_en_de(c: Vector2i) -> Array:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	return [] if arbol == null else _objetos_en(arbol, c)


## Buscar: hacia dónde girar 90° en el centro de `c` (Vector2i.ZERO = sigue recto).
static func _giro(h: Hechizo, k: Carril, c: Vector2i) -> Vector2i:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return Vector2i.ZERO
	var mejor: Vector2i = Vector2i.ZERO
	var mejor_d: float = HechizoVivo.BUSCA_ALCANCE_CAS + 0.001
	for e in arbol.get_nodes_in_group("combate3d"):
		if not is_instance_valid(e) or e.get("muerto") == true or HechizoVivo.fuera_de_juego(e) or (e.has_method("apuntable") and not e.apuntable()):
			continue
		var ce: Vector2i = Terreno3D.celda_de((e as Node3D).global_position)
		if ce == c or not Terreno3D.en_mapa(ce) or Terreno3D.altura_en(ce) != Terreno3D.altura_en(c):
			continue
		var d: float = Vector2(ce - c).length()
		if d < mejor_d and Terreno3D.linea_libre(Terreno3D.centro_de(c, k.base), Terreno3D.centro_de(ce, k.base), {ce: true}):
			mejor_d = d
			mejor = ce - c
	if mejor == Vector2i.ZERO:
		return Vector2i.ZERO
	var lat := Vector2i(-k.paso.y, k.paso.x)
	var frente: int = mejor.x * k.paso.x + mejor.y * k.paso.y
	var lado: int = mejor.x * lat.x + mejor.y * lat.y
	if lado == 0 or (frente > 0 and absi(lado) <= frente):
		return Vector2i.ZERO
	var nuevo: Vector2i = lat * signi(lado)
	return nuevo if GlifoSuelo._motivo_casilla_reguero(h, c + nuevo, k.base) == "" else Vector2i.ZERO


static func _parar(k: Carril, motivo: String) -> void:
	k.parado = true
	k.motivo = motivo


## Con la cabeza en el centro de `camino.back()`: añade la casilla siguiente o para el carril. Devuelve "gira", "rebota" o "". La usan el juego y la previsión.
static func siguiente(h: Hechizo, k: Carril) -> String:
	var i: int = k.camino.size() - 1
	var c: Vector2i = k.camino[i]
	var hizo: String = ""
	if k.losa and i > 0 and k.cruzo and que_hay(c, k.origen) == "firme":
		_parar(k, "llega")
		return hizo
	if i >= k.alcance:
		_parar(k, "alcance")
		return hizo
	if not k.losa and h.busca > 0.0:
		var g: Vector2i = _giro(h, k, c)
		if g != Vector2i.ZERO:
			k.paso = g
			hizo = "gira"
	for intento in 2:
		var d: Vector2i = c + k.paso
		var motivo: String = ""
		var rebota: bool = false
		if k.losa:
			if que_hay(d, k.origen) == "tope":
				motivo = "pared"
				rebota = true
		else:
			motivo = GlifoSuelo._motivo_casilla_reguero(h, d, k.base)
			if motivo != "" and Terreno3D.en_mapa(d) and Terreno3D.bloqueada(d) and not _objetos_en_de(d).is_empty():
				k.objeto_en = d
				_parar(k, "objeto")
				return hizo
			# Solo rebota en pared, objeto, escalón o borde: en el agua y el vacío se para.
			rebota = motivo in ["fuera del mapa", "la casilla está ocupada", "el suelo cambia de altura", "ya hay una plataforma"]
		if motivo == "":
			k.camino.append(d)
			return hizo
		if not rebota or k.rebotes <= 0 or intento > 0:
			_parar(k, motivo)
			return hizo
		k.rebotes -= 1
		k.paso = -k.paso
		hizo = "rebota"
	return hizo


## La previsión, sin construir nada: {pasan: [casillas por las que pasa], paran: [casillas donde se queda]}.
static func recorrido(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var pasan: Array[Vector2i] = []
	var paran: Array[Vector2i] = []
	var con_pos: bool = h.glifos.has("posicion")
	for k in _arranques(lanzador, h, origen, dir):
		if _motivo_salida(h, k) != "":
			continue
		siguiente(h, k)
		while not k.parado:
			if k.losa:
				var q: String = que_hay(k.camino.back(), k.origen)
				k.cruzo = k.cruzo or q == "vacio"
				if q == "agua":
					break
			siguiente(h, k)
		for i in range(0 if con_pos else 1, k.camino.size()):
			if not pasan.has(k.camino[i]):
				pasan.append(k.camino[i])
		for n in k.largo:
			var j: int = k.camino.size() - 1 - n
			if j >= (0 if con_pos else 1) and not paran.has(k.camino[j]):
				paran.append(k.camino[j])
	return {"pasan": pasan, "paran": paran}


# ---------------------------------------------------------------------------------------------------------------- lanzar

## Crea el nodo del lanzamiento. Devuelve las piezas de la figura que salen (0 = no salió).
static func lanzar(lanzador: Lanzador3D, h: Hechizo, origen: Vector3, dir: Vector3) -> int:
	var a := SueloAvanza.new()
	a.name = "SueloAvanza"
	a.lanz = lanzador
	a.hechizo = h
	a.losa = h.elemento == "tierra"
	a.posicion = h.glifos.has("posicion")
	for k in _arranques(lanzador, h, origen, dir):
		if _motivo_salida(h, k) == "":
			for n in k.largo:
				k.piezas.append({"viva": true, "nodo": null})
			a.carriles.append(k)
	if a.carriles.is_empty():
		a.free()
		return 0
	GlifoSuelo._grupos_creados += 1
	a.grupo = GlifoSuelo._grupos_creados
	lanzador.mundo.add_child(a)
	var k0: Carril = a.carriles[0]
	var total: int = a.carriles.size() * k0.largo
	PlayLog.event("suelo_avanza", {"elemento": h.elemento, "celda": [k0.origen.x, k0.origen.y], "paso": [k0.paso.x, k0.paso.y], "largo": k0.largo,
		"ancho": a.carriles.size(), "alcance": k0.alcance})
	lanzador._sonar_fase_v2("impacto", h.elemento, "abajo", Terreno3D.centro_de(k0.origen, k0.base))
	lanzador.iniciar_avance(a)
	for k in a.carriles:
		if a.posicion:
			a._llegar(k)
		else:
			a._decidir(k)
	a._dibujar(1.0 if not a.losa else 0.0)
	if a.losa:
		a._marcar_todas(0.0)
	return total


# ---------------------------------------------------------------------------------------------------------------- la vida

func avanzar(delta: float) -> void:
	if _acabado:
		return
	_t += delta
	_avanzar_deshechas(delta)
	var f: float = clampf(_t / T_SUBE, 0.0, 1.0) if losa else 1.0
	if f < 1.0:
		_dibujar(f)
		_marcar_todas(f)
		return
	_vel = minf(VEL_CAS, _vel + VEL_CAS / T_ARRANQUE * delta)
	var j: Jugador3D = _jugador()
	var encima: Node3D = _losa_bajo(j)
	var antes: Vector3 = encima.global_position if encima != null else Vector3.ZERO
	for k in carriles:
		var resto: float = _vel * delta
		var vueltas: int = 0
		while not k.parado and resto > 0.000001 and vueltas < 8:
			vueltas += 1
			var falta: float = float(k.camino.size() - 1) - k.s
			var m: float = minf(resto, falta)
			k.s += m
			resto -= m
			if float(k.camino.size() - 1) - k.s <= 0.000001:
				k.s = float(k.camino.size() - 1)
				_llegar(k)
	_dibujar(1.0)
	if encima != null and is_instance_valid(encima):
		var d: Vector3 = encima.global_position - antes
		d.y = 0.0
		j.position += d
	_llevaba = encima
	if losa:
		_empujar()
		_marcar_todas(1.0)
	else:
		_saltar_con_enemigo()
	for k in carriles.duplicate():
		if k.parado:
			_dejar(k)
	if carriles.is_empty() and _deshaciendo.is_empty():
		_acabar()


## La cabeza llega al centro de una casilla: la toca (o mira qué hay, la losa) y decide adónde sigue.
func _llegar(k: Carril) -> void:
	var i: int = k.camino.size() - 1
	var c: Vector2i = k.camino[i]
	if k.losa:
		var q: String = que_hay(c, k.origen)
		k.cruzo = k.cruzo or q == "vacio"
		if q == "agua":
			_parar(k, "agua")
			return
		if q == "lava":
			var lava: Lava3D = Lava3D.en(c)
			if lava != null and lava.cubrir_con_tierra(c):
				GlifoSuelo.efecto_asentar(lanz, c, Terreno3D.y_pies(c))
	else:
		GlifoSuelo.tocar_casilla(lanz, hechizo, c)
	_decidir(k)


func _decidir(k: Carril) -> void:
	var c: Vector2i = k.camino.back()
	var hizo: String = siguiente(hechizo, k)
	if hizo != "":
		PlayLog.event("suelo_avanza_" + hizo, {"celda": [c.x, c.y], "paso": [k.paso.x, k.paso.y]})


## Dónde está la pieza `n` del carril: {nacida, pos (en el plano), celda, d (casillas recorridas)}.
func _sitio(k: Carril, n: int) -> Dictionary:
	var d: float = k.s - float(n)
	if d < -0.000001:
		return {"nacida": false, "d": d}
	d = clampf(d, 0.0, float(k.camino.size() - 1))
	var i: int = int(floor(d + 0.000001))
	var a: Vector3 = Terreno3D.centro_de(k.camino[i], k.base)
	var b: Vector3 = Terreno3D.centro_de(k.camino[mini(i + 1, k.camino.size() - 1)], k.base)
	return {"nacida": true, "d": d, "pos": a.lerp(b, d - float(i)), "celda": k.camino[clampi(roundi(d), 0, k.camino.size() - 1)]}


func _nueva_pieza(pos: Vector3) -> Node3D:
	var n: Node3D
	if losa:
		n = Node3D.new()
		var malla: Mesh = TierraToy.malla_roca(TierraToy.MALLA_PLATAFORMA)
		var m := MeshInstance3D.new()
		m.mesh = malla
		m.material_override = TierraToy.material_plataforma()
		m.transform = TierraToy.asentar(malla, Basis.IDENTITY, Terreno3D.casilla, ALTO, Terreno3D.casilla, Vector3.ZERO)
		n.add_child(m)
	else:
		n = GlifoSueloVfx.trampa(hechizo.elemento, GlifoSuelo.color_de(hechizo), Terreno3D.casilla * GlifoSueloVfx.LADO_SIMBOLO_CAS)
		if n is GlifoSueloVfx.CasillaViva.Trampa:
			(n as GlifoSueloVfx.CasillaViva.Trampa).agacha = []      # la hierba se agacha al quedarse quieta, no al pasar
	n.position = pos
	add_child(n)
	return n


## Coloca las piezas. `f` = cuánto ha asomado la losa (1 en las demás).
func _dibujar(f: float) -> void:
	for k in carriles:
		for n in k.piezas.size():
			var p: Dictionary = k.piezas[n]
			if not bool(p["viva"]):
				continue
			var sitio: Dictionary = _sitio(k, n)
			if not bool(sitio["nacida"]):
				continue
			var pos: Vector3 = sitio["pos"]
			if losa:
				pos.y = k.base - ALTO * (1.0 - f)
			else:
				pos.y = k.base + GlifoSueloVfx.ALTO_CAPA_M
				if Terreno3D.perfil_relieve.is_valid():
					pos.y += Terreno3D.relieve_terreno_en(pos)
			if p["nodo"] == null:
				p["nodo"] = _nueva_pieza(pos)
			else:
				(p["nodo"] as Node3D).global_position = pos


## Un enemigo en la casilla de una pieza: esa pieza explota como la trampa; las demás siguen.
func _saltar_con_enemigo() -> void:
	for k in carriles:
		for n in k.piezas.size():
			var p: Dictionary = k.piezas[n]
			if not bool(p["viva"]):
				continue
			var sitio: Dictionary = _sitio(k, n)
			if not bool(sitio["nacida"]) or (not posicion and float(sitio["d"]) < 0.5):
				continue
			var dentro: Array = HechizoVivo.nodos_en(lanz, "combate3d", {sitio["celda"]: true})
			if not dentro.is_empty():
				_explotar(p, sitio["celda"], dentro[0] as Node3D)


func _explotar(p: Dictionary, c: Vector2i, pisa: Node3D) -> void:
	var s: GlifoSuelo = GlifoSuelo._montar(lanz, hechizo, c, GlifoSuelo.Caso.TRAMPA, GlifoSuelo.vida_de(GlifoSuelo.Caso.TRAMPA, hechizo), grupo, p["nodo"] as Node3D)
	p["viva"] = false
	p["nodo"] = null
	s._explotar(pisa)


## La losa empuja: un enemigo en la casilla de delante recibe una vez el golpe del hechizo y la losa sigue.
func _empujar() -> void:
	if hechizo.fuente == null:
		return
	for k in carriles:
		if k.parado:
			continue
		var c: Vector2i = k.camino.back()
		for e in HechizoVivo.nodos_en(lanz, "combate3d", {c: true}):
			var id: int = (e as Object).get_instance_id()
			if k.golpeados.has(id):
				continue
			k.golpeados[id] = true
			var hd: Hechizo = hechizo.copiar()
			hd.eventos = {}
			lanz._golpear(e, hechizo.fuente, Vector3(k.paso.x, 0.0, k.paso.y), (e as Node3D).global_position, 0, false, Terreno3D.centro_de(c - k.paso, k.base), hd)


# ---------------------------------------------------------------------------------------------------------------- al parar

func _dejar(k: Carril) -> void:
	carriles.erase(k)
	var cabeza: Vector2i = k.camino.back()
	var quedan: int = k.piezas.filter(func(p: Dictionary) -> bool: return bool(p["viva"])).size()
	PlayLog.event("suelo_avanza_para", {"celda": [cabeza.x, cabeza.y], "motivo": k.motivo, "piezas": quedan, "losa": k.losa})
	if k.losa:
		_dejar_losas(k)
	else:
		if k.motivo == "objeto":
			_contra_objeto(k)
		_dejar_trampas(k)
	lanz._sonar_fase_v2("impacto", hechizo.elemento, "abajo", Terreno3D.centro_de(cabeza, k.base))


## La cabeza da contra un reactivo: explota contra él (la explosión le golpea). Si la cabeza ya no estaba, el golpe va directo.
func _contra_objeto(k: Carril) -> void:
	var p: Dictionary = k.piezas[0]
	if bool(p["viva"]) and p["nodo"] != null:
		_explotar(p, k.camino.back(), null)
		return
	if hechizo.fuente == null:
		return
	for obj in _objetos_en(get_tree(), k.objeto_en):
		var hd: Hechizo = hechizo.copiar()
		hd.eventos = {}
		lanz._golpear(obj, hechizo.fuente, Vector3(k.paso.x, 0.0, k.paso.y), (obj as Node3D).global_position, 0, false, Terreno3D.centro_de(k.camino.back(), k.base), hd)


func _dejar_trampas(k: Carril) -> void:
	var dura: float = GlifoSuelo.vida_de(GlifoSuelo.Caso.TRAMPA, hechizo)
	for n in k.piezas.size():
		var p: Dictionary = k.piezas[n]
		var nodo: Node3D = p["nodo"] as Node3D
		if not bool(p["viva"]) or nodo == null:
			continue
		var i: int = roundi(k.s - float(n))
		var c: Vector2i = k.camino[clampi(i, 0, k.camino.size() - 1)]
		var sobra: bool = i < (0 if posicion else 1)          # la que no llegó a salir de sus pies
		for s in lanz.suelos_vivos():
			var v: GlifoSuelo = s as GlifoSuelo
			if sobra or v.celda != c:
				continue
			if v.grupo == grupo:
				sobra = true                                  # dos piezas en la misma casilla = una
			else:
				v.retirar("sustituido")
		p["nodo"] = null
		if sobra:
			nodo.queue_free()
			continue
		var t: GlifoSuelo = GlifoSuelo._montar(lanz, hechizo, c, GlifoSuelo.Caso.TRAMPA, dura, grupo, nodo)
		t.agachar_hierba()


func _dejar_losas(k: Carril) -> void:
	_marcar_todas(1.0)          # suelta las del carril que ya no está antes de construir nada
	var j: Jugador3D = _jugador()
	for n in k.piezas.size():
		var p: Dictionary = k.piezas[n]
		var nodo: Node3D = p["nodo"] as Node3D
		p["nodo"] = null
		if nodo == null:
			continue
		var i: int = roundi(k.s - float(n))
		var c: Vector2i = k.camino[clampi(i, 0, k.camino.size() - 1)]
		var q: String = que_hay(c, k.origen)
		if k.motivo == "agua" and n == 0:
			var llevaba: bool = nodo == _llevaba
			nodo.queue_free()
			TierraHundida.hundir(lanz, c, Terreno3D.casilla * 0.8, "losa")
			if llevaba and j != null:
				j.caer_de_plataforma(c, k.origen)
		elif q == "vacio" or q == "agua":
			# sobre el vacío se queda como una losa de las de siempre (misma altura y misma malla: sin salto)
			nodo.queue_free()
			if not Terreno3D.plataformas_tierra.has(c) or _marcas.has(c):
				var celdas: Array[Vector2i] = [c]
				lanz.levantar_plataforma_tierra(celdas, GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, hechizo), k.base, 0.001)
		else:
			# sobre firme se deshace; si no ha cruzado nada, deja la capa de tierra
			if not k.cruzo and i >= (0 if posicion else 1) and q == "firme" and not _hay_suelo_mio(c):
				GlifoSuelo._montar(lanz, hechizo, c, GlifoSuelo.Caso.CAPA_TIERRA, GlifoSuelo.vida_de(GlifoSuelo.Caso.CAPA_TIERRA, hechizo), grupo)
				GlifoSuelo.efecto_asentar(lanz, c, k.base)
			_deshaciendo.append({"nodo": nodo, "t": 0.0, "y": nodo.global_position.y})


func _hay_suelo_mio(c: Vector2i) -> bool:
	return lanz.suelos_vivos().any(func(s: Variant) -> bool: return (s as GlifoSuelo).celda == c and (s as GlifoSuelo).grupo == grupo)


func _avanzar_deshechas(delta: float) -> void:
	for d in _deshaciendo.duplicate():
		d["t"] = float(d["t"]) + delta
		var f: float = clampf(float(d["t"]) / T_DESHACE, 0.0, 1.0)
		var nodo: Node3D = d["nodo"]
		nodo.global_position.y = float(d["y"]) - ALTO * f
		if f >= 1.0:
			nodo.queue_free()
			_deshaciendo.erase(d)


# ---------------------------------------------------------------------------------------------------------------- la jugadora y lo pisable

func _jugador() -> Jugador3D:
	return lanz.jugador as Jugador3D if lanz != null and is_instance_valid(lanz) else null


## La losa que lleva a la jugadora: la de antes si sigue debajo; si no, la más cercana.
func _losa_bajo(j: Jugador3D) -> Node3D:
	if not losa or j == null:
		return null
	var medio: float = Terreno3D.casilla * 0.5 + 0.01
	var mejor: Node3D = null
	var mejor_d: float = INF
	for k in carriles:
		for p in k.piezas:
			var n: Node3D = p["nodo"] as Node3D
			if n == null:
				continue
			var d: Vector3 = j.position - n.global_position
			if absf(d.x) > medio or absf(d.z) > medio or absf(d.y - ALTO) >= 0.3:
				continue
			if n == _llevaba:
				return n
			var l: float = Vector2(d.x, d.z).length()
			if l < mejor_d:
				mejor_d = l
				mejor = n
	return mejor


func _marcar_todas(f: float) -> void:
	var quiero: Dictionary = {}
	for k in carriles:
		if k.parado:
			continue
		for p in k.piezas:
			var n: Node3D = p["nodo"] as Node3D
			if n != null:
				quiero[Terreno3D.celda_de(n.global_position)] = k.base + ALTO * f
	var j: Jugador3D = _jugador()
	var encima: Node3D = _losa_bajo(j)
	if encima != null:
		quiero[Terreno3D.celda_de(j.position)] = encima.global_position.y + ALTO      # la suya también se pisa, vaya adelantada o retrasada
	for c in _mias.keys():
		if not quiero.has(c):
			_soltar(c)
	for c in quiero:
		if not _mias.has(c):
			_mias[c] = true
			if not _marcas.has(c):
				_marcas[c] = {"n": 0, "antes": null if _cubierta(c) else Terreno3D.plataformas_tierra.get(c, null)}
			_marcas[c]["n"] = int(_marcas[c]["n"]) + 1
		Terreno3D.plataformas_tierra[c] = quiero[c]


## ¿Hay en `c` una losa de las de siempre, ya asentada? (entonces no es nuestra y no se borra)
func _cubierta(c: Vector2i) -> bool:
	if lanz == null or not is_instance_valid(lanz):
		return false
	return lanz._plataformas_tierra.any(func(p: Dictionary) -> bool: return not p.has("asienta") and (p["celdas"] as Array).has(c))


func _soltar(c: Vector2i) -> void:
	_mias.erase(c)
	if not _marcas.has(c):
		return
	_marcas[c]["n"] = int(_marcas[c]["n"]) - 1
	if int(_marcas[c]["n"]) > 0:
		return
	var antes: Variant = _marcas[c]["antes"]
	_marcas.erase(c)
	if _cubierta(c):
		return
	if antes == null:
		Terreno3D.plataformas_tierra.erase(c)
	else:
		Terreno3D.plataformas_tierra[c] = antes


func _acabar() -> void:
	if _acabado:
		return
	_acabado = true
	for c in _mias.keys():
		_soltar(c)
	if lanz != null and is_instance_valid(lanz):
		lanz.avance_acabado(self)
	queue_free()


func _exit_tree() -> void:
	for c in _mias.keys():
		_soltar(c)          # cambio de nivel o nodo liberado: sin restos en `plataformas_tierra`
