class_name TrazosRectos
extends RefCounted

## Reconocedor por TRAZOS RECTOS (5/11, Pablo): cada glifo y cada elemento se dibuja como una secuencia CORTA de tramos rectos en
## ocho direcciones, y lo que se lee es esa secuencia, no el parecido de la forma. Es la alternativa al $P (GestureRecognizer), que
## con muchas runas de líneas cortas las confundía y obligaba a grabar plantillas. Aquí no se graba nada: la «plantilla» es un
## texto de la tabla de abajo.
##
## CÓMO SE LEE UN TRAZO
##   1. Se remuestrea a pasos iguales (un treintavo del recorrido, con un mínimo en píxeles: cuanto más fino, menos pesa el paso que cruza una esquina).
##   2. Cada paso se cuantiza a una de ocho direcciones: R, UR, U, UL, L, DL, D, DR. OJO: en pantalla la y crece hacia ABAJO, así
##      que «U» es y NEGATIVA; todo lo de este archivo habla en direcciones de pantalla.
##   3. Los pasos iguales seguidos se funden en un tramo.
##   4. Se descartan los tramos más cortos que MIN_TRAMO (15 % del recorrido del trazo) (todos a la vez), y se vuelve a fundir.
##      Si lo descartado es más del MAX_DESCARTADO (35 %) del recorrido, el trazo es un garabato y queda ILEGIBLE (no coincide con nada).
##      Eso es lo que hace que una esquina redondeada (que mete un tramo diagonal pequeño) siga leyéndose como esquina.
##   Un gesto de varios trazos es la lista de las secuencias de cada trazo; en texto se separan con «|».
##
## CÓMO SE COMPARA
##   - Por FORMA, no por sentido de trazado: una plantilla vale también recorrida al revés (orden de tramos invertido y cada
##     dirección opuesta), y en un gesto de varios trazos el orden de los trazos no importa (ni el sentido de cada uno).
##   - TOLERANCIA: cada tramo puede desviarse hasta ±TOLERANCIA pasos (1 paso = 45°) de la plantilla. Se elige la plantilla con
##     menor desviación total. Si dos plantillas DISTINTAS empatan, o ninguna cae dentro de la tolerancia, se RECHAZA, y se
##     devuelve «se parece a» (la más cercana) para el aviso.
##   - Elementos y sellos son vocabularios SEPARADOS: un elemento solo compite con elementos y un sello con sellos, así que pueden
##     repetir formas entre sí (el X es el sello `pulso` y habría podido ser un elemento).
##
## NO SE GIRA POR SECTOR. Con el $P (Grimorio.ROTAR_POR_SECTOR) se probaba el trazo girado como si el sector fuera el de la
## derecha. Aquí NO: las direcciones se leen respecto a la PÁGINA, no respecto al sector donde cae el trazo. Un «<» es «DL,DR» en
## el sector de arriba, en el de la derecha y en el de abajo; si girase con el sector, dos glifos distintos serían el mismo trazo
## según dónde se dibujen. Sin giro, la runa se dibuja siempre como se ve en la chuleta.

## --- LA TABLA ---
## Es DATO: cambiar un trazo es cambiar un texto. Formato: tramos separados por «,» y trazos separados por «|».
## Direcciones: R derecha · UR arriba-derecha · U arriba · UL arriba-izquierda · L izquierda · DL abajo-izquierda · D abajo · DR abajo-derecha.
## REGLA (5/11, primer playtest de Pablo): EL TRAZO ES LA RUNA QUE SE VE (art/ui/glyphs/*.png). La primera tabla inventaba formas aparte
## (fuego era un Λ) y Pablo, con razón, dibujaba la runa del libro (ᚲ, «<»): el log lo leía «DL,DR» una y otra vez y lo rechazaba. Todas
## las runas de la lámina son ya tramos rectos, así que cada entrada es la runa tal cual: un palo es un trazo aparte («D», da igual el
## sentido) y las ramas, otro. Un gesto de varios trazos admite cualquier orden; hay GESTURE_PAUSE (0,75 s) entre trazo y trazo.
## Una figura CERRADA (el rombo de Posición) vale empezada en cualquier esquina (ver `_cerrada`).

## Elementos (se dibujan sobre el NÚCLEO). Las claves son las de GestureLibrary.ELEMENTS.
const ELEMENTOS: Dictionary = {
	"fuego": "DL,DR",        # ᚲ  «<»
	"agua": "U,DR",          # ᛚ  palo y brazo que baja a la derecha (de abajo arriba y bajando)
	"tierra": "U,DR,UR,D",   # ᛖ  Ehwaz, una M (26/12: la oficial es la que ya se dibujaba; ᛗ Mannaz queda reservada)
	"rayo": "DR,UR,DR",      # ᛊ  el zigzag
	"hielo": "D|DR",         # ᚾ  palo y la diagonal que lo cruza
	"viento": "U,DR,D",      # ᚢ  la ∩ con el techo inclinado
}

## Sellos (se dibujan sobre un SECTOR). Las claves son las de GestureLibrary.SIGILS. `linea` no está: sigue siendo la raya sola
## (Grimorio._is_straight), que se resuelve antes de llegar aquí.
const SELLOS: Dictionary = {
	"flecha": "UL,D,UL",          # ᛇ  gancho arriba, palo, gancho abajo (de una vez)
	"retorno": "DL,DR|DR,DL",     # ᛃ  Jera (26/12, Pablo): dos ganchos, «<» arriba a la izquierda y «>» abajo a la derecha (antes un «<» provisional, igual que ᚲ fuego); sin PNG todavía
	"altura": "D|UR,DR",          # ᛏ  palo y el tejado Λ
	"rebote": "D,UR,D,UL",        # ᛞ  dagaz (24/11, Pablo): |X| de un solo trazo: baja el palo, sube en diagonal, baja el otro palo y vuelve (cerrado)
	# 26/12/2026 (Pablo, MS-1026): el rombo ᛜ Ingwaz pasa de Barrera (retirada del juego el 8/12; su código sigue para laboratorios, sin runa ni trazo) a Posición.
	# Para deshacerlo: devolver esta clave a `barrera`.
	"posicion": "DL,DR,UR,UL",    # ᛜ  el rombo (cerrado: cualquier esquina vale)
	"repeticion": "D|UR|UR",      # ᚠ  palo y dos ramas que suben
	"pulso": "DR|DL",             # ᚷ  la X
	"raido": "U,DR,DL,DR",        # ᚱ  palo, el ojo y la pata (como una R)
	"permanencia": "D|DR,UR",     # ᛉ  palo y la V de arriba
	"perforar": "D|DR,DL",        # ᚦ  palo y el pico «>»
	"buscar": "D|DR|DR",          # ᚨ  palo y dos ramas que bajan
	"suelo": "D|DR,DL,DR,DL",     # ᛒ  palo y los dos picos «>» seguidos (como una B de lados rectos)
	# 26/12/2026 (MS-1025): se midió Ear (ᛠ) para Carga y con ganchos cortos se lee como Altura (ᛏ) un 32 % de las veces; Carga sigue siendo la Z.
	"retardo": "R,DL,R",          # ⧖  Carga (20/12, Pablo): una Z de un solo trazo; el icono art/ui/glyphs/retardo.png es esa Z
}

