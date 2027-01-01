# ElementalJefe, capa 10 de 10: raíces quemadas: brasas, rodillas, núcleo y las enredaderas como defensa.
extends "res://enemigos/elemental/elemental_barrido.gd"

## Cada raíz entrega una brasa al pecho. Solo cuentan las llegadas.
const T_VIAJE := 0.85

const T_CAIDA := 0.45

const T_NUCLEO := 5.0

const DANO_NUCLEO := 1.0 / 3.0

const RESISTENCIA_FUEGO := 0.1

const TOPE_CORTEZA := 5.0

func al_arder_enredadera(vid: Enredadera3D) -> void:
	if de_rodillas() or raices_quemadas + _brasas.size() >= RAICES_NUCLEO:
		return
	var id := vid.get_instance_id()
	var hilo: TiranteEnredadera3D = _c._tirantes.get(id)
	_c._tirantes.erase(id)
	if not is_instance_valid(hilo):
		hilo = TiranteEnredadera3D.crear(_c.mundo, vid, _c)
	hilo.t = 0.0
	hilo.prender()
	_brasas.append(hilo)

func de_rodillas() -> bool:
	return _caida > 0.0

func acierta_nucleo(h: Hechizo, dir: Vector3) -> bool:
	if not is_instance_valid(_nucleo) or h.elemento != "fuego" or not h.proyectil or int(h.glifos.get("flecha", 0)) < 1:
		return false
	return -Vector3(dir.x, 0, dir.z).normalized().dot(_c.mirada) > 0.5

## Solo se consume al resolver el impacto, nunca al previsualizar la trayectoria.
func herir_nucleo() -> void:
	heridas += 1
	# El golpe letal conserva el núcleo hasta que se apague.
	_caida = minf(_caida, 0.85)
	_c.stun_timer = _caida
	PlayLog.event("xiganton_nucleo", {"heridas": heridas})

func limite_cura() -> float:
	if fase == 3:
		return _c.health
	return maxf(0.0, _c.vida_max - heridas * ceilf(_c.vida_max * DANO_NUCLEO))

func _tick_raices(delta: float) -> void:
	if de_rodillas():
		var antes := _caida
		_caida = maxf(0.0, _caida - delta)
		if _caida <= 0.0:
			_cerrar_nucleo()
			_c._cd_conjuro = 3.0
			_cd_aliento = maxf(_cd_aliento, 2.0)
			return
		_c.stun_timer = maxf(_c.stun_timer, _caida)
		if antes > T_NUCLEO and _caida <= T_NUCLEO:
			sacudir(0.16)
			Sensacion3D.polvo(_c.mundo, _c.position, POLVO_APARICION)
			_c.texto_grande("¡Núcleo! Fuego + flecha", Combate3D.COLORES["fuego"])
			_mostrar_nucleo()
		if is_instance_valid(_nucleo):
			var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
			if pecho is Transform3D:
				_nucleo.global_position = (pecho as Transform3D).origin + _c.mirada * (_c.altura * 0.16)
			_nucleo.scale = Vector3.ONE * (1.0 + 0.12 * sin(_caida * 9.0))
		return
	var previas := raices_quemadas
	for i in range(_brasas.size() - 1, -1, -1):
		var hilo := _brasas[i]
		if not is_instance_valid(hilo):
			_brasas.remove_at(i)
			continue
		hilo.avanzar_fuego(minf(1.0, (hilo.t + delta) / T_VIAJE))
		hilo.t += delta
		if hilo.t >= T_VIAJE:
			_brasas.remove_at(i)
			hilo.queue_free()
			raices_quemadas += 1
	if raices_quemadas >= RAICES_NUCLEO:
		if _id_barrido < 0 or _tiempo_barrido >= PREPARAR_BARRIDO + PASADA:
			_caer()
	elif previas != raices_quemadas:
		_c.texto("Raíces %d/3" % raices_quemadas, Combate3D.COLORES["fuego"], 0.3)

func _caer() -> void:
	_retirar_plantadas()
	_cancelar_siembra()
	_abandonar("raíces")
	_parar_pesado()
	_c._cancelar_ataque()
	_c._cancelar_raices()
	_c._t_conjuro = 0.0
	_c._t_anim = 0.0
	_c.anim_orden = ""
	_caida = T_CAIDA + T_NUCLEO
	_c._aturdido_v2 = true
	_c._aturdir(_caida)
	PlayLog.event("xiganton_rodillas", {"fase": fase})
	if is_instance_valid(_c.jugador):
		var frente: Vector3 = _c.jugador.position - _c.position
		frente.y = 0.0
		if frente.length_squared() > 0.01:
			_c.mirada = frente.normalized()
			_c.pj.mirar(_c.mirada, 1.0)
	_pose_rodillas()

