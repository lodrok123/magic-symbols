extends "res://herramientas/prueba_nivel_ruta.gd"
## 30/12/2026 · NINGUNA SALA DE LA RUTA SIN SALIDA (tarea I-5 de docs/PLAN_DEMO_ENTREGA_1_2026-12-29.md). Es una prueba de MEDIR: no toca el juego ni los mapas.
## Por nivel, con la escena de verdad (horneada si existe) y los flags de partida de `prueba_nivel_ruta.gd` (la hereda, no la copia):
##   1 · INVENTARIO de las piezas del mapa: qué puede pasarle a cada una y qué la devuelve. Un tipo sin fila en `REGLAS` es FALLO.
##   2 · PERDERLAS DE VERDAD: barriles (explotan; rodados y abandonados), rocas, bloques y vagonetas (hundidas; metidas donde `_perdido()`; una roca al agua de verdad si el nivel la tiene cerca), sogas y pasarela quemadas.
##   3 · EMPUJONES SIN VUELTA: búsqueda en anchura sobre (casillas de las piezas, zona de la jugadora) preguntando a los predicados del juego. Estado MALO = desde él
##       no se vuelve a poder activar la placa (o el ascensor), contando lo que el juego devuelve solo. Cada ejemplo mínimo se repite en el motor.
##   4 · PLACAS MAL OCUPADAS: piezas que no llegan solas al peso, puestas encima.
##   5 · CARGAR DENTRO: zonas en las que se puede estar con todo resuelto y de las que, con el nivel recién montado, no se sale andando. Se reproduce abriendo,
##       entrando, guardando en `user://prueba_sin_salida/` y recargando con «Continuar».
##
## Clasificación de un estado malo: OTRA VÍA (comprobada: haz de tierra o piedra de tierra; o la de `OTRAS_VIAS`; en los
## ascensores, el muro de tierra que sujeta la roca grande al pie de la rampa, hecho en el motor desde el ejemplo mínimo y aplicado a los estados que en el grafo llegan a uno en el que vale), ENCIERRO (además no llega andando a ninguna salida:
## solo queda «Continuar») o SOLO SALIENDO (sale, vuelve a entrar y las piezas están en su sitio). ENCIERRO y SOLO SALIENDO son FALLO.
##
## La búsqueda es por sala (ventana de 14 casillas alrededor de piezas y placas). Si algún estado es bueno solo porque desde él se sale de la ventana, se ensancha (26, 40, 200); si
## la ensanchada no se acaba, se queda la anterior y la sala sale como AVISO «SIN VEREDICTO», igual que si la búsqueda llega al tope (150 000 estados o 600 s;
## con `explorar=<s>`, ese tiempo y 600 000 estados): eso no es un OK.
## Lo que el juego devuelve: al que no se puede mover, forzado; al que quedó abajo, solo si ella se va (es un paso más, opcional). Lo parado en una rampa baja en cuanto ella se
## aparta. En el apartado 5 se entra por la casilla más honda de cada zona y,
## si no se sale, se prueba a abrir desde las casillas de su lado.
##
## QUÉ NO MIRA (supuesto, no medido): enemigos en la sala (se quitan: empujan y pesan); jarrones, cajas y barriles como estorbo o como peso durante la búsqueda (se
## apartan); tierra, muros o losas puestos por ella para mover piezas; la explosión que aparta una roca pequeña; el haz empujando una fila entera; piezas de puzle
## hechas por código que no estén en el mapa (se listan las que haya en los grupos, sin perderlas); puertas que se abren por puzle se dan por abiertas en la búsqueda
## salvo las que abre la propia placa; los niveles que solo se cruzan con un hechizo.
##
## Lanzar (sin argumentos, todos los niveles menos TransitoPantano, un proceso de Godot por nivel; con uno solo, en este proceso):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sin_salida.gd -- [Nivel …] [tope=<s por nivel>] [explorar=<s por búsqueda>] [romper=barril|roca|flag|empujon|muro] [solo=235]
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_sin_salida -ALaVez 1 -Segundos 5400 -Extra "GondCasas"
## En los ascensores, el modelo pone la plataforma arriba cuando el plato tiene peso: no cuenta las jugadas que exigen repetir el empujón o subirse en los segundos que tarda en subir.
## Tiempos (30/12, portátil con otros Godot abiertos): la mayoría de niveles, de 1 a 6 minutos; GondLadera, unos 12; BosqueProto02, unos 18; PuestoLeonardo, unos 30 con los 600 s de serie
## y varias horas con `explorar=3600`. Los tres largos: `-Segundos 5400` (con `explorar=3600`, `-Segundos 28800`).
## Roturas a propósito (tienen que dar FALLO): `romper=barril` (no se reponen), `romper=roca` (una roca que no vuelve), `romper=flag` (se borran los flags antes de «Continuar»),
## `romper=empujon` (ni el modelo ni la repetición en el motor devuelven lo que no se puede mover: tienen que salir estados malos en el apartado 3),
## `romper=muro` (en la vía de los ascensores no se pone el muro: sus estados malos vuelven a ser FALLO; probar con `GondLadera solo=3`).

const CARPETA_SS: String = "user://prueba_sin_salida/"
const Rodar = preload("res://objetos/rodar_3d.gd")
const GolpeCuerpo = preload("res://jugador/golpe_cuerpo.gd")
const ChoquesSS = preload("res://nucleo/choques_3d.gd")
const FUERA := Vector2i(-9999, -9999)
const DIRS_C: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
var _tope_estados: int = 150000
var _t_explorar_ms: int = 600000      ## por búsqueda: lo que no se acabe queda como AVISO (`explorar=<s>` lo cambia)
const MARGENES: Array = [14, 26, 40, 200]   ## la ventana de la sala se ensancha mientras algo se salve solo por salir de ella
const TOPE_ZONAS: int = 8

# clase · qué puede pasarle · qué la devuelve. Clases: VUELVE (se pierde y vuelve sola) · SOLUCION (se gasta, y gastarla es la solución) · OTRA (se gasta y hay otra vía) · FIJA.
const REGLAS: Dictionary = {
	"roca_empujable": ["VUELVE", "se arrincona, se hunde en agua o lava, o rellena una sima", "3 s si no se puede mover (y no pisa placa ni plato); agua/lava 1,2 s; al recargar (ver apartado 3)"],
	"bloque": ["VUELVE", "se arrincona o se hunde", "como la roca; al recargar (ver apartado 3)"],
	"vagoneta": ["VUELVE", "se queda en un extremo de la vía; se rompe contra un muro", "como la roca si no se puede mover; rota contra el muro = hecho"],
	"barril": ["VUELVE", "explota, rueda o queda tirado", "12 s tras explotar (salvo puzle resuelto); agua/vacío 3 s; abandonado 8 s; al recargar"],
	"colgante": ["VUELVE", "soga quemada (cesta, cubo, balanza); contrapeso soltado", "soga 6 s; el contrapeso soltado es la solución"],
	"cuerda": ["SOLUCION", "se quema y cae lo que sostiene", "no vuelve: quemarla es lo que pide el puzle"],
	"pasarela_raices": ["VUELVE", "arden raíces y tablas", "tablas 6 s; las raíces quemadas son la solución (flag)"],
	"seto": ["SOLUCION", "se quema", "no hace falta"],
	"muro": ["SOLUCION", "se rompe", "no hace falta"],
	"columna": ["SOLUCION", "cae", "no hace falta"],
	"arbol": ["SOLUCION", "cae y hace de paso", "no hace falta"],
	"jarron": ["OTRA", "se rompe (una vez, con flag)", "lleno: se puede echar el hechizo propio; vacío: botín"],
	"tinaja_fragil": ["OTRA", "vuelca una vez", "se echa agua propia en la pila"],
	"cuenca": ["FIJA", "se llena o se vacía", "el agua se vuelve a echar (hechizo o caño)"],
	"manantial": ["FIJA", "se abre o se corta", "-"], "puerta": ["FIJA", "se abre y se cierra (apartado 5)", "-"], "compuerta": ["FIJA", "se abre y se cierra", "-"],
	"cerrojo": ["FIJA", "se cierra y se abre (apartado 5)", "-"], "puente": ["SOLUCION", "se tiende o arde", "-"], "puente_tablas": ["FIJA", "sigue al agua", "el agua se vuelve a echar"],
	"balsa": ["FIJA", "sigue al agua (supuesto: no se ha probado a perderla)", "-"], "ascensor": ["FIJA", "sube y baja con el peso (apartado 3)", "-"],
	"brasero": ["FIJA", "se apaga o se enciende", "se vuelve a encender"], "brasas": ["FIJA", "-", "-"], "pulsador": ["FIJA", "se pisa o se suelta", "-"], "receptor": ["FIJA", "-", "-"],
	"cofre": ["FIJA", "se abre", "-"], "entrada": ["FIJA", "-", "-"], "salida": ["FIJA", "-", "-"], "nivel": ["FIJA", "-", "-"], "decorado": ["FIJA", "-", "-"],
	"adorno_go": ["FIJA", "-", "-"], "nota": ["FIJA", "-", "-"], "tintero": ["FIJA", "-", "-"], "vena": ["FIJA", "-", "-"], "veta": ["FIJA", "-", "-"], "contador": ["FIJA", "-", "-"],
	"logica": ["FIJA", "-", "-"], "zona_recolectables": ["FIJA", "-", "-"], "lengua": ["FIJA", "-", "-"], "molino": ["FIJA", "-", "-"], "mecanismo": ["FIJA", "-", "-"],
	"bancal": ["FIJA", "-", "-"], "trampa_dragon": ["FIJA", "-", "-"], "vigia": ["FIJA", "-", "-"],
	"goblin": ["FIJA", "enemigo, no es una pieza", "-"], "goblin_escudo": ["FIJA", "enemigo", "-"], "limo": ["FIJA", "enemigo", "-"], "loberno": ["FIJA", "enemigo", "-"],
	"asesino": ["FIJA", "enemigo", "-"], "elemental_jefe": ["FIJA", "enemigo", "-"], "gatopedro": ["FIJA", "enemigo", "-"], "jabali_madera": ["FIJA", "enemigo", "-"],
}
const SOLO_CUENTA: Array = ["decorado", "adorno_go", "entrada", "salida"]

## Rocas sin placa, ni plato, ni regla: no tienen meta declarada. Se buscan igual los empujones que la dejan sin camino a una salida (tapón).
const SIN_META: Dictionary = {
	"BosqueProto02:cat8_roca": "pieza de combate en la sala del vigía; ninguna regla ni placa la nombra",
	"BosqueProto02:cat5_roca": "cat5_muro (golpes=6) se rompe a golpes: la roca solo ayuda con el barril (supuesto, leído del mapa)",
	"GondLadera:cats2_ro": "tope opcional para el barril (como cr_calle, alternativas B y C); cats2_mu tiene golpes=6 (supuesto)",
	"GondLadera:cats3_rg": "munición de combate (vigía cats3_vg)",
	"GondLadera:cats3_rp": "munición de combate (vigía cats3_vg)",
	"GondPrision:cat6_ro": "gs_ronda, alternativa A: se cruzan las bocas mojándolas; la piedra solo tapa una (alternativa B)",
	"GondTorre:cat2_ro": "ninguna regla ni placa la nombra (no se ha identificado para qué sirve)",
	"PuestoLeonardo:tah_carro": "carro del taller, lo mueve el pedal tah_pedal; no se lleva a ninguna placa",
}
## Metas con otra solución leída del catálogo, sin esa pieza. Vacía: las alternativas que se admiten se comprueban en el motor (haz o piedra de tierra).
const OTRAS_VIAS: Dictionary = {}

var _romper_que: String = ""
var _solo: String = ""
var _aristas: Dictionary = {}          ## casilla -> {vecina: true}, andando con las colisiones de verdad y sin piezas
var _nivel_ss: String = ""
var _sellos: Array = []
var _glifos: Array = []
var _ventana: Rect2i = Rect2i()
var _salidas_junto: Dictionary = {}
var _teclas_medidas: bool = false
var _t0_ms: int = 0
var _ultimas: Dictionary = {}
var _tierra: bool = false
var _abre: Dictionary = {}
var _calzadas: Dictionary = {}      ## orígenes en rampa con un jarrón o caja delante, que el modelo aparta
var _flags_dados: Array = []       ## flags que _montar da por puestos (apartado 5: lo que se guarda al resolver sigue abierto)
var _apartados: Array = []          ## [barril, casilla] que _despejar quitó, para probar después si sirven de peso


func _escenario() -> void:
	var niveles: Array = []
	var tope_s: int = 5000
	var tope_dado: bool = false
	var otros: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tope="):
			tope_s = a.substr(5).to_int()
			tope_dado = true
			otros.append(a)
		elif a.begins_with("solo="):               # para iterar: solo esos apartados (2, 3, 5)
			_solo = a.substr(5)
			otros.append(a)
		elif a.begins_with("explorar="):
			_t_explorar_ms = a.substr(9).to_int() * 1000
			_tope_estados = 600000
			otros.append(a)
		elif a.begins_with("romper="):
			_romper_que = a.substr(7)
			otros.append(a)
		elif not a.begins_with("-"):
			niveles.append(a)
	if niveles.is_empty():
		for n in _niveles_de_la_tabla():
			if n != "TransitoPantano":
				niveles.append(n)
	if not tope_dado:
		tope_s = maxi(tope_s, _t_explorar_ms / 1000 * 8)
	if niveles.size() > 1:
		_por_procesos(niveles, otros)
		return
	var nivel: String = niveles[0]
	_hilo = Thread.new()
	_hilo.start(_vigilar.bind(tope_s))
	Partida.carpeta = CARPETA_SS
	Partida.continuar = false
	_vaciar_ss()
	await _nivel(nivel)
	_vaciar_ss()
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.AUTOGUARDADO_EN_HEADLESS = false
	Partida.continuar = false
	_fin = true
	_hilo.wait_to_finish()


func _por_procesos(niveles: Array, otros: Array) -> void:
	var raiz: String = ProjectSettings.globalize_path("res://")
	for n in niveles:
		var t: int = Time.get_ticks_msec()
		var salida: Array = []
		var args: Array = ["--headless", "--fixed-fps", "30", "--path", raiz, "--script", "res://herramientas/prueba_sin_salida.gd", "--", n]
		args.append_array(otros)
		var codigo: int = OS.execute(OS.get_executable_path(), PackedStringArray(args), salida, true)
		var fallos: int = -1
		for l in String(salida[0] if not salida.is_empty() else "").split("\n"):
			var linea: String = l.strip_edges(false, true)
			if linea.begins_with("FALLOS:"):
				fallos = linea.substr(7).to_int()
			else:
				print(linea)
		_dichos += 1
		print("##### %s: %s fallos · %d s · código %d" % [n, str(fallos) if fallos >= 0 else "SIN RESULTADO,", (Time.get_ticks_msec() - t) / 1000, codigo])
		if fallos < 0:
			_ok("%s: la prueba acaba" % n, false)
		else:
			_fallos += fallos


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	# las comprobaciones de _con_enlaces (usar todas las escaleras) solo valen andando desde la entrada: aquí se anda desde dentro
	if _fase == "enlaces":
		return
	if bien and nombre.begins_with("0 "):
		_dichos += 1                                    # las del montaje se repiten en cada recarga
		return
	if not bien and _fase == "recarga" and nombre.begins_with("0 el jugador puede lanzar"):
		print("      tras «Continuar» no puede lanzar todavía (se dice por qué más abajo)")    # p. ej. aparece nadando: no es un fallo de sala
		return
	super._ok(nombre, bien, info)


