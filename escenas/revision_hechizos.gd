extends "res://escenas/revision_reactivos.gd"

## REVISIÓN JUGABLE DE LAS NOVEDADES DE HECHIZOS (27 y 30/12/2026). Va en escenas/PruebaPtHechizos.tscn (tools\probar_hechizos.cmd) sobre el nivel PtHechizos:
## una sala cerrada por prueba, tres hechizos ya puestos en las teclas 1, 2 y 3, qué hacer, qué tiene que pasar y un veredicto propio.
##   · AvPág / RePág (o Alt+→ / Alt+←) cambia de prueba · Inicio la siguiente sin veredicto · F5 reinicia y vuelve
##   · Insertar cambia la prueba actual entre AHORA (con la novedad) y ANTES · Fin hace solo el hechizo 1 · Intro veredicto
## Guarda en docs/conceptos/entrega_hechizos/revision.json (clave `puzles_juego`, como la revisión de reactivos). Aceptar NO quita la prueba.
## Los interruptores se tocan por nombre (`get` / `set` sobre el guion): los que todavía no existan se dicen en el panel y el nivel sigue funcionando.
## 30/12/2026: `-- solo=toque,toque_buscar,…` enseña solo esas pruebas (ids, en ese orden). Probar los glifos sueltos: tools\probar_glifos_sueltos.cmd.

const RUTA_VEREDICTOS: String = "res://docs/conceptos/entrega_hechizos/revision.json"
const GLIFO_SUELO: String = "res://magia/glifo_suelo.gd"
const LANZADOR: String = "res://magia/lanzador_3d.gd"
const HECHIZO: String = "res://nucleo/hechizo.gd"
const GEOMETRIA: String = "res://magia/geometria_hechizo.gd"
const CASILLAS: String = "res://presentacion/ui/casillas_hechizo.gd"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
const NOMBRE_GLIFO: Dictionary = {"flecha": "Flecha", "suelo": "Suelo", "altura": "Altura", "linea_x": "Haz", "linea_z": "Muro",
	"posicion": "Posición", "rebote": "Rebote", "retardo": "Carga", "permanencia": "Permanencia", "raido": "Pulso", "buscar": "Buscar"}
const NOMBRE_ELEMENTO: Dictionary = {"fuego": "Fuego", "agua": "Agua", "tierra": "Tierra"}
const ESPERA_GOBLIN_S: float = 2.0          ## s entre que hay algo plantado en la sala y que el guerrero echa a andar
const VIDA_GOBLIN_QUIETO: float = 400.0     ## los que están quietos aguantan toda la prueba
const RONDA_GOBLIN: Array = [Vector2i(11, 125), Vector2i(8, 125)]          ## entre dónde va y viene el goblin de `haz_sigue`
const MASA_ANDARIN: float = 50.0            ## un goblin pesa 1

