extends "res://herramientas/prueba_camino_transitable.gd"
## 21/12/2026 · UNA PRUEBA RÁPIDA POR NIVEL DE LA RUTA. Hay cientos de pruebas y algunas pasan de 25 min: ninguna dice de un vistazo si la ruta está sana. Esta vale para cualquier
## nivel de `Niveles.RUTA_DEMO` (un nivel por proceso, que si no la escena anterior falsea la siguiente) y mira siete cosas:
##   1 · monta y queda listo (`Niveles._lista`), con Puzle3D y Zonas3D sin avisos. Los errores de script los ve el corredor (`herramientas/pruebas_ruta.py`) en el registro.
##   2 · los hechizos del libro son exactamente los de la ruta (`Niveles.hechizos_ruta`): ni uno de menos ni uno de más.
##   3 · de CADA entrada del nivel (y del punto donde aparece al cargar) se llega andando, con las colisiones de verdad, a la salida de la ruta. Lo hace
##       `prueba_camino_transitable.gd` (no se copia: esta prueba la hereda y la llama una vez por entrada, colocando antes a la jugadora en ella).
##   4 · los cofres con glifo, sello u objeto clave existen como nodo y se llega a ellos (lo mismo: lo da el camino).
##   5 · guardar en mitad del nivel (el autoguardado, que es lo que usa el juego), recargar con «Continuar» y seguir: casilla, vida, flags y cofre abierto.
##   6 · cada salida lleva a un nivel que existe y a una entrada que existe en él; se mira en el mapa de letras sin montar el destino (y, donde las salidas se crean por código,
##       como en Monte Sumicio, en los nodos del nivel ya montado y en los textos de sus scripts).
##   7 · 31/12: la otra mitad del 3: las salidas de `SALIDAS_CERRADAS` NO se alcanzan antes de su momento. Se monta el nivel otra vez con las flags que la partida trae justo
##       antes de que se abran y se anda igual (mismo andar fino y mismos enlaces), dejando cerrado solo lo de esa puerta; además se mira que se anda por el resto del nivel.
##       `puerta_abierta` pone a propósito la flag que abre cada puerta antes de medir: el 7 tiene que dar FALLO (la prueba de que muerde). `solo_cerradas` hace solo el 0 y el 7.
## La lista de niveles sale siempre de la tabla (`_niveles_de_la_tabla`): si alguien añade un tramo, esta prueba lo acepta sin tocarla.
## Con tope propio de tiempo (`tope=<s>`, 900 por defecto): un hilo vigila y, si el nivel no acaba, lo dice (FALLO … TOPE DE TIEMPO) y mata el proceso.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_nivel_ruta.gd -- <Nivel> [tope=<s>] [sin_camino] [puerta_abierta] [solo_cerradas]
## Acaba con «FALLOS: n». Las partidas van a una carpeta de prueba (no toca las ranuras de Pablo).

const CARPETA_RUTA: String = "user://prueba_nivel_ruta/"
const TOPE_DEFECTO_S: int = 900            ## s de pared para todo el nivel
const ESPERA_LISTA_MS: int = 60000         ## ms de pared como tope esperando a que el nivel esté listo
const PASOS_LEJOS: int = 6                 ## casillas que se aparta la jugadora del arranque para guardar «en mitad del nivel»
const VIDA_PRUEBA: float = 61.0            ## la vida con la que se guarda (menos que la máxima, para que se note)
const FLAG_PRUEBA: String = "pruebaruta.guardado.hecho"
const VALOR_FLAG_PRUEBA: int = 7
const S_ABRIR_COFRE: float = 8.0           ## s de juego esperando a que acabe la tapa del cofre
const FOTOGRAMAS_FORMAS: int = 260         ## fotogramas para que Terreno3D encuentre las formas de los objetos (los mismos que espera la clase de arriba)
const S_BOTIN_ASENTADO: float = 3.0       ## s de juego tras abrir el cofre hasta que el botín está en la mochila
const TOLERANCIA_VIDA: float = 2.0

## 30/12/2026 · LO QUE LA PARTIDA TRAE PUESTO al llegar a cada nivel («Nivel» o «Nivel:entrada», que gana). Sin ello la salida del nivel no existe o está cerrada.
const FLAGS_PARTIDA: Dictionary = {
	# 24/12: la salida de la cueva solo sale con el jefe vencido y la carta dejada.
	"CuevaCanouro": [HiloDemo.F_VISTO, HiloDemo.F_VENCIDO, HiloDemo.F_GRIMORIO, HiloDemo.F_BRAZALETE, HiloDemo.F_NOTA],
	# `a_gondemunde` solo se crea con el sello del agua ganado (monte_sumicio_visita.gd → EncargoMarimanta.tiene_agua).
	"MonteSumicio": [EncargoMarimanta.SELLO_GANADO + "agua", "montesumicio.leccion.partir"],      # la peña del camino, ya partida: entera lo mide el 7
	# Ida: las vigas ya han pasado y el hogar está abierto (puesto_leonardo.gd).
	"PuestoLeonardo": [HiloDemo.F_VIGAS],
	# Vuelta de la cueva: además, el Canouro vencido (quita el tronco de `a_bosque`).
	"PuestoLeonardo:desde_cueva": [HiloDemo.F_VIGAS, HiloDemo.F_VISTO, HiloDemo.F_VENCIDO, HiloDemo.F_GRIMORIO, HiloDemo.F_BRAZALETE, HiloDemo.F_NOTA],
}
## 31/12/2026 · LAS SALIDAS QUE TIENEN QUE ESTAR CERRADAS antes de su momento: nivel → casos. Solo las que hoy cierra algo de verdad en el juego. Por caso:
##   `salida` · `antes`: qué pasa cuando se abre (sale en el texto) · `flags`: lo que la partida trae ANTES de que se abra · `abre`: lo que la abre (`puerta_abierta`) ·
##   `entrada`: desde dónde se mide (sin ella, donde aparece al cargar) · `piezas`: piezas del mapa que son la puerta (ni se liberan ni se dan por abiertas) ·
##   `celdas`: casillas que la puerta tapa físicamente (cerrada, no se pisa ninguna) · `testigo`: a lo que SÍ se llega con la puerta cerrada (casilla, "hogar" o una variable
##   del nodo «Maqueta» de la escena con una casilla): sin él la comprobación saldría bien porque la jugadora no anda hasta allí.
const SALIDAS_CERRADAS: Dictionary = {
	# La reja de la arena: la abre el vigía cuando cae el Xigantón (Cueva_Terrafina.txt, jefe1_puerta / jefe1_abre).
	"Cueva_Terrafina": [{"salida": "a_salida_2", "antes": "vencer al Xigantón", "flags": [], "abre": ["cueva_terrafina.jefe1.salida"], "piezas": ["jefe1_puerta"], "testigo": Vector2i(76, 3)}],
	"BosqueProto02": [
		# La valla de la mano roja (fraga_cailiag.gd: tapa `PASO` y el nodo de la salida solo existe tras el ritual).
		{"salida": HiloDemo.SALIDA_PUESTO, "antes": "el ritual del saco", "flags": ["fraga.muralla.peaje"], "abre": [HiloDemo.F_PUESTO], "entrada": "desde_puesto",
			"celdas": [Vector2i(71, 11)], "testigo": Vector2i(71, 12)},
		# El portón de la muralla (`cat1_porton`, llave = permiso de los guardias). Sin el Brazalete a propósito: no sale el goblin de la vuelta, que aquí no se mide.
		{"salida": "a_salida_2", "antes": "enseñar el grimorio a los guardias", "flags": [HiloDemo.F_PUESTO, HiloDemo.F_VISTO, HiloDemo.F_VENCIDO, HiloDemo.F_GRIMORIO, HiloDemo.F_NOTA],
			"abre": [HiloDemo.F_PERMISO], "entrada": "desde_puesto", "piezas": ["cat1_porton"], "testigo": Vector2i(82, 4)},
	],
	"PuestoLeonardo": [
		# El hogar: `puesto.hogar_abierto` (puesto_leonardo.gd) solo con las vigas.
		{"salida": HiloDemo.SALIDA_HOGAR, "antes": "la escena de las vigas", "flags": [], "abre": [HiloDemo.F_VIGAS], "testigo": "hogar"},
		# El tronco (puesto_leonardo.gd `_tronco`): tapa sus dos casillas y apaga la salida.
		{"salida": HiloDemo.SALIDA_BOSQUE, "antes": "vencer al Canouro", "flags": [HiloDemo.F_VIGAS], "abre": [HiloDemo.F_VENCIDO],
			"celdas": [Vector2i(18, 35), Vector2i(19, 35)], "testigo": Vector2i(18, 34)},
	],
	# La salida no existe hasta dejar la carta (canouro_desenlace.gd); el testigo es el suelo donde nacerá.
	"CuevaCanouro": [{"salida": HiloDemo.SALIDA_PUESTO, "antes": "dejar la carta", "flags": [HiloDemo.F_VISTO, HiloDemo.F_VENCIDO, HiloDemo.F_GRIMORIO, HiloDemo.F_BRAZALETE],
		"abre": [HiloDemo.F_NOTA], "testigo": Vector2i(9, 14)}],
	# La salida no existe sin el sello del agua (monte_sumicio_maqueta.gd `abrir_camino_gondemunde`); el testigo es el lado de acá de la peña que cierra el camino.
	"MonteSumicio": [{"salida": "a_gondemunde", "antes": "ganar el agua y partir la peña", "flags": [], "abre": [EncargoMarimanta.SELLO_GANADO + "agua", "montesumicio.leccion.partir"], "testigo": Vector2i(13, 23)},
		# 01/01/2027: con el agua, la salida ya existe y solo la cierra la peña: ni de frente ni rodeando la empalizada.
		{"salida": "a_gondemunde", "antes": "partir la peña, con el agua ganada", "flags": [EncargoMarimanta.SELLO_GANADO + "agua"], "abre": ["montesumicio.leccion.partir"], "testigo": Vector2i(13, 23)}],
	"Ruinas_01": [
		# Las tres rejas del umbral (Ruinas_01.txt, rj_u1..3): las alza la tierra sobre la losa.
		{"salida": HiloDemo.SALIDA_TRANSITO, "antes": "poner la tierra en la losa del umbral", "flags": [], "abre": ["ruinas01.umbral.abierto"], "piezas": ["rj_u1", "rj_u2", "rj_u3"],
			"testigo": Vector2i(9, 1)},
		# El portillo atrancado (gondemunde_obras.gd `_poner_atajo`: la salida está en modo «atrancada»).
		{"salida": "a_terrazas_arriba", "antes": "cruzar el portillo desde las terrazas", "flags": [], "abre": ["gondterrazas.b3.atajo"], "testigo": Vector2i(9, 14)},
	],
}
const MIN_CASILLAS_CERRADA: int = 30      ## menos que esto, con la puerta cerrada, es que la jugadora casi no se mueve
## 30/12/2026 · Mapas que son varias salas SIN paso entre ellas: desde `en_X` se llega exactamente a `sale_X` y a los cofres de su sala. Lista explícita a propósito:
## en cualquier otro nivel, no llegar a una salida es un encierro.
const SALAS_SUELTAS: Array = ["GondCasas"]
## 30/12/2026 · Salidas que a propósito piden un hechizo para cruzar y que no hacen falta para seguir (hay otra). A pie NO se tiene que llegar: si se llega, falla (el hueco se ha cerrado).
const SALIDAS_CON_HECHIZO: Dictionary = {
	"GondTorre": {"a_calle_grua": "losas de tierra (tierra + suelo + flecha) sobre el suelo caído de la cima; lo cruza prueba_ruinas01_recorrido (3.12 y 3.13) y, sin ellas, se baja por la escalera"},
}
const PUESTO_GUION: String = "res://escenas/puesto_guardabosques_3d.gd"

