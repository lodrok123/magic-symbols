extends Node
## 22/12/2026 · EL PUESTO DE LEONARDO (hito 4 de la ruta de la demo). Cuelga de `PuestoLeonardo.tscn` junto al `PuestoGuardabosques` (las salas: casa, piso y vigía) y pone lo que es solo de este nivel:
##   · la NOCHE fija con lluvia (el ciclo del día se monta a la fuerza: el nivel no se llama «Bosque…»; se para la hora hasta vencer al Canouro);
##   · las seis HOJAS del diario de Leonardo (`HojaLeonardo`) y los sucesos de las hojas I, II, III y V;
##   · 24/12: la TENSIÓN del trayecto (sonidos y dos ojos, sin enemigos) y el TRONCO que cierra la vuelta corta hasta vencer al Canouro;
##   · el refugio de la lluvia (dentro de una sala la Fraga no moja: meta `fraga_bajo_techo`);
##   · la ESCENA DE LAS VIGAS (la última hoja apaga la vela y el Canouro baja al hogar) y el hogar abierto (`HiloDemo.F_VIGAS`) para bajar a su guarida;
##   · los restos al volver (vigas ya vistas, o Canouro vencido: amanecer).
## Los huecos de los puzles (A-D) los llenan otros: aquí no hay ninguno y la ruta no depende de ellos. Las flags se SONDEAN cada 0,1 s porque la partida las carga después del `_ready`.

const FLAG_HOJA: String = "fraga.leonardo."          ## + jornada1..5 | ultima
const HOJAS: Array = [                                # [nodo, id, flag, casilla, sala ("" = fuera)]
	["hoja_1", "jornada1", "fraga.leonardo.jornada1", Vector2i(62, 34), ""],
	["hoja_2", "jornada2", "fraga.leonardo.jornada2", Vector2i(42, 31), ""],
	["hoja_3", "jornada3", "fraga.leonardo.jornada3", Vector2i(33, 34), ""],
	["hoja_vigia", "jornada4", "fraga.leonardo.jornada4", Vector2i(21, 38), "torre"],
	["hoja_cama", "jornada5", "fraga.leonardo.jornada5", Vector2i(11, 38), "piso"],
	["hoja_ultima", "ultima", "fraga.leonardo.ultima", Vector2i(4, 38), "cabana"],
]
const CAPA_SALAS: int = 20                           ## la capa de las salas (la misma que `puesto_guardabosques_3d.gd`)
const HORA_NOCHE: float = 22.5                       ## hora fija mientras el Canouro viva
const HORA_AMANECER: float = 7.0                     ## al vencerlo
const PERIODO_SONDEO_S: float = 0.1
const ESPERA_TRAS_LEER_S: float = 1.2                ## de cerrar la última hoja a que empiecen las vigas
const ESPERA_AL_CARGAR_S: float = 1.5                ## idem si se entra con la última leída y las vigas sin ver
const TOPE_ESCENA_S: float = 12.0                    ## seguro: pasado esto la escena salta al final
const ALTO_VIGAS: float = 3.0                        ## u sobre el suelo de la casa
const VIGA_LARGO: float = 9.4
const VIGA_GROSOR: float = 0.26
const VIGAS_Z: Array = [-2.2, -0.6]                  ## local de la casa
const POS_CANOURO: Vector3 = Vector3(1.2, 3.13, -2.2)  ## sobre Viga0
const MIRA_CANOURO: Vector3 = Vector3(1.2, 2.6, -2.2)  ## adonde mira la cámara
const POS_SALTO: Vector3 = Vector3(-1.7, 0.0, -1.9)    ## delante del hogar
const POS_HOGAR: Vector3 = Vector3(-1.7, 0.0, -3.3)    ## dentro del hogar
const ALTO_JEFE: float = 1.07                        ## como `pt_canouro_jefe.gd`
const MODELO_JEFE: String = "canouro_jefe"
const CLIP_VIGA: String = "Idle_2_HeadLow"
const CLIP_SALTO: String = "Jump_ToIdle"
## 24/12/2026 · LA VUELTA CORTA CERRADA: hasta vencer al Canouro un tronco tapa `a_bosque` (se vuelve al Bosque 02 por `a_bosque_este`, en la llegada).
const CELDAS_TRONCO: Array = [Vector2i(18, 35), Vector2i(19, 35)]
const ZONA_TRONCO: Rect2i = Rect2i(16, 34, 5, 1)      ## al pie del tronco: la cámara casi no enseña lo que queda al sur, así que se dice
const DX_TRONCO: Array = [0.2, -0.2]                 ## u: se arriman uno a otro (sin deformar el modelo)
const PIEZA_TRONCO: String = "res://arte/piezas/tronco.tscn"
## 24/12/2026 · LA TENSIÓN DEL TRAYECTO (sin enemigos, sin daño, sin quitar el control): cada suceso una vez por partida (`fraga.tension.<id>`) y ninguno con el Canouro vencido.
const F_TENSION: String = "fraga.tension."           ## + golpes | pasos | crujido | ojos
const ZONA_PASOS: Rect2i = Rect2i(52, 30, 3, 4)      ## la unión entre El calzo y Lo que pesa no sube
const CELDA_OJOS: Vector2i = Vector2i(31, 30)        ## entre las dos rocas de La hondonada
const ALTO_OJOS: float = 0.75
const DURA_OJOS_S: float = 4.0                       ## se apagan solos
const CERCA_OJOS_U: float = 4.0                      ## u: o antes, si ella se acerca
const FUNDE_OJOS_S: float = 0.5
const MARGEN_CAMARA: float = 2.8                    ## u: cuánto antes de la jugadora deja de desvanecerse lo pegado a la cámara
const ESPERA_DESPEJAR_S: float = 2.0                ## los árboles por distancia terminan de montarse después

