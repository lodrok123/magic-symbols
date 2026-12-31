class_name Niveles
extends RefCounted

## TRANSICIÓN ENTRE NIVELES (mapas abiertos al estilo EoW, 23/10, docs/PLAN_BOSQUE_EOW.md §8). Antes cada escena era independiente; ahora una SALIDA con nombre carga otro nivel y la
## jugadora aparece en una ENTRADA con nombre (el `SensorLevelOpen` + `TagAreaStart` de EoW). Las dos son piezas de mapa (escenas/puzle.gd, objetos/salida_nivel_3d.gd):
##   ; pieza <id> entrada <x> <y> [mira=n|e|s|o]            el punto de llegada; el id ES su nombre. Sin `mira`, mira hacia donde hay más suelo libre (hacia dentro del nivel)
##   ; pieza <id> salida  <x> <y> a=<Nivel>:<entrada> [celdas=<lista>] [modo=pisar|usar] [marca=si|no]
##
## `<Nivel>` se resuelve con la tabla `ESCENAS` (nombre del mapa → escena de prueba): hoy el Bosque 01, la Cueva y el Bosque 01 v01. Un nivel que no está en la tabla, o cuya escena
## no existe todavía, AVISA en consola y no hace nada (la salida sigue ahí; sale un aviso en pantalla). Para dar de alta un nivel nuevo: una fila de `ESCENAS`.
##
## QUÉ VIAJA. Estado, Flags, Misiones y el repertorio de glifos son únicos y estáticos (`Estado.i()`, `Flags.i()`…): ninguna escena los rehace, así que oro, mochila, flags y glifos
## persisten solos. Lo único que se pasa a mano es la VIDA de la jugadora (Jugador3D nace con la vida máxima). El libro, la tinta y la cámara son del nivel y arrancan como en cualquier entrada.
## El diario sigue el mismo recorrido: `PlayLog.viaje_en_curso` hace que la escena nueva no cuente como partida nueva (evento `inicio_nivel`).
##
## CÓMO VA. 1) fundido a negro (`T_FUNDIDO`) sobre la raíz (sobrevive a la escena) · 2) se saca la escena vieja y se monta la nueva · 3) se espera a que haya jugadora, a que se levante el velo
## de «Preparando efectos» y a que Puzle3D haya montado sus piezas · 4) se la pone en la entrada, mirando hacia dentro, con la luz de su zona sin mezcla ni salto de cámara · 5) fundido de vuelta.