func _vaciar_ss() -> void:
	var d: String = ProjectSettings.globalize_path(CARPETA_SS)
	if DirAccess.dir_exists_absolute(d):
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))


func _t(que: String) -> void:
	print("      [tiempo] %s · %s: %.1f s desde el principio" % [_nivel_ss, que, (Time.get_ticks_msec() - _t0_ms) / 1000.0])


func _desmontar() -> void:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
	maqueta = null
	jugador = null
	await avanzar(6)


func _esperar_listo() -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	await avanzar(30)


func _montar(nivel: String) -> bool:
	await _desmontar()
	Flags.nuevo()
	for f in _flags_dados:
		Flags.i().poner(f, true)
	Estado.nuevo()
	kit_de_pruebas = false
	_entrada_pendiente = ""
	_antes_de_cargar(nivel)
	_fase = "sin_salida"
	await cargar(Niveles.escena_de(nivel), HorneadorNivel.existe_nivel(nivel))
	if maqueta == null or jugador == null:
		return false
	await _esperar_listo()
	await _preparar_nivel(nivel)
	_celda_inicio = celda_jugador()
	return true


func _pz() -> Puzle3D:
	return maqueta.get_node_or_null("Puzles") as Puzle3D


func _nivel(nivel: String) -> void:
	_nivel_ss = nivel
	_t0_ms = Time.get_ticks_msec()
	print("")
	print("##### sin salida: %s" % nivel)
	_fase = "sin_salida"
	if not await _montar(nivel):
		_ok("0 %s monta" % nivel, false)
		return
	var h: Dictionary = Niveles.hechizos_ruta(nivel)
	_sellos = h.get("sellos", [])
	_glifos = h.get("glifos", [])
	print("      hechizos de la ruta: sellos %s · glifos %s" % [str(_sellos), str(_glifos)])
	_inventario()
	_t("montaje e inventario")
	if _solo == "" or "2" in _solo:
		await _perder_barriles()
		await _perder_resto()
		_t("2 perder piezas")
	if _solo == "" or "3" in _solo:
		await _empujones(nivel)
		_t("3 y 4 empujones y placas")
	if _solo == "" or "5" in _solo:
		await _cargar_dentro(nivel)
		_t("5 cargar dentro")
	await _desmontar()


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Inventario
# ---------------------------------------------------------------------------------------------------------------------

func _lineas_pieza() -> Array:
	var r: Array = []
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			r.append(t)
	return r


func _nombrada_en_reglas(id: String) -> bool:
	for r in _lineas_reglas():
		if (r["linea"] as String).contains("=" + id + "."):
			return true
	return false


func _inventario() -> void:
	var cuentas: Dictionary = {}
	var sin_regla: Array = []
	var n: int = 0
	for t in _lineas_pieza():
		var id: String = t[1]
		var tipo: String = t[2]
		n += 1
		if not REGLAS.has(tipo):
			sin_regla.append("%s (%s)" % [id, tipo])
			continue
		if SOLO_CUENTA.has(tipo):
			cuentas[tipo] = int(cuentas.get(tipo, 0)) + 1
			continue
		var r: Array = REGLAS[tipo]
		var clase: String = r[0]
		var pasa: String = r[1]
		var vuelve: String = r[2]
		var pz: Puzle3D.Pieza = _pz().pieza(id)
		if tipo == "barril" and pz != null and pz.nodo is Barril3D and not (pz.nodo as Barril3D).repone and not (pz.nodo as Barril3D).vuelve:
			clase = "SOLUCION"
			pasa = "explota (barril de pelea)"
			vuelve = "no vuelve a propósito; al recargar"
		print("PIEZA %s | %s | %s | (%s,%s) | %s | %s | %s" % [_nivel_ss, id, tipo, t[3], t[4], clase, pasa, vuelve])
	for tipo in cuentas:
		print("PIEZA %s | (%d de %s) | FIJA | -" % [_nivel_ss, cuentas[tipo], tipo])
	var vivas: Dictionary = {}
	for g in ["empujable", "barriles_polvora"]:
		for x in get_nodes_in_group(g):
			if _pz() == null or _pz().pieza(String(x.name)) == null:
				vivas[String(x.name)] = g
	if not vivas.is_empty():
		_aviso("1 %s: hay piezas vivas que no están en el mapa (hechas por código): no se han perdido ni buscado" % _nivel_ss, str(vivas))
	_ok("1 %s: las %d piezas del mapa tienen regla" % [_nivel_ss, n], sin_regla.is_empty(), "tipo sin regla: %s" % str(sin_regla))
	for t in _lineas_pieza():
		if t[2] == "jarron":
			for k in range(5, t.size()):
				if t[k] == "contenido=agua":
					_ok("1 %s: el jarrón «%s» lleva agua y ella tiene el agua como otra vía" % [_nivel_ss, t[1]], _sellos.has("agua"))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Perderlas de verdad
# ---------------------------------------------------------------------------------------------------------------------

## La casilla de suelo más lejana (en línea recta, que es como mide el juego) que no toque una salida ni tenga pieza.
func _lejos_de(c: Vector2i) -> void:
	var no: Dictionary = _casillas_salida()
	for t in _lineas_pieza():
		no[Vector2i(t[3].to_int(), t[4].to_int())] = true
	var mejor: Vector2i = _celda_inicio
	var f: PackedStringArray = _m["filas"]
	for y in range(f.size()):
		for x in range(f[y].length()):
			var q := Vector2i(x, y)
			if f[y][x] == "." and not no.has(q) and not Terreno3D.bloqueada(q) and Vector2(q - c).length() > Vector2(mejor - c).length():
				mejor = q
	colocar_jugador(mejor)


func _barriles_mapa() -> Array:
	var r: Array = []
	for t in _lineas_pieza():
		if t[2] == "barril" and _pz().pieza(t[1]) != null and _pz().pieza(t[1]).nodo is Barril3D:
			r.append(_pz().pieza(t[1]).nodo)
	return r


func _en_su_sitio(b: Barril3D) -> bool:
	return is_instance_valid(b) and not b.explotado and b.visible and b.celda == b.celda_mapa


func _perder_barriles() -> void:
	if _barriles_mapa().is_empty():
		return
	var de_puzle: Array = []
	for b in _barriles_mapa():
		if b.repone or b.vuelve:
			de_puzle.append(b.id_pieza if b.id_pieza != "" else String(b.name))
		else:
			_ok("2 %s: el barril de pelea «%s» no lo nombra ninguna regla" % [_nivel_ss, b.name], not _nombrada_en_reglas(String(b.name)))
	# explotan en su sitio, de uno en uno (montar un nivel grande cuesta casi un minuto: se monta una vez y se repite solo si algo no vuelve)
	if not await _montar(_nivel_ss):
		return
	for id in de_puzle:
		var b: Barril3D = _pz().pieza(id).nodo
		if _romper_que == "barril":
			b.repone = false
			b.vuelve = false
		_lejos_de(b.celda)
		b.encender()
		await avanzar_s(8.0)
		var exploto: bool = not is_instance_valid(b) or b.explotado
		await avanzar_s(14.0)
		if not is_instance_valid(b):
			_ok("2 %s: el barril «%s» explota en su sitio y vuelve entero" % [_nivel_ss, id], false, "explotó %s y a los 22 s el barril ya no existe" % str(exploto))
			if not await _montar(_nivel_ss):
				return
			continue
		var resuelto: bool = b.repone and b.explotado and b.resuelto()
		_ok("2 %s: el barril «%s» explota en su sitio y vuelve entero a %s" % [_nivel_ss, id, str(b.celda_mapa)], exploto and (_en_su_sitio(b) or resuelto),
			"no vuelve porque su puzle queda resuelto" if resuelto else ("explotó %s · a los 22 s: entero %s, en %s" % [str(exploto), str(_en_su_sitio(b)), str(b.celda)]))
	# echados a rodar y abandonados
	if not await _montar(_nivel_ss):
		return
	for id in de_puzle:
		for d in DIRS_C:
			var antes: Variant = _pz().pieza(id).nodo
			if not is_instance_valid(antes) or not _en_su_sitio(antes) or antes.encendido:
				if not await _montar(_nivel_ss):
					return
			var b: Barril3D = _pz().pieza(id).nodo
			if _romper_que == "barril":
				b.repone = false
				b.vuelve = false
			_lejos_de(b.celda)
			if not Rodar.golpear(b, d) or b.celda_mapa == b.celda and not bool(Rodar.de(b).get("rodando")):
				continue
			await avanzar_s(8.0)
			if not is_instance_valid(b):
				_ok("2 %s: el barril «%s» echado a rodar hacia %s vuelve" % [_nivel_ss, id, str(d)], false, "ya no existe")
				continue
			var donde: Vector2i = b.celda
			_lejos_de(donde)
			var lejos: float = Vector2(jugador.position.x - b.global_position.x, jugador.position.z - b.global_position.z).length() / Terreno3D.casilla
			await avanzar_s(20.0)
			if not is_instance_valid(b):
				_ok("2 %s: el barril «%s» echado a rodar hacia %s y abandonado vuelve" % [_nivel_ss, id, str(d)], false, "ya no existe")
				continue
			var bien: bool = _en_su_sitio(b) or (b.explotado and b.resuelto()) or (b.pequeno and not b.vuelve and b.explotado)
			if not bien and lejos <= Rodar.LEJOS_CASILLAS:
				_aviso("2 %s: el barril «%s» rodado hacia %s queda en %s y no hay casilla a más de 7 para abandonarlo" % [_nivel_ss, id, str(d), str(b.celda)])
			else:
				_ok("2 %s: el barril «%s» echado a rodar hacia %s y abandonado vuelve a %s" % [_nivel_ss, id, str(d), str(b.celda_mapa)], bien,
					"paró en %s (%s) · ahora en %s" % [str(donde), String(Rodar.de(b).get("paro")) if is_instance_valid(b) and Rodar.de(b) != null else "?", str(b.celda)])


func _rocas() -> Array:
	var r: Array = []
	for t in _lineas_pieza():
		if ["roca_empujable", "bloque", "vagoneta"].has(t[2]) and _pz().pieza(t[1]) != null and _pz().pieza(t[1]).nodo is BloqueEmpujable3D:
			r.append(_pz().pieza(t[1]).nodo)
	return r


func _perder_resto() -> void:
	if not await _montar(_nivel_ss):
		return
	var ids: Array = []
	for r in _rocas():
		if not r.atascado:
			ids.append(String(r.name))
	if not ids.is_empty():
		_lejos_de((_rocas()[0] as BloqueEmpujable3D).celda)
		for id in ids:
			var r: BloqueEmpujable3D = _pz().pieza(id).nodo
			if r is Vagoneta3D:
				continue
			if _romper_que == "roca":
				r.set_process(false)
			r.hundirse_en_lava()
		await avanzar_s(4.0)
		for id in ids:
			var r: BloqueEmpujable3D = _pz().pieza(id).nodo
			if not (r is Vagoneta3D):
				_ok("2 %s: «%s» hundida en lava vuelve a %s" % [_nivel_ss, id, str(r.origen)], not r.hundido_en_lava and r.celda == r.origen and r.visible, "en %s" % str(r.celda))
		# metidas donde `_perdido()`
		for id in ids:
			var r: BloqueEmpujable3D = _pz().pieza(id).nodo
			var sitio: Vector2i = _casilla_perdida(r)
			if sitio == FUERA:
				_aviso("2 %s: «%s»: a 6 casillas no hay ninguna donde quede sin poder moverse" % [_nivel_ss, id])
				continue
			_mover_roca(r, sitio)
			if _romper_que == "roca":
				r.set_process(false)
			_lejos_de(sitio)
			await avanzar_s(6.0)
			_ok("2 %s: «%s» metida en %s (sin movimiento posible) vuelve a %s" % [_nivel_ss, id, str(sitio), str(r.origen)], r.celda == r.origen, "en %s" % str(r.celda))
			_mover_roca(r, r.origen)
		for id in ids:
			var r: BloqueEmpujable3D = _pz().pieza(id).nodo
			if r is Vagoneta3D:
				for c in (r as Vagoneta3D).rieles:
					var vecinos: int = 0
					for d in DIRS_C:
						vecinos += 1 if (r as Vagoneta3D).rieles.has((c as Vector2i) + d) else 0
					if vecinos == 1 and c != r.origen and not Terreno3D.bloqueada(c):
						_mover_roca(r, c)
						_lejos_de(c)
						var perdida: bool = bool(r.call("_perdido"))
						var sirve: bool = bool(r.call("_sirviendo"))
						await avanzar_s(6.0)
						var se_mueve: bool = false
						for d in DIRS_C:
							se_mueve = se_mueve or r.puede_moverse(d)
						_ok("2 %s: vagoneta «%s» en el extremo %s: vuelve o se puede sacar" % [_nivel_ss, id, str(c)], r.celda == r.origen or se_mueve or sirve,
							"perdida %s · sobre placa %s · en %s" % [str(perdida), str(sirve), str(r.celda)])
						_mover_roca(r, r.origen)
	await _perder_en_agua()
	# sogas, cuerdas y pasarela
	for t in _lineas_pieza():
		var pz: Puzle3D.Pieza = _pz().pieza(t[1])
		if pz == null or pz.nodo == null or not is_instance_valid(pz.nodo):
			continue
		if t[2] == "colgante" and pz.nodo.get("_soga") != null:
			var soga: Node = pz.nodo.get("_soga")
			if not soga.call("can_burn"):
				continue
			soga.call("ignite")
			await avanzar_s(3.0)
			var ardio: bool = bool(soga.get("rota"))
			await avanzar_s(8.0)
			_ok("2 %s: la soga de «%s» se quema y vuelve sola" % [_nivel_ss, t[1]], ardio and not bool(soga.get("rota")) and not bool(pz.nodo.get("rota_ya")),
				"llegó a romperse %s · rota_ya %s" % [str(ardio), str(pz.nodo.get("rota_ya"))])
		elif t[2] == "pasarela_raices":
			pz.nodo.call("quemar_raices")
			await avanzar_s(14.0)
			var cayo: int = int(pz.nodo.get("caidas_totales"))
			await avanzar_s(30.0)
			_ok("2 %s: las tablas de «%s» arden y vuelven" % [_nivel_ss, t[1]], cayo > 0 and bool(pz.nodo.get("entera")) and not bool(pz.nodo.get("alguna_caida")),
				"caídas %d · entera %s" % [int(pz.nodo.get("caidas_totales")), str(pz.nodo.get("entera"))])


