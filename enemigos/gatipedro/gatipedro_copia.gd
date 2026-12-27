class_name GatipedroCopia
extends Node3D
## LA FALSA PESADILLA (27/12/2026, lámina 08): una copia violeta y translúcida que huye al lado contrario. Sin daño, sin huellas, sin sombra, sin
## sonido, sin miedo a la sal y sin contar como enemigo. Respeta obstáculos. Un hechizo que la toca (o querer atraparla) la deshace en humo violeta.

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const GRUPO: String = "gatipedro_copia"
const VIOLETA: Color = Color(0.62, 0.35, 0.95)
## Lámina 08: el mismo gato en lila claro translúcido, con el pelo visible y un halo suave. Tres pasadas por superficie:
## 1) solo profundidad (así se ve la capa de delante y no las tripas), 2) su textura mezclada con lila, borde claro, 3) halo por fuera.
const SHADER_FONDO: String = """
shader_type spatial;
render_mode unshaded, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
void fragment() {
	if (texture(albedo_tex, UV).a < 0.5) {
		discard;
	}
	ALPHA = 0.0;
}
"""
const SHADER_COPIA: String = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 tinte : source_color = vec4(1.0);
uniform vec3 lila_oscuro : source_color = vec3(0.40, 0.24, 0.64);
uniform vec3 lila_claro : source_color = vec3(0.93, 0.83, 1.0);
uniform vec3 color_borde : source_color = vec3(0.97, 0.93, 1.0);
uniform float mezcla = 0.7;
uniform float alfa = 0.55;
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec3 base = t.rgb * tinte.rgb;
	float claro = sqrt(clamp(dot(base, vec3(0.299, 0.587, 0.114)), 0.0, 1.0));
	vec3 col = mix(base, mix(lila_oscuro, lila_claro, smoothstep(0.3, 0.92, claro)), mezcla);
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(col, color_borde, borde * 0.55);
	ALPHA = alfa * (1.0 + 0.25 * borde);
}
"""
const SHADER_HALO: String = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(0.78, 0.62, 1.0);
uniform float grosor = 0.035;
uniform float alfa = 0.16;
void vertex() {
	VERTEX += NORMAL * grosor / max(length(MODEL_MATRIX[0].xyz), 0.001);
}
void fragment() {
	ALBEDO = color;
	ALPHA = alfa;
}
"""

var dueno: Gatopedro3D = null
var pj: Pj3D = null
var dir: Vector3 = Vector3(1, 0, 0)
var vida: float = F.PESADILLA_COPIA_S
var deshecha: bool = false
var _edad: float = 0.0
var _mats: Array[ShaderMaterial] = []          ## la pasada de color de cada superficie
var _halos: Array[ShaderMaterial] = []


static func crear(p_dueno: Gatopedro3D, p_dir: Vector3) -> GatipedroCopia:
	var c := GatipedroCopia.new()
	c.name = "GatipedroCopia"
	c.dueno = p_dueno
	c.dir = p_dir.normalized()
	c.position = p_dueno.position
	p_dueno.mundo.add_child(c, true)
	c._montar()
	return c


func _montar() -> void:
	add_to_group(GRUPO)
	add_to_group(HechizoVivo.GRUPO_TOCABLE)      # un hechizo que la toca la deshace (`on_spell_hit`)
	add_to_group(PistaProximidad.GRUPO)
	if dueno.mundo.has_method("_personaje"):
		pj = dueno.mundo.call("_personaje", [Gatopedro3D.ID_MODELO], position)
	if pj == null:
		pj = Pj3D.new()
		pj.position = position
		dueno.mundo.add_child(pj)
	pj.apagar_sombra()
	for g in pj.find_children("*", "MeshInstance3D", true, false):
		_fantasmear(g as MeshInstance3D)
	_vestir()
	pj.mirar(dir, 0.0)
	pj.jugar("run")


