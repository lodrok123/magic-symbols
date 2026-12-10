extends "res://herramientas/escenario_base.gd"
## SOLO CAPTURA (9/12, Brazal del Resguardo): la jugadora del juego con el brazal en el antebrazo izquierdo. No prueba nada salvo que el brazal esté puesto. CON VENTANA:
##   Godot_v4.7.2-stable_win64.exe --fixed-fps 30 --resolution 1280x720 --path . --script res://herramientas/captura_brazal_resguardo.gd
## Fotos con la cámara del juego y con un plano cercano del brazo: en reposo, con la guardia alzada y con cada infusión (guardia alzada y luego baja).
## Salida: docs/capturas/brazal_resguardo_2026-12-10/<estado>_<juego|cerca|brazo>.png

const DESDE := Vector2i(6, 24)
const SALIDA: String = "res://docs/capturas/brazal_resguardo_2026-12-10/"

var pj: Pj3D = null
var sv: SubViewport = null
var cam: Camera3D = null
var sv2: SubViewport = null
var cam2: Camera3D = null


func _foto(nombre: String) -> void:
	_encuadrar()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + nombre + "_juego.png"))
	sv.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + nombre + "_cerca.png"))
	sv2.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA + nombre + "_brazo.png"))


func _encuadrar() -> void:
	var base: Vector3 = jugador.global_position
	var alto: float = pj.alto_modelo() * pj.scale.y
	var obj: Vector3 = base + Vector3(0.0, alto * 0.5, 0.0)
	var fr: Vector3 = pj.global_transform.basis.z.normalized()        # el modelo mira a +Z
	var lado: Vector3 = pj.global_transform.basis.x
	cam.global_position = obj + (fr * 1.9 + lado * 1.2 + Vector3.UP * 0.5) * alto
	cam.look_at(obj, Vector3.UP)
	var br: Node3D = pj.pieza_equipo(Equipo3D.BRAZAL_ID)
	if br != null:
		var p: Vector3 = br.global_position
		cam2.global_position = p + (fr * 0.45 + lado * 0.45 + Vector3.UP * 0.12) * alto
		cam2.look_at(p, Vector3.UP)


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	colocar_jugador(DESDE)
	await avanzar(40)
	pj = jugador.get("pj") as Pj3D
	var br: Node3D = pj.pieza_equipo(Equipo3D.BRAZAL_ID) if pj != null else null
	_ok("0 la jugadora lleva el brazal", br != null)
	sv = SubViewport.new(); sv.size = Vector2i(1280, 720); sv.world_3d = root.world_3d; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	cam = Camera3D.new(); cam.fov = 40.0; sv.add_child(cam); cam.current = true
	sv2 = SubViewport.new(); sv2.size = Vector2i(900, 900); sv2.world_3d = root.world_3d; sv2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv2)
	cam2 = Camera3D.new(); cam2.fov = 30.0; sv2.add_child(cam2); cam2.current = true
	await avanzar_s(1.0)
	await _foto("1_reposo")
	Input.action_press("guardia")
	await avanzar_s(0.6)
	var gd: Guardia = jugador.guardia
	_ok("1 guardia alzada", gd != null and gd.levantada)
	await _foto("2_guardia")
	var n: int = 3
	for id in ["bomba_resina", "tarro_baba", "bomba_humo", "odre_rocio"]:
		Estado.i().agregar(id, 1)
		gd.aguante = Guardia.AGUANTE_MAX
		var ok: bool = gd.infundir(id)
		print("INFUSIÓN ", id, " → ", ok)
		await avanzar_s(0.5)
		await _foto("%d_%s_alzada" % [n, id])
		Input.action_release("guardia")
		await avanzar_s(0.6)
		await _foto("%d_%s_baja" % [n, id])
		Input.action_press("guardia")
		await avanzar_s(0.6)
		n += 1
	Input.action_release("guardia")
	print("CAPTURAS EN ", ProjectSettings.globalize_path(SALIDA))
