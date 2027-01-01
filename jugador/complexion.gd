class_name Complexion
extends RefCounted

## LA COMPLEXIÓN DE UN HABITANTE (1/1/2027, Pablo: «dos cuerpos, reutiliza jugadora_intermedia y añade cierta varianza sutil para dar diversidad»).
##
## Hay DOS cuerpos con el mismo esqueleto y las mismas tablas de animación (Pj3D.CUERPO_DE): «mujer», con la malla de `jugadora_intermedia`, y «varon»,
## con su malla propia hecha en Meshy (Pj3D.MALLA_DE). Sobre el cuerpo, cada habitante lleva una complexión: lo que mide, lo ancho que es
## y el color de pelo y de piel. Todo sale de UNA semilla, así el mismo vecino es el mismo en cada partida sin guardar nada más que su número.
##
## No hay mallas nuevas por habitante: la estatura es la escala (Pj3D.set_alto), las proporciones las mueve ProporcionChibi en los huesos (la ropa puesta
## las sigue) y los colores van en el material (Pj3D.colorear). Un pueblo de cincuenta vecinos comparte las mismas mallas y la misma textura.
##
## «Sutil»: los rangos de VARIANZA son lo que separa a dos personas de la misma edad, no a un niño de un adulto. Con ±4,5 % de alto, a 100 px de personaje
## en pantalla la diferencia entre el más bajo y el más alto es de 9 px. Lo que de verdad distingue a un vecino de otro a esa distancia es el color del pelo
## y la ropa; las proporciones evitan el efecto de clones cuando hay dos juntos.

## Cuerpos: el id que se pide a Pj3D y la complexión de partida (1 = como viene la malla). El varón solo es algo más alto: los hombros, el tronco y la
## cadera ya los trae su malla. (Hasta el 1/1/2027 era el cuerpo de ella deformado por FormaVaron y aquí se fingían los hombros; Pablo lo rechazó:
## «se nota que está modificada».)
const CUERPOS: Dictionary = {
	"mujer": {"personaje": "habitante_mujer", "alto": 1.0, "cabeza": 1.0, "piernas": 1.0, "torso": 1.0, "hombros": 1.0, "pecho": 1.0, "cadera": 1.0},
	"varon": {"personaje": "habitante_varon", "alto": 1.04, "cabeza": 1.0, "piernas": 1.0, "torso": 1.0, "hombros": 1.0, "pecho": 1.0, "cadera": 1.0},
}

## Cuánto puede apartarse cada medida de la de su cuerpo (±, en tanto por uno). Ver «sutil» arriba.
const VARIANZA: Dictionary = {"alto": 0.045, "cabeza": 0.03, "piernas": 0.025, "torso": 0.02, "hombros": 0.06, "pecho": 0.035, "cadera": 0.04}
## Las medidas no son independientes: una persona corpulenta lo es de hombros, pecho y cadera a la vez, y una alta lo es sobre todo de piernas. Cada medida
## es una mezcla de tres tiradas (estatura, corpulencia y una propia); aquí, cuánto pesa cada una. Con tiradas sueltas salen figuras raras (hombros muy
## anchos con cadera muy estrecha) que se leen como un fallo y no como una persona.
const MEZCLA: Dictionary = {
	"alto": [0.85, 0.0, 0.15],
	"piernas": [0.6, 0.0, 0.4],
	"torso": [0.3, 0.0, 0.7],
	"hombros": [0.0, 0.7, 0.3],
	"pecho": [0.0, 0.7, 0.3],
	"cadera": [0.0, 0.6, 0.4],
	"cabeza": [-0.3, 0.0, 0.7],      # a más estatura, cabeza algo menor: si no, los altos parecen el mismo muñeco ampliado
}

