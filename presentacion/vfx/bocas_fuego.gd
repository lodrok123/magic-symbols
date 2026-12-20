extends RefCounted
## Modelos del pack de ruinas y cuenco original. Los centros están en espacio local.
const BOCA := preload("res://presentacion/vfx/shaders/boca_brasero.gdshader")
const RUIDO := preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png")
const RADIOS := [0.235, 0.18, 0.385]
const CENTROS := [Vector3(0,1.61,0.012), Vector3(0,1.72,0.009), Vector3(0.084,1.40,0.048)]

static func montar(c: Node3D, tipo: int, base: Vector3) -> void:
	var centro: Vector3 = CENTROS[tipo] - base
	var radio: float = RADIOS[tipo]
	_pieza(c, centro, Vector3.DOWN * (0.036 if tipo < 2 else 0.026), Vector2.ONE * (radio * 2.35 if tipo < 2 else 0.83), 1.2 + tipo, radio, 0, true)
	if tipo < 2:
		var tam := Vector2(0.68,1.37) if tipo == 0 else Vector2(0.55,1.04)
		_pieza(c, centro, Vector3.DOWN * (0.14 if tipo == 0 else 0.102), tam, 1.72 * tipo, radio, tipo + 1)
	else:
		for j in 4:
			var p := Vector3([-0.195,0.02,0.19,-0.052][j],-0.058,[-0.025,-0.11,0.02,0.135][j])
			_pieza(c, centro, p, Vector2(0.47,[0.65,0.95,0.69,0.45][j]), j * 2.35, radio, 0, false, [0.09,0.0,0.14,0.23][j])

static func _pieza(c: Node3D, centro: Vector3, pos: Vector3, tam: Vector2, fase: float, radio: float, tipo: int, pie := false, demora := 0.0) -> void:
	var m := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = BOCA
	mat.set_shader_parameter("ruido", RUIDO)
	mat.set_shader_parameter("fase", fase)
	mat.set_shader_parameter("tipo", tipo)
	mat.set_shader_parameter("suelo", pie)
	mat.set_shader_parameter("limite", radio)
	mat.set_shader_parameter("desvio", Vector2(pos.x, pos.z))
	mat.set_shader_parameter("demora", demora)
	mat.render_priority = 0 if pie else 2
	if pie:
		var plano := PlaneMesh.new()
		plano.size = tam
		m.mesh = plano
	else:
		m.mesh = QuadMesh.new()
		m.scale = Vector3(tam.x, tam.y, 1)
		pos.y += tam.y * 0.46
	m.position = centro + pos
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(m)

static func animar(mats: Array[ShaderMaterial], avance: float, apagando: bool) -> void:
	for mat in mats:
		if mat.shader != BOCA:
			continue
		var delay := float(mat.get_shader_parameter("demora"))
		var pie := bool(mat.get_shader_parameter("suelo"))
		var encendido := smoothstep(delay, delay + 0.34, avance * 0.8)
		var corte := smoothstep(0.0, 0.18, 1.0 - avance)
		mat.set_shader_parameter("fuerza", (avance if pie else 1.0 - corte) if apagando else encendido)
		mat.set_shader_parameter("frio", 1.0 - avance if apagando else 0.0)
		mat.set_shader_parameter("final_fuego", (0.0 if pie else corte) if apagando else 1.0 - encendido)


static func vapor(padre: Node3D, tipo: int) -> void:
	if not CalidadPresentacion.permite("vapor"):
		return
	for j in 3:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = CENTROS[tipo]
		m.scale = Vector3.ONE * [0.85,0.76,1.04][tipo]
		m.extra_cull_margin = 2.0
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://presentacion/vfx/shaders/vapor_brasero.gdshader")
		mat.render_priority = 5
		mat.set_shader_parameter("ruido", preload("res://assets/vfx/lelu_noise/T_CloudNoise_Tiled.png"))
		mat.set_shader_parameter("fase", 1.37*tipo+2.18*j)
		mat.set_shader_parameter("lado", float(j-1))
		mat.set_shader_parameter("edad", 0.0)
		m.material_override = mat
		padre.add_child(m)
		var t := m.create_tween()
		t.tween_property(mat,"shader_parameter/edad",1.0,1.16 if j == 1 else 0.77 + 0.06*j).set_delay(0.085 if j == 1 else 0.018*j)
		t.tween_callback(m.queue_free)
