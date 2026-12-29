@abstract
# ElementalJefe, capa 9 de 10: barrido de ramas: aviso, animación, rama y daño.
extends "res://enemigos/elemental/elemental_aliento.gd"

# Barrido de ramas. El abanico queda fijo al preparar el golpe. La punta
# recorre los mismos ángulos que la prueba de daño, incluso con pocos FPS.
const RADIO_BARRIDO := 5.5

const ANGULO_BARRIDO := 0.68

const PREPARAR_BARRIDO := 1.15

const PASADA := 0.48

const FIN_BARRIDO := 2.25

const RECARGA_BARRIDO := 6.5

var _cd_barrido := 0.0

var _id_barrido := -1

var _tiempo_barrido := 0.0

var _frente_barrido := Vector3.ZERO

var _base_barrido := Vector3.ZERO

var _toco_jugadora := false

var _rama: Node3D

var _abanico: MeshInstance3D

var rotas_barrido := 0

var _rotas_antes := 0

## Solo las casillas bloqueadas por sus propios brotes son transparentes
## para el jefe. La colisión y el recorrido de los proyectiles se mantienen.
func ve_tras_raices(p: Vector3) -> bool:
	if _c._dist(p) > RADIO_BARRIDO:
		return false
	var propias: Dictionary = {}
	for v in _c._vides:
		if not is_instance_valid(v) or v.fase != Enredadera3D.Fase.VIVA:
			continue
		for enlace in v.get_children():
			if enlace is Combate3D.EnlaceEnredadera and enlace._bloqueando:
				propias[enlace.celda] = true
	return not propias.is_empty() and Terreno3D.linea_libre(_c.position, p, propias)

func puede_barrer(dist: float) -> bool:
	if _cd_barrido > 0.0 or _c._descanso > 0.0 or _c._ataque > 0.0 or dist > RADIO_BARRIDO or dist < 0.2:
		return false
	if estado != Modo.LIBRE or de_rodillas() or _c._t_raices > 0.0 or columna_que_la_esconde() != null:
		return false
	for v in _c._vides:
		if is_instance_valid(v) and v.fase == Enredadera3D.Fase.VIVA:
			return true
	return false

func _dir_barrido(a: float) -> Vector3:
	return _frente_barrido.rotated(Vector3.UP, a)

func iniciar_barrido() -> void:
	_parar_pesado()
	_c.moviendo = 0
	_c._carga = 0.0
	_c._ataque_id += 1
	_id_barrido = _c._ataque_id
	_c._ataque = FIN_BARRIDO
	_c._t_anim = FIN_BARRIDO
	_c._descanso = FIN_BARRIDO + 0.65
	_c._cd_raices = maxf(_c._cd_raices, FIN_BARRIDO + 0.4)
	_c.anim_orden = ""
	_frente_barrido = Vector3(_c.mirada.x, 0, _c.mirada.z).normalized()
	_base_barrido = _c.global_position
	_tiempo_barrido = 0.0
	_toco_jugadora = false
	_rotas_antes = rotas_barrido
	_cd_barrido = RECARGA_BARRIDO
	_c.pj.mirar(_frente_barrido, 1.0)
	Combate3D.flotante(_c.mundo, _base_barrido + Vector3.UP * 1.65, "¡Barrido!", Color(1.0, 0.75, 0.32), 1.3)
	Sfx.play_en(_c, "elemental_aviso", _base_barrido, 0.0, -4.0)
	_animar_barrido()
	_dibujar_barrido()
	_colocar_rama(0.0)
	PlayLog.event("xiganton_barrido", {"fase": fase})

func _animar_barrido() -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	if not ap.has_animation("Elem_Barrido"):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk, base, 0.0, 0.0, 0.0)
		var claves := [[0.0, guardia]]
		# La cadera baja con los pies fijos. El torso carga hacia la izquierda
		# y la muñeca describe el arco, con el codo por detrás.
		for par in [[0.68, 1.27], [PREPARAR_BARRIDO, ANGULO_BARRIDO], [PREPARAR_BARRIDO + PASADA * 0.5, 0.0], [PREPARAR_BARRIDO + PASADA, -ANGULO_BARRIDO], [1.77, -0.83]]:
			var a := float(par[1])
			var pose := _pose_guardia(sk, base, -0.12, 16.0, -0.04)
			PosesElemental.girar(sk, pose, "mixamorig_Spine", Vector3.UP, rad_to_deg(a)*1.12 - 23.0)
			PosesElemental.girar(sk, pose, "mixamorig_Head", Vector3.UP, -rad_to_deg(a)*0.63)
			_plantar(sk,pose,"Right",Vector3(-0.65,1.02,0.72 if a>0.1 else -0.30),Vector3(-0.65,-0.21,-0.4),Vector3(-0.35,0.02,0.75))
			var radial := Vector3(sin(a), 0, cos(a))
			_plantar(sk, pose, "Left", radial * 0.98 + Vector3.UP * (0.44+0.28*smoothstep(0.68,1.27,a)), Vector3(0.79, 0.35, -0.3), radial)
			claves.append([par[0], pose])
		claves.append([FIN_BARRIDO, guardia])
		ap.get_animation_library("").add_animation("Elem_Barrido", PosesElemental.clip_de_claves(sk, claves, 0.06))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("atacar_barrido", "Elem_Barrido", {"bucle": Animation.LOOP_NONE, "mezcla": 0.16, "reiniciar": true})
	_c.pj.animacion_actual = "barrido"

