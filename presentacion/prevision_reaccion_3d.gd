class_name PrevisionReaccion3D
extends Node3D

## A3 · PREVISUALIZAR LA REACCIÓN EN EL INDICADOR (docs/PROPUESTA_COMBATE.md §1.2 y §7; 28/10). Dueño: Juego.
##
## Pinta, mientras se apunta (libro o lanzamiento rápido), lo que `PrevisionHechizo.prever_rapido` dice que pasaría al soltar. NO decide nada: solo dibuja la lista que le pasa
## `Lanzador3D._pintar_previsualizacion` cada fotograma (`mostrar`). Tres familias, cada una con su forma para que no se confundan con las cajas del hechizo (A1, color del elemento):
##   · ENEMIGO  un rótulo sobre la cabeza con la reacción principal y su multiplicador («Congela ×1,5», «Prende ×0,75»), una segunda línea si hay otra reacción que importa, y un anillo
##              en el suelo del color de la reacción. Si lo empuja (A4, 28/10): una FLECHA en el suelo hasta su destino y allí su silueta translúcida (el fantasma); si acaba en el
##              agua honda, la flecha y el fantasma son azules y encima dice «Se hunde».
##   · SUELO    un cuadro plano del color de la reacción en cada casilla que cambia, y un rótulo pequeño por reacción (en la primera casilla de ese grupo).
##   · PIEZA    un anillo alrededor de la pieza y un rótulo encima («Enciende», «Rompe»…). Un bloque que se mueve lleva disco en su destino; la lava, un cuadro en cada casilla que enfría.
## Un hechizo que no reacciona con nada no pinta nada. Los nodos se reutilizan entre fotogramas (pozas por tipo): no se crea nada mientras la lista no crezca.