## Las pruebas. `desde` es donde se deja a la jugadora, `mira` hacia dónde; `demo` = [casilla apuntada o null, dirección] del hechizo 1.
var PRUEBAS: Array = [
	{"id": "escalera", "titulo": "La escalera de tierra", "desde": Vector2i(9, 79), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 73, 15, 13),
		"recetas": [["tierra", ["suelo", "flecha", "altura"]], ["tierra", ["suelo", "flecha", "altura", "altura"]], ["tierra", ["suelo", "flecha", "altura", "altura", "linea_x"]]],
		"haz": "Apunta a la cornisa y suelta. La 1 desde dos casillas, la 2 desde tres, la 3 desde cuatro. Arriba, usa la 1 otra vez para llegar al cofre.",
		"pasa": "Sale una escalera de tierra que subes andando, sin saltar, y al rato desaparece entera.",
		"interruptores": [[GLIFO_SUELO, "ESCALERA"]]},
	{"id": "cornisa", "titulo": "Hechizos encima de una cornisa", "desde": Vector2i(9, 66), "mira": NORTE, "demo": [Vector2i(8, 64), NORTE], "sala": Rect2i(2, 62, 15, 9),
		"recetas": [["tierra", ["posicion"]], ["agua", ["linea_z", "posicion"]], ["tierra", ["linea_z", "posicion"]]],
		"haz": "Apunta a una casilla de lo alto de la cornisa y suelta. Prueba al lado libre y encima del goblin.",
		"pasa": "El bloque y los muros salen encima de la cornisa. Sobre el goblin solo cabe el muro de agua.",
		"interruptores": [[LANZADOR, "POSICION_SOBRE_CORNISA"]]},
	{"id": "libro", "titulo": "El libro dice la verdad", "desde": Vector2i(9, 56), "mira": ESTE, "demo": [null, ESTE], "sala": Rect2i(2, 51, 15, 9), "libro_escrito": true,
		"recetas": [["fuego", ["linea_z", "rebote"]], ["fuego", ["flecha", "retardo"]], ["fuego", ["linea_z", "permanencia"]]],      # 29/12: muro + Rebote (el haz sí rebota: hereda los glifos)
		"haz": "Abre el libro con T (o H), pasa por las páginas 1, 2 y 3 y lee lo que pone debajo de la rueda.",
		"pasa": "Página 1: «Rebote: sin efecto». Página 2: lo que tarda y pega la Carga. Página 3: lo que dura la Permanencia.",
		"interruptores": [[CASILLAS, "VERAZ"], [CASILLAS, "TIEMPOS"]]},
	{"id": "toque", "titulo": "Toque con Carga, Permanencia o Pulso", "desde": Vector2i(9, 46), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 40, 15, 9),
		"recetas": [["fuego", ["retardo"]], ["fuego", ["permanencia"]], ["agua", ["raido"]]],
		"haz": "1 y 2 contra el goblin de delante. 3 hacia la veta de tu derecha, que llega al receptor.",
		"pasa": "Con un solo glifo sale un toque a la casilla de al lado: la Carga estalla después, la Permanencia se queda y el Pulso enciende el receptor.",
		"interruptores": [[HECHIZO, "TOQUE_CON_APOYO"]]},
	{"id": "toque_buscar", "titulo": "Toque con Buscar", "desde": Vector2i(9, 94), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 88, 15, 9),
		"recetas": [["fuego", ["buscar"]], ["fuego", ["buscar", "retardo"]], ["agua", ["buscar"]]],
		"haz": "Suelta la 1 mirando al goblin y luego mirando al brasero apagado, a tu derecha. Después suéltala hacia atrás y mira cuánto espera.",
		"pasa": "Sale una bola en la casilla de delante. Si tiene a alguien a dos casillas, va a por él (el brasero, solo con fuego); si no, espera tres segundos y estalla donde está.",
		"interruptores": [[HECHIZO, "TOQUE_CON_APOYO"]]},
	{"id": "toque_rebote", "titulo": "Toque con Rebote", "desde": Vector2i(9, 105), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 99, 15, 9),
		"recetas": [["fuego", ["rebote"]], ["fuego", ["rebote", "rebote"]], ["fuego", ["buscar", "rebote"]]],
		"haz": "Mira al goblin de delante y suelta la 1, la 2 y la 3.",
		"pasa": "El Rebote no hace nada en un toque: la 1 y la 2 dan solo al goblin de delante. La 3 es la bola de Buscar: va al más cercano y ahí se queda.",
		"interruptores": [[HECHIZO, "TOQUE_CON_APOYO"]]},
	{"id": "fila", "titulo": "Fila cruzada en un paso", "desde": Vector2i(9, 35), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 27, 15, 11), "goblin": "fila_goblin",
		"recetas": [["fuego", ["suelo", "linea_z"]], ["agua", ["suelo", "linea_z"]], ["fuego", ["suelo", "linea_x"]]],
		"haz": "Pon una fila en el paso y apártate. A los dos segundos baja el guerrero.",
		"pasa": "Con Muro + Suelo (1 y 2) queda una fila que cruza el paso y el guerrero la pisa. Con Haz + Suelo (3), la fila va a lo largo.",
		"interruptores": [[GLIFO_SUELO, "FILA_CON_RAYA"]]},
	{"id": "pulso", "titulo": "La trampa suelta el Pulso al saltar", "desde": Vector2i(9, 22), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 14, 15, 11), "goblin": "pulso_goblin",
		"recetas": [["agua", ["suelo", "flecha", "raido"]], ["agua", ["suelo", "raido"]], ["agua", ["suelo", "flecha"]]],
		"haz": "Moja el pasillo mirando al norte y échate atrás (la 2 moja bajo tus pies). El guerrero baja a por ti y pisa el agua.",
		"pasa": "Al pisar la trampa con Pulso, el receptor de la derecha se enciende. Sin Pulso (la 3), no.",
		"interruptores": [[GLIFO_SUELO, "PULSO_AL_SALTAR"]]},
	{"id": "muro", "titulo": "El muro que tapa un hueco de dos", "desde": Vector2i(9, 7), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 2, 15, 10),
		"recetas": [["tierra", ["linea_z"]], ["tierra", ["linea_z", "linea_z"]], ["tierra", ["linea_z", "linea_z", "linea_z"]]],
		"haz": "Pegada al hueco, apunta con el ratón a la casilla del hueco y suelta. Prueba la 1, la 2 y la 3.",
		"pasa": "Con una raya queda media entrada sin tapar. Con dos, el hueco queda cerrado.",
		"interruptores": [[GEOMETRIA, "MURO_EN_PUNTO_A_REJILLA"]]},
	# 30/12: el chorro que gira (`Hechizo.HAZ_GIRA`). Se juegan manteniendo la tecla: aquí Fin no hace nada.
	{"id": "haz_barre", "titulo": "El haz barre", "desde": Vector2i(9, 116), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 110, 15, 9), "mantener": true,
		"recetas": [["fuego", ["linea_x"]], ["agua", ["linea_x"]]],
		"haz": "Mantén la 1 apuntando al goblin de delante y lleva el ratón despacio hacia la derecha.",
		"pasa": "El chorro sigue al ratón poco a poco y alcanza a los tres sin soltar la tecla. En ANTES se queda en el primero.",
		"interruptores": [[HECHIZO, "HAZ_GIRA"]]},
	{"id": "haz_sigue", "titulo": "El haz sigue a un goblin", "desde": Vector2i(9, 126), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 121, 15, 9), "mantener": true,
		"recetas": [["fuego", ["linea_x"]], ["agua", ["linea_x"]]],
		"haz": "Mantén la 1 y sigue con el ratón al goblin que va y viene.",
		"pasa": "Puedes tenerlo dentro del chorro mientras anda. En ANTES se sale enseguida.",
		"interruptores": [[HECHIZO, "HAZ_GIRA"]]},
	# 31/12: «Flecha mueve el suelo; Haz y Muro le dan forma» (`GlifoSuelo.SUELO_AVANZA`).
	{"id": "suelo_avanza", "titulo": "El suelo avanza", "desde": Vector2i(9, 139), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 132, 15, 9),
		"recetas": [["fuego", ["suelo", "flecha"]], ["agua", ["suelo", "flecha"]], ["fuego", ["suelo", "flecha", "linea_x"]]],
		"haz": "Mira al goblin y suelta la 1. Luego apunta a tu derecha, donde no hay nadie.",
		"pasa": "El suelo sale de tus pies y avanza: si encuentra al goblin, estalla; si no, se queda esperando. Con el Haz avanzan tres en fila.",
		"interruptores": [[GLIFO_SUELO, "SUELO_AVANZA"]]},
	{"id": "suelo_ola", "titulo": "La ola", "desde": Vector2i(9, 150), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 143, 15, 9),
		"recetas": [["fuego", ["suelo", "flecha", "linea_z"]], ["agua", ["suelo", "flecha", "linea_z"]], ["fuego", ["suelo", "linea_z"]]],
		"haz": "Mira a los tres goblins y suelta la 1 o la 2. Con la 3 compara.",
		"pasa": "La 1 y la 2 barren de lado a lado, como una ola. La 3 deja la fila quieta delante de ti.",
		"interruptores": [[GLIFO_SUELO, "SUELO_AVANZA"]]},
	{"id": "suelo_gira", "titulo": "El suelo rebota y busca", "desde": Vector2i(9, 161), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 154, 15, 9),
		"recetas": [["fuego", ["suelo", "flecha", "rebote"]], ["fuego", ["suelo", "flecha", "buscar"]], ["agua", ["suelo", "flecha", "buscar"]]],
		"haz": "Suelta la 1 contra el muro de delante y luego hacia el brasero de tu derecha. Suelta la 2 y la 3 mirando al frente.",
		"pasa": "La 1 da media vuelta al chocar con el muro y enciende el brasero. La 2 y la 3 giran solas hasta el goblin.",
		"interruptores": [[GLIFO_SUELO, "SUELO_AVANZA"]]},
	{"id": "losa_avanza", "titulo": "La losa te lleva", "desde": Vector2i(9, 171), "mira": NORTE, "demo": [null, NORTE], "sala": Rect2i(2, 165, 15, 10),
		"recetas": [["tierra", ["suelo", "flecha"]], ["tierra", ["suelo", "linea_x"]], ["tierra", ["suelo", "flecha", "linea_z"]]],
		"haz": "En el borde de la sima, mira al cofre y suelta la 1 sin moverte. Prueba la 2 y la 3. F5 empieza de nuevo.",
		"pasa": "La 1 te lleva en la losa hasta el otro lado. La 2 tiende un puente quieto. La 3 es una balsa ancha por la que puedes andar.",
		"interruptores": [[GLIFO_SUELO, "SUELO_AVANZA"]]},
]

