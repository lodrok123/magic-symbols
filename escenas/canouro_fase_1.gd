extends "res://escenas/pt_canouro_jefe.gd"
## Sala independiente. No ejecuta las fases, los glifos ni el cierre de la demo.
const LIMITE := VIDA * 0.70
const EXPOSICION := 4.0
const DESCANSO := 6.0
const PASO := 3.6
const AVISO := 0.55
const ALCANCE := 1.75
const ANCHO := 0.92
var distancia_garra := 1.4
var alcance_garra := ALCANCE
var ancho_garra := ANCHO
var antorchas: Array[Reactivo3D] = []
var agotadas: Dictionary = {}
var halos: Dictionary = {}
var terminada := false
var _doble := false
var _series := 0
var _recupera := 0.0
var _frente := Vector3.ZERO

class Guardian extends Combate3D:
	var minimo: float
	var absorcion := 0
	func protegido() -> bool:
		return health <= minimo or (_cv2 != null and not _cv2.expuesto())

	func golpe(h: Hechizo, dir: Vector3) -> void:
		if protegido():
			if health > minimo and h != null and Materia.calienta(Materia.de(h)) and Time.get_ticks_msec() >= absorcion:
				absorcion = Time.get_ticks_msec() + 700
				texto("La niebla absorbe el fuego", Color(1.0, 0.68, 0.28), 0.32)
			return
		super.golpe(h, dir)

	func recibir_golpe_cuerpo(dir: Vector3, dano: float, fuerza: float, factor_escudo: float = 0.5) -> Dictionary:
		if protegido():
			return {"escudo": false, "dano": 0.0, "v0": 0.0, "roto": false}
		return super.recibir_golpe_cuerpo(dir, dano, fuerza, factor_escudo)

	func receive_damage(cantidad: float, nivel: int = 0) -> void:
		if not protegido():
			super.receive_damage(minf(cantidad, (health - minimo) / _cv2.mult_dano()), nivel)

func _equipar_jefe(pj: Pj3D, jug: Jugador3D) -> Combate3D:
	var guardian := Guardian.new()
	guardian.minimo = LIMITE
	return Combate3D.equipar(pj, _m, jug, jug.lanz, guardian)

func _preparar() -> void:
	_m.set("cp_elev", 54.0)
	_m.set("cp_dist", 13.5)
	jefe.ia_propia = _perseguir
	# Solo se tiñen los emisores de esta instancia. Las espirales reaparecen al disipar el velo.
	var velo := jefe._niebla
	if is_instance_valid(velo):
		for ojo in velo.ojos:
			ojo.scale = Vector3(2.4, 1.8, 2.4)
		if velo._mat_negro != null:
			velo._mat_negro.albedo_color = Color("372344")
		for emisor in velo.emisores:
			var humo := emisor.process_material as ParticleProcessMaterial
			var rampa := humo.color_ramp as GradientTexture1D
			rampa.gradient.colors = PackedColorArray([Color("31194900"), Color("40275cd9"), Color("70558abf"), Color("b8aeeb00")])
	jefe.sin_miedo_fuego = true
	for r in _m.get("_reactivos"):
		if r is Reactivo3D and r.tipo == "brasero":
			antorchas.append(r)
			r.encender_llama()
			var aro := MeshInstance3D.new()
			var anillo := TorusMesh.new()
			anillo.inner_radius = RADIO_ANTORCHA - 0.045
			anillo.outer_radius = RADIO_ANTORCHA
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.0, 0.67, 0.23, 0.55)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			aro.mesh = anillo
			aro.material_override = mat
			aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_m.add_child(aro)
			aro.global_position = r.global_position + Vector3.UP * 0.055
			halos[r] = aro
	_despertar()

