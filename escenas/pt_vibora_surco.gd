extends Node
## 25/12/2026 · PRUEBA DEL SURCO DE LA VÍBORA (nivel PtViboraSurco, tools\probar_vibora_surco.cmd). Una sola pregunta: ¿se lee el surco con la cámara de ruinas?
## Aquí: la coordinación (quién muerde, quién rodea), por dónde puede excavar, las teclas y el rótulo. La víbora, en `pt_vibora_provisional.gd`.
##
## Teclas: V = 1 / 3 víboras · U = surco Sutil / Normal / Marcado · Y = reiniciar.
## (R no vale: es «cambiar consumible» del juego. N es el nivel del grimorio de la maqueta, Alt+V el agua y O la usa PtPosicion.)
##
## EXCAVABLE: lo dice la letra del terreno de cada casilla (`g` tierra; `S`, la de inicio, también), no una lista aparte. `.` es losa.
## El estilo «ruinas» de interior pinta `g` IGUAL que la losa (todo piedra): por eso, al montar, se repinta como tierra el mapa de tipos de suelo de la
## maqueta (`_repintar_tierra`). Es provisional y solo de esta prueba.

const Vibora = preload("res://escenas/pt_vibora_provisional.gd")

const LETRAS_TIERRA: String = "gS"
## Las piedras calientes (casillas del mapa). Con 1 víbora se usa la primera; con 3, todas.
const PIEDRAS: Array[Vector2i] = [Vector2i(8, 5), Vector2i(3, 6), Vector2i(13, 6)]
const MARGEN: float = 0.30                 ## u que el surco se guarda del borde de la tierra
const MARGEN_RECTA: float = 0.36           ## las rectas se piden con algo más de holgura que el paso: si no, roza una esquina y se queda clavada
const RADIO_RODEO: Array = [3.0, 3.3, 2.7, 3.45, 2.55]      ## casillas, por orden de preferencia (rodean entre 2,5 y 3,5)
const SEPARACION: float = 2.0              ## casillas entre las que rodean

var viboras: Array = []
var modo: int = 1                          ## 0 Sutil · 1 Normal · 2 Marcado
var numero: int = 1
var turno: Node3D = null                   ## la que está asomando o mordiendo (una cada vez)
var cazadora: Node3D = null                ## la que va a por ella; las demás rodean
var mundo: Node3D = null                   ## la maqueta
var jugador: Jugador3D = null
var lanz: Lanzador3D = null
var montado: bool = false

var _turnos: int = 0
var _excavables: Dictionary = {}           ## Vector2i -> true
var _obstaculos: Dictionary = {}           ## Vector2i -> true (losa y muro), para Caminos3D
var _texto: Label = null
var _pulsos: Array = []                    ## [{p: Pulso3D, paso: int}] los pulsos del jugador en marcha
var _vencidas: bool = false


func _ready() -> void:
	mundo = get_parent() as Node3D
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	var panel := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.72)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", fondo)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(panel)
	# Arriba a la derecha: a la izquierda tapaba el surco de las que rodean.
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 14)
	_texto.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	panel.add_child(_texto)
	_pintar()


func _process(delta: float) -> void:
	if not montado:
		_montar()
		return
	if jugador == null or not is_instance_valid(jugador):
		return
	if jugador.muerto:
		return
	_elegir_cazadora()
	_poner_metas()
	for v in viboras:
		v.paso(delta, jugador)
	_trampas()
	_seguir_pulsos()
	var todas: bool = not viboras.is_empty()
	for v in viboras:
		todas = todas and v.muerta
	if todas != _vencidas:
		_vencidas = todas
		_pintar()
	if turno != null and not turno.atacando():
		turno = null
	_intentar_asomar()


