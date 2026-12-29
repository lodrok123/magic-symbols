extends RefCounted
## Geometría compartida por el apuntado, la simulación y el libro.

## Margen para comparar semiejes en coma flotante. Un eje «domina» si es el mayor; en un empate gana Z, luego Y, luego X (el orden del doc).
const EPS: float = 0.0001

## Cuánto se adelanta el centro del volumen sobre la mano, en casillas: (z − radio base) para que el extremo de atrás se quede en la mano. **Con barrera
## (props.solidez) es 0**: el volumen es la circunferencia que rodea al jugador y está centrado en él (18/10, Pablo). Lo usan `celdas`, el alambre del
## laboratorio y debería usarlo el VFX por estado (mismo criterio: `props` tiene `solidez` ⇒ centro en el jugador).
## 31/10 (REV 01 del checklist, Pablo: «que con darle valores en X y Z la barrera tome formas de muro»): una barrera con ᛁ (X o Z por encima del radio base) ya no rodea a la jugadora:
## es un MURO cuyo centro va (DISTANCIA_MURO + z − radio base) casillas por delante, así su cara de atrás queda cerca de DISTANCIA_MURO; se estira de lado con X y hacia delante con Z.
## Sin ᛁ sigue siendo la burbuja centrada en ella.
## 17/12/2026 (Pablo, cortina de zarzas: «a la altura de la mano»): medido con `muro_fuego_raices`, con 1 casilla el muro ya ocupa la casilla PEGADA a la
## mano (la fila de delante); con 0,5 o 0 cae en la casilla de la propia jugadora y deja de tocar las zarzas. Se queda en 1; lo que cambia es el fuego amigo.
const DISTANCIA_MURO: float = 1.0

static func adelanto(g: Dictionary) -> float:
	if (g.get("props", {}) as Dictionary).has("solidez") or bool(g.get("muro_geo", false)):       # 27/11 (experimental: muro por geometría): el muro de fuego no tiene solidez, pero también se adelanta
		if not es_muro(g):
			return 0.0
		return DISTANCIA_MURO + float(g["z"]) - Sigils.RADIO_BASE_V2
	return float(g["z"]) - Sigils.RADIO_BASE_V2

## ¿Es una barrera con forma de muro? (ᛜ + algún ᛁ: la clave `muro` de `Hechizo.geo()`, que cuenta glifos; ᚷ y la carga también agrandan los semiejes y no hacen muro).
## Sin esa clave (un `g` que no sale de `Hechizo.geo()`) no es muro.
static func es_muro(g: Dictionary) -> bool:
	return ((g.get("props", {}) as Dictionary).has("solidez") or bool(g.get("muro_geo", false))) and bool(g.get("muro", false))       # 27/11 (experimental: muro por geometría): `muro_geo` hace de solidez

## Volumen del elipsoide, en casillas cúbicas.
static func volumen(g: Dictionary) -> float:
	return Sigils.volumen_v2(g)

## Niveles de altura que ocupa (mínimo 1: la esfera base ocupa el del suelo). Cada glifo de altura suma un nivel.
static func niveles(g: Dictionary) -> int:
	return maxi(1, roundi(2.0 * float(g["y"])))

## Eje en el que más se estira: "x" | "y" | "z", o "esfera" si no se ha estirado ninguno.
static func eje_dominante(g: Dictionary) -> String:
	var mayor: String = "z"
	for e in ["y", "x"]:                            # Z primero: gana los empates
		if float(g[e]) > float(g[mayor]) + EPS:
			mayor = e
	return mayor if float(g[mayor]) > Sigils.RADIO_BASE_V2 + EPS else "esfera"

## Nombre para la animación de lanzar, el cast point y el VFX (LAB_CASTPOINT): lo que VIAJA o se estira hacia delante (Z) sale con la
## mano al frente ("x_mano"); lo que domina en altura se eleva ("alto"); lo plano y quieto se pone en el suelo ("abajo"). Una esfera, o una mezcla que no
## encaja en ninguna (p. ej. ancho y alto a la vez sin Z), sale con la mano al frente: es el lanzar de siempre.
static func nombre_derivado(g: Dictionary, viaja: bool) -> String:
	if bool(g.get("haz", false)):
		return "x_mano"                             # RAYO (21/10): ᛁ + elemento es un haz; sale con la mano al frente aunque ᛁ vaya en X (ancho) o en Z (fondo)
	var dom: String = eje_dominante(g)
	if viaja or (dom == "z" and float(g["z"]) > float(g["x"]) + EPS and float(g["z"]) > float(g["y"]) + EPS):
		return "x_mano"
	if dom == "y":
		return "alto"
	if dom != "esfera" and float(g["y"]) <= Sigils.RADIO_BASE_V2 + EPS:
		return "abajo"
	return "x_mano"