var mostradas: Array = []               ## las de PRUEBAS que se enseñan (`solo=`), en su orden
var ahora: bool = true                  ## false = la prueba actual está en ANTES
var _guardados: Array = []              ## [[ruta, nombre, valor al entrar]]
var _casas: Dictionary = {}             ## id de goblin -> su sitio
var _cuenta_goblin: float = -1.0
var goblin_suelto: bool = false
var _ronda: int = 0                     ## hacia cuál de `RONDA_GOBLIN` anda


func _leer() -> void:
	if ruta_de_prueba == "":
		ruta_revision = RUTA_VEREDICTOS
	demo_activa = false          # quien prueba es Pablo: Fin lo hace solo
	process_physics_priority = -10          # antes que los goblins (ver `_physics_process`)
	piezas = []
	mostradas = _las_pedidas()
	for p in mostradas:
		var d: Dictionary = (p as Dictionary).duplicate(true)
		d["demo_base"] = d["demo"]
		d["obj"] = d["desde"]
		d["origen"] = Vector2i.ZERO
		d["medido"] = ""
		d["probar"] = d["haz"]
		d["propone"] = ""
		d["demo"] = ["receta:0"]
		d["libro"] = []
		if bool(d.get("libro_escrito", false)):
			for r in d["recetas"]:
				(d["libro"] as Array).append(String(r[0]) + "+" + "+".join(PackedStringArray(r[1])))
		piezas.append(d)
	_leer_revision()
	_encender()
	# El texto de depuración de la cámara tapa la franja de arriba: fuera (Mayús+Fin lo devuelve).
	if get_parent() != null and get_parent().get("_hud_oculto") != null:
		get_parent().set("_hud_oculto", true)