var _puntos: Array = []                    ## los puntos (no las casillas) que ha pisado el andar fino en esta corrida: las salidas con E miden la distancia a ellos
var _sala: Dictionary = {}                 ## en SALAS_SUELTAS, las casillas de la sala desde la que se anda (vacío = todo el nivel)
var _salidas_cubiertas: Dictionary = {}    ## en SALAS_SUELTAS, salidas que alguna entrada ha alcanzado
var _cofres_cubiertos: Dictionary = {}     ## en SALAS_SUELTAS, cofres que caen en la sala de alguna entrada
var _fase: String = "inicio"               ## para el hilo vigilante: dónde se quedó
var _fin: bool = false
var _monto: bool = false                   ## el nivel montó y la fase 1 pudo hacerse
var _hilo: Thread = null
var _entrada_pendiente: String = ""        ## entrada donde se coloca a la jugadora al montar para la fase de camino ("" = donde aparece al cargar)
var _run_etiqueta: String = ""
var _salida_ruta: String = ""              ## id de la salida de la ruta en este nivel ("" = es el último)
var _destino_ruta: String = ""
var _entradas_vivas: Array = []            ## [{nombre, celda}] de los nodos `entrada_nivel` del nivel montado
var _celda_inicio: Vector2i = Vector2i(-1, -1)
var _especiales: Dictionary = {}           ## id del cofre con glifo, sello u objeto clave → por qué
var _especiales_fallan: int = 0
var _pisadas_todas: Dictionary = {}        ## casillas que pisa el andar fino (con los enlaces reales del nivel), en esta corrida
var _avisados: Dictionary = {}             ## casillas de paso estrecho ya avisadas
var _arenas_de_jefe: Array = []            ## Rect2i: arenas cuyo jefe cierra su boca al despertar y la abre al caer; la prueba no lo mata, así que desde dentro no se mide lo de fuera
var _salidas_vivas: Array = []             ## [{id, destino}] de los nodos `salida_nivel`
var _puerta_abierta: bool = false          ## `puerta_abierta`: se pone la flag que abre antes de medir lo cerrado (tiene que fallar)


func _escenario() -> void:
	var nivel: String = ""
	var tope_s: int = TOPE_DEFECTO_S
	var con_camino: bool = true
	var solo_cerradas: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tope="):
			tope_s = a.substr(5).to_int()
		elif a.begins_with("tapar="):
			pass                                     # lo lee `_casilla_a_tapar`
		elif a == "sin_camino":
			con_camino = false
		elif a == "puerta_abierta":
			_puerta_abierta = true
		elif a == "solo_cerradas":
			solo_cerradas = true
		elif not a.begins_with("-"):
			nivel = a
	if nivel == "":          # antes de arrancar el vigilante: así no queda un hilo sin recoger
		_saltar_prueba("prueba_nivel_ruta pide el nivel como argumento (-- <Nivel>): la lanza tools\\pruebas_ruta.cmd, un nivel por proceso")
		return
	_hilo = Thread.new()
	_hilo.start(_vigilar.bind(tope_s))
	var niveles: Array = _niveles_de_la_tabla()
	_ok("0 %s está en la tabla Niveles.RUTA_DEMO" % nivel, niveles.has(nivel), str(niveles))
	if niveles.has(nivel):
		# 24/12: BosqueProto02 y PuestoLeonardo salen dos veces; vale la ÚLTIMA fila (la que sigue hacia delante: la otra salida solo está con su flag).
		for t in Niveles.RUTA_DEMO:
			if String(t[0]) == nivel:
				_salida_ruta = String(t[1])
				_destino_ruta = String(t[2])
		print("      nivel %s · salida de la ruta: %s" % [nivel, ("«%s» → %s" % [_salida_ruta, _destino_ruta]) if _salida_ruta != "" else "ninguna (último de la tabla)"])
		_ok("0 %s tiene escena (Niveles.ESCENAS)" % nivel, Niveles.existe(nivel), Niveles.escena_de(nivel))
		if Niveles.existe(nivel):
			Partida.carpeta = CARPETA_RUTA
			Partida.continuar = false
			_vaciar_carpeta()
			if not solo_cerradas:
				await _fase_montaje(nivel)
			if con_camino and (_monto or solo_cerradas):
				if not solo_cerradas:
					await _fase_camino(nivel)
				await _fase_cerradas(nivel)
			elif con_camino:
				print("AVISO %s: no se sigue con el camino porque el nivel no montó" % nivel)
	_vaciar_carpeta()
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.AUTOGUARDADO_EN_HEADLESS = false
	Partida.continuar = false
	_fin = true
	_hilo.wait_to_finish()


## El perro guardián: corre en su hilo (el camino fino es un bucle sin esperas, un temporizador del juego no se oiría).
func _vigilar(tope_s: int) -> void:
	var t0: int = Time.get_ticks_msec()
	while not _fin and Time.get_ticks_msec() - t0 < tope_s * 1000:
		OS.delay_msec(500)
	if not _fin:
		print("FALLO 9 TOPE DE TIEMPO: el nivel no acabó en %d s (se quedó en la fase «%s»)" % [tope_s, _fase])
		print("FALLOS: %d" % (_fallos + 1))
		OS.kill(OS.get_process_id())


## Los niveles de la ruta, en orden, SALIDOS DE LA TABLA: el primero de cada tramo y el destino del último.
func _niveles_de_la_tabla() -> Array:
	var r: Array = []
	for t in Niveles.RUTA_DEMO:
		var origen: String = String(t[0])
		var destino: String = String(t[2]).get_slice(Niveles.SEPARADOR, 0)
		if origen != "" and not r.has(origen):
			r.append(origen)
		if destino != "" and not r.has(destino):
			r.append(destino)
	# 22/12/2026: GondCasas, GondPrision y GondTorre se juegan dentro de la ruta (cuelgan de Ruinas_01) pero no tienen fila propia en la tabla: salen de `Niveles.SUBNIVELES`.
	for sub in Niveles.SUBNIVELES:
		if not r.has(String(sub)):
			r.append(String(sub))
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  Fase 1: montar, hechizos, cofres, guardar y salidas
# ---------------------------------------------------------------------------------------------------------------------

func _fase_montaje(nivel: String) -> void:
	_fase = "montaje"
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false                         # el kit de verdad de cada escena
	var horneado: bool = HorneadorNivel.existe_nivel(nivel)
	if nivel == "MonteSumicio":
		await _comprobar_sin_agua(nivel, horneado)
		Flags.nuevo()
		Estado.nuevo()
	_antes_de_cargar(nivel)
	await cargar(Niveles.escena_de(nivel), horneado)
	if maqueta == null or jugador == null:
		return
	_monto = true
	# 1 · listo
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	_ok("1 %s monta y queda listo (Niveles._lista)" % nivel, Niveles._lista(self, maqueta), "%d ms de pared" % (Time.get_ticks_msec() - t0))
	var sin_compilar: Array = _scripts_sin_compilar(Niveles.escena_de(nivel))
	_ok("1 %s: los scripts de su escena compilan" % nivel, sin_compilar.is_empty(), "no compilan: %s" % str(sin_compilar))
	await avanzar(30)
	await _preparar_nivel(nivel)
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var zonas: Node = maqueta.get_node_or_null("Zonas3D")
	_ok("1 %s: Puzle3D monta sus piezas sin avisos" % nivel, pz == null or pz.avisos.is_empty(), str(pz.avisos) if pz != null else "")
	_ok("1 %s: Zonas3D lee sus zonas sin avisos" % nivel, zonas == null or (zonas.get("avisos") as Array).is_empty(), str(zonas.get("avisos")) if zonas != null else "")
	_celda_inicio = celda_jugador()
	for e in get_nodes_in_group("entrada_nivel"):
		if is_instance_valid(e):
			_entradas_vivas.append({"nombre": String(e.get("nombre")), "celda": e.get("celda")})
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s):
			_salidas_vivas.append({"id": String(s.name), "destino": String(s.get("destino"))})
	print("      aparece en %s · entradas: %s · salidas montadas: %s" % [str(_celda_inicio), str(_entradas_vivas), str(_salidas_vivas)])
	# 2 · hechizos
	_fase = "hechizos"
	_comprobar_hechizos(nivel)
	# 4 · cofres especiales
	_fase = "cofres"
	_comprobar_cofres(nivel, pz)
	# 6 · salidas
	_fase = "salidas"
	_comprobar_salidas(nivel)
	# 5 · guardar, recargar, seguir
	_fase = "guardado"
	await _comprobar_guardado(nivel, horneado)
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		jugador = null
		await avanzar(6)


func _antes_de_cargar(nombre: String) -> void:
	var clave: String = nombre + ":" + _entrada_pendiente
	for f in FLAGS_PARTIDA.get(clave, FLAGS_PARTIDA.get(nombre, [])):
		Flags.i().poner(String(f))