var m: Node3D = null
var puesto: Node = null
var _jug: Node3D = null
var _hojas: Dictionary = {}                          # id → HojaLeonardo
var _t_sondeo: float = 0.0
var _t_escena: float = 0.0
var _en_escena: bool = false
var _abortada: bool = false
var _cerro_ultima_t: float = -1.0                    ## cuenta atrás hasta empezar las vigas (-1 = sin cuenta)
var _vistas_vigas: bool = false
var _restos_puestos: bool = false
var _duracion_previa: float = -1.0
var _hora_previa: float = -1.0
var _jefe: Node3D = null
var _cam_pos: Vector3 = Vector3.ZERO
var _cam_foco: Vector3 = Vector3.ZERO
var _sonaron: Dictionary = {}                        # sucesos de hoja ya hechos en esta sesión (id → true)
var sucesos: Array = []                              ## los de tensión ocurridos aquí (las pruebas)
var _nodo_tronco: Node3D = null
var _aviso_tronco: bool = false                      ## ya se ha dicho en este acercamiento
var _ojos: Node3D = null
var _mat_ojos: StandardMaterial3D = null
var _t_ojos: float = 0.0
var _despejados: Dictionary = {}                     ## material → su `cerca_camara` de antes


func _ready() -> void:
	m = get_parent() as Node3D
	set_process(false)                                 # nada se sondea hasta que estén las hojas y la jugadora
	_arrancar()


func _arrancar() -> void:
	puesto = m.get_node_or_null("PuestoGuardabosques")
	var espera: float = 0.0
	while puesto == null or not puesto.call("listo"):
		await get_tree().process_frame
		espera += get_process_delta_time()
		if espera > 20.0:
			push_warning("PuestoLeonardo: el puesto no se montó en 20 s")
			return
	# La jugadora es el `Jugador3D` (el que sabe `bloquear`, `mirada` y lleva la meta del refugio), no su dibujo (`m._jugador` es un `Pj3D`).
	while Niveles._jugador(get_tree()) == null and espera < 20.0:
		await get_tree().process_frame
		espera += get_process_delta_time()
	_jug = Niveles._jugador(get_tree()) as Node3D
	_noche_o_dia()
	_poner_hojas()
	_montar_vigas()
	_tronco(true)                                    # si la partida trae al Canouro vencido, el primer sondeo lo quita
	puesto.connect("entro", _al_entrar)
	puesto.connect("salio", _al_salir)
	set_process(true)
	get_tree().create_timer(ESPERA_DESPEJAR_S).timeout.connect(_despejar_camara)