## OTRAS FORMAS que también valen para una entrada, además de la de la tabla (que es la que se enseña en la guía). Mismo formato.
## Solo para runas que se dibujan, con naturalidad, de dos maneras; cada una pasa el mismo control de choques que la tabla.
##   rayo (5/11, segundo playtest de Pablo): el log lo leía «DL,DR,DL» tres veces de tres: el zigzag VERTICAL de un relámpago (ϟ),
##   mientras que ᛊ en el libro está tumbada («DR,UR,DR»). Valen las dos.
##   fuego (21/12/2026, Pablo aceptó las tres tandas de PROPUESTA_DIBUJO_SATISFACTORIO): la ᚲ redondeada, como una «C»: la curva mete un tramo recto entre las dos ramas.
##   flecha (21/12/2026): la ᛇ con UN gancho en vez de dos. En los registros, 3 de cada 10 glifos rechazados eran flechas a las que solo les faltaba un gancho. Las dos salen
##   de quitar un gancho o el otro. La runa de la guía sigue siendo la entera.
const OTRAS_FORMAS_ELEMENTOS: Dictionary = {
	"rayo": ["DL,DR,DL"],
	"fuego": ["DL,D,DR"],
}
##   raido (22/12/2026, playtest «primeros minutos» + contraste): la ᚱ de la guía es de UN trazo con cuatro tramos exactos y fallaba por cómo se dibuja la R de verdad: el palo aparte
##   y luego el ojo y la pata («D|DR,DL,DR», dos trazos), o un ojo que mete un tramo vertical antes de volver («U,DR,D,DL,DR»). Medido con dibujos simulados: sin estas dos, ᚱ salía entre
##   el 0 y el 40 % con esas dos maneras de dibujarla. Ninguna choca con las demás (`herramientas/prueba_trazos_rectos.gd`).
##   posicion, retorno, altura (27/12/2026, MS-1035): la ESQUINA APLANADA, como la «C» del fuego: una esquina redondeada mete un tramo recto entre las dos diagonales. Medido con 400 dibujos
##   simulados por runa: Posición 67 → 98 %, Vuelve (retorno) 90 → 100 %, Altura 93 → 100 %. El rombo aplanado ya no «cierra» para `_cerrada`, así que van los 5 arranques de cada una
##   de las 4 esquinas (el sentido contrario lo prueba el lector al invertir el trazo). Para deshacerlo: quitar esas tres entradas.
##   raido (27/12/2026, MS-1035): además, «U,DL,DR», la R a la que se le pierde el primer tramo del ojo. Es una forma EXACTA (`FORMA_EXACTA`, el «=» delante): vale solo si se lee
##   tal cual, sin el margen de un paso. Con el margen, una flecha con el último gancho torcido («UL,D,R») entraba como Pulso el 96 % de las veces (medido); exacta, se sigue rechazando.
##   Con pulso descuidado, Pulso de un trazo 68 → 80 %. Para deshacerlo: quitar esa forma.
const OTRAS_FORMAS_SELLOS: Dictionary = {
	"flecha": ["DR,U", "U,DR"],
	"raido": ["D|DR,DL,DR", "U,DR,D,DL,DR", "=U,DL,DR"],
	"posicion": [
		"DL,D,DR,UR,UL", "D,DR,UR,UL,DL", "DR,UR,UL,DL,D", "UR,UL,DL,D,DR", "UL,DL,D,DR,UR",   # esquina de abajo a la izquierda (entra D)
		"DL,DR,R,UR,UL", "DR,R,UR,UL,DL", "R,UR,UL,DL,DR", "UR,UL,DL,DR,R", "UL,DL,DR,R,UR",   # abajo a la derecha (entra R)
		"DL,DR,UR,U,UL", "DR,UR,U,UL,DL", "UR,U,UL,DL,DR", "U,UL,DL,DR,UR", "UL,DL,DR,UR,U",   # arriba a la derecha (entra U)
		"DL,DR,UR,UL,L", "DR,UR,UL,L,DL", "UR,UL,L,DL,DR", "UL,L,DL,DR,UR", "L,DL,DR,UR,UL",   # arriba a la izquierda (entra L)
	],
	"retorno": ["DL,D,DR|DR,DL", "DL,DR|DR,D,DL"],
	"altura": ["D|UR,R,DR"],
}


## 27/12/2026: una forma que empieza por esta marca solo vale si lo leído coincide tramo a tramo (desviación 0), sin TOLERANCIA. Para formas cortas que, con margen, se
## comerían dibujos mal hechos de otra runa. `texto_a_gesto` ignora la marca; quien la aplica es `reconocer`.
const FORMA_EXACTA: String = "="

## Todas las formas de una entrada del vocabulario (la de la tabla primero), como textos.
static func formas(vocabulario: Dictionary, nombre: String) -> PackedStringArray:
	var res := PackedStringArray([String(vocabulario[nombre])])
	var otras: Dictionary = OTRAS_FORMAS_ELEMENTOS if vocabulario == ELEMENTOS else (OTRAS_FORMAS_SELLOS if vocabulario == SELLOS else {})
	for t in otras.get(nombre, []):
		res.append(String(t))
	return res

