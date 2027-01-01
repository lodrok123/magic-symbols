# Reactivo3D · papeles y material: qué papeles trae cada tipo, los retoques de cada pieza y sus números de combustible y de fuente.
extends "res://objetos/reactivo/reactivo_datos.gd"

## --- PAPELES (21/10, A1 del plan EoW) ---
## Por qué: antes cada decisión era «¿es un seto? ¿es una fogata?» (`COMBUSTIBLES.has(tipo)`, `match tipo`). Para que una variante (un seto que no
## arde, una telaraña que se moja) no pida tocar el código, cada objeto lleva una lista de PAPELES y el código pregunta por el papel, no por el
## tipo. Lo que MIRA el código con cada uno (no lo que «parece»):
const P_INFLAMABLE: String = "inflamable"          ## calor o rayo lo prenden; arde COMBUSTIBLES[tipo][0] s, se chamusca y se consume. Mojado no prende.

const P_PROPAGA_LLAMA: String = "propaga_llama"    ## mientras arde contagia a lo inflamable de ≤ 1,7 casillas y el viento lleva su llama (≤ 3,6, en su cono)

const P_APAGA: String = "apaga"                    ## el agua o el frío APAGAN su llama (arde → sano). Es el nombre del plan: léase «se deja apagar»

const P_MOJABLE: String = "mojable"                ## el agua lo MOJA estando sano y no prende durante T_MOJADO s (el cortafuegos); por defecto nadie lo tiene

const P_PESADO: String = "pesado"                  ## cuenta como peso para las placas: entra en el grupo GRUPO_PESO

const P_CONDUCE: String = "conduce"                ## lleva la corriente (el cristal emisor). R2: el agua lo MOJA y mojado entra en `Terreno3D.conductores` T_CONDUCE s (como el nexo); el calor lo seca

const P_CONGELABLE: String = "congelable"          ## el frío lo CONGELA CONGELADO_S s (R2): no se activa, no se sacude y no arde; el calor lo descongela (distinto de `helable`, que es para siempre y se recoge)

## Tres papeles MÁS que el plan no nombra pero sin los cuales seguiría un `match tipo` en pie (Pablo lo dirá si prefiere otros nombres):
const P_FUENTE_FUEGO: String = "fuente_fuego"      ## fuego de mapa (fogata, brasero): el calor lo ENCIENDE, no se consume (FUENTES da los números); el rayo no lo toca

const P_ACTIVABLE: String = "activable"            ## se activa UNA vez con su `elemento` (tótem: calor · agua · rayo) y se queda

const P_RECIBE_AGUA: String = "recibe_agua"        ## el agua lo llena y brota (surtidor, tinaja)

## F1 (29/10, PLAN_BASE_DATOS §3.2): dos papeles más, los que hacen que reaccionar DÉ algo.
const P_SACUDIBLE: String = "sacudible"            ## un golpe cuerpo a cuerpo (F) lo sacude y suelta la tabla `tronco_golpe`, no más de una vez cada T_SACUDIR s (el árbol)

const P_HELABLE: String = "helable"                ## el hielo lo hiela: deja de bloquear su casilla, ya no arde y se recoge con E dando lo de `reactivos_mapa.tsv` (la telaraña → `seda`)

## 7/11: un recipiente de agua que el calor revienta.
const P_HACE_VAPOR: String = "hace_vapor"          ## el calor lo revienta y suelta una nube de vapor en su casilla y las de alrededor; se queda vacío y se puede volver a llenar con agua

## 14/12 (plan de reactividad, RF02): la combustión en cuatro papeles. «Puede arder» (`inflamable`) y «propaga» (`propaga_llama`) ya estaban; estos dos estaban
## atados al tipo de pieza (todo inflamable se consumía, y el carbón lo daba una lista de tipos).
const P_SE_CONSUME: String = "se_consume"          ## al acabar de arder DESAPARECE y libera su casilla. Sin él, se apaga sola y se queda en pie, chamuscada, y ya no vuelve a prender (`agotado`)

const P_DEJA_PRODUCTO: String = "deja_producto"    ## al consumirse suelta la tabla `seto_quemado` (el carbón), una sola vez. Sin `se_consume` no da nada: no hay transición

## 15/12 (plan de reactividad, RF04): resolver el impacto POR PARTE. Solo hace algo en los tipos con partes definidas (`PARTES_POR_TIPO`); en los demás no cambia nada.
const P_POR_PARTES: String = "por_partes"          ## el impacto se resuelve en la parte tocada (objetos/partes_reactivo.gd). De serie nadie lo tiene: se pide con `+por_partes`