## Compatibilidad con el libro y el laboratorio. La altura limita la escalada, no el lanzamiento.
static func aviso_materia(_g: Dictionary, _rune: RuneData) -> String:
	return ""

## Rasteriza el elipsoide sobre las casillas: una casilla cuenta si su CENTRO cae dentro (en planta, a la altura de la mano), y
## SIEMPRE la del origen, para que la esfera base no desaparezca si su centro cae justo entre dos casillas. `origen` y `dir` en
## el plano del suelo (x, z del mundo, en metros), `casilla` = lado de una casilla en metros. Devuelve Array[Vector2i].
static func celdas(g: Dictionary, origen: Vector2, dir: Vector2, casilla: float) -> Array:
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var perp: Vector2 = d.orthogonal()
	var sx: float = float(g["x"])
	var sz: float = float(g["z"])
	var avance: float = adelanto(g)          # el centro se adelanta: el extremo de atrás se queda en la mano (con barrera, 0: centrado en el jugador)
	var c0 := Vector2i(int(floorf(origen.x / casilla)), int(floorf(origen.y / casilla)))
	var n: int = int(ceilf(maxf(sx, sz * 2.0))) + 1
	var salida: Array = []
	var muro: bool = es_muro(g)          # 23/11 (Pablo): el escudo delante NO incluye la casilla de quien lanza (si no, también la protegería por detrás)
	if muro and MURO_A_REJILLA:
		return _celdas_muro_rejilla(sx, sz, avance, origen / casilla, d, c0)
	if es_muro_en_punto(g):
		return _celdas_muro_rejilla(sx, sz, 0.0, origen / casilla, d, c0, true)      # 27/12/2026 (MS-1021)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := Vector2i(c0.x + dx, c0.y + dz)
			var centro := Vector2((float(c.x) + 0.5) * casilla, (float(c.y) + 0.5) * casilla)
			var rel: Vector2 = (centro - origen) / casilla
			var lz: float = rel.dot(d) - avance
			var lx: float = rel.dot(perp)
			if (lz * lz) / (sz * sz) + (lx * lx) / (sx * sx) <= 1.0 or (c == c0 and not muro):
				if not (muro and c == c0):
					salida.append(c)
	if salida.is_empty():
		salida.append(c0)
	return salida

## 17/12/2026 (Pablo, playtest del Bosque 01: «el muro debe tener más impacto a lo ancho, me ha costado mucho prender fuego a los 3 setos a la vez»).
## Con la elipse, una casilla entraba si su centro caía dentro, y el muro solo tiene 0,10 casillas de fondo: bastaba estar un poco descentrada o un poco
## más cerca para que la fila de delante o las casillas de los lados se quedaran fuera. Ahora el muro va a la REJILLA: la casilla de delante de la mano
## (la que cae a `avance` casillas en la dirección de tiro) y, a cada lado, tantas como casillas enteras mida el semieje de ancho (3 ᛁ = semieje 1,10 →
## 1 a cada lado = 3 casillas, igual que antes bien centrada). De fondo, igual: tantas filas más como casillas enteras mida el semieje Z.
## Los lados se miden en el eje de la rejilla más cercano a la perpendicular del tiro, así un muro algo torcido sigue siendo una fila.
const MURO_A_REJILLA: bool = true

## 27/12/2026 (MS-1021): la regla del 20/12 («tantas casillas como rayas») también para el muro por geometría que nace en un PUNTO (tierra, o cualquiera con Posición), que se rasterizaba con la elipse
## (tierra ×2 daba 1 casilla). Centrado en la casilla apuntada, sin adelantarse. Encendido de serie: es una regla aprobada que no se cumplía.
static var MURO_EN_PUNTO_A_REJILLA: bool = true


