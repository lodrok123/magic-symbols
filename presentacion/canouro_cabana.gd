extends Node3D
## 25/12/2026 · «EL CANOURO EN LA CABAÑA» (Pablo: «que dé una sensación más de terror, con una cámara más cercana»). Ocho planos, unos 20 s, con Espacio se omite.
## La idea: ella no lo sabe hasta el final; el jugador, sí. Láminas: docs/conceptos/bosque03_canouro/canouro_vigas/laminas.jpg. Sin voces: respiración, madera, latido y silencio.
## La monta `escenas/puesto_leonardo.gd`, colgada de la sala de la casa (todas las coordenadas son locales de la sala: x este, y arriba, z sur).
##   preparar(...) → la escena corre sola → `terminada`. `cerrar()` deja la sala, la cámara y a la jugadora como estaban (vale a medias: omitir, seguro, salir del nivel).
## `poner(t)` coloca TODO lo visible en el segundo `t` (lo usan las capturas); los sonidos van aparte, en SONIDOS.
signal terminada
signal muere_el_fuego

const Actor = preload("res://presentacion/canouro_actor.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
## En qué segundo empieza cada plano: llama, techo, garras, presa, baja, cara a cara, fauces, negro, hogar, fin.
const CORTES: Array = [0.0, 3.0, 6.0, 7.9, 9.9, 13.4, 17.0, 17.75, 18.9, 22.6]
const MARCA := Vector3(0.9, 0.0, -1.2)                            ## dónde está ella
const VIGA_Z: float = 1.0                                         ## la viga del sur solo existe en la escena: de diario taparía la cámara
const VIGA_ALTO: float = 3.0
const CAPA: int = 1 << 19
const NEGRO_FIN_S: float = 0.5
const COLGADO: Array = [["BackLeg.L", X, 78], ["BackLeg.R", X, 66], ["BackLowerLeg.L", X, -12], ["BackLowerLeg.R", X, -8],
	["FrontUpperLeg.L", X, -58], ["FrontUpperLeg.R", X, -40], ["FrontLowerLeg.L", X, -12], ["FrontLowerLeg.R", X, 18],
	["Tail1", X, 30], ["Tail3", X, 18]]
const CUELLO: Array = [["Neck1", X, -22], ["Neck2", X, -24], ["Neck3", X, -20], ["Head", X, -10]]
## [segundo, sonido, desde ("ella" | "techo" | "hogar"), tono, dB]
const SONIDOS: Array = [
	[1.55, "siseo_apagado", "ella", -0.1, -12.0], [2.35, "siseo_apagado", "ella", 0.0, -5.0],
	[3.5, "tronco_cruje", "techo", -0.25, -7.0], [4.5, "latido", "ella", 0.0, -12.0], [5.4, "latido", "ella", 0.0, -11.0],
	[6.15, "tronco_cruje", "techo", -0.35, -2.0], [7.0, "tronco_cruje", "techo", 0.1, -5.0],
	[8.2, "respiradero_sopla", "techo", -0.3, -12.0], [8.9, "latido", "ella", 0.0, -9.0], [9.6, "latido", "ella", 0.0, -8.0],
	[10.2, "tronco_cruje", "techo", -0.3, -8.0], [11.3, "respiradero_sopla", "techo", -0.15, -7.0], [12.0, "latido", "ella", 0.0, -7.0], [12.7, "latido", "ella", 0.0, -6.0],
	[14.0, "latido", "ella", 0.0, -5.0], [14.6, "respiradero_sopla", "techo", -0.45, -5.0], [14.9, "latido", "ella", 0.0, -4.0], [15.6, "latido", "ella", 0.0, -3.0], [16.1, "respiradero_sopla", "techo", -0.45, -3.0], [16.3, "latido", "ella", 0.0, -2.0],
	[17.72, "golpe_sordo", "ella", -0.3, 0.0],
	[19.0, "paso", "hogar", -0.3, -6.0], [19.6, "paso", "hogar", -0.3, -7.0], [20.4, "golpe_sordo", "hogar", -0.2, -5.0], [21.3, "siseo_apagado", "hogar", -0.1, -2.0]]
const T_RUGIDO: float = 17.05
const T_NOMBRE: float = 11.4                                      ## «Leonardo…»
const T_MUERE: float = 21.3

var t: float = -1.0
var corriendo: bool = false
var actor: Node3D = null
var sala: Node3D = null
var cam: Camera3D = null
var _jug: Node3D = null
var _pj: Node3D = null
var _ent: Environment = null
var _antes: Dictionary = {}
var _apagadas: Dictionary = {}                                    # luz de la sala → su energía
var _ropa: Array = []                                             # [malla, superficie (-1 = la malla), material de antes o si se veía, override de antes]
var _capas: Array[CanvasLayer] = []
var _hogar := OmniLight3D.new()
var _luna := SpotLight3D.new()
var _vela := OmniLight3D.new()
var _apoyo := OmniLight3D.new()                                   ## la que dibuja el detalle de cada plano
var _viga := MeshInstance3D.new()
var _polvo: GPUParticles3D = null
var _pavesas: GPUParticles3D = null
var _aliento: GPUParticles3D = null
var _hud := CanvasLayer.new()
var _negro := ColorRect.new()
var _franjas: Array[ColorRect] = []
var _rotulo := Label.new()
var _pista := Label.new()
var _foco := CameraAttributesPractical.new()
var _se_ve: bool = true
var _sonados: int = 0
var _rugio: bool = false
var _murio: bool = false
var _dicho: bool = false
var _cerrada: bool = false


func preparar(p_sala: Node3D, p_cam: Camera3D, jug: Node3D, entorno: Environment, mat_viga: Material, a_capa: Callable) -> void:
	sala = p_sala
	cam = p_cam
	_jug = jug
	_pj = jug.get("pj") as Node3D
	_ent = entorno
	_antes = {"cam": cam.global_transform, "fov": cam.fov, "near": cam.near, "attr": cam.attributes, "jug": _jug.global_position, "mira": _jug.call("mirada"),
		"amb": _ent.ambient_light_energy, "amb_c": _ent.ambient_light_color, "glow": _ent.glow_enabled, "fondo": _ent.background_color}
	for l in sala.find_children("*", "Light3D", true, false):
		_apagadas[l] = (l as Light3D).light_energy
	_viga.mesh = BoxMesh.new()
	(_viga.mesh as BoxMesh).size = Vector3(9.4, 0.26, 0.26)
	_viga.material_override = mat_viga
	_viga.position = Vector3(0.0, VIGA_ALTO, VIGA_Z)
	add_child(_viga)
	_polvo = _motas(90, 1.6, Color(0.62, 0.45, 0.28, 0.75), 0.022, Vector3(0.0, -2.2, 0.0), Vector3(0.7, 0.05, 0.16))
	_pavesas = _motas(70, 1.1, Color(1.0, 0.42, 0.08, 1.0), 0.03, Vector3(0.0, 1.6, 0.0), Vector3(0.35, 0.1, 0.25))
	_aliento = _motas(9, 0.8, Color(0.75, 0.82, 0.9, 0.055), 0.26, Vector3(0.0, 0.25, -0.5), Vector3(0.05, 0.03, 0.05))
	(_aliento.draw_pass_1 as QuadMesh).material.set("albedo_texture", VfxKit3D.mancha())
	actor = Actor.new()
	actor.set("tamano", Actor.Tamano.ANTES)                            # 27/12: el jefe pasó a ×1,9, pero los planos y las posturas de esta escena están medidos con el animal a ×1,7
	add_child(actor)
	actor.call("montar")
	a_capa.call(self)
	_luces()                                                      # después de cambiar de capa las mallas: al revés, Godot pierde la cuenta de qué ilumina cada una
	_vestir_ella()
	_montar_hud()
	_ent.glow_enabled = true                                      # solo aquí: los ojos y las brasas tienen halo
	_ent.glow_intensity = 0.5
	_ent.glow_bloom = 0.0
	_ent.glow_hdr_threshold = 1.2
	_ent.background_color = Color.BLACK
	cam.attributes = _foco
	cam.near = 0.03
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n != _hud and (n as CanvasLayer).visible:
			_capas.append(n)
			(n as CanvasLayer).hide()


func _luces() -> void:
	for l in [_hogar, _luna, _vela, _apoyo]:
		(l as Light3D).light_cull_mask = CAPA
		(l as Light3D).layers = CAPA                          # la cámara de las salas solo mira esa capa, también para las luces
		(l as Light3D).light_energy = 0.0
		add_child(l)
	_hogar.light_color = Color(1.0, 0.58, 0.28)
	_hogar.position = Vector3(-1.7, 0.55, -2.35)
	_hogar.omni_range = 9.0
	_hogar.shadow_enabled = true
	_vela.light_color = Color(1.0, 0.64, 0.28)
	_vela.position = Vector3(1.25, 0.95, -1.95)
	_vela.omni_range = 4.0
	_vela.shadow_enabled = true
	_apoyo.omni_range = 4.0
	_luna.light_color = Color(0.55, 0.68, 1.0)
	_luna.position = Vector3(3.6, 4.6, 3.4)
	_luna.spot_range = 14.0
	_luna.spot_angle = 55.0
	_luna.shadow_enabled = true
	_luna.look_at_from_position(_luna.global_position, sala.to_global(Vector3(0.0, 1.2, -0.4)))


func _motas(n: int, vida: float, color: Color, tam: float, gravedad: Vector3, caja: Vector3) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = vida
	g.emitting = false
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caja
	pm.gravity = gravedad
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.35
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	pm.color = color
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	rampa.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	pm.color_ramp = gt
	g.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = VfxKit3D.mancha()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	q.material = m
	g.draw_pass_1 = q
	add_child(g)
	return g


## Durante la escena a ella la dibuja la luz (su material de juego casi no tiene sombra: a oscuras parecía recortada). Mismas texturas; se devuelve al cerrar.
func _vestir_ella() -> void:
	for n in _pj.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_aabb().size.y < 0.02:       # la mancha de sombra a sus pies, no
			continue
		_ropa.append([mi, -1, mi.visible, mi.material_override])
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if not m is ShaderMaterial:
				continue
			var tex: Texture2D = Actor._textura(m)
			var n2 := StandardMaterial3D.new()
			n2.albedo_texture = tex
			if tex == null:
				for q in (m as ShaderMaterial).shader.get_shader_uniform_list():
					var v: Variant = (m as ShaderMaterial).get_shader_parameter(q["name"])
					if v is Color and String(q["name"]).contains("color"):
						n2.albedo_color = v
						break
			n2.roughness = 0.85
			n2.cull_mode = BaseMaterial3D.CULL_DISABLED if (m as ShaderMaterial).shader.code.contains("cull_disabled") else BaseMaterial3D.CULL_BACK
			_ropa.append([mi, i, mi.get_surface_override_material(i), null])
			mi.set_surface_override_material(i, n2)
		mi.material_override = null


func _montar_hud() -> void:
	_hud.layer = 70
	add_child(_hud)
	for i in 2:                                                    # franjas de cine
		var f := ColorRect.new()
		f.color = Color.BLACK
		_hud.add_child(f)
		_franjas.append(f)
	_negro.color = Color.BLACK
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_negro)
	for l in [_rotulo, _pista]:
		(l as Label).add_theme_color_override("font_color", Color("ecd6ad"))
		(l as Label).add_theme_constant_override("outline_size", 8)
		(l as Label).add_theme_color_override("font_outline_color", Color.BLACK)
		_hud.add_child(l)
	_rotulo.text = "Leonardo…"
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_size_override("font_size", 30)
	_pista.text = "Espacio   ·   Omitir"
	_pista.add_theme_font_size_override("font_size", 17)