## `-- solo=a,b,c`: solo esas pruebas, por id y en ese orden. Sin argumento (o si ningún id existe), todas.
func _las_pedidas() -> Array:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() and Engine.has_meta("revision_solo"):          # lo pone la prueba cuando se lanza sin argumentos
		args = PackedStringArray(["solo=" + String(Engine.get_meta("revision_solo"))])
	var res: Array = []
	for a in args:
		if a.begins_with("solo="):
			for id in a.trim_prefix("solo=").split(",", false):
				for p in PRUEBAS:
					if String(p["id"]) == id:
						res.append(p)
	return res if not res.is_empty() else PRUEBAS


## Los glifos de las recetas que el equipo del nivel no trae (Permanencia, por ejemplo): sin ellos la tecla se niega y el libro sale con la página a medias.
func _ensenar_glifos() -> void:
	for p in PRUEBAS:
		for r in p["recetas"]:
			for g in r[1]:
				var nombre: String = Sigils.repertorio_de(g)
				if g != "posicion" and not Repertoire.sigil_active(nombre):
					Repertoire.unlock_sigil(nombre)


# ---------------------------------------------------------------------------------------------------------------------
#  Interruptores
# ---------------------------------------------------------------------------------------------------------------------

## El valor del interruptor, o null si el guion no lo tiene (todavía).
func valor_de(ruta: String, nombre: String) -> Variant:
	var g: GDScript = load(ruta) as GDScript
	return g.get(nombre) if g != null else null


func _poner(ruta: String, nombre: String, v: bool) -> void:
	if valor_de(ruta, nombre) != null:
		(load(ruta) as GDScript).set(nombre, v)


## 31/12: `SUELO_AVANZA` va encendido de serie (Suelo + Flecha avanza). Estas salas enseñan la regla de antes (el reguero quieto delante; en «fila», su ANTES, que con él encendido no cambiaba nada) y lo apagan mientras se está en ellas.
const SALAS_CON_SUELO_QUIETO: PackedStringArray = ["pulso", "fila"]