## Colores de pelo: [nombre, color, peso en el sorteo]. El color SUSTITUYE al naranja de la textura conservando el claroscuro de los mechones
## (Pj3D.colorear), así que puede ser más claro que el original. Alfa 0 = el pelo de la textura tal cual.
const PELOS: Array = [
	["pelirrojo", Color(0.0, 0.0, 0.0, 0.0), 1.5],
	["caoba", Color(0.55, 0.22, 0.16), 1.5],
	["castano", Color(0.47, 0.30, 0.19), 3.0],
	["castano_oscuro", Color(0.28, 0.18, 0.13), 3.0],
	["negro", Color(0.13, 0.11, 0.12), 2.0],
	["rubio", Color(0.86, 0.69, 0.40), 2.0],
	["rubio_ceniza", Color(0.72, 0.63, 0.47), 1.0],
	["cano", Color(0.80, 0.79, 0.76), 0.7],
]
## Tonos de piel: [nombre, tinte, peso]. El tinte MULTIPLICA la piel de la textura (no toca el blanco del ojo ni el iris).
## 1/1/2027 (Pablo: «ve generando distintos tonos de piel tomando de base los tonos de las cabezas»): la paleta sale de las DOS LÁMINAS DE CARAS
## (arte/meshy/entrada/cabezas_varon y cabezas_mujer). Se midió la piel iluminada de cada cara (22 de las 24; dos ancianos son casi todo barba) y
## salieron seis tonos: clara, trigueña, dorada, tostada, canela y cobriza. El tinte de cada uno es su color dividido por el del más claro, en
## luz lineal: así «clara» deja la piel del cuerpo como está y las demás guardan entre sí la distancia que tienen en las láminas.
## Las láminas no pasan de cobriza: morena, oscura y ébano siguen la misma deriva (cada paso, algo menos de luz y algo más de rojo). «rosada»
## es la que había, más fría que las de las láminas. Los nombres de antes siguen valiendo; morena y oscura son ahora más oscuras.
const PIELES: Array = [
	["clara", Color(1.0, 1.0, 1.0), 2.5],
	["rosada", Color(1.0, 0.94, 0.90), 1.5],
	["triguena", Color(0.94, 0.85, 0.77), 2.5],
	["dorada", Color(0.93, 0.77, 0.66), 1.5],
	["tostada", Color(0.88, 0.70, 0.59), 1.5],
	["canela", Color(0.79, 0.61, 0.48), 1.5],
	["cobriza", Color(0.69, 0.51, 0.40), 1.0],
	["morena", Color(0.59, 0.41, 0.32), 1.0],
	["oscura", Color(0.47, 0.32, 0.25), 0.8],
	["ebano", Color(0.35, 0.23, 0.18), 0.5],
]

const MEDIDAS: Array = ["alto", "cabeza", "piernas", "torso", "hombros", "pecho", "cadera"]


static func cuerpos() -> Array:
	return CUERPOS.keys()


## La complexión del habitante `semilla` con el cuerpo `cuerpo` («mujer» | «varon»): {cuerpo, personaje, semilla, alto, cabeza, piernas, torso, hombros,
## pecho, cadera, pelo, pelo_color, piel, piel_tinte}. La misma semilla da siempre lo mismo. {} si el cuerpo no existe.
static func de(cuerpo: String, semilla: int) -> Dictionary:
	if not CUERPOS.has(cuerpo):
		return {}
	var base: Dictionary = CUERPOS[cuerpo]
	var dado := RandomNumberGenerator.new()
	# El cuerpo entra en la semilla: la mujer 7 y el varón 7 no son «la misma persona con otro cuerpo».
	dado.seed = hash("complexion:%s:%d" % [cuerpo, semilla])
	var estatura: float = _tirada(dado)
	var corpulencia: float = _tirada(dado)
	var c: Dictionary = {"cuerpo": cuerpo, "personaje": String(base["personaje"]), "semilla": semilla}
	for m in MEDIDAS:
		var w: Array = MEZCLA[m]
		var t: float = clampf(float(w[0]) * estatura + float(w[1]) * corpulencia + float(w[2]) * _tirada(dado), -1.0, 1.0)
		c[m] = float(base[m]) * (1.0 + t * float(VARIANZA[m]))
	var pelo: Array = _sorteo(dado, PELOS)
	var piel: Array = _sorteo(dado, PIELES)
	c["pelo"] = String(pelo[0])
	c["pelo_color"] = pelo[1]
	c["piel"] = String(piel[0])
	c["piel_tinte"] = piel[1]
	return c