## --- UMBRALES ---
const NOMBRES_DIR: PackedStringArray = ["R", "UR", "U", "UL", "L", "DL", "D", "DR"]
const PASOS: int = 8
## Cuánto puede desviarse cada tramo de la plantilla, en pasos de 45°.
const TOLERANCIA: int = 1
## Tope del umbral de tramo corto: nunca más que esta fracción del tramo más largo del trazo (ver `secuencia`).
const MIN_TRAMO_DEL_MAYOR: float = 0.35
## Un tramo más corto que esta fracción del recorrido de SU trazo se descarta (esquinas redondeadas, temblor). Pablo pidió ~12 %; medido con\n## dibujos sintéticos (prueba_trazos_rectos.gd, AVISO) 0,12 deja pasar esquinas cortadas al 15 % como un tramo más y 0,15 las lee bien (0,18 ya\n## empieza a comerse tramos legítimos). A ajustar en el playtest.
const MIN_TRAMO: float = 0.15
## Si se descarta más de esta fracción del recorrido de un trazo, el trazo es un garabato (ILEGIBLE) y no se lee.
const MAX_DESCARTADO: float = 0.35
## Marca de un trazo ilegible en una secuencia (no es una dirección).
const ILEGIBLE: int = -1
## El paso del remuestreo es el recorrido entre este número, pero nunca menos de PASO_MIN_PX.
const PASOS_POR_TRAZO: float = 30.0
const PASO_MIN_PX: float = 4.0
## Un trazo con menos recorrido que esto no tiene dirección que leer.
const RECORRIDO_MIN_PX: float = 8.0
## Coste de «se parece a» cuando el número de tramos no coincide: por cada tramo de diferencia. Solo ordena el aviso.
const COSTE_TRAMO_SOBRANTE: int = 4
## Calidad que se resta por cada paso de desviación total (la calidad alimenta la potencia del glifo, como el margen del $P).
const CALIDAD_POR_PASO: float = 0.25
const CALIDAD_MIN: float = 0.25


## --- LECTURA DEL TRAZO ---

## Un trazo (Array de Vector2, y hacia abajo) -> los índices de dirección de sus tramos (0=R, 1=UR, 2=U… ver NOMBRES_DIR).
static func secuencia(trazo: Array) -> Array:
	var res: Array = []
	for t in tramos_de(trazo):
		res.append(int(t[0]))
	return res


## Los tramos de un trazo con su SITIO (21/12/2026: para señalar en el libro cuál está mal): [dirección, longitud, desde, hasta], con `desde` y `hasta` como fracción (0..1) del recorrido.
## En un trazo cerrado empezado a mitad de un lado, el primer tramo da la vuelta: `desde` > `hasta`. Un garabato es un solo tramo ILEGIBLE.
static func tramos_de(trazo: Array) -> Array:
	var puntos: Array = []
	for p in trazo:
		if puntos.is_empty() or (puntos[puntos.size() - 1] as Vector2).distance_to(p) > 0.001:
			puntos.append(p)
	if puntos.size() < 2:
		return []
	var recorrido: float = 0.0
	for i in range(puntos.size() - 1):
		recorrido += (puntos[i] as Vector2).distance_to(puntos[i + 1])
	if recorrido < RECORRIDO_MIN_PX:
		return []

	var remuestreados: Array = _remuestrear(puntos, maxf(recorrido / PASOS_POR_TRAZO, PASO_MIN_PX))
	# Tramos como [dirección, longitud]; los pasos iguales seguidos se funden.
	var tramos: Array = []
	var s: float = 0.0
	for i in range(remuestreados.size() - 1):
		var v: Vector2 = (remuestreados[i + 1] as Vector2) - (remuestreados[i] as Vector2)
		var l: float = v.length()
		if l < 0.001:
			continue
		tramos.append([direccion_de(v), l, s, s + l])
		s += l
	for t in tramos:
		t[2] = float(t[2]) / maxf(s, 0.001)
		t[3] = float(t[3]) / maxf(s, 0.001)
	tramos = _fundir(tramos)
	# Trazo cerrado empezado a mitad de un lado: el primer y el último tramo son el MISMO lado partido en dos; se juntan antes de quitar
	# los cortos (cada mitad sola podría quedarse por debajo de MIN_TRAMO y perderse).
	var cierre: float = (puntos[0] as Vector2).distance_to(puntos[puntos.size() - 1])
	if tramos.size() > 2 and int(tramos[0][0]) == int(tramos[tramos.size() - 1][0]) and cierre < MIN_TRAMO * recorrido:
		tramos[0][1] = float(tramos[0][1]) + float(tramos[tramos.size() - 1][1])
		tramos[0][2] = tramos[tramos.size() - 1][2]
		tramos.remove_at(tramos.size() - 1)

	# Los tramos cortos se quitan de una vez (no uno a uno: quitar de uno en uno encadena, y un garabato de muchos tramos pequeños
	# acababa reducido a dos y aceptado), y los vecinos que quedan iguales se funden. Si todos son cortos se queda el más largo.
	var largo_max: int = 0
	for i in range(tramos.size()):
		if float(tramos[i][1]) > float(tramos[largo_max][1]):
			largo_max = i
	# 5/11: con runas de 4 tramos (ᛗ, ᚱ, el rombo) el 15 % del recorrido se comía el tramo más corto; el umbral tampoco pasa de una
	# fracción del tramo MÁS LARGO, que en una runa de dos tramos da lo mismo y en una de cuatro deja vivos los tramos legítimos.
	var umbral: float = minf(MIN_TRAMO * recorrido, MIN_TRAMO_DEL_MAYOR * float(tramos[largo_max][1]))
	var firmes: Array = []
	var descartado: float = 0.0
	if float(tramos[largo_max][1]) < umbral:
		firmes.append(tramos[largo_max])
	else:
		for t in tramos:
			if float(t[1]) >= umbral:
				firmes.append(t)
	for t in tramos:
		descartado += float(t[1])
	for t in firmes:
		descartado -= float(t[1])
	# Si lo descartado es una parte grande del trazo, no era un trazo con esquinas sino un garabato (espiral, sierra fina…): no se
	# reduce a lo poco que quede, se marca como ilegible y no coincide con nada.
	if descartado > MAX_DESCARTADO * recorrido:
		return [[ILEGIBLE, recorrido, 0.0, 1.0]]
	return _fundir(firmes)