## Al entrar: guarda cómo estaba cada interruptor y enciende los de las pruebas que se enseñan.
func _encender() -> void:
	_guardados = []
	var vistos: Array = []
	for p in mostradas:
		var suyos: Array = p["interruptores"]
		var quieto: bool = SALAS_CON_SUELO_QUIETO.has(String(p["id"]))
		for it in (suyos + [[GLIFO_SUELO, "SUELO_AVANZA"]] if quieto else suyos):
			var v: Variant = valor_de(it[0], it[1])
			if v != null and not vistos.has(it):          # varias pruebas comparten interruptor: se guarda el valor de antes, no el ya encendido
				vistos.append(it)
				_guardados.append([it[0], it[1], v])
				if suyos.has(it):
					_poner(it[0], it[1], true)


func _reponer() -> void:
	for g in _guardados:
		_poner(g[0], g[1], g[2])


## Los nombres de los interruptores de la prueba `i` que no existen en el juego.
func faltan(i: int) -> PackedStringArray:
	var res: PackedStringArray = []
	for it in piezas[i]["interruptores"]:
		if valor_de(it[0], it[1]) == null:
			res.append(String(it[1]))
	return res


## Pone la prueba actual en AHORA (true) o ANTES (false).
func poner_modo(si: bool) -> void:
	ahora = si
	if actual < 0:
		return
	for it in piezas[actual]["interruptores"]:
		_poner(it[0], it[1], si)
	preparar_libro()


func cambiar_modo() -> void:
	if actual < 0:
		return
	poner_modo(not ahora)
	PlayLog.event("revision_hechizos_modo", {"id": piezas[actual]["id"], "modo": "ahora" if ahora else "antes"})
	_pintar()


func _exit_tree() -> void:
	_reponer()
	super._exit_tree()


# ---------------------------------------------------------------------------------------------------------------------
#  Moverse por las pruebas
# ---------------------------------------------------------------------------------------------------------------------

func ir_a(i: int) -> bool:
	if piezas.is_empty() or _jugador() == null:
		return false
	var destino: int = posmod(i, piezas.size())
	if actual >= 0:
		poner_modo(true)          # la que se deja vuelve a AHORA
	ahora = true
	var lz: Lanzador3D = _lanzador()
	if lz != null:
		lz._cancelar_modo()
		lz.retirar_avances()          # 31/12: el suelo en marcha no pasa a la prueba siguiente
		if lz.libro_abierto():
			lz.close_book()
		for s in lz.suelos_vivos():
			(s as GlifoSuelo).retirar("revision")
	for g in _guardados:
		if g[1] == "SUELO_AVANZA":
			# Quieto en sus salas; en las demás, encendido si alguna de las mostradas lo enseña y, si no, como estaba al entrar.
			var lo_ensena: bool = mostradas.any(func(p: Dictionary) -> bool: return (p["interruptores"] as Array).has([GLIFO_SUELO, "SUELO_AVANZA"]))
			_poner(g[0], g[1], false if SALAS_CON_SUELO_QUIETO.has(String(piezas[destino]["id"])) else (true if lo_ensena else g[2]))
	actual = -1          # para que `preparar_libro` de la base no use la prueba anterior
	var bien: bool = super.ir_a(destino)
	_quietos()
	var j: Node3D = _jugador()
	j.call("mirar_hacia", piezas[actual]["mira"])
	PlayLog.event("revision_hechizos_prueba", {"id": piezas[actual]["id"], "n": actual + 1})
	return bien


func sitio_de(i: int) -> Vector2i:
	return piezas[i]["desde"]


## Las salas están cerradas: la prueba actual solo cambia con las teclas.
func _seguir() -> void:
	pass


func _nodo_pieza(id: String) -> Combate3D:
	var n: Node = _pieza_nodo(id)
	return n as Combate3D if n != null and is_instance_valid(n) else null


## Todos los goblins del nivel, quietos en su sitio (el guerrero de la sala vuelve a esperar).
func _quietos() -> void:
	_cuenta_goblin = -1.0
	goblin_suelto = false
	for id in ["buscar_brasero", "rebote_brasero", "gira_brasero"]:          # apagados otra vez al entrar en una prueba
		var brasero: Node = _pieza_nodo(id)
		if brasero != null:
			brasero.call("apagar_llama")
	for id in ["cornisa_goblin", "toque_goblin", "buscar_goblin", "rebote_goblin_a", "rebote_goblin_b", "fila_goblin", "pulso_goblin", "muro_goblin",
			"haz_barre_a", "haz_barre_b", "haz_barre_c", "haz_sigue_goblin", "avanza_goblin", "ola_goblin_a", "ola_goblin_b", "ola_goblin_c", "gira_goblin"]:
		var g: Combate3D = _nodo_pieza(id)
		if g == null or g.muerto:
			continue
		if not _casas.has(id):
			_casas[id] = g.position
			if not id in ["fila_goblin", "pulso_goblin"]:
				g.health = VIDA_GOBLIN_QUIETO
				g.vida_max = VIDA_GOBLIN_QUIETO
		g.quieto = true
		g.ia_propia = Callable()
		g.acosa = false
		g.objetivo = null
		g.investiga = 0.0
		g.estado = "vuelve"
		g.position = _casas[id]
		g.health = g.vida_max
		g.quemando = 0.0
		g.stun_timer = 0.0
		g.patina = 0.0
	_ronda = 0
	var andarin: Combate3D = _nodo_pieza("haz_sigue_goblin")
	if actual >= 0 and String(piezas[actual]["id"]) == "haz_sigue" and andarin != null and not andarin.muerto:
		andarin.masa = MASA_ANDARIN
		andarin.quieto = false
		andarin.ia_propia = _paso_ronda.bind(andarin)