## La noche fija con lluvia: el ciclo se monta a la fuerza y la hora se para. Con el Canouro vencido, amanece (y la lluvia calla).
func _noche_o_dia() -> void:
	CicloDia3D.montar(m, true)
	_duracion_previa = CicloDia3D.DURACION_DIA_S
	_hora_previa = CicloDia3D.HORA
	CicloDia3D.DURACION_DIA_S = 0.0
	CicloDia3D.HORA = HORA_AMANECER if Flags.i().tiene(HiloDemo.F_VENCIDO) else HORA_NOCHE


func _exit_tree() -> void:
	for mat in _despejados:
		(mat as ShaderMaterial).set_shader_parameter("cerca_camara", _despejados[mat])
	if _duracion_previa >= 0.0:
		CicloDia3D.DURACION_DIA_S = _duracion_previa
	if _en_escena and _jug != null and is_instance_valid(_jug) and _jug.has_method("bloquear"):
		_jug.call("bloquear", false)


# ---------------------------------------------------------------------------------------------------------------------- la cámara despejada

## 24/12: en la franja sur de las salas traídas, las copas quedaban pegadas a la cámara y tapaban la pantalla entera. Se desvanecen con el `cerca_camara` de Ocluso3D (lo que esté a
## menos de «distancia cámara-jugadora menos el margen»). Los materiales son compartidos: se devuelven a 0 al salir.
func _despejar_camara() -> void:
	var cam: Camera3D = m.get("_camara") as Camera3D
	if cam == null or _jug == null or not is_instance_valid(_jug):
		return
	var cerca: float = cam.global_position.distance_to(_jug.global_position) - MARGEN_CAMARA
	if cerca <= 0.0:
		return
	for obj in m.find_children("*", "GeometryInstance3D", true, false):
		var gi := obj as GeometryInstance3D
		var mats: Array = [gi.material_override]
		var malla: Mesh = null
		if gi is MeshInstance3D:
			malla = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			malla = (gi as MultiMeshInstance3D).multimesh.mesh
		if malla != null:
			for i in malla.get_surface_count():
				mats.append(malla.surface_get_material(i))
				if gi is MeshInstance3D:
					mats.append((gi as MeshInstance3D).get_surface_override_material(i))
		for mat in mats:
			var sm := mat as ShaderMaterial
			if sm != null and sm.shader != null and not _despejados.has(sm) and sm.shader.code.contains("cerca_camara"):
				_despejados[sm] = sm.get_shader_parameter("cerca_camara")
				sm.set_shader_parameter("cerca_camara", cerca)
	print("PuestoLeonardo: %d materiales se desvanecen a menos de %.1f u de la cámara" % [_despejados.size(), cerca])


# ---------------------------------------------------------------------------------------------------------------------- el tronco y la tensión

## Pone o quita el tronco de `a_bosque` según la flag (llega con la partida, después del `_ready`). Cerrado, sus casillas no se pisan y la salida no actúa.
func _tronco(cerrado: bool) -> void:
	if cerrado == (_nodo_tronco != null):
		return
	var salida: Node = m.find_child(HiloDemo.SALIDA_BOSQUE, true, false)
	if salida != null:
		(salida as Node3D).visible = not cerrado      # sin la losa de «por aquí se sale» bajo el tronco
		salida.set_process(not cerrado)
		salida.set_process_unhandled_input(not cerrado)
	if not cerrado:
		_nodo_tronco.queue_free()
		_nodo_tronco = null
		for c in CELDAS_TRONCO:
			Terreno3D.liberar_celda(c)
		return
	_nodo_tronco = Node3D.new()
	_nodo_tronco.name = "TroncoVuelta"
	m.add_child(_nodo_tronco)
	var res: PackedScene = load(PIEZA_TRONCO) as PackedScene
	for i in CELDAS_TRONCO.size():
		var c: Vector2i = CELDAS_TRONCO[i]
		var n: Node3D = res.instantiate() as Node3D
		for col in n.find_children("*", "CollisionObject3D", true, false):
			col.free()                                   # manda la casilla bloqueada
		n.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3(float(DX_TRONCO[i]), 0.0, 0.0)
		_nodo_tronco.add_child(n)
		Terreno3D.bloquear_celda_completa(c)