## reacción -> [texto, color]. Las tres familias comparten nombres («moja», «prende»…) con el mismo color, para que se lea igual en un enemigo y en el suelo.
const ESTILO: Dictionary = {
	"bloquea": ["Bloquea", Color(0.72, 0.72, 0.76)],
	"tine": ["Lo absorbe", Color(0.85, 0.75, 1.0)],          # E1: el limo sin teñir se tiñe del elemento (no le hace daño)
	"crece": ["¡Crece!", Color(1.0, 0.3, 0.25)],              # E1: el limo recibe su elemento: pasa a grande
	"cura": ["Lo cura", Color(0.45, 1.0, 0.5)],               # E1: el limo grande recibe su elemento
	"divide": ["Se divide", Color(1.0, 0.55, 0.2)],            # D3: el fuego parte al limo teñido de otro elemento en dos
	"bloque": ["¡Bloque!", Color(0.55, 0.95, 1.0)],           # D3: el hielo vuelve al limo un bloque empujable
	"muere": ["Muere", Color(1.0, 0.4, 0.15)],                # D3: el fuego sobre un limo pequeño (ya no puede partirse)
	"hunde": ["¡Hunde!", Color(0.35, 0.6, 1.0)],
	"piedra": ["Piedra", Color(0.72, 0.72, 0.76)],            # E3: el gólem de pie y armado no recibe daño
	"inmune": ["Ni se inmuta", Color(0.72, 0.72, 0.76)],      # E3: el viento no mueve al gólem (sin hielo)
	"nucleo": ["Núcleo", Color(1.0, 0.62, 0.22)],             # E3: el núcleo expuesto (o tumbado) recibe ×1,5
	"resbala": ["Resbala", Color(0.55, 0.95, 1.0)],           # E3: el viento sobre hielo lo hace deslizarse
	"lava": ["¡Lava!", Color(1.0, 0.4, 0.15)],                # E3: acaba en la lava
	"electrocuta": ["Electrocuta", Color(1.0, 0.92, 0.3)],
	"rompe_x2": ["Rompe ×2", Color(0.7, 0.92, 1.0)],          # B1 (6/11): congelado + tierra/viento/rayo; el hielo (celeste)
	"llamarada": ["¡Llamarada!", Color(1.0, 0.45, 0.15)],     # B2: viento sobre quien arde, contagia al vecino (rojo-naranja)
	"ciega": ["Ciega", Color(0.82, 0.86, 0.92)],              # B2: agua sobre quien arde, el vapor lo ciega
	"congela": ["Congela", Color(0.55, 0.95, 1.0)],
	"prende": ["Prende", Color(1.0, 0.55, 0.2)],
	"moja": ["Moja", Color(0.35, 0.65, 1.0)],
	"seca": ["Seca", Color(0.95, 0.82, 0.55)],
	"apaga": ["Apaga", Color(0.8, 0.85, 0.9)],
	"aturde": ["Aturde", Color(1.0, 0.95, 0.6)],
	"empuja": ["Empuja", Color(0.95, 0.95, 0.95)],
	"ralentiza": ["Ralentiza", Color(0.75, 0.6, 1.0)],
	"golpe": ["Golpe", Color(0.95, 0.95, 0.95)],
	"hiela": ["Hiela", Color(0.55, 0.95, 1.0)],
	"evapora": ["Evapora", Color(0.92, 0.92, 0.95)],
	"arde": ["Arde", Color(1.0, 0.4, 0.15)],
	"brota": ["Brota", Color(0.5, 0.95, 0.4)],
	"abanica": ["Aviva", Color(1.0, 0.7, 0.35)],
	"enciende": ["Enciende", Color(1.0, 0.6, 0.2)],
	"aviva": ["Aviva", Color(1.0, 0.7, 0.35)],
	"activa": ["Activa", Color(1.0, 0.85, 0.35)],
	"mueve": ["Mueve", Color(0.95, 0.95, 0.95)],
	"agrieta": ["Agrieta", Color(0.85, 0.7, 0.5)],
	"rompe": ["Rompe", Color(0.9, 0.6, 0.4)],
	"limpia": ["Limpia", Color(0.8, 0.95, 0.88)],              # B3: el viento quita lo electrificado o lo quemado del suelo
	"escombro": ["Escombro", Color(0.78, 0.53, 0.35)],
	"barro": ["Barro", Color("d39962")],
	"endurece": ["Endurece", Color("f5ba88")],
	"incandescente": ["Ascuas", Color("ff8142")],
	"enfria": ["Enfría", Color("a5d9ef")],
	"condensa": ["Condensa", Color("54cdf0")],
	"ventisca": ["Ventisca", Color("b1edff")],
	"zarzas": ["Zarzas", Color("91d75c")],
	"vapor": ["Vapor", Color(0.92, 0.92, 0.95)],               # B3: el agua sobre lo quemado (o el calor sobre lo mojado) suelta una nube
	"germina": ["Germina", Color(0.45, 0.78, 0.35)],           # R1: la naturaleza sobre tierra o arena mojada la convierte en hierba
	"costra": ["Costra", Color(0.55, 0.38, 0.30)],             # R1: la magma sobre agua o casilla mojada deja una costra (escombro) y vapor
	# R2 (6/11): lo que devuelve `Reactivo3D.reaccion_a` con los papeles nuevos (congelable, conduce, naturaleza, magma, escarcha).
	"derrite": ["Derrite", Color(0.6, 0.85, 1.0)],
	"enreda": ["Enreda", Color(0.45, 0.78, 0.35)],
	"enraiza": ["¡Enraizado!", Color(0.45, 0.7, 0.25)],      # R3: la naturaleza sujeta al enemigo con raíces
	"libera": ["Libera", Color(1.0, 0.6, 0.3)],
	"escarcha": ["Escarcha", Color(0.8, 0.95, 1.0)],
	"calienta_cera": ["Mantén el haz para fundir la cera", Color("ffcf61")],
	"calienta": ["Al rojo", Color(1.0, 0.45, 0.2)],
	# 21/12: lo que cambia por la FORMA (el toque va con cuidado).
	"llena_brasas": ["Llena de brasas", Color(1.0, 0.42, 0.16)],
	"llena_agua": ["Llena de agua", Color(0.35, 0.65, 1.0)],
	"mecha_larga": ["Mecha larga", Color(1.0, 0.6, 0.2)],
	"ahuma": ["Ahúma", Color(0.82, 0.82, 0.80)],
	"reverdece": ["Reverdece", Color(0.5, 0.95, 0.4)],         # 21/12: el agua sobre un seto (se moja y pierde lo chamuscado)
	"astilla": ["Astilla", Color(0.85, 0.7, 0.5)],             # 21/12: la tierra sobre la madera (arde antes; al barril le acorta la mecha)
	"agita": ["Agita", Color(0.8, 0.95, 0.88)],
	"chamusca": ["Chamusca", Color(0.8, 0.5, 0.35)],
	"electrifica": ["Electrifica", Color(1.0, 0.92, 0.3)],     # B3: el rayo sobre una casilla mojada
	"descarga": ["Descarga", Color(1.0, 0.92, 0.3)],           # B5: el rayo que cruza el charco de un hechizo de agua descarga sobre toda la zona (el mismo amarillo eléctrico que «Electrocuta»)
}
const COLOR_DEBIL: Color = Color(1.0, 0.35, 0.25)       ## «×1,5» (débil, 29/10)
const ALTO_ROTULO: float = 0.5                           ## por encima de los pies + altura: justo sobre la barra de vida (Combate3D: altura + 0,28); más alto, en la vista isométrica cae sobre el enemigo de detrás
const ALTO_ROTULO_PIEZA: float = 1.3
const LADO_SUELO: float = 0.62                           ## lado del cuadro de suelo, en casillas (las cajas del hechizo son de 0,9: este queda dentro y se distingue)
const ALFA_SUELO: float = 0.55

