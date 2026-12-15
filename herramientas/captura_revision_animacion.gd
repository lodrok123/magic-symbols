extends SceneTree

## 15/12/2026: fotogramas para la revisión visual de B2 (máscara del grimorio) y C (dirección de las piernas al apuntar).
##   godot --windowed --resolution 560x480 --fixed-fps 30 --path . --script res://herramientas/captura_revision_animacion.gd
## Tres variantes (anterior, solo máscara, máscara y paso direccional) por cuatro rumbos, con la mirada fija. El suelo es un damero que corre
## a la velocidad de andar (1,6 u/s): si el pie apoyado no va con el damero, resbala. Deja PNG en output/revision_anim/frames; los GIF los
## monta herramientas/montar_revision_animacion.py. No termina con FALLOS: no es una prueba.
const BASE: String = "res://output/revision_anim/frames/"
const VARIANTES: Array = [["anterior", 0, false], ["mascara", 2, false], ["completo", 2, true], ["clip", 2, true, true]]      ## 15/12: «clip» = paso lateral y retroceso con los clips de marcha
const RUMBOS: Array = [0, 90, 180, 270]
const FOTOGRAMAS: int = 31
const VEL: float = 1.6 * Pj3D.RITMO_ANDAR_INT      ## la velocidad de andar de la jugadora (Jugador3D.montar)

var pj := Pj3D.new()
var suelo_mat := ShaderMaterial.new()
var desp := Vector2.ZERO


func _initialize() -> void:
	_iniciar.call_deferred()


func _iniciar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE))
	root.add_child(pj)
	if not pj.cargar("jugadora_intermedia") or not pj.activar_casteo_libro():
		quit(1)
		return
	pj.set_alto(1.0)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(1.0, 1.15, 1.75), Vector3(0, 0.5, 0))
	cam.fov = 42
	var luz := DirectionalLight3D.new()
	root.add_child(luz)
	luz.rotation_degrees = Vector3(-52, 28, 0)
	luz.shadow_enabled = true
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.62, 0.68, 0.72)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	amb.environment.ambient_light_energy = 0.7
	root.add_child(amb)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nuniform vec2 desp;\nvarying vec3 w;\nvoid vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment(){ vec2 p = floor((w.xz + desp) / 0.2); float c = mod(p.x + p.y, 2.0); ALBEDO = mix(vec3(0.33, 0.42, 0.28), vec3(0.47, 0.56, 0.38), c); ROUGHNESS = 1.0; }"
	suelo_mat.shader = sh
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(12, 12)
	suelo.mesh = plano
	suelo.material_override = suelo_mat
	root.add_child(suelo)
	for v in VARIANTES:
		pj.mascara_apuntar = int(v[1])
		pj.paso_direccional = bool(v[2])
		var con_clip: bool = v.size() > 3 and bool(v[3])
		Pj3D.paso_lateral_clip = con_clip
		pj.apuntar("x_mano", "fire")
		pj.apuntar_andando(Vector3.BACK)
		for i in 40:
			await process_frame
		for grados in RUMBOS:
			var dir: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(grados)))
			pj.apuntar_andando(dir, VEL)
			for i in 20:
				_correr(dir)
				if con_clip:
					pj.apuntar_andando(dir, VEL)
				await process_frame
			if not con_clip:
				pj._arbol.pedir("andar", pj.clip_de("walk"), {"reiniciar": true, "vel": pj._arbol.vel_estado})
			for i in 6:
				_correr(dir)
				await process_frame
			for i in FOTOGRAMAS:
				_correr(dir)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(BASE + "%s_%03d_%02d.png" % [String(v[0]), int(grados), i])
			print("capturado ", v[0], " ", grados)
		pj.soltar_lanzar(true)
		for i in 32:
			await process_frame
	quit(0)


func _correr(dir: Vector3) -> void:
	desp += Vector2(dir.x, dir.z) * VEL / 30.0
	suelo_mat.set_shader_parameter("desp", desp)