func _casilla_perdida(r: BloqueEmpujable3D) -> Vector2i:
	var mejor: Vector2i = FUERA
	var o: Vector2i = r.origen
	for radio in range(1, 7):
		for y in range(-radio, radio + 1):
			for x in range(-radio, radio + 1):
				var c: Vector2i = o + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != radio or not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Terreno3D.es_agua(c) or Terreno3D.es_vacio(c):
					continue
				if Terreno3D.altura_en(c) != Terreno3D.altura_en(o) or (r is Vagoneta3D and not (r as Vagoneta3D).rieles.has(c)):
					continue
				_mover_roca(r, c)
				var vale: bool = bool(r.call("_perdido")) and not bool(r.call("_sirviendo"))
				_mover_roca(r, o)
				if vale:
					return c
	return mejor


func _mover_roca(r: BloqueEmpujable3D, c: Vector2i) -> void:
	if r.celda != FUERA:
		Terreno3D.liberar_celda(r.celda)
		r._olvidar(r.celda)
	r.celda = c
	r.moviendo = false
	if c == FUERA:
		r.position = Vector3(-500.0, -50.0, -500.0)
		return
	r.position = Terreno3D.centro_de(c, Cuestas.y_centro(c))
	Terreno3D.bloquear_celda(c)
	r._registrar(c)


# ---------------------------------------------------------------------------------------------------------------------
#  El grafo de casillas, andado con las colisiones de verdad
# ---------------------------------------------------------------------------------------------------------------------

func _filas_de(c: Vector2i) -> String:
	var f: PackedStringArray = _m["filas"]
	if c.x < 0 or c.y < 0 or c.y >= f.size() or c.x >= f[c.y].length():
		return "#"
	return f[c.y][c.x]


func _pedir_formas() -> void:
	var f: PackedStringArray = _m["filas"]
	for y in range(f.size()):
		for x in range(f[y].length()):
			if f[y][x] != "#" and f[y][x] != "~":
				Terreno3D.es_parcial(Vector2i(x, y), true)
				Terreno3D.es_parcial(Vector2i(x + 1, y), true)
				Terreno3D.es_parcial(Vector2i(x, y + 1), true)


## Aristas dirigidas entre casillas vecinas, con la rejilla fina de `_andar_fino`, sembrada en cada casilla de `semillas` que aún no se haya pisado.
func _grafo(abre: Dictionary, semillas: Array) -> Dictionary:
	var aristas: Dictionary = {}
	var vistos: Dictionary = {}
	var p_antes: Vector3 = jugador.position
	for s in semillas:
		if aristas.has(s) or _filas_de(s) == "#" or (Terreno3D.bloqueada(s) and not abre.has(s)) or (_filas_de(s) == "~" and not abre.has(s)):
			continue
		var p0: Vector3 = _punto_de_casilla(s)
		aristas[s] = {}
		vistos[_k(p0)] = true
		var cola: Array = [p0]
		var i: int = 0
		while i < cola.size():
			var q: Vector3 = cola[i]
			i += 1
			var cq: Vector2i = Terreno3D.celda_de(q)
			for d in DIRS:
				var p := Vector3(q.x + (d as Vector2).x * PASO, q.y, q.z + (d as Vector2).y * PASO)
				var k: Vector2i = _k(p)
				var c: Vector2i = Terreno3D.celda_de(p)
				var visto: bool = vistos.has(k)
				if visto and (c == cq or (aristas.get(cq, {}) as Dictionary).has(c)):
					continue
				if _filas_de(c) == "#" or (_filas_de(c) == "~" and not abre.has(c)):
					continue
				p.y = _altura_pies(p)
				var vale: bool = abre.has(c) and not _pisable(c)
				if not vale:
					jugador.position = q
					vale = bool(jugador.call("_puede_estar", p))
				if not vale:
					continue
				if not aristas.has(cq):
					aristas[cq] = {}
				if not aristas.has(c):
					aristas[c] = {}
				if c != cq:
					aristas[cq][c] = true
				if not visto:
					vistos[k] = true
					cola.append(p)
	jugador.position = p_antes
	return aristas