## 30/12/2026: la otra mitad de la regla de Sumicio: sin el sello del agua no hay camino a Gondemunde.
func _comprobar_sin_agua(nivel: String, horneado: bool) -> void:
	await cargar(Niveles.escena_de(nivel), horneado)
	if maqueta == null:
		return
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	await avanzar(30)
	_comprobar_hechizos(nivel)                       # recién llegada: exactamente los de la ruta, sin agua
	_ok("6 %s: sin el sello del agua la salida «%s» no existe" % [nivel, _salida_ruta], _salida_viva(_salida_ruta) == null)
	maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)


func _conjunto(v: Variant) -> Array:
	var r: Array = []
	for x in v:
		r.append(String(x))
	r.sort()
	return r


func _comprobar_hechizos(nivel: String) -> void:
	var esperado: Dictionary = Niveles.hechizos_ruta(nivel)
	# 30/12/2026: un sello ya ganado en la partida se suma encima de los de la ruta (lo rearma el juego: `EncargoMarimanta.rearmar_sellos`, Puzle3D).
	var sellos_debe: Array = Array(esperado.get("sellos", [])).duplicate()
	for f in Flags.i().nombres(EncargoMarimanta.SELLO_GANADO):
		var sello: String = String(f).trim_prefix(EncargoMarimanta.SELLO_GANADO)
		if not sellos_debe.has(sello):
			sellos_debe.append(sello)
	esperado["sellos"] = sellos_debe
	var ahora: Dictionary = {"sellos": _conjunto(Repertoire.active_elements()), "glifos": _conjunto(Repertoire.active_sigils())}
	var detalle: Array = []
	for clave in ["sellos", "glifos"]:
		var debe: Array = _conjunto(esperado.get(clave, []))
		var tiene: Array = ahora[clave]
		var faltan: Array = []
		var sobran: Array = []
		for x in debe:
			if not tiene.has(x):
				faltan.append(x)
		for x in tiene:
			if not debe.has(x):
				sobran.append(x)
		if not faltan.is_empty() or not sobran.is_empty():
			detalle.append("%s: faltan %s, sobran %s" % [clave, str(faltan), str(sobran)])
	_ok("2 %s: los hechizos del libro son los de la ruta (sellos %s · glifos %s)" % [nivel, str(ahora["sellos"]), str(ahora["glifos"])], detalle.is_empty(), "; ".join(detalle))


## Los cofres que dan un glifo, un sello o un objeto clave: se anotan en `_especiales` (el camino los comprueba luego) y se mira que cada uno del mapa existe montado.
func _comprobar_cofres(nivel: String, pz: Puzle3D) -> void:
	_especiales.clear()
	for c in get_nodes_in_group("e_cofre"):
		if not is_instance_valid(c):
			continue
		var da_v: Variant = c.get("da")
		var por: String = _por_que_especial(_texto_de(c, "glifo"), _texto_de(c, "sello"), da_v if da_v is Array else [])
		if por != "":
			_especiales[String(c.name)] = por
	var faltan: Array = []
	var del_mapa: int = 0
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza" or t[2] != "cofre":
			continue
		var glifo: String = ""
		var sello: String = ""
		var da: Array = []
		for k in range(5, t.size()):
			if t[k].begins_with("glifo="):
				glifo = t[k].substr(6)
			elif t[k].begins_with("sello="):
				sello = t[k].substr(6)
			elif t[k].begins_with("da="):
				for par in t[k].substr(3).split("+", false):
					da.append({"que": par.get_slice(":", 0)})
		if _por_que_especial(glifo, sello, da) == "":
			continue
		del_mapa += 1
		var nodo: Node = pz.nodo(t[1]) if pz != null else null
		if nodo == null or not nodo.is_in_group("e_cofre"):
			faltan.append(t[1])
	_ok("4 %s: los %d cofres del mapa con glifo, sello u objeto clave existen montados (en total, con los hechos por código: %d)" % [nivel, del_mapa, _especiales.size()],
		faltan.is_empty(), "faltan: %s" % str(faltan))
	if not _especiales.is_empty():
		print("      cofres especiales: %s" % str(_especiales))


## 30/12/2026: en el grupo `e_cofre` hay también tinteros (`TinteroSavia3D`), que dan un glifo pero no tienen `sello`, `calidad` ni `es_cerrado`. `String(null)` es un error
## de script y la cueva se quedaba sin medir: una propiedad que el nodo no tiene se lee como «».
func _texto_de(o: Object, propiedad: String) -> String:
	var v: Variant = o.get(propiedad)
	return "" if v == null else String(v)


func _por_que_especial(glifo: String, sello: String, da: Array) -> String:
	if glifo != "":
		return "glifo " + glifo
	if sello != "":
		return "sello " + sello
	for d in da:
		var id: String = String((d as Dictionary).get("que", ""))
		if id != "" and Objetos.existe(id) and Objetos.categoria_bd(id) in ["clave", "glifo"]:
			return "clave " + id
	return ""


# ---------------------------------------------------------------------------------------------------------------------
#  6 · salidas y entradas, sin montar el destino
# ---------------------------------------------------------------------------------------------------------------------

func _comprobar_salidas(nivel: String) -> void:
	var todas: Dictionary = {}                      # id → destino
	for s in _salidas_del_mapa(nivel):
		todas[String(s["id"])] = String(s["destino"])
	for s in _salidas_vivas:
		todas[String(s["id"])] = String(s["destino"])
	_ok("6 %s tiene salidas" % nivel, not todas.is_empty() or _salida_ruta == "", str(todas))
	var compilados: Dictionary = {}
	for id in todas:
		var destino: String = todas[id]
		var p: PackedStringArray = Niveles.partir(destino)
		if p.is_empty():
			_ok("6 %s: la salida «%s» tiene un destino bien escrito (<Nivel>:<entrada>)" % [nivel, id], false, "«%s»" % destino)
			continue
		var existe: bool = Niveles.existe(p[0])
		var como: String = _entrada_existe(p[0], p[1]) if existe else ""
		_ok("6 %s: la salida «%s» lleva a %s, que existe y tiene la entrada «%s»" % [nivel, id, p[0], p[1]], existe and como != "",
			"nivel %s · entrada %s" % ["existe" if existe else "NO EXISTE", "no está en ningún sitio" if como == "" else "(" + como + ")"])
		if existe and not compilados.has(p[0]):
			var malos: Array = _scripts_sin_compilar(Niveles.escena_de(p[0]))
			compilados[p[0]] = true
			_ok("6 %s: los scripts de la escena de %s (el destino de «%s») compilan" % [nivel, p[0], id], malos.is_empty(), "no compilan: %s" % str(malos))
		if como == "texto de script":
			print("AVISO 6 %s: la entrada «%s» de %s solo se encontró como texto en sus scripts (las crea el código): no se puede comprobar sin montarlo" % [nivel, p[1], p[0]])
	if _salida_ruta != "":
		_ok("6 %s: la salida de la ruta «%s» existe y lleva a %s" % [nivel, _salida_ruta, _destino_ruta], todas.get(_salida_ruta, "") == _destino_ruta, "lleva a «%s»" % todas.get(_salida_ruta, "(no existe)"))


## Los scripts de una escena (los `ext_resource` de tipo Script de su .tscn) que no compilan: `load` da null o el script no se puede instanciar. Pasó el 21/12 con Ruinas_01
## (gondemunde_torre.gd): el nivel de salida monta bien y falla al precargar su destino. El motor ya escribe «SCRIPT ERROR»; esto lo dice con el nombre del script.
func _scripts_sin_compilar(escena: String) -> Array:
	var malos: Array = []
	for l in FileAccess.get_file_as_string(escena).split("\n"):
		if l.begins_with("[ext_resource") and l.contains("type=\"Script\""):
			var a: int = l.find("path=\"") + 6
			var ruta: String = l.substr(a, l.find("\"", a) - a)
			var s: Script = load(ruta) as Script
			if s == null or not s.can_instantiate():
				malos.append(ruta)
	return malos


## Las salidas que dice el mapa de letras: [{id, destino}].
func _salidas_del_mapa(nivel: String) -> Array:
	var r: Array = []
	for linea in FileAccess.get_file_as_string(Exportador.ruta_mapa(nivel)).split("\n"):
		var s: String = String(linea).strip_edges()
		if not s.begins_with(";"):
			continue
		var t: PackedStringArray = s.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "salida":
			for k in range(5, t.size()):
				if t[k].begins_with("a="):
					r.append({"id": t[1], "destino": t[k].substr(2)})
	return r


## ¿Existe la entrada `entrada` en el nivel `nivel`, sin montarlo? Devuelve cómo se supo: «mapa» (su `; pieza <id> entrada`), «nivel horneado» o «texto de script» (las crea el código y el
## nombre sale escrito entre comillas en un script de su escena); "" si no está.
func _entrada_existe(nivel: String, entrada: String) -> String:
	for linea in FileAccess.get_file_as_string(Exportador.ruta_mapa(nivel)).split("\n"):
		var s: String = String(linea).strip_edges()
		if not s.begins_with(";"):
			continue
		var t: PackedStringArray = s.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1] == entrada and t[2] == "entrada":
			return "mapa"
	var literal: String = "\"%s\"" % entrada
	# 22/12/2026: los nombres de la ruta viven en `HiloDemo` y el código de la escena escribe la constante, no la cadena.
	var formas: Array = [literal]
	var constantes: Dictionary = (load("res://nucleo/hilo_demo.gd") as GDScript).get_script_constant_map()
	for k in constantes:
		if constantes[k] is String and constantes[k] == entrada:
			formas.append("HiloDemo.%s" % k)
	var escena: String = Niveles.escena_de(nivel)
	if HorneadorNivel.existe_nivel(nivel) and FileAccess.get_file_as_string(HorneadorNivel.ruta(nivel)).contains(literal):
		return "nivel horneado"
	var texto: String = FileAccess.get_file_as_string(escena)
	for l in texto.split("\n"):
		if l.begins_with("[ext_resource") and l.contains("type=\"Script\""):
			var a: int = l.find("path=\"") + 6
			var ruta: String = l.substr(a, l.find("\"", a) - a)
			var codigo: String = FileAccess.get_file_as_string(ruta) if FileAccess.file_exists(ruta) else ""
			for forma in formas:
				if codigo.contains(forma):
					return "texto de script"
	return ""