## ¿Toca este suceso? La primera vez de la partida y con el Canouro vivo; lo apunta.
func _suceso(id: String) -> bool:
	var f: Flags = Flags.i()
	if f.tiene(HiloDemo.F_VENCIDO) or f.tiene(F_TENSION + id):
		return false
	f.poner(F_TENSION + id)
	sucesos.append(id)
	return true


## Un sonido dentro de `seg` segundos en `pos`. Método atado: si se sale del nivel, la conexión muere con el nodo.
func _sonar_en(seg: float, nombre: String, pos: Vector3, db: float, tono: float = 0.0) -> void:
	get_tree().create_timer(seg).timeout.connect(_sonar.bind(nombre, pos, db, tono))


func _sonar(nombre: String, pos: Vector3, db: float, tono: float) -> void:
	Sfx.play_en(m, nombre, pos, tono, db)                # `m` es 3D: el sonido sale de ese sitio


## Al arrimarse al tronco, una vez por acercamiento: sin esto parece un muro invisible.
func _avisar_tronco() -> void:
	var cerca: bool = _nodo_tronco != null and _jug != null and is_instance_valid(_jug) and String(puesto.get("dentro")) == "" and ZONA_TRONCO.has_point(Terreno3D.celda_de(_jug.global_position))
	if cerca and not _aviso_tronco:
		puesto.call("decir", "Un tronco caído corta la senda.", 3.0)
	_aviso_tronco = cerca


## Los pasos de detrás: cada uno más cerca de donde esté ella en ese momento, y paran.
func _paso_detras(i: int) -> void:
	if _jug == null or not is_instance_valid(_jug):
		return
	var mira: Vector3 = _jug.call("mirada")
	mira.y = 0.0
	mira = mira.normalized()
	_sonar("paso", _jug.global_position - mira * (6.5 - 0.9 * float(i)), -11.0 + 1.6 * float(i), -0.15)


func _sondear_pasos() -> void:
	if _jug == null or String(puesto.get("dentro")) != "" or not ZONA_PASOS.has_point(Terreno3D.celda_de(_jug.global_position)):
		return
	if not _suceso("pasos"):
		return
	for i in 5:
		get_tree().create_timer(0.3 + 0.5 * float(i)).timeout.connect(_paso_detras.bind(i))


## Dos ojos quietos en la penumbra, entre las dos rocas. Solo ojos: al Canouro no se le ve hasta las vigas.
func _poner_ojos() -> void:
	_ojos = Node3D.new()
	_ojos.name = "OjosHondonada"
	_mat_ojos = StandardMaterial3D.new()
	_mat_ojos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_ojos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ojos.albedo_color = Color(0.95, 0.72, 0.22, 0.85)
	var bola := SphereMesh.new()
	bola.radius = 0.055
	bola.height = 0.08
	for sx in [-0.13, 0.13]:
		var o := MeshInstance3D.new()
		o.mesh = bola
		o.material_override = _mat_ojos
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.position.x = sx
		_ojos.add_child(o)
	m.add_child(_ojos)
	_ojos.global_position = Terreno3D.centro_de(CELDA_OJOS, Terreno3D.y_pies(CELDA_OJOS) + ALTO_OJOS)
	_t_ojos = DURA_OJOS_S


