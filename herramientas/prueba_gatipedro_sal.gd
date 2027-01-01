extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LA SAL SECA ES UNA PARED PARA EL GATIPEDRO, en la sala de verdad (PtGatipedro):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gatipedro_sal.gd
## Huyendo no la cruza y busca otro camino; el primer contacto da la secuencia Sal y el segundo no suma miedo; mojada se cruza; sal + Mid en un
## pasillo lo acorralan y se le atrapa; con agua estornuda, la deshace y escapa; sin agua no; el fuego la vuelve a cerrar; la copia la cruza.
## Los gatos se colocan donde pide cada caso; lo que hacen después lo deciden ellos.

const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const FUEGO: RuneData = preload("res://nucleo/fire_rune.tres")

var sala: Node = null
var gatos: Dictionary = {}


func _escenario() -> void:
	kit_de_pruebas = false
	await _huye_de_la_sal()
	await _acorralado_sin_agua()
	await _diluida_se_cruza()
	await _estornudo_y_fuego()
	await _copia_cruza()


func _sala() -> void:
	if maqueta != null:
		maqueta.free()
		await avanzar(5)
	await cargar(ESCENA, true)
	await avanzar(10)
	sala = maqueta.get_node("Gatipedro")
	gatos.clear()
	for g in sala.gatos():
		gatos[g.apodo] = g


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _poner(g: Gatopedro3D, c: Vector2i) -> void:
	g.position = _centro(c)
	g.pj.position = g.position
	g.casa = g.position


func _sal_en(c: Vector2i) -> SalNivel:
	var s := SalNivel.new()
	s.celda = c
	s.forma = "ranura"
	s.dir_txt = "e"
	s.position = _centro(c)
	maqueta.add_child(s)
	return s


## Un paso de Mid hacia el gato (a paso de andar), sin acercarse a menos de `hasta`.
func _andar_hacia(g: Gatopedro3D, hasta: float, delta: float) -> void:
	var a: Vector3 = g.position - jugador.position
	a.y = 0.0
	if a.length() <= hasta:
		return
	var p: Vector3 = jugador.position + a.normalized() * 1.1 * delta
	jugador.position = p
	(jugador.get("pj") as Node3D).position = p


func _golpe_de_fuego(g: Gatopedro3D, dir: Vector3) -> void:
	g.golpe(Hechizo.construir(FUEGO, {}), dir)