## Quita lo que estorba: piezas que se empujan, barriles, jarrones y enemigos.
func _despejar(rocas: bool) -> void:
	_apartados = []
	if rocas:
		for r in get_nodes_in_group("empujable"):
			if r is BloqueEmpujable3D and not (r as BloqueEmpujable3D).atascado:
				(r as Node).set_process(false)
				_mover_roca(r, FUERA)
	for b in get_nodes_in_group("barriles_polvora"):
		if b is Barril3D:
			_apartados.append([b, (b as Barril3D).celda])
			Terreno3D.liberar_celda((b as Barril3D).celda)
			(b as Barril3D).celda = FUERA
			(b as Barril3D).position = Vector3(-500.0, -50.0, -520.0)
			(b as Node).remove_from_group("barriles_polvora")
			(b as Node).set_process(false)
	for x in get_nodes_in_group("rompible"):
		if x is Rompible3D:
			Terreno3D.liberar_celda((x as Rompible3D).celda)
			(x as Node).remove_from_group("rompible")
			(x as Node).remove_from_group("peso")
			(x as Node3D).position = Vector3(-500.0, -50.0, -540.0)
	var gob: Variant = maqueta.get("_goblins")
	# no se borran (hay guiones que los siguen apuntando): se paran y se llevan lejos
	for g in get_nodes_in_group("combate3d"):
		(g as Node).remove_from_group("combate3d")
		(g as Node).remove_from_group("peso")
		(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
		if g is Node3D:
			(g as Node3D).position = Vector3(-500.0, -50.0, -560.0)
	if gob is Array:
		(gob as Array).clear()


## Casillas de las piezas de `CIERRAN` (menos las que se empujan) y del suelo con letra de puzle: casilla -> ids.
func _cierres(tipos_no: Array) -> Dictionary:
	var r: Dictionary = {}
	for t in _lineas_pieza():
		if CIERRAN.has(t[2]) and not tipos_no.has(t[2]):
			for q in _celdas_que_abre(t):
				if not r.has(q):
					r[q] = []
				r[q].append(t[1])
	return r


func _semillas_base() -> Array:
	var r: Array = [_celda_inicio]
	for e in get_nodes_in_group("entrada_nivel"):
		r.append(e.get("celda"))
	# a otra planta se llega por una escalera, no andando: sus llegadas también son puntos de entrada a una sala
	for nd in _nodos_de_enlaces():
		if nd.has_method("enlaces"):
			for x in nd.call("enlaces"):
				if bool(x["abierto"]):
					r.append(x["a"])
	return r


func _casillas_salida() -> Dictionary:
	var r: Dictionary = {}
	for s in get_nodes_in_group("salida_nivel"):
		if not is_instance_valid(s) or (String(s.get("modo")) == "pisar" and not s.is_processing()):
			continue
		for c in s.get("celdas"):
			r[c] = true
			for d in DIRS_C:
				r[(c as Vector2i) + d] = true
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  3 y 4 · Empujones
# ---------------------------------------------------------------------------------------------------------------------

## Metas de un grupo (prefijo del id): placas de peso y ascensores que nombran piezas de ese bloque.
func _metas_de(prefijo: String) -> Array:
	var r: Array = []
	for t in _lineas_pieza():
		if t[1].get_slice("_", 0) != prefijo:
			continue
		var pz: Puzle3D.Pieza = _pz().pieza(t[1])
		if pz == null or pz.nodo == null:
			continue
		if pz.nodo is Pulsador3D and int((pz.nodo as Pulsador3D).get("peso_min")) > 0:
			var p: Pulsador3D = pz.nodo
			var celdas: Array = [p.celda] if p.bandeja.is_empty() else p.bandeja.duplicate()
			r.append({"tipo": "placa", "id": t[1], "n": int(p.peso_min), "celdas": celdas, "nodo": p})
		elif pz.nodo is PlataformaContrapeso3D:
			var a: PlataformaContrapeso3D = pz.nodo
			r.append({"tipo": "ascensor", "id": t[1], "n": int(ceil(a.pide)), "celdas": [a.get("plato")], "celda": a.get("celda"), "nodo": a})
	return r


func _empujones(nivel: String) -> void:
	if not await _montar(nivel):
		return
	var grupos: Dictionary = {}
	for r in _rocas():
		if r.atascado:
			_aviso("3 %s: «%s» está `atascado=si`: no se mueve, no puede estorbar de más" % [nivel, r.name])
			continue
		var p: String = String(r.name).get_slice("_", 0)
		if not grupos.has(p):
			grupos[p] = []
		grupos[p].append(String(r.name))
	for prefijo in grupos:
		await _grupo(nivel, prefijo, grupos[prefijo])


func _todas_alcanzables(g: Dictionary, metas: Array) -> bool:
	for mi in range(metas.size()):
		if not (g["estados"] as Array).any(func(e: Dictionary) -> bool: return e["metas"].has(mi)):
			return false
	return true


func _puertas_de_la_meta(metas: Array) -> Array:
	var r: Array = []
	for linea in _m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() < 3 or t[0] != "puzle":
			continue
		var es_de_meta: bool = false
		for k in t:
			for m in metas:
				es_de_meta = es_de_meta or k.begins_with("cuando=%s." % m["id"])
		if not es_de_meta:
			continue
		for k in t:
			if k.begins_with("hace=") or k.begins_with("y="):
				var a: String = k.get_slice("=", 1)
				if a.ends_with(".abrir") or a.ends_with(".tender"):
					r.append(a.get_slice(".", 0))
	return r


func _grupo(nivel: String, prefijo: String, ids: Array) -> void:
	if not await _montar(nivel):
		return
	var metas: Array = _metas_de(prefijo)
	var rocas: Array = []
	for id in ids:
		rocas.append(_pz().pieza(id).nodo)
	var origenes: Array = []
	for r in rocas:
		origenes.append((r as BloqueEmpujable3D).origen)
	var via: bool = metas.is_empty() and rocas.size() == 1 and rocas[0] is Vagoneta3D and _nombrada_en_reglas(ids[0])
	if via:
		metas.append({"tipo": "via", "id": "vía de %s (se puede lanzar hacia %s)" % [ids[0], str((rocas[0] as Vagoneta3D).sentido)], "n": 0, "celdas": [], "nodo": rocas[0]})
	if metas.is_empty():
		for id in ids:
			var clave: String = "%s:%s" % [nivel, id]
			_aviso("3 %s: «%s» sin meta declarada" % [nivel, id], String(SIN_META.get(clave, "NO está en la tabla SIN_META: hay que mirar para qué sirve")))
	# el grafo: sin piezas, sin barriles ni jarrones, y los cierres abiertos salvo lo que abre la propia meta
	var no_abrir: Array = _puertas_de_la_meta(metas)
	if via:                                              # el muro contra el que se lanza es la meta: sigue entero
		for l in _lineas_pieza():
			if l[2] == "muro" and l[1].get_slice("_", 0) == prefijo:
				no_abrir.append(l[1])
	_calzadas = {}
	for o in origenes:
		if Cuestas.activo and Cuestas.es_rampa(o):
			for n in get_nodes_in_group("rompible"):
				if n is Rompible3D and (n as Rompible3D).celda == o - Cuestas.subida(o):
					_calzadas[o] = true
	_despejar(false)
	for r in get_nodes_in_group("empujable"):
		(r as Node).set_process(false)
		_mover_roca(r, FUERA)
	var abre: Dictionary = {}
	var cierres: Dictionary = _cierres(["roca_empujable", "bloque", "vagoneta", "barril"])
	for c in cierres:
		var vale: bool = true
		for id in cierres[c]:
			vale = vale and not no_abrir.has(id)
		if vale:
			abre[c] = true
			Terreno3D.liberar_celda(c)
	_pedir_formas()
	await avanzar(260)
	var semillas: Array = _semillas_base()
	semillas.append_array(origenes)
	_aristas = _grafo(abre, semillas)
	_salidas_junto = _casillas_salida()
	for nd in _nodos_de_enlaces():                       # coger una escalera es salir de la sala
		if nd.has_method("enlaces"):
			for x in nd.call("enlaces"):
				if bool(x["abierto"]):
					_salidas_junto[x["desde"]] = true
	var salidas_base: Dictionary = _salidas_junto.duplicate()
	var g: Dictionary = {}
	var inicio: Vector2i = FUERA
	var fuera: Array = []
	var margen_usado: int = 0
	for margen in MARGENES:
		var salidas_antes: Dictionary = _salidas_junto
		var ventana_antes: Rect2i = _ventana
		_salidas_junto = salidas_base.duplicate()
		_poner_ventana(origenes, metas, margen)
		for i in range(rocas.size()):
			_mover_roca(rocas[i], origenes[i])
		var entra: Vector2i = _zona_inicial(origenes)
		print("      grupo %s de %s: piezas %s en %s · metas %s · cierres que no se dan por abiertos %s · entra por %s · ventana de %d" % [prefijo, nivel, str(ids), str(origenes),
			str(metas.map(func(m: Dictionary) -> String: return "%s (peso %d en %s)" % [m["id"], m["n"], str(m["celdas"])])), str(no_abrir), str(entra), margen])
		_tierra = _sellos.has("tierra")
		var h: Dictionary = _explorar(rocas, metas, origenes, entra, false)
		if not _tierra and not _todas_alcanzables(h, metas):
			var sin: Array = (h["estados"] as Array).map(func(e: Dictionary) -> Array: return e["metas"])
			for e in h["estados"]:
				e["metas"] = e["metas_t"]
			if _todas_alcanzables(h, metas):
				_tierra = true
				_aviso("3 %s grupo %s: con los hechizos de la ruta (%s) el modelo no cumple la meta; se mide suponiendo que ella vuelve con el sello de tierra" % [nivel, prefijo, str(_sellos)])
			else:
				for x in range(sin.size()):
					h["estados"][x]["metas"] = sin[x]
		if h["tope"] and not g.is_empty():
			print("      con la ventana de %d la búsqueda no se acaba (%d estados, %d expandidos): se queda la de %d" % [margen, h["estados"].size(), h["expandidos"], margen_usado])
			_salidas_junto = salidas_antes
			_ventana = ventana_antes
			break
		g = h
		inicio = entra
		margen_usado = margen
		fuera = _por_fuera(g, metas)
		if fuera.is_empty() or g["tope"]:
			break
		print("      con la ventana de %d hay %d estados que solo se salvan saliendo de ella: se ensancha" % [margen, fuera.size()])
	if not fuera.is_empty():
		var x: Dictionary = g["estados"][fuera[0]]
		_aviso("3 %s grupo %s: %d estados son buenos SOLO porque desde ellos se sale de la ventana de %d (no se ha mirado qué pasa fuera)" % [nivel, prefijo, fuera.size(), margen_usado],
			"por ejemplo piezas en %s y ella en %s" % [str(x["cels"]), str(x["pos"])])
	var con_haz: bool = _tierra and _glifos.has("haz")
	print("      grupo %s: %d estados%s · %d empujones distintos" % [prefijo, g["estados"].size(), " (TOPE alcanzado: lo no expandido se da por bueno y la sala queda sin veredicto)" if g["tope"] else "", g["muestras"].size()])
	await _comprobar_muestra(nivel, prefijo, rocas, g)
	# sin veredicto firme: la búsqueda no se acabó, o hay estados que solo se salvan saliendo de la ventana
	var cojo: String = "la búsqueda no se acaba" if g["tope"] else ("" if fuera.is_empty() else "%d estados solo se salvan saliendo de la ventana" % fuera.size())
	if metas.is_empty():
		var tapon: Array = _malos(g, func(e: Dictionary) -> bool: return e["salida"])
		if not g["estados"][0]["salida"]:
			_aviso("3 %s grupo %s: ni de entrada llega el modelo a una salida: no se mira el tapón" % [nivel, prefijo])
		elif tapon.is_empty() and cojo != "":
			_aviso("3 %s grupo %s: SIN VEREDICTO sobre el tapón: %s (%d estados, ninguno malo entre los expandidos)" % [nivel, prefijo, cojo, g["estados"].size()])
		elif tapon.is_empty():
			_ok("3 %s grupo %s: ningún empujón la deja sin camino a una salida (%d estados)" % [nivel, prefijo, g["estados"].size()], true)
		else:
			await _informar_malo(nivel, prefijo, "tapón (sin camino a una salida)", rocas, origenes, g, tapon[0], tapon.size(), "ENCIERRO", abre)
		return
	for mi in range(metas.size()):
		var m: Dictionary = metas[mi]
		var malos: Array = _malos(g, func(e: Dictionary) -> bool: return e["metas"].has(mi))
		var alguna: bool = false
		for e in g["estados"]:
			alguna = alguna or e["metas"].has(mi)
		if not alguna:
			_aviso("3 %s grupo %s: el modelo no encuentra desde el principio cómo cumplir «%s»: no se dan estados por malos (¿pide un hechizo o el modelo falla?)" % [nivel, prefijo, m["id"]])
			continue
		print("      meta «%s»: %d estados, %d malos" % [m["id"], g["estados"].size(), malos.size()])
		var todos_malos: Array = malos
		if m["tipo"] == "ascensor" and _tierra and not malos.is_empty():
			malos = await _via_muro(nivel, prefijo, rocas, origenes, g, malos, m)
		if malos.is_empty() and not todos_malos.is_empty() and cojo == "":
			pass                                          # lo que había tiene otra vía: ya queda dicho como AVISO
		elif malos.is_empty() and cojo != "":
			_aviso("3 %s grupo %s: SIN VEREDICTO sobre «%s»: %s (%d estados, ninguno malo entre los expandidos)" % [nivel, prefijo, m["id"], cojo, g["estados"].size()])
		elif malos.is_empty():
			_ok("3 %s grupo %s: desde todo estado se puede volver a cumplir «%s»" % [nivel, prefijo, m["id"]], true, "%d estados" % g["estados"].size())
		else:
			var encierros: Array = []
			var salen: Array = []
			for i in malos:
				(salen if g["estados"][i]["salida"] else encierros).append(i)
			for par in [["ENCIERRO", encierros], ["SOLO SALIENDO", salen]]:
				if not (par[1] as Array).is_empty():
					await _informar_malo(nivel, prefijo, String(m["id"]), rocas, origenes, g, par[1][0], (par[1] as Array).size(), par[0], abre, m, con_haz, mi)
		_placas_mal_ocupadas(nivel, prefijo, m, rocas, g, malos)
	# con tope, además cada pieza sola (las otras en su sitio), que sí se recorre entera
	if g["tope"] and rocas.size() > 1:
		for r in range(rocas.size()):
			var h: Dictionary = _explorar(rocas, metas, origenes, inicio, con_haz, [r])
			for mi in range(metas.size()):
				if not (h["estados"] as Array).any(func(e: Dictionary) -> bool: return e["metas"].has(mi)):
					continue
				var malos: Array = _malos(h, func(e: Dictionary) -> bool: return e["metas"].has(mi))
				# moviendo solo esta, las otras podrían bastar: solo es malo si tampoco sale con la búsqueda conjunta desde ahí
				var firmes: Array = []
				for x in malos.slice(0, 1):
					var j: Dictionary = _explorar(rocas, metas, h["estados"][x]["cels"], h["estados"][x]["pos"], con_haz)
					if not j["tope"] and not (j["estados"] as Array).any(func(e: Dictionary) -> bool: return e["metas"].has(mi)):
						firmes.append(x)
				print("      solo «%s»: %d estados, %d sin meta moviendo solo esa, %d confirmado con todas (se prueba el primero)" % [rocas[r].name, h["estados"].size(), malos.size(), firmes.size()])
				if not firmes.is_empty():
					await _informar_malo(nivel, prefijo, String(metas[mi]["id"]) + " (moviendo solo " + String(rocas[r].name) + ")", rocas, origenes, h, firmes[0], firmes.size(), "SOLO SALIENDO", abre, metas[mi], con_haz, mi)


func _poner_ventana(origenes: Array, metas: Array, margen: int) -> void:
	var r := Rect2i(origenes[0], Vector2i.ONE)
	for c in origenes:
		r = r.expand(c)
	for m in metas:
		for c in m["celdas"]:
			r = r.expand(c)
	_ventana = r.grow(margen)
	# salidas de fuera de la ventana: las casillas de borde desde las que, sin pasar por la ventana, se llega a una salida cuentan como salida
	var rev: Dictionary = {}
	for a in _aristas:
		for b in _aristas[a]:
			if not rev.has(b):
				rev[b] = []
			rev[b].append(a)
	var cola: Array = []
	var bueno: Dictionary = {}
	for c in _salidas_junto:
		if _aristas.has(c) and not _ventana.has_point(c):
			bueno[c] = true
			cola.append(c)
	var i: int = 0
	while i < cola.size():
		for a in rev.get(cola[i], []):
			if not bueno.has(a) and not _ventana.has_point(a):
				bueno[a] = true
				cola.append(a)
		i += 1
	for c in bueno:
		_salidas_junto[c] = true


## La casilla desde la que se entra en la sala: la entrada o el arranque que alcanza las piezas con menos pasos.
func _zona_inicial(origenes: Array) -> Vector2i:
	var mejor: Vector2i = _celda_inicio
	var mejor_d: int = 1 << 30
	var ocup: Dictionary = {}
	for c in origenes:
		ocup[c] = true
	for s in _semillas_base():
		var visto: Dictionary = {s: 0}
		var de: Dictionary = {}
		var cola: Array = [s]
		var i: int = 0
		while i < cola.size():
			var c: Vector2i = cola[i]
			i += 1
			var toca: bool = false
			for d in DIRS_C:
				toca = toca or ocup.has(c + d)
			if toca:
				if int(visto[c]) < mejor_d:
					mejor_d = visto[c]
					# se arranca donde el camino desde la entrada entra en la sala (no pegada a la pieza: abajo de un escalón no se vuelve a subir)
					mejor = c
					var paso: Vector2i = c
					while de.has(paso):
						paso = de[paso]
						if not _ventana.has_point(paso):
							break                        # solo el último tramo del camino, el que ya no sale de la sala
						mejor = paso
				break
			for v in _aristas.get(c, {}):
				if not visto.has(v) and not ocup.has(v):
					visto[v] = int(visto[c]) + 1
					de[v] = c
					cola.append(v)
	return mejor


func _region(desde: Vector2i, ocup: Dictionary) -> Dictionary:
	var visto: Dictionary = {desde: true}
	var cola: Array = [desde]
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		if not _ventana.has_point(c):
			continue
		for v in _aristas.get(c, {}):
			if not visto.has(v) and not ocup.has(v):
				visto[v] = true
				cola.append(v)
	return visto


func _colocar_todas(rocas: Array, cels: Array) -> void:
	for r in rocas:
		var b: BloqueEmpujable3D = r
		# la vigilancia de las cuestas empuja lo que está parado en una rampa aunque su `_process` esté apagado: se le quita el empujón a medias
		if b.moviendo:
			if b._destino != b.celda:
				Terreno3D.liberar_celda(b._destino)
				b._olvidar(b._destino)
			b.moviendo = false
			b.acoplado = false
			b.vel = 0.0
		if b.celda != FUERA:
			Terreno3D.liberar_celda(b.celda)
			b._olvidar(b.celda)
			b.celda = FUERA
	for i in range(rocas.size()):
		_mover_roca(rocas[i], cels[i])
	_alturas_de_plataformas()


## Las plataformas de contrapeso, como quedan en el juego con ese peso en el plato (30/12: dejarlas siempre abajo daba por bueno sacar la roca del plato
## hacia la plataforma ya subida, y en el motor no se puede). Sacarla en el par de segundos que tarda en subir sí se puede: el modelo no lo cuenta.
func _alturas_de_plataformas() -> void:
	for n in get_nodes_in_group("plato_peso"):
		if not (n is PlataformaContrapeso3D):
			continue
		var a: PlataformaContrapeso3D = n
		var alta: bool = a.peso_en_plato() >= a.pide - 0.001
		a.subida = a.recorrido() if alta else 0.0
		a.en_lo_alto = alta
		a.en_el_suelo = not alta
		a.set("_espera", a.ESPERA_BAJA_S if alta else 0.0)
		a.call("_poner_cota")


func _poner_jugadora(c: Vector2i) -> void:
	colocar_jugador(c)


func _tras_vueltas(rocas: Array, cels: Array, pos: Vector2i, vueltas: bool = true) -> Array:
	var r: Array = cels.duplicate()
	var cambio: bool = true
	var guarda: int = 0
	while cambio and guarda < 20:
		cambio = false
		guarda += 1
		var puestas: bool = false
		for i in range(rocas.size()):
			var b: BloqueEmpujable3D = rocas[i]
			if r[i] == FUERA or (r[i] == b.origen and not (Cuestas.activo and Cuestas.es_rampa(r[i]))):
				continue
			if not puestas:
				_colocar_todas(rocas, r)
				_poner_jugadora(pos)
				puestas = true
			# en una rampa sin calzo y sin ella detrás, baja hasta el llano
			if Cuestas.activo and Cuestas.es_rampa(r[i]) and not (r[i] == b.origen and _calzadas.has(b.origen)):
				var v: Variant = _destino_empujon(b, -Cuestas.subida(r[i]))
				if v != null and v != r[i] and (v == FUERA or not r.has(v)):
					r[i] = v
					cambio = true
					puestas = false
					continue
			if vueltas and _romper_que != "empujon" and r[i] != b.origen and not r.has(b.origen) and bool(b.call("_perdido")) and not bool(b.call("_sirviendo")):
				r[i] = b.origen
				cambio = true
				puestas = false
	return r


## Dónde acaba la pieza si la empujan hacia `d` (con las reglas de `empujar`): FUERA = rellena una sima; null = no se mueve.
func _destino_empujon(b: BloqueEmpujable3D, d: Vector2i) -> Variant:
	var h: Vector2i = b.celda + d
	if not (b is Vagoneta3D) and b.material != "hielo" and Terreno3D.en_mapa(h):
		if Terreno3D.es_vacio(h) and not Terreno3D.plataformas_tierra.has(h) and not b.atado:
			return FUERA
		if ChoquesSS.ROCA_AGUA and Terreno3D.es_agua(h) and not Terreno3D.plataformas_tierra.has(h) and not lanzador.pozas_tapables.has(h):
			return b.origen
	if not b.puede_moverse(d):
		return null
	var cur: Vector2i = b.celda
	var c: Vector2i = h
	for _i in range(40):
		if bool(b.call("_cae", cur, c)):
			return c
		if Cuestas.activo and Cuestas.es_rampa(c) and Cuestas.subida(c) == -d and bool(b.call("_casilla_libre", c + d, c)):
			cur = c
			c += d
			continue
		return c
	return c


func _idx(c: Vector2i) -> int:
	return c.y * 1000 + c.x


func _estado(rocas: Array, metas: Array, cels: Array, pos: Vector2i, ultima: Vector2i, padre: int, paso: Array) -> Dictionary:
	var sujetas: Array = _sujetas(rocas, cels, pos)
	var reg: Dictionary = _region_de(rocas, metas, cels, pos)          # no se guarda: se vuelve a calcular al expandir
	var rep: int = 1 << 30
	var salida: bool = false
	for c in reg:
		rep = mini(rep, _idx(c))
		salida = salida or _salidas_junto.has(c)
	var cumplidas: Array = []
	var con_tierra: Array = []          # lo mismo suponiendo que ella trae el sello de tierra: así no hay que buscar dos veces
	for mi in range(metas.size()):
		var m: Dictionary = metas[mi]
		var si: bool = false
		if m["tipo"] == "placa":
			si = (m["nodo"] as Pulsador3D).peso_en_casilla() >= int(m["n"])
		elif m["tipo"] == "ascensor":
			var peso: float = (m["nodo"] as PlataformaContrapeso3D).peso_en_plato()
			si = peso >= float(m["n"]) and ultima == m["celda"]
			var piedra: bool = peso < float(m["n"]) and peso + 1.0 >= float(m["n"]) and reg.has(m["celda"])
			if si or piedra:
				con_tierra.append(mi)
			si = si or (_tierra and piedra)
		else:
			si = (rocas[0] as BloqueEmpujable3D).puede_moverse((rocas[0] as Vagoneta3D).sentido)
		if si:
			cumplidas.append(mi)
			if m["tipo"] != "ascensor":
				con_tierra.append(mi)
	var clave: Array = cels.duplicate()
	clave.append(rep if sujetas.is_empty() else -1 - _idx(pos))        # sujetando una roca, importa dónde está ella
	clave.append(ultima if metas.any(func(m: Dictionary) -> bool: return m["tipo"] == "ascensor") else FUERA)
	return {"cels": cels, "pos": pos, "clave": clave, "salida": salida, "metas": cumplidas, "metas_t": con_tierra, "sujetas": sujetas, "padre": padre, "paso": paso, "sig": [], "abierto": true, "fuera": false}


## Las piezas paradas en una rampa que solo ella sujeta: en cuanto se aparta, bajan.
func _sujetas(rocas: Array, cels: Array, pos: Vector2i) -> Array:
	var r: Array = []
	for i in range(rocas.size()):
		var c: Vector2i = cels[i]
		if c == FUERA or not Cuestas.activo or not Cuestas.es_rampa(c) or pos != c - Cuestas.subida(c):
			continue
		_colocar_todas(rocas, cels)
		_poner_jugadora(Vector2i(-50, -50))
		if _destino_empujon(rocas[i], -Cuestas.subida(c)) != null:
			r.append(i)
	return r


func _region_de(rocas: Array, metas: Array, cels: Array, pos: Vector2i) -> Dictionary:
	_colocar_todas(rocas, cels)
	var ocup: Dictionary = {}
	for c in cels:
		ocup[c] = true
	for m in metas:
		if m["tipo"] == "ascensor" and (m["nodo"] as PlataformaContrapeso3D).peso_en_plato() >= float(m["n"]) and pos != m["celda"]:
			ocup[m["celda"]] = true
	return _region(pos, ocup)


func _apuntar_estado(estados: Array, vistos: Dictionary, e: Dictionary, nuevo: Dictionary) -> void:
	var j: int = vistos.get(nuevo["clave"], -1)
	if j < 0:
		j = estados.size()
		vistos[nuevo["clave"]] = j
		estados.append(nuevo)
	(e["sig"] as Array).append(j)


## Lo que pasa sin empujar: ella se aparta de la roca que sujetaba (baja), o se aleja de la que quedó abajo y esta vuelve a su sitio (opcional: solo si de verdad se va).
## Un estado por cada zona distinta en la que puede acabar ella.
func _andar_y_que_pase(rocas: Array, metas: Array, estados: Array, vistos: Dictionary, k: int, region: Dictionary) -> void:
	var e: Dictionary = estados[k]
	var cels: Array = e["cels"]
	var sujetas: Array = e["sujetas"]
	for i in range(rocas.size()):
		var b: BloqueEmpujable3D = rocas[i]
		var c: Vector2i = cels[i]
		if c == FUERA:
			continue
		var candidatas: Array = []
		var nuevas0: Array = cels.duplicate()
		if sujetas.has(i):
			var linea: Dictionary = {}
			for n in range(1, 12):
				linea[c - Cuestas.subida(c) * n] = true
			candidatas = region.keys().filter(func(q: Vector2i) -> bool: return not linea.has(q) and not cels.has(q))
		elif sujetas.is_empty():
			if c == b.origen or cels.has(b.origen) or not Cuestas.caidas or Cuestas.y_centro(c) > Cuestas.y_centro(b.origen) - ChoquesSS.H_CAIDA:
				continue
			_colocar_todas(rocas, cels)
			if bool(b.call("_sirviendo")) and not b.vuelve_plato:      # 31/12 (MS-1135): con `vuelve_plato=si` el juego la devuelve también desde el plato
				continue
			candidatas = region.keys().filter(func(q: Vector2i) -> bool: return Vector2(q - c).length() > 7.0 and q != b.origen and not cels.has(q))
			nuevas0[i] = b.origen
		var tandas: int = 0
		while not candidatas.is_empty() and tandas < 6:
			tandas += 1
			var q: Vector2i = candidatas[0]
			var nuevas: Array = _tras_vueltas(rocas, nuevas0, q)
			var nuevo: Dictionary = _estado(rocas, metas, nuevas, q, q, k, [i, Vector2i.ZERO, q, false])
			_apuntar_estado(estados, vistos, e, nuevo)
			var zona: Dictionary = _region_de(rocas, metas, nuevas, q)
			candidatas = candidatas.filter(func(x: Vector2i) -> bool: return x != q and not zona.has(x))


## Estados (de dentro de la ventana) que son buenos SOLO porque desde ellos se sale de la ventana, para cualquiera de las metas (o, sin metas, para llegar a una salida).
func _por_fuera(g: Dictionary, metas: Array) -> Array:
	var pruebas: Array = []
	if metas.is_empty():
		if g["estados"][0]["salida"]:
			pruebas.append(func(e: Dictionary) -> bool: return e["salida"])
	else:
		for mi in range(metas.size()):
			if (g["estados"] as Array).any(func(e: Dictionary) -> bool: return e["metas"].has(mi)):
				pruebas.append(func(e: Dictionary) -> bool: return e["metas"].has(mi))
	var r: Dictionary = {}
	for f in pruebas:
		var laxos: Dictionary = {}
		for i in _malos(g, f):
			laxos[i] = true
		for i in _malos(g, f, true):
			if not laxos.has(i) and not g["estados"][i]["fuera"]:
				r[i] = true
	return r.keys()


func _perder_en_agua() -> void:
	# una roca hundida en agua de verdad (con la primera pieza del nivel que tenga agua cerca basta)
	for r in _rocas():
		var b: BloqueEmpujable3D = r
		if b.atascado or b is Vagoneta3D or b.material == "hielo":
			continue
		var o: Vector2i = b.origen
		var agua: Vector2i = FUERA
		for radio in range(1, 12):
			for y in range(-radio, radio + 1):
				for x in range(-radio, radio + 1):
					var w: Vector2i = o + Vector2i(x, y)
					if maxi(absi(x), absi(y)) != radio or not Terreno3D.en_mapa(w) or not Terreno3D.es_agua(w) or Terreno3D.plataformas_tierra.has(w) or lanzador.pozas_tapables.has(w):
						continue
					if agua == FUERA:
						agua = w
					for d in DIRS_C:
						var s: Vector2i = w - d
						if not Terreno3D.en_mapa(s) or Terreno3D.es_agua(s) or Terreno3D.es_vacio(s) or (s != o and Terreno3D.bloqueada(s)):
							continue
						_mover_roca(b, s)
						if _romper_que == "roca":
							b.set_process(false)
						_lejos_de(s)
						var empujada: bool = b.empujar(d) and b.hundido_en_lava
						if not empujada:
							_mover_roca(b, o)
							continue
						await avanzar_s(4.0)
						_ok("2 %s: «%s» empujada al agua (de %s hacia %s) se hunde y vuelve a %s" % [_nivel_ss, b.name, str(s), _nombre_dir(d), str(o)],
							not b.hundido_en_lava and b.celda == o and b.visible, "en %s" % str(b.celda))
						return
		if agua != FUERA:
			if _romper_que == "roca":
				b.set_process(false)
			b.hundirse_en_agua(agua, lanzador)
			var hundida: bool = b.hundido_en_lava
			await avanzar_s(4.0)
			_ok("2 %s: «%s» hundida en el agua de %s (`hundirse_en_agua`: empujando no se llega) vuelve a %s" % [_nivel_ss, b.name, str(agua), str(o)],
				hundida and not b.hundido_en_lava and b.celda == o and b.visible, "en %s" % str(b.celda))
			return


func _explorar(rocas: Array, metas: Array, cels0: Array, pos0: Vector2i, con_haz: bool, movibles: Array = []) -> Dictionary:
	var estados: Array = [_estado(rocas, metas, cels0, pos0, FUERA, -1, [])]
	var vistos: Dictionary = {estados[0]["clave"]: 0}
	var muestras: Array = []
	var fuera_ventana: int = 0
	var k: int = 0
	var t0: int = Time.get_ticks_msec()
	var por_tiempo: bool = false
	while k < estados.size() and estados.size() < _tope_estados:
		if Time.get_ticks_msec() - t0 > _t_explorar_ms:
			por_tiempo = true
			break
		var e: Dictionary = estados[k]
		var cels: Array = e["cels"]
		if k > 0 and (not _ventana.has_point(e["pos"]) or cels.any(func(c: Vector2i) -> bool: return c != FUERA and not _ventana.has_point(c))):
			fuera_ventana += 1
			e["fuera"] = true
			k += 1
			continue                                   # queda «abierto»: se cuenta aparte lo que solo se salva por esto
		var region: Dictionary = _region_de(rocas, metas, cels, e["pos"])
		var sujeta: bool = not (e["sujetas"] as Array).is_empty()
		for i in range(rocas.size()):
			if cels[i] == FUERA or not movibles.is_empty() and not movibles.has(i):
				continue
			var b: BloqueEmpujable3D = rocas[i]
			for d in DIRS_C:
				var rc: Vector2i = cels[i]
				var p: Vector2i = rc - d
				var andando: bool = region.has(p) and (_aristas.get(p, {}) as Dictionary).has(rc) and not cels.has(p)
				var desde: Vector2i = p
				var haz: bool = false
				if not andando and con_haz:
					for n in [1, 2]:
						var q: Vector2i = rc - d * n
						if region.has(q) and _filas_de(rc - d) != "#":
							desde = q
							haz = true
							break
				if not andando and not haz:
					continue
				if sujeta and desde != e["pos"]:
					continue                           # moverse de sitio es soltarla: lo hace `_andar_y_que_pase`
				_colocar_todas(rocas, cels)
				_poner_jugadora(desde)
				var v: Variant = _destino_empujon(b, d)
				if v == null:
					continue
				var nuevas: Array = cels.duplicate()
				nuevas[i] = v
				if v != FUERA and cels.has(v) and v != cels[i]:
					continue
				var pos: Vector2i = desde if haz else rc
				var empujada: Array = nuevas
				nuevas = _tras_vueltas(rocas, nuevas, pos)
				var nuevo: Dictionary = _estado(rocas, metas, nuevas, pos, pos, k, [i, d, desde, haz])
				if nuevas == cels and vistos.has(nuevo["clave"]):
					continue
				_apuntar_estado(estados, vistos, e, nuevo)
				if not haz:
					muestras.append([cels, i, d, desde, empujada, pos])
		if movibles.is_empty():
			_andar_y_que_pase(rocas, metas, estados, vistos, k, region)
		e["abierto"] = false
		k += 1
	if fuera_ventana > 0:
		print("      (%d estados con una pieza o la jugadora fuera de la ventana de la sala: no se expanden)" % fuera_ventana)
	print("      (búsqueda: %d estados, %d expandidos, %.0f s%s)" % [estados.size(), k, (Time.get_ticks_msec() - t0) / 1000.0, " · cortada por tiempo" if por_tiempo else ""])
	_colocar_todas(rocas, cels0)
	return {"estados": estados, "tope": k < estados.size(), "expandidos": k, "muestras": muestras}


## Estados desde los que ninguna secuencia llega a uno que cumpla `meta` (ni a uno sin expandir). `estricto`: los de fuera de la ventana no cuentan como buenos.
func _malos(g: Dictionary, meta: Callable, estricto: bool = false) -> Array:
	var estados: Array = g["estados"]
	var ant: Dictionary = {}
	var bueno: Dictionary = {}
	var cola: Array = []
	for i in range(estados.size()):
		for j in estados[i]["sig"]:
			if not ant.has(j):
				ant[j] = []
			ant[j].append(i)
		if (estados[i]["abierto"] and not (estricto and estados[i]["fuera"])) or bool(meta.call(estados[i])):
			bueno[i] = true
			cola.append(i)
	var k: int = 0
	while k < cola.size():
		for i in ant.get(cola[k], []):
			if not bueno.has(i):
				bueno[i] = true
				cola.append(i)
		k += 1
	var r: Array = []
	for i in range(estados.size()):
		if not bueno.has(i):
			r.append(i)
	return r


func _secuencia(g: Dictionary, i: int) -> Array:
	var r: Array = []
	while i > 0:
		r.push_front(i)
		i = g["estados"][i]["padre"]
	return r


func _nombre_dir(d: Vector2i) -> String:
	return {Vector2i(0, -1): "n", Vector2i(1, 0): "e", Vector2i(0, 1): "s", Vector2i(-1, 0): "o"}[d]


func _esperar_parada(b: BloqueEmpujable3D) -> void:
	var t0: float = reloj.t
	while reloj.t - t0 < 30.0 and (b.moviendo or b.hundido_en_lava or bool(b.get("_cayendo"))):
		await process_frame
	await avanzar_s(0.3)


## Todas quietas, también las que la vigilancia de las cuestas echa a rodar un momento después.
func _esperar_todas(rocas: Array) -> void:
	for _vez in range(4):
		for r in rocas:
			await _esperar_parada(r)
		await avanzar_s(0.5)


## Una muestra de los empujones del modelo, hechos en el motor con `empujar` y con todas las piezas vivas (sin la vuelta a los 3 s).
func _comprobar_muestra(nivel: String, prefijo: String, rocas: Array, g: Dictionary) -> void:
	var muestras: Array = g["muestras"]
	if muestras.is_empty():
		return
	var cels0: Array = g["estados"][0]["cels"]
	var paso: int = maxi(muestras.size() / 12, 1)
	var hechos: int = 0
	var mal: Array = []
	for k in range(0, muestras.size(), paso):
		var m: Array = muestras[k]
		var b: BloqueEmpujable3D = rocas[m[1]]
		var tras: Array = _tras_vueltas(rocas, m[4], m[5], false)      # lo parado en una rampa habrá bajado
		_colocar_todas(rocas, m[0])
		_poner_jugadora(m[3])
		var antes: String = "puede_moverse=%s" % str(b.puede_moverse(m[2]))
		for r in rocas:
			(r as BloqueEmpujable3D)._t_vigilar = 1.0e9
			(r as BloqueEmpujable3D).set_process(true)
		var salida: Vector2i = b.celda
		var hizo: bool = b.empujar(m[2])
		# ella la sigue, pero no antes de que la roca deje su casilla: puesta dentro, el choque la saca y la empuja de más
		var t0: float = reloj.t
		while hizo and b.moviendo and b.celda == salida and reloj.t - t0 < 5.0:
			await process_frame
		_poner_jugadora(m[5])
		await _esperar_todas(rocas)
		for r in rocas:
			(r as BloqueEmpujable3D).set_process(false)
			(r as BloqueEmpujable3D)._t_vigilar = 0.0
		var real: Array = rocas.map(func(r: BloqueEmpujable3D) -> Vector2i: return FUERA if r.en_sima else r.celda)
		var esperado: Array = tras.duplicate()
		for x in range(rocas.size()):
			if esperado[x] == FUERA and (rocas[x] as BloqueEmpujable3D).material == "hielo":
				esperado[x] = (rocas[x] as BloqueEmpujable3D).origen
		if real != esperado:
			mal.append("%s en %s hacia %s: motor %s, modelo %s (%s, empujar=%s)" % [b.name, str(m[0][m[1]]), _nombre_dir(m[2]), str(real), str(esperado), antes, str(hizo)])
		hechos += 1
		for r in rocas:
			var rb: BloqueEmpujable3D = r
			if rb.en_sima:
				Terreno3D.plataformas_tierra.erase(rb.celda)
				BloqueEmpujable3D.rellenos.erase(rb.celda)
				rb.en_sima = false
				rb.collision_layer = Lanzador3D.CAPA_REACTIVO
				rb.add_to_group("peso")
				rb.add_to_group("empujable")
	_colocar_todas(rocas, cels0)
	if mal.is_empty():
		_ok("3 %s grupo %s: %d empujones de muestra hechos en el motor coinciden con el modelo" % [nivel, prefijo, hechos], true)
	else:
		_aviso("3 %s grupo %s: EL MODELO NO COINCIDE con el motor en %d de %d empujones de muestra (lo que diga de esta sala no es firme)" % [nivel, prefijo, mal.size(), hechos], str(mal))


func _medir_teclas() -> void:
	if not _teclas_medidas:
		_w = await _empuje(KEY_W)
		_d = await _empuje(KEY_D)
		_teclas_medidas = true


## Empuja ANDANDO (teclas), como la jugadora. true si la pieza arranca.
func _empujar_andando(b: BloqueEmpujable3D, d: Vector2i) -> bool:
	var v := Vector2(d.x, d.y)
	var a: float = v.dot(_w.normalized())
	var l: float = v.dot(_d.normalized())
	var teclas: Array = []
	if a > 0.4:
		teclas.append(KEY_W)
	elif a < -0.4:
		teclas.append(KEY_S)
	if l > 0.4:
		teclas.append(KEY_D)
	elif l < -0.4:
		teclas.append(KEY_A)
	var antes: int = b.empujones
	for t in teclas:
		_tecla(t, true)
	var t0: float = reloj.t
	while reloj.t - t0 < 3.0 and b.empujones == antes:
		await process_frame
	for t in teclas:
		_tecla(t, false)
	return b.empujones > antes


func _reproducir(rocas: Array, origenes: Array, g: Dictionary, i: int) -> Dictionary:
	await _medir_teclas()
	_colocar_todas(rocas, origenes)
	for r in rocas:
		(r as BloqueEmpujable3D).set_process(true)
		(r as BloqueEmpujable3D)._t_perdido = 0.0
		if _romper_que == "empujon":
			(r as BloqueEmpujable3D)._t_vigilar = 1.0e9      # la rotura: tampoco el motor la devuelve
	var andando: int = 0
	var empujones_n: int = 0
	var separa: String = ""
	var pasos: Array = []
	var sec: Array = _secuencia(g, i)
	var donde := func() -> Array: return rocas.map(func(r: BloqueEmpujable3D) -> Vector2i: return FUERA if r.en_sima else r.celda)
	for j in sec:
		var paso: Array = g["estados"][j]["paso"]
		var b: BloqueEmpujable3D = rocas[paso[0]]
		var rc: Vector2i = b.celda
		if paso[1] == Vector2i.ZERO:
			pasos.append("ella se va a %s (%s en %s)" % [str(paso[2]), b.name, str(rc)])
			_poner_jugadora(paso[2])
			await avanzar_s(4.5)
		else:
			empujones_n += 1
			pasos.append("%s %s desde %s (ella en %s)" % [b.name, _nombre_dir(paso[1]), str(rc), str(paso[2])])
			_poner_jugadora(paso[2])
			await avanzar(3)
			if await _empujar_andando(b, paso[1]):
				andando += 1
			else:
				_poner_jugadora(paso[2])
				b.empujar(paso[1])
		await _esperar_todas(rocas)
		if donde.call() != g["estados"][j]["cels"]:
			await avanzar_s(4.0)                       # la vuelta a los 3 s
		if separa == "":
			var ahora: Array = donde.call()
			if ahora != g["estados"][j]["cels"]:
				separa = " · se separan en el paso %d: motor %s y el modelo %s" % [pasos.size(), str(ahora), str(g["estados"][j]["cels"])]
	# mientras se espera, ella se queda donde el modelo la tiene; si hay una roca abajo, sin alejarse de ella (alejarse la devolvería)
	var fin: Dictionary = g["estados"][i]
	var sitio: Vector2i = fin["pos"]
	if (fin["sujetas"] as Array).is_empty():
		var abajo: Array = []
		for x in range(rocas.size()):
			var c: Vector2i = fin["cels"][x]
			if c != FUERA and c != origenes[x] and Cuestas.caidas and Cuestas.y_centro(c) <= Cuestas.y_centro(origenes[x]) - ChoquesSS.H_CAIDA:
				abajo.append(c)
		if not abajo.is_empty():
			var lejos := func(q: Vector2i) -> float: return abajo.reduce(func(a: float, c: Vector2i) -> float: return maxf(a, Vector2(q - c).length()), 0.0)
			for q in _region_de(rocas.map(func(r: BloqueEmpujable3D) -> BloqueEmpujable3D: return r), [], donde.call(), sitio):
				if lejos.call(q) < lejos.call(sitio) and not fin["cels"].has(q):
					sitio = q
	_poner_jugadora(sitio)
	await avanzar_s(15.0)
	var reales: Array = donde.call()
	for r in rocas:
		(r as BloqueEmpujable3D).set_process(false)
		(r as BloqueEmpujable3D)._t_vigilar = 0.0
	var bien: bool = reales == g["estados"][i]["cels"]
	return {"bien": bien, "texto": "secuencia [%s] · %d de %d empujones hechos andando · a los 15 s: %s (modelo %s)" % [" → ".join(pasos), andando, empujones_n, str(reales), str(g["estados"][i]["cels"])] + separa}


## ¿Se cumple la meta por otra vía desde ese estado? "" si no.
func _otra_via(rocas: Array, origenes: Array, g: Dictionary, i: int, m: Dictionary, con_haz: bool, mi: int, metas_id: String) -> String:
	var e: Dictionary = (g["estados"][i] as Dictionary).duplicate()
	e["region"] = _region_de(rocas, [], e["cels"], e["pos"])
	if OTRAS_VIAS.has(metas_id):
		return String(OTRAS_VIAS[metas_id])
	if con_haz:
		var h: Dictionary = _explorar(rocas, _metas_de(String(rocas[0].name).get_slice("_", 0)), e["cels"], e["pos"], true)
		for x in h["estados"]:
			if x["metas"].has(mi):
				return "empujando con el haz de tierra (modelo: a 1 o 2 casillas en línea; el haz NO se ha lanzado en el motor)"
	if m.get("tipo", "") == "placa" and _tierra:
		_colocar_todas(rocas, e["cels"])
		var placa: Pulsador3D = m["nodo"]
		for q in e["region"]:
			if Vector2(q - placa.celda).length() > 3.0 or q == placa.celda or e["cels"].has(q):
				continue
			var antes: Array = [Repertoire.active_elements(), Repertoire.active_sigils()]
			Repertoire.unlock_element("tierra")
			await lanzar_a_celda("tierra", ["flecha"], placa.celda, q)
			Repertoire.set_active(antes[0], antes[1])
			var t0: float = reloj.t
			var mejor: int = 0
			while reloj.t - t0 < 3.0:
				await process_frame
				mejor = maxi(mejor, placa.peso_en_casilla())
			if mejor >= int(m["n"]):
				return "una piedra de tierra en la placa (lanzada en el motor desde %s: peso %d)" % [str(q), mejor]
			break
	var por_flag: String = await _via_flag(rocas, e, m)
	if por_flag != "":
		return por_flag
	return await _via_barril(rocas, e, m)


## Otra regla pone el mismo flag que esta placa: se intenta accionar en el motor desde donde ella puede estar.
func _via_flag(rocas: Array, e: Dictionary, m: Dictionary) -> String:
	if m.get("tipo", "") != "placa":
		return ""
	var flags: Array = []
	for r in _lineas_reglas():
		if (r["cuando"] as String).begins_with(String(m["id"]) + "."):
			var l: String = r["linea"]
			if l.contains("hace=flag.poner("):
				flags.append(l.get_slice("hace=flag.poner(", 1).get_slice(")", 0))
	for f in flags:
		for r in _lineas_reglas():
			var cuando: String = r["cuando"]
			if cuando.begins_with(String(m["id"]) + ".") or not (r["linea"] as String).contains("hace=flag.poner(%s)" % f):
				continue
			var p: Puzle3D.Pieza = _pz().pieza(cuando.get_slice(".", 0))
			if p == null:
				continue
			_colocar_todas(rocas, e["cels"])
			var cerca: Array = (e["region"] as Dictionary).keys()
			cerca.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - p.celda).length() < Vector2(b - p.celda).length())
			for q in cerca.slice(0, 4):
				if q == p.celda or e["cels"].has(q):
					continue
				_poner_jugadora(q)
				await avanzar(3)
				await lanzar_a_celda("fuego", ["flecha"], p.celda, q)
				await avanzar_s(4.0)
				if Flags.i().tiene(f):
					return "«%s» pone el mismo flag «%s» (flecha de fuego en el motor desde %s)" % [p.id, f, str(q)]
			print("      «%s» pone el mismo flag «%s», pero una flecha de fuego desde la sala no lo acciona (no se ha mirado si se llega de otra forma)" % [p.id, f])
	return ""