## El tiempo de los ojos solo corre con el juego en marcha: con la hoja abierta (pausa) esperan.
func _llevar_ojos(delta: float) -> void:
	if _ojos == null:
		return
	if _jug != null and _t_ojos > FUNDE_OJOS_S:
		var d: Vector3 = _jug.global_position - _ojos.global_position
		if Vector2(d.x, d.z).length() < CERCA_OJOS_U:
			_t_ojos = FUNDE_OJOS_S
	_t_ojos -= delta
	_mat_ojos.albedo_color.a = 0.85 * clampf(_t_ojos / FUNDE_OJOS_S, 0.0, 1.0)
	if _t_ojos <= 0.0:
		_ojos.queue_free()
		_ojos = null


# ---------------------------------------------------------------------------------------------------------------------- las hojas

func _poner_hojas() -> void:
	for d in HOJAS:
		var h := HojaLeonardo.new()
		h.name = String(d[0])
		h.poner(String(d[1]), String(d[2]), d[3])
		m.add_child(h)
		if String(d[4]) != "":
			puesto.call("poner_en_capa", h)            # dentro de una sala solo la ve su cámara
		_hojas[String(d[1])] = h
		h.cerrada.connect(_hoja_cerrada)
		h.leida.connect(_hoja_leida.bind(String(d[1])))
	(_hojas["ultima"] as HojaLeonardo).activar(Flags.i().tiene(FLAG_HOJA + "jornada5"))


## Los sucesos pequeños de las hojas (solo se oyen y se ven: no hay voces grabadas). Los de las hojas I a III son de la tensión del trayecto (una vez por partida); el de la V, una vez por sesión
## (con la partida cargada no se repite porque la flag ya estaba puesta al leerla).
func _hoja_leida(id: String) -> void:
	var pos: Vector3 = _jug.global_position if _jug != null else Vector3.ZERO
	match id:
		"jornada1":                                     # tres golpes secos a la izquierda
			if _suceso("golpes"):
				for i in 3:
					_sonar_en(0.7 + 0.5 * float(i), "golpe_sordo", pos + Vector3(-2.5, 0.0, 0.0), -4.0)
		"jornada2":                                     # madera que cruje ahí al lado
			if _suceso("crujido"):
				_sonar_en(0.9, "tronco_cruje", pos + Vector3(1.8, 0.0, -0.8), -6.0)
		"jornada3":                                     # una voz que sopla su nombre y, entre las rocas, dos ojos
			if _suceso("ojos"):
				_poner_ojos()
				_sonar_en(0.8, "respiradero_sopla", pos, -10.0)
				puesto.call("decir", "Leonardo…", 2.5)
		"jornada5":                                     # pasos que suben la escalera y una puerta (aviso: la última hoja aparece)
			if _sonaron.has(id):
				return
			_sonaron[id] = true
			for i in 5:
				_sonar_en(0.6 + 0.45 * float(i), "paso", pos, -14.0 + 2.0 * float(i), -0.15)
			_sonar_en(3.4, "puerta_cierra", pos, -6.0)
			(_hojas["ultima"] as HojaLeonardo).activar(true)
			puesto.call("decir", "Algo ha crujido junto al escritorio.", 4.0)


func _hoja_cerrada(id: String) -> void:
	if id == "ultima" and not Flags.i().tiene(HiloDemo.F_VIGAS):
		_cerro_ultima_t = ESPERA_TRAS_LEER_S


# ---------------------------------------------------------------------------------------------------------------------- refugio

func _al_entrar(sala: String) -> void:
	if _jug != null:
		_jug.set_meta("fraga_bajo_techo", true)
	if sala == "cabana" and not Flags.i().tiene("fraga.puesto.refugio"):
		Flags.i().poner("fraga.puesto.refugio")
		if Misiones.i().existe("fraga_refugio") and Misiones.i().estado("fraga_refugio") != "completa":
			Misiones.i().objetivo_hecho("fraga_refugio", 0)
		puesto.call("decir", "Dentro no llueve. El hogar está encendido.", 4.0)
	# la partida cargada con la última hoja leída y sin vigas: la escena sale a los 1,5 s de estar dentro
	if sala == "cabana" and _cerro_ultima_t < 0.0 and Flags.i().tiene(FLAG_HOJA + "ultima") and not Flags.i().tiene(HiloDemo.F_VIGAS) and not _en_escena:
		_cerro_ultima_t = ESPERA_AL_CARGAR_S