## El lanzador y la jugadora se montan unos fotogramas después que la escena.
func _montar() -> void:
	var l: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if l == null or l.jugador == null or not Terreno3D.datos_propios or mundo.get("_tex_mapa") == null:
		return
	lanz = l
	jugador = l.jugador as Jugador3D
	mundo.child_entered_tree.connect(_al_entrar_en_mundo)
	jugador.murio.connect(reiniciar)
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if LETRAS_TIERRA.contains(Terreno3D.letra_de(c)) and not Terreno3D.bloqueada(c):
				_excavables[c] = true
			else:
				_obstaculos[c] = true
	_repintar_tierra()
	montado = true
	poner_numero(numero)


func _repintar_tierra() -> void:
	var img: Image = mundo.get("_img_mapa") as Image
	var tex: ImageTexture = mundo.get("_tex_mapa") as ImageTexture
	if img == null or tex == null:
		return
	for c in _excavables:
		img.set_pixel(c.x, c.y, Color(0.0, 0.0, 1.0, 0.0))        # canal azul = tierra
	tex.update(img)


# ---------------------------------------------------------------------------------------------------------------------
#  Teclas
# ---------------------------------------------------------------------------------------------------------------------

func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo or ev.alt_pressed or ev.ctrl_pressed:
		return
	match ev.keycode:
		KEY_V:
			poner_numero(3 if numero == 1 else 1)
		KEY_U:
			poner_modo((modo + 1) % 3)
		KEY_Y:
			reiniciar()
		_:
			return
	get_viewport().set_input_as_handled()


func poner_numero(n: int) -> void:
	numero = n
	if not montado:
		return
	for v in viboras:
		v.volver_a_casa()
		mundo.remove_child(v)
		v.queue_free()
	viboras.clear()
	turno = null
	cazadora = null
	_vencidas = false
	for i in range(clampi(n, 1, PIEDRAS.size())):
		var v: Node3D = Vibora.new()
		v.name = "Vibora%d" % (i + 1)
		mundo.add_child(v)
		v.montar(self, PIEDRAS[i])
		viboras.append(v)
	PlayLog.event("vibora_surco", {"que": "modo", "viboras": numero, "surco": Vibora.NOMBRE_MODO[modo]})
	_pintar()


func poner_modo(m: int) -> void:
	modo = m
	PlayLog.event("vibora_surco", {"que": "modo", "viboras": numero, "surco": Vibora.NOMBRE_MODO[modo]})
	_pintar()


## Todas a su piedra con la vida entera (tecla Y, o la jugadora muere).
func reiniciar() -> void:
	turno = null
	cazadora = null
	_pulsos.clear()
	_vencidas = false
	for v in viboras:
		v.volver_a_casa()
	_pintar()


## La que sale de debajo o muere deja libre el turno (y la caza) para las otras.
func suelta_turno(v: Node3D) -> void:
	if turno == v:
		turno = null
	if cazadora == v:
		cazadora = null


# ---------------------------------------------------------------------------------------------------------------------
#  Trampa y Pulso: lo que la saca de debajo
# ---------------------------------------------------------------------------------------------------------------------

## El surco pasa por la casilla de una trampa (glifo suelo): sale, y la trampa la encuentra y explota con su daño.
func _trampas() -> void:
	for s in lanz.suelos_vivos():
		var trampa := s as GlifoSuelo
		if trampa == null or not trampa.activo or trampa.caso != GlifoSuelo.Caso.TRAMPA:
			continue
		var de_fuego: bool = trampa.hechizo != null and trampa.hechizo.elemento == "fuego"
		for v in viboras:
			if not v.muerta and v.bajo_tierra() and Terreno3D.celda_de(v.position) == trampa.celda:
				if not de_fuego:
					v.sacar("trampa")
				elif v.puede_prender():
					# La de fuego estalla mientras ella aún va por debajo (no la alcanza: el daño del fuego del suelo lo ponen sus cifras) y prende la tierra.
					trampa.retirar("vibora")   # sin explosión: su nube tapaba entero el reguero por el surco
					v.prender("trampa")
					break