## Un barril de la sala como peso: se le hace rodar con el golpe de cuerpo (en el motor) y se mira dónde para.
func _via_barril(rocas: Array, e: Dictionary, m: Dictionary) -> String:
	if m.get("tipo", "") != "placa" or int(m["n"]) > 1:
		return ""
	var prefijo: String = String(rocas[0].name).get_slice("_", 0)
	for par in _apartados:
		var b: Barril3D = par[0]
		if not is_instance_valid(b) or String(b.name).get_slice("_", 0) != prefijo:
			continue
		_colocar_todas(rocas, e["cels"])
		var placa: Pulsador3D = m["nodo"]
		b.add_to_group("barriles_polvora")
		b.set_process(true)
		var cola: Array = [[par[1], []]]
		var vistos: Dictionary = {par[1]: true}
		var tiradas: int = 0
		var k: int = 0
		while k < cola.size() and tiradas < 60:
			var c: Vector2i = cola[k][0]
			var camino: Array = cola[k][1]
			k += 1
			for d in DIRS_C:
				var q: Vector2i = c - d
				if not (e["region"] as Dictionary).has(q) or e["cels"].has(q):
					continue
				_poner_barril(b, c)
				_poner_jugadora(q)
				await avanzar(2)
				if int(GolpeCuerpo.impactar(jugador, Vector3(d.x, 0.0, d.y)).get("barriles", 0)) == 0:
					continue
				tiradas += 1
				var t0: float = reloj.t
				await avanzar_s(0.5)
				while reloj.t - t0 < 7.0 and Rodar.de(b) != null and bool(Rodar.de(b).get("rodando")):
					await process_frame
				await avanzar_s(0.3)
				if b.explotado:
					continue
				var paso: Array = camino + ["golpe hacia %s desde %s → %s" % [_nombre_dir(d), str(q), str(b.celda)]]
				if placa.peso_en_casilla() >= int(m["n"]):
					return "el barril «%s» hecho rodar a golpes en el motor hasta la placa: %s" % [b.name, ", ".join(paso)]
				if not vistos.has(b.celda):
					vistos[b.celda] = true
					cola.append([b.celda, paso])
		print("      barril «%s»: %d golpes probados en el motor, no queda sobre la placa" % [b.name, tiradas])
		Terreno3D.liberar_celda(b.celda)
		b.celda = FUERA
		b.position = Vector3(-500.0, -50.0, -520.0)
		b.set_process(false)
	return ""