## Dirección de pantalla (0..7) de un vector. La y de pantalla crece hacia abajo, así que «arriba» es y negativa.
static func direccion_de(v: Vector2) -> int:
	return posmod(roundi(-atan2(v.y, v.x) / (TAU / float(PASOS))), PASOS)


## La dirección de un índice como vector de pantalla de longitud 1.
static func vector_de(dir: int) -> Vector2:
	var a: float = float(dir) * TAU / float(PASOS)
	return Vector2(cos(a), -sin(a))


## Un gesto (lista de trazos) -> lista de secuencias, una por trazo. Los trazos sin dirección (puntos sueltos) se ignoran.
static func secuencias(trazos: Array) -> Array:
	var res: Array = []
	for t in trazos:
		var s: Array = secuencia(t)
		if not s.is_empty():
			res.append(s)
	return res


## Como texto, con el formato de la tabla: «UR,DR|DL». Sirve para el registro (PlayLog) y para ver qué leyó el reconocedor.
static func texto_de(trazos: Array) -> String:
	return _a_texto(secuencias(trazos))


## --- COINCIDENCIA ---

## Reconoce un gesto contra un vocabulario (ELEMENTOS o SELLOS; cualquier Dictionary nombre -> texto de trazos).
## Devuelve {"name", "second_name", "accepted", "desviacion" (pasos totales del mejor), "margin" (diferencia de desviación con el
## segundo, en pasos; 0 = empate), "quality" (0..1), "secuencia" (texto de lo leído), "sin_trazo" (no se pudo leer ningún tramo)}.
## `name` es siempre el más cercano (aunque se rechace) para poder decir «se parece a …».
static func reconocer(trazos: Array, vocabulario: Dictionary) -> Dictionary:
	var leidas: Array = secuencias(trazos)
	var res: Dictionary = {"name": "", "second_name": "", "accepted": false, "desviacion": 999, "margin": 0.0,
		"quality": 0.0, "secuencia": _a_texto(leidas), "sin_trazo": leidas.is_empty()}
	if leidas.is_empty():
		return res

	# Para cada plantilla: [coste, dentro_de_tolerancia, nombre]. El coste ordena también las que no valen (para el aviso).
	var filas: Array = []
	for nombre in vocabulario:
		# Con varias formas, cuenta la mejor (dentro de tolerancia antes que fuera; luego la de menos coste).
		var d: Dictionary = {}
		for texto in formas(vocabulario, String(nombre)):
			var df: Dictionary = distancia(leidas, texto_a_gesto(texto))
			if texto.begins_with(FORMA_EXACTA) and int(df["coste"]) != 0:
				df["dentro"] = false          # forma exacta: un solo paso de desviación ya no vale
			if d.is_empty() or (bool(df["dentro"]) and not bool(d["dentro"])) or (bool(df["dentro"]) == bool(d["dentro"]) and int(df["coste"]) < int(d["coste"])):
				d = df
		filas.append([int(d["coste"]), bool(d["dentro"]), String(nombre)])
	if filas.is_empty():
		return res
	# Primero las que están dentro de la tolerancia (aunque una de fuera sume menos), luego por desviación total.
	filas.sort_custom(func(a, b): return int(not a[1]) < int(not b[1]) or (a[1] == b[1] and a[0] < b[0]))

	var primera: Array = filas[0]
	res["name"] = primera[2]
	res["desviacion"] = primera[0]
	if filas.size() > 1:
		res["second_name"] = (filas[1] as Array)[2]
		res["margin"] = float(int((filas[1] as Array)[0]) - int(primera[0]))
	if not bool(primera[1]):
		return res
	# Empate con otra plantilla también válida: no se sabe cuál era.
	if filas.size() > 1 and bool((filas[1] as Array)[1]) and int((filas[1] as Array)[0]) == int(primera[0]):
		return res
	res["accepted"] = true
	res["quality"] = clampf(1.0 - CALIDAD_POR_PASO * float(primera[0]), CALIDAD_MIN, 1.0)
	return res


## ¿Podría lo dibujado hasta ahora ser el principio de un gesto del vocabulario con MÁS trazos? Sirve para que el libro cierre el
## gesto al soltar en cuanto nada puede añadirse, en vez de esperar la pausa. Cada trazo ya dibujado debe caber (con tolerancia, en
## cualquiera de los dos sentidos) en un trazo distinto de alguna plantilla con más trazos.
## `solo` (21/12/2026): los nombres que cuentan (los que la jugadora conoce); null = todos. Se pasa aparte, sin recortar el diccionario: `formas` reconoce los dos vocabularios enteros.
static func puede_completarse(trazos: Array, vocabulario: Dictionary, solo: Variant = null) -> bool:
	var leidas: Array = secuencias(trazos)
	if leidas.is_empty():
		return false
	for nombre in vocabulario:
		if solo is Array and not (solo as Array).has(String(nombre)):
			continue
		for texto in formas(vocabulario, String(nombre)):
			var plantilla: Array = texto_a_gesto(texto)
			if plantilla.size() > leidas.size() and _cabe_en(leidas, 0, plantilla, []):
				return true
	return false


static func _cabe_en(leidas: Array, k: int, plantilla: Array, usados: Array) -> bool:
	if k >= leidas.size():
		return true
	for j in range(plantilla.size()):
		if usados.has(j):
			continue
		var sec: Array = plantilla[j]
		if not (bool(_coste_trazo(leidas[k], sec)["dentro"]) or bool(_coste_trazo(leidas[k], invertir(sec))["dentro"])):
			continue
		if _cabe_en(leidas, k + 1, plantilla, usados + [j]):
			return true
	return false