## El guerrero de la fila y del pulso echa a andar cuando hay algo plantado en su sala.
func _atender_goblin(delta: float) -> void:
	if actual < 0 or goblin_suelto or not piezas[actual].has("goblin"):
		return
	var lz: Lanzador3D = _lanzador()
	if lz == null:
		return
	if _cuenta_goblin < 0.0:
		var sala: Rect2i = piezas[actual]["sala"]
		for s in lz.suelos_vivos():
			if sala.has_point((s as GlifoSuelo).celda):
				_cuenta_goblin = ESPERA_GOBLIN_S
				break
		return
	_cuenta_goblin -= delta
	if _cuenta_goblin <= 0.0:
		var g: Combate3D = _nodo_pieza(String(piezas[actual]["goblin"]))
		if g != null:
			g.quieto = false
			g.acosa = true
			g.ia_propia = _paso_goblin.bind(g)
			goblin_suelto = true


## Paso del guerrero suelto (`Combate3D.ia_propia`): va derecho a por la jugadora, aunque esté más lejos de lo que ve (2,5 casillas), y no le asusta el fuego.
## Con la IA de siempre se quedaba casi parado en el paso entre simas y no llegaba a pisar la fila. Ya cerca, devuelve false y ataca como siempre.
func _paso_goblin(delta: float, vel: float, g: Combate3D) -> bool:
	var j: Node3D = _jugador()
	if j == null:
		return false
	var d: Vector3 = j.global_position - g.position
	d.y = 0.0
	g.objetivo = j as Jugador3D
	g.ultima_pos = j.position
	g.estado = "persigue"
	if d.length() <= Terreno3D.casilla * 0.8:
		return false
	g.mirada = d.normalized()
	g.moviendo = 2
	g._v_avance = g.v_base("run") * vel
	g._mover_paso(d.normalized() * g._v_avance * delta, false, true)
	return true

## El goblin de `haz_sigue` no se queda clavado con el chorro encima: cada pulso del haz interrumpe 0,6 s a un goblin, prenderse lo para 1,5 s a sacudirse y el primer golpe lo tira
## al suelo; así no habría a quién seguir. La interrupción y la sacudida se quitan antes de que él piense (`process_physics_priority`) y pesa `MASA_ANDARIN` (no sale despedido).
## Solo este goblin y solo en su sala; aturdido o congelado sí se para, como cualquiera.
func _physics_process(_delta: float) -> void:
	if actual < 0 or String(piezas[actual]["id"]) != "haz_sigue":
		return
	var g: Combate3D = _nodo_pieza("haz_sigue_goblin")
	if g != null and not g.muerto:
		g.interrupcion = 0.0
		g._quemaba = true          # ya «ardía»: no empieza la sacudida del fuego


## El goblin de `haz_sigue` (`Combate3D.ia_propia`): va y viene andando y nunca ataca.
func _paso_ronda(delta: float, vel: float, g: Combate3D) -> bool:
	var meta: Vector3 = Terreno3D.centro_de(RONDA_GOBLIN[_ronda], g.position.y)
	var d: Vector3 = meta - g.position
	d.y = 0.0
	if d.length() <= 0.15:
		_ronda = 1 - _ronda
		return true
	g.mirada = d.normalized()
	g.moviendo = 2                          # a media carrera: andando de verdad (0,5 u/s) tardaría cinco segundos en cruzar una casilla
	g._v_avance = g.v_base("run") * 0.5 * vel
	g._mover_paso(d.normalized() * minf(g._v_avance * delta, d.length()), false, true)
	return true