const ESCENAS: Dictionary = {
	"MuestraMateriales": "res://escenas/PruebaMuestraMateriales.tscn",
	"MonteSumicio": "res://escenas/PruebaMonteSumicio.tscn",
	"Bosque_01": "res://escenas/PruebaBosque01.tscn",
	"Cueva": "res://escenas/PruebaCueva.tscn",
	"CuevaResonante": "res://escenas/PruebaCuevaResonante.tscn",      # 27/10: la Cueva rediseñada como mazmorra EoW (docs/CUEVA_RESONANTE.md)
	"GrutaBatida": "res://escenas/PruebaGrutaBatida.tscn",            # 27/10: el nivel de la barrera (docs/GRUTA_BATIDA.md)
	"SalaEmpuje": "res://escenas/PruebaSalaEmpuje.tscn",            # 27/10: la sala de los bloques empujables (docs/EMPUJAR_BLOQUES.md)
	"Bosque_01_v01": "res://escenas/PruebaBosque01_v01.tscn",     # el mapa lo diseña otro agente (docs/PLAN_BOSQUE_01_V01.md): hasta que exista la escena, la salida avisa
	"Provencal": "res://escenas/PruebaProvencal.tscn",            # 7/11: mapa de muestreo del pack Fantasy Provencal (generado por herramientas/generar_mapa_provencal.gd)
	"Pantano": "res://escenas/PruebaPantano.tscn",                # 8/11: mapa de muestra del bioma Pantano (luz «pantano», barro, bruma sobre el agua, huecos de las piezas nuevas)
	"Bosque_02": "res://escenas/PruebaBosque02.tscn",             # 3/11: «El corazón del Bosque», 40 × 40 (docs/PLAN_BOSQUE_02.md)
	"LostCave": "res://escenas/PruebaLostCave.tscn",              # 24/11: nivel de prueba del pack Stylized Lost Cave (piezas lost_*, fuera de git: arte/lostcave/LEEME.md)
	# 26/11: la sección jugable de bosque generada (herramientas/generar_niveles_bosque.gd, docs/NIVELES_BOSQUE_2026-11-26.md): 01 → 02 → cabaña del guardabosques.
	"BosqueGen01": "res://escenas/PruebaBosqueGen01.tscn",
	"BosqueGen02": "res://escenas/PruebaBosqueGen02.tscn",
	"BosqueCabana": "res://escenas/PruebaBosqueCabana.tscn",
	"PuestoLeonardo": "res://escenas/PuestoLeonardo.tscn",           # 24/12: el Bosque 03 de la ruta (el puesto del guardabosques)
	"CuevaCanouro": "res://escenas/CuevaCanouro.tscn",               # 24/12: la guarida del Canouro de la ruta (bajo el hogar del puesto)
	# 28/11 (ronda 6): los dos bosques de la demo generados EN PROTO (herramientas/generar_niveles_bosque.gd), con todos sus puzles juntos: Proto01 → Proto02.
	# 11/12 (ruta de la demo, Pablo: «CuevaTerraFina rehecha»): la escena completa (muros Lost Cave, luz tenue, vestido V5) sobre el nivel rehecho. Antes, PruebaCueva_Terrafina
	# (el mismo mapa sin vestir), que sigue abriendo tools\probar_cueva_terrafina.cmd.
	"Cueva_Terrafina": "res://escenas/TerrafinaC.tscn",
	"TerraFina": "res://escenas/PruebaTerraFina.tscn",                # 11/12: el tutorial, primer nivel de la ruta
	"BosqueProto01": "res://escenas/PruebaBosqueProto01.tscn",
	"BosqueProto02": "res://escenas/PruebaBosqueProto02.tscn",
	"PtCanouroJefe": "res://escenas/PruebaPtCanouroJefe.tscn",        # 16/12: la Cueva del Canouro vieja (fuera de la ruta desde el 24/12: la sustituye CuevaCanouro)
	"TransitoPantano": "res://escenas/PruebaTransitoPantano.tscn",    # 21/12: el paseo de las ruinas a la ciénaga, final de la demo (escenas/transito_pantano.gd)
	# La cueva de pruebas sigue aislada. Bosque 01 usa su mapa horneado y el acabado C.
	"CuevaTerrafinaPrototipo01": "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn",
	"Bosque01Prototipo01": "res://escenas/Bosque01C.tscn",
	"Bosque02Prototipo01": "res://escenas/PruebaBosque02Prototipo01.tscn",     # 19/12: prototipo del Bosque 02 (lote bosque02_prototipo); aún fuera de la ruta
	"Ruinas_01": "res://escenas/PruebaRuinas01.tscn",     # 20/12: Gondemunde dentro del juego (escenas/ruinas01_mundo.gd); 21/12: ya en la ruta
	"GondLadera": "res://escenas/PruebaGondLadera.tscn",     # 23/12: subnivel de Gondemunde con las cinco salas de rampas y caídas (cr_*); se entra por el murete del este (a_ladera)
	"GondTerrazas": "res://escenas/PruebaGondTerrazas.tscn",     # 27/12: subnivel de Gondemunde con los tres bancales de víboras; se entra por el murete del oeste (a_terrazas)
	# 22/12: los subniveles de Gondemunde (herramientas/montar_gondemunde.py): cuatro casas del barrio, la Prisión Moura y la Torre de Hedra.
	"GondCasas": "res://escenas/PruebaGondCasas.tscn",
	"GondPrision": "res://escenas/PruebaGondPrision.tscn",
	"GondTorre": "res://escenas/PruebaGondTorre.tscn",
}
## Donde entra «Nueva partida» del menú principal. 16/12 (Pablo: la demo empieza en la cueva de Terra Fina): era TerraFina desde el 11/12; antes Bosque_02 y Bosque_01_v01.
const NIVEL_INICIAL: String = "Cueva_Terrafina"
## 16/12/2026 · LA RUTA DE LA DEMO (Pablo, chat del 16/12: «cueva terrafina, bosque 01 - 02, sumicio, bosque guardabosques - cabaña - cueva canouro»). Sustituye a la del 11/12,
## que empezaba en el nivel TerraFina. Cada tramo: [nivel, salida que lleva al siguiente (id de pieza o de nodo), destino].
## Terrafina y Bosque 01 usan los entornos C. Bosque 02 sigue siendo el prototipo.
## 24/12/2026: el orden del hilo (`HiloDemo`): del Bosque 02 se va al puesto, se baja a la cueva, se vuelve al puesto y al Bosque 02, y de allí a Monte Sumicio y Gondemunde.
## Por eso BosqueProto02 y PuestoLeonardo salen DOS veces como origen: quien busque «la salida de un nivel» tiene que decir cuál (la última fila es la que sigue hacia delante).
## Varias salidas solo existen o se abren con una flag del hilo. De Gondemunde, un paseo corto (TransitoPantano) hasta la ciénaga (según `HiloDemo.FIN_DE_LA_BUILD`).
## Ruinas 02 aún no existe: cuando exista va ENTRE las dos últimas filas (la salida `a_ruinas02` de Ruinas 01 ya está en su mapa).
## La comprueba herramientas/prueba_ruta_demo.gd.
const RUTA_DEMO: Array = [
	["Cueva_Terrafina", "a_salida_2", "Bosque01Prototipo01:inicio"],
	["Bosque01Prototipo01", "a_salida_2", "BosqueProto02:desde_proto01"],
	["BosqueProto02", "a_puesto", "PuestoLeonardo:desde_fraga"],            # tras el ritual del saco (fraga.puesto.abierto)
	["PuestoLeonardo", "a_hogar", "CuevaCanouro:inicio"],                   # el hogar, abierto por las vigas (fraga.canouro.vigas)
	["CuevaCanouro", "a_puesto", "PuestoLeonardo:desde_cueva"],             # sale al dejar la carta, con el Canouro vencido
	["PuestoLeonardo", "a_bosque", "BosqueProto02:desde_puesto"],
	["BosqueProto02", "a_salida_2", "MonteSumicio:desde_fraga"],            # tras el portón de la muralla (fraga.muralla.permiso)
	["MonteSumicio", "a_gondemunde", "Ruinas_01:desde_sumicio"],            # solo con el sello del agua
	["Ruinas_01", "a_transito", "TransitoPantano:desde_ruinas01"],          # la última reja; Ruinas 02 irá entre esta fila y la anterior
]
## 16/12/2026 · LOS HECHIZOS DE LA RUTA (Pablo: «un solo lote que crezca a lo largo de la ruta»). Lo que cada nivel AÑADE al repertorio; un nivel de la ruta arranca con
## todo lo de los niveles anteriores más lo suyo (`hechizos_ruta`), así nada desaparece al viajar. Lo que se gana en cofres (`glifo=`, `sello=`) se suma encima, como siempre.
## Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`). Valores de partida = la unión de los kits que tenían estos niveles (demo, proto_bosques, demo_inicio y
## canouro_fuego), para que ningún puzle se quede sin su hechizo; la curva de qué se gana dónde se decide al hacer los bosques oficiales.
## 29/12/2026 (Pablo: «aumentar las páginas disponibles a 4 en la demo cerca del final»): la clave `paginas` dice cuántas páginas tiene el libro DESDE ese nivel (manda la del último
## nivel que la lleve; sin ninguna, las del kit «demo»). Se hizo para la ruta de antes, con la cuarta en el Guardabosques, entonces penúltimo nivel. En la de hoy llega en Monte Sumicio, a
## la vez que el agua: con un segundo elemento es cuando faltan páginas. Para moverla basta cambiar de fila esa clave.
const HECHIZOS_RUTA: Dictionary = {
	# 19/12/2026 (Pablo: «vamos a dar agua después del Canouro»): el agua sale de la ruta; la demo acaba en el Canouro y se juega sin ella.
	# 20/12/2026 (Pablo: «tierra después de Ruinas 01»): la tierra también sale del arranque; se gana en la cima de la Torre da Hedra (Gondemunde). Hasta el Canouro, solo fuego.
	# 27/12/2026 (Pablo: «En la cueva de terrafina solo tienes flecha y fuego», «Consigues haz y muro en la cueva jugando») y 28/12 («en dos salas dedicadas. Cuando llegas al xiganton tienes los
	# 3 glifos»): la cueva arranca con fuego y flecha. Lo demás sale de una pieza `glifo=…` de su nivel (el global.glifo.* lo guarda para los niveles de después):
	#   · haz: Cueva_Terrafina, el tintero de «La vena recta» (haz_tintero), paso obligado.
	#   · muro: Cueva_Terrafina, cofre legendario de «Las raíces de dos» (cofre_m1), paso obligado antes del Xigantón, que reacciona al muro. De 2 glifos: allí hay 2 huecos.
	#   · rebote: Bosque 01, cofre legendario de la laxe del laberinto (Bosque01Prototipo01, cats10_cofre).
	#   · buscar: Bosque 02, cofre legendario del claro de la entrada (BosqueProto02, b2_cofre_buscar).
	#   · suelo: Bosque 03, cofre legendario del claro de la entrada (PuestoLeonardo, b3_cofre_suelo).
	"Cueva_Terrafina": {"sellos": ["fuego"], "glifos": ["flecha"]},
	# Haz y muro van además aquí para que quien abra el nivel suelto (o traiga una partida de antes) pueda resolver los puzles del bosque, que los piden.
	# Pulso se aprende en la campana de la Fraga. El guardado migra los libros anteriores.
	"Bosque01Prototipo01": {"glifos": ["haz", "muro"]},
	"MonteSumicio": {"paginas": 4},
	# 22/12/2026 (Pablo: «que el agua se obtenga en Monte Sumicio después del Canouro»): el sello lo da Marimanta (global.sello.agua). Aquí va además para que Gondemunde, que está hecho
	# para agua desde la entrada, no se pueda pisar nunca sin ella (nivel abierto suelto, partida de prueba).
	"Ruinas_01": {"sellos": ["agua"]},
}