func _al_salir(_sala: String) -> void:
	if _jug != null and is_instance_valid(_jug) and puesto.get("dentro") == "":
		_jug.remove_meta("fraga_bajo_techo")


# ---------------------------------------------------------------------------------------------------------------------- bucle

func _process(delta: float) -> void:
	_t_sondeo += delta
	if _t_sondeo >= PERIODO_SONDEO_S:
		_t_sondeo = 0.0
		_sondear()
	_llevar_ojos(delta)
	if _cerro_ultima_t >= 0.0 and not _en_escena:
		_cerro_ultima_t -= delta
		if _cerro_ultima_t < 0.0 and puesto.get("dentro") == "cabana":
			_cerro_ultima_t = -1.0
			_escena_vigas()
		elif _cerro_ultima_t < 0.0:
			_cerro_ultima_t = ESPERA_AL_CARGAR_S         # aún no está dentro: se reintenta
	if _en_escena:
		_t_escena += delta
		if _t_escena > TOPE_ESCENA_S:
			push_warning("PuestoLeonardo: la escena de las vigas pasó de %.0f s; se salta al final" % TOPE_ESCENA_S)
			_abortada = true
			_terminar()
		else:
			_llevar_camara()


## Las flags llegan con la partida (después del `_ready`): se reflejan cada 0,1 s.
func _sondear() -> void:
	_tronco(not Flags.i().tiene(HiloDemo.F_VENCIDO))
	if not Flags.i().tiene(HiloDemo.F_VENCIDO):
		_sondear_pasos()
	_avisar_tronco()
	var f: Flags = Flags.i()
	var vigas: bool = f.tiene(HiloDemo.F_VIGAS)
	if vigas and not _en_escena:
		if not _restos_puestos:
			_restos()
		puesto.set("hogar_abierto", true)
	elif not vigas:
		puesto.set("hogar_abierto", false)
	var ultima: HojaLeonardo = _hojas["ultima"] as HojaLeonardo
	if f.tiene(FLAG_HOJA + "jornada5") and not ultima.activa:
		ultima.activar(true)
	if f.tiene(HiloDemo.F_VENCIDO):
		if CicloDia3D.HORA != HORA_AMANECER and CicloDia3D.DURACION_DIA_S == 0.0:
			CicloDia3D.HORA = HORA_AMANECER
		_dia_en_la_casa()


## Con el Canouro vencido amanece: la casa también se ilumina y la lluvia deja de caer.
func _dia_en_la_casa() -> void:
	var fraga: Node = m.get_node_or_null("Fraga")
	if fraga != null and fraga.get("lluvia") != null:
		(fraga.get("lluvia") as GPUParticles3D).visible = false
	var e: Environment = puesto.call("entorno_de", "cabana") as Environment
	if e != null:
		e.ambient_light_color = Color(0.72, 0.66, 0.58)
		e.ambient_light_energy = 0.8


# ---------------------------------------------------------------------------------------------------------------------- las vigas

## Dos vigas bajo el techo de la casa (solo se ven con la cámara de la sala).
func _montar_vigas() -> void:
	var sala: Node3D = puesto.call("nodo_sala", "cabana") as Node3D
	var mat: Material = load("res://arte/suelo_meshy/madera_torre_sumicio.tres") as Material
	for i in VIGAS_Z.size():
		var v := MeshInstance3D.new()
		v.name = "Viga%d" % i
		var caja := BoxMesh.new()
		caja.size = Vector3(VIGA_LARGO, VIGA_GROSOR, VIGA_GROSOR)
		v.mesh = caja
		v.material_override = mat
		v.position = Vector3(0.0, ALTO_VIGAS, float(VIGAS_Z[i]))
		sala.add_child(v)
		puesto.call("poner_en_capa", v)