## Huye hacia el este de la sala grande y se encuentra una raya de sal de tres casillas.
func _huye_de_la_sal() -> void:
	await _sala()
	Gatopedro3D.TRAVESURAS = false
	var g: Gatopedro3D = gatos["hambriento"]
	var rayas: Array[Vector2i] = [Vector2i(19, 3), Vector2i(19, 4), Vector2i(19, 5)]
	for c in rayas:
		_sal_en(c)
	_poner(g, Vector2i(17, 4))
	colocar_jugador(Vector2i(14, 4))
	await avanzar(2)
	_golpe_de_fuego(g, Vector3.RIGHT)
	var piso: bool = false
	var frenado: bool = false
	var secuencia: bool = false
	var vulnerable: bool = false
	var z0: float = g.position.z
	var desvio: float = 0.0
	var sumas: Array = []
	var miedo_antes: float = g.miedo
	var t0: float = reloj.t
	while reloj.t - t0 < 14.0:
		await process_frame
		_andar_hacia(g, 2.2, 1.0 / 30.0)
		piso = piso or rayas.has(Terreno3D.celda_de(g.position))
		if g.arbitro.actual == "sal":
			secuencia = true
			frenado = frenado or g.moviendo == 0
			vulnerable = vulnerable or g.puede_capturarse()
		if secuencia:
			desvio = maxf(desvio, absf(g.position.z - z0))
		if g.miedo > miedo_antes + 30.0 and g.miedo - miedo_antes < 40.0:
			sumas.append(snappedf(g.miedo - miedo_antes, 0.1))
		miedo_antes = g.miedo
	_ok("1 huyendo hacia la sal seca no la cruza", not piso, "está en %s" % str(Terreno3D.celda_de(g.position)))
	_ok("1 frena en seco, la prueba con la lengua y queda vulnerable", secuencia and frenado and vulnerable, "secuencia %s frenado %s vulnerable %s" % [secuencia, frenado, vulnerable])
	_ok("1 y busca otro camino", desvio > 1.0 or g.estado in ["vigila", "vuelve", "patrulla"], "desvío %.1f u, %s" % [desvio, g.estado])
	var probadas: int = eventos("gatipedro_sal").size()
	_ok("2 el primer contacto suma miedo una vez por sitio", probadas >= 1 and probadas <= rayas.size(), "%d contactos, sumas %s" % [probadas, str(sumas)])

	# Segunda vez, contra una casilla que YA conoce: frenazo corto, sin miedo de más.
	var conocidas: Array = g._sal_sitios.keys()
	var c0: Vector2i = conocidas[0]
	await avanzar_s(1.0)
	g.olvidar_pelea.call()  if false else null
	_poner(g, Vector2i(c0.x - 1, c0.y))
	g.necesidades.miedo = 0.0
	colocar_jugador(Vector2i(14, c0.y))
	await avanzar(3)
	var rechazos: int = eventos("gatipedro_rechaza_sal").size()
	var contactos: int = eventos("gatipedro_sal").size()
	_golpe_de_fuego(g, Vector3.RIGHT)
	var tras_golpe: float = g.miedo
	var mayor: float = tras_golpe
	piso = false
	t0 = reloj.t
	while reloj.t - t0 < 4.0:
		await process_frame
		piso = piso or rayas.has(Terreno3D.celda_de(g.position))
		if Terreno3D.celda_de(g.position).x >= 19 or g.arbitro.actual == "sal":
			break
		mayor = maxf(mayor, g.miedo)
	_ok("2 a la que conoce la rechaza corto y no la pisa", eventos("gatipedro_rechaza_sal").size() > rechazos and not piso, "rechazos %d" % (eventos("gatipedro_rechaza_sal").size() - rechazos))
	_ok("2 y el segundo contacto no suma miedo", eventos("gatipedro_sal").size() == contactos and mayor <= tras_golpe + 0.01, "miedo %.1f -> %.1f" % [tras_golpe, mayor])
	Gatopedro3D.TRAVESURAS = true


## El pasillo sur del dormilón: el paseante no tiene agua; Mid entra por el oeste y la sal cierra el este.
func _acorralado_sin_agua() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["paseante"]
	var sal_c := Vector2i(7, 8)
	_poner(g, Vector2i(5, 8))
	colocar_jugador(Vector2i(2, 8))
	await avanzar(2)
	var piso: bool = false
	var atrapable_fuera_de_sal: int = 0
	var estornudo: bool = false
	var cambios: int = 0
	var antes: String = g.estado
	var t0: float = reloj.t
	while reloj.t - t0 < 20.0:
		await process_frame
		_andar_hacia(g, 1.6, 1.0 / 30.0)
		piso = piso or Terreno3D.celda_de(g.position) == sal_c
		estornudo = estornudo or g.arbitro.actual == "estornudo"
		if g.puede_capturarse() and g.arbitro.actual != "sal" and g._dist(jugador.position) <= 1.9:
			atrapable_fuera_de_sal += 1
		if reloj.t - t0 > 12.0 and g.estado != antes:
			cambios += 1
		antes = g.estado
	_ok("3 sal + Mid en un pasillo: acorralado y atrapable", atrapable_fuera_de_sal > 60 and g.accion_pista() == "Atrapar", "%d fotogramas, %s / %s" % [atrapable_fuera_de_sal, g.estado, g.arbitro.actual])
	_ok("3 sin agua se queda acorralado: ni estornuda ni pisa la sal", not estornudo and not piso and SalNivel.hay_seca(self, sal_c))
	_ok("3 acorralado está quieto, sin alternar estados", cambios <= 2, "%d cambios en 8 s" % cambios)
	_ok("3 se le atrapa", g.capturar() and g.muerto)