func _process(delta: float) -> void:
	super._process(delta)
	if not _listo or _abierto:
		return
	_atender_goblin(delta)
	# Aquí no se muere ni se acaban la tinta ni las recargas.
	var j: Node3D = _jugador()
	if j != null and not bool(j.get("muerto")) and j.get("vida") != null:
		j.set("vida", maxf(float(j.get("vida")), 100.0))
	var lz: Lanzador3D = _lanzador()
	if lz != null:
		if lz.tinta != null:
			lz.tinta.rellenar_barra()
		for k in lz.cooldown_left.size():
			lz.cooldown_left[k] = 0.0


# ---------------------------------------------------------------------------------------------------------------------
#  Hechizos
# ---------------------------------------------------------------------------------------------------------------------

func _lanzador() -> Lanzador3D:
	return get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null


## Los tres hechizos de la prueba actual en las teclas 1-3 (`fichas_combate`); en la del libro, además, escritos en las páginas.
## Sin `origen_explicito` (lo que sí pone PaginasPosicion): así nacen donde nacerían escritos en el libro (el muro de tierra, donde apuntas).
func preparar_libro() -> int:
	var lz: Lanzador3D = _lanzador()
	if lz == null or actual < 0:
		return 0
	_ensenar_glifos()
	var fichas: Array[Dictionary] = []
	for r in piezas[actual]["recetas"]:
		for k in lz.rune_database:
			if Objetos.elemento_de(lz.rune_database[k] as RuneData) == String(r[0]):
				fichas.append({"element": k, "components": [{"sigils": (r[1] as Array).duplicate()}]})
				break
	lz.fichas_combate = fichas
	if (piezas[actual]["libro"] as Array).size() == 3:
		return super.preparar_libro()
	# En las demás, las páginas vacías: si no, bajo las teclas seguían los nombres de los hechizos de la prueba del libro.
	for i in 3:
		lz.select_page(i)
		lz.clear_sequence()
	lz.select_page(0)
	return fichas.size()


func _nombre_receta(r: Array) -> String:
	var res: PackedStringArray = [String(NOMBRE_ELEMENTO[r[0]])]
	var glifos: Array = r[1]
	var k: int = 0
	while k < glifos.size():
		var n: int = glifos.count(glifos[k])
		res.append(String(NOMBRE_GLIFO[glifos[k]]) + (" ×%d" % n if n > 1 else ""))
		k += n
	return " + ".join(res)


func _texto_libro() -> String:
	var res: PackedStringArray = []
	var recetas: Array = piezas[actual]["recetas"]
	for i in recetas.size():
		res.append("%d · %s" % [i + 1, _nombre_receta(recetas[i])])
	return "\n".join(res)


## `receta:<n>`: lanza el hechizo n de la prueba actual, como si se soltara la tecla apuntando al sitio previsto.
func demostrar(paso: String) -> bool:
	var j: Node3D = _jugador()
	var lz: Lanzador3D = _lanzador()
	if actual < 0 or j == null or lz == null or not paso.begins_with("receta:"):
		return false
	var k: int = paso.get_slice(":", 1).to_int()
	var demo: Array = piezas[actual]["demo_sitio"] if piezas[actual].has("demo_sitio") else piezas[actual]["demo_base"]
	if j.has_method("puede_lanzar") and not bool(j.call("puede_lanzar")):
		return false
	lz.cooldown_left[k] = 0.0
	if lz.tinta != null:
		lz.tinta.rellenar_barra()
	if not lz._preparar_pagina(k, true):
		return false
	var datos: Dictionary = lz._preparado.duplicate()
	lz._preparado = {}
	var dir: Vector3 = demo[1]
	var origen: Vector3 = j.position
	if demo[0] != null and (bool(datos["en_punto"]) or (datos["glifos"] as Array).has("posicion")):
		origen = Terreno3D.centro_de(demo[0], Terreno3D.y_pies(demo[0]))
		dir = origen - j.position
		dir.y = 0.0
	j.call("mirar_hacia", dir)
	var salio: bool = lz.lanzar_ahora(datos, origen, dir.normalized())
	if salio:
		demo_ultima = paso
		demos_hechas += 1
		_pintar()
	return salio


# ---------------------------------------------------------------------------------------------------------------------
#  Teclas y veredicto
# ---------------------------------------------------------------------------------------------------------------------