const PAPELES_VALIDOS: Array = [
	P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_MOJABLE, P_PESADO, P_CONDUCE, P_CONGELABLE, P_FUENTE_FUEGO, P_ACTIVABLE, P_RECIBE_AGUA, P_SACUDIBLE, P_HELABLE, P_HACE_VAPOR,
	P_SE_CONSUME, P_DEJA_PRODUCTO, P_POR_PARTES,
]

## RF04: todas las reacciones que `reaccion_a` puede devolver (las lee el validador: una parte no puede cambiar hacia una reacción que no existe).
const REACCIONES: Array = ["activa", "agita", "apaga", "astilla", "aviva", "brota", "calienta", "chamusca", "congela", "crece", "derrite", "enciende", "enreda", "escarcha", "hiela", "libera", "moja", "prende", "seca", "vaporiza"]

## RF04: las PARTES de cada tipo, por orden de prioridad (formato en objetos/partes_reactivo.gd). Solo cuentan con el papel `por_partes`.
##   cuenco · `contenido`: la columna sobre el agua (lo que cae en la boca: una zona, algo que llueve). Reacciona como siempre.
##          · `recipiente`: la pared de piedra (un tiro de lado). El calor ya no revienta el agua: calienta la piedra, que se ve al rojo unos segundos.
const PARTES_POR_TIPO: Dictionary = {
	"cuenco": [
		{"id": "contenido", "cajas": [[Vector3(0.0, 0.9, 0.0), Vector3(0.5, 0.6, 0.5)]]},
		{"id": "recipiente", "cajas": [[Vector3(0.0, 0.75, 0.0), Vector3(1.0, 0.75, 1.0)]], "cambia": {"vaporiza": "calienta"}},
	],
}

## tipo -> papeles de serie. `mojable` no está en ninguno: sin pedirlo, el agua no le hace nada a la leña sana (diario 100). Seto, tronco, telaraña,
## puerta y torre de madera comparten papeles: lo que cambia entre ellos son solo los números de COMBUSTIBLES.
const PAPELES_POR_TIPO: Dictionary = {
	"seto": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"tronco": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"telarana": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_HELABLE, P_SE_CONSUME],          # F1: además se hiela
	"arbol": [P_SACUDIBLE, P_CONGELABLE],                                                # F1: pieza `arbol` de Puzle3D; también vale `+sacudible` en cualquier otra
	"puerta_goblin": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_CONGELABLE, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"torre_goblin": [P_INFLAMABLE, P_PROPAGA_LLAMA, P_APAGA, P_CONGELABLE, P_SE_CONSUME, P_DEJA_PRODUCTO],
	"fogata": [P_FUENTE_FUEGO, P_APAGA],
	"brasero": [P_FUENTE_FUEGO, P_APAGA],
	"totem": [P_ACTIVABLE, P_CONGELABLE],
	"surtidor": [P_RECIBE_AGUA, P_HACE_VAPOR],
	"cuenco": [P_RECIBE_AGUA, P_HACE_VAPOR],                                             # 7/11: pila de piedra con agua; sin papeles de fuego, así que el calor no lo quema
	"emisor_rayo": [P_CONDUCE],
	"puente": [],
	"placa": [],
}

## H6 (tercera parte): de QUÉ está hecha cada pieza (`Materia.MATERIALES`), para que la tabla de MEJORAS_POTENCIA §5 (`Materia.reaccion`) pueda decidir por material. Está DISPONIBLE
## (`material()`, `reaccion_material`) pero la lógica de arriba sigue siendo la de los papeles: solo la prueba (`prueba_materia_reactivos_2`) las compara. Los tipos de otros archivos
## (barril, cuerda, nexo, pulsador) figuran aquí para esa comparación; las hierbas, el cristal y el resto no existen aún como tipo.
const MATERIAL_POR_TIPO: Dictionary = Materia.Catalogo.POR_TIPO

## 21/10 (A1): `mojable` ya no es una variable suelta sino el papel `mojable`. Se mantiene como propiedad para no tocar a quien la pone
## (Puzle3D: `seto … mojable=si`): leer = ¿tiene el papel?; escribir = añadir `+mojable` / `-mojable` a `papeles`.
var mojable: bool:
	get:
		return tiene_papel(P_MOJABLE)
	set(v):
		_fijar_papel(P_MOJABLE, v)