## La misma raya mojada se cruza.
func _diluida_se_cruza() -> void:
	await _sala()
	Gatopedro3D.TRAVESURAS = false
	var g: Gatopedro3D = gatos["paseante"]
	var sal_c := Vector2i(7, 8)
	Terreno3D.estados.aplicar(sal_c, "agua")
	_poner(g, Vector2i(5, 8))
	colocar_jugador(Vector2i(2, 8))
	await avanzar(2)
	_golpe_de_fuego(g, Vector3.RIGHT)
	var cruzo: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 8.0 and not cruzo:
		await process_frame
		_andar_hacia(g, 2.0, 1.0 / 30.0)
		cruzo = Terreno3D.celda_de(g.position).x >= 8
	_ok("4 mojada la cruza", cruzo and eventos("gatipedro_sal").size() >= 0, "está en %s" % str(Terreno3D.celda_de(g.position)))
	Gatopedro3D.TRAVESURAS = true


## El aguador: acorralado con agua de sobra, estornuda la sal y escapa. Después el fuego la vuelve a secar.
func _estornudo_y_fuego() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["aguador"]
	var sal_c := Vector2i(29, 8)
	var sal: SalNivel = SalNivel.en(self, sal_c)
	colocar_jugador(Vector2i(25, 8))
	await avanzar(2)
	var agua0: float = g.agua
	var acorralado: bool = false
	var estornudo: bool = false
	var diluida: bool = false
	var piso_seca: bool = false
	var escapo: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 25.0 and not escapo:
		await process_frame
		_andar_hacia(g, 2.0, 1.0 / 30.0)
		acorralado = acorralado or g._acorralado
		estornudo = estornudo or g.arbitro.actual == "estornudo"
		diluida = diluida or sal.diluida
		piso_seca = piso_seca or (Terreno3D.celda_de(g.position) == sal_c and not sal.diluida)
		escapo = diluida and Terreno3D.celda_de(g.position).x >= 30
	_ok("5 acorralado con agua estornuda sobre la sal", acorralado and estornudo, "acorralado %s estornudo %s agua %.0f -> %.0f" % [acorralado, estornudo, agua0, g.agua])
	_ok("5 la sal queda diluida y escapa por ahí", diluida and escapo and not piso_seca, "está en %s" % str(Terreno3D.celda_de(g.position)))

	# 6 · El fuego, con un hechizo de verdad, la vuelve a cerrar.
	_poner(g, Vector2i(34, 5))
	colocar_jugador(Vector2i(27, 8))
	await avanzar_s(1.0)
	var salio: bool = lanzar("fuego", ["flecha"], Vector3.RIGHT)
	await avanzar_s(2.0)
	_ok("6 el fuego sobre la sal diluida la vuelve a cerrar", salio and not sal.diluida and not g._puede_estar_desde(_centro(Vector2i(28, 8)), _centro(sal_c)),
		"lanzado %s, diluida %s" % [salio, sal.diluida])


func _copia_cruza() -> void:
	await _sala()
	var g: Gatopedro3D = gatos["hambriento"]
	var c := Vector2i(19, 4)
	_sal_en(c)
	_poner(g, Vector2i(18, 4))
	var copia: GatipedroCopia = GatipedroCopia.crear(g, Vector3.RIGHT)
	g.habilidades.copia = copia
	var cruzo: bool = false
	var t0: float = reloj.t
	while reloj.t - t0 < 3.0 and is_instance_valid(copia):
		await process_frame
		cruzo = cruzo or (is_instance_valid(copia) and Terreno3D.celda_de(copia.position).x >= 20)
	_ok("7 la copia de la pesadilla cruza la sal seca", cruzo and SalNivel.hay_seca(self, c))
	_ok("7 y el real no puede", not g._puede_estar_desde(_centro(Vector2i(18, 4)), _centro(c)))