## E4 (6/11): junto al origen del indicador, «tinta 18 · recarga 2,0 s»: lo que cuesta la página preparada y cuándo vuelve. Fallo que evita: el coste sale de contar glifos y
## su recarga de otra tabla, y la jugadora no podía saber qué le iba a costar un hechizo hasta que se negaba por falta de tinta. En rojo si no hay tinta para pagarla.
const ALTO_TINTA: float = 0.45                           ## u sobre el origen donde flota el rótulo
const ESCALA_TINTA: float = 0.8                          ## tamaño del rótulo (× el de los rótulos de reacción)
const COLOR_TINTA: Color = Color(0.85, 0.92, 1.0)        ## con tinta suficiente
const COLOR_TINTA_FALTA: Color = Color(1.0, 0.3, 0.25)   ## sin tinta suficiente (el mismo rojo que la barra de tinta baja del HUD)

## B9b (22/11, docs/PLAN_HECHIZOS_2026-11-22.md §11; H14 §3): con una página que levanta algo SÓLIDO (`solidez` > 0), un segundo rótulo bajo el de la tinta dice qué
## para y qué no. Sale de la tabla de contacto de COMBATE (`Contacto.accion`, nucleo/contacto.gd): aquí no se copia ninguna fila. Y si lanzarla disuelve la barrera más antigua
## (tope `Lanzador3D.MAX_BARRERAS_VIVAS`), esa barrera parpadea con «se disolverá» mientras se apunta.
const PROYECTILES_RESUMEN: Array = [["flecha", "flechas"], ["fuego", "fuego"], ["agua", "agua"], ["piedra", "piedras"]]   ## lo que se nombra en el rótulo (flecha ardiendo y veneno, solo en la tabla)
const ALTO_BARRERA: float = 0.2                          ## u sobre el origen del rótulo «para…» (por debajo del de la tinta, que va a ALTO_TINTA)
const COLOR_BARRERA: Color = Color(0.85, 0.95, 0.85)
## 22/11 (Pablo): «prefiero la silueta», para no recargar la vista al apuntar. El rótulo «para…» NO sale al apuntar; la silueta de PrevisionCasteo3D ya dice la forma, y el
## nombre de la página va abajo en el HUD (H16, como Mystralia). `texto_barrera` se queda para la ficha del libro (H8). Con true vuelve a salir encima de la silueta.
static var ROTULO_BARRERA_AL_APUNTAR: bool = false
const SOBRE_CIMA: float = 0.25                           ## u por encima de la cima de la silueta de protección
const ACLARA_TINTE: float = 0.55                         ## cuánto se aclara el color del elemento para el rótulo (legible sobre la hierba)
const TEXTO_SE_IRA: String = "se disolverá"
const COLOR_SE_IRA: Color = Color(1.0, 0.75, 0.35)
const ALTO_SE_IRA: float = 1.4
const PARPADEO_SE_IRA: float = 6.0                        ## rad/s del parpadeo