## 17/12/2026 (Pablo, kit del Bosque 01: «empezar en la cueva con 2 huecos»): niveles de prueba que NO están en la ruta pero se juegan con el kit de un nivel de ella
## (`Lanzador3D.progresion_de`). Solo el kit: lo demás de la ruta (salidas, teclas de prueba) no cambia. La cueva prototipo del 16/12 hace de Cueva de Terra Fina.
## 21/12: Ruinas 01 ya está en RUTA_DEMO y no necesita entrada aquí.
## 24/12: el Bosque 03 y la cueva del Canouro viejos (fuera de la ruta, con sus pruebas) siguen con el kit de los que los sustituyen.
const KIT_COMO_RUTA: Dictionary = {"CuevaTerrafinaPrototipo01": "Cueva_Terrafina", "BosqueCabana": "PuestoLeonardo", "PtCanouroJefe": "CuevaCanouro"}


## 22/12/2026: subniveles que cuelgan de un nivel de la ruta (se entra y se sale por él). Son de la ruta (mismos hechizos, sin teclas de prueba) sin ser un tramo de `RUTA_DEMO`.
const SUBNIVELES: Dictionary = {"GondCasas": "Ruinas_01", "GondPrision": "Ruinas_01", "GondTorre": "Ruinas_01", "GondLadera": "Ruinas_01", "GondTerrazas": "Ruinas_01"}


## ¿Es un nivel de la ruta de la demo?
static func en_ruta(nivel: String) -> bool:
	nivel = String(SUBNIVELES.get(nivel, nivel))
	if nivel == "":
		return false
	for t in RUTA_DEMO:
		if String(t[0]) == nivel or String(t[2]).get_slice(SEPARADOR, 0) == nivel:
			return true
	return false


## Los sellos y glifos con los que arranca `nivel` de la ruta: lo suyo y lo de todos los anteriores ({"sellos": [], "glifos": [], "paginas": n}). Vacío si no es de la ruta.
## `paginas` = 0 si ningún nivel hasta él las fija (valen las del kit «demo»).
static func hechizos_ruta(nivel: String) -> Dictionary:
	if not en_ruta(nivel):
		return {}
	nivel = String(SUBNIVELES.get(nivel, nivel))
	var orden: Array = [String(RUTA_DEMO[0][0])]
	for t in RUTA_DEMO:
		orden.append(String(t[2]).get_slice(SEPARADOR, 0))
	var sellos: Array = []
	var glifos: Array = []
	var paginas: int = 0
	for n in orden:
		var h: Dictionary = HECHIZOS_RUTA.get(n, {})
		paginas = int(h.get("paginas", paginas))
		for s in h.get("sellos", []):
			if not sellos.has(s):
				sellos.append(s)
		for g in h.get("glifos", []):
			if not glifos.has(g):
				glifos.append(g)
		if n == nivel:
			break
	return {"sellos": sellos, "glifos": glifos, "paginas": paginas}