func _poner_barril(b: Barril3D, c: Vector2i) -> void:
	if b.celda != FUERA:
		Terreno3D.liberar_celda(b.celda)
	b.celda = c
	b.global_position = Terreno3D.centro_de(c, Cuestas.y_centro(c))
	b._sin_celda = false
	Terreno3D.bloquear_celda(c)


func _informar_malo(nivel: String, prefijo: String, meta: String, rocas: Array, origenes: Array, g: Dictionary, i: int, cuantos: int, clase: String, abre: Dictionary,
		m: Dictionary = {}, con_haz: bool = false, mi: int = 0) -> void:
	_abre = abre
	var rep: Dictionary = await _reproducir(rocas, origenes, g, i)
	# ¿de verdad llega (o no) andando a una salida con las piezas ahí? La búsqueda solo mira la sala; esto se anda en el motor
	var salidas: Dictionary = _casillas_salida()
	var p0: Vector3 = jugador.position
	var andadas: Dictionary = _andar_fino(_abre)
	if _nodo_del_puesto() != null or not _nodos_de_enlaces().is_empty():
		_fase = "enlaces"
		andadas = await _con_enlaces(andadas, _abre)
		_fase = "sin_salida"
	jugador.position = p0
	var sale: bool = salidas.keys().any(func(c: Vector2i) -> bool: return andadas.has(c))
	var antes: String = clase
	clase = "SOLO SALIENDO" if sale else "ENCIERRO"
	if antes != clase:
		rep["texto"] += " · el modelo decía %s; andando en el motor es %s" % [antes, clase]
	var nombre: String = "3 %s grupo %s: «%s»: %s, %d estados" % [nivel, prefijo, meta, clase, cuantos]
	if not rep["bien"]:
		_aviso(nombre + " — el motor NO lo reproduce: el modelo no coincide", rep["texto"])
		return
	var otra: String = await _otra_via(rocas, origenes, g, i, m, con_haz, mi, "%s:%s" % [nivel, meta]) if not m.is_empty() else ""
	_colocar_todas(rocas, origenes)
	if otra != "":
		_aviso("3 %s grupo %s: «%s»: OTRA VÍA (sin ella sería %s), %d estados: %s" % [nivel, prefijo, meta, clase, cuantos, otra], rep["texto"])
	else:
		_ok(nombre, false, rep["texto"])


# ---------------------------------------------------------------------------------------------------------------------
#  3 bis · Otra vía de los ascensores: el muro de tierra sujeta la roca grande al pie de la rampa (solución B de `cr_montacargas`)
# ---------------------------------------------------------------------------------------------------------------------

## Las casillas de la vía, sacadas de los nodos: la roca grande y su origen O, el plato P, la plataforma C, la casilla B desde la que se empuja, el pie de rampa R y los bordes W
## desde los que se pone el muro. {} si esta sala no tiene esa forma.
func _casillas_muro(rocas: Array, m: Dictionary) -> Dictionary:
	var gi: int = -1
	for x in range(rocas.size()):
		if (rocas[x] as BloqueEmpujable3D).peso_valor >= int(m["n"]):
			gi = x
			break
	if gi < 0 or not Cuestas.activo:
		return {}
	var o: Vector2i = (rocas[gi] as BloqueEmpujable3D).origen
	var p: Vector2i = m["celdas"][0]
	var v: Vector2i = p - o
	var d := Vector2i(signi(v.x), 0) if absi(v.x) >= absi(v.y) else Vector2i(0, signi(v.y))
	var r: Vector2i = FUERA
	for k in range(1, absi(v.x) + absi(v.y)):
		if Cuestas.es_rampa(o + d * k):
			r = o + d * k
			break
	if r == FUERA:
		return {}
	var lado := Vector2i(d.y, -d.x)
	var linea: Dictionary = {}
	for k in range(0, absi(v.x) + absi(v.y) + 1):
		linea[o + d * k] = true
	return {"gi": gi, "o": o, "d": d, "p": p, "c": m["celda"], "b": o - d, "r": r, "w": [r + lado, r - lado], "linea": linea, "lado": lado}