## Lo pintado en el último `mostrar`, para las pruebas: [{que, reaccion, texto, celda, nodo}].
var pintado: Array[Dictionary] = []
var lanzador: Lanzador3D = null                          ## de quién se lee la página preparada; null = el primero del grupo «player» (el lanzador se añade ahí)
var rotulo_tinta: Label3D = null
var rotulo_barrera: Label3D = null                       ## B9b: «para flechas y piedras · no para fuego»
var rotulo_se_ira: Label3D = null                        ## B9b: sobre la barrera que se disolverá


## B9b: qué para una barrera (o un sólido) de `elemento`, según la tabla de contacto. «para todo» si lo para todo; «no para nada» si no para nada.
static func texto_barrera(elemento: String) -> String:
	var si: PackedStringArray = PackedStringArray()
	var no: PackedStringArray = PackedStringArray()
	for par in PROYECTILES_RESUMEN:
		if Contacto.protege(Contacto.accion(elemento, String(par[0]))):
			si.append(String(par[1]))
		else:
			no.append(String(par[1]))
	# La tabla de contacto habla SOLO de proyectiles: «para todo» prometía de más (22/11).
	if no.is_empty():
		return "para todos los proyectiles"
	if si.is_empty():
		return "no para ningún proyectil"
	return "para %s · no para %s" % [_lista(si), _lista(no)]


## 22/11: el anillo fino de tierra (A4 de COMBATE) solo para proyectiles; los golpes desde el suelo, el cuerpo a cuerpo y las explosiones lo atraviesan. Se dice.
const TEXTO_ANILLO: String = " · no para golpes ni explosiones"


static func _lista(l: PackedStringArray) -> String:
	if l.size() <= 1:
		return "".join(l)
	return "%s y %s" % [", ".join(l.slice(0, l.size() - 1)), l[l.size() - 1]]


## B9b: pone (o esconde, con texto vacío) el rótulo «para…» en `origen`. Con `cima` (22/11, ajuste 2 de la previsión de casteo), se pega ENCIMA de la silueta de
## `PrevisionCasteo3D` (cúpula, anillo de tierra o bloque) en vez de bajo el rótulo de la tinta, que lo dejaba sobre la jugadora; y con `tinte`, del color del elemento.
func mostrar_barrera(origen: Vector3, texto: String, cima: Vector3 = Vector3.INF, tinte: Color = COLOR_BARRERA) -> void:
	if texto == "":
		if rotulo_barrera != null:
			rotulo_barrera.visible = false
		return
	if rotulo_barrera == null:
		rotulo_barrera = _crear("rotulo") as Label3D
		rotulo_barrera.name = "RotuloBarrera"
		add_child(rotulo_barrera)
	rotulo_barrera.text = texto
	rotulo_barrera.modulate = tinte
	rotulo_barrera.pixel_size = 0.0056 * ESCALA_TINTA
	rotulo_barrera.global_position = (cima + Vector3(0.0, SOBRE_CIMA, 0.0)) if cima != Vector3.INF else origen + Vector3(0.0, ALTO_BARRERA, 0.0)
	rotulo_barrera.visible = true


## B9b: pone (o esconde, con `pos` = Vector3.INF) el «se disolverá» parpadeante sobre la barrera que se irá.
func mostrar_se_ira(pos: Vector3) -> void:
	if pos == Vector3.INF:
		if rotulo_se_ira != null:
			rotulo_se_ira.visible = false
		return
	if rotulo_se_ira == null:
		rotulo_se_ira = _crear("rotulo") as Label3D
		rotulo_se_ira.name = "RotuloSeIra"
		add_child(rotulo_se_ira)
	rotulo_se_ira.text = TEXTO_SE_IRA
	var a: float = 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) / 1000.0 * PARPADEO_SE_IRA)
	rotulo_se_ira.modulate = Color(COLOR_SE_IRA.r, COLOR_SE_IRA.g, COLOR_SE_IRA.b, a)
	rotulo_se_ira.pixel_size = 0.0056 * ESCALA_TINTA
	rotulo_se_ira.global_position = pos + Vector3(0.0, ALTO_SE_IRA, 0.0)
	rotulo_se_ira.visible = true