const T_FUNDIDO: float = 0.35
const CAPA_FUNDIDO: int = 100
const NOMBRE_FUNDIDO: String = "FundidoNiveles"
const ESPERA_MAX_MS: int = 30000            ## ms de pared como tope esperando a la escena nueva (el velo de precalentado dura unos segundos)
const FOTOGRAMAS_ASENTAR: int = 2
const LARGO_MAX_MIRADA: int = 12            ## casillas que se miran en cada dirección para saber hacia dónde es «dentro»
const SEPARADOR: String = ":"
const TXT_SIN_NIVEL: String = "Este camino todavía no lleva a ningún sitio"

## 22/12/2026: LOS NOMBRES QUE VE QUIEN JUEGA. El identificador del nivel («Bosque01Prototipo01», «PtCanouroJefe») es la clave del guardado y de las escenas y no se toca; esta tabla es solo
## el texto de «Cargar» en el menú principal y de la tarjeta «Nivel dejado atrás». Uno por cada nivel de `RUTA_DEMO`; el resto cae en su identificador con los «_» cambiados por espacios.
## Los nombres siguen docs/RUTA_DEMO.md; Pablo los puede cambiar aquí sin tocar nada más.
const NOMBRES_VISIBLES: Dictionary = {
	"Cueva_Terrafina": "Cueva de Terra Fina",
	"Bosque01Prototipo01": "Bosque 01",
	"BosqueProto02": "Bosque 02",
	"MonteSumicio": "Monte Sumicio",
	"PuestoLeonardo": "Bosque 03",
	"CuevaCanouro": "Cueva del Canouro",
	"BosqueCabana": "Bosque 03 (mapa viejo)",
	"PtCanouroJefe": "Cueva del Canouro",
	"Ruinas_01": "Ruinas de Gondemunde",
	"GondCasas": "Casas de Gondemunde",               # los tres subniveles (`SUBNIVELES`), con el nombre que llevan en el mapa (Cartografia.NOMBRES)
	"GondPrision": "Prisión Moura",
	"GondTorre": "Torre de Hedra",
	"GondLadera": "La ladera",
	"GondTerrazas": "Las terrazas secas",
	"TransitoPantano": "Camino al pantano",
}


## El nombre de `nivel` para el jugador (tabla de arriba; si no está, el identificador con espacios). "" si no hay nivel.
static func nombre_visible(nivel: String) -> String:
	return String(NOMBRES_VISIBLES.get(nivel, nivel.replace("_", " ")))


## Niveles dados de alta en tiempo de ejecución (`registrar`): para las pruebas y las capturas, que enseñan el viaje con una escena que hace de otra.
static var registro_extra: Dictionary = {}

## La entrada a la que va el viaje en curso (la escena nueva la lee al montarse).
static var entrada_pendiente: String = ""
static var vida_pendiente: float = -1.0
static var en_curso: bool = false
static var viajes: Array = []                ## {de, a, entrada}: lo que se ha viajado (las pruebas)
static var ultimo_aviso: String = ""


## El nombre de nivel de lo que se escribe en `escena=`: un nivel de la tabla tal cual, o el nombre de una escena de la tabla (`PruebaCueva` → `Cueva`). Si no casa con nada, tal cual.
static func nivel_de(escena_o_nivel: String) -> String:
	if ESCENAS.has(escena_o_nivel) or registro_extra.has(escena_o_nivel):
		return escena_o_nivel
	for tabla in [registro_extra, ESCENAS]:
		for k in (tabla as Dictionary):
			if String((tabla as Dictionary)[k]).get_file().get_basename() == escena_o_nivel:
				return String(k)
	return escena_o_nivel


## La escena de un nivel (la tabla `ESCENAS`, o lo registrado en `registro_extra`); "" si no tiene fila.
static func escena_de(nivel: String) -> String:
	return String(registro_extra.get(nivel, ESCENAS.get(nivel, "")))


## Da de alta (o cambia) la escena de un nivel solo durante esta ejecución. `""` la quita.
static func registrar(nivel: String, escena: String) -> void:
	if escena == "":
		registro_extra.erase(nivel)
	else:
		registro_extra[nivel] = escena


## ¿Hay una escena para este nivel? (tiene fila y el archivo existe).
static func existe(nivel: String) -> bool:
	var ruta: String = escena_de(nivel)
	return ruta != "" and ResourceLoader.exists(ruta)


## `<Nivel>:<entrada>` → [nivel, entrada]. Vacío si no tiene esa forma.
static func partir(destino: String) -> PackedStringArray:
	var p: PackedStringArray = destino.split(SEPARADOR)
	if p.size() != 2 or p[0] == "" or p[1] == "":
		return PackedStringArray()
	return p


## El alfa del fundido ahora mismo (-1 = no hay fundido). Para las pruebas y las capturas.
static func alfa_fundido(arbol: SceneTree) -> float:
	var capa: Node = arbol.root.get_node_or_null(NOMBRE_FUNDIDO)
	if capa == null:
		return -1.0
	var r: ColorRect = capa.get_node_or_null("negro") as ColorRect
	return r.color.a if r != null else -1.0