func _dibujar_barrido() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, i / 32.0))
		var b := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, (i + 1) / 32.0))
		var r := RADIO_BARRIDO - 0.10
		# 27/12 (R6): el barrido atraviesa la guardia: el morado de «imparable» (antes naranja, como lo que se puede parar).
		st.set_color(Color(AvisoAtaque3D.COLOR_IMPARABLE, 0.22))
		for p in [Vector3.ZERO, a * r, b * r]:
			st.add_vertex(p)
		st.set_color(Color(AvisoAtaque3D.COLOR_IMPARABLE, 0.95))
		for p in [a*r, a*RADIO_BARRIDO, b*r, b*r, a*RADIO_BARRIDO, b*RADIO_BARRIDO]:
			st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true                  # 27/12 (R6): para que se vea el mismo morado que el de los avisos (su shader lo toma como sRGB)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_abanico = MeshInstance3D.new()
	_abanico.mesh = st.commit()
	_abanico.material_override = m
	_abanico.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_c.add_child(_abanico)
	_abanico.global_position = _base_barrido + Vector3.UP * 0.16
	_estela = Trazos.new()
	_c.add_child(_estela)
	_estela.global_position = _base_barrido
	_estela.rotation.y = atan2(_frente_barrido.x,_frente_barrido.z)
	_rama = Node3D.new()
	_c.add_child(_rama)
	var corteza := ShaderMaterial.new()
	corteza.shader = _shader_rama()                # 22/12/2026: un Shader compartido y un material por ataque (antes un Shader nuevo, y su compilación, en cada barrido)
	TiranteEnredadera3D.vestir_madera(corteza)
	# Espolones y horqueta terminal, en el espacio de la rama (Z de 0 a 1).
	for tramo in [[Vector3.ZERO, Vector3(0.06,0.10,0.54),0.28,0.19],
			[Vector3(0.06,0.10,0.54),Vector3(0,0,1),0.20,0.085],
			[Vector3(0.06,0.1,0.53),Vector3(0.44,0.28,0.87),0.105,0.015],
			[Vector3(0.02,0.04,0.78),Vector3(-0.41,0.22,0.96),0.09,0.012],
			[Vector3(0.03,0.06,0.33),Vector3(-0.27,0.36,0.49),0.085,0.01]]:
		var palo := CylinderMesh.new()
		palo.bottom_radius = tramo[2]
		palo.top_radius = tramo[3]
		palo.height = 1.0
		palo.radial_segments = 40
		palo.rings = 32
		var mi := MeshInstance3D.new()
		mi.mesh = palo
		mi.material_override = corteza
		_rama.add_child(mi)
		mi.set_meta("tramo", tramo)

func _colocar_rama(k: float) -> void:
	var mano: Variant = _c.pj.hueso_ahora("mixamorig_LeftHand")
	var dir := _dir_barrido(lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, k))
	var inicio := _c.global_position + dir + Vector3.UP
	if mano is Transform3D:
		inicio = mano.origin
	var punta := _base_barrido + dir * RADIO_BARRIDO + Vector3.UP * 0.42
	var eje := punta - inicio
	var x := Vector3.UP.cross(eje).normalized()
	var y := eje.normalized().cross(x)
	var largo := smoothstep(0.12, 0.98, _tiempo_barrido) * (1.0 - smoothstep(1.68, 2.16, _tiempo_barrido))
	_rama.visible = largo > 0.01
	if _rama.visible:
		_rama.global_transform = Transform3D(Basis(x, y, eje.normalized()), inicio)
		var proporcion := Vector3(largo, largo, eje.length() * largo)
		for mi in _rama.get_children():
			var tramo: Array = mi.get_meta("tramo")
			var u: Vector3 = tramo[0] * proporcion
			var v: Vector3 = tramo[1] * proporcion
			var eje_local := v - u
			var base := Basis(Quaternion(Vector3.UP, eje_local.normalized()))
			mi.transform = Transform3D(base.scaled_local(Vector3(largo, eje_local.length(), largo)), (u + v) * 0.5)

func _alcanza(p: Vector3, desde: float, hasta: float) -> bool:
	var v := p - _base_barrido
	if absf(v.y) > Terreno3D.ALTO_NIVEL * 0.85:
		return false
	v.y = 0.0
	if v.length() > RADIO_BARRIDO:
		return false
	var a := _frente_barrido.signed_angle_to(v, Vector3.UP)
	return a <= desde + 0.001 and a >= hasta - 0.001

func _tick_barrido(delta: float) -> void:
	_cd_barrido = maxf(0.0, _cd_barrido - delta)
	if _id_barrido < 0:
		return
	if _id_barrido != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		cancelar_barrido()
		return
	var antes := _tiempo_barrido
	_tiempo_barrido += delta
	var k := clampf((_tiempo_barrido - PREPARAR_BARRIDO) / PASADA, 0.0, 1.0)
	_colocar_rama(k)
	_estela.barrer((_tiempo_barrido-PREPARAR_BARRIDO)/PASADA,RADIO_BARRIDO,ANGULO_BARRIDO)
	if antes < PREPARAR_BARRIDO + PASADA*0.42 and k >= 0.42:
		Trazos.saltar(_c, _base_barrido + _frente_barrido*4.25 + Vector3.UP*0.55, true)
	_abanico.visible = k < 1.0
	if antes < PREPARAR_BARRIDO and _tiempo_barrido >= PREPARAR_BARRIDO:
		Sfx3D.play(_c, "elemental_golpe_suelo", -5.0)
		sacudir(0.11)
	if k > 0.0 and antes < PREPARAR_BARRIDO + PASADA:
		var inicio := clampf((antes - PREPARAR_BARRIDO) / PASADA, 0.0, 1.0)
		var a := lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, inicio)
		var b := lerpf(ANGULO_BARRIDO, -ANGULO_BARRIDO, k)
		var jug := _c.jugador
		if not _toco_jugadora and is_instance_valid(jug) and not jug.muerto and _alcanza(jug.global_position,a,b):
			_toco_jugadora = true
			jug.recibir_dano(30.0, _base_barrido, true)
		for v in _c._vides:
			if not is_instance_valid(v) or v.fase != Enredadera3D.Fase.VIVA or not _alcanza(v.global_position,a,b):
				continue
			for hijo in v.get_children():
				if hijo is Combate3D.EnlaceEnredadera:
					hijo.liberar()
			Trazos.saltar(_c, v.global_position+Vector3.UP*0.42)
			v.deshacer()
			Sensacion3D.polvo(_c.mundo, v.global_position, 0.78)
			rotas_barrido += 1
			raices_quemadas += 1
		if k >= 1.0 and rotas_barrido > _rotas_antes:
			Combate3D.flotante(_c.mundo, _base_barrido + _frente_barrido * 2.2 + Vector3.UP, "Raíces %d/3" % raices_quemadas, Color(1.0, 0.78, 0.34), 1.2)
			PlayLog.event("xiganton_raices_rotas", {"rotas": rotas_barrido - _rotas_antes, "total": raices_quemadas})
	if _tiempo_barrido >= FIN_BARRIDO:
		cancelar_barrido()

func cancelar_barrido() -> void:
	_id_barrido = -1
	if is_instance_valid(_estela):
		_estela.queue_free()
	_estela = null
	if is_instance_valid(_rama):
		_rama.queue_free()
	if is_instance_valid(_abanico):
		_abanico.queue_free()
	_rama = null
	_abanico = null

static var _shader_rama_cache: Shader = null

## 22/12/2026: la corteza de la rama del barrido. Un solo Shader para todos los ataques (Godot trata cada `Shader.new()` como uno distinto y lo compila de nuevo: tirón en cada aviso).
static func _shader_rama() -> Shader:
	if _shader_rama_cache == null:
		_shader_rama_cache = Shader.new()
		_shader_rama_cache.code = "shader_type spatial;\n" + TiranteEnredadera3D.MADERA + """
		varying float fibra;
		void vertex(){
			float a = atan(VERTEX.z, VERTEX.x);
			float t = VERTEX.y + 0.5;
			fibra = 0.5 + 0.5*cos(5.0*a + 4.0*t+sin(t*9.0));
			VERTEX.xz *= 0.95 + 0.22*fibra + 0.09*sin(17.0*t+a);
			VERTEX.x += 0.047*sin(6.283*t);
			VERTEX.z += 0.038*sin(3.14159*t);
		}
		void fragment(){
			float nudo = sin(UV.y*26.0 + 1.8*fibra);
			vec3 nm;
			vec3 madera_rama = vetas(UV*vec2(1.0,1.8), nm);
			NORMAL_MAP = nm;
			ALBEDO = madera_rama * (0.72+0.49*fibra+0.045*nudo);
			EMISSION = madera_rama * (0.17+0.16*fibra);
			ROUGHNESS = 0.91;
		}"""
	return _shader_rama_cache