## Distancia entre un gesto leído y una plantilla (ambos como lista de secuencias): {"coste", "dentro"}.
## Prueba el orden de los trazos y el sentido de cada uno, y se queda con lo mejor. `dentro` = misma estructura y ningún tramo
## fuera de TOLERANCIA.
static func distancia(leidas: Array, plantilla: Array) -> Dictionary:
	var mejor: int = 1 << 20
	var dentro: bool = false
	var n: int = plantilla.size()
	if leidas.size() != n:
		return {"coste": 1000 + 100 * absi(leidas.size() - n), "dentro": false}
	for orden in _permutaciones(n):
		for mascara in range(1 << n):
			var coste: int = 0
			var todo_dentro: bool = true
			for k in range(n):
				var tramo_p: Array = plantilla[orden[k]]
				if (mascara >> k) & 1 == 1:
					tramo_p = invertir(tramo_p)
				var par: Dictionary = _coste_trazo(leidas[k], tramo_p)
				coste += int(par["coste"])
				todo_dentro = todo_dentro and bool(par["dentro"])
			# Con varios candidatos a «dentro», gana el que lo está; entre iguales, el de menos coste.
			if (todo_dentro and not dentro) or (todo_dentro == dentro and coste < mejor):
				mejor = coste
				dentro = todo_dentro
	return {"coste": mejor, "dentro": dentro}


## Un trazo recorrido al revés: tramos en orden inverso y cada dirección opuesta.
static func invertir(sec: Array) -> Array:
	var res: Array = []
	for i in range(sec.size() - 1, -1, -1):
		res.append((int(sec[i]) + PASOS / 2) % PASOS)
	return res


## «UR,DR|DL» -> [[1, 7], [5]].
static func texto_a_gesto(texto: String) -> Array:
	var res: Array = []
	for parte in texto.trim_prefix(FORMA_EXACTA).split("|", false):
		var sec: Array = []
		for nombre in parte.split(",", false):
			var i: int = NOMBRES_DIR.find(nombre.strip_edges())
			if i >= 0:
				sec.append(i)
		if not sec.is_empty():
			res.append(sec)
	return res


## ¿Tiene este nombre un trazo en el vocabulario (de elementos o de sellos)? `linea` cuenta: su trazo es la raya.
static func tiene_trazo(nombre: String, es_elemento: bool) -> bool:
	return texto_guia(nombre, es_elemento) != ""


## El trazo que se enseña en la guía del libro para un glifo ("" = ninguno). Es el de la tabla; `linea` no está en ella (es la raya
## sola, que se resuelve antes) pero también se enseña, como una raya.
static func texto_guia(nombre: String, es_elemento: bool) -> String:
	var tabla: Dictionary = ELEMENTOS if es_elemento else SELLOS
	if tabla.has(nombre):
		return String(tabla[nombre])
	if not es_elemento and (nombre == "linea" or nombre == "haz" or nombre == "linea_x"):
		return "R"
	if not es_elemento and (nombre == "muro" or nombre == "linea_z"):
		return "D"          # 10/12: el muro es la raya vertical (el libro rojo ya enseñaba linea_z como «D»)
	return ""


## Desviación de un trazo leído contra una secuencia de la plantilla: pasos de diferencia tramo a tramo.
## Con una plantilla CERRADA se prueba cada esquina como punto de partida y se queda la mejor.
static func _coste_trazo(leida: Array, plantilla: Array) -> Dictionary:
	if leida.has(ILEGIBLE):
		return {"coste": 1000, "dentro": false}
	if not _cerrada(plantilla):
		return _coste_lineal(leida, plantilla)
	var mejor: Dictionary = {}
	for r in range(plantilla.size()):
		var girada: Array = plantilla.slice(r) + plantilla.slice(0, r)
		var c: Dictionary = _coste_lineal(leida, girada)
		if mejor.is_empty() or (bool(c["dentro"]) and not bool(mejor["dentro"])) \
				or (bool(c["dentro"]) == bool(mejor["dentro"]) and int(c["coste"]) < int(mejor["coste"])):
			mejor = c
	return mejor


## ¿Acaba la plantilla donde empieza? (tres tramos o más cuyos vectores suman cero: el rombo).
static func _cerrada(plantilla: Array) -> bool:
	if plantilla.size() < 3:
		return false
	# Se suma en rejilla (cada diagonal avanza un paso en x y uno en y): así ᛞ («D,UR,D,UL», palo + diagonal) también cierra.
	var suma := Vector2.ZERO
	for d in plantilla:
		var v: Vector2 = vector_de(int(d))
		suma += Vector2(signf(v.x) if absf(v.x) > 0.3 else 0.0, signf(v.y) if absf(v.y) > 0.3 else 0.0)
	return suma.length() < 0.25


static func _coste_lineal(leida: Array, plantilla: Array) -> Dictionary:
	var comunes: int = mini(leida.size(), plantilla.size())
	var coste: int = 0
	var dentro: bool = leida.size() == plantilla.size()
	for i in range(comunes):
		var d: int = absi(int(leida[i]) - int(plantilla[i])) % PASOS
		d = mini(d, PASOS - d)
		coste += d
		if d > TOLERANCIA:
			dentro = false
	var sobran: int = absi(leida.size() - plantilla.size())
	return {"coste": coste + COSTE_TRAMO_SOBRANTE * sobran, "dentro": dentro}


static func _permutaciones(n: int) -> Array:
	if n <= 1:
		return [[0]] if n == 1 else [[]]
	var res: Array = []
	for sub in _permutaciones(n - 1):
		for pos in range(n):
			var p: Array = (sub as Array).duplicate()
			p.insert(pos, n - 1)
			res.append(p)
	return res


static func _a_texto(gesto: Array) -> String:
	var partes: PackedStringArray = []
	for sec in gesto:
		var nombres: PackedStringArray = []
		for d in sec:
			nombres.append("?" if int(d) == ILEGIBLE else NOMBRES_DIR[int(d)])
		partes.append(",".join(nombres))
	return "|".join(partes)


