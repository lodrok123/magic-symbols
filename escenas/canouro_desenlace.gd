extends Node
## 22/12/2026 · EL DESENLACE DE LA CUEVA DEL CANOURO. Lo crea `canouro_ruta.gd` cuando acaba la caída del jefe (con animación) o al volver con el jefe ya vencido (sin ella).
## Contrato del hilo: amanecer por la boca del sur, los restos de Leonardo, el grimorio (F_GRIMORIO), el brazalete con su inscripción y la figa de azabache (F_BRAZALETE),
## la carta (F_NOTA, al cerrar la 2.ª página) y la salida `a_puesto` hacia PuestoLeonardo:desde_cueva, que aparece al dejar la carta.
## Todo se lee o se coge a pie (E), sin teletransportes. Los esqueletos (Osario) no son del desenlace: están desde el principio del combate, en penumbra (los monta la ruta).

const GRIMORIO: String = "res://arte/equipo/grimorio_2.glb"           ## otro modelo que el libro de la jugadora (el libro verde es grimorio_1)
const BRAZALETE: String = "res://arte/equipo/brazal_resguardo.glb"
const OBJETO_BRAZALETE: String = "brazal_resguardo"
const CELDA_CENTRO: Vector2i = Vector2i(9, 8)                          ## el centro de la arena (donde cae el grimorio)
const CELDA_BOCA: Vector2i = Vector2i(9, 13)                          ## la boca del sur: celdas (8..10, 13..14)
const CELDAS_SALIDA: Array = [Vector2i(8, 14), Vector2i(9, 14), Vector2i(10, 14)]
const CELDAS_CARTA: Array = [Vector2i(8, 12), Vector2i(9, 12), Vector2i(10, 12)]
const DESTINO: String = "PuestoLeonardo:desde_cueva"
const HORA_AMANECER: float = 7.0
const T_AMANECER_S: float = 3.0                ## s que tarda en entrar la luz
const T_PAJAROS_2_S: float = 6.0               ## s hasta la segunda tanda de pájaros (la primera, al abrirse la boca)
const LUZ_COLOR: Color = Color(1.0, 0.86, 0.6)
const LUZ_ENERGIA: float = 5.0
const LUZ_RADIO_U: float = 10.0
const LUZ_ALTO_U: float = 2.2
const AMBIENTE_FINAL: float = 0.55             ## `_luz_cueva` con la luz de fuera ya dentro (en combate vale 0,14)
const NIEBLA_FINAL: Color = Color("c9a46a")
const ALCANCE_E_U: float = 2.2                 ## u a las que vale E sobre el grimorio y el brazalete
const T_AVISO_FALTA_S: float = 4.0             ## s mínimos entre dos avisos de «aún falta algo» ante la carta
const T_GUARDIA_AVISO_S: float = 8.0           ## s que se enseña «Guardia: mantén …» si no la levanta
const SEPARAR_RESTOS_U: float = 1.5            ## el grimorio, a más de esto de los restos (si no, se aparta 2 u hacia el centro)
const APARTAR_U: float = 2.0
const TXT_FALTA: Dictionary = {
	"brazalete": "No puedo irme sin mirar quién era.",
	"grimorio": "Sin una prueba nadie me va a creer.",
	"los dos": "Todavía no.",
}
const TXT_GRIMORIO: Array = [
	"Donde estaba la criatura solo queda un libro. En la primera página, un nombre: Leonardo, guardabosques de la fraga.",
	"No hay cadáver. Este libro es la única prueba.",
]
const TXT_BRAZALETE: Array = [
	"Una gema grande y cuatro pequeñas. Al tocarlo, el hueso se escurre y el cierre se abre.",
	"Es un puño cerrado de azabache, con el pulgar entre los dedos: una figa, contra el mal de ojo.\n\nPor dentro, grabado: «Para mi hijo Leonardo, enhorabuena por tu nuevo cargo. Espero que esto te proteja en la soledad del bosque.»",
]
## Las dos frases entre corchetes del diseño se cortan: contradecían bajar por el hogar (el Canouro no la arrastró a ninguna cueva).
const TXT_CARTA: Array = [
	"A la atención de Pedro Chosco, Sumo Sacerdote del Templo de Terra Fina.\n\nEste cuaderno fue encontrado en los alrededores del antiguo puesto del guardabosques, en el sector norte de la fraga. Desde hace años, los sumicius han estado enviando a vecinos y forasteros a cazar «Biosbardos» (no existen, ya lo he comprobado) con el fin de alimentar al Canouro que había hecho de aquel lugar su guarida. Incluso inventaron una canción para mofarse de la primera víctima: Leonardo.\n\nDesde el hogar se puede acceder a una cueva subterránea llena de restos mouros y de otras razas que no he sabido identificar. Solicito la participación de los sacerdotes del templo para identificarlos y darles sepultura en nuestro cementerio.",
	"Logré derrotarlo, pero lamento decir que no quedó cadáver alguno que demostrara mi hazaña.\n\nVoy a presentar el grimorio de Leonardo como prueba de valía ante la Maestre Marimanta para que se me permita estudiar en la torre de Monte Sumicio. Entregaré el diario de campo, junto a esta carta, al primer Mouro Viajero que encuentre.\n\nNo intente traerme de vuelta. Esta aventura ha reafirmado mi interés por pasar las pruebas oficiales de escriba. Solo le pido, querido maestro, que insista en enseñar a los niños la siguiente lección:\n«Cuando la última luz se extinga, no respondas a quien pronuncie tu nombre desde el bosque.»\n\nMidir Tuatha Dé Danann",
]