func _al_entrar_en_mundo(n: Node) -> void:
	if n is Pulso3D and (n as Pulso3D).del_jugador:
		_pulsos.append({"p": n, "paso": -1})


## El alcance es el del propio Pulso3D: las casillas que enciende (`alcanzadas`) y las que toca al lado (`tocadas`), cada una cuando le llega el frente.
func _seguir_pulsos() -> void:
	for i in range(_pulsos.size() - 1, -1, -1):
		var e: Dictionary = _pulsos[i]
		if not is_instance_valid(e["p"]):
			_pulsos.remove_at(i)
			continue
		var p: Pulso3D = e["p"]
		var llega: int = mini(int(floorf(p.edad() / Pulso3D.SEG_POR_CASILLA + 1.0e-6)), p.pasos())
		for v in viboras:
			if v.muerta or not v.bajo_tierra():
				continue
			var c: Vector2i = Terreno3D.celda_de(v.position)
			var paso: int = int(p.alcanzadas.get(c, p.tocadas.get(c, -1)))
			if paso > int(e["paso"]) and paso <= llega:
				v.sacar("pulso")
		e["paso"] = llega

func _pintar() -> void:
	if _vencidas:
		_texto.text = "Vencidas · Y para repetir"
		return
	_texto.text = "SURCO DE LA VÍBORA\nV · Víboras: %d\nU · Surco: %s\nY · Reiniciar" % [numero, Vibora.NOMBRE_MODO[modo]]


# ---------------------------------------------------------------------------------------------------------------------
#  El fuego vivo del suelo
# ---------------------------------------------------------------------------------------------------------------------

## Las zonas de fuego de los hechizos que siguen ardiendo (un muro, solo cuando ya ha brotado).
func zonas_de_fuego() -> Array:
	var res: Array = []
	for z in lanz._zonas_v2:
		if is_instance_valid(z) and z.elemento == "fuego" and z.vida > 0.0 and (z.muro == null or z.tramo > 0.0):
			res.append(z)
	return res


## Las casillas con fuego vivo (zonas, muros y trampas de fuego): lo que rodea la que ya se ha quemado.
func celdas_de_fuego() -> Dictionary:
	var res: Dictionary = {}
	for z in zonas_de_fuego():
		for c in z.celdas:
			if z.muro == null or z.toca_muro(Terreno3D.centro_de(c, z.muro.centro.y), Terreno3D.casilla * 0.5):
				res[c] = true
	for s in lanz.suelos_vivos():
		var trampa := s as GlifoSuelo
		if trampa != null and trampa.activo and trampa.caso == GlifoSuelo.Caso.TRAMPA and trampa.hechizo != null and trampa.hechizo.elemento == "fuego":
			res[trampa.celda] = true
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  El bancal (27/12): aquí, nada; lo que cambia en un nivel de verdad está en `viboras_bancal.gd`
# ---------------------------------------------------------------------------------------------------------------------

## ¿Está la jugadora donde estas víboras la cazan?
func presa_dentro() -> bool:
	return true


## ¿Puede meterse en la tierra desde su piedra?
func puede_salir(_v: Node3D) -> bool:
	return true


## ¿Un golpe directo al sol la hace enterrarse?
func despierta_al_darle() -> bool:
	return false


## ¿Sueltan botín al morir? En la sala de prueba, no.
func da_botin() -> bool:
	return false


func mojada(_c: Vector2i) -> bool:
	return false


func celdas_mojadas() -> Dictionary:
	return {}


# ---------------------------------------------------------------------------------------------------------------------
#  Turno y rodeo
# ---------------------------------------------------------------------------------------------------------------------

func _dist_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _elegir_cazadora() -> void:
	if turno != null:
		cazadora = turno
		return
	if cazadora != null and is_instance_valid(cazadora) and cazadora.estado == Vibora.Estado.SURCO and not cazadora.atascada:
		return
	# Caza la que más turnos lleva esperando; a igualdad, la más cercana.
	cazadora = null
	var mejor: float = INF
	for v in viboras:
		if v.estado != Vibora.Estado.SURCO or v.atascada or v.prendiendo():
			continue
		var d: float = float(v.ultimo_turno) * 1000.0 + _dist_plana(v.position, jugador.position)
		if d < mejor:
			mejor = d
			cazadora = v