## El texto del rótulo: coste de tinta (redondeado hacia arriba, como el aviso «Tinta insuficiente») y recarga en segundos con coma.
static func texto_tinta(coste: float, recarga: float) -> String:
	return "tinta %d · recarga %s s" % [int(ceil(coste)), ("%.1f" % recarga).replace(".", ",")]


## Pone el rótulo de tinta en `origen` (se crea la primera vez). `falta` = no hay tinta suficiente (rojo).
func mostrar_tinta(origen: Vector3, coste: float, recarga: float, falta: bool) -> void:
	if rotulo_tinta == null:
		rotulo_tinta = _crear("rotulo") as Label3D
		rotulo_tinta.name = "RotuloTinta"
		add_child(rotulo_tinta)
	rotulo_tinta.text = texto_tinta(coste, recarga)
	rotulo_tinta.modulate = COLOR_TINTA_FALTA if falta else COLOR_TINTA
	rotulo_tinta.pixel_size = 0.0056 * ESCALA_TINTA
	rotulo_tinta.global_position = origen + Vector3(0.0, ALTO_TINTA, 0.0)
	rotulo_tinta.visible = true


func _process(_delta: float) -> void:
	var l: Lanzador3D = lanzador if lanzador != null else (get_tree().get_first_node_in_group("player") as Lanzador3D if is_inside_tree() else null)
	if l == null or not is_instance_valid(l) or not l.modo_lanzar or l._preparado.is_empty() or not (l._preparado.get("hechizo") is Hechizo):
		if rotulo_tinta != null:
			rotulo_tinta.visible = false
		mostrar_barrera(Vector3.ZERO, "")
		mostrar_se_ira(Vector3.INF)
		return
	var h: Hechizo = l._preparado["hechizo"]
	var coste: float = Lanzador3D.tinta_prevista(h, l._preparado.get("rune") as RuneData, l.tinta)
	var origen: Vector3 = l._origen_fijo if l._fijado else l._origen_vivo
	mostrar_tinta(origen, coste, h.recarga, Lanzador3D.aviso_tinta(h, l._preparado.get("rune") as RuneData, l.tinta) != "")
	# B9b: qué para lo que se va a levantar, y qué barrera se disolverá al lanzarlo.
	var cima: Vector3 = PrevisionCasteo3D.cima_silueta(h, origen, l.jugador.global_position) if l.jugador != null and Lanzador3D.PREVISION_CASTEO_ACTIVA else Vector3.INF
	var txt: String = texto_barrera(h.elemento) if h.solidez > 0.0 and ROTULO_BARRERA_AL_APUNTAR else ""
	if txt != "" and l.jugador != null and PrevisionCasteo3D.es_anillo_tierra(h, origen, l.jugador.global_position):
		txt += TEXTO_ANILLO
	mostrar_barrera(origen, txt, cima, h.color.lightened(ACLARA_TINTE) if cima != Vector3.INF else COLOR_BARRERA)
	var vieja: Dictionary = l.barrera_que_se_ira() if Lanzador3D.cuenta_para_tope_barreras(h) else {}
	mostrar_se_ira(vieja.get("pos", Vector3.INF) as Vector3)

var _rotulos: Array[Label3D] = []
var _anillos: Array[MeshInstance3D] = []
var _cuadros: Array[MeshInstance3D] = []
var _lineas: Array[MeshInstance3D] = []
var _puntas: Array[MeshInstance3D] = []
var _fantasmas: Array[MeshInstance3D] = []
var _usados: Dictionary = {"rotulo": 0, "anillo": 0, "cuadro": 0, "linea": 0, "punta": 0, "fantasma": 0}