func _physics_process(delta: float) -> void:
	if jefe == null:
		_crear_jefe()
		if jefe != null:
			_preparar()
		return
	if terminada or not is_instance_valid(jefe) or jefe.muerto:
		return
	presentacion.fijar_vida(jefe.health / VIDA)
	if jefe.health <= LIMITE + 0.001:
		terminada = true
		jefe.quieto = true
		for mat in _marcas:
			mat.set_shader_parameter("restante", 0.0)
		jefe._cancelar_ataque()
		_clip(CLIP_ATURDIDO, 1.0, 1.0, true)
		_como_idle()
		for r in antorchas:
			r.apagar_llama()
			halos[r].visible = false
		_hud.text = "Fase 1 superada   ·   70 % de vida   ·   Fin de la prueba"
		return
	var cv := jefe._cv2
	_recupera = maxf(0.0, _recupera - delta)
	en_luz = false
	for r in antorchas:
		if agotadas.has(r):
			agotadas[r] -= delta
			if agotadas[r] <= 0.0:
				agotadas.erase(r)
			elif r.is_lit:
				r.apagar_llama()
		if despierto and not cv.expuesto() and r.is_lit and _plano(jefe.position, r.global_position) <= RADIO_ANTORCHA:
			en_luz = true
			r.apagar_llama()
			agotadas[r] = DESCANSO
			_doble = false
			jefe._cancelar_ataque()
			cv.disipar()
			cv._t_niebla = EXPOSICION
			jefe.stun_timer = maxf(jefe.stun_timer, T_DESLUMBRADO)
		halos[r].visible = r.is_lit
	_rescoldos()
	_animaciones(delta, cv)
	for mat in _marcas:
		mat.set_shader_parameter("restante", clampf(cv._t_niebla / EXPOSICION, 0.0, 1.0) if cv.expuesto() else 0.0)
	for r in agotadas:
		r.get_node("Rescoldo").visible = false
	var ayuda := "Atráelo a un círculo de luz. Reaviva las brasas con fuego."
	if cv.expuesto():
		ayuda = "Sin niebla   ·   Ataca con fuego   %.1f s" % cv._t_niebla
	_hud.text = "I. Arrogancia   ·   " + ayuda

func _perseguir(delta: float, vel: float) -> bool:
	if not is_instance_valid(_jug) or _jug.muerto or terminada:
		jefe.moviendo = 0
		return true
	var dir := _jug.position - jefe.position
	dir.y = 0
	var distancia := dir.length()
	if distancia > 0.01:
		jefe.mirada = dir.normalized()
	if distancia > distancia_garra:
		_doble = false
		var ruta := jefe._dir_hacia(_jug.position, delta)
		jefe._cv2._andar(ruta, PASO * vel, delta, true)
	elif _recupera <= 0.0:
		_zarpazo()
	else:
		jefe.moviendo = 0
	return true

func _zarpazo() -> void:
	if _doble:
		_doble = false
	else:
		_series += 1
		_doble = _series % 3 == 0
	_frente = jefe.mirada
	jefe.moviendo = 0
	jefe._ataque = AVISO + 0.28
	_recupera = jefe._ataque + (0.0 if _doble else 0.75)
	jefe._ataque_id += 1
	jefe._golpe_pendiente = true
	jefe.anim_orden = ""
	var velocidad := _duracion(CLIP_ZARPAZO) * MOMENTO_ZARPAZO / (AVISO * jefe.ritmo())
	_clip(CLIP_ZARPAZO, jefe._ataque, velocidad)
	jefe._aviso = AvisoAtaque3D.rectangulo(_m, jefe.position, _frente, alcance_garra, ancho_garra, AVISO, jefe, 0.0)
	get_tree().create_timer(AVISO, false, true).timeout.connect(jefe._efecto_ataque.bind(jefe._ataque_id, _impacto))

func _impacto() -> void:
	if terminada or jefe.muerto or _jug.muerto or jefe.stun_timer > 0.0 or jefe.interrupcion > 0.0:
		return
	var rel := _jug.position - jefe.position
	var avance := rel.dot(_frente)
	if avance >= 0.0 and avance <= alcance_garra and absf(rel.dot(_frente.cross(Vector3.UP))) <= ancho_garra and absf(rel.y) < Terreno3D.ALTO_NIVEL * 0.9:
		_jug.recibir_dano(CanouroV2.DANO_MORDISCO, jefe.position)