## Funde los tramos iguales seguidos (suma sus longitudes).
static func _fundir(tramos: Array) -> Array:
	var res: Array = []
	for t in tramos:
		if not res.is_empty() and int((res[res.size() - 1] as Array)[0]) == int(t[0]):
			(res[res.size() - 1] as Array)[1] = float((res[res.size() - 1] as Array)[1]) + float(t[1])
			if (t as Array).size() > 3:
				(res[res.size() - 1] as Array)[3] = t[3]
		else:
			res.append((t as Array).duplicate())
	return res


## --- EXPLICAR UN RECHAZO (21/12/2026, tanda 2 de PROPUESTA_DIBUJO_SATISFACTORIO) ---

## Lo que cuesta un tramo que sobra o que falta al comparar (un tramo torcido cuesta algo más de 1, para que «está torcido» no se cuente como «sobra uno y falta otro»).
const COSTE_HUECO: float = 1.0
const EXPLICA_TRAZOS_MAX: int = 4

## Qué le pasa a un gesto que no se reconoció: la runa más cercana de `vocabulario` (de las que están en `solo`, si se da) y, tramo a tramo, si está bien, torcido o de más, y los que
## faltan. {nombre, coste, tramos: [{trazo, desde, hasta, estado: "bien"|"mal"|"sobra", de: [trazo, tramo] de la plantilla o [], al_reves}], faltan: [[trazo, tramo]]}; {} si no se puede
## decir nada (garabato, demasiados trazos). `preferida`: gana los casi empates (la que ya dijo `reconocer`). Solo explica: no cambia qué se acepta.
static func explicar(trazos: Array, vocabulario: Dictionary, solo: Variant = null, preferida: String = "") -> Dictionary:
	var leidos: Array = []                       # [índice del trazo, tramos]
	for i in range(trazos.size()):
		var ts: Array = tramos_de(trazos[i])
		if ts.is_empty():
			continue
		if int(ts[0][0]) == ILEGIBLE:
			return {}
		leidos.append([i, ts])
	if leidos.is_empty() or leidos.size() > EXPLICA_TRAZOS_MAX:
		return {}
	var mejor: Dictionary = {}
	for nombre in vocabulario:
		if solo is Array and not (solo as Array).has(String(nombre)):
			continue
		var plantilla: Array = texto_a_gesto(String(vocabulario[nombre]))
		var r: Dictionary = _emparejar(leidos, plantilla)
		r["nombre"] = String(nombre)
		var gana: float = 0.25 if String(nombre) == preferida else (-0.25 if String(mejor.get("nombre", "")) == preferida else 0.0)
		if mejor.is_empty() or float(r["coste"]) - gana < float(mejor["coste"]) - 0.0001:
			mejor = r
	return mejor


## El mejor reparto de los trazos leídos entre los de la plantilla.
static func _emparejar(leidos: Array, plantilla: Array) -> Dictionary:
	var pares: Array = []
	for k in range(leidos.size()):
		var fila: Array = []
		for j in range(plantilla.size()):
			fila.append(_alinear(leidos[k][1], plantilla[j]))
		pares.append(fila)
	var n: int = maxi(leidos.size(), plantilla.size())
	var mejor_coste: float = INF
	var mejor_orden: Array = []
	for orden in _permutaciones(n):
		var coste: float = 0.0
		for k in range(n):
			var j: int = int(orden[k])
			if k < leidos.size() and j < plantilla.size():
				coste += float(pares[k][j]["coste"])
			elif k < leidos.size():
				coste += COSTE_HUECO * float((leidos[k][1] as Array).size())
			elif j < plantilla.size():
				coste += COSTE_HUECO * float((plantilla[j] as Array).size())
		if coste < mejor_coste - 0.0001:
			mejor_coste = coste
			mejor_orden = orden
	var res: Dictionary = {"coste": mejor_coste, "tramos": [], "faltan": []}
	for k in range(n):
		var j: int = int(mejor_orden[k])
		if k < leidos.size():
			var ts: Array = leidos[k][1]
			for i in range(ts.size()):
				var marca: Array = pares[k][j]["marcas"][i] if j < plantilla.size() else ["sobra", -1]
				(res["tramos"] as Array).append({"trazo": int(leidos[k][0]), "desde": float(ts[i][2]), "hasta": float(ts[i][3]), "estado": String(marca[0]),
					"de": [j, int(marca[1])] if int(marca[1]) >= 0 else [], "al_reves": bool(pares[k][j]["al_reves"]) if j < plantilla.size() else false})
			if j < plantilla.size():
				for t in (pares[k][j]["faltan"] as Array):
					(res["faltan"] as Array).append([j, int(t)])
		elif j < plantilla.size():
			for t in range((plantilla[j] as Array).size()):
				(res["faltan"] as Array).append([j, t])
	return res


## Un trazo leído contra uno de la plantilla, tramo a tramo (distancia de edición), en los dos sentidos y, si la figura es cerrada, desde cualquier esquina:
## {coste, marcas: [[estado, tramo de la plantilla o -1]] una por tramo leído, faltan: [tramo], al_reves}.
static func _alinear(tramos: Array, sec: Array) -> Dictionary:
	var mejor: Dictionary = {}
	var giros: int = sec.size() if _cerrada(sec) else 1
	for reves in [false, true]:
		for g in range(giros):
			var dirs: Array = []
			var idx: Array = []
			for k in range(sec.size()):
				var i: int = (k + g) % sec.size()
				if reves:
					i = sec.size() - 1 - i
				idx.append(i)
				dirs.append((int(sec[i]) + PASOS / 2) % PASOS if reves else int(sec[i]))
			var r: Dictionary = _editar(tramos, dirs, idx)
			r["al_reves"] = reves
			if mejor.is_empty() or float(r["coste"]) < float(mejor["coste"]) - 0.0001:
				mejor = r
	return mejor