## 27/12/2026 (MS-1021): ¿un muro por geometría que nace en un punto? `muro_geo` sin la clave `muro` (`Hechizo.es_muro` es falso solo por `en_punto`).
static func es_muro_en_punto(g: Dictionary) -> bool:
	return MURO_EN_PUNTO_A_REJILLA and MURO_A_REJILLA and bool(g.get("muro_geo", false)) and not bool(g.get("muro", false))

## 20/12/2026 (Pablo: «Puedes usar muros de 2 glifos» y «hacia el lado más cercano»): el muro mide a lo ancho TANTAS CASILLAS COMO RAYAS (1, 2, 3, 4…), no solo anchos impares
## (antes 2 rayas = 1 casilla y 4-5 rayas = 3). Con un número par, la casilla de más sale hacia el lado que quien lanza tiene más cerca dentro de su casilla (`lado_par_muro`).
## Las rayas se deducen del semieje X (base + 0,50 + 0,25 · (n − 1); ver `Sigils.semieje_horizontal_v2`).
static func ancho_muro_casillas(sx: float) -> int:
	var resto: float = sx - Sigils.RADIO_BASE_V2
	if resto < Sigils.PASO_ANCHO_V2 - 0.01:
		return 1
	if not Sigils.EJE_DECRECIENTE_ACTIVO:
		return maxi(1, roundi(resto / Sigils.PASO_ANCHO_V2))
	return maxi(1, 1 + roundi((resto - Sigils.PASO_ANCHO_V2) / Sigils.PASO_LUEGO_V2))

## 28/12/2026 (Pablo acepta «Las raíces de dos», que la pide): el lado de la casilla de más de un muro de ancho PAR que nace delante (`cf`). Es el más cercano, como siempre
## (`lado_par_muro`), salvo que ahí haya PARED y en el otro no: entonces sale hacia el libre. Antes, arrimada a la pared de un paso de dos, media llama se metía en la roca y solo prendía una raíz.
## Solo cuenta la pared del plano (`#`): una raíz, una caja o una puerta no la apartan, que a eso se le tira. En un PUNTO (`cf == c0`) no cambia nada.
static func lado_libre_muro(o: Vector2, c0: Vector2i, lat: Vector2i, cf: Vector2i, n: int) -> int:
	var lado: int = lado_par_muro(o, c0, lat)
	if cf == c0:
		return lado
	var lejos: Vector2i = lat * (lado * (n >> 1))
	return -lado if _es_pared(cf + lejos) and not _es_pared(cf - lejos) else lado

static func _es_pared(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) == "#"

## +1 o −1 sobre `lat`: el lado de la casilla `c0` donde está `o` (en casillas). En el centro exacto, +1.
static func lado_par_muro(o: Vector2, c0: Vector2i, lat: Vector2i) -> int:
	var rel: Vector2 = o - (Vector2(c0) + Vector2(0.5, 0.5))
	return 1 if rel.dot(Vector2(lat)) >= 0.0 else -1

static func _celdas_muro_rejilla(sx: float, sz: float, avance: float, _o: Vector2, d: Vector2, c0: Vector2i, en_punto: bool = false) -> Array:
	var fwd: Vector2i = Vector2i(int(signf(d.x)), 0) if absf(d.x) >= absf(d.y) else Vector2i(0, int(signf(d.y)))
	var cf: Vector2i = c0 + fwd * maxi(1, roundi(avance))      # la casilla de delante de la suya, esté donde esté dentro de ella y aunque apunte algo torcida
	if en_punto:
		cf = c0                                                # 27/12/2026 (MS-1021): en un punto, centrado en la casilla apuntada (y esa cuenta)
	var lat: Vector2i = Vector2i(-fwd.y, fwd.x)
	var n: int = ancho_muro_casillas(sx)
	var lado: int = lado_libre_muro(_o, c0, lat, cf, n) if n % 2 == 0 else 1
	var i0: int = -((n - 1) >> 1) if n % 2 == 1 else -((n >> 1) - 1)
	var i1: int = (n - 1) >> 1 if n % 2 == 1 else n >> 1
	var kz: int = int(floorf(sz + 0.001))
	var salida: Array = []
	for j in range(-kz, kz + 1):
		for i in range(i0, i1 + 1):
			var c: Vector2i = cf + lat * (i * lado) + fwd * j
			if (en_punto or c != c0) and not salida.has(c):
				salida.append(c)
	if salida.is_empty():
		salida.append(cf)
	return salida