## La complexión de partida del cuerpo, sin varianza (para láminas y para un personaje con nombre que se quiera dejar «de serie»).
static func base(cuerpo: String) -> Dictionary:
	if not CUERPOS.has(cuerpo):
		return {}
	var c: Dictionary = (CUERPOS[cuerpo] as Dictionary).duplicate()
	c["cuerpo"] = cuerpo
	c["semilla"] = -1
	c["pelo"] = String(PELOS[0][0])
	c["pelo_color"] = PELOS[0][1]
	c["piel"] = String(PIELES[0][0])
	c["piel_tinte"] = PIELES[0][1]
	return c


## Cambia en la complexión `c` el color de pelo o el tono de piel por los de nombre `pelo` / `piel` («» = se queda el que tenga). Para los vecinos con
## nombre, que fijan lo que el sorteo dejaría al azar (la hilandera vieja es cana). false si algún nombre no existe; entonces no cambia ese.
static func fijar(c: Dictionary, pelo: String, piel: String) -> bool:
	var bien: bool = true
	for par in [[pelo, PELOS, "pelo", "pelo_color"], [piel, PIELES, "piel", "piel_tinte"]]:
		if String(par[0]) == "":
			continue
		var hallado: bool = false
		for e in (par[1] as Array):
			if String(e[0]) == String(par[0]):
				c[par[2]] = String(e[0])
				c[par[3]] = e[1]
				hallado = true
		bien = bien and hallado
	return bien


## Pone la complexión `c` a un personaje ya cargado. `alto_base` es lo que mide en el juego un habitante de alto 1,0 (la jugadora mide 1,0).
static func aplicar(pj: Pj3D, c: Dictionary, alto_base: float = 1.0) -> void:
	if pj == null or c.is_empty():
		return
	pj.set_proporcion(float(c["cabeza"]), float(c["piernas"]), float(c["torso"]), float(c["hombros"]), float(c["pecho"]), float(c["cadera"]))
	pj.set_alto(alto_base * float(c["alto"]))
	pj.colorear(c["pelo_color"] as Color, c["piel_tinte"] as Color)


## Un habitante nuevo, cargado y con su complexión: Pj3D del cuerpo `cuerpo` y la semilla `semilla` (< 0 = el cuerpo de partida, sin varianza). Quien llama
## lo añade al árbol, lo viste (`poner_ropa`) y lo coloca. null si el cuerpo no existe o el modelo no carga.
static func crear(cuerpo: String, semilla: int, alto_base: float = 1.0) -> Pj3D:
	var c: Dictionary = base(cuerpo) if semilla < 0 else de(cuerpo, semilla)
	if c.is_empty():
		return null
	var pj := Pj3D.new()
	if not pj.cargar(String(c["personaje"])):
		pj.free()
		return null
	aplicar(pj, c, alto_base)
	pj.set_meta("complexion", c)
	return pj


## Tirada entre −1 y 1 con forma de campana (media de tres dados): casi todos cerca del centro y pocos en los extremos.
static func _tirada(dado: RandomNumberGenerator) -> float:
	return (dado.randf() + dado.randf() + dado.randf()) / 1.5 - 1.0


static func _sorteo(dado: RandomNumberGenerator, tabla: Array) -> Array:
	var total: float = 0.0
	for e in tabla:
		total += float(e[2])
	var r: float = dado.randf() * total
	for e in tabla:
		r -= float(e[2])
		if r <= 0.0:
			return e
	return tabla[tabla.size() - 1]
