class_name RecolectablesAzar
extends RefCounted

## RECOLECTABLES AL AZAR (1/12/2026, Pablo: «haz que lo recogible sea procedural: cada vez que cargues el mapa que meta aleatoriamente en ciertos lugares los objetos»).
## El generador de mapas (`generador_mazmorra.gd`, parámetro `recolectables`) ya NO escribe cada planta: deja en el mapa UNA pieza POR SALA (claro) con sus SITIOS CANDIDATOS,
##   `; pieza rec_zona_<sala> zona_recolectables <x> <y> bioma=bosque min=<a> max=<b> rebrota=90 sitios=x,y+x,y+…`   (<x> <y> = el primer sitio; min >= 1: ningún claro queda sin plantas)
## (los mapas antiguos con una sola `rec_zona` para todo el mapa siguen montando igual)
## y el reparto se sortea AL CARGAR el nivel (`Puzle3D._montar_recolectables_azar`): cuántos sitios se ocupan (entre `min` y `max`), cuáles y qué planta del bioma en cada uno
## (pesos de `POR_BIOMA`; la seta, siempre roja; con cierta probabilidad un sitio vecino recibe la misma planta, para que sigan saliendo matas de 2 o 3). Cada elegido se monta
## como un `Recolectable3D` normal con el camino de siempre de Puzle3D (`_crear`), con nombre `rec_azar_N`. Dentro de una carga el reparto no cambia (lo cogido rebrota en su sitio).
## Los sorteados NO son piezas del mapa: no tienen id estable entre cargas, no se pueden enlazar en reglas y no guardan nada (un Recolectable3D solo mete el ingrediente en la mochila).
## Esta tabla es la ÚNICA: la leen el generador (que la referencia) y el juego (que sortea).

## [pieza de mapa (`escenas/puzle.gd`), peso]. Solo piezas con modelo 3D (`arte/piezas`) y sin condición de hielo ni de viento (`colmena`, `nido` piden viento; `alga` pide
## suelo helado; `basalto`, lava enfriada: quedan fuera). La seta sale siempre ROJA (1/12, inventario visual: se acepta el enlace «seta ↔ setas rojas»;
## las azules son la base de la seta empapada/helada y las marrones no encajan con ningún objeto).
## 7/12: la demo solo tiene fuego, agua y tierra, y varios ingredientes solo salían con viento, rayo, hielo o el golpe F. Cinco fuentes nuevas que se cogen con E (peso 1 cada una):
## `tronco_resina` (resina; deja el tronco sin resina hasta rebrotar) y `ramas` (corteza) en bosque y ruinas, `bejin` (esporas) en bosque, ruinas y cueva,
## `brote_chispa` (brote de chispa) en cueva y pantano, `cristal_escarcha` (cristal de escarcha) en cueva.
const TABLA_BOSQUE: Array = [["seta", 3], ["flor", 2], ["raiz", 2], ["lavanda", 2], ["bayas", 2], ["helecho", 2], ["flor_silvestre", 2], ["tronco_resina", 1], ["ramas", 1], ["bejin", 1]]
const POR_BIOMA: Dictionary = {
	"bosque": TABLA_BOSQUE,
	"ruinas": TABLA_BOSQUE,
	"cueva": [["musgo", 2], ["helecho_cueva", 2], ["seta_palida", 1], ["bejin", 1], ["brote_chispa", 1], ["cristal_escarcha", 1]],
	# 3/12 (Pablo: «sí, hazlo»): el pantano tenía la del bosque. Espadaña y nenúfar del pack Stylescape HD; el nenúfar solo en la ORILLA (`SOLO_ORILLA`).
	"pantano": [["espadana", 3], ["nenufar", 3], ["helecho", 1], ["seta", 1], ["raiz", 1], ["brote_chispa", 1]],
}
## Plantas que solo salen junto al agua (una casilla `~` en las 4 direcciones). En un sitio seco se cambian por la planta de al lado. Sin mapa cargado
## (la vista del generador) no se comprueba.
const SOLO_ORILLA: Dictionary = {"nenufar": "espadana"}
const REBROTA: int = 90                 ## s que tarda en rebrotar lo cogido (la clave `rebrota=` de la pieza)
const GRUPO_MAX: int = 3                ## plantas del mismo tipo por mata (de 1 a este número)
const PROB_VECINO: float = 0.55         ## probabilidad de sumar otra planta del mismo tipo en un sitio vecino, por cada planta que aún cabe en la mata
const RADIO_VECINO: int = 2             ## casillas (Chebyshev) a las que un sitio cuenta como vecino (los sitios están separados por 2 o más)
const VARIANTE_SETA: String = "roja"
const PREFIJO_ID: String = "rec_azar_"
const ID_ZONA: String = "rec_zona"      ## prefijo del id de la pieza que lleva los sitios de un claro: `rec_zona_<sala>` (un mapa antiguo usaba `rec_zona` a secas)