func empezar() -> void:
	corriendo = true
	t = 0.0
	poner(0.0)


func _input(ev: InputEvent) -> void:
	if corriendo and ev is InputEventKey and (ev as InputEventKey).pressed and not ev.is_echo() and (ev as InputEventKey).keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_acabar()


func _process(delta: float) -> void:
	if not corriendo:
		return
	t += minf(delta, 0.1)                                          # un tirón de carga no se salta un plano
	if t >= float(CORTES[-1]):
		_acabar()
		return
	poner(t)
	_sonar()


func _acabar() -> void:
	if not corriendo:
		return
	corriendo = false
	if not _murio:
		_murio = true
		muere_el_fuego.emit()
	terminada.emit()


func _sonar() -> void:
	while _sonados < SONIDOS.size() and t >= float(SONIDOS[_sonados][0]):
		var s: Array = SONIDOS[_sonados]
		_sonados += 1
		var p: Vector3 = {"ella": MARCA + Y, "techo": Vector3(0.5, 2.6, 0.6), "hogar": Vector3(-1.7, 0.5, -2.4)}[s[2]]
		Sfx.play_en(self, String(s[1]), sala.to_global(p), float(s[3]), float(s[4]))
	if not _rugio and t >= T_RUGIDO:
		_rugio = true
		Sfx3D.play(actor, "jefe_rugido", 5.0, 0.8)
	if not _murio and t >= T_MUERE:
		_murio = true
		muere_el_fuego.emit()