## ¿Se puede empezar la vía desde este estado? Grande en su origen, plato libre (y por tanto plataforma abajo) y ella llega andando detrás de la roca, al borde del muro y a la plataforma.
func _listo_para_muro(rocas: Array, k: Dictionary, e: Dictionary) -> bool:
	var cels: Array = e["cels"]
	if cels[k["gi"]] != k["o"] or cels.has(k["p"]):
		return false
	var reg: Dictionary = _region_de(rocas, [], cels, e["pos"])
	return reg.has(k["b"]) and reg.has(k["c"]) and (_aristas.get(k["b"], {}) as Dictionary).has(k["o"]) and (k["w"] as Array).any(func(w: Vector2i) -> bool: return reg.has(w))


## Camino por `_aristas` de `desde` a `hasta` sin pisar `evita`. [] si no hay.
func _camino_libre(desde: Vector2i, hasta: Vector2i, evita: Dictionary) -> Array:
	var de: Dictionary = {desde: desde}
	var cola: Array = [desde]
	var i: int = 0
	while i < cola.size() and not de.has(hasta):
		for v in _aristas.get(cola[i], {}):
			if not de.has(v) and not evita.has(v):
				de[v] = cola[i]
				cola.append(v)
		i += 1
	if not de.has(hasta):
		return []
	var r: Array = []
	var c: Vector2i = hasta
	while c != desde:
		r.push_front(c)
		c = de[c]
	return r


## Corre por esas casillas con las teclas (como `_corre` de `prueba_cuestas_ruinas.gd`). true si acaba en la última.
func _corre_por(camino: Array, max_s: float = 20.0) -> bool:
	if camino.is_empty():
		return true
	_tecla(KEY_SHIFT, true)
	var t0: float = reloj.t
	for i in range(camino.size()):
		var meta: Vector2i = camino[i]
		while reloj.t - t0 < max_s:
			var a: Vector3 = Terreno3D.centro_de(meta) - jugador.position
			a.y = 0.0
			if a.length() < 0.4 or (i < camino.size() - 1 and celda_jugador() == meta and a.length() < 0.9):
				break
			_tecla(KEY_W, a.z < -0.15)
			_tecla(KEY_S, a.z > 0.15)
			_tecla(KEY_D, a.x > 0.15)
			_tecla(KEY_A, a.x < -0.15)
			await process_frame
	for t in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(t, false)
	await avanzar(2)
	return celda_jugador() == camino.back()


## La vía, hecha en el motor desde el estado `e` (piezas donde están, ella donde está). Devuelve {bien, texto}.
func _hacer_muro(rocas: Array, k: Dictionary, m: Dictionary, e: Dictionary) -> Dictionary:
	var a: PlataformaContrapeso3D = m["nodo"]
	var grande: BloqueEmpujable3D = rocas[k["gi"]]
	var d: Vector2i = k["d"]
	_colocar_todas(rocas, e["cels"])
	for r in rocas:
		(r as BloqueEmpujable3D)._t_perdido = 0.0
		(r as BloqueEmpujable3D).set_process(true)
	_poner_jugadora(e["pos"])
	await avanzar(5)
	var texto: String = "ella en %s, piezas en %s" % [str(e["pos"]), str(e["cels"])]
	var piedras: Dictionary = {}
	for c in e["cels"]:
		piedras[c] = true
	var w: Vector2i = FUERA
	var camino: Array = []
	for cand in k["w"]:
		camino = _camino_libre(e["pos"], cand, piedras)
		if not camino.is_empty() or e["pos"] == cand:
			w = cand
			break
	var ok: bool = w != FUERA and await _corre_por(camino)
	texto += " → andando al borde %s: %s" % [str(w), "sí" if ok else "NO (queda en %s)" % str(celda_jugador())]
	if ok:
		var hacia: Vector3 = (Terreno3D.centro_de(k["p"], 0.0) - Terreno3D.centro_de(w, 0.0)).normalized()
		jugador.call("mirar_hacia", hacia)
		var puesto: bool = false
		var antes: Array = [Repertoire.active_elements(), Repertoire.active_sigils()]
		Repertoire.unlock_element("tierra")            # la vía es volver con el sello de tierra, que la ruta aún no le ha dado
		if _romper_que != "muro":
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element("tierra")
			lanzador.place_sigil("linea_z")
			lanzador.cooldown_left[0] = 0.0
			lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(k["p"], Terreno3D.y_pies(k["p"])), hacia)
		await avanzar_s(0.5)
		puesto = bool(lanzador.call("hay_tierra_en", k["p"]))
		Repertoire.set_active(antes[0], antes[1])
		texto += " → muro en el plato %s: %s" % [str(k["p"]), "sí" if puesto else "no"]
		piedras[k["p"]] = true
		ok = await _corre_por(_camino_libre(celda_jugador(), k["b"], piedras))
		texto += " → detrás de la roca %s: %s" % [str(k["b"]), "sí" if ok else "NO (queda en %s)" % str(celda_jugador())]
	if ok:
		# empuja andando hasta que la roca entra en la rampa; desde ahí baja sola
		var v := Vector2(d.x, d.y)
		var teclas: Array = []
		if v.dot(_w.normalized()) > 0.4:
			teclas.append(KEY_W)
		elif v.dot(_w.normalized()) < -0.4:
			teclas.append(KEY_S)
		if v.dot(_d.normalized()) > 0.4:
			teclas.append(KEY_D)
		elif v.dot(_d.normalized()) < -0.4:
			teclas.append(KEY_A)
		for t in teclas:
			_tecla(t, true)
		var t0: float = reloj.t
		var tope: int = (k["r"] - k["o"]).x * d.x + (k["r"] - k["o"]).y * d.y
		while (grande.celda - k["o"]).x * d.x + (grande.celda - k["o"]).y * d.y < tope and reloj.t - t0 < 20.0:
			await process_frame
		for t in teclas:
			_tecla(t, false)
		texto += " → empujada, la grande en %s" % str(grande.celda)
		# a la plataforma sin cruzar la línea de la roca; primero por el lado contrario al del muro
		var evita: Dictionary = (k["linea"] as Dictionary).duplicate()
		for c in e["cels"]:
			if c != k["o"]:
				evita[c] = true
		evita[grande.celda] = true
		var otro: Dictionary = evita.duplicate()
		for c in k["linea"]:
			otro[c + k["lado"]] = true
		var ida: Array = _camino_libre(celda_jugador(), k["c"], otro)
		if ida.is_empty():
			ida = _camino_libre(celda_jugador(), k["c"], evita)
		var montada: bool = await _corre_por(ida)
		texto += " → a la plataforma %s: %s" % [str(k["c"]), "sí" if montada else "NO (queda en %s)" % str(celda_jugador())]
		t0 = reloj.t
		while reloj.t - t0 < 40.0 and not (celda_jugador() == k["c"] and a.en_lo_alto):
			await process_frame
		ok = celda_jugador() == k["c"] and a.en_lo_alto
		texto += " → a los %.1f s: en lo alto %s, ella en %s, grande en %s" % [reloj.t - t0, str(a.en_lo_alto), str(celda_jugador()), str(grande.celda)]
	await avanzar_s(8.0)                      # que se deshaga lo que quede del muro
	for r in rocas:
		(r as BloqueEmpujable3D).set_process(false)
	return {"bien": ok, "texto": texto}


## Reparte los estados malos de un ascensor: los que desde ellos (0 o más pasos del grafo) se llega a uno en el que vale la vía del muro, comprobada en el motor, dejan de ser malos.
## Devuelve los que siguen siendo FALLO.
func _via_muro(nivel: String, prefijo: String, rocas: Array, origenes: Array, g: Dictionary, malos: Array, m: Dictionary) -> Array:
	var k: Dictionary = _casillas_muro(rocas, m)
	if k.is_empty():
		return malos
	_reparto(rocas, k, g, malos)
	var es_malo: Dictionary = {}
	for i in malos:
		es_malo[i] = true
	# lo que sigue a un estado malo es malo: basta mirar entre ellos
	var ant: Dictionary = {}
	var listos: Array = []
	for i in malos:
		for j in g["estados"][i]["sig"]:
			if es_malo.has(j):
				if not ant.has(j):
					ant[j] = []
				ant[j].append(i)
		if _listo_para_muro(rocas, k, g["estados"][i]):
			listos.append(i)
	var cubierto: Dictionary = {}
	for i in listos:
		cubierto[i] = true
	var cola: Array = listos.duplicate()
	var x: int = 0
	while x < cola.size():
		for i in ant.get(cola[x], []):
			if not cubierto.has(i):
				cubierto[i] = true
				cola.append(i)
		x += 1
	print("      muro: grande en %s, plato %s, plataforma %s, detrás %s, pie de rampa %s, bordes %s · %d de %d malos ya valen, %d llegan a uno que vale" % [str(k["o"]), str(k["p"]), str(k["c"]), str(k["b"]), str(k["r"]),
		str(k["w"]), listos.size(), malos.size(), cubierto.size()])
	if listos.is_empty():
		return malos
	await _medir_teclas()
	var rep: Dictionary = await _reproducir(rocas, origenes, g, listos[0])
	if not rep["bien"]:
		_aviso("3 %s grupo %s: el ejemplo de la vía del muro no se reproduce en el motor: no se descuenta nada" % [nivel, prefijo], rep["texto"])
		return malos
	var hecho: Dictionary = await _hacer_muro(rocas, k, m, g["estados"][listos[0]])
	_colocar_todas(rocas, origenes)
	if not hecho["bien"]:
		print("      muro: en el motor NO sube (%s)" % hecho["texto"])
		return malos
	# otra clase de estado malo (alguna pieza parada en una rampa): se hace también en el motor
	var en_rampa := func(i: int) -> bool: return (g["estados"][i]["cels"] as Array).any(func(c: Vector2i) -> bool: return c != k["o"] and Cuestas.es_rampa(c))
	var de_rampa: Array = listos.filter(en_rampa)
	if not de_rampa.is_empty() and not en_rampa.call(listos[0]):
		var rep2: Dictionary = await _reproducir(rocas, origenes, g, de_rampa[0])
		var h2: Dictionary = {"bien": false, "texto": ""}
		if rep2["bien"]:
			h2 = await _hacer_muro(rocas, k, m, g["estados"][de_rampa[0]])
			_colocar_todas(rocas, origenes)
		print("      muro, ejemplo con una pieza en la rampa: %s (%s · después: %s)" % ["sube" if h2["bien"] else "NO sube", rep2["texto"], h2["texto"]])
		if not h2["bien"]:
			return malos
	_aviso("3 %s grupo %s: «%s»: OTRA VÍA (el muro de tierra sujeta la grande), %d de %d estados malos: hecha en el motor desde el ejemplo mínimo; los demás llegan a ella en el grafo (no uno a uno en el motor)" % [
		nivel, prefijo, m["id"], cubierto.size(), malos.size()], rep["texto"] + " · después: " + hecho["texto"])
	var quedan: Array = malos.filter(func(i: int) -> bool: return not cubierto.has(i))
	if not quedan.is_empty():
		print("      reparto de los que siguen sin vía:")
		_reparto(rocas, k, g, quedan)
	return quedan