func tecla(k: InputEventKey) -> bool:
	if _listo and not _abierto and k.pressed and not k.echo and not get_tree().paused:
		match k.keycode:
			KEY_INSERT:
				cambiar_modo()
				return true
			KEY_DELETE:
				return false          # en la base apaga y enciende la demostración: aquí va siempre apagada
			KEY_END:
				if k.shift_pressed:
					return false          # Mayús+Fin: el texto de la cámara, como en los demás niveles
				if actual >= 0 and bool(piezas[actual].get("mantener", false)):
					return true           # 30/12: un chorro que gira no se hace solo
				_demo_cola = []
				demo_pasos_hechos = []
				_demo_intentos = 0
				_demo_t = 0.05
				return true
	return super.tecla(k)


## Como la de la base, pero la aceptada se queda en la lista y el veredicto queda en el registro.
func guardar() -> bool:
	if not _abierto:
		return false
	if _decision == "":
		_mensaje.text = "Elige Aceptado, A cambiar o Rechazado."
		return false
	var comentario: String = _caja.text.strip_edges()
	if _decision == "cambiar" and comentario == "":
		_mensaje.text = "«A cambiar» necesita un comentario: qué hay que cambiar."
		return false
	var fecha: String = Time.get_datetime_string_from_system(false, true)
	var todo: Dictionary = {}
	if FileAccess.file_exists(ruta_revision):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_revision))
		if r is Dictionary:
			todo = r
	if not (todo.get("puzles_juego") is Dictionary):
		todo["puzles_juego"] = {}
	todo["tanda"] = "Novedades de hechizos (27/12/2026)"
	todo["actualizado"] = fecha
	var id: String = String(piezas[actual]["id"])
	(todo["puzles_juego"] as Dictionary)[id] = {"decision": _decision, "comentario": comentario, "fecha": fecha, "origen": "nivel PtHechizos"}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ruta_revision.get_base_dir()))
	var fa: FileAccess = FileAccess.open(ruta_revision, FileAccess.WRITE)
	if fa == null:
		_mensaje.text = "No se pudo escribir %s" % ruta_revision
		return false
	fa.store_string(JSON.stringify(todo, " "))
	fa.close()
	revision = todo["puzles_juego"]
	PlayLog.event("revision_hechizos_veredicto", {"id": id, "decision": _decision, "comentario": comentario, "modo": "ahora" if ahora else "antes"})
	_cerrar()
	_pintar()
	return true


func _pintar() -> void:
	if _hud == null or actual < 0 or piezas.is_empty():
		return
	var p: Dictionary = piezas[actual]
	var dec: String = decision_de(String(p["id"]))
	var t: String = "[b]PRUEBA %d / %d[/b]\n" % [actual + 1, piezas.size()]
	t += "[b]%s[/b]   %s %s\n" % [String(p["titulo"]), String(MARCAS.get(dec, "○")), String(DECISIONES.get(dec, "sin veredicto"))]
	t += "[font_size=26][color=%s][b]%s[/b][/color][/font_size]\n" % ["#9fd27a" if ahora else "#ff9060", "AHORA (con la novedad)" if ahora else "ANTES (sin la novedad)"]
	if not faltan(actual).is_empty():
		t += "[color=#ff6050]Falta el interruptor: la novedad aún no está en el juego.[/color]\n"
	t += "\n[color=#ffe9a8][b]Haz esto:[/b] %s[/color]\n" % String(p["haz"])
	t += "\n[color=#c8d8a0][b]Tiene que pasar:[/b] %s[/color]\n" % String(p["pasa"])
	var mantener: bool = bool(p.get("mantener", false))
	t += "\n[b]Teclas (%s)[/b]\n%s\n" % ["mantén y mueve el ratón" if mantener else "mantén, apunta y suelta", _texto_libro()]
	t += "\n[color=#a09880]Insertar AHORA / ANTES%s\nAvPág / RePág otra prueba · Inicio sin veredicto\nF5 empezar de nuevo · Intro veredicto[/color]" % ("" if mantener else " · Fin lo hace solo (la 1)")
	_hud.text = t
	_colocar_panel.call_deferred()


func _colocar_panel() -> void:
	if _panel == null or not is_inside_tree():
		return
	_hud.custom_minimum_size = Vector2(385, 0)          # más estrecho que el de reactivos: deja ver las tres casillas del paso
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_panel.reset_size()
	_panel.position = Vector2(16.0, clampf(vp.y - _panel.size.y - 110.0, 104.0, 130.0))          # a la izquierda: los receptores y el cofre quedan a la vista