var _g: Node = null                            ## canouro_ruta.gd
var _m: Node3D = null
var _jug: Jugador3D = null
var _luz: OmniLight3D = null
var _grimorio: Leible = null
var _brazalete: Leible = null
var _salida: SalidaNivel3D = null
var _t_aviso: float = 0.0
var _dentro_carta: bool = false
var _carta_abierta: bool = false
var _t_guardia: float = -1.0                   ## cuenta atrás del aviso de la guardia (<0: no hay)
var _animar: bool = false


## Algo que se lee con E a pie: un modelo en el suelo, un alcance y lo que hace al usarlo. Se apunta a la pista «[E] …» como los cofres y las plantas.
class Leible extends Node3D:
	var accion: String = ""
	var alcance_u: float = 2.2
	var al_usar: Callable
	var usado: bool = false

	func _ready() -> void:
		add_to_group(PistaProximidad.GRUPO)
		PistaProximidad.asegurar(get_tree())

	func _jugadora() -> Vector3:
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
		var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
		return j.global_position if j != null and is_instance_valid(j) else Vector3.INF

	func _a_mano() -> bool:
		if usado or not is_inside_tree() or get_tree().paused:
			return false
		var pj: Vector3 = _jugadora()
		if pj == Vector3.INF:
			return false
		return Vector2(pj.x - global_position.x, pj.z - global_position.z).length() <= alcance_u

	func accion_pista() -> String:
		return accion if _a_mano() else ""

	func _unhandled_input(ev: InputEvent) -> void:
		if not (ev is InputEventKey) or not _a_mano():
			return
		var k: InputEventKey = ev as InputEventKey
		if k.pressed and not k.echo and k.is_action("interactuar") and al_usar.is_valid():
			get_viewport().set_input_as_handled()
			al_usar.call()