# ---------------------------------------------------------------------------------------------------------------------
#  5 · guardar, recargar, seguir
# ---------------------------------------------------------------------------------------------------------------------

func _comprobar_guardado(nivel: String, horneado: bool) -> void:
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	var lejos: Vector2i = _casilla_lejos(celda_jugador(), PASOS_LEJOS)
	colocar_jugador(lejos)
	await avanzar(3)
	var donde: Vector2i = celda_jugador()
	var vida: float = minf(VIDA_PRUEBA, Estado.i().vida_max - 1.0)
	jugador.set("vida", vida)
	Flags.i().poner(FLAG_PRUEBA, VALOR_FLAG_PRUEBA)
	# Un cofre llano (sin glifo, sello ni ceremonia) se abre de verdad: la flag y el botín tienen que sobrevivir.
	var cofre: Node = _cofre_llano()
	var flag_cofre: String = ""
	if cofre == null:
		print("AVISO 5 %s: no hay un cofre llano cerrado para probar que «cofre abierto» sobrevive al guardado" % nivel)
	else:
		flag_cofre = String(cofre.get("flag_abierto"))
		var empezo: bool = false
		for _i in range(20):
			if bool(cofre.call("abrir")):
				empezo = true
				break
			await avanzar_s(0.5)
		var t_ini: float = reloj.t
		while empezo and reloj.t - t_ini < S_ABRIR_COFRE and not bool(cofre.get("es_abierto")):
			await process_frame
		_ok("5 %s: el cofre «%s» se abre y deja su flag «%s»" % [nivel, cofre.name, flag_cofre], empezo and bool(cofre.get("es_abierto")) and Flags.i().tiene(flag_cofre),
			"empezó %s · abierto %s · flag %s" % [str(empezo), str(cofre.get("es_abierto")), str(Flags.i().tiene(flag_cofre))])
	await avanzar_s(S_BOTIN_ASENTADO)            # el botín del cofre llega a la mochila un poco después de abrirse (Bosque01, 22/12: se medía antes y la ranura traía una gema de más)
	var oro: int = Estado.i().oro
	var items: Dictionary = Estado.i().items.duplicate(true)
	var sellos: Array = _conjunto(Repertoire.active_elements())
	var glifos: Array = _conjunto(Repertoire.active_sigils())
	_ok("5 %s: guardar en mitad del nivel (autoguardado) escribe la ranura" % nivel, Partida.autoguardar(self, "prueba_nivel_ruta") and Partida.existe(Partida.RANURA_AUTO))
	var d: Dictionary = Partida.leer(Partida.RANURA_AUTO)
	var j: Dictionary = d.get("jugadora", {}) if d.get("jugadora", {}) is Dictionary else {}
	_ok("5 %s: la ranura apunta a este nivel" % nivel, String(j.get("mapa_actual", "")) == nivel, "mapa_actual «%s»" % String(j.get("mapa_actual", "")))
	# Se tira todo y se recarga por el camino de «Continuar»: preparar_carga + montar el nivel (PruebaTest2 llama a aplicar_continuar).
	maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()
	_ok("5 %s: antes de recargar no queda nada de la partida" % nivel, not Flags.i().tiene(FLAG_PRUEBA) and (Estado.i().oro != oro or oro == 0))
	Partida.preparar_carga(Partida.RANURA_AUTO)
	await cargar(Niveles.escena_de(nivel), horneado)
	if maqueta == null or jugador == null:
		return
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	await avanzar(30)
	_ok("5 %s: «Continuar» se gastó (un solo uso)" % nivel, not Partida.continuar and Partida.ranura_a_cargar == -1)
	_ok("5 %s: recargada, la jugadora vuelve a su casilla %s" % [nivel, str(donde)], celda_jugador() == donde, "está en %s" % str(celda_jugador()))
	_ok("5 %s: recargada, la vida es %.0f" % [nivel, vida], absf(float(jugador.get("vida")) - vida) <= TOLERANCIA_VIDA, "es %.1f" % float(jugador.get("vida")))
	_ok("5 %s: recargada, la flag de la partida sigue (%s = %d)" % [nivel, FLAG_PRUEBA, VALOR_FLAG_PRUEBA], Flags.i().valor(FLAG_PRUEBA, 0) == VALOR_FLAG_PRUEBA, str(Flags.i().valor(FLAG_PRUEBA, "no está")))
	_ok("5 %s: recargada, el oro (%d) y la mochila siguen" % [nivel, oro], Estado.i().oro == oro and Estado.i().items == items, "oro %d · mochila %s / %s" % [Estado.i().oro, str(Estado.i().items), str(items)])
	_ok("5 %s: recargada, el libro tiene los mismos sellos y glifos" % nivel, _conjunto(Repertoire.active_elements()) == sellos and _conjunto(Repertoire.active_sigils()) == glifos,
		"sellos %s · glifos %s" % [str(_conjunto(Repertoire.active_elements())), str(_conjunto(Repertoire.active_sigils()))])
	if cofre != null:
		var otro: Node = _cofre_con_flag(flag_cofre)
		_ok("5 %s: recargada, el cofre «%s» sigue abierto" % [nivel, cofre.name], otro != null and bool(otro.get("es_abierto")), "es_abierto %s" % (str(otro.get("es_abierto")) if otro != null else "no hay cofre"))
	await avanzar_s(1.5)
	_ok("5 %s: y se sigue jugando: la jugadora vive y puede lanzar" % nivel, not bool(jugador.get("muerto")) and jugador.puede_lanzar())


func _cofre_llano() -> Node:
	for c in get_nodes_in_group("e_cofre"):
		if not is_instance_valid(c) or c.get("es_cerrado") != true:      # el tintero no lo tiene: `bool(null)` también es un error de script
			continue
		if _texto_de(c, "flag_abierto") == "" or _texto_de(c, "glifo") != "" or _texto_de(c, "sello") != "" or _texto_de(c, "calidad") != "" or c.get("cera") != null:
			continue
		if bool(c.call("sellado_cumplido")):
			return c
	return null


func _cofre_con_flag(flag: String) -> Node:
	for c in get_nodes_in_group("e_cofre"):
		if is_instance_valid(c) and _texto_de(c, "flag_abierto") == flag:
			return c
	return null


## Una casilla que se pisa a `pasos` casillas de `desde` (o la más lejana que haya).
func _casilla_lejos(desde: Vector2i, pasos: int) -> Vector2i:
	var visto: Dictionary = {desde: 0}
	var cola: Array = [desde]
	var k: int = 0
	var mejor: Vector2i = desde
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		if int(visto[c]) >= pasos:
			return c
		for dir in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + dir
			if not visto.has(v) and Terreno3D.en_mapa(v) and _pisable(v):
				visto[v] = int(visto[c]) + 1
				cola.append(v)
				mejor = v
	return mejor


func _vaciar_carpeta() -> void:
	var dir_abs: String = ProjectSettings.globalize_path(CARPETA_RUTA)
	if DirAccess.dir_exists_absolute(dir_abs):
		for f in DirAccess.get_files_at(dir_abs):
			DirAccess.remove_absolute(dir_abs.path_join(f))


# ---------------------------------------------------------------------------------------------------------------------
#  3 · el camino, una vez por entrada (lo hace prueba_camino_transitable.gd)
# ---------------------------------------------------------------------------------------------------------------------

func _fase_camino(nivel: String) -> void:
	var corridas: Array = [{"etiqueta": "el punto donde aparece al cargar", "entrada": ""}]
	for e in _entradas_vivas:
		var c: Vector2i = e["celda"]
		if c.distance_to(_celda_inicio) > 1.5:
			corridas.append({"etiqueta": "la entrada «%s»" % String(e["nombre"]), "entrada": String(e["nombre"])})
	var primera: bool = true
	for r in corridas:
		_fase = "camino desde " + String(r["etiqueta"])
		_run_etiqueta = String(r["etiqueta"])
		_entrada_pendiente = String(r["entrada"])
		await _comprobar(nivel)
		Partida.carpeta = CARPETA_RUTA
		if primera and not _especiales.is_empty() and _especiales_fallan == 0:
			_ok("4 %s: se llega andando a los %d cofres con glifo, sello u objeto clave" % [nivel, _especiales.size()], true, str(_especiales.keys()))
		primera = false
	_entrada_pendiente = ""
	if SALAS_SUELTAS.has(nivel):
		var sueltas: Array = []
		for s in _salidas_vivas:
			if not _salidas_cubiertas.has(String(s["id"])):
				sueltas.append(String(s["id"]))
		for id in _especiales:
			if not _cofres_cubiertos.has(id):
				sueltas.append(id)
		_ok("3 %s: cada salida y cofre del mapa cae en la sala de alguna entrada y se llega desde ella" % nivel, sueltas.is_empty(), "sin cubrir: %s" % str(sueltas))