## Empieza el viaje a `destino` («Nivel:entrada») desde la escena `mundo` (la raíz del nivel). Devuelve false, sin hacer nada, si ya hay un viaje en curso, si
## `destino` está mal escrito o si ese nivel no existe todavía (avisa por consola). El viaje sigue solo (fundido, cargar, colocar, fundido).
static func ir_a(mundo: Node, destino: String) -> bool:
	if en_curso or entrando or mundo == null or not mundo.is_inside_tree():      # 26/12 (Fase 6): `entrando`: tampoco mientras se cambia de escena por «Reiniciar» o «Salir al menú»
		return false
	var p: PackedStringArray = partir(destino)
	if p.is_empty():
		_avisar("destino «%s» mal escrito: se escribe <Nivel>:<entrada>" % destino)
		return false
	var origen: String = String(mundo.get("nivel")) if mundo.get("nivel") != null else ""
	var estado: Estado = Estado.i()
	if origen == "Cueva" and destino == "Bosque_02:boca_cueva":
		if estado.bosque_retorno_cueva == "Bosque_01_v01" and existe("Bosque_01_v01"):
			p[0] = "Bosque_01_v01"
	if not existe(p[0]):
		_avisar("el nivel «%s» todavía no existe (hay: %s; escena %s)" % [p[0], ", ".join(ESCENAS.keys()), escena_de(p[0]) if escena_de(p[0]) != "" else "sin fila en Niveles.ESCENAS"])
		return false
	if not _escena_leible(p[0]):
		return false
	# Antes del autoguardado del viaje: una partida cargada dentro conserva la boca de origen.
	if p[0] == "Cueva":
		estado.bosque_retorno_cueva = origen if p[1] == "desde_bosque" and origen in ["Bosque_01_v01", "Bosque_02"] else ""
	elif origen == "Cueva":
		estado.bosque_retorno_cueva = ""
	en_curso = true
	_viaje(mundo, p[0], p[1])
	return true


static func _avisar(texto: String) -> void:
	ultimo_aviso = texto
	push_warning("Niveles: " + texto)


## El viaje entero (corre solo: no se espera).
static func _viaje(mundo: Node, nivel: String, entrada: String) -> void:
	var arbol: SceneTree = mundo.get_tree()
	var origen: String = String(mundo.get("nivel")) if mundo.get("nivel") != null else ""
	PlayLog.event("transicion", {"de": origen, "a": nivel, "entrada": entrada})
	viajes.append({"de": origen, "a": nivel, "entrada": entrada})
	Engine.time_scale = 1.0
	var jug: Node = _jugador(arbol)
	if jug != null:
		vida_pendiente = float(jug.get("vida"))
		jug.call("bloquear", true)
	var negro: ColorRect = _velo(arbol)
	# Tercera tanda (2/11): ANTES del fundido de salida, el autoguardado (ranura «auto», apuntando a la entrada del nivel nuevo) y el resumen del nivel que se deja (A2, A4).
	Partida.autoguardar(arbol, "nivel", {"mapa_actual": nivel, "entrada": entrada, "punto": Partida.PUNTO_VIAJE})
	# 22/12: entre un nivel y sus subniveles (entrar en una casa y salir) no se cierra el nivel: las cifras se suman y el resumen sale al dejar el sitio entero.
	if String(SUBNIVELES.get(origen, origen)) != String(SUBNIVELES.get(nivel, nivel)):
		ResumenNivel.mostrar(arbol, origen, Estadisticas.cerrar_nivel())
	await _fundir(negro, 1.0)
	_t_negro = Time.get_ticks_msec()
	entrada_pendiente = entrada
	_por_precargar.clear()                         # lo que pedían las salidas del nivel que se deja y no dio tiempo a leer
	_vecinas = {escena_de(nivel): true}            # las del nivel nuevo las apuntan sus salidas al montarse
	PlayLog.viaje_en_curso = true
	var padre: Node = mundo.get_parent()
	padre.remove_child(mundo)
	mundo.queue_free()
	await arbol.process_frame
	await arbol.process_frame
	_marca_viaje("quitar el nivel viejo")
	var leida: PackedScene = await _escena_cargada(arbol, escena_de(nivel))
	if leida == null:
		# 22/12/2026: `ir_a` ya comprobó que se podía leer, así que esto es raro (el archivo cambió a mitad del viaje). El nivel viejo ya no está: al menú, con aviso, en vez de un negro sin fin.
		_avisar("no se pudo leer la escena de «%s»: se vuelve al menú principal" % nivel)
		en_curso = false
		PlayLog.viaje_en_curso = false
		entrada_pendiente = ""
		vida_pendiente = -1.0
		negro.get_parent().queue_free()
		arbol.change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
		return
	var nueva: Node = leida.instantiate()
	_marca_viaje("leer e instanciar")
	padre.add_child(nueva)
	_marca_viaje("add_child (_ready)")
	if padre == arbol.root:
		arbol.current_scene = nueva
	await _llegar(arbol, nueva, negro)
	en_curso = false


## 22/12: suelta las escenas precargadas a las que ya no se puede ir desde aquí. Antes se guardaba para siempre cada nivel pisado, con todos sus modelos y texturas.
static func _soltar_lejanas() -> void:
	for ruta: String in _precargadas.keys():
		if not _vecinas.has(ruta):
			_precargadas.erase(ruta)


## 13/11 (playtest de Pablo: ~11 s en negro al volver de Monte Sumicio a Bosque 02, unos 5 s de leer la escena del disco). Cada salida pide al
## montarse su nivel de destino en segundo plano (`precargar`); al viajar se recoge ya leído. Lo precargado se guarda en `_precargadas` para no soltarlo.
static var _precargadas: Dictionary = {}           ## ruta -> PackedScene (solo el nivel en curso y los de sus salidas: `_soltar_lejanas`)
static var _vecinas: Dictionary = {}               ## rutas del nivel en curso y de las que han pedido sus salidas
static var _t_negro: int = 0                       ## cuándo quedó la pantalla en negro (MS_MEDIR_MONTAJE)
static var _t_marca: int = 0


static func _marca_viaje(que: String) -> void:
	if OS.get_environment("MS_MEDIR_MONTAJE") != "1":
		return
	var ahora: int = Time.get_ticks_msec()
	print("[viaje]   %s: %d ms" % [que, ahora - maxi(_t_marca, _t_negro)])
	_t_marca = ahora


