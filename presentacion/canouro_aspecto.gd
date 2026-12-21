extends Node3D
## Presentación exclusiva de este jefe. No modifica materiales ni perfiles de otros animales.
const Pose = preload("res://presentacion/canouro_pose.gd")
const Piel = preload("res://presentacion/canouro_piel.gdshader")
const Humo = preload("res://presentacion/canouro_humo.gdshader")
var pose: Pose
var jefe: Combate3D
var pieles: Array[ShaderMaterial] = []
var vapor := ShaderMaterial.new()
var luz: OmniLight3D
var calor := 0.0
var frente := Vector3.ZERO
var chispas: Array[MeshInstance3D] = []
var _reloj := 0.0

func montar(c: Combate3D, marcas: Array[ShaderMaterial]) -> void:
	jefe = c
	var m := c._marcha
	if m != null:
		m.tipo = m.tipo.duplicate(true)
		m.perfil = m.perfil.duplicate(true)
		m.tipo["omega_parado"] = 5.4
		m.tipo["cabeza_agachado"] = 8.0
		m.perfil["vel_max"] = 2.45
		pose = Pose.new()
		pose.montar(m)
	for mat in marcas:
		var textura: Texture2D = mat.get_shader_parameter("piel")
		mat.shader = Piel
		mat.set_shader_parameter("piel",textura)
		mat.render_priority = -4
		pieles.append(mat)
	vapor.shader = Humo
	vapor.render_priority = 1
	for em in c._niebla.emisores:
		var pm := em.process_material as ParticleProcessMaterial
		var zona := String(em.get_parent().name)
		var dorsal := zona.contains("Torso") or zona.contains("Tail1")
		var cabeza := zona.contains("Head")
		var tam := 2.55 if dorsal else (0.52 if cabeza else 1.34)
		pm.scale_min *= tam
		pm.scale_max *= tam
		pm.gravity = Vector3(0,1.52 if dorsal else 0.42,0)
		pm.initial_velocity_min = 0.18
		pm.initial_velocity_max = 0.7
		pm.spread = 47.0
		em.lifetime = 0.95 if dorsal else 0.66
		em.draw_pass_1.material = vapor
		em.restart()
	for ojo in c._niebla.ojos:
		var brillo := ojo.material_override as StandardMaterial3D
		brillo.emission_enabled = true
		brillo.emission = Color("c2ecff")
		brillo.emission_energy_multiplier = 3.2
	luz = OmniLight3D.new()
	luz.light_color = Color("ff7220")
	luz.light_energy = 0.0
	luz.omni_range = 3.6
	add_child(luz)
	var esfera := SphereMesh.new()
	esfera.radius = 0.036
	esfera.height = 0.072
	esfera.radial_segments = 8
	esfera.rings = 4
	var ascua := StandardMaterial3D.new()
	ascua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ascua.albedo_color = Color(1.0,0.52,0.06)
	ascua.emission_enabled = true
	ascua.emission = Color(1.0,0.26,0.01)
	ascua.emission_energy_multiplier = 3.0
	esfera.material = ascua
	for i in 18:
		var chispa := MeshInstance3D.new()
		chispa.mesh = esfera
		chispa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chispa.visible = false
		add_child(chispa)
		chispas.append(chispa)

func absorber(dir: Vector3) -> void:
	frente = -Vector3(dir.x,0,dir.z).normalized()
	if frente.length_squared() < 0.01:
		frente = jefe.mirada
	calor = 1.0

func actualizar(dt: float, tension: float, fatiga: float, vuelo: float, alerta: float, fase: int) -> void:
	_reloj += dt
	if pose != null:
		pose.prepara = move_toward(pose.prepara,tension,dt*4.5)
		pose.agotado = move_toward(pose.agotado,fatiga,dt*2.8)
		pose.vuelo = move_toward(pose.vuelo,vuelo,dt*7.0)
		pose.alerta = move_toward(pose.alerta,alerta,dt*4.0)
		jefe._marcha.agachado = clampf(pose.prepara+0.38*pose.agotado,0,1)
	var velo := jefe._niebla
	var cubierto := not jefe._cv2.expuesto()
	var oscuridad := smoothstep(0.0,0.32,velo.densidad) if cubierto else 0.0
	var punto := jefe.pj.global_position + Vector3.UP*1.1 + frente*(0.5+calor*0.68)
	calor = maxf(calor-dt*1.48,0.0) if cubierto else 0.0
	luz.global_position = punto
	luz.light_energy = calor*calor*.24
	for i in chispas.size():
		var a := i*2.4 + (1.-calor)*2.5
		var k := clampf(calor*1.28-float(i%4)*0.085,0.,1.)
		var chispa := chispas[i]
		chispa.visible = k>0.02
		if chispa.visible:
			var radio := k*(0.65+0.24*sin(i*3.2))
			chispa.global_position = punto + (frente.cross(Vector3.UP)*cos(a)+Vector3.UP*sin(a))*radio + frente*k*0.4
			chispa.scale = Vector3.ONE*(0.45+0.85*k)
	for mat in pieles:
		mat.set_shader_parameter("velo",oscuridad)
		mat.set_shader_parameter("fuego",0.)
		mat.set_shader_parameter("absorcion",calor)
		mat.set_shader_parameter("orilla",1. if fase==2 else 0.)
		mat.set_shader_parameter("impacto",punto)
		mat.set_shader_parameter("tension",tension)
		if velo.ojos.size() >= 2:
			mat.set_shader_parameter("cabeza",velo.ojos[0].global_position.lerp(velo.ojos[1].global_position,0.5))
	vapor.set_shader_parameter("densidad",velo.densidad*(0.94 if fase==1 else (0.78 if fase==2 else 0.53)) + calor*1.7)
	vapor.set_shader_parameter("fuego",0.)
	vapor.set_shader_parameter("impacto",punto)
	for ojo in velo.ojos:
		ojo.visible = pieles.is_empty() and oscuridad>0.3
		var pulso := 1.0+tension*0.24+0.035*sin(_reloj*4.0)
		ojo.scale = Vector3(1.28,0.91,1.28)*pulso
		(ojo.material_override as StandardMaterial3D).emission_energy_multiplier = 2.7+tension*4.3
	if not cubierto:
		for capa in velo.capas:
			capa.visible = false

func acabar() -> void:
	if is_instance_valid(pose):
		pose.active = false
	for mat in pieles:
		mat.set_shader_parameter("velo",0.0)
		mat.set_shader_parameter("fuego",0.0)
	vapor.set_shader_parameter("densidad",0.0)
	queue_free()