## Pinta la lista de `PrevisionHechizo.prever` (o `prever_rapido`). Vacía = no se ve nada.
func mostrar(prevision: Array) -> void:
	for k in _usados:
		_usados[k] = 0
	pintado.clear()
	var suelo_por_reaccion: Dictionary = {}                # reacción -> [celdas] (un rótulo por grupo)
	for e in prevision:
		var que: String = String(e.get("que", ""))
		var nodo: Variant = e.get("nodo")
		if nodo != null and not is_instance_valid(nodo):
			continue
		match que:
			"enemigo":
				_enemigo(e)
			"pieza":
				_pieza(e)
			"suelo":
				var r: String = String(e["reaccion"])
				if not suelo_por_reaccion.has(r):
					suelo_por_reaccion[r] = []
				(suelo_por_reaccion[r] as Array).append(e["celda"])
	# Casillas que ya llevan rótulo de enemigo o pieza con esa reacción (el fuego que prende al goblin prende también la hierba bajo él): el cuadro sí, el rótulo repetido no.
	var rotuladas: Dictionary = {}
	for p in pintado:
		rotuladas["%s|%s" % [p["reaccion"], p["celda"]]] = true
	for r in suelo_por_reaccion:
		var celdas: Array = suelo_por_reaccion[r]
		for c in celdas:
			_cuadro(c, _color(r))
		var txt: String = _texto(r)
		var c0: Vector2i = celdas[0]
		var con_rotulo: bool = false
		for c in celdas:
			if not rotuladas.has("%s|%s" % [r, c]):
				c0 = c
				con_rotulo = true
				break
		if con_rotulo:
			_rotulo(_centro(c0) + Vector3(0, 0.45, 0), txt, _color(r), 0.8)
		pintado.append({"que": "suelo", "reaccion": r, "texto": txt, "celda": c0, "celdas": celdas.duplicate(), "nodo": null})
	_esconder_sobrantes()


## Lo esconde todo (al salir del modo de lanzar se libera el nodo entero; esto es para cuando la previsión se queda vacía).
func limpiar() -> void:
	mostrar([])


func _enemigo(e: Dictionary) -> void:
	var g: Node3D = e["nodo"] as Node3D
	if g == null:
		return
	var extra: Dictionary = e.get("extra", {})
	var lista: Array = extra.get("reacciones", [String(e["reaccion"])])
	var principal: String = String(e["reaccion"])
	var linea1: String = _texto(principal) + _sufijo(float(e.get("mult", 1.0)))
	var segunda: String = ""
	for r in lista:
		if String(r) != principal and String(r) != "golpe":
			segunda = _texto(String(r))
			break
	var alto: float = float(g.get("altura")) if g.get("altura") != null else 1.0
	var cabeza: Vector3 = g.global_position + Vector3(0, alto + ALTO_ROTULO, 0)
	var col: Color = _color(principal)
	var mult: float = float(e.get("mult", 1.0))
	_rotulo(cabeza, linea1 if segunda == "" else "%s\n%s" % [linea1, segunda], COLOR_DEBIL if mult > 1.01 and principal != "bloquea" else col, 1.0)
	_anillo(g.global_position, 0.42 * Terreno3D.casilla, col)
	var destino: Vector3 = extra.get("destino", g.global_position)
	var flecha: bool = false
	if (lista.has("empuja") or lista.has("hunde") or lista.has("resbala") or lista.has("lava")) and destino.distance_to(g.global_position) > 0.25 * Terreno3D.casilla:
		# A4 (28/10): la FLECHA FANTASMA del empuje: una flecha en el suelo hasta donde acaba y, allí, la silueta translúcida del enemigo. Si acaba en agua honda, azul y «Se hunde» encima.
		var hunde: bool = bool(extra.get("hundira", false))
		var lava: bool = bool(extra.get("lava", false))
		var col_d: Color = _color("hunde") if hunde else (_color("lava") if lava else _color("empuja"))
		_flecha(g.global_position, destino, col_d)
		_fantasma(destino, alto, col_d)
		if hunde:
			_rotulo(Vector3(destino.x, _y_suelo(destino), destino.z) + Vector3(0, alto + 0.35, 0), "Se hunde", col_d, 0.8)
		elif lava:
			_rotulo(Vector3(destino.x, _y_suelo(destino), destino.z) + Vector3(0, alto + 0.35, 0), "¡Lava!", col_d, 0.8)
		flecha = true
	pintado.append({"que": "enemigo", "reaccion": principal, "texto": linea1, "segunda": segunda, "celda": e["celda"], "nodo": g, "destino": destino, "flecha": flecha})