## Los esqueletos de la cueva: cinco, con primitivas, sin colisión, en penumbra. Desde el principio del combate. Un aviso, una sola vez, al acercarse.
class Osario extends Node3D:
	const CELDAS: Array = [Vector2i(5, 2), Vector2i(13, 2), Vector2i(2, 10), Vector2i(16, 10), Vector2i(6, 14)]
	const ESCALAS: Array = [1.0, 0.7, 1.35, 0.85, 1.1]           ## al menos uno pequeño y uno grande
	const GIROS: Array = [0.4, -1.1, 2.3, 0.9, -2.2]
	const AVISO: String = "Hay muchos. Más de los que nadie ha echado en falta."
	const CERCA_U: float = 4.5
	var _avisado: bool = false

	static func montar(m: Node3D) -> Osario:
		var o: Osario = Osario.new()
		o.name = "Osario"
		m.add_child(o)
		var hueso: StandardMaterial3D = StandardMaterial3D.new()
		hueso.albedo_color = Color("b9a47c")
		hueso.roughness = 0.9
		for i in CELDAS.size():
			var c: Vector2i = CELDAS[i]
			var e: Node3D = o._esqueleto(float(ESCALAS[i]), hueso)
			o.add_child(e)
			e.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			e.rotation.y = float(GIROS[i])
		return o

	func _pieza(padre: Node3D, malla: Mesh, p: Vector3, mat: Material, tam: Vector3 = Vector3.ONE) -> MeshInstance3D:
		var n: MeshInstance3D = MeshInstance3D.new()
		n.mesh = malla
		n.material_override = mat
		n.position = p
		n.scale = tam
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(n)
		return n

	func _hueso(padre: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
		var cil: CylinderMesh = CylinderMesh.new()
		cil.height = a.distance_to(b)
		cil.top_radius = r * 0.85
		cil.bottom_radius = r
		cil.radial_segments = 8
		var n: MeshInstance3D = _pieza(padre, cil, (a + b) * 0.5, mat)
		n.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		for p in [a, b]:
			var bola: SphereMesh = SphereMesh.new()
			bola.radial_segments = 8
			bola.rings = 4
			_pieza(padre, bola, p, mat, Vector3.ONE * r * 2.6)

	## Un esqueleto tumbado: columna, cráneo, costillas partidas y cuatro huesos largos.
	func _esqueleto(escala: float, mat: Material) -> Node3D:
		var e: Node3D = Node3D.new()
		_hueso(e, Vector3(-0.5, 0.06, 0.0), Vector3(0.5, 0.06, 0.05), 0.035, mat)           # columna
		var craneo: SphereMesh = SphereMesh.new()
		craneo.radial_segments = 10
		craneo.rings = 6
		_pieza(e, craneo, Vector3(-0.66, 0.1, 0.0), mat, Vector3(0.2, 0.17, 0.18))
		_pieza(e, BoxMesh.new(), Vector3(-0.78, 0.06, 0.0), mat, Vector3(0.1, 0.05, 0.11))  # mandíbula
		for k in 5:
			var x: float = -0.38 + 0.13 * k
			_hueso(e, Vector3(x, 0.07, 0.03), Vector3(x - 0.02, 0.15, 0.22 - 0.02 * k), 0.016, mat)
			_hueso(e, Vector3(x, 0.07, 0.03), Vector3(x + 0.03, 0.12, -0.2 + 0.02 * k), 0.016, mat)
		_hueso(e, Vector3(0.5, 0.06, 0.05), Vector3(0.95, 0.05, 0.33), 0.032, mat)         # brazo y pierna sueltos
		_hueso(e, Vector3(0.5, 0.06, 0.05), Vector3(0.9, 0.05, -0.3), 0.032, mat)
		_hueso(e, Vector3(-0.2, 0.05, 0.35), Vector3(0.3, 0.05, 0.55), 0.03, mat)
		_hueso(e, Vector3(-0.35, 0.05, -0.38), Vector3(0.1, 0.05, -0.6), 0.03, mat)
		e.scale = Vector3.ONE * escala
		return e

	func _process(_dt: float) -> void:
		if _avisado:
			set_process(false)
			return
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
		var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
		if j == null or not is_instance_valid(j):
			return
		for e in get_children():
			var d: Vector3 = j.global_position - (e as Node3D).global_position
			if Vector2(d.x, d.z).length() <= CERCA_U:
				_avisado = true
				lanz.call("avisar", AVISO, Color(0.9, 0.85, 0.7))
				return


## Lo llama la ruta justo después de crearlo y añadirlo a la maqueta.
func preparar(g: Node, con_animacion: bool) -> void:
	_g = g
	_m = g.get_parent() as Node3D
	_animar = con_animacion
	_jug = g.get("_jug") as Jugador3D
	if _jug == null or not is_instance_valid(_jug):
		_jug = g.call("_jugadora") as Jugador3D
	if g.get("jefe") == null:
		g.call("montar_restos_sin_jefe")
	_amanecer()
	_poner_objetos()
	if Flags.i().tiene(HiloDemo.F_NOTA):
		_abrir_salida()


# ---------------------------------------------------------------------------------------------------------------- amanecer
## La luz del día entra por la boca del sur. Con animación, en T_AMANECER_S; sin ella (volver con el jefe ya vencido), ya está dentro.
func _amanecer() -> void:
	CicloDia3D.HORA = HORA_AMANECER
	_luz = OmniLight3D.new()
	_luz.name = "LuzAmanecer"
	_luz.light_color = LUZ_COLOR
	_luz.omni_range = LUZ_RADIO_U
	_luz.shadow_enabled = false
	_luz.light_energy = 0.0
	_m.add_child(_luz)
	_luz.global_position = Terreno3D.centro_de(CELDA_BOCA, Terreno3D.y_pies(CELDA_BOCA)) + Vector3(0.0, LUZ_ALTO_U, Terreno3D.casilla * 0.5)
	var env: Environment = _m.get("_env") as Environment
	if not _animar:
		_poner_luz(1.0, env)
		return
	_pajaros()
	get_tree().create_timer(T_PAJAROS_2_S, false).timeout.connect(_pajaros)
	var tw: Tween = create_tween()
	tw.tween_method(_paso_amanecer, 0.0, 1.0, T_AMANECER_S)
	tw.tween_callback(_soltar_encuadre)


func _paso_amanecer(k: float) -> void:
	_poner_luz(k, _m.get("_env") as Environment)
	var yo: Vector3 = _jug.global_position if is_instance_valid(_jug) else _luz.global_position
	_m.set("encuadre_salto", [_luz.global_position, yo])      # la cámara enseña la boca y a ella mientras entra la luz


func _soltar_encuadre() -> void:
	_m.set("encuadre_salto", [])


func _poner_luz(k: float, env: Environment) -> void:
	_luz.light_energy = LUZ_ENERGIA * k
	_g.call("_luz_cueva", lerpf(0.14, AMBIENTE_FINAL, k))
	if env != null:
		env.fog_light_color = Color("344872").lerp(NIEBLA_FINAL, k)
		env.fog_light_energy = lerpf(0.38, 0.7, k)


func _pajaros() -> void:
	if is_inside_tree():
		Sfx.play(self, "amb_pajaros")


# ---------------------------------------------------------------------------------------------------------------- objetos
func _modelo(ruta: String, lado_u: float) -> Node3D:
	var raiz: Node3D = Node3D.new()
	if not ResourceLoader.exists(ruta):
		return raiz
	var escena: PackedScene = load(ruta) as PackedScene
	if escena == null:
		return raiz
	var n: Node3D = escena.instantiate() as Node3D
	raiz.add_child(n)
	var caja: AABB = AABB()
	var primera: bool = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = _relativa(mi as Node3D, n) * (mi as MeshInstance3D).get_aabb()
		caja = a if primera else caja.merge(a)
		primera = false
	if not primera and caja.get_longest_axis_size() > 0.0001:
		var esc: float = lado_u / caja.get_longest_axis_size()
		n.scale *= esc
		n.position = -Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * esc      # apoyado en el suelo, centrado
	return raiz


## La transformación de `nodo` respecto a `raiz` (aún fuera del árbol, `global_transform` no vale).
func _relativa(nodo: Node3D, raiz: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var x: Node3D = nodo
	while x != null and x != raiz:
		t = x.transform * t
		x = x.get_parent() as Node3D
	return t


func _poner_objetos() -> void:
	var libro := not Flags.i().tiene(HiloDemo.F_GRIMORIO)
	var brazal := not Flags.i().tiene(HiloDemo.F_BRAZALETE)
	if not libro and not brazal:
		return
	var restos: Vector3 = _g.call("posicion_restos")
	var conjunto := Node3D.new()
	if libro:
		var g := _modelo(GRIMORIO,0.68)
		g.position.x -= .32 if brazal else 0.0
		conjunto.add_child(g)
	if brazal:
		var b := _modelo(BRAZALETE,0.45)
		b.position.x += .38 if libro else 0.0
		conjunto.add_child(b)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ffe6a4")
	luz.position.y = .8
	luz.omni_range = 3.2
	luz.light_energy = 1.7
	conjunto.add_child(luz)
	var hallazgo := _leible(conjunto,restos+Vector3(0,.045,.58),"Recoger",_recoger_legado)
	if libro:
		_grimorio = hallazgo
	if brazal:
		_brazalete = hallazgo
	if _animar:
		conjunto.scale = Vector3.ONE*.01
		create_tween().tween_property(conjunto,"scale",Vector3.ONE,.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(T_AMANECER_S)


func _leible(modelo: Node3D, donde: Vector3, accion: String, al_usar: Callable) -> Leible:
	var l: Leible = Leible.new()
	l.accion = accion
	l.alcance_u = ALCANCE_E_U
	l.al_usar = al_usar
	l.add_child(modelo)
	_m.add_child(l)
	l.global_position = donde
	return l


func _recoger_legado() -> void:
	var hallazgo := _grimorio if _grimorio != null else _brazalete
	if hallazgo == null or hallazgo.usado:
		return
	hallazgo.usado = true
	var paginas: Array = []
	if _grimorio != null:
		paginas.append_array(TXT_GRIMORIO)
	if _brazalete != null:
		paginas.append_array(TXT_BRAZALETE)
	PanelLectura.leer(self,"El legado de Leonardo",paginas,func() -> void:
		if _grimorio != null:
			Flags.i().poner(HiloDemo.F_GRIMORIO)
		if _brazalete != null:
			if Estado.i().cuenta(OBJETO_BRAZALETE) == 0:
				Estado.i().agregar(OBJETO_BRAZALETE,1)
			Flags.i().poner(HiloDemo.F_BRAZALETE)
			_t_guardia = T_GUARDIA_AVISO_S
		hallazgo.visible = false
		PlayLog.event("legado_leonardo",{"libro":_grimorio != null,"brazal":_brazalete != null})
		_autoguardar("legado_leonardo"))


func _autoguardar(motivo: String) -> void:
	Partida.autoguardar(get_tree(), motivo, {"posicion": _g.call("_pos", Vector2i(9, 10))}, true)


# ---------------------------------------------------------------------------------------------------------------- carta y salida
func _process(dt: float) -> void:
	_t_aviso = maxf(0.0, _t_aviso - dt)
	if _t_guardia >= 0.0:
		_aviso_guardia(dt)
	if not is_instance_valid(_jug) or _jug.muerto:
		return
	var f: Flags = Flags.i()
	var c: Vector2i = Terreno3D.celda_de(_jug.global_position)
	var en_zona: bool = CELDAS_CARTA.has(c)
	if en_zona and not f.tiene(HiloDemo.F_NOTA) and not _carta_abierta:
		var grimorio: bool = f.tiene(HiloDemo.F_GRIMORIO)
		var brazalete: bool = f.tiene(HiloDemo.F_BRAZALETE)
		if grimorio and brazalete:
			if not _dentro_carta:                           # una vez por entrada en la zona: si cerró en la 1.ª página, vuelve a salir y entrar
				_abrir_carta()
		elif _t_aviso <= 0.0:
			_t_aviso = T_AVISO_FALTA_S
			var cual: String = "los dos" if (not grimorio and not brazalete) else ("brazalete" if not brazalete else "grimorio")
			_jug.lanz.avisar(String(TXT_FALTA[cual]), Color(1.0, 0.9, 0.7))
	_dentro_carta = en_zona


func _abrir_carta() -> void:
	_carta_abierta = true
	var panel: PanelLectura = PanelLectura.leer(self, "A la atención de Pedro Chosco…", TXT_CARTA, Callable(), Callable())
	panel.cerrado.connect(func() -> void:
		_carta_abierta = false
		if panel.pagina >= TXT_CARTA.size() - 1:           # solo vale si llegó a la segunda página (Escape en la primera no cuenta)
			Flags.i().poner(HiloDemo.F_NOTA)
			_abrir_salida()
			_autoguardar("carta"))


func _abrir_salida() -> void:
	if _salida != null or not is_instance_valid(_m):
		return
	_salida = SalidaNivel3D.new()
	_salida.name = HiloDemo.SALIDA_PUESTO
	_salida.preparar(CELDAS_SALIDA, DESTINO, SalidaNivel3D.MODO_PISAR, false, _m)
	_m.add_child(_salida)


## «Guardia: mantén <tecla>» 8 s o hasta que la levante una vez. Vacía de enemigos no hay riesgo en probarla.
func _aviso_guardia(dt: float) -> void:
	if not is_instance_valid(_jug) or _jug.lanz == null:
		return
	var pulsada: bool = InputMap.has_action("guardia") and Input.is_action_pressed("guardia")
	if pulsada or _t_guardia <= 0.0:
		_t_guardia = -1.0
		return
	if int(_t_guardia * 2.0) != int((_t_guardia + dt) * 2.0) or _t_guardia >= T_GUARDIA_AVISO_S - 0.01:       # se refresca cada medio segundo para que no se apague
		var tecla: String = Controles.texto_teclas("guardia").get_slice(" / ", 0)
		_jug.lanz.avisar("Guardia: mantén %s" % tecla, Color(0.75, 0.9, 1.0))
	_t_guardia -= dt