## Tras montar para el camino: se coloca a la jugadora en la entrada que toca y se mira que el plano da por alcanzables la salida de la ruta y los cofres especiales.
func _preparar_nivel(nombre: String) -> void:
	await super._preparar_nivel(nombre)
	_puntos = []
	_pisadas_todas = {}
	_sala = {}
	if not _fase.begins_with("camino") or maqueta == null or jugador == null:
		return
	if _entrada_pendiente != "":
		await _colocar_en_entrada(nombre, _entrada_pendiente)
	if _entrada_pendiente != "":
		for arena in _arenas_de_jefe:
			if (arena as Rect2i).has_point(celda_jugador()):
				print("AVISO 3 %s desde %s: la entrada está dentro de la arena de un jefe (%s): su boca se abre al caer el jefe y la prueba no lo mata; no se mide el camino hacia fuera desde aquí" % [nombre, _run_etiqueta, str(arena)])
				return
	# 22/12 (Bosque 01): si se llega lo dice el andar fino con las colisiones de verdad y los puzles abiertos, no el plano por casillas (`Terreno3D.bloqueada` da por cerrada
	# una casilla entera que solo roza la colisión de una pieza: el pasillo seguía abierto por un lado).
	var andado: Dictionary = await _andar_con_puzles_abiertos()
	var abre: Dictionary = andado["abre"]
	var inicio_fino: Vector3 = andado["desde"]
	var pisadas: Dictionary = andado["pisadas"]
	_pisadas_todas = pisadas
	if pisadas.size() <= 4:
		_explicar_encierro(inicio_fino, abre)
	if SALAS_SUELTAS.has(nombre):
		_comprobar_sala_suelta(nombre, pisadas)
	var ruta: String = _salida_ruta
	# El Puesto sale dos veces en RUTA_DEMO: en la ida (Canouro vivo) la salida de la ruta es el hogar; `a_bosque` la tapa el tronco.
	if nombre == HiloDemo.N_PUESTO and not Flags.i().tiene(HiloDemo.F_VENCIDO):
		ruta = HiloDemo.SALIDA_HOGAR
	if ruta != "":
		var c: Vector2i = _celda_de_salida(ruta)
		var llega: bool = c.x >= 0 and _salida_alcanzada(ruta, pisadas)
		_ok("3 %s desde %s: a pie, con las colisiones de verdad, se llega a la salida de la ruta «%s»" % [nombre, _run_etiqueta, ruta], llega, "salida en %s · %d casillas pisadas" % [str(c), pisadas.size()])
		if llega:
			_avisar_pasos_estrechos(nombre, pisadas, abre, c)
	for id in (SALIDAS_CON_HECHIZO.get(nombre, {}) as Dictionary):
		_ok("3 %s desde %s: a «%s» no se llega a pie, pide un hechizo" % [nombre, _run_etiqueta, id], _celda_de_salida(id).x >= 0 and not _salida_alcanzada(id, pisadas), String(SALIDAS_CON_HECHIZO[nombre][id]))
	if nombre == HiloDemo.N_PUESTO and _entrada_pendiente == "desde_cueva":
		await _comprobar_salir_del_puesto(nombre, abre)
	for id in _especiales:
		var nodo: Node = null
		for cf in get_nodes_in_group("e_cofre"):
			if is_instance_valid(cf) and String(cf.name) == id:
				nodo = cf
		var cc: Vector2i = nodo.get("celda") if nodo != null else Vector2i(-1, -1)
		if not _sala.is_empty() and not _sala.has(cc):
			continue                                  # de otra sala
		var llega_c: bool = nodo != null and (pisadas.has(cc) or _junto(pisadas, cc))
		if not llega_c:
			_especiales_fallan += 1
		_ok("4 %s desde %s: a pie se llega al cofre «%s» (%s)" % [nombre, _run_etiqueta, id, _especiales[id]], llega_c, "cofre en %s" % str(cc))
		if llega_c:
			_avisar_pasos_estrechos(nombre, pisadas, abre, cc)


func _colocar_en_entrada(nombre: String, entrada: String) -> void:
	var e: Node = null
	for n in get_nodes_in_group("entrada_nivel"):
		if is_instance_valid(n) and String(n.get("nombre")) == entrada:
			e = n
	_ok("3 %s: la entrada «%s» existe" % [nombre, entrada], e != null)
	if e != null:
		Niveles.colocar(maqueta, e)
		await avanzar(5)


## Resuelve los puzles y anda desde donde está la jugadora, con los enlaces del nivel: {pisadas, abre, desde}. `piezas_cerradas` y `celdas_cerradas` (apartado 7) son la puerta
## que se está midiendo: sus casillas ni se liberan ni se dan por abiertas, así que se quedan como las tenga el juego.
func _andar_con_puzles_abiertos(piezas_cerradas: Array = [], celdas_cerradas: Array = []) -> Dictionary:
	var cerradas: Dictionary = {}
	for c in celdas_cerradas:
		cerradas[c] = true
	var piezas_vistas: Array = []
	for linea in _m["lineas"]:
		var tp: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if tp.size() >= 5 and tp[0] == "pieza" and tp[3].is_valid_int() and tp[4].is_valid_int() and piezas_cerradas.has(tp[1]):
			piezas_vistas.append(tp[1])
			for q in _celdas_que_abre(tp):
				cerradas[q] = true
	if not piezas_cerradas.is_empty():
		_ok("7 %s: las piezas de la puerta están en el mapa (%s)" % [_nivel_actual, str(piezas_cerradas)], piezas_vistas.size() == piezas_cerradas.size(), "encontradas: %s" % str(piezas_vistas))
	# 30/12/2026: puzle resuelto = casilla libre, como hace el juego (p. ej. las raíces quemadas) y la clase de arriba antes de SU andar; dejándolas bloqueadas, el
	# cuerpo de la jugadora las veía como pared desde la casilla de al lado y no salía de ellas.
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int() and CIERRAN.has(t[2]):
			for q in _celdas_que_abre(t):
				if not cerradas.has(q) and Terreno3D.bloqueada(q):
					Terreno3D.liberar_celda(q)
	var abre: Dictionary = _casillas_que_abre_un_puzle()
	for q in cerradas:
		abre.erase(q)
	for tapada in _casillas_a_tapar():
		Terreno3D.bloquear_celda_completa(tapada)
		abre.erase(tapada)                               # 30/12/2026: una casilla de puzle tapada se colaba sin preguntar al juego
		print("      PRUEBA DE CORTE: la casilla %s se tapa a propósito (`tapar=`); tiene que salir un FALLO" % str(tapada))
	var filas: PackedStringArray = _m["filas"]
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			if filas[y][x] != "#" and filas[y][x] != "~":
				var c0: Vector2i = Vector2i(x, y)
				Terreno3D.es_parcial(c0, true)                # las formas de los objetos se buscan al preguntar: se piden todas y se espera
				Terreno3D.es_parcial(c0 + Vector2i(1, 0), true)
				Terreno3D.es_parcial(c0 + Vector2i(0, 1), true)
	await avanzar(FOTOGRAMAS_FORMAS)
	var desde: Vector3 = jugador.position
	var pisadas: Dictionary = await _con_enlaces(_andar_fino(abre), abre)
	return {"pisadas": pisadas, "abre": abre, "desde": desde}


# ---------------------------------------------------------------------------------------------------------------------
#  7 · lo que todavía no tiene que abrirse
# ---------------------------------------------------------------------------------------------------------------------

func _fase_cerradas(nivel: String) -> void:
	var casos: Array = SALIDAS_CERRADAS.get(nivel, [])
	if casos.is_empty():
		print("      %s: ninguna salida que tenga que estar cerrada antes de tiempo (SALIDAS_CERRADAS)" % nivel)
	for caso in casos:
		await _comprobar_cerrada(nivel, caso)


func _comprobar_cerrada(nivel: String, caso: Dictionary) -> void:
	var id: String = String(caso["salida"])
	var antes: String = String(caso["antes"])
	_fase = "cerrada «%s»" % id
	_run_etiqueta = "«%s» cerrada" % id
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	Partida.carpeta = CARPETA_RUTA
	Partida.continuar = false
	for f in caso["flags"]:
		Flags.i().poner(String(f))
	if _puerta_abierta:
		for f in caso["abre"]:
			Flags.i().poner(String(f))
		print("      PRUEBA DE CORTE: se abre a propósito «%s» con %s (`puerta_abierta`); tiene que salir un FALLO" % [id, str(caso["abre"])])
	await cargar(Niveles.escena_de(nivel), HorneadorNivel.existe_nivel(nivel))
	if maqueta == null or jugador == null:
		_ok("7 %s: monta para medir la salida «%s» cerrada" % [nivel, id], false)
		return
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	await avanzar(30)
	await _preparar_nivel(nivel)
	await avanzar_s(1.0)
	if String(caso.get("entrada", "")) != "":
		await _colocar_en_entrada(nivel, String(caso["entrada"]))
	var andado: Dictionary = await _andar_con_puzles_abiertos(caso.get("piezas", []), caso.get("celdas", []))
	var pisadas: Dictionary = andado["pisadas"]
	var testigo: Variant = caso["testigo"]
	_ok("7 %s: antes de %s se anda por el resto del nivel (hasta %s)" % [nivel, antes, str(testigo)], pisadas.size() >= MIN_CASILLAS_CERRADA and _testigo_alcanzado(testigo, pisadas),
		"%d casillas pisadas (mínimo %d) · testigo alcanzado: %s" % [pisadas.size(), MIN_CASILLAS_CERRADA, str(_testigo_alcanzado(testigo, pisadas))])
	var coladas: Array = []
	for c in caso.get("celdas", []):
		if pisadas.has(c):
			coladas.append(c)
	var existe: bool = _salida_viva(id) != null
	var llega: bool = _salida_alcanzada(id, pisadas, true)
	var como: String = "SE LLEGA o la puerta se cruza"
	if not llega and coladas.is_empty():
		como = "el nodo existe y no se alcanza" if existe else "ni existe como nodo"
	_ok("7 %s: antes de %s la salida «%s» está cerrada (%s)" % [nivel, antes, id, como], not llega and coladas.is_empty(),
		"nodo %s · salida alcanzada %s · casillas de la puerta pisadas %s" % [str(existe), str(llega), str(coladas)])
	maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)


func _testigo_alcanzado(testigo: Variant, pisadas: Dictionary) -> bool:
	if testigo is Vector2i:
		return pisadas.has(testigo)
	if String(testigo) == "hogar":
		var puesto: Node = _nodo_del_puesto()
		if puesto == null:
			return false
		var k_puesto: Dictionary = (puesto.get_script() as Script).get_script_constant_map()
		return _punto_a_tiro(puesto.call("punto_hogar"), k_puesto["ALCANCE_HOGAR"], (puesto.get("salas_def") as Dictionary)["cabana"]["rect"])
	var duenio: Node = maqueta.get_node_or_null("Maqueta")      # Monte Sumicio: la maqueta del pueblo cuelga de la escena
	var v: Variant = duenio.get(String(testigo)) if duenio != null else null
	return v is Vector2i and pisadas.has(v)


func _se_pisa_origen(pisadas: Dictionary, abre: Dictionary, c: Vector2i) -> bool:
	if pisadas.has(c):
		return true
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if abre.has(c + d) and (pisadas.has(c + d) or pisadas.has(c + d * 2)):
			return true
	return false


## 22/12/2026 · Zonas que se unen sin andar (Ruinas 01: las plantas de la torre se unen por las escaleras y por la puerta con las tres obras hechas). Un nodo del nivel con `enlaces()`
## ([{desde, a, abierto}]) dice cuáles son, y esta prueba usa los REALES: desde lo ya pisado, cada enlace abierto cuyo `desde` se pisa lleva a la casilla `a`, y de allí se anda
## con las mismas colisiones, hasta que no salen casillas nuevas. El origen cuenta como pisado si se pisa él o si pegada a él hay una pieza cerrada (reja, que el plano da por abierta) y se pisa esa casilla o la de al otro lado: el tramo de escalera queda justo detrás de una reja que el plano da por abierta. NO vale cualquier vecina: las salas de la torre están una sobre otra en el mapa y sus bordes se tocan sin comunicarse. Si un enlace se rompe, lo de al otro lado deja de alcanzarse y la prueba falla.
## `-romper-escalera` en la línea de órdenes borra a propósito un enlace de escalera (la prueba de que esto detecta una escalera rota).
## 22/12/2026 (revisión): las escaleras ya no viven en `ObrasGondemunde` sino en `escenas/escaleras_planta.gd` (nodos del grupo «escaleras_planta» de GondTorre, GondPrision, GondCasas):
## la prueba buscaba `enlaces()` solo en las obras, no usaba ninguna escalera y no lo decía. Ahora junta los enlaces de las dos fuentes y, si la escena del nivel declara un
## nodo de escaleras u obras y no sale ni un enlace, lo avisa (AVISO) o falla (FALLO) en vez de callarse.
func _nodos_de_enlaces() -> Array:
	var r: Array = []
	var obras: Node = maqueta.get_node_or_null("ObrasGondemunde") if maqueta != null else null
	if obras != null:
		r.append(obras)
	for n in get_nodes_in_group("escaleras_planta"):
		if is_instance_valid(n) and not r.has(n):
			r.append(n)
	return r


func _con_enlaces(pisadas: Dictionary, abre: Dictionary) -> Dictionary:
	var extras: Array = _enlaces_de_ascensor() + _enlaces_del_puesto()
	var nodos: Array = _nodos_de_enlaces()
	var con_enlaces: Array = []
	for nd in nodos:
		if (nd as Node).has_method("enlaces") and not ((nd as Node).call("enlaces") as Array).is_empty():
			con_enlaces.append(nd)
	var texto_escena: String = FileAccess.get_file_as_string(Niveles.escena_de(_nivel_actual)) if _nivel_actual != "" else ""
	if con_enlaces.is_empty():
		# 22/12/2026: solo cuenta si la escena MONTA un nodo con `pares` (GondCasas y GondPrision cargan el script en el .tscn sin usarlo: no tienen escaleras)
		if texto_escena.contains("escaleras_planta.gd") and texto_escena.contains("pares = PackedStringArray("):
			_ok("3 %s desde %s: la escena declara escaleras (escaleras_planta.gd) y la prueba las encuentra con enlaces" % [_nivel_actual, _run_etiqueta], false,
				"%d nodos de enlaces montados, ninguno con tramos" % nodos.size())
		elif texto_escena.contains("gondemunde_obras.gd") or not nodos.is_empty():
			print("AVISO 3 %s desde %s: tiene obras o escaleras montadas pero sin ningún enlace que andar (`enlaces()` vacío o ausente): la prueba no usa ninguna escalera aquí" % [_nivel_actual, _run_etiqueta])
		if extras.is_empty():
			return pisadas
	for nd in con_enlaces:
		if (nd as Node).has_method("completar_obras"):
			(nd as Node).call("completar_obras")     # los puzles de las obras se dan por resueltos (los juega prueba_ruinas01_recorrido.gd)
			await avanzar(5)
	if OS.get_cmdline_user_args().has("-romper-escalera"):
		var roto: bool = false
		for nd in con_enlaces:
			# 22/12: las escaleras de planta guardan sus tramos en `tramos` (casilla → {a, texto}); las obras viejas, en `_disparos`. Se rompe la primera «Subir» que haya.
			var tramos: Variant = (nd as Node).get("tramos") if (nd as Node).get("tramos") != null else (nd as Node).get("_disparos")
			if roto or not (tramos is Dictionary):
				continue
			for c in (tramos as Dictionary).keys():
				if String(((tramos as Dictionary)[c] as Dictionary).get("texto", "")) == "Subir":
					(tramos as Dictionary).erase(c)
					roto = true
					print("      PRUEBA DE CORTE: se rompe a propósito la escalera de la casilla %s; tiene que salir un FALLO" % str(c))
					break
		if not roto:
			_ok("3 %s: -romper-escalera encontró una escalera «Subir» que romper" % _nivel_actual, false)
	var p0: Vector3 = jugador.position
	var hecho: Dictionary = {}
	var cambio: bool = true
	while cambio:
		cambio = false
		for nd in con_enlaces:
			for e in ((nd as Node).call("enlaces") as Array):
				var d: Dictionary = e
				var a: Vector2i = d["a"]
				if not bool(d["abierto"]) or hecho.has(a) or not _se_pisa_origen(pisadas, abre, d["desde"] as Vector2i):
					continue
				hecho[a] = true
				jugador.position = _punto_de_casilla(a)
				var nuevas: Dictionary = _andar_fino(abre)
				for k in nuevas:
					pisadas[k] = true
				cambio = true
		for extra in extras:
			var x: Dictionary = extra
			if hecho.has(x["id"]) or not _extra_abierto(x, pisadas):
				continue
			hecho[x["id"]] = true
			var antes: Variant = null
			if x.has("sube"):                           # el ascensor, arriba: su casilla pasa a la cota que dice él
				antes = Terreno3D.plataformas_tierra.get(x["celda"])
				Terreno3D.plataformas_tierra[x["celda"]] = x["sube"]
			jugador.position = x["a"]
			var mas: Dictionary = _andar_fino(abre)
			for k in mas:
				pisadas[k] = true
			if x.has("sube"):
				if antes == null:
					Terreno3D.plataformas_tierra.erase(x["celda"])
				else:
					Terreno3D.plataformas_tierra[x["celda"]] = antes
			cambio = true
	jugador.position = p0
	# 22/12/2026: con los puzles abiertos se tienen que poder usar TODOS los tramos; si falta uno, lo de detrás de la escalera rota no se alcanza.
	var n_tramos: int = 0
	var sin_usar: Array = []
	for nd in con_enlaces:
		if (nd as Node).is_in_group("escaleras_planta"):
			for e in ((nd as Node).call("enlaces") as Array):
				n_tramos += 1
				if not hecho.has((e as Dictionary)["a"]):
					sin_usar.append("%s>%s" % [str((e as Dictionary)["desde"]), str((e as Dictionary)["a"])])
	if n_tramos > 0:
		_ok("3 %s desde %s: se usan las escaleras de planta (%d de %d tramos)" % [_nivel_actual, _run_etiqueta, n_tramos - sin_usar.size(), n_tramos], sin_usar.is_empty(), "sin usar: %s" % str(sin_usar))
	print("      enlaces usados (%d): %s" % [hecho.size(), str(hecho.keys())])
	return pisadas

## 30/12/2026 · El ascensor de contrapeso (objetos/plataforma_contrapeso_3d.gd) une alturas: desde su casilla, con el puzle del plato resuelto, se sube a su cota
## de arriba (suelo del plato + tabla + recorrido, sus datos) y desde allí se anda con las mismas colisiones.
func _enlaces_de_ascensor() -> Array:
	var r: Array = []
	for n in get_nodes_in_group("plato_peso"):
		if not is_instance_valid(n) or not n.has_method("recorrido"):
			continue
		var c: Vector2i = n.get("celda")
		var cota: float = float(n.get("base_y")) + float((n.get_script() as Script).get_script_constant_map()["ALTO_TABLA"]) + float(n.call("recorrido"))
		r.append({"id": "ascensor %s" % n.name, "celda": c, "sube": cota, "a": Terreno3D.centro_de(c, cota)})
	return r


func _nodo_del_puesto() -> Node:
	if maqueta == null:
		return null
	for n in maqueta.find_children("*", "", true, false):
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path == PUESTO_GUION:
			return n
	return null


## 30/12/2026 · Las salas del puesto son islas del mapa: se pasa con E y un fundido (puesto_guardabosques_3d.gd: `a_tiro`, `entrar`, `salir`). Sus enlaces, sacados de sus
## datos en vivo: cada uno vale si algún punto andado queda a su alcance de E, dentro (o fuera) de la sala que toca.
func _enlaces_del_puesto() -> Array:
	var puesto: Node = _nodo_del_puesto()
	if puesto == null or not bool(puesto.get("_listo")):
		return []
	var k_puesto: Dictionary = (puesto.get_script() as Script).get_script_constant_map()
	var alcance: float = k_puesto["ALCANCE"]
	var salas: Dictionary = puesto.get("salas_def")
	var rects: Array = []
	for k in salas:
		rects.append(salas[k]["rect"])
	var r: Array = []
	for k in salas:
		var sala: Dictionary = salas[k]
		var llega: Vector3 = _punto_de_casilla(sala["llega"])
		if sala.has("pieza"):
			var puerta: Variant = puesto.call("_puerta", k)
			if puerta == null:
				continue
			var pieza: Node3D = maqueta.find_child(sala["pieza"], true, false) as Node3D
			var fuera: Vector3 = (puerta as Vector3) + pieza.global_basis.z.normalized() * 1.1      # como `salir()`
			fuera.y = _altura_pies(fuera)
			r.append({"id": "entrar %s" % k, "cerca": puerta, "alcance": alcance, "fuera_de": rects, "a": llega})
			r.append({"id": "salir %s" % k, "cerca": llega, "alcance": alcance, "en": sala["rect"], "a": fuera})
		elif sala.has("desde") and bool(puesto.get("leonardo")):
			var escalera: Vector3 = _punto_de_casilla(k_puesto["ESCALERA"])
			r.append({"id": "subir %s" % k, "cerca": escalera, "alcance": k_puesto["ALCANCE_ESCALERA"], "en": salas[sala["desde"]]["rect"], "a": llega})
			r.append({"id": "bajar %s" % k, "cerca": llega, "alcance": alcance, "en": sala["rect"], "a": _punto_de_casilla(sala["vuelve"])})
	return r


## ¿Algún punto andado queda a `alcance` de `donde` (en el plano), dentro de la sala `en` o fuera de todas las de `fuera_de`?
func _punto_a_tiro(donde: Vector3, alcance: float, en: Variant = null, fuera_de: Array = []) -> bool:
	for p in _puntos:
		var v: Vector3 = p
		if Vector2(v.x - donde.x, v.z - donde.z).length() > alcance:
			continue
		var c: Vector2i = Terreno3D.celda_de(v)
		if en != null and not (en as Rect2i).has_point(c):
			continue
		var dentro: bool = false
		for rect in fuera_de:
			dentro = dentro or (rect as Rect2i).has_point(c)
		if not dentro:
			return true
	return false


func _extra_abierto(x: Dictionary, pisadas: Dictionary) -> bool:
	if x.has("sube"):
		return pisadas.has(x["celda"])
	return _punto_a_tiro(x["cerca"], x["alcance"], x.get("en"), x.get("fuera_de", []))


func _punto_de_casilla(c: Vector2i) -> Vector3:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	p.y = _altura_pies(p)
	return p


func _salida_viva(id: String) -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == id and not s.is_queued_for_deletion():
			return s
	return null


## 30/12/2026 · ¿Se puede usar la salida? Con las reglas de objetos/salida_nivel_3d.gd: `modo=usar` vale con un punto andado a `alcance` del centro de una de sus casillas
## (como `cerca()`); `pisar`, pisando una (o la de al lado, que ya se admitía). El hogar del puesto lo dispara el puesto (`a_tiro` → `bajar_hogar`), no su E.
## `estricta` (apartado 7, para medir que NO se llega): sin nodo no hay salida, y `pisar` pide pisar una casilla suya (no vale la de al lado), con la salida encendida y sin reja
## cerrada encima, como objetos/salida_nivel_3d.gd; en cualquier otro modo que no sea `usar` (el portillo «atrancada») no actúa.
func _salida_alcanzada(id: String, pisadas: Dictionary, estricta: bool = false) -> bool:
	var s: Node = _salida_viva(id)
	if estricta:
		if s == null:
			return false
		if String(s.get("modo")) != "usar":
			if String(s.get("modo")) != "pisar" or not s.is_processing():
				return false
			for cs in s.get("celdas"):
				if pisadas.has(cs) and not bool(s.call("_puerta_cerrada", cs)):
					return true
			return false
	if s == null:
		var c: Vector2i = _celda_de_objeto(id)
		return c.x >= 0 and (pisadas.has(c) or _junto(pisadas, c))
	if String(s.get("modo")) == "usar":
		if not s.is_processing_unhandled_input():
			var puesto: Node = _nodo_del_puesto()
			if puesto == null or id != HiloDemo.SALIDA_HOGAR or not bool(puesto.get("hogar_abierto")):
				return false
			var k_puesto: Dictionary = (puesto.get_script() as Script).get_script_constant_map()
			return _punto_a_tiro(puesto.call("punto_hogar"), k_puesto["ALCANCE_HOGAR"], (puesto.get("salas_def") as Dictionary)["cabana"]["rect"])
		for c in s.get("celdas"):
			if _punto_a_tiro(Terreno3D.centro_de(c, 0.0), float(s.get("alcance"))):
				return true
		return false
	for c in s.get("celdas"):
		if pisadas.has(c) or _junto(pisadas, c):
			return true
	return false


## 30/12/2026: lo que de verdad hace el juego al salir de la casa, además de los enlaces calculados: se llama a `salir()` y se anda desde donde la deja.
func _comprobar_salir_del_puesto(nombre: String, abre: Dictionary) -> void:
	var puesto: Node = _nodo_del_puesto()
	_ok("3 %s desde %s: la jugadora aparece dentro de la casa" % [nombre, _run_etiqueta], puesto != null and String(puesto.get("dentro")) == "cabana",
		str(puesto.get("dentro")) if puesto != null else "no hay puesto")
	if puesto == null or String(puesto.get("dentro")) == "":
		return
	var p0: Vector3 = jugador.position
	var guardados: Array = _puntos
	_puntos = []
	await puesto.call("salir")
	await avanzar(5)
	var fuera: Vector2i = celda_jugador()
	var desde_fuera: Dictionary = _andar_fino(abre)
	_ok("3 %s desde %s: tras `salir()` (en %s) se anda hasta «%s»" % [nombre, _run_etiqueta, str(fuera), HiloDemo.SALIDA_BOSQUE], _salida_alcanzada(HiloDemo.SALIDA_BOSQUE, desde_fuera),
		"%d casillas desde la puerta" % desde_fuera.size())
	_puntos = guardados
	jugador.position = p0
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p0
	await avanzar(5)


## 30/12/2026 · En un mapa de salas sueltas: la sala es lo que une el suelo del plano (sin `#`) desde la casilla de la jugadora.
func _comprobar_sala_suelta(nombre: String, pisadas: Dictionary) -> void:
	var filas: PackedStringArray = _m["filas"]
	var cola: Array = [celda_jugador()]
	_sala = {cola[0]: true}
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if not _sala.has(v) and v.x >= 0 and v.y >= 0 and v.y < filas.size() and v.x < filas[v.y].length() and filas[v.y][v.x] != "#" and filas[v.y][v.x] != " ":
				_sala[v] = true
				cola.append(v)
	var entradas: Array = []
	for e in _entradas_vivas:
		if _sala.has(e["celda"]):
			entradas.append(String(e["nombre"]))
	_ok("3 %s desde %s: en la sala hay una sola entrada «en_X»" % [nombre, _run_etiqueta], entradas.size() == 1 and String(entradas[0]).begins_with("en_"), str(entradas))
	if entradas.size() != 1:
		return
	var propia: String = "sale_" + String(entradas[0]).trim_prefix("en_")
	var coladas: Array = []
	for s in _salidas_vivas:
		var id: String = String(s["id"])
		if id != propia and _salida_alcanzada(id, pisadas):
			coladas.append(id)
	var llega: bool = _sala.has(_celda_de_salida(propia)) and _salida_alcanzada(propia, pisadas)
	if llega:
		_salidas_cubiertas[propia] = true
	_ok("3 %s desde %s: se llega a su salida «%s» y a ninguna otra" % [nombre, _run_etiqueta, propia], llega and coladas.is_empty(), "llega %s · además: %s" % [str(llega), str(coladas)])
	for cf in get_nodes_in_group("e_cofre"):
		if not is_instance_valid(cf) or not _sala.has(cf.get("celda")):
			continue
		var cc: Vector2i = cf.get("celda")
		var llega_c: bool = pisadas.has(cc) or _junto(pisadas, cc)
		if llega_c:
			_cofres_cubiertos[String(cf.name)] = true
		_ok("4 %s desde %s: a pie se llega al cofre «%s» de su sala" % [nombre, _run_etiqueta, cf.name], llega_c, "cofre en %s" % str(cc))


## 30/12/2026: si no sale de casi ningún sitio, dice por qué con los datos del juego (qué función dice que no y qué hay en la casilla de al lado).
func _explicar_encierro(p0: Vector3, abre: Dictionary) -> void:
	var p_antes: Vector3 = jugador.position
	print("      ENCIERRO desde %s (punto %s): en_suelo %s" % [str(Terreno3D.celda_de(p0)), str(p0), str(jugador.get("en_suelo"))])
	jugador.position = p0
	for d in DIRS:
		var q: Vector3 = p0
		for paso in range(1, 17):
			var p: Vector3 = p0 + Vector3((d as Vector2).x, 0.0, (d as Vector2).y) * PASO * float(paso)
			p.y = _altura_pies(p)
			var c: Vector2i = Terreno3D.celda_de(p)
			jugador.position = q
			if bool(jugador.call("_puede_estar", p)) or (abre.has(c) and not _pisable(c)):
				q = p
				continue
			print("        hacia %s se para en %s (casilla %s): _puede_estar_centro %s · casilla pisable %s · parcial %s · choca_huella %s · %s" % [str(d), str(q), str(c),
				str(jugador.call("_puede_estar_centro", p)), str(_pisable(c)), str(Terreno3D.es_parcial(c, true)), str(Terreno3D.choca_huella(c, p)), _pieza_cercana(c)])
			break
	jugador.position = p_antes


## `tapar=x,y` en la línea de órdenes (se puede repetir): casilla que se cierra entera a propósito para ver que la prueba falla cuando de verdad no se cabe.
func _casillas_a_tapar() -> Array:
	var r: Array = []
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("tapar="):
			var xy: PackedStringArray = String(a).substr(6).split(",")
			if xy.size() == 2:
				r.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
	return r


## Las casillas que cierra una pieza de puzle (las de CIERRAN, sus `celdas=` y el suelo con letra propia): se dan por abiertas en TODO el mapa, no solo donde llega el plano.
func _casillas_que_abre_un_puzle() -> Dictionary:
	var abre: Dictionary = {}
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int() and CIERRAN.has(t[2]):
			for q in _celdas_que_abre(t):
				abre[q] = true
	var filas: PackedStringArray = _m["filas"]
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			var l: String = filas[y][x]
			if l != "#" and l != "~" and l != " " and not ".,gvRSmT".contains(l):
				abre[Vector2i(x, y)] = true
	return abre


## La rejilla fina de la clase de arriba (PASO u) desde donde está la jugadora, pero sin el plano por casillas: lo único que la corta es `Jugador3D._puede_estar` (las casillas de
## puzle abiertas se pasan sin preguntar, como allí). Devuelve las casillas pisadas.
func _andar_fino(abre: Dictionary) -> Dictionary:
	var filas: PackedStringArray = _m["filas"]
	var p0: Vector3 = jugador.position
	var vistos: Dictionary = {_k(p0): true}
	var cola: Array = [p0]
	var pisadas: Dictionary = {Terreno3D.celda_de(p0): true}
	_puntos.append(p0)
	var i: int = 0
	while i < cola.size():
		var q: Vector3 = cola[i]
		i += 1
		for d in DIRS:
			var p := Vector3(q.x + (d as Vector2).x * PASO, q.y, q.z + (d as Vector2).y * PASO)
			var k: Vector2i = _k(p)
			if vistos.has(k):
				continue
			var c: Vector2i = Terreno3D.celda_de(p)
			if c.x < 0 or c.y < 0 or c.y >= filas.size() or c.x >= filas[c.y].length() or filas[c.y][c.x] == "#" or (filas[c.y][c.x] == "~" and not abre.has(c)):      # 22/12: un puente tendido sobre el agua (la hiedra de GondTorre) sí se pisa
				vistos[k] = true
				continue
			p.y = _altura_pies(p)                      # 30/12/2026: con la cuesta, como el juego
			var vale: bool = abre.has(c) and not _pisable(c)
			if not vale:
				jugador.position = q
				vale = bool(jugador.call("_puede_estar", p))
			if vale:
				vistos[k] = true
				pisadas[c] = true
				cola.append(p)
				_puntos.append(p)
	jugador.position = p0
	return pisadas