static func _editar(tramos: Array, dirs: Array, idx: Array) -> Dictionary:
	var n: int = tramos.size()
	var m: int = dirs.size()
	var tabla: Array = []
	for i in range(n + 1):
		var fila: Array = []
		for j in range(m + 1):
			if i == 0 or j == 0:
				fila.append(COSTE_HUECO * float(i + j))
				continue
			fila.append(minf(float(tabla[i - 1][j - 1]) + _coste_giro(int(tramos[i - 1][0]), int(dirs[j - 1])), minf(float(tabla[i - 1][j]), float(fila[j - 1])) + COSTE_HUECO))
		tabla.append(fila)
	var marcas: Array = []
	var faltan: Array = []
	var a: int = n
	var b: int = m
	while a > 0 or b > 0:
		if a > 0 and b > 0:
			var giro: float = _coste_giro(int(tramos[a - 1][0]), int(dirs[b - 1]))
			if is_equal_approx(float(tabla[a][b]), float(tabla[a - 1][b - 1]) + giro):
				marcas.push_front(["bien" if giro < 1.0 else "mal", int(idx[b - 1])])
				a -= 1
				b -= 1
				continue
		if a > 0 and is_equal_approx(float(tabla[a][b]), float(tabla[a - 1][b]) + COSTE_HUECO):
			marcas.push_front(["sobra", -1])
			a -= 1
		else:
			faltan.push_front(int(idx[b - 1]))
			b -= 1
	return {"coste": float(tabla[n][m]), "marcas": marcas, "faltan": faltan}


## Lo torcido que está un tramo: casi gratis dentro de la tolerancia, algo más que un hueco fuera de ella.
static func _coste_giro(a: int, b: int) -> float:
	var d: int = absi(a - b) % PASOS
	d = mini(d, PASOS - d)
	return 0.1 * float(d) if d <= TOLERANCIA else COSTE_HUECO + 0.1 * float(d - TOLERANCIA)


## Puntos a intervalos iguales de `paso` px por el recorrido (el último punto se conserva).
static func _remuestrear(puntos: Array, paso: float) -> Array:
	var res: Array = [puntos[0]]
	var anterior: Vector2 = puntos[0]
	var falta: float = paso
	var i: int = 1
	while i < puntos.size():
		var p: Vector2 = puntos[i]
		var d: float = anterior.distance_to(p)
		if d >= falta and d > 0.0:
			var q: Vector2 = anterior + (p - anterior) * (falta / d)
			res.append(q)
			anterior = q
			falta = paso
		else:
			falta -= d
			anterior = p
			i += 1
	if (res[res.size() - 1] as Vector2).distance_to(puntos[puntos.size() - 1]) > paso * 0.5:
		res.append(puntos[puntos.size() - 1])
	return res


## --- GUÍA VISIBLE (para el libro) ---

## LA RUNA TAL COMO SE VE (19/12/2026, Pablo: «revisa que la chuleta se corresponde con los trazos reales»; docs/revision_glifos_2026-12-19).
## La guía genérica de abajo centraba cada trazo en el medio: en los de varios trazos las ramas se amontonaban (ᚨ buscar salía igual que
## ᚾ hielo, ᚠ copias con una sola rama, los picos de ᛒ y ᚦ cruzando el palo, el tejado de ᛏ y la V de ᛉ a media altura) y los diagonales
## medían lo mismo que los rectos (ᛞ no cerraba). Aquí va la geometría de cada runa, copiada de su PNG (art/ui/glyphs), en una caja de
## 32×32 (y hacia abajo), cada trazo en el ORDEN y el SENTIDO de la tabla (de ahí salen el punto de inicio y la flecha de la guía).
## La clave es el TEXTO del trazo, no el id: si un trazo de la tabla cambia, deja de encontrar su runa y vuelve a la guía genérica.
## `prueba_trazos_rectos.gd` comprueba que cada polilínea, leída tramo a tramo, da exactamente su clave.
const GUIA_RUNAS: Dictionary = {
	# Elementos
	"DL,DR": [[Vector2(20, 4), Vector2(8, 16), Vector2(20, 28)]],                                    # ᚲ fuego
	"U,DR": [[Vector2(10, 28), Vector2(10, 4), Vector2(19, 13)]],                                    # ᛚ agua: brazo corto
	# 27/12/2026 (MS-1035): la M con la V más honda (antes bajaba solo a (14,14), con el palo derecho en x=24). Medido con 400 dibujos simulados: Tierra 71 → 98 % y el «sale Viento» de 15 a 1 %.
	# La plantilla no cambia. Para deshacerlo: [(4,28), (4,4), (14,14), (24,4), (24,28)].
	"U,DR,UR,D": [[Vector2(4, 28), Vector2(4, 4), Vector2(16, 16), Vector2(28, 4), Vector2(28, 28)]],  # ᛖ tierra
	"DR,UR,DR": [[Vector2(2, 10), Vector2(10, 18), Vector2(18, 10), Vector2(26, 18)]],               # ᛊ rayo
	"D|DR": [[Vector2(14, 2), Vector2(14, 30)], [Vector2(8, 8), Vector2(20, 22)]],                    # ᚾ hielo
	"U,DR,D": [[Vector2(6, 28), Vector2(6, 4), Vector2(22, 14), Vector2(22, 28)]],                   # ᚢ viento
	# Sellos
	"UL,D,UL": [[Vector2(21, 11), Vector2(15, 3), Vector2(15, 28), Vector2(7, 20)]],                 # ᛇ flecha: gancho, palo, gancho
	"D|UR,DR": [[Vector2(16, 4), Vector2(16, 30)], [Vector2(6, 14), Vector2(16, 4), Vector2(26, 14)]],  # ᛏ altura: tejado arriba
	"D,UR,D,UL": [[Vector2(4, 2), Vector2(4, 30), Vector2(26, 2), Vector2(26, 30), Vector2(4, 2)]],  # ᛞ rebote: cerrado
	"DL,DR,UR,UL": [[Vector2(16, 2), Vector2(4, 16), Vector2(16, 30), Vector2(28, 16), Vector2(16, 2)]],  # ᛜ posición
	"DL,DR|DR,DL": [[Vector2(16, 5), Vector2(8, 13), Vector2(15, 20)], [Vector2(17, 12), Vector2(24, 19), Vector2(16, 27)]],  # ᛃ retorno: los dos ganchos
	"D|UR|UR": [[Vector2(8, 2), Vector2(8, 30)], [Vector2(8, 11), Vector2(19, 2)], [Vector2(8, 19), Vector2(19, 10)]],  # ᚠ copias
	"DR|DL": [[Vector2(4, 2), Vector2(24, 30)], [Vector2(24, 2), Vector2(4, 30)]],                   # ᚷ crecer
	"U,DR,DL,DR": [[Vector2(6, 30), Vector2(6, 2), Vector2(20, 9), Vector2(6, 16), Vector2(20, 30)]],  # ᚱ pulso (raido)
	"D|DR,UR": [[Vector2(16, 2), Vector2(16, 30)], [Vector2(6, 2), Vector2(16, 14), Vector2(26, 2)]],  # ᛉ permanencia: V arriba
	"D|DR,DL": [[Vector2(8, 2), Vector2(8, 30)], [Vector2(8, 8), Vector2(20, 16), Vector2(8, 24)]],   # ᚦ perforar: pico pegado al palo
	"D|DR|DR": [[Vector2(8, 2), Vector2(8, 30)], [Vector2(8, 4), Vector2(18, 12)], [Vector2(8, 14), Vector2(18, 22)]],  # ᚨ buscar
	"D|DR,DL,DR,DL": [[Vector2(8, 2), Vector2(8, 30)], [Vector2(8, 2), Vector2(18, 9), Vector2(8, 16), Vector2(18, 23), Vector2(8, 30)]],  # ᛒ suelo
	"R,DL,R": [[Vector2(5, 4), Vector2(27, 4), Vector2(5, 28), Vector2(27, 28)]],                    # ⧖ carga: la Z
}