## Retoques de ESTA pieza sobre los papeles de su tipo: `+nombre` añade, `-nombre` quita (sin signo = añade). Se aplican en orden, así que el
## último gana. Ej.: `["-inflamable"]` = seto que no prende · `["+mojable"]` = telaraña que se moja · `["+pesado"]` = pieza que aplasta placas.
## Un nombre que no está en PAPELES_VALIDOS se avisa y se ignora (una errata no debe pasar por buena en silencio).
@export var papeles: PackedStringArray = PackedStringArray():
	set(v):
		papeles = v
		_papeles_vale = false

var _papeles_ok: Dictionary = {}          ## papel -> true: los EFECTIVOS (tipo + retoques); se recalculan si cambia `papeles` o `tipo`

var _papeles_tipo: String = ""            ## el tipo para el que se calcularon (el Pipeline pone `tipo` en `preparar`, que va después del `new()`)

var _papeles_vale: bool = false

## ¿Tiene este papel? Es lo que el código pregunta en vez de «¿es de tal tipo?».
func tiene_papel(papel: String) -> bool:
	if not _papeles_vale or _papeles_tipo != tipo:
		_recalcular_papeles()
	if agotado and papel == P_INFLAMABLE:
		return false               # RF02: lo que ardió sin consumirse ya no es combustible (ni lo prenden ni se contagia)
	return _papeles_ok.has(papel)

## Los papeles efectivos, ordenados (para pruebas y para ver qué es una pieza).
func papeles_efectivos() -> PackedStringArray:
	if not _papeles_vale or _papeles_tipo != tipo:
		_recalcular_papeles()
	var res := PackedStringArray()
	for k in _papeles_ok.keys():
		res.append(String(k))
	res.sort()
	return res

func _recalcular_papeles() -> void:
	_papeles_ok.clear()
	_papeles_tipo = tipo
	_papeles_vale = true
	for p in (PAPELES_POR_TIPO.get(tipo, []) as Array):
		_papeles_ok[String(p)] = true
	var era_inflamable: bool = _papeles_ok.has(P_INFLAMABLE)
	var dicho_consumo: bool = false          # ¿la pieza dice algo de `se_consume`?
	for t in papeles:
		dicho_consumo = dicho_consumo or t.strip_edges().trim_prefix("+").trim_prefix("-").strip_edges() == P_SE_CONSUME
	_recalcular_retoques()
	# RF02: una pieza que GANA `+inflamable` (un tipo que no lo es de serie) se consume como siempre, salvo que diga `-se_consume`. Así los mapas de antes no cambian.
	if _papeles_ok.has(P_INFLAMABLE) and not era_inflamable and not dicho_consumo:
		_papeles_ok[P_SE_CONSUME] = true

func _recalcular_retoques() -> void:
	for t in papeles:
		var ficha: String = t.strip_edges()
		var signo: String = ficha.substr(0, 1)
		var nombre: String = ficha.substr(1).strip_edges() if (signo == "+" or signo == "-") else ficha
		if not PAPELES_VALIDOS.has(nombre):
			push_warning("Reactivo3D «%s»: papel desconocido «%s» (válidos: %s)" % [tipo, ficha, ", ".join(PAPELES_VALIDOS)])
			continue
		if signo == "-":
			_papeles_ok.erase(nombre)
		else:
			_papeles_ok[nombre] = true

## Deja `papel` puesto (`si`) o quitado en esta pieza: borra sus retoques anteriores y añade uno solo si hace falta (si ya es de serie, ninguno).
func _fijar_papel(papel: String, si: bool) -> void:
	var nuevos := PackedStringArray()
	for t in papeles:
		var f: String = t.strip_edges()
		if (f.substr(1).strip_edges() if (f.begins_with("+") or f.begins_with("-")) else f) != papel:
			nuevos.append(t)
	var de_serie: bool = (PAPELES_POR_TIPO.get(tipo, []) as Array).has(papel)
	if si != de_serie:
		nuevos.append(("+" if si else "-") + papel)
	papeles = nuevos            # pasa por el setter: invalida la caché

## Los números del combustible / de la fuente de ESTE objeto (sin fila propia: los de seto / fogata).
func _num_combustible() -> Array:
	return COMBUSTIBLES.get(tipo, COMBUSTIBLE_BASE) as Array

func _num_fuente() -> Array:
	if not datos_fuente.is_empty():
		return datos_fuente
	return FUENTES.get(tipo, FUENTE_BASE) as Array

## H6: el material de esta pieza ("" si el catálogo no le da uno).
func material() -> String:
	return String(MATERIAL_POR_TIPO.get(tipo, ""))