func _pieza(e: Dictionary) -> void:
	var r: String = String(e["reaccion"])
	var col: Color = _color(r)
	var nodo: Node3D = e.get("nodo") as Node3D
	var extra: Dictionary = e.get("extra", {})
	var txt: String = _texto(r)
	if r == "enfria":                                   # la lava: un cuadro por casilla que se enfría, y un rótulo
		var celdas: Array = extra.get("celdas", [e["celda"]])
		for c in celdas:
			_cuadro(c, col)
		_rotulo(_centro(celdas[0]) + Vector3(0, 0.5, 0), txt, col, 0.9)
		pintado.append({"que": "pieza", "reaccion": r, "texto": txt, "celda": celdas[0], "celdas": celdas.duplicate(), "nodo": nodo})
		return
	var pos: Vector3 = nodo.global_position if nodo != null else _centro(e["celda"])
	_anillo(pos, 0.45 * Terreno3D.casilla, col)
	_rotulo(pos + Vector3(0, ALTO_ROTULO_PIEZA, 0), txt, col, 0.9)
	if r == "mueve" and extra.has("destino"):
		var cd: Vector2i = extra["destino"]
		var pd: Vector3 = _centro(cd)
		_linea(pos, pd, col)
		_anillo(pd, 0.3 * Terreno3D.casilla, col)
	pintado.append({"que": "pieza", "reaccion": r, "texto": txt, "celda": e["celda"], "nodo": nodo})


# --- dibujo (pozas) ----------------------------------------------------------------------------------------------------------

func _rotulo(pos: Vector3, txt: String, col: Color, escala: float) -> void:
	var l: Label3D = _de_poza("rotulo") as Label3D
	l.text = txt
	l.modulate = col
	l.pixel_size = 0.0056 * escala
	l.global_position = pos


func _anillo(pos: Vector3, radio: float, col: Color) -> void:
	var mi: MeshInstance3D = _de_poza("anillo") as MeshInstance3D
	var t: TorusMesh = mi.mesh as TorusMesh
	t.inner_radius = radio - 0.07
	t.outer_radius = radio
	(t.material as StandardMaterial3D).albedo_color = Color(col, 0.9)
	mi.global_position = Vector3(pos.x, _y_suelo(pos) + 0.07, pos.z)


func _cuadro(c: Vector2i, col: Color) -> void:
	var mi: MeshInstance3D = _de_poza("cuadro") as MeshInstance3D
	var lado: float = LADO_SUELO * Terreno3D.casilla
	(mi.mesh as PlaneMesh).size = Vector2(lado, lado)
	((mi.mesh as PlaneMesh).material as StandardMaterial3D).albedo_color = Color(col, ALFA_SUELO)
	mi.global_position = _centro(c) + Vector3(0, 0.09, 0)