## Cada superficie conserva SU textura (la del material real, sea el de juguete o uno normal) teñida de lila.
func _fantasmear(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if m.mesh == null:
		return
	for i in range(m.mesh.get_surface_count()):
		var antes: Material = m.get_active_material(i)
		var textura: Texture2D = null
		var tinte: Color = Color.WHITE
		if antes is ShaderMaterial:
			var sm := antes as ShaderMaterial
			textura = sm.get_shader_parameter("albedo_tex") as Texture2D
			var c: Variant = sm.get_shader_parameter("albedo_color")
			if c is Color:
				tinte = c
		elif antes is BaseMaterial3D:
			textura = (antes as BaseMaterial3D).albedo_texture
			tinte = (antes as BaseMaterial3D).albedo_color
		var fondo := _material(SHADER_FONDO, 0)
		var color := _material(SHADER_COPIA, 1)
		var halo := _material(SHADER_HALO, 1)
		if textura != null:
			fondo.set_shader_parameter("albedo_tex", textura)
			color.set_shader_parameter("albedo_tex", textura)
		color.set_shader_parameter("tinte", Color(tinte.r, tinte.g, tinte.b, 1.0))
		fondo.next_pass = color
		color.next_pass = halo
		m.set_surface_override_material(i, fondo)
		_mats.append(color)
		_halos.append(halo)
	m.material_override = null
	m.material_overlay = null


func _material(codigo: String, prioridad: int) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = codigo
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = prioridad
	return mat


## Alfa fija y, en el último segundo, se desvanece.
func _vestir() -> void:
	var k: float = clampf(vida / F.PESADILLA_ATENUA_S, 0.0, 1.0)
	for mat in _mats:
		mat.set_shader_parameter("alfa", F.PESADILLA_ALFA * k)
	for halo in _halos:
		halo.set_shader_parameter("alfa", 0.16 * k)

func _physics_process(delta: float) -> void:
	avanzar(delta)


func avanzar(delta: float) -> void:
	if deshecha:
		return
	_edad += delta
	vida -= delta
	if vida <= 0.0 or dueno == null or not is_instance_valid(dueno):
		deshacer()
		return
	var paso: Vector3 = dir * F.PESADILLA_VEL * delta
	if not dueno.puede_pisar_copia(position, position + paso * 3.0):
		# Obstáculo: tuerce al rumbo libre más parecido.
		for a in [45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
			var otra: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(float(a)))
			if dueno.puede_pisar_copia(position, position + otra * 0.8):
				dir = otra
				pj.mirar(dir, 0.0)
				break
		paso = dir * F.PESADILLA_VEL * delta
	if dueno.puede_pisar_copia(position, position + paso):
		position += paso
		position.y = Terreno3D.y_superficie(position)
	_vestir()
	pj.position = position


func deshacer() -> void:
	if deshecha:
		return
	deshecha = true
	remove_from_group(GRUPO)
	remove_from_group(HechizoVivo.GRUPO_TOCABLE)
	remove_from_group(PistaProximidad.GRUPO)
	if dueno != null and is_instance_valid(dueno) and dueno.mundo != null:
		Combate3D.flotante(dueno.mundo, position + Vector3(0, 0.7, 0), "~", VIOLETA, 1.6)
		GatipedroEfectos3D.humo(dueno.mundo, position + Vector3(0, 0.3, 0), VIOLETA)
	if pj != null and is_instance_valid(pj):
		pj.queue_free()
	queue_free()


func on_spell_hit(_rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	deshacer()


func _a_mano() -> bool:
	if deshecha or dueno == null or not is_instance_valid(dueno) or dueno.jugador == null or not is_instance_valid(dueno.jugador):
		return false
	var d: Vector3 = dueno.jugador.position - position
	d.y = 0.0
	return d.length() <= F.DIST_CAPTURA


func accion_pista() -> String:
	return "Atrapar" if _a_mano() else ""


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("interactuar") and not evento.is_echo() and _a_mano():
		deshacer()                                   # era humo
		get_viewport().set_input_as_handled()