## AVISO (no fallo) si en el camino de casillas hasta `meta` hay un paso que yendo recto, de centro a centro, deja a la jugadora parada: se cruza, pero no por el medio
## (Bosque 01, pasillo de (29,76): se pasa a medio paso a la izquierda). Dice la casilla y la pieza del mapa más cercana.
func _avisar_pasos_estrechos(nombre: String, pisadas: Dictionary, abre: Dictionary, meta: Vector2i) -> void:
	var inicio: Vector2i = celda_jugador()
	var previo: Dictionary = {inicio: inicio}
	var cola: Array = [inicio]
	var i: int = 0
	var fin: Vector2i = Vector2i(-1, -1)
	while i < cola.size() and fin.x < 0:
		var c: Vector2i = cola[i]
		i += 1
		if c == meta or c.distance_to(meta) <= 1.0:
			fin = c
			break
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			if pisadas.has(c + d) and not previo.has(c + d):
				previo[c + d] = c
				cola.append(c + d)
	if fin.x < 0:
		return
	var camino: Array = [fin]
	while camino[0] != inicio:
		camino.push_front(previo[camino[0]])
	var p_guardada: Vector3 = jugador.position
	for n in range(1, camino.size()):
		var a: Vector2i = camino[n - 1]
		var b: Vector2i = camino[n]
		if _avisados.has(b) or (abre.has(b) and not _pisable(b)):
			continue
		var desde: Vector3 = _punto_de_casilla(a)
		var hasta: Vector3 = _punto_de_casilla(b)
		var largo: float = desde.distance_to(hasta)
		var q: Vector3 = desde
		var parada: bool = false
		for paso in range(1, int(ceil(largo / PASO)) + 1):
			var p: Vector3 = desde.move_toward(hasta, minf(float(paso) * PASO, largo))
			p.y = _altura_pies(p)
			jugador.position = q
			if not bool(jugador.call("_puede_estar", p)):
				parada = true
				break
			q = p
		if parada:
			_avisados[b] = true
			print("AVISO 3 %s desde %s: yendo recto por el centro la jugadora se queda parada en %s (de %s a %s); se pasa de lado. Estorba: %s" % [nombre, _run_etiqueta, str(Terreno3D.celda_de(q)), str(a), str(b), _pieza_cercana(b)])
	jugador.position = p_guardada


## La pieza del mapa (`; pieza`) más cercana a una casilla, a una casilla o menos; si no hay, lo dice (será decorado del nivel horneado).
func _pieza_cercana(c: Vector2i) -> String:
	var mejor: String = "ninguna pieza del .txt a una casilla o menos (decorado o colisión del nivel horneado)"
	var d_mejor: int = 2
	for o in _m["objetos"]:
		var oc: Vector2i = o["c"]
		var d: int = maxi(absi(oc.x - c.x), absi(oc.y - c.y))
		if d < d_mejor:
			d_mejor = d
			mejor = "%s «%s» en %s" % [String(o["tipo"]), String(o["id"]), str(oc)]
	return mejor


func _celda_de_objeto(id: String) -> Vector2i:
	for o in _m["objetos"]:
		if String(o["id"]) == id:
			return o["c"]
	return Vector2i(-1, -1)


func _celda_de_salida(id: String) -> Vector2i:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == id and not (s.get("celdas") as Array).is_empty():
			return (s.get("celdas") as Array)[0]
	return Vector2i(-1, -1)


## El plano del nivel, SIEMPRE el del .txt tal cual (letras y piezas), no el regenerado: la clase de arriba usa `generar_desde_texto`, y eso no vale para un nivel retocado a mano como
## Cueva_Terrafina (su cabecera dice «RETOQUE A MANO»: la arena del jefe no está en la receta y el plano regenerado no tenía su puerta). Se añaden las salidas y cofres montados por código.
## Un nivel sin letras de generador (Sumicio, Canouro) usa lo que tiene Terreno3D. 22/12/2026.
func _mapa_de(nombre: String) -> Dictionary:
	var filas: PackedStringArray = PackedStringArray()
	var lineas: Array = []
	for linea in FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre)).split("\n"):
		var s: String = String(linea).trim_suffix("\r")
		if s.begins_with(";"):
			lineas.append(s)
		elif s.strip_edges() != "":
			filas.append(s)
	# Con `; generador` o `; plano` las letras del .txt SON el nivel (las mismas que lee la prueba de camino de los bosques: ahí las piezas de puzle tienen su letra y el plano las abre).
	# `Terreno3D.mapa` ya las trae pasadas a suelo y no sirve para eso (probado el 22/12: dejaba el bosque en 58 casillas). Sin ellas (Sumicio, Canouro) el nivel es el horneado: se usa lo vivo.
	var con_letras: bool = false
	for s in lineas:
		con_letras = con_letras or String(s).begins_with("; generador") or String(s).begins_with("; plano")
	if not con_letras and Terreno3D.datos_propios and Terreno3D.mapa.size() > 0:
		filas = Terreno3D.mapa.duplicate()               # lo que de verdad pisa el juego
	var ancho: int = 0
	for f in filas:
		ancho = maxi(ancho, f.length())
	for i in range(filas.size()):
		filas[i] = filas[i] + "#".repeat(ancho - filas[i].length())
	var objetos: Array = []
	var hay_jefe_que_cierra: bool = false
	var salas_vigia: Array = []                          # los rectángulos `de=x0,y0..x1,y1` de los vigías (la arena de un jefe)
	for linea in lineas:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			objetos.append({"tipo": t[2], "id": t[1], "c": Vector2i(t[3].to_int(), t[4].to_int())})
			for k in range(5, t.size()):
				if t[2] == "elemental_jefe" and t[k].begins_with("cierra="):
					hay_jefe_que_cierra = true
				if t[2] == "vigia" and t[k].begins_with("de="):
					var rx: RegEx = RegEx.create_from_string("^de=(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)$")
					var mt: RegExMatch = rx.search(t[k])
					if mt != null:
						salas_vigia.append(Rect2i(mt.get_string(1).to_int(), mt.get_string(2).to_int(), mt.get_string(3).to_int() - mt.get_string(1).to_int() + 1, mt.get_string(4).to_int() - mt.get_string(2).to_int() + 1))
	_arenas_de_jefe = salas_vigia if hay_jefe_que_cierra else []
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and not (s.get("celdas") as Array).is_empty():
			var ya: bool = false
			for o in objetos:
				ya = ya or (String(o["tipo"]) == "salida" and String(o["id"]) == String(s.name))
			if not ya:
				objetos.append({"tipo": "salida", "id": String(s.name), "c": (s.get("celdas") as Array)[0]})
	for cf in get_nodes_in_group("e_cofre"):
		if is_instance_valid(cf):
			var ya_c: bool = false
			for o in objetos:
				ya_c = ya_c or (String(o["tipo"]) == "cofre" and String(o["id"]) == String(cf.name))
			if not ya_c:
				objetos.append({"tipo": "cofre", "id": String(cf.name), "c": cf.get("celda")})
	print("      %s: plano de lo que tiene el juego (%d × %d, %d objetos)" % [nombre, ancho, filas.size(), objetos.size()])
	return {"filas": filas, "ancho": ancho, "alto": filas.size(), "lineas": lineas, "objetos": objetos, "avisos": [], "errores": []}


## La comprobación del camino de la clase de arriba suma un solo `_ok` («a pie se llega a cada salida, cofre y claro»): aquí se desglosa en una línea por cosa a la que NO se
## llega, con su número de apartado, para que el primer fallo diga qué es.
func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if _fase.begins_with("camino") and nombre.contains("a pie (colisiones de verdad"):
		var rx: RegEx = RegEx.create_from_string("\"([^\"]*)\"")
		var cosas: Array = []
		for r in rx.search_all(info):
			cosas.append(r.get_string(1))
		# 30/12/2026: lo que decide es lo que pisa el andar fino (con los enlaces reales), no el plano por casillas de la clase de arriba, que va todo a nivel 0 y da por
		# aislado lo que está a dos niveles o detrás de una casilla que solo roza una colisión. Lo que no pise ni uno ni otro sigue siendo FALLO.
		var sin_enlace: Array = []
		for cosa in cosas:
			var que: String = String(cosa).get_slice(" ", 0)
			var id_c: String = String(cosa).get_slice(" ", 1)
			var oc: Vector2i = _celda_de_objeto(id_c)
			if not _sala.is_empty() and oc.x >= 0 and not _sala.has(oc):
				continue                                  # de otra sala suelta: la mira `_comprobar_sala_suelta`
			if que == "salida":
				var s: Node = _salida_viva(id_c)
				if s != null and String(s.get("modo")) == "pisar" and not s.is_processing():
					print("      %s: la salida «%s» está apagada en este estado (tapada); no se exige" % [_nivel_actual, id_c])
					continue
				if _salida_alcanzada(id_c, _pisadas_todas):
					continue
				if (SALIDAS_CON_HECHIZO.get(_nivel_actual, {}) as Dictionary).has(id_c):
					continue                              # la mira _preparar_nivel: a pie no se tiene que llegar
			elif que == "cofre" and oc.x >= 0 and (_pisadas_todas.has(oc) or _junto(_pisadas_todas, oc)):
				continue
			sin_enlace.append(cosa)
		if not bien and not cosas.is_empty() and sin_enlace.is_empty():
			bien = true
		cosas = sin_enlace
		if bien:
			super._ok("3 %s desde %s: a pie, con las colisiones de verdad, se llega a cada salida, cofre y claro que el plano da por alcanzable" % [_nivel_actual, _run_etiqueta], true)
		elif cosas.is_empty():
			super._ok("3 %s desde %s: a pie NO se llega a todo" % [_nivel_actual, _run_etiqueta], false, info)
		else:
			for cosa in cosas:
				var id: String = String(cosa).get_slice(" ", 1)
				var especial: bool = String(cosa).begins_with("cofre") and _especiales.has(id)
				if especial:
					_especiales_fallan += 1
				var apartado: String = "4" if String(cosa).begins_with("cofre") else "3"
				super._ok("%s %s desde %s: a pie NO se llega a %s%s" % [apartado, _nivel_actual, _run_etiqueta, cosa, " (cofre con %s)" % _especiales[id] if especial else ""], false)
		return
	super._ok(nombre, bien, info)