## Para las pruebas: con un valor >= 0 el reparto se sortea con ESA semilla (mismo reparto cada vez); con -1, azar de verdad (`randomize()`).
static var semilla_forzada: int = -1
## Lo repartido en la última carga (todas las zonas): [{celda: Vector2i, tipo: String, variante: String, zona: String}]. Lo vacía Puzle3D al empezar a montar y lo rellena pieza a pieza.
static var ultimo_reparto: Array = []


static func tabla(bioma: String) -> Array:
	return POR_BIOMA.get(bioma, TABLA_BOSQUE)


## Los nombres de pieza de la tabla de un bioma.
static func tipos(bioma: String) -> Array:
	var res: Array = []
	for t in tabla(bioma):
		res.append(String((t as Array)[0]))
	return res


static func variante_de(tipo: String) -> String:
	return VARIANTE_SETA if tipo == "seta" else ""


## El dado de una carga (o de una zona de ella): con semilla forzada, esa (combinada con el id de la zona, si se da: cada zona sortea distinto pero reproducible); si no, azar de verdad.
static func nuevo_dado(zona: String = "") -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	if semilla_forzada >= 0:
		d.seed = semilla_forzada if zona == "" else hash("%d|%s" % [semilla_forzada, zona])
	else:
		d.randomize()
	return d


## La planta de una tirada ponderada de la tabla del bioma.
static func tipo_al_azar(bioma: String, dado: RandomNumberGenerator) -> String:
	var t: Array = tabla(bioma)
	var total: int = 0
	for f in t:
		total += int((f as Array)[1])
	var r: int = int(dado.randi() % maxi(1, total))
	for f in t:
		r -= int((f as Array)[1])
		if r < 0:
			return String((f as Array)[0])
	return String((t[0] as Array)[0])


## Sortea el reparto: entre `minimo` y `maximo` plantas (acotado al nº de sitios), en sitios distintos de `sitios` (Array de Vector2i), en matas de 1 a GRUPO_MAX del mismo tipo
## (una planta del bioma por mata, sin repetir la de la mata anterior). Devuelve [{celda, tipo, variante}].
static func sortear(sitios: Array, bioma: String, minimo: int, maximo: int, dado: RandomNumberGenerator) -> Array:
	var res: Array = []
	if sitios.is_empty():
		return res
	var tope: int = clampi(maximo, 1, sitios.size())
	var cuantos: int = dado.randi_range(clampi(minimo, 1, tope), tope)
	var orden: Array = sitios.duplicate()
	for i in range(orden.size() - 1, 0, -1):                         # Fisher-Yates con el dado de la carga
		var j: int = dado.randi_range(0, i)
		var tmp: Variant = orden[i]
		orden[i] = orden[j]
		orden[j] = tmp
	var ocupado: Dictionary = {}
	var ultimo: String = ""
	for c in orden:
		if res.size() >= cuantos:
			break
		if ocupado.has(c):
			continue
		var tipo: String = tipo_al_azar(bioma, dado)
		if tipo == ultimo and tabla(bioma).size() > 1:
			tipo = tipo_al_azar(bioma, dado)
		ultimo = tipo
		if SOLO_ORILLA.has(tipo) and agua_vecina(c) == c and Terreno3D.hay_mundo():
			tipo = String(SOLO_ORILLA[tipo])
		var mata: Array = [c]
		ocupado[c] = true
		while mata.size() < GRUPO_MAX and res.size() + mata.size() < cuantos and dado.randf() < PROB_VECINO:
			var vecinos: Array = []
			for q in mata:
				for s in sitios:
					if not ocupado.has(s) and not vecinos.has(s) and maxi(absi((s as Vector2i).x - (q as Vector2i).x), absi((s as Vector2i).y - (q as Vector2i).y)) <= RADIO_VECINO:
						vecinos.append(s)
			if vecinos.is_empty():
				break
			var v: Vector2i = vecinos[dado.randi() % vecinos.size()]
			mata.append(v)
			ocupado[v] = true
		for m in mata:
			var t: String = tipo
			if SOLO_ORILLA.has(t) and agua_vecina(m) == m and Terreno3D.hay_mundo():
				t = String(SOLO_ORILLA[t])          # la mata llega a un sitio seco: ahí sale la otra planta
			res.append({"celda": m, "tipo": t, "variante": variante_de(t)})
	return res


## La primera casilla de agua (`~`) en las 4 direcciones de `c`, o `c` si no hay ninguna (o no hay mapa cargado).
static func agua_vecina(c: Vector2i) -> Vector2i:
	if not Terreno3D.hay_mundo():
		return c
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var v: Vector2i = c + d
		if Terreno3D.en_mapa(v) and Terreno3D.letra_de(v) == "~":
			return v
	return c