## 29/11: la lectura en segundo plano ya NO empieza al pedirla. Pedida desde el `_ready` de cada salida (con el nivel a medio montar) y con subhilos, dejaba el juego
## COLGADO al acabar el montaje: el hilo principal seguía leyendo modelos y scripts mientras los hilos de carga leían Monte Sumicio (medido en BosqueProto02: 3 de 3
## pasadas colgadas con la precarga, 0 de 3 sin ella). Ahora se apunta en `_por_precargar` y `_precarga_diferida` la lee cuando el nivel ya se puede jugar
## (`_lista`) y han pasado `ESPERA_PRECARGA_S`, de una en una y sin subhilos. `mundo` es la raíz del nivel que la pide (sin él, la escena en curso).
const ESPERA_PRECARGA_S: float = 1.5
const TOPE_PRECARGA_MS: int = 60000                ## si el nivel no llega a estar listo en este tiempo, no se precarga (al viajar se lee en el momento)
static var _por_precargar: Array = []              ## rutas pedidas y aún sin leer
static var _precarga_en_marcha: bool = false
static var _mundo_precarga: Node = null


static func precargar(nivel: String, mundo: Node = null) -> void:
	var ruta: String = escena_de(nivel)
	if ruta != "":
		_vecinas[ruta] = true
	if ruta == "" or _precargadas.has(ruta) or _por_precargar.has(ruta) or not ResourceLoader.exists(ruta):
		return
	if ResourceLoader.load_threaded_get_status(ruta) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return                                     # ya se está leyendo o ya está leída
	_por_precargar.append(ruta)
	if mundo != null:
		_mundo_precarga = mundo
	if not _precarga_en_marcha:
		_precarga_diferida()


## Lee lo apuntado en `_por_precargar` cuando el nivel ya está montado y en calma (corre sola: no se espera).
static func _precarga_diferida() -> void:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		_por_precargar.clear()
		return
	_precarga_en_marcha = true
	while not _por_precargar.is_empty():
		var t0: int = Time.get_ticks_msec()
		while not _en_calma(arbol) and Time.get_ticks_msec() - t0 < TOPE_PRECARGA_MS:
			await arbol.process_frame
		if not _en_calma(arbol):
			_por_precargar.clear()
			break
		await arbol.create_timer(ESPERA_PRECARGA_S).timeout
		if not _en_calma(arbol) or _por_precargar.is_empty():
			continue                               # ha empezado un viaje mientras tanto: se vuelve a esperar al nivel nuevo
		var ruta: String = _por_precargar.pop_front()
		if _precargadas.has(ruta) or ResourceLoader.load_threaded_get_status(ruta) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			continue
		ResourceLoader.load_threaded_request(ruta, "PackedScene", false)
		while ResourceLoader.load_threaded_get_status(ruta) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await arbol.process_frame
		var fin: int = ResourceLoader.load_threaded_get_status(ruta)
		if fin == ResourceLoader.THREAD_LOAD_LOADED:      # se recoge siempre: lo leído y sin recoger se queda en memoria hasta cerrar
			var leida: PackedScene = ResourceLoader.load_threaded_get(ruta) as PackedScene
			if _vecinas.has(ruta) and leida != null:
				_precargadas[ruta] = leida
		elif fin == ResourceLoader.THREAD_LOAD_FAILED:
			# 22/12/2026: una lectura fallida se quedaba dentro de ResourceLoader sin recoger y, mientras tanto, `load()` de esa ruta también devolvía null. Se suelta; al viajar se vuelve a intentar.
			ResourceLoader.load_threaded_get(ruta)
			push_warning("Niveles: la precarga de %s falló; se volverá a leer al viajar" % ruta)
	_precarga_en_marcha = false


## ¿Se puede leer en segundo plano sin estorbar? Sin viaje en curso y con el nivel ya jugable.
static func _en_calma(arbol: SceneTree) -> bool:
	if en_curso:
		return false
	var mundo: Node = _mundo_precarga if is_instance_valid(_mundo_precarga) and _mundo_precarga.is_inside_tree() else arbol.current_scene
	return mundo != null and _lista(arbol, mundo)


## La escena del nivel: la precargada si está, la que se está leyendo en segundo plano (esperando sin bloquear el fundido) o, si no, leída ahora.
static func _escena_cargada(arbol: SceneTree, ruta: String) -> PackedScene:
	if _precargadas.has(ruta):
		return _precargadas[ruta]
	var estado: int = ResourceLoader.load_threaded_get_status(ruta)
	while estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await arbol.process_frame
		estado = ResourceLoader.load_threaded_get_status(ruta)
	if _precargadas.has(ruta):                       # la ha recogido `_precarga_diferida` mientras se esperaba
		return _precargadas[ruta]
	var ps: PackedScene = ResourceLoader.load_threaded_get(ruta) as PackedScene if estado == ResourceLoader.THREAD_LOAD_LOADED else null
	if estado == ResourceLoader.THREAD_LOAD_FAILED:
		ResourceLoader.load_threaded_get(ruta)           # 22/12/2026: soltar la tarea fallida; si no, `load()` devuelve null mientras siga ahí
	if ps == null:
		ps = load(ruta) as PackedScene                   # el reintento
	if ps != null:                                       # 22/12/2026: nunca se guarda un null (el viaje llamaba a null.instantiate() con el nivel viejo ya liberado)
		_precargadas[ruta] = ps
	return ps