func _linea(a: Vector3, b: Vector3, col: Color) -> void:
	var mi: MeshInstance3D = _de_poza("linea") as MeshInstance3D
	var pa: Vector3 = Vector3(a.x, _y_suelo(a) + 0.08, a.z)
	var pb: Vector3 = Vector3(b.x, _y_suelo(b) + 0.08, b.z)
	var largo: float = maxf(pa.distance_to(pb), 0.01)
	(mi.mesh as BoxMesh).size = Vector3(0.08, 0.03, largo)
	((mi.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(col, 0.85)
	mi.global_position = (pa + pb) * 0.5
	var d: Vector3 = pb - pa
	mi.rotation = Vector3(0, atan2(d.x, d.z), 0)


## A4: flecha plana en el suelo de `a` a `b`: el asta (una línea) y la punta (un triángulo) que toca `b`.
func _flecha(a: Vector3, b: Vector3, col: Color) -> void:
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if d.length() < 0.01:
		return
	var u: Vector3 = d.normalized()
	var largo_punta: float = minf(0.45, d.length() * 0.5)
	_linea(a, b - u * largo_punta * 0.8, col)
	var mi: MeshInstance3D = _de_poza("punta") as MeshInstance3D
	((mi.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color = Color(col, 0.9)
	var x: Vector3 = u.cross(Vector3.UP)
	mi.basis = Basis(x, u * (largo_punta / 0.4), Vector3.UP * 0.2)       # el cono de 3 caras (alto 0,4) tumbado y aplastado: un triángulo que apunta a `b`
	var pb: Vector3 = Vector3(b.x, _y_suelo(b) + 0.09, b.z) - u * largo_punta * 0.5
	mi.global_position = pb


## A4: la silueta del enemigo donde acabaría (una cápsula translúcida de su alto).
func _fantasma(pos: Vector3, alto: float, col: Color) -> void:
	var mi: MeshInstance3D = _de_poza("fantasma") as MeshInstance3D
	var c: CapsuleMesh = mi.mesh as CapsuleMesh
	c.height = maxf(alto, 0.6)
	c.radius = clampf(alto * 0.3, 0.2, 0.5)
	(c.material as StandardMaterial3D).albedo_color = Color(col, 0.32)
	mi.global_position = Vector3(pos.x, _y_suelo(pos) + c.height * 0.5, pos.z)


func _de_poza(tipo: String) -> Node3D:
	var poza: Array = _poza(tipo)
	var i: int = int(_usados[tipo])
	_usados[tipo] = i + 1
	if i < poza.size():
		var n: Node3D = poza[i]
		n.visible = true
		return n
	var nuevo: Node3D = _crear(tipo)
	add_child(nuevo)
	poza.append(nuevo)
	return nuevo


func _poza(tipo: String) -> Array:
	match tipo:
		"rotulo":
			return _rotulos
		"anillo":
			return _anillos
		"cuadro":
			return _cuadros
		"punta":
			return _puntas
		"fantasma":
			return _fantasmas
	return _lineas


func _crear(tipo: String) -> Node3D:
	if tipo == "rotulo":
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 44
		l.outline_size = 12
		l.outline_modulate = Color(0, 0, 0, 0.9)
		l.render_priority = 2
		l.outline_render_priority = 1
		return l
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = tipo != "cuadro"                    # anillos y líneas se ven aunque los tape un poco el modelo; el cuadro de suelo, no (se vería a través de las paredes)
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match tipo:
		"anillo":
			var t := TorusMesh.new()
			t.rings = 32
			t.ring_segments = 4
			t.material = m
			mi.mesh = t
			mi.scale = Vector3(1.0, 0.05, 1.0)
		"cuadro":
			var p := PlaneMesh.new()
			p.material = m
			mi.mesh = p
		"punta":
			var cono := CylinderMesh.new()
			cono.top_radius = 0.0
			cono.bottom_radius = 0.24
			cono.height = 0.4
			cono.radial_segments = 3
			cono.rings = 1
			cono.material = m
			mi.mesh = cono
		"fantasma":
			m.no_depth_test = false                       # la silueta se tapa con lo que tenga delante, como un cuerpo
			var cap := CapsuleMesh.new()
			cap.radial_segments = 16
			cap.rings = 4
			cap.material = m
			mi.mesh = cap
		_:
			var b := BoxMesh.new()
			b.material = m
			mi.mesh = b
	return mi


func _esconder_sobrantes() -> void:
	for tipo in _usados:
		var poza: Array = _poza(tipo)
		for i in range(int(_usados[tipo]), poza.size()):
			(poza[i] as Node3D).visible = false


# --- utilidades ----------------------------------------------------------------------------------------------------------------

static func _texto(reaccion: String) -> String:
	return String((ESTILO.get(reaccion, [reaccion.capitalize(), Color.WHITE]) as Array)[0])


static func _color(reaccion: String) -> Color:
	return (ESTILO.get(reaccion, ["", Color.WHITE]) as Array)[1]


static func _sufijo(mult: float) -> String:
	if mult > 1.01:
		return " ×1,5" if mult < 1.9 else " ×2"           # ×1,5 = débil (29/10, DANO_Y_TINTA: antes ×2) y el núcleo del gólem (E3)
	if mult < 0.01:
		return ""                                          # ×0: el rótulo ya lo dice («Piedra»)
	if absf(mult - Dano.MULT_RESISTE) < 0.01:
		return " ×0,75"                                    # resiste (29/10, DANO_Y_TINTA: antes ½)
	if mult < 0.99:
		return " ½"
	return ""


static func _centro(c: Vector2i) -> Vector3:
	return Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.y_pies(c), (float(c.y) + 0.5) * Terreno3D.casilla)


static func _y_suelo(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p))
