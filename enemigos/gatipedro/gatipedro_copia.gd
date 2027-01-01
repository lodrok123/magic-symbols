class_name GatipedroCopia
extends Node3D
## LA FALSA PESADILLA (27/12/2026, lámina 08): una copia violeta y translúcida que huye al lado contrario. Sin daño, sin huellas, sin sombra, sin
## sonido, sin miedo a la sal y sin contar como enemigo. Respeta obstáculos. Un hechizo que la toca (o querer atraparla) la deshace en humo violeta.

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const GRUPO: String = "gatipedro_copia"
const VIOLETA: Color = Color(0.62, 0.35, 0.95)
## Lámina 08: el mismo gato en lila claro translúcido, con el pelo visible y un halo suave. Tres pasadas por superficie:
## 1) solo profundidad (así se ve la capa de delante y no las tripas), 2) su textura repintada en lila, 3) por debajo, línea de contorno y halo.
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
## 28/12, segunda pasada: casi opaca, su pelaje repintado por claridad en tres lilas y con sombra propia; el borde, una línea clara fina,
## y el halo va DEBAJO del cuerpo (se pinta antes, más lejos, y el cuerpo lo tapa casi del todo): así solo se ve por fuera de la silueta.
const SHADER_COPIA: String = """
shader_type spatial;
render_mode unshaded, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 tinte : source_color = vec4(1.0);
uniform vec3 lila_oscuro : source_color = vec3(0.608, 0.435, 0.745);
uniform vec3 lila_medio : source_color = vec3(0.757, 0.569, 0.890);
uniform vec3 lila_claro : source_color = vec3(0.910, 0.753, 0.922);
uniform vec3 lila_luz : source_color = vec3(0.958, 0.860, 0.972);
uniform float alfa = 0.9;
uniform float parte_oscura = 0.0;          // 1 en las superficies que el modelo tiñe de oscuro (cuerno, orejas, punta de la cola)
varying vec3 normal_mundo;
void vertex() {
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec3 base = t.rgb * tinte.rgb;
	float claro = sqrt(clamp(dot(base, vec3(0.299, 0.587, 0.114)), 0.0, 1.0));
	// Claridades medidas en este modelo (claro = raíz de la luminancia): cuerno 0,35; orejas 0,45; manchas 0,6; pelaje 0,8-0,9.
	vec3 hondo = lila_oscuro * vec3(0.62, 0.52, 0.72);
	vec3 col = mix(hondo, lila_oscuro, smoothstep(0.36, 0.56, claro));
	col = mix(col, lila_medio, smoothstep(0.56, 0.74, claro));
	col = mix(col, lila_claro, smoothstep(0.76, 0.88, claro));
	col = mix(col, lila_luz, smoothstep(0.90, 0.98, claro));
	// El detalle fino (mechones, manchas, ojo, anillos) frente a la misma textura emborronada; en lo oscuro hay que forzarlo más.
	float liso = sqrt(clamp(dot(textureLod(albedo_tex, UV, 5.0).rgb * tinte.rgb, vec3(0.299, 0.587, 0.114)), 0.0, 1.0));
	float detalle = (claro - liso) / max(liso, 0.2);
	vec3 oscura = mix(hondo * 0.85, lila_oscuro * 1.08, smoothstep(-0.18, 0.22, detalle));
	col = mix(col * clamp(1.0 + detalle * 2.2, 0.55, 1.18), oscura, parte_oscura);
	// El ojo (ámbar: casi sin azul) en violeta hondo, como en la lámina.
	col = mix(col, hondo * 0.8, (1.0 - smoothstep(0.05, 0.14, base.b / max(base.r, 0.001))) * smoothstep(0.35, 0.5, claro));
	// Volumen: luz de arriba a un lado; vientre, cuello y patas de atrás caen al lila oscuro.
	float luz = smoothstep(-0.45, 0.75, dot(normalize(normal_mundo), normalize(vec3(0.35, 0.85, 0.40))));
	col *= mix(vec3(0.68, 0.58, 0.78), vec3(1.08), luz);
	// Cada bulto se oscurece hacia su canto: así se redondea. La línea clara la pone la pasada del contorno, no los mechones.
	float canto = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	col *= mix(vec3(1.0), vec3(0.72, 0.62, 0.82), smoothstep(0.35, 0.85, canto));
	ALBEDO = col;
	ALPHA = alfa;
}
"""
const SHADER_HALO: String = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 color : source_color = vec3(0.78, 0.62, 1.0);
uniform float grosor = 0.035;
uniform float alfa = 0.16;
uniform float difuso = 0.0;
uniform float atras = 0.22;
void vertex() {
	VERTEX += NORMAL * grosor / max(length(MODEL_MATRIX[0].xyz), 0.001);
	// Mismo sitio en pantalla pero más lejos: dentro de la silueta lo tapa el cuerpo (su profundidad) y solo asoma por fuera.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 + atras / max(length(v.xyz), 0.001);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	if (texture(albedo_tex, UV).a < 0.5) {
		discard;
	}
	ALBEDO = color;
	// Difuso: se apaga hacia su borde de fuera (salvo la línea, que es fina y entera).
	ALPHA = alfa * mix(1.0, pow(abs(dot(NORMAL, VIEW)), 1.6), difuso);
}
"""
const CINTAS := preload("res://presentacion/gatipedro_cintas_3d.gd")
const LINEA_ALFA: float = 0.6
## Viñeta 08-04: nace detrás y por encima del gato, mirando como él, y baja girando a su rumbo. Solo se ve: `position` (lo que se toca) ya corre.
const NACE_S: float = 0.30
const NACE_ALTO: float = 0.42
const HALO_ALFA: float = 0.13

var dueno: Gatopedro3D = null
var pj: Pj3D = null
var dir: Vector3 = Vector3(1, 0, 0)
var vida: float = F.PESADILLA_COPIA_S
var deshecha: bool = false
var _edad: float = 0.0
var _cuna: Vector3 = Vector3.ZERO              ## de dónde sale el cuerpo al nacer
var _rumbo_cuna: float = 0.0
var _mats: Array[ShaderMaterial] = []          ## la pasada de color de cada superficie
var _halos: Array[ShaderMaterial] = []          ## contorno y halo, alternos


const RESERVA: String = "gati_copia_reserva"     ## meta del mundo: el cuerpo ya montado y escondido que usa la próxima copia
static var _shaders: Dictionary = {}              ## código -> Shader (compilarlos en cada pesadilla daba un tirón)


## Monta el cuerpo de la copia al cargar el nivel (cargar el modelo y vestirlo cuesta cientos de ms).
static func preparar(mundo: Node3D) -> void:
	if mundo == null or not is_instance_valid(mundo) or not mundo.is_inside_tree() or not mundo.has_method("_personaje"):
		return
	CINTAS.preparar(mundo)
	if _en_reserva(mundo) != null:
		return
	var c := GatipedroCopia.new()
	var cuerpo: Pj3D = c._cuerpo_nuevo(mundo, Vector3.ZERO)
	c.free()
	if cuerpo != null:
		_guardar_cuerpo(mundo, cuerpo)


static func _en_reserva(mundo: Node) -> Variant:
	if not mundo.has_meta(RESERVA):
		return null
	var cuerpo: Variant = mundo.get_meta(RESERVA)
	return cuerpo if is_instance_valid(cuerpo) else null


static func _guardar_cuerpo(mundo: Node, cuerpo: Pj3D) -> void:
	cuerpo.visible = false
	cuerpo.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.set_meta(RESERVA, cuerpo)


func _cuerpo_nuevo(mundo: Node3D, donde: Vector3) -> Pj3D:
	var cuerpo: Pj3D = null
	if mundo.has_method("_personaje"):
		cuerpo = mundo.call("_personaje", [Gatopedro3D.ID_MODELO], donde)
	if cuerpo == null:
		cuerpo = Pj3D.new()
		cuerpo.position = donde
		mundo.add_child(cuerpo)
	cuerpo.apagar_sombra()
	_mats.clear()
	_halos.clear()
	for g in cuerpo.find_children("*", "MeshInstance3D", true, false):
		_fantasmear(g as MeshInstance3D)
	cuerpo.set_meta("gati_pasadas", [_mats.duplicate(), _halos.duplicate()])
	return cuerpo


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
	var guardado: Variant = _en_reserva(dueno.mundo)
	if guardado != null:
		pj = guardado
		dueno.mundo.remove_meta(RESERVA)
		var pasadas: Array = pj.get_meta("gati_pasadas", [[], []])
		_mats.assign(pasadas[0])
		_halos.assign(pasadas[1])
		pj.position = position
		pj.visible = true
		pj.process_mode = Node.PROCESS_MODE_INHERIT
		pj.animacion_actual = ""
	else:
		pj = _cuerpo_nuevo(dueno.mundo, position)
	_vestir()
	var frente := Vector3(dueno.mirada.x, 0.0, dueno.mirada.z).normalized()
	var fondo: Vector3 = -frente
	var cam: Camera3D = dueno.mundo.get_viewport().get_camera_3d() if dueno.mundo.is_inside_tree() else null
	if cam != null:
		fondo = (-cam.global_basis.z).slide(Vector3.UP).normalized()
	_cuna = position + fondo * 0.30 - frente * 0.22
	_rumbo_cuna = atan2(frente.x, frente.z)
	pj.jugar("walk")                                  # con las patas abiertas; corre cuando ya se ha separado
	_colocar()
	if dueno.mundo.is_inside_tree():
		CINTAS.estela(dueno.mundo, self, dueno)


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
		var linea := _material(SHADER_HALO, -1)
		var halo := _material(SHADER_HALO, -2)
		linea.set_shader_parameter("color", Color(0.93, 0.85, 1.0))
		linea.set_shader_parameter("grosor", 0.006)
		halo.set_shader_parameter("color", Color(0.72, 0.52, 1.0))
		halo.set_shader_parameter("grosor", 0.065)
		halo.set_shader_parameter("difuso", 1.0)
		if textura != null:
			fondo.set_shader_parameter("albedo_tex", textura)
			color.set_shader_parameter("albedo_tex", textura)
			linea.set_shader_parameter("albedo_tex", textura)
			halo.set_shader_parameter("albedo_tex", textura)
		color.set_shader_parameter("tinte", Color(tinte.r, tinte.g, tinte.b, 1.0))
		color.set_shader_parameter("parte_oscura", 1.0 if textura != null and tinte.get_luminance() < 0.5 else 0.0)
		fondo.next_pass = color
		color.next_pass = linea
		linea.next_pass = halo
		m.set_surface_override_material(i, fondo)
		_mats.append(color)
		_halos.append(linea)
		_halos.append(halo)
	m.material_override = null
	m.material_overlay = null


func _material(codigo: String, prioridad: int) -> ShaderMaterial:
	var sh: Shader = _shaders.get(codigo)
	if sh == null:
		sh = Shader.new()
		sh.code = codigo
		_shaders[codigo] = sh
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = prioridad
	return mat


## Alfa fija y, en el último segundo, se desvanece.
func _vestir() -> void:
	var k: float = clampf(vida / F.PESADILLA_ATENUA_S, 0.0, 1.0)
	for mat in _mats:
		mat.set_shader_parameter("alfa", F.PESADILLA_ALFA * k)
	# El contorno y el halo van por debajo del cuerpo: se apagan antes, o se transparentan por dentro y la copia acaba blanca.
	var k_borde: float = k * k * k
	for i in range(_halos.size()):
		_halos[i].set_shader_parameter("alfa", (LINEA_ALFA if i % 2 == 0 else HALO_ALFA) * k_borde)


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
	_colocar()


func _colocar() -> void:
	var k: float = clampf(_edad / NACE_S, 0.0, 1.0)
	if k >= 1.0:
		if pj.animacion_actual != "run":
			pj.poner_rumbo(atan2(dir.x, dir.z))
			pj.jugar("run")
		pj.position = position
		return
	var sube: Vector3 = _cuna + Vector3.UP * NACE_ALTO * smoothstep(0.0, 0.3, k)
	pj.position = sube.lerp(position, smoothstep(0.4, 1.0, k))
	pj.poner_rumbo(lerp_angle(_rumbo_cuna, atan2(dir.x, dir.z), smoothstep(0.45, 0.9, k)))


func deshacer() -> void:
	if deshecha:
		return
	deshecha = true
	remove_from_group(GRUPO)
	remove_from_group(HechizoVivo.GRUPO_TOCABLE)
	remove_from_group(PistaProximidad.GRUPO)
	if dueno != null and is_instance_valid(dueno) and dueno.mundo != null:
		GatipedroEfectos3D.humo(dueno.mundo, position + Vector3(0, 0.3, 0), VIOLETA)
		if dueno.mundo.is_inside_tree():
			CINTAS.volutas(dueno.mundo, position, dir, 0.7, 3)
	if pj != null and is_instance_valid(pj):
		if dueno != null and is_instance_valid(dueno) and dueno.mundo != null and dueno.mundo.has_method("_personaje") and _en_reserva(dueno.mundo) == null:
			_guardar_cuerpo(dueno.mundo, pj)        # vuelve a la reserva para la siguiente
		else:
			pj.queue_free()
		pj = null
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