func _pose_rodillas(final: bool = false) -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		_c.pj.jugar("idle")
		return
	var clip := "Elem_Derrumbe" if final else "Elem_Rodillas"
	if not ap.has_animation(clip):
		var p := PosesElemental.muestrear(sk, ap.get_animation(POSE_BASE_CLIP), POSE_BASE_T)
		for lado in ["Left", "Right"]:
			var prefijo := "mixamorig_%s" % lado
			var signo := 1.0 if lado == "Left" else -1.0
			PosesElemental.apuntar(sk, p, prefijo + "UpLeg", prefijo + "Leg", Vector3(0.22 * signo, -1, 0.55))
			PosesElemental.apuntar(sk, p, prefijo + "Leg", prefijo + "Foot", Vector3(0, 0.06, -1))
		PosesElemental.subir_cadera(p, 0.09 - PosesElemental.posicion(sk, p, "mixamorig_LeftLeg").y)
		PosesElemental.girar(sk, p, "mixamorig_Spine", Vector3.RIGHT, 15.0)
		_brazos(sk, p, Vector3(0.48, PUNO_SUELO_Y, 0.45), false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		if final:
			PosesElemental.girar(sk, p, "mixamorig_Spine1", Vector3.RIGHT, 11.0)
			PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.RIGHT, 24.0)
			PosesElemental.girar(sk, p, "mixamorig_Head", Vector3.BACK, -7.0)
		ap.get_animation_library("").add_animation(clip, PosesElemental.animacion(sk, p, 2.2, 0.0 if final else 1.5))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("idle_derrumbe" if final else "idle_rodillas", clip, {"mezcla": 0.64 if final else T_CAIDA, "bucle": Animation.LOOP_LINEAR, "reiniciar": true})
	_c.pj.animacion_actual = "rodillas"

static var _shader_nucleo_cache: Shader = null

## 22/12/2026: el núcleo que se enseña con el jefe de rodillas (mismo motivo que `_shader_rama`).
static func _shader_nucleo() -> Shader:
	if _shader_nucleo_cache == null:
		_shader_nucleo_cache = Shader.new()
		_shader_nucleo_cache.code = """shader_type spatial;
		render_mode unshaded;
		uniform float latido = 1.0;
		void fragment(){
			float luz = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
			float veta = sin(luz*34.0+2.0*sin(UV.y*26.0)+sin(UV.x*31.416));
			vec3 piel = mix(vec3(0.55,0.025,0.003),vec3(1.28,0.27,0.016),luz);
			ALBEDO = mix(piel,vec3(1.8,1.10,0.30),smoothstep(0.62,0.98,luz+0.052*veta));
			ALBEDO = mix(vec3(0.048,0.023,0.015), ALBEDO, latido);
		}"""
	return _shader_nucleo_cache

func _mostrar_nucleo() -> void:
	_nucleo = MeshInstance3D.new()
	_nucleo.name = "Nucleo"
	var esfera := SphereMesh.new()
	esfera.radius = _c.altura * 0.085
	esfera.height = esfera.radius * 2.0
	_nucleo.mesh = esfera
	var mat := ShaderMaterial.new()
	mat.shader = _shader_nucleo()                  # 22/12/2026: compartido (ver `_shader_rama`)
	_nucleo.material_override = mat
	_c.add_child(_nucleo)
	_nucleo.position = (Vector3.UP * 0.39 + _c.mirada * 0.23) * _c.altura
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.28, 0.05)
	luz.omni_range = _c.altura * 0.55
	luz.light_energy = 1.55
	_nucleo.add_child(luz)

func _ocultar_nucleo() -> void:
	if is_instance_valid(_nucleo):
		_nucleo.queue_free()
	_nucleo = null

func _cerrar_nucleo() -> void:
	_ocultar_nucleo()
	_caida = 0.0
	raices_quemadas = 0

## Algo golpea una enredadera suya (`EnlaceEnredadera.on_spell_hit`). Lo que no es línea se queda ahí (la flecha se acaba contra ella: eso ya lo hace el proyectil); aquí solo
## se hace que se lea: texto corto y golpe seco, con pausa. La línea (haz, muro) pasa de largo y no avisa de nada.
func al_golpe_enredadera(vid: Enredadera3D, hechizo: Hechizo) -> void:
	# La voz pertenece al elemento del hechizo; las flechas ya suenan al detenerse.
	if hechizo != null and not hechizo.proyectil and is_instance_valid(vid) and vid.is_inside_tree():
		var sfx: String = "%s_impacto" % hechizo.elemento
		if Sfx.CATALOGO.has(sfx):
			Sfx.play_en(vid, sfx, vid.global_position)
	if hechizo != null and hechizo.glifos_linea() > 0:
		return
	if vid == null or not is_instance_valid(vid) or not vid.is_inside_tree():
		return
	paradas_enredadera += 1
	if _cd_texto > 0.0:
		return
	_cd_texto = T_TEXTO_ENREDADERA
	var p: Vector3 = vid.global_position
	Combate3D.flotante(_c.mundo, p + Vector3(0.0, 1.2, 0.0), "¡Enredadera!", Color(0.55, 0.85, 0.35))
	Sensacion3D.polvo(_c.mundo, p, Sensacion3D.POLVO_CAIDA)