## Lo que queda cuando las vigas ya pasaron: vela, farol y fuego apagados, hogar abierto, sin Canouro.
func _restos() -> void:
	_restos_puestos = true
	var sala: Node3D = puesto.call("nodo_sala", "cabana") as Node3D
	for n in ["LuzVela", "Farol", "LuzHogar"]:
		var l: Light3D = sala.get_node_or_null(n) as Light3D
		if l != null:
			l.light_energy = 0.0
	_apagar_fuego(sala)
	var e: Environment = puesto.call("entorno_de", "cabana") as Environment
	if e != null and not Flags.i().tiene(HiloDemo.F_VENCIDO):
		e.ambient_light_energy = 0.75
	puesto.set("hogar_abierto", true)


func _apagar_fuego(sala: Node3D) -> void:
	var hogar: Node = sala.get_node_or_null("HogarEncendido")
	if hogar == null:
		return
	for v in hogar.find_children("*", "Vfx3D", true, false):
		(v as Node3D).visible = false
	var luz: Light3D = hogar.find_child("Luz", true, false) as Light3D
	if luz != null:
		luz.light_energy = 0.0


## El Canouro de las vigas: solo dibujo (sin colisión, sin IA, sin grupo de enemigos). Como `_crear_jefe` de `pt_canouro_jefe.gd`.
func _crear_canouro(sala: Node3D) -> Node3D:
	var pj: Pj3D = Pj3D.new()
	sala.add_child(pj)
	if ResourceLoader.exists("res://arte/modelos/%s.glb" % MODELO_JEFE):
		pj.cargar(MODELO_JEFE)
		pj.set_alto(ALTO_JEFE)
		MarchaCuadrupedo3D.para(pj)
	else:
		pj.cargar("canouro")                              # sin el modelo propio (no está en git): el canouro normal, más grande
		pj.scale *= 2.2
	pj.position = POS_CANOURO
	pj.visible = false
	puesto.call("poner_en_capa", pj)
	return pj


