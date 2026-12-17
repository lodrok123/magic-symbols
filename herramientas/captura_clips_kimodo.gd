extends SceneTree
## CAPTURAS de los clips de Kimodo (15/12/2026; arte/animaciones/kimodo_clips.glb vía ClipsFamilia.FUENTE_CLIPS_KIMODO) sobre jugadora_intermedia, tal como los reproduce
## el juego (Pj3D). Una hoja por clip: dos filas (tres cuartos, de lado) × seis instantes. Imprime además duración, bucle y altura de la cadera. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_clips_kimodo.gd -- [carpeta]    (por defecto res://docs/capturas/clips_kimodo)

const ALTO_JUEGO: float = 1.0
const FOTOGRAMAS_ESPERA: int = 6
const CAMARA_PITCH: float = 8.0
const GIROS: Array = [40.0, 90.0]
const TAM_CAMARA: float = 2.2
const LADO_FOTO: int = 700
const LADO_CELDA: int = 350
const FRACCIONES: Array = [0.0, 0.2, 0.4, 0.6, 0.8, 0.99]
const CLIPS: Array = ["kim_sentarse", "kim_sentada", "kim_tumbarse", "kim_tumbada", "kim_llorar", "kim_llorando", "kim_asustarse", "kim_reir", "kim_reir2"]

var _carpeta: String = "res://docs/capturas/clips_kimodo"
var _pj: Pj3D = null
var _cam: Camera3D = null


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_carpeta = a[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_carpeta))
	var gi: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_carpeta).path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	Estado.nuevo()
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.81, 0.91, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(30, 30)
	suelo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.68, 0.45)
	sm.roughness = 1.0
	suelo.material_override = sm
	raiz.add_child(suelo)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	raiz.add_child(_cam)
	_cam.current = true
	root.size = Vector2i(LADO_FOTO, LADO_FOTO)
	_pj = Pj3D.new()
	raiz.add_child(_pj)
	_pj.cargar("jugadora_intermedia")
	_pj.set_alto(ALTO_JUEGO)
	for i in 20:
		await process_frame
	var sk: Skeleton3D = _pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var cadera: int = sk.find_bone("mixamorig_Hips")
	for clip in CLIPS:
		if not _pj._ap.has_animation(clip):
			print("FALTA ", clip)
			continue
		var an: Animation = _pj._ap.get_animation(clip)
		var hoja := Image.create_empty(LADO_CELDA * FRACCIONES.size(), LADO_CELDA * GIROS.size(), false, Image.FORMAT_RGB8)
		var alturas: Array = []
		for r in range(GIROS.size()):
			_pj.rotation_degrees.y = float(GIROS[r])
			for c in range(FRACCIONES.size()):
				if _pj._arbol != null:
					_pj._arbol.active = false
				_pj._ap.active = true
				_pj._ap.play(clip)
				_pj._ap.seek(an.length * float(FRACCIONES[c]), true)
				_pj._ap.pause()
				for _i in FOTOGRAMAS_ESPERA:
					await process_frame
				if r == 0:
					alturas.append("%.2f" % (sk.global_transform * sk.get_bone_global_pose(cadera)).origin.y)
				var foto: Image = await _foto()
				foto.convert(Image.FORMAT_RGB8)
				foto.resize(LADO_CELDA, LADO_CELDA, Image.INTERPOLATE_LANCZOS)
				hoja.blit_rect(foto, Rect2i(0, 0, LADO_CELDA, LADO_CELDA), Vector2i(c * LADO_CELDA, r * LADO_CELDA))
		hoja.save_png(ProjectSettings.globalize_path(_carpeta).path_join(clip + ".png"))
		print("CLIP %-14s %.2f s bucle=%d pistas=%d cadera_y=%s" % [clip, an.length, an.loop_mode, an.get_track_count(), ", ".join(alturas)])
	quit()


func _foto() -> Image:
	var dir := Vector3(0.0, -sin(deg_to_rad(CAMARA_PITCH)), -cos(deg_to_rad(CAMARA_PITCH)))
	_cam.size = TAM_CAMARA
	_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(0, 0.6, 0) - dir * 20.0)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()