func _intentar_asomar() -> void:
	if turno != null or cazadora == null or cazadora.estado != Vibora.Estado.SURCO or cazadora.prendiendo():
		return
	if not presa_dentro() or mojada(Terreno3D.celda_de(cazadora.position)):
		return
	if _dist_plana(cazadora.position, jugador.position) > Vibora.ALCANCE_ASOMA * Terreno3D.casilla:
		return
	if not Terreno3D.linea_libre(cazadora.position, jugador.position):
		return
	turno = cazadora
	_turnos += 1
	cazadora.ultimo_turno = _turnos
	cazadora.asomar(jugador.position)


func _poner_metas() -> void:
	if not presa_dentro():
		for v in viboras:
			v.meta = v.casa
		return
	var jp: Vector3 = jugador.position
	var casilla: float = Terreno3D.casilla
	var a_por_ella: Vector3 = punto_de_tierra_mas_cercano(jp, cazadora.position if cazadora != null else jp, cazadora.veto() if cazadora != null else {})
	# Las que no cazan se reparten los huecos a 120° y 240° de la cazadora POR ORDEN de ángulo: así no se cruzan.
	var base: float = _angulo(jp, cazadora.position) if cazadora != null else 0.0
	var resto: Array = []
	for v in viboras:
		if v.bajo_tierra() and v != cazadora:
			resto.append(v)
	resto.sort_custom(func(a: Node3D, b: Node3D) -> bool: return fposmod(_angulo(jp, a.position) - base, TAU) < fposmod(_angulo(jp, b.position) - base, TAU))
	if cazadora != null and cazadora.bajo_tierra():
		cazadora.meta = a_por_ella
	var ocupadas: Array = [cazadora.position] if cazadora != null else []
	for i in range(resto.size()):
		var v: Node3D = resto[i]
		var objetivo: float = base + TAU * float(i + 1) / float(resto.size() + 1)
		var actual: float = _angulo(jp, v.position)
		# Si está demasiado cerca, primero sale hacia fuera; si no, va por el arco (sin atajar por encima de ella).
		var paso_ang: float = 0.0 if _dist_plana(v.position, jp) < 2.5 * casilla else clampf(wrapf(objetivo - actual, -PI, PI), -0.55, 0.55)
		var radios: Array = [Vibora.DIST_APARTA] if v.estado == Vibora.Estado.APARTA else RADIO_RODEO
		v.meta = _apartar_de_las_otras(v, _sitio_de_rodeo(jp, actual + paso_ang, radios, v, ocupadas))
		ocupadas.append(v.position)


## Si otra va bajo tierra pegada a ella, tuerce para alejarse.
func _apartar_de_las_otras(v: Node3D, meta: Vector3) -> Vector3:
	var empuje := Vector3.ZERO
	for o in viboras:
		if o != v and o.bajo_tierra():
			var d: Vector3 = v.position - o.position
			d.y = 0.0
			if d.length() < SEPARACION * 0.8 * Terreno3D.casilla and d.length() > 0.01:
				empuje += d.normalized()
	if empuje == Vector3.ZERO:
		return meta
	var rumbo: Vector3 = meta - v.position
	rumbo.y = 0.0
	var nuevo: Vector3 = v.position + (rumbo.normalized() + empuje.normalized() * 1.5).normalized() * 1.2
	return nuevo if excavable_en(nuevo) else meta


func _angulo(centro: Vector3, p: Vector3) -> float:
	return atan2(p.z - centro.z, p.x - centro.x)


## Un punto excavable alrededor de `jp`, cerca del ángulo pedido, separado de las `ocupadas`.
func _sitio_de_rodeo(jp: Vector3, angulo: float, radios: Array, v: Node3D, ocupadas: Array) -> Vector3:
	var casilla: float = Terreno3D.casilla
	for separadas in [true, false]:
		for giro in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
			for r in radios:
				var p := Vector3(jp.x + cos(angulo + float(giro)) * float(r) * casilla, v.position.y, jp.z + sin(angulo + float(giro)) * float(r) * casilla)
				if not excavable_en(p):
					continue
				var libre: bool = true
				if separadas:
					for o in ocupadas:
						libre = libre and _dist_plana(o, p) >= SEPARACION * casilla
				if libre:
					return p
	return v.position


# ---------------------------------------------------------------------------------------------------------------------
#  Por dónde se puede excavar
# ---------------------------------------------------------------------------------------------------------------------

func casilla_excavable(c: Vector2i) -> bool:
	return _excavables.has(c)


## El punto y sus cuatro esquinas a MARGEN tienen que caer en tierra: el montículo no monta sobre la losa ni el muro.
func excavable_en(p: Vector3, margen: float = MARGEN, veto: Dictionary = {}) -> bool:
	for d in [Vector2(0, 0), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var q := Vector3(p.x + d.x * margen, p.y, p.z + d.y * margen)
		var c: Vector2i = Terreno3D.celda_de(q)
		if not _excavables.has(c) or veto.has(c):
			return false
	return true


func recta_excavable(a: Vector3, b: Vector3, veto: Dictionary = {}) -> bool:
	var largo: float = _dist_plana(a, b)
	var n: int = maxi(1, ceili(largo / 0.08))
	for i in range(1, n + 1):
		var k: float = float(i) / float(n)
		# Los primeros centímetros, con el margen del paso (puede salir de estar pegada al borde).
		if not excavable_en(a.lerp(b, k), MARGEN if k * largo < 0.25 else MARGEN_RECTA, veto):
			return false
	return true


## El sitio de tierra más cercano a `jp` (el propio `jp` si es de tierra). A igualdad, el que pille más cerca a la víbora.
func punto_de_tierra_mas_cercano(jp: Vector3, desde: Vector3, veto: Dictionary = {}) -> Vector3:
	if excavable_en(jp, MARGEN_RECTA, veto):
		return jp
	var s: float = Terreno3D.casilla
	var mejor: Vector3 = desde
	var coste: float = INF
	var m: float = MARGEN_RECTA + 0.02
	for c in _excavables:
		var p := Vector3(clampf(jp.x, c.x * s + m, (c.x + 1) * s - m), desde.y, clampf(jp.z, c.y * s + m, (c.y + 1) * s - m))
		var k: float = _dist_plana(p, jp) + 0.05 * _dist_plana(p, desde)
		if k < coste and excavable_en(p, MARGEN_RECTA, veto):
			coste = k
			mejor = p
	return mejor


## Hacia dónde tirar ahora para llegar a `hasta`: en línea recta si se puede; si no, rodeando por casillas (`Caminos3D`, con la losa como obstáculo).
func siguiente_punto(desde: Vector3, hasta: Vector3, veto: Dictionary = {}) -> Vector3:
	if recta_excavable(desde, hasta, veto):
		return hasta
	var no: Dictionary = _obstaculos
	if not veto.is_empty():
		no = _obstaculos.duplicate()
		no.merge(veto)
	var ruta: Array[Vector2i] = Caminos3D.camino(Terreno3D.celda_de(desde), Terreno3D.celda_de(hasta), no)
	if ruta.is_empty():
		return desde
	for i in range(ruta.size() - 1, -1, -1):
		var p: Vector3 = Terreno3D.centro_de(ruta[i], desde.y)
		if recta_excavable(desde, p, veto) and _dist_plana(desde, p) > 0.05:
			return p
	# Pegada a una esquina: primero al centro de su casilla.
	return Terreno3D.centro_de(Terreno3D.celda_de(desde), desde.y)