func _escena_vigas() -> void:
	if _en_escena or Flags.i().tiene(HiloDemo.F_VIGAS) or _jug == null:
		return
	_en_escena = true
	_abortada = false
	_t_escena = 0.0
	var sala: Node3D = puesto.call("nodo_sala", "cabana") as Node3D
	var cam: Camera3D = puesto.call("camara_salas") as Camera3D
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanz != null and lanz.get("modo_lanzar") and lanz.has_method("_cancelar_modo"):
		lanz.call("_cancelar_modo")
	_jug.call("bloquear", true)
	puesto.set("ocupada", true)
	puesto.set("camara_libre", true)
	_cam_pos = cam.global_position
	_cam_foco = cam.global_position + cam.global_basis * Vector3(0.0, 0.0, -10.0)
	var foco0: Vector3 = _cam_foco
	var vela: Light3D = sala.get_node_or_null("LuzVela") as Light3D
	var farol: Light3D = sala.get_node_or_null("Farol") as Light3D
	var hogar_luz: Light3D = sala.get_node_or_null("LuzHogar") as Light3D
	var e: Environment = puesto.call("entorno_de", "cabana") as Environment
	# 0,0 · se apagan la vela y el farol
	var tw0: Tween = create_tween().set_parallel(true)
	if vela != null:
		tw0.tween_property(vela, "light_energy", 0.0, 0.3)
	if farol != null:
		tw0.tween_property(farol, "light_energy", 0.0, 0.3)
	Sfx.play_en(self, "siseo_apagado", _jug.global_position, 0.0, -6.0)
	if _jefe == null:
		_jefe = _crear_canouro(sala)
	if not await _espera(1.3): return
	Sfx.play_en(self, "tronco_cruje", sala.to_global(POS_CANOURO), 0.0, -4.0)         # 1,3
	if not await _espera(0.5): return
	var tw1: Tween = create_tween()                                                  # 1,8 · la cámara sube hacia la viga
	tw1.tween_property(self, "_cam_foco", sala.to_global(MIRA_CANOURO), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _espera(0.4): return
	_jefe.visible = true                                                             # 2,2 · asoma su silueta con una luz cálida débil
	if _jefe.has_method("jugar"):
		_jefe.call("jugar", CLIP_VIGA)
	var luz_jefe := OmniLight3D.new()
	luz_jefe.name = "LuzCanouro"
	luz_jefe.light_color = Color(1.0, 0.7, 0.4)
	luz_jefe.light_energy = 0.7
	luz_jefe.omni_range = 3.0
	luz_jefe.light_cull_mask = 1 << (CAPA_SALAS - 1)
	luz_jefe.position = POS_CANOURO + Vector3(0.0, -0.5, 0.6)
	sala.add_child(luz_jefe)
	if not await _espera(1.4): return
	Sfx.play_en(self, "respiradero_sopla", sala.to_global(POS_CANOURO), 0.0, -10.0)  # 3,6
	puesto.call("decir", "Leonardo…", 2.0)
	if not await _espera(1.8): return
	if _jefe.has_method("jugar"):                                                    # 5,4 · salta al hogar
		_jefe.call("jugar", CLIP_SALTO, true)
	var tw2: Tween = create_tween().set_parallel(true)
	tw2.tween_property(_jefe, "position:x", POS_SALTO.x, 0.55)
	tw2.tween_property(_jefe, "position:z", POS_SALTO.z, 0.55)
	var arco: Tween = create_tween()
	arco.tween_property(_jefe, "position:y", POS_CANOURO.y + 0.7, 0.2).set_ease(Tween.EASE_OUT)
	arco.tween_property(_jefe, "position:y", POS_SALTO.y, 0.35).set_ease(Tween.EASE_IN)
	if not await _espera(0.55): return
	Sfx.play_en(self, "golpe_sordo", sala.to_global(POS_SALTO), 0.0, -2.0)
	if not await _espera(0.55): return                                               # 6,1 · se mete en el hogar
	var tw3: Tween = create_tween().set_parallel(true)
	tw3.tween_property(_jefe, "position", POS_HOGAR, 0.45)
	tw3.tween_property(_jefe, "scale", _jefe.scale * 0.6, 0.45)
	if not await _espera(0.4): return                                                # 6,5 · el fuego muere
	_jefe.visible = false
	luz_jefe.queue_free()
	var tw4: Tween = create_tween().set_parallel(true)
	if hogar_luz != null:
		tw4.tween_property(hogar_luz, "light_energy", 0.0, 0.5)
	if e != null:
		tw4.tween_property(e, "ambient_light_energy", 0.75, 0.5)
	_apagar_fuego(sala)
	Sfx.play_en(self, "siseo_apagado", sala.to_global(POS_SALTO), 0.0, -4.0)
	if not await _espera(0.7): return                                                # 7,2 · la cámara vuelve
	var tw5: Tween = create_tween()
	tw5.tween_property(self, "_cam_foco", foco0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _espera(0.8): return                                                # 8,0 · fin
	_terminar()


func _espera(s: float) -> bool:
	await get_tree().create_timer(s).timeout
	return not _abortada and is_inside_tree()


## El final de la escena (o su salto por el seguro de 12 s): flag, hogar abierto, control devuelto y autoguardado.
func _terminar() -> void:
	if not _en_escena:
		return
	_en_escena = false
	if _jefe != null:
		_jefe.visible = false
	var luz: Node = (puesto.call("nodo_sala", "cabana") as Node).get_node_or_null("LuzCanouro")
	if luz != null:
		luz.queue_free()
	_restos()
	Flags.i().poner(HiloDemo.F_VIGAS)
	puesto.set("hogar_abierto", true)
	puesto.set("ocupada", false)
	puesto.set("camara_libre", false)
	if _jug != null and is_instance_valid(_jug):
		_jug.call("bloquear", false)
	Partida.autoguardar(get_tree(), "canouro_vigas")
	puesto.call("decir", "El fuego se ha apagado. Detrás de la ceniza, el hogar sigue hacia abajo.", 5.0)


## Mientras manda la escena, la cámara de la sala va a `_cam_pos` mirando a `_cam_foco`.
func _llevar_camara() -> void:
	var cam: Camera3D = puesto.call("camara_salas") as Camera3D
	if cam == null:
		return
	cam.global_position = _cam_pos
	cam.look_at(_cam_foco, Vector3.UP)
