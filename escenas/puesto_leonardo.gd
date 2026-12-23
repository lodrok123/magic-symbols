extends Node
## 22/12/2026 · EL PUESTO DE LEONARDO (hito 4 de la ruta de la demo). Cuelga de `PuestoLeonardo.tscn` junto al `PuestoGuardabosques` (las salas: casa, piso y vigía) y pone lo que es solo de este nivel:
##   · la NOCHE fija con lluvia (el ciclo del día se monta a la fuerza: el nivel no se llama «Bosque…»; se para la hora hasta vencer al Canouro);
##   · las seis HOJAS del diario de Leonardo (`HojaLeonardo`) y los sucesos de las hojas I, III y V (la II y la IV quedan cortadas en esta tanda);
##   · el refugio de la lluvia (dentro de una sala la Fraga no moja: meta `fraga_bajo_techo`);
##   · la ESCENA DE LAS VIGAS (la última hoja apaga la vela y el Canouro baja al hogar) y el hogar abierto (`HiloDemo.F_VIGAS`) para bajar a su guarida;
##   · los restos al volver (vigas ya vistas, o Canouro vencido: amanecer).
## Los huecos de los puzles (A-D) los llenan otros: aquí no hay ninguno y la ruta no depende de ellos. Las flags se SONDEAN cada 0,1 s porque la partida las carga después del `_ready`.

const FLAG_HOJA: String = "fraga.leonardo."          ## + jornada1..5 | ultima
const HOJAS: Array = [                                # [nodo, id, flag, casilla, sala ("" = fuera)]
	["hoja_1", "jornada1", "fraga.leonardo.jornada1", Vector2i(17, 30), ""],
	["hoja_2", "jornada2", "fraga.leonardo.jornada2", Vector2i(27, 14), ""],
	["hoja_3", "jornada3", "fraga.leonardo.jornada3", Vector2i(6, 16), ""],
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


func _ready() -> void:
	m = get_parent() as Node3D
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
	_jug = m.get("_jugador") as Node3D
	_noche_o_dia()
	_poner_hojas()
	_montar_vigas()
	puesto.connect("entro", _al_entrar)
	puesto.connect("salio", _al_salir)
	set_process(true)


## La noche fija con lluvia: el ciclo se monta a la fuerza y la hora se para. Con el Canouro vencido, amanece (y la lluvia calla).
func _noche_o_dia() -> void:
	CicloDia3D.montar(m, true)
	_duracion_previa = CicloDia3D.DURACION_DIA_S
	_hora_previa = CicloDia3D.HORA
	CicloDia3D.DURACION_DIA_S = 0.0
	CicloDia3D.HORA = HORA_AMANECER if Flags.i().tiene(HiloDemo.F_VENCIDO) else HORA_NOCHE


func _exit_tree() -> void:
	if _duracion_previa >= 0.0:
		CicloDia3D.DURACION_DIA_S = _duracion_previa
	if _en_escena and _jug != null and is_instance_valid(_jug) and _jug.has_method("bloquear"):
		_jug.call("bloquear", false)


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


## Los sucesos pequeños de las hojas (solo se oyen: no hay voces). Se hacen una vez por sesión; con la partida cargada no se repiten porque la flag ya estaba puesta al leerla.
func _hoja_leida(id: String) -> void:
	if _sonaron.has(id):
		return
	_sonaron[id] = true
	var pos: Vector3 = _jug.global_position if _jug != null else Vector3.ZERO
	match id:
		"jornada1":                                     # tres golpes secos a la izquierda
			for i in 3:
				get_tree().create_timer(0.7 + 0.5 * float(i)).timeout.connect(func() -> void: Sfx.play_en(self, "golpe_sordo", pos + Vector3(-2.5, 0.0, 0.0), 0.0, -4.0))
		"jornada3":                                     # una voz que sopla su nombre
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				Sfx.play_en(self, "respiradero_sopla", pos, 0.0, -10.0)
				puesto.call("decir", "Leonardo…", 2.5))
		"jornada5":                                     # pasos que suben la escalera y una puerta (aviso: la última hoja aparece)
			for i in 5:
				get_tree().create_timer(0.6 + 0.45 * float(i)).timeout.connect(func() -> void: Sfx.play_en(self, "paso", pos, -0.15, -14.0 + 2.0 * float(i)))
			get_tree().create_timer(3.4).timeout.connect(func() -> void: Sfx.play_en(self, "puerta_cierra", pos, 0.0, -6.0))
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