# ---------------------------------------------------------------------------------------------------------------------- los planos

static func _s(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _mirar(desde: Vector3, a: Vector3, fov: float, ladeo: float = 0.0, enfoque: float = 0.0, desenfoque: float = 0.06) -> void:
	cam.global_position = sala.to_global(desde)
	cam.look_at(sala.to_global(a), Vector3.UP)
	cam.rotate_object_local(Z, deg_to_rad(ladeo))
	cam.fov = fov
	_foco.dof_blur_far_enabled = enfoque > 0.0
	_foco.dof_blur_far_distance = enfoque
	_foco.dof_blur_far_transition = 1.2
	_foco.dof_blur_amount = desenfoque


func _ella(clip: String, seg: float, yaw: float, se_ve: bool = true) -> void:
	_jug.global_position = sala.to_global(MARCA)
	_pj.global_position = _jug.global_position
	if se_ve != _se_ve:
		_se_ve = se_ve
		for r in _ropa:
			if int(r[1]) < 0 and is_instance_valid(r[0]):
				(r[0] as MeshInstance3D).visible = se_ve and bool(r[2])
	var d := Vector3(sin(deg_to_rad(yaw)), 0.0, cos(deg_to_rad(yaw)))
	_pj.call("mirar", d, 1.0)
	var arbol: AnimationTree = _pj.call("arbol") as AnimationTree
	if arbol != null and arbol.active:
		arbol.active = false
	var ap: AnimationPlayer = _pj.get("_ap") as AnimationPlayer
	if ap != null and ap.has_animation(clip):
		if ap.current_animation != clip:
			ap.play(clip)
			ap.speed_scale = 0.0
		ap.seek(minf(seg, ap.get_animation(clip).length - 0.02) if clip == "kim_asustarse" else fposmod(seg, ap.get_animation(clip).length), true)


func poner(seg: float) -> void:
	t = seg
	var i: int = 0
	while i < CORTES.size() - 2 and seg >= float(CORTES[i + 1]):
		i += 1
	var s: float = seg - float(CORTES[i])
	var u: float = clampf(s / (float(CORTES[i + 1]) - float(CORTES[i])), 0.0, 1.0)
	for l in _apagadas:
		(l as Light3D).light_energy = 0.0
	_ent.ambient_light_color = Color(0.42, 0.44, 0.52)
	_ent.ambient_light_energy = 0.10
	var llama: float = 0.92 + 0.10 * sin(seg * 11.0) * sin(seg * 4.3) + 0.05 * sin(seg * 23.0)
	_hogar.light_energy = 2.4 * llama
	_luna.light_energy = 1.2
	_vela.light_energy = 0.0
	_apoyo.light_energy = 0.0
	_apoyo.light_color = Color(1.0, 0.66, 0.40)
	_polvo.emitting = false
	_aliento.emitting = false
	_aliento.visible = i == 5
	_pavesas.emitting = false
	_viga.visible = true
	actor.visible = i != 0
	actor.call("ojos", 1.0)
	actor.call("claridad", 0.42)
	_negro.color.a = 0.0
	call("_plano_%d" % (i + 1), s, u, llama)
	_poner_hud(seg)


## 1 · LA LLAMA: primer plano de ella con la última hoja. La vela tiembla, se rehace, y se apaga.
func _plano_1(s: float, u: float, _ll: float) -> void:
	_ella("Idle", s, 180.0)
	var vive: float = 1.0 - 0.55 * _s(1.45, 1.6, s) * (1.0 - _s(1.7, 2.0, s)) - _s(2.3, 2.42, s)
	_vela.light_energy = maxf(vive, 0.0) * 1.5 * (0.9 + 0.12 * sin(s * 17.0) * sin(s * 5.0))
	_hogar.light_energy *= 0.32
	_luna.light_energy = 0.12
	_negro.color.a = 1.0 - _s(0.0, 0.5, s)
	_mirar(Vector3(1.62, 0.95, -2.25).lerp(Vector3(1.48, 0.94, -2.08), u), Vector3(0.84, 0.90, -1.15), 27.0, 0.0, 1.5, 0.12)


## 2 · EL TECHO RESPIRA: cae polvo; detrás de ella, en lo negro, se abren dos ojos.
func _plano_2(s: float, u: float, ll: float) -> void:
	_ella("Idle", 3.0 + s * 0.6, 180.0)
	_hogar.light_energy = 0.75 * ll
	_luna.light_energy = 0.10
	_polvo.position = Vector3(0.75, 2.9, -0.45)
	_polvo.emitting = s > 0.4 and s < 1.9
	actor.call("postura", "C13", 0.45 + 0.05 * sin(s * 1.5), [["Head", X, 14.0], ["Head", Z, -10.0 * _s(1.9, 2.8, s)]])
	actor.call("colocar", "Head", Vector3(0.14, 2.48 - 0.12 * u, 0.55 - 0.08 * u), 180.0, 12.0)
	actor.call("claridad", 0.03 + 0.24 * _s(1.5, 2.9, s))         # primero solo negro; luego los ojos; el cuerpo, apenas
	var guino: float = 1.0 - _s(2.15, 2.22, s) * (1.0 - _s(2.26, 2.36, s))
	actor.call("ojos", _s(1.35, 1.75, s) * guino)
	_mirar(Vector3(1.25, 0.66, -2.45), Vector3(0.66, 1.42, -0.2), 46.0 - 3.0 * u)


## 3 · LAS GARRAS: se cierran sobre la viga, la madera cede.
func _plano_3(s: float, u: float, ll: float) -> void:
	_ella("Idle", s, 180.0, false)
	_hogar.light_energy = 0.8 * ll
	_luna.light_energy = 2.2
	_apoyo.position = Vector3(-0.7, 2.95, -0.35)
	_apoyo.light_energy = 1.5 * ll
	var a: float = _s(0.0, 0.22, s)
	var b: float = _s(0.75, 1.0, s)
	actor.call("postura", "C13", 0.5, [["FrontLowerLeg.L", X, 4.0 * b], ["FrontUpperLeg.R", X, -26.0 * (1.0 - a)], ["FrontLowerLeg.R", X, 5.0 * b]])
	actor.call("colocar", "FrontLowerLeg.L", Vector3(0.35, 3.47 - 0.05 * b, 1.05), 180.0)
	_polvo.position = Vector3(0.35, 2.95, 0.88)
	_polvo.emitting = s > 0.15 and s < 1.4
	var temblor: float = 0.012 * (exp(-s * 6.0) + exp(-absf(s - 0.95) * 9.0))
	_mirar(Vector3(0.85 + temblor * sin(s * 70.0), 3.42 + temblor * sin(s * 91.0), -0.25 + 0.10 * u), Vector3(0.30, 3.20, 0.95), 31.0)


## 4 · LA PRESA: desde encima del animal; ella, pequeña y de espaldas.
func _plano_4(s: float, u: float, ll: float) -> void:
	_ella("Idle", 1.0 + s, 180.0)
	_hogar.light_energy = 3.0 * ll
	_luna.light_energy = 0.9
	actor.call("postura", "C13", 0.42 + 0.10 * u, [["Head", X, 10.0], ["Neck1", X, 7.0 * u]])
	actor.call("colocar", "Head", Vector3(0.55, 3.0 - 0.10 * u, 0.35 - 0.15 * u), 180.0, 25.0 + 4.0 * u)
	_mirar(Vector3(1.35, 3.95, 1.25).lerp(Vector3(1.30, 3.80, 1.05), u), Vector3(0.74, 0.65, -1.2), 40.0)


func _colgar(extra: Array, cuello: float, seg: float) -> void:
	actor.call("postura", "C01", 0.5 + 0.06 * sin(seg * 2.1), COLGADO + [["Tail2", Z, 9.0 * sin(seg * 1.3)], ["Tail5", Z, 14.0 * sin(seg * 1.3 - 0.8)]])
	actor.call("girar", CUELLO, cuello)
	actor.call("girar", extra)


## 5 · BAJA LA CABEZA: se descuelga por detrás de ella, boca abajo, sin prisa.
func _plano_5(s: float, u: float, ll: float) -> void:
	_ella("Idle", 2.0 + minf(s, 2.4) * 0.5, 180.0)
	_hogar.light_energy = 2.0 * ll
	_luna.light_energy = 1.9
	var k: float = 0.55 * _s(0.0, 1.5, s) + 0.45 * _s(1.7, 3.3, s)      # baja, se para, y sigue
	_colgar([["Neck1", Z, 5.0 * sin(s * 1.1)], ["Head", Z, -16.0 * _s(1.4, 2.6, s)]], 0.55 + 0.45 * k, s)
	actor.call("colocar", "BackLowerLeg.L", Vector3(0.45, 4.75 - 1.45 * k, 1.0 - 0.15 * k), 180.0, 86.0)
	_polvo.position = Vector3(0.5, 2.9, 0.95)
	_polvo.emitting = s < 0.9
	_mirar(Vector3(1.9, 0.75, -2.3).lerp(Vector3(1.72, 0.78, -2.12), u), Vector3(0.58, 1.38, 0.0), 46.0)


## 6 · CARA A CARA: ella se vuelve y lo tiene a un palmo. Respira, ladea la cabeza, enseña los dientes.
func _plano_6(s: float, u: float, ll: float) -> void:
	var vuelta: float = _s(0.25, 1.0, s)
	if s < 0.8:
		_ella("Idle", 3.2, 180.0 + 180.0 * vuelta)
	else:
		_ella("kim_asustarse", (s - 0.8) * 0.55, 180.0 + 180.0 * vuelta)
	_hogar.light_energy = 2.3 * ll
	_luna.light_energy = 2.4
	var resp: float = sin(maxf(s - 0.9, 0.0) * 4.2)
	_colgar([["Torso3", X, 2.0 * resp], ["Head", Z, 22.0 * _s(1.3, 2.6, s)], ["Jaw", X, 11.0 * _s(2.5, 3.5, s)]], 1.0, s)
	actor.call("colocar", "Head", Vector3(0.9, 1.10 + 0.012 * resp, 0.10 - 0.40 * _s(0.4, 3.2, s)), 180.0, 86.0)
	_aliento.position = actor.call("punto_de", "Head") + Vector3(0.0, -0.18, -0.42)
	_aliento.emitting = s > 1.0 and resp > 0.0
	_apoyo.light_color = Color(0.72, 0.86, 1.0)                   # lo que alumbran los ojos: a ella le da en la cara
	_apoyo.position = Vector3(1.15, 1.10, -0.86)
	_apoyo.light_energy = 0.22 * vuelta
	actor.call("claridad", 0.34)
	_mirar(Vector3(2.75, 0.84, -0.70).lerp(Vector3(2.35, 0.88, -0.92), _s(0.0, 1.0, u)), Vector3(0.9, 0.98, -0.54).lerp(Vector3(0.9, 0.98, -0.86), _s(0.0, 0.8, u)), 33.0)


## 7 · LAS FAUCES: a la cámara. Medio segundo.
func _plano_7(s: float, _u: float, ll: float) -> void:
	_ella("Idle", 0.0, 180.0, false)
	_hogar.light_energy = 1.0 * ll
	_luna.light_energy = 2.2
	_apoyo.position = Vector3(-0.1, 0.55, -1.75)
	_apoyo.light_energy = 1.7
	var a: float = _s(0.0, 0.20, s)
	var g: float = _s(0.18, 0.62, s)
	_colgar([["Head", X, -14.0 * a], ["Jaw", X, 40.0 * a]], 1.0, s)
	actor.call("colocar", "Head", Vector3(0.9, 1.05 + 0.03 * g, -0.40 - 0.62 * g * g), 180.0, 86.0)
	var tiembla: float = 0.02 * a
	_mirar(Vector3(0.97 + tiembla * sin(s * 83.0), 1.0 + tiembla * sin(s * 97.0), -1.75), Vector3(0.88, 1.10, -0.5), 42.0, 6.0 + 5.0 * a)


## 8 · NEGRO. Solo el silencio después del golpe.
func _plano_8(_s1: float, _u: float, _ll: float) -> void:
	_ella("Idle", 0.0, 180.0, false)
	actor.visible = false
	_negro.color.a = 1.0


## 9 · EL HOGAR: a ras de suelo. La silueta entra en el fuego, desaparece la cola y muere la última brasa.
func _plano_9(s: float, u: float, ll: float) -> void:
	_ella("Idle", 0.0, 180.0, false)
	var muere: float = _s(2.35, 2.75, s)
	_hogar.light_energy = 2.6 * ll * (1.0 - muere)
	_luna.light_energy = 0.55
	_viga.visible = false
	var k: float = _s(0.9, 2.3, s)
	actor.call("postura", "C10", s * 1.1, [["Neck1", X, 25.0 + 10.0 * k], ["Tail1", X, 12.0 - 30.0 * k]])
	var p: Vector3 = Vector3(-1.35, 1.0, -1.25).lerp(Vector3(-1.5, 0.85, -2.1), _s(0.0, 1.0, s)).lerp(Vector3(-1.7, -2.9, -2.75), k * k)
	actor.call("colocar", "Head", p, 172.0, 6.0 + 66.0 * _s(0.8, 1.7, s))
	actor.visible = s < 2.5
	_pavesas.position = Vector3(-1.7, 0.4, -2.55)
	_pavesas.emitting = s > 1.1 and s < 2.4
	_negro.color.a = _s(3.7 - NEGRO_FIN_S, 3.65, s) + (1.0 - _s(0.0, 0.25, s))
	_mirar(Vector3(0.35, 0.28, 1.3).lerp(Vector3(0.10, 0.28, 0.95), u), Vector3(-1.35, 0.92, -2.2), 42.0)


func _poner_hud(seg: float) -> void:
	var v: Vector2 = get_viewport().get_visible_rect().size
	var alto: float = maxf((v.y - v.x / 2.2) * 0.5, 0.0)
	for f in _franjas:
		f.size = Vector2(v.x, alto)
	_franjas[0].position = Vector2.ZERO
	_franjas[1].position = Vector2(0.0, v.y - alto)
	_rotulo.size = Vector2(v.x, 40.0)
	_rotulo.position = Vector2(0.0, v.y - alto + maxf((alto - 44.0) * 0.5, -60.0))
	_rotulo.modulate.a = _s(T_NOMBRE, T_NOMBRE + 0.6, seg) * (1.0 - _s(T_NOMBRE + 1.5, T_NOMBRE + 1.95, seg))
	_pista.position = Vector2(34.0, v.y - alto + maxf((alto - 26.0) * 0.5, -30.0))
	_pista.modulate.a = 0.55


# ---------------------------------------------------------------------------------------------------------------------- cerrar

## Deja todo como estaba. La jugadora vuelve a su sitio; las luces de la sala, con la energía de antes (quien la montó decide después cuáles se quedan apagadas).
func cerrar() -> void:
	if _cerrada or _antes.is_empty():
		return
	_cerrada = true
	corriendo = false
	if is_instance_valid(cam):
		cam.global_transform = _antes["cam"]
		cam.fov = _antes["fov"]
		cam.near = _antes["near"]
		cam.attributes = _antes["attr"]
	_ent.ambient_light_energy = _antes["amb"]
	_ent.ambient_light_color = _antes["amb_c"]
	_ent.glow_enabled = _antes["glow"]
	_ent.background_color = _antes["fondo"]
	for l in _apagadas:
		if is_instance_valid(l):
			(l as Light3D).light_energy = _apagadas[l]
	for c in _capas:
		if is_instance_valid(c):
			c.show()
	if is_instance_valid(_jug) and is_instance_valid(_pj):
		for r in _ropa:
			if not is_instance_valid(r[0]):
				continue
			if int(r[1]) < 0:
				(r[0] as MeshInstance3D).material_override = r[3]
				(r[0] as MeshInstance3D).visible = bool(r[2])
			else:
				(r[0] as MeshInstance3D).set_surface_override_material(int(r[1]), r[2])
		var ap: AnimationPlayer = _pj.get("_ap") as AnimationPlayer
		if ap != null:
			ap.stop()
			ap.speed_scale = 1.0
		var arbol: AnimationTree = _pj.call("arbol") as AnimationTree
		if arbol != null:
			arbol.active = true
		_jug.global_position = _antes["jug"]
		_pj.global_position = _antes["jug"]
		_jug.call("mirar_hacia", _antes["mira"])


func _exit_tree() -> void:
	cerrar()