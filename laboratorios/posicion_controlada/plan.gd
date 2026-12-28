extends RefCounted
## EL PLAN: un solo cálculo de qué hace un lanzamiento. Marco, choque y dibujo leen esto y nada más.
## Puro (sin nodos). Los números del hechizo salen de `Hechizo.construir`; aquí solo está lo propio de la sala:
## niveles de altura, radio de Posición y en qué casillas cae cada forma.

const Mundo = preload("mundo.gd")
const Reglas = preload("reglas.gd")

const CELDA: float = 2.3                          ## unidades por casilla (la del juego)
const ALTURA_BRASERO_U: float = 1.9               ## hasta dónde hay que llegar para prenderlo
const DURA_HAZ_S: float = 3.0                     ## el haz del juego dura lo que se sostiene; aquí, un golpe fijo
const RUNAS: Dictionary = {"agua": "res://nucleo/water_rune.tres", "fuego": "res://nucleo/fire_rune.tres", "tierra": "res://nucleo/earth_rune.tres"}
const GLIFOS: Array[String] = ["linea_x", "linea_z", "flecha", "rebote", "buscar", "raido", "suelo", "retardo", "altura", "posicion"]
const NOMBRES: Dictionary = {"linea_x": "Haz", "linea_z": "Muro", "flecha": "Flecha", "rebote": "Rebote", "buscar": "Buscar",
	"raido": "Pulso", "suelo": "Suelo", "retardo": "Carga", "altura": "Altura", "posicion": "Posición"}
## B cambia UNA cosa respecto a A; C y D cambian UNA cosa respecto a B. radio 0 = una casilla por cada glifo Posición.
const VARIANTES: Dictionary = {
	"A": {"nombre": "Como el juego", "bajo_pies": false, "radio": 3, "niveles": 1},
	"B": {"nombre": "Bajo los pies", "bajo_pies": true, "radio": 3, "niveles": 1},
	"C": {"nombre": "Radio por glifo", "bajo_pies": true, "radio": 0, "niveles": 1},
	"D": {"nombre": "Altura 2", "bajo_pies": true, "radio": 3, "niveles": 2},
}
## Lo que cambia de una forma a otra: figura del toy (orden de su enum), si es sólido y si cierra el paso.
const BOLA: int = 0
const MURO: int = 1
const PILAR: int = 2
const HAZ: int = 4
const LOSA: int = 5                               ## solo existe en TierraToy
const TIPOS: Dictionary = {
	"pilar": {"nombre": "Pilar", "figura": PILAR, "solido": true, "bloquea": false},
	"muro_tierra": {"nombre": "Muro de tierra", "figura": MURO, "solido": true, "bloquea": true},
	"losa": {"nombre": "Losa", "figura": LOSA, "solido": true, "bloquea": false},
	"puente": {"nombre": "Tramo de suelo", "figura": LOSA, "solido": true, "bloquea": false},
	"muro": {"nombre": "Muro", "figura": MURO, "solido": false, "bloquea": false},
	"columna": {"nombre": "Columna", "figura": PILAR, "solido": false, "bloquea": false},
	"haz": {"nombre": "Haz", "figura": HAZ, "solido": false, "bloquea": false},
	"flecha": {"nombre": "Flecha", "figura": BOLA, "solido": false, "bloquea": false},
	"trampa": {"nombre": "Trampa", "figura": PILAR, "solido": false, "bloquea": false},
	"toque": {"nombre": "Toque", "figura": BOLA, "solido": false, "bloquea": false},
	"bola": {"nombre": "Bola quieta", "figura": BOLA, "solido": false, "bloquea": false},
}

static var _hechizos: Dictionary = {}


static func total(glifos: Dictionary) -> int:
	var n: int = 0
	for g in glifos:
		n += int(glifos[g])
	return n


## El hechizo del juego para esta receta (guardado: la búsqueda lo pide miles de veces).
static func hechizo(glifos: Dictionary, elemento: String) -> Hechizo:
	var limpios: Dictionary = {}
	var clave: String = elemento
	for g in GLIFOS:
		var n: int = int(glifos.get(g, 0))
		if n > 0:
			limpios[g] = n
			clave += " %s%d" % [g, n]
	if not _hechizos.has(clave):
		var h: Hechizo = Hechizo.construir(load(RUNAS[elemento]) as RuneData, limpios)
		if Hechizo.es_toque_de(elemento, total(limpios)):
			h.como_toque()
		_hechizos[clave] = h
	return _hechizos[clave]


static func radio(glifos: Dictionary, variante: Dictionary) -> int:
	var n: int = int(glifos.get("posicion", 0))
	if n == 0:
		return 0
	return int(variante["radio"]) if int(variante["radio"]) > 0 else mini(n, 3)


static func calcular(glifos: Dictionary, elemento: String, casilla: Vector2i, jugadora: Vector2i, dir: Vector2i, mundo: Dictionary, variante: Dictionary) -> Dictionary:
	var h: Hechizo = hechizo(glifos, elemento)
	var apunta: bool = int(glifos.get("posicion", 0)) > 0
	var origen: Vector2i = casilla if apunta else jugadora + dir
	var tipo: String = _tipo(h, glifos, elemento)
	# El suelo sin Posición se planta a los pies; solo la losa de tierra sale delante (regla del juego).
	if not apunta and tipo in ["trampa", "puente"]:
		origen = jugadora
	var plan: Dictionary = {"vale": true, "motivo": "", "avisos": _avisos(h, glifos, tipo, variante), "hechizo": h, "tipo": tipo, "elemento": elemento,
		"origen": origen, "dir": dir, "casillas": [] as Array[Vector2i], "recorrido": [] as Array[Vector2i], "base": 0.0, "niveles": 0, "sube": 0.0,
		"solido": bool(TIPOS[tipo]["solido"]), "bloquea": bool(TIPOS[tipo]["bloquea"]), "altura_u": 0.0, "enciende": false,
		"dura": h.persiste + h.permanencia, "carga": h.retardo, "tinta": h.coste_tinta}
	plan["base"] = Mundo.altura(mundo, origen)
	_medidas(plan, h, glifos)
	_casillas(plan, h, mundo)
	var motivo: String = Reglas.motivo(plan, glifos, jugadora, mundo, variante, GLIFOS, radio(glifos, variante))
	plan["motivo"] = motivo
	plan["vale"] = motivo == ""
	var brasero: Vector2i = mundo["brasero"]
	plan["enciende"] = elemento == "fuego" and float(plan["altura_u"]) >= ALTURA_BRASERO_U \
		and ((plan["casillas"] as Array).has(brasero) or (plan["recorrido"] as Array).has(brasero))
	return plan


static func _tipo(h: Hechizo, glifos: Dictionary, elemento: String) -> String:
	if h.suelo:
		if GlifoSuelo.es_tramo(h):
			return "puente"
		return "losa" if elemento == "tierra" else "trampa"
	if h.haz:
		return "haz"
	if h.muro_geo:
		return "muro_tierra" if elemento == "tierra" and not h.volumen_viaja else "muro"
	if h.viaja or h.velocidad > 0.0:
		return "flecha"
	if int(glifos.get("altura", 0)) > 0:
		return "pilar" if elemento == "tierra" else "columna"
	return "toque" if h.toque else "bola"


static func _medidas(plan: Dictionary, h: Hechizo, glifos: Dictionary) -> void:
	var tipo: String = plan["tipo"]
	var niveles: int = 0
	if tipo in ["pilar", "columna"]:
		niveles = mini(int(glifos.get("altura", 0)), 2)
	elif tipo == "muro_tierra":
		niveles = h.niveles
	plan["niveles"] = niveles
	var u: float = float(niveles) * Mundo.NIVEL_U
	match tipo:
		"muro":
			u = h.semieje_y * CELDA
		"losa", "puente":
			u = 0.2
			plan["dura"] = maxf(float(plan["dura"]), GlifoSuelo.VIDA_MIN_S)
		"trampa":
			u = 0.35
			plan["dura"] = GlifoSuelo.TRAMPA_VIDA_S + h.permanencia
		"haz":
			u = Hechizo.ALTURA_MANO_U
			plan["dura"] = maxf(float(plan["dura"]), DURA_HAZ_S)
		"flecha", "bola", "toque":
			u = clampf(h.semieje_y * CELDA * 2.0, 0.5, CELDA * 0.9)
	plan["altura_u"] = u
	plan["sube"] = float(niveles) if bool(plan["solido"]) and niveles > 0 else (0.1 if bool(plan["solido"]) else 0.0)