## Dónde está cada pieza que no es la grande en los estados malos: dentro o fuera de la sala (la `; zona` del mapa que contiene la plataforma).
func _reparto(rocas: Array, k: Dictionary, g: Dictionary, malos: Array) -> void:
	var sala := Rect2i()
	var re := RegEx.create_from_string("; zona (\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	for l in _m["lineas"]:
		var r: RegExMatch = re.search(String(l))
		if r == null:
			continue
		var z := Rect2i(r.get_string(1).to_int(), r.get_string(2).to_int(), 0, 0)
		z.end = Vector2i(r.get_string(3).to_int() + 1, r.get_string(4).to_int() + 1)
		if z.has_point(k["c"]) and (not sala.has_area() or z.get_area() < sala.get_area()):
			sala = z
	for x in range(rocas.size()):
		var dentro: Dictionary = {}
		var fuera: Dictionary = {}
		var n_fuera: int = 0
		for i in malos:
			var c: Vector2i = g["estados"][i]["cels"][x]
			if sala.has_point(c):
				dentro[c] = int(dentro.get(c, 0)) + 1
			else:
				fuera[c] = int(fuera.get(c, 0)) + 1
				n_fuera += 1
		print("      reparto de %d malos, «%s» (sala %s..%s): FUERA de la sala %d en %s · dentro %d en %s" % [malos.size(), (rocas[x] as Node).name, str(sala.position), str(sala.end - Vector2i.ONE),
			n_fuera, str(fuera), malos.size() - n_fuera, str(dentro)])


func _placas_mal_ocupadas(nivel: String, prefijo: String, m: Dictionary, rocas: Array, g: Dictionary, malos: Array) -> void:
	if m["tipo"] == "via":
		return
	for r in rocas:
		var b: BloqueEmpujable3D = r
		if b.peso_valor >= int(m["n"]):
			continue
		var i: int = rocas.find(r)
		for c in m["celdas"]:
			if c == b.origen:
				print("      4 %s: «%s» empieza ya sobre %s (pesa %d de %d): es la colocación de partida" % [nivel, b.name, str(c), b.peso_valor, int(m["n"])])
				continue
			var veces: int = 0
			var n_malos: int = 0
			for k in range(g["estados"].size()):
				var e: Dictionary = g["estados"][k]
				var solo_ella: bool = range(rocas.size()).all(func(x: int) -> bool: return x == i or e["cels"][x] == (rocas[x] as BloqueEmpujable3D).origen)
				if e["cels"][i] == c and e["metas"].is_empty() and solo_ella:
					veces += 1
					n_malos += 1 if malos.has(k) else 0
			var texto: String = "4 %s grupo %s: PLACA MAL OCUPADA «%s» (peso %d) con «%s» (pesa %d) en %s" % [nivel, prefijo, m["id"], m["n"], b.name, b.peso_valor, str(c)]
			if veces == 0:
				print("      %s: empujando no se llega a dejarla ahí" % texto)
			else:
				if n_malos == 0 and g["tope"]:
					_aviso("%s: SIN VEREDICTO (la búsqueda no se acaba; %d estados con ella encima)" % [texto, veces])
					continue
				_ok(texto + ": se puede sacar o completar", n_malos == 0, "%d estados con ella encima, %d sin salida (ver apartado 3)" % [veces, n_malos])      # contados con las demás piezas en su sitio


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Cargar dentro
# ---------------------------------------------------------------------------------------------------------------------

const QUITABLES: Array = ["seto", "muro", "jarron", "barril"]


func _cargar_dentro(nivel: String) -> void:
	# a) dónde se puede estar con todo resuelto
	if not await _montar(nivel):
		return
	_despejar(true)
	var cierres: Dictionary = _cierres([])
	var abre: Dictionary = _casillas_que_abre_un_puzle()
	for c in abre:
		Terreno3D.liberar_celda(c)
	_pedir_formas()
	await avanzar(260)
	_puntos = []
	_pisadas_todas = {}
	_run_etiqueta = "sin salida"
	var pisadas: Dictionary = _andar_fino(abre)
	for s in _semillas_base():
		if not pisadas.has(s):
			colocar_jugador(s)
			pisadas.merge(_andar_fino(abre))
	colocar_jugador(_celda_inicio)
	_fase = "enlaces"
	pisadas = await _con_enlaces(pisadas, abre)
	_fase = "sin_salida"
	var u: Array = pisadas.keys()
	var grafo_abierto: Dictionary = _grafo(abre, u)
	# b) recién cargado: lo que se guarda en flags (rejas con bierto=, puentes con 	endido_si=, raíces con lag=) sigue abierto; lo demás solo se abre si ella lo quita
	#     desde dentro con lo que tiene (seto, muro, jarrón, barril)
	_flags_dados = _flags_que_guardan()
	print("      5: se dan por guardados %s" % str(_flags_dados))
	var montado: bool = await _montar(nivel)
	if not montado:
		_flags_dados = []
		return
	_despejar(false)
	var quita: Dictionary = {}
	for c in cierres:
		var vale: bool = true
		for id in cierres[c]:
			vale = vale and _pz().pieza(id) != null and QUITABLES.has(_pz().pieza(id).tipo)
		if vale:
			quita[c] = true
			Terreno3D.liberar_celda(c)
	_pedir_formas()
	await avanzar(260)
	_sumar_agua_tendida(quita)
	var g: Dictionary = _grafo(quita, u)
	var saltos: Array = []
	for nd in _nodos_de_enlaces():
		if nd.has_method("enlaces"):
			for e in nd.call("enlaces"):
				if bool(e["abierto"]):
					saltos.append([e["desde"], e["a"]])
	var puesto: Node = _nodo_del_puesto()
	if puesto != null and bool(puesto.get("_listo")):
		_puntos = []
		for x in _enlaces_del_puesto():
			saltos.append([Terreno3D.celda_de(x["cerca"]), Terreno3D.celda_de(x["a"])])
	var rev: Dictionary = {}
	for a in g:
		for b in g[a]:
			if not rev.has(b):
				rev[b] = []
			rev[b].append(a)
	for s in saltos:
		for d in DIRS_C + [Vector2i.ZERO]:
			if not rev.has(s[1]):
				rev[s[1]] = []
			if g.has((s[0] as Vector2i) + d):
				rev[s[1]].append((s[0] as Vector2i) + d)
	var bueno: Dictionary = {}
	var cola: Array = []
	for c in _casillas_salida():
		if g.has(c):
			bueno[c] = true
			cola.append(c)
	var k: int = 0
	while k < cola.size():
		for a in rev.get(cola[k], []):
			if not bueno.has(a):
				bueno[a] = true
				cola.append(a)
		k += 1
	if bueno.is_empty():
		_aviso("5 %s: recién montado no hay ninguna salida pisable (salidas apagadas): no se puede medir" % nivel)
		return
	var malas: Dictionary = {}
	for c in u:
		if not bueno.has(c) and g.has(c):
			malas[c] = true
	# c) zonas (las casillas unidas por una escalera o el ascensor del puesto son la misma)
	var unidas: Dictionary = {}
	for s in saltos:
		if not malas.has(s[1]):
			continue
		for d in DIRS_C + [Vector2i.ZERO]:
			var o: Vector2i = (s[0] as Vector2i) + d
			if malas.has(o):
				for par in [[o, s[1]], [s[1], o]]:
					if not unidas.has(par[0]):
						unidas[par[0]] = []
					unidas[par[0]].append(par[1])
	var zonas: Array = []
	var visto: Dictionary = {}
	for c in malas:
		if visto.has(c):
			continue
		var z: Array = [c]
		visto[c] = true
		var i: int = 0
		while i < z.size():
			for d in DIRS_C:
				var v: Vector2i = z[i] + d
				if malas.has(v) and not visto.has(v) and ((grafo_abierto.get(z[i], {}) as Dictionary).has(v) or (grafo_abierto.get(v, {}) as Dictionary).has(z[i])):
					visto[v] = true
					z.append(v)
			for v in unidas.get(z[i], []):
				if not visto.has(v):
					visto[v] = true
					z.append(v)
			i += 1
		zonas.append(z)
	# se entra por la casilla más HONDA de cada zona (la más lejana de una salida con todo abierto), no por la primera que salga
	var lejania: Dictionary = {}
	var rev_a: Dictionary = {}
	for a in grafo_abierto:
		for b in grafo_abierto[a]:
			if not rev_a.has(b):
				rev_a[b] = []
			rev_a[b].append(a)
	var desdes: Dictionary = {}
	for s in saltos:
		desdes[s[0]] = true
		if not rev_a.has(s[1]):
			rev_a[s[1]] = []
		rev_a[s[1]].append(s[0])
	var ola: Array = []
	for c in _casillas_salida():
		if grafo_abierto.has(c):
			lejania[c] = 0
			ola.append(c)
	var w: int = 0
	while w < ola.size():
		for a in rev_a.get(ola[w], []):
			if not lejania.has(a):
				lejania[a] = int(lejania[ola[w]]) + 1
				ola.append(a)
		w += 1
	for z in zonas:
		z.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return int(lejania.get(a, -1)) - (100000 if desdes.has(a) else 0) > int(lejania.get(b, -1)) - (100000 if desdes.has(b) else 0))
	print("      5: %d casillas donde se puede estar · %d sin salida recién montado, en %d zonas" % [u.size(), malas.size(), zonas.size()])
	if zonas.is_empty():
		_ok("5 %s: desde cualquier sitio, recién cargado, se llega andando a una salida" % nivel, true)
		return
	zonas.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	for z in zonas.slice(0, TOPE_ZONAS):
		await _zona(nivel, z, cierres, grafo_abierto, g)
	_flags_dados = []
	for z in zonas.slice(TOPE_ZONAS):
		_aviso("5 %s: zona sin reproducir (tope de %d zonas): %d casillas en %s" % [nivel, TOPE_ZONAS, z.size(), str(z.slice(0, 4))])


func _zona(nivel: String, z: Array, cierres: Dictionary, abierto: Dictionary, cerrado: Dictionary) -> void:
	var en_z: Dictionary = {}
	for c in z:
		en_z[c] = true
	var que: Dictionary = {}
	for c in z:
		for v in abierto.get(c, {}):
			if not (cerrado.get(c, {}) as Dictionary).has(v):
				for q in [v, c]:
					for id in cierres.get(q, []):
						que[id] = q
	var etiqueta: String = "5 %s: zona de %d casillas en %s (%s), cierra %s" % [nivel, z.size(), str(z[0]), str(z.slice(0, 4)), str(que.keys())]
	# se resuelve el PUZLE ENTERO de cada cierre (todas sus reglas, para que se guarden los flags que se guardarían jugando)
	var bloques: Dictionary = {}
	for id in que:
		bloques[String(id).get_slice("_", 0)] = true
	var disparos: Array = []
	for r in _lineas_reglas():
		var cuando: String = r["cuando"]
		var es_suya: bool = bloques.has(cuando.get_slice(".", 0).get_slice("_", 0))
		for id in que:
			es_suya = es_suya or (r["linea"] as String).contains("=%s." % id)
		if es_suya and not disparos.has(cuando):
			disparos.append(cuando)
	# reproducir: resolver, entrar, guardar y «Continuar»
	if not await _montar(nivel):
		return
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	_disparar_todo(disparos)
	# los lag= que la propia pieza pone al resolverse (un bancal regado, unas raíces quemadas): se dan por puestos
	var resueltas: Array = que.keys()
	for cuando in disparos:
		resueltas.append(String(cuando).get_slice(".", 0))
	for l in _lineas_pieza():
		if resueltas.has(l[1]):
			for k in range(5, l.size()):
				if l[k].begins_with("flag="):
					Flags.i().poner(l[k].substr(5), true)
	for id in que:
		var p: Puzle3D.Pieza = _pz().pieza(id)
		if p != null and p.nodo != null and is_instance_valid(p.nodo):
			for metodo in ["abrir", "tender", "quemar_raices"]:
				if p.nodo.has_method(metodo):
					p.nodo.call(metodo)
					break
	await avanzar_s(4.0)
	colocar_jugador(z[0])
	await avanzar(5)
	var donde: Vector2i = celda_jugador()
	var guardado: bool = Partida.autoguardar(self, "prueba_sin_salida")
	await _desmontar()
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()
	Partida.preparar_carga(Partida.RANURA_AUTO)
	if _romper_que == "flag":
		print("      ROTURA A PROPÓSITO: la partida se descarta y se monta sin los flags del puzle")
		Partida.continuar = false
		Partida.ranura_a_cargar = -1
		_antes_de_cargar(nivel)
	_fase = "recarga"
	await cargar(Niveles.escena_de(nivel), HorneadorNivel.existe_nivel(nivel))
	_fase = "sin_salida"
	Partida.AUTOGUARDADO_EN_HEADLESS = false
	if maqueta == null or jugador == null:
		return
	await _esperar_listo()
	if _romper_que == "flag":
		colocar_jugador(donde)
		await avanzar(5)
	var aparece: Vector2i = celda_jugador()
	if not jugador.puede_lanzar():
		var porque: Array = []
		for v in ["muerto", "nadando", "en_suelo", "_t_roll", "_t_beber", "_t_gesto", "_t_pegar", "bloqueado"]:
			porque.append("%s=%s" % [v, str(jugador.get(v))])
		porque.append("velo=%s" % str((jugador.get("mundo") as Node).get("_velo") != null))
		porque.append("aturdida=%s carga=%s guardia=%s" % [str(jugador.esta_aturdida()), str(jugador.lleva_carga()), str(jugador.guardia_alzada())])
		print("      tras «Continuar» no puede lanzar: %s" % ", ".join(porque))
	var sale: bool = await _sale_andando()
	if sale:
		_ok(etiqueta + ": tras guardar dentro y «Continuar» se sale andando", true, "lo que la abre queda guardado · guardó en %s, aparece en %s" % [str(donde), str(aparece)])
		return
	# ¿se acciona desde dentro?
	var intentos: Array = []
	# qué piezas de esos puzles le quedan a su lado (al alcance andando)
	var de_su_lado: Array = []
	var al_otro: Array = []
	for l in _lineas_pieza():
		if bloques.has(l[1].get_slice("_", 0)):
			var c := Vector2i(l[3].to_int(), l[4].to_int())
			(de_su_lado if _ultimas.has(c) or _junto(_ultimas, c) else al_otro).append(l[1])
	var probados: Dictionary = {}
	var desde_no: Dictionary = {}
	for l in _lineas_pieza():
		desde_no[Vector2i(l[3].to_int(), l[4].to_int())] = true
	for cuando in disparos:
		var p: Puzle3D.Pieza = _pz().pieza(String(cuando).get_slice(".", 0))
		if p == null or probados.has(p.id) or intentos.size() >= 6:
			continue
		probados[p.id] = true
		for elem in ["fuego", "agua"]:
			if elem == "agua" and not _sellos.has("agua"):
				continue
			if sale:
				break
			# desde las casillas de su lado (andando) más cercanas a la pieza, no solo desde donde aparece
			var sitios: Array = _ultimas.keys().filter(func(c: Vector2i) -> bool: return c != p.celda and not desde_no.has(c))
			sitios.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - p.celda).length() < Vector2(b - p.celda).length())
			for q in sitios.slice(0, 3):
				if sale or Vector2((q as Vector2i) - p.celda).length() > 7.0:
					break
				colocar_jugador(q)
				await avanzar(3)
				await lanzar_a_celda(elem, ["flecha"], p.celda, q)
				await avanzar_s(20.0)
				intentos.append("flecha de %s a %s en %s desde %s" % [elem, p.id, str(p.celda), str(q)])
				colocar_jugador(aparece)
				await avanzar(3)
				sale = await _sale_andando()
	if not sale:
		for id in que:
			for l in _lineas_pieza():
				if l[1] != id:
					continue
				for c in _celdas_que_abre(l):
					print("      tras «Continuar», «%s» en %s: mapa «%s» · bloqueada %s · agua %s · vacío %s" % [id, str(c), _filas_de(c), str(Terreno3D.bloqueada(c)), str(Terreno3D.es_agua(c)), str(Terreno3D.es_vacio(c))])
				for k in range(5, l.size()):
					if l[k].begins_with("tendido_si=flag."):
						print("      flag %s puesto tras «Continuar»: %s" % [l[k].substr(16), str(Flags.i().tiene(l[k].substr(16)))])
	_ok(etiqueta + ": tras «Continuar» se sale o se abre desde dentro", sale,
		"guardó %s en %s, aparece en %s · la abren %s · intentado desde dentro: %s · piezas de esos puzles a su lado %s · fuera de su alcance %s" % [str(guardado), str(donde), str(aparece), str(disparos), str(intentos), str(de_su_lado), str(al_otro)])


## Las casillas que el mapa da por agua y ahora se pisan (un puente ya tendido): _andar_fino se fía del mapa y las saltaría.
func _sumar_agua_tendida(abre: Dictionary) -> void:
	var f: PackedStringArray = _m["filas"]
	for y in range(f.size()):
		for x in range(f[y].length()):
			var c := Vector2i(x, y)
			if f[y][x] == "~" and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c) and not Terreno3D.bloqueada(c):
				abre[c] = true


func _lineas_reglas() -> Array:
	var r: Array = []
	for linea in _m["lineas"]:
		var l: String = String(linea).substr(1).strip_edges()
		if not l.begins_with("puzle "):
			continue
		for k in l.split(" ", false):
			if k.begins_with("cuando="):
				r.append({"cuando": k.substr(7), "linea": l})
	return r


func _flags_que_guardan() -> Array:
	var r: Array = []
	for l in _lineas_pieza():
		if not CIERRAN.has(l[2]):
			continue
		for k in range(5, l.size()):
			for clave in ["abierto=", "flag=", "tendido_si=flag."]:
				if l[k].begins_with(clave):
					r.append(l[k].substr(clave.length()))
	return r


func _disparar_todo(disparos: Array) -> void:
	for r in _pz().reglas():
		if disparos.has(String(r.get("cuando", ""))):
			_pz()._disparar(r)


func _sale_andando() -> bool:
	var quita: Dictionary = {}
	var cierres: Dictionary = _cierres([])
	for c in cierres:
		var vale: bool = true
		for id in cierres[c]:
			vale = vale and _pz().pieza(id) != null and QUITABLES.has(_pz().pieza(id).tipo)
		if vale:
			quita[c] = true
			Terreno3D.liberar_celda(c)
	_pedir_formas()
	await avanzar(260)
	_sumar_agua_tendida(quita)
	_puntos = []
	var p0: Vector3 = jugador.position
	var pisadas: Dictionary = _andar_fino(quita)
	_fase = "enlaces"
	pisadas = await _con_enlaces(pisadas, quita) if not _nodos_de_enlaces().is_empty() or _nodo_del_puesto() != null else pisadas
	_fase = "sin_salida"
	_ultimas = pisadas
	jugador.position = p0
	var salidas: Dictionary = _casillas_salida()
	for c in salidas:
		if pisadas.has(c):
			return true
	return false