## Los trazos de un texto de la tabla como polilíneas en una caja de 1×1 (y hacia abajo), centradas y a escala común. Cada trazo
## se dibuja en el sentido de la tabla. Si el texto tiene runa en GUIA_RUNAS, es esa geometría; si no, la genérica: cada tramo un
## paso de rejilla (los diagonales avanzan uno en x y uno en y, para que las figuras cerradas cierren), cada trazo centrado; dos
## trazos paralelos se separan; si no, se cruzan en el centro (X, +).
static func guia_polilineas(texto: String) -> Array:
	if GUIA_RUNAS.has(texto):
		var propias: Array = []
		for trazo in GUIA_RUNAS[texto]:
			propias.append(PackedVector2Array(trazo))
		return _encajar(propias)
	var gesto: Array = texto_a_gesto(texto)
	var lineas: Array = []
	for sec in gesto:
		var pts := PackedVector2Array([Vector2.ZERO])
		var pos := Vector2.ZERO
		for d in sec:
			var v: Vector2 = vector_de(int(d))
			pos += Vector2(signf(v.x) if absf(v.x) > 0.3 else 0.0, signf(v.y) if absf(v.y) > 0.3 else 0.0)
			pts.append(pos)
		lineas.append(pts)
	# Cada trazo se centra en su propia caja.
	for i in range(lineas.size()):
		var c: Vector2 = _caja(lineas[i]).get_center()
		var pts: PackedVector2Array = lineas[i]
		for j in range(pts.size()):
			pts[j] -= c
		lineas[i] = pts
	# Si todos los trazos van en el mismo eje, se reparten a lo ancho para que no se tapen.
	if lineas.size() > 1:
		var eje: int = int(gesto[0][0]) % (PASOS / 2)
		var paralelos: bool = true
		for sec in gesto:
			for d in sec:
				if int(d) % (PASOS / 2) != eje:
					paralelos = false
		if paralelos:
			var normal: Vector2 = vector_de(eje).orthogonal()
			for i in range(lineas.size()):
				var desp: Vector2 = normal * (float(i) - float(lineas.size() - 1) * 0.5) * 0.9
				var pts: PackedVector2Array = lineas[i]
				for j in range(pts.size()):
					pts[j] += desp
				lineas[i] = pts
	return _encajar(lineas)


## Polilíneas en cualquier escala -> en la caja de 1×1, centradas, a escala común (se conserva la proporción).
static func _encajar(lineas: Array) -> Array:
	var todo := Rect2()
	for i in range(lineas.size()):
		var caja: Rect2 = _caja(lineas[i])
		todo = caja if i == 0 else todo.merge(caja)
	var lado: float = maxf(maxf(todo.size.x, todo.size.y), 0.001)
	var centro: Vector2 = todo.get_center()
	var res: Array = []
	for pts in lineas:
		var out := PackedVector2Array()
		for p in (pts as PackedVector2Array):
			out.append((p - centro) / lado + Vector2(0.5, 0.5))
		res.append(out)
	return res


## Dibuja la guía de `texto` dentro de `caja` (con el margen que haga falta) sobre un CanvasItem: SOLO se puede llamar desde su
## _draw. Polilínea con un punto en el inicio y una punta de flecha al final de cada trazo.
static func dibujar_guia(lienzo: CanvasItem, texto: String, caja: Rect2, color: Color, grosor: float = 1.5) -> void:
	var lado: float = minf(caja.size.x, caja.size.y) * 0.78
	var origen: Vector2 = caja.get_center() - Vector2(lado, lado) * 0.5
	for linea in guia_polilineas(texto):
		var pts := PackedVector2Array()
		for p in (linea as PackedVector2Array):
			pts.append(origen + p * lado)
		if pts.size() < 2:
			continue
		lienzo.draw_polyline(pts, color, grosor, true)
		lienzo.draw_circle(pts[0], maxf(grosor * 1.3, 2.0), color)
		var fin: Vector2 = pts[pts.size() - 1]
		var rumbo: Vector2 = (fin - pts[pts.size() - 2]).normalized()
		# 19/12: la punta no pasa de un tercio del trazo: en las ramas cortas (ᚨ, ᚠ) una punta de tamaño fijo tapaba la rama.
		var largo: float = 0.0
		for k in range(pts.size() - 1):
			largo += pts[k].distance_to(pts[k + 1])
		var punta: float = maxf(minf(lado * 0.2, largo * 0.3), 3.0)
		lienzo.draw_line(fin, fin - rumbo.rotated(0.55) * punta, color, grosor, true)
		lienzo.draw_line(fin, fin - rumbo.rotated(-0.55) * punta, color, grosor, true)


static func _caja(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r