static func _casillas(plan: Dictionary, h: Hechizo, mundo: Dictionary) -> void:
	var o: Vector2i = plan["origen"]
	var d: Vector2i = plan["dir"]
	var cs: Array[Vector2i] = plan["casillas"]
	match String(plan["tipo"]):
		"muro", "muro_tierra":
			# Fila de través, tan ancha como la mide el juego; con número par la de más cae a la derecha.
			var n: int = Lanzador3D.GeometriaV2.ancho_muro_casillas(h.semieje_x)
			var lado := Vector2i(-d.y, d.x)
			for i in n:
				cs.append(o + lado * (i - (n - 1) / 2))
			if h.volumen_viaja:
				_recorrido(plan, h, mundo)
		"haz":
			for i in int(round(h.alcance_haz)):
				var c: Vector2i = o + d * i
				if i > 0 and not _pasa(mundo, c, plan["base"]):
					break
				cs.append(c)
		"puente":
			# Como el juego: el tramo empieza en la casilla SIGUIENTE a la de plantar y se corta donde no cabe.
			for i in range(1, GlifoSuelo.largo_tramo(h) + 1):
				var c: Vector2i = o + d * i
				if not _pasa(mundo, c, Mundo.altura(mundo, o)) or not _firme(mundo, c, Mundo.altura(mundo, o)):
					break
				cs.append(c)
		"flecha":
			cs.append(o)
			_recorrido(plan, h, mundo)
		_:
			cs.append(o)


static func _pasa(mundo: Dictionary, c: Vector2i, base: float) -> bool:
	return (mundo["alturas"] as Dictionary).has(c) and not (mundo["muros"] as Array).has(c) and Mundo.altura(mundo, c) <= base + 0.5


static func _firme(mundo: Dictionary, c: Vector2i, base: float) -> bool:
	return absf(Mundo.altura(mundo, c) - base) < 0.05 and not (mundo["agua"] as Array).has(c) and c != mundo["brasero"]


## Lo que vuela: casilla a casilla hasta el alcance del hechizo; cada rebote invierte el sentido.
static func _recorrido(plan: Dictionary, h: Hechizo, mundo: Dictionary) -> void:
	var c: Vector2i = plan["origen"]
	var d: Vector2i = plan["dir"]
	var rebotes: int = h.rebotes
	var quedan: int = int(round(h.distancia_max))
	var camino: Array[Vector2i] = plan["recorrido"]
	while quedan > 0:
		if not _pasa(mundo, c + d, plan["base"]):
			if rebotes <= 0:
				return
			rebotes -= 1
			d = -d
			if not _pasa(mundo, c + d, plan["base"]):
				return
		c += d
		camino.append(c)
		quedan -= 1


## Glifos que se cobrarían sin cambiar nada: se dicen ANTES de lanzar.
static func _avisos(h: Hechizo, glifos: Dictionary, tipo: String, variante: Dictionary) -> Array[String]:
	var a: Array[String] = []
	var vuela: bool = h.viaja or h.velocidad > 0.0
	if int(glifos.get("rebote", 0)) > 0 and not (tipo in ["flecha", "muro"] and vuela):
		a.append("Rebote no hace nada sin Flecha")
	if int(glifos.get("buscar", 0)) > 0:
		a.append("Buscar no hace nada: no hay enemigos")
	if int(glifos.get("raido", 0)) > 0:
		a.append("Pulso no cambia nada en esta sala")
	if GlifoSuelo.es_escalera(h):
		a.append("La escalera del juego no se simula en esta sala")      # 27/12/2026 (MS-1038)
	elif int(glifos.get("altura", 0)) > 0 and tipo not in ["pilar", "columna"]:
		a.append("Altura no hace nada en %s" % String(TIPOS[tipo]["nombre"]).to_lower())
	if int(glifos.get("flecha", 0)) > 0 and tipo in ["losa", "trampa"]:
		a.append("Flecha no hace nada en la trampa")
	if int(glifos.get("linea_x", 0)) + int(glifos.get("linea_z", 0)) > 0 and tipo in ["losa", "trampa", "flecha", "bola"]:
		a.append("La raya no cambia las casillas")
	if int(variante["radio"]) > 0 and int(glifos.get("posicion", 0)) > 1:
		a.append("Posición de más: el radio no crece")
	return a


## Las casillas donde se puede estar de pie encima de lo lanzado.
static func pisables(plan: Dictionary) -> Array:
	return plan["casillas"] if bool(plan["vale"]) and bool(plan["solido"]) and not bool(plan["bloquea"]) else []