## 22/12/2026: ¿se puede leer la escena de `nivel`? Se mira ANTES de empezar el viaje (con el nivel viejo aún en pie). Si una precarga se quedó fallida se suelta y se reintenta con `load()`;
## si tampoco así, avisa y el viaje no empieza. Lo ya precargado vale tal cual.
static func _escena_leible(nivel: String) -> bool:
	var ruta: String = escena_de(nivel)
	if _precargadas.has(ruta):
		return true
	if ResourceLoader.load_threaded_get_status(ruta) != ResourceLoader.THREAD_LOAD_FAILED:
		return true
	ResourceLoader.load_threaded_get(ruta)
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null:
		_avisar("no se pudo leer la escena del nivel «%s» (%s)" % [nivel, ruta])
		return false
	_precargadas[ruta] = ps
	return true


## 29/11: ENTRAR A UN NIVEL DESDE EL MENÚ con el mismo fundido que los viajes. Antes el menú cambiaba de escena a pelo: su último fotograma se quedaba congelado los 10-15 s
## del montaje y luego saltaba el velo de «Preparando efectos…». Ahora: fundido a negro con «Cargando…», se cambia de escena, se espera a que el nivel sea jugable
## (`_lista`: jugadora, velo de precalentado levantado y puzles montados) y se levanta el negro. No coloca a la jugadora (eso lo hace el nivel o la partida cargada).
static var entrando: bool = false

## 22/12/2026: la usan también «Reiniciar nivel», «Salir al menú» y cargar en una raposa, que cambiaban de escena a pelo y dejaban la imagen congelada sin cartel.
##   `congelar`: antes del fundido, la escena vieja se queda quieta (sin proceso) y su jugadora bloqueada: no se mueve, ni envejece, mientras dura el fundido. Hace falta cuando quien llama
##   ya ha cambiado el estado de la partida (la raposa llama a `Partida.nueva()` antes de cargar: sin esto el nivel viejo seguiría vivo unas décimas con las flags vacías).
##   `con_jugadora`: false para escenas sin jugadora (el menú principal): la espera a «nivel jugable» se cambia por «la escena ya es otra», o se quedaría 30 s en negro.
## Quien llama con el árbol en pausa debe despausarlo antes (el fundido va por el árbol).
static func entrar(arbol: SceneTree, ruta: String, congelar: bool = false, con_jugadora: bool = true) -> void:
	if entrando or en_curso or arbol == null:
		return
	entrando = true
	var negro: ColorRect = _velo(arbol)
	if congelar:
		Engine.time_scale = 1.0                    # como en `_viaje`: quien lo devolvería a 1 (parada de golpe, tiempo bruja) está en la escena que se congela, y el fundido iría a cámara lenta
		var jug: Node = _jugador(arbol)
		if jug != null:
			jug.call("bloquear", true)
		if arbol.current_scene != null:
			arbol.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	await _fundir(negro, 1.0)
	await arbol.process_frame                      # que el negro con su rótulo llegue a pantalla antes de bloquear con la carga
	_t_negro = Time.get_ticks_msec()
	var vieja: Node = arbol.current_scene
	_vecinas = {ruta: true}
	if arbol.change_scene_to_file(ruta) != OK:
		# 22/12/2026: la escena no se puede leer. Sin esto se quedaba 30 s en negro y volvía a una escena congelada: al menú principal, con aviso y sin la carga pendiente.
		_avisar("no se pudo leer %s: se vuelve al menú principal" % ruta)
		Partida.continuar = false
		Partida.ranura_a_cargar = -1
		con_jugadora = false
		arbol.change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MAX_MS and (arbol.current_scene == null or arbol.current_scene == vieja or (con_jugadora and not _lista(arbol, arbol.current_scene))):
		await arbol.process_frame
	_preparar_choques()
	for _i in range(FOTOGRAMAS_ASENTAR):
		await arbol.process_frame
	var revision := arbol.root.get_node_or_null("RevisionFraga")
	if revision != null and con_jugadora:
		revision.call("colocar_si_procede",arbol.current_scene)
	if OS.get_environment("MS_MEDIR_MONTAJE") == "1":
		print("[entrar] %s: %d ms en negro" % [ruta.get_file(), Time.get_ticks_msec() - _t_negro])
	_soltar_lejanas()
	await _fundir(negro, 0.0)
	negro.get_parent().queue_free()
	entrando = false


## La escena nueva ya está en el árbol: espera a que esté lista, pone a la jugadora en su entrada y levanta el fundido.
static func _llegar(arbol: SceneTree, nueva: Node, negro: ColorRect) -> void:
	var t0: int = Time.get_ticks_msec()
	var medir: bool = OS.get_environment("MS_MEDIR_MONTAJE") == "1"
	while Time.get_ticks_msec() - t0 < ESPERA_MAX_MS and not _lista(arbol, nueva):
		var t_f: int = Time.get_ticks_msec()
		await arbol.process_frame
		if medir and Time.get_ticks_msec() - t_f > 250:
			print("[viaje]     fotograma de %d ms: guiones %d, física %d" % [Time.get_ticks_msec() - t_f,
				roundi(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0), roundi(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)])
	_marca_viaje("esperar a que esté lista")
	_preparar_choques()
	var e: Node = _entrada(arbol, entrada_pendiente)
	if e != null and _jugador(arbol) != null:
		colocar(nueva, e)
	else:
		_avisar("el nivel nuevo no tiene la entrada «%s»: la jugadora se queda donde nace" % entrada_pendiente)
	entrada_pendiente = ""
	var jug: Node = _jugador(arbol)
	if jug != null and vida_pendiente > 0.0:
		jug.set("vida", minf(vida_pendiente, Estado.i().vida_max))
		jug.emit_signal("vida_cambiada", float(jug.get("vida")), Estado.i().vida_max)
	vida_pendiente = -1.0
	var zonas: Node = nueva.get_node_or_null("Zonas3D")
	if zonas != null and zonas.has_method("forzar"):
		zonas.call("forzar")
	for _i in range(FOTOGRAMAS_ASENTAR):
		await arbol.process_frame
	_soltar_lejanas()
	_marca_viaje("colocar y asentar")
	if OS.get_environment("MS_MEDIR_MONTAJE") == "1":      # 13/11: cuánto dura el negro del viaje (para medir los montajes)
		print("[viaje] %s: %d ms en negro" % [nueva.scene_file_path.get_file(), Time.get_ticks_msec() - _t_negro])
	await _fundir(negro, 0.0)
	negro.get_parent().queue_free()


## 22/12/2026: la tabla de choques de los hechizos (FormasHechizo), con la pantalla aún en negro. Los niveles con velo la hacen detrás de él; los que no lo llevan (Monte
## Sumicio, Ruinas 01) la dejaban para el primer hechizo que tocaba una pared, y el juego se paraba. Si ya está hecha no cuesta nada.
static func _preparar_choques() -> void:
	FormasHechizo.precalentar()
	_marca_viaje("tabla de choques de hechizos")


## ¿Está montado lo que hace falta para colocar a la jugadora? Jugadora y lanzador, velo de precalentado levantado y todos los Puzle3D de la escena con sus piezas.
static func _lista(arbol: SceneTree, nueva: Node) -> bool:
	if not is_instance_valid(nueva) or _jugador(arbol) == null or nueva.get("_velo") != null:
		return false
	for pz in nueva.find_children("*", "Puzle3D", true, false):
		if not bool((pz as Object).get("listo")):
			return false
	# 22/12/2026: y el acabado de bosque montado. En los niveles sin velo propio (Monte Sumicio) el negro se levantaba antes: el bosque cambiaba de aspecto delante de
	# la jugadora y el montaje daba un tirón ya en juego.
	var acabado: Object = nueva.get("_acabado_bosque") as Object
	return acabado == null or bool(acabado.get("hecho"))


static func _jugador(arbol: SceneTree) -> Node:
	var lanz: Node = arbol.get_first_node_in_group("spellcaster")
	return lanz.get("jugador") as Node if lanz != null and lanz.get("jugador") != null else null


## La entrada con ese nombre (EntradaNivel3D, grupo `entrada_nivel`) o null.
static func _entrada(arbol: SceneTree, nombre: String) -> Node:
	for n in arbol.get_nodes_in_group("entrada_nivel"):
		if is_instance_valid(n) and String(n.get("nombre")) == nombre:
			return n
	return null


## Pone a la jugadora en la casilla de la entrada, mirando hacia dentro. También es su punto de reaparición.
static func colocar(mundo: Node, e: Node) -> void:
	var arbol: SceneTree = mundo.get_tree()
	var c: Vector2i = e.get("celda")
	var jug: Node = _jugador(arbol)
	if jug == null:
		return
	if mundo.has_method("ir_a"):
		mundo.call("ir_a", c)                 # cámara y hierba al sitio
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = jug.get("pj") as Node3D
	if pj != null:
		pj.position = p
	(jug as Node3D).position = p
	jug.set("puntos_inicio", p)
	var dir: Vector3 = e.call("direccion_mirada")
	jug.call("mirar_hacia", dir)
	if pj != null and pj.has_method("mirar"):
		pj.call("mirar", dir, 1.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Fundido
# ---------------------------------------------------------------------------------------------------------------------

## El rectángulo negro, en una capa de la raíz (sobrevive al cambio de escena). Si ya había uno, ese.
static func _velo(arbol: SceneTree) -> ColorRect:
	var capa: Node = arbol.root.get_node_or_null(NOMBRE_FUNDIDO)
	if capa != null:
		return capa.get_node("negro") as ColorRect
	var cl := CanvasLayer.new()
	cl.name = NOMBRE_FUNDIDO
	cl.layer = CAPA_FUNDIDO
	var r := ColorRect.new()
	r.name = "negro"
	r.color = Color(0.0, 0.0, 0.0, 0.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(r)
	# «Cargando…» sobre el negro: aparece con el fundido (hereda su alfa), así no parece que el juego se haya colgado.
	var rotulo := Label.new()
	rotulo.text = "Cargando…"
	rotulo.add_theme_font_size_override("font_size", 26)
	rotulo.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	rotulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rotulo.offset_left = -220.0
	rotulo.offset_top = -70.0
	rotulo.offset_right = -40.0
	rotulo.offset_bottom = -30.0
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo.name = "Label"
	rotulo.modulate.a = 0.0
	r.add_child(rotulo)
	arbol.root.add_child(cl)
	return r


## Lleva el alfa del negro a `alfa` en `T_FUNDIDO` s. Espera a que acabe.
static func _fundir(negro: ColorRect, alfa: float) -> void:
	var tw: Tween = negro.create_tween()
	tw.tween_property(negro, "color:a", alfa, T_FUNDIDO)
	var rotulo: Node = negro.get_node_or_null("Label")
	if rotulo != null:
		tw.parallel().tween_property(rotulo, "modulate:a", alfa, T_FUNDIDO)
	await tw.finished

## Orden de primera visita, sin duplicar ni perder el destino final.
static func niveles_validacion() -> Array:
	var ids: Array = []
	for tramo in RUTA_DEMO:
		for id in [String(tramo[0]), String(tramo[2]).get_slice(SEPARADOR, 0)]:
			if not ids.has(id):
				ids.append(id)
	for id in SUBNIVELES:
		if not ids.has(id):
			ids.append(id)
	return ids


static func escenas_validacion() -> PackedStringArray:
	var rutas := PackedStringArray()
	for id in niveles_validacion():
		var archivo: String = escena_de(id) if existe(id) else ""
		print("Ruta: %s -> %s" % [id, archivo])
		rutas.append(archivo if archivo != "" else "res://FALTA_" + String(id))
	return rutas
