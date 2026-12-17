extends SceneTree
## 16/12/2026 · ICONO DEL BRAZAL DEL RESGUARDO (Pablo, playtest del prototipo de Terra Fina: «en el cofre legendario pon una imagen del brazal que es lo que has
## recibido, no oro»). Renderiza arte/equipo/brazal_resguardo.glb sobre fondo transparente y deja arte/iconos/brazal_resguardo.png (256×256, como los demás iconos).
## CON VENTANA (hace falta el render):
##   godot --path . -s res://herramientas/icono_brazal_resguardo.gd

const MODELO := "res://arte/equipo/brazal_resguardo.glb"
const SALIDA := "res://arte/iconos/brazal_resguardo.png"


func _initialize() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.own_world_3d = true
	root.add_child(sv)
	var mundo := Node3D.new()
	sv.add_child(mundo)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.6
	sol.rotation_degrees = Vector3(-40, 35, 0)
	mundo.add_child(sol)
	var relleno := DirectionalLight3D.new()
	relleno.light_energy = 0.5
	relleno.light_color = Color(0.7, 0.85, 1.0)
	relleno.rotation_degrees = Vector3(-10, -140, 0)
	mundo.add_child(relleno)
	var m: Node3D = (load(MODELO) as PackedScene).instantiate()
	mundo.add_child(m)
	# Tumbado en diagonal, con la piedra hacia la cámara (+Z del modelo).
	m.rotation_degrees = Vector3(0, 0, -35)
	await process_frame
	var caja := _caja(m, Transform3D.IDENTITY)
	var centro: Vector3 = caja.get_center()                # la caja ya va en el espacio del mundo (incluye el giro de m)
	var r: float = caja.size.length() * 0.5
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = r * 2.15
	mundo.add_child(cam)
	cam.position = centro + Vector3(0.0, 0.35, 1.0).normalized() * r * 4.0
	cam.look_at(centro, Vector3.UP)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var e: int = img.save_png(ProjectSettings.globalize_path(SALIDA))
	print("@@ICONO ", SALIDA, " -> ", e, " caja ", caja)
	quit(0 if e == OK else 1)


func _caja(n: Node, _acum: Transform3D) -> AABB:
	var res := AABB()
	var hay := false
	for vi in n.find_children("*", "VisualInstance3D", true, false):
		var a: AABB = (vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb()
		res = a if not hay else res.merge(a)
		hay = true
	return res