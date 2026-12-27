extends SceneTree
## CAPTURAS de clips sueltos de cualquier personaje, tal como los reproduce el juego (Pj3D, con sus correcciones de revisión). Una hoja por clip: dos filas
## (tres cuartos, de frente) × seis instantes. Imprime duración y pistas, o FALTA si el personaje no tiene el clip. NECESITA VENTANA:
##   godot --path . --script res://herramientas/captura_clips_pj.gd -- <id> <clip1,clip2,...> [carpeta] [alto_camara] [altura_centro] [fuente:<glb>|<referencia>]    (por defecto res://docs/capturas/clips_pj, 1.7, 0.55)
## Séptimo argumento `gif:<n>`: en vez de la hoja, n fotogramas sueltos de tres cuartos en <carpeta>/gif_fotogramas (para hacer GIF; pasa `-` como sexto si no hay fuente).
## Con `fuente:` prueba sobre el personaje los clips de un GLB que aún no tiene en ClipsFamilia.FUENTES (p. ej. los candidatos de Kimodo en un goblin).
## Los nombres son de CLIP (los de Pj3D.lista_clips()), no de rol. Con «?» como lista imprime los clips del personaje y sale.

const ALTO_JUEGO: float = 1.0
const FOTOGRAMAS_ESPERA: int = 6
const CAMARA_PITCH: float = 8.0
const GIROS: Array = [40.0, 0.0]
const TAM_CAMARA: float = 1.7
const LADO_FOTO: int = 700
const LADO_CELDA: int = 350
const FRACCIONES: Array = [0.0, 0.2, 0.4, 0.6, 0.8, 0.99]

var _cam: Camera3D = null
var _tam: float = TAM_CAMARA
var _centro_y: float = 0.55


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		push_error("uso: -- <id> <clip1,clip2,...> [carpeta]")
		quit(2)
		return
	var carpeta: String = a[2] if a.size() > 2 and a[2] != "" else "res://docs/capturas/clips_pj"
	if a.size() > 3:
		_tam = float(a[3])           # alto de lo que encuadra la cámara (u); 0.9 = medio cuerpo
	if a.size() > 4:
		_centro_y = float(a[4])      # altura a la que mira
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	var gi: FileAccess = FileAccess.open(ProjectSettings.globalize_path(carpeta).path_join(".gdignore"), FileAccess.WRITE)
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
	var pj := Pj3D.new()
	raiz.add_child(pj)
	pj.cargar(a[0])
	pj.set_alto(ALTO_JUEGO)
	for i in 20:
		await process_frame
	if a.size() > 5 and a[5].begins_with("fuente:"):
		# PRUEBA de una fuente de clips que el personaje aún no tiene: fuente:<ruta_glb>|<clip de referencia>. Trae todos sus clips con su nombre (ClipsFamilia).
		var p: PackedStringArray = a[5].trim_prefix("fuente:").split("|")
		var sks: Array[Node] = pj._modelo.find_children("*", "Skeleton3D", true, false)
		var traidos: Dictionary = {}
		ClipsFamilia._traer_de({"ruta": p[0], "referencia": p[1], "clips": {}}, pj._modelo, sks[0] as Skeleton3D, traidos, ClipsFamilia.alinear_de(a[0]))
		var lib: AnimationLibrary = pj._ap.get_animation_library("")
		for k in traidos:
			if not lib.has_animation(k):
				lib.add_animation(k, traidos[k])
		print("FUENTE de prueba: %d clips traídos (%s)" % [traidos.size(), ", ".join(traidos.keys())])
	# 27/12/2026: en los clips del chamán y el druida el bastón va en la mano (en el juego lo agarra Pj3D al reproducir el rol).
	for c in a[1].split(","):
		if AnimacionesChamanDruida.ROLES.has(c):
			pj.agarrar_baston(true, 0.0)
	if a[1] == "?":
		print("CLIPS de %s: %s" % [a[0], ", ".join(pj.lista_clips())])
		quit()
		return
	var n_gif: int = int(a[6].trim_prefix("gif:")) if a.size() > 6 and a[6].begins_with("gif:") else 0
	for clip in a[1].split(","):
		if pj._ap == null or not pj._ap.has_animation(clip):
			print("FALTA ", clip)
			continue
		var an: Animation = pj._ap.get_animation(clip)
		pj.poner_agarre_baston(AnimacionesChamanDruida.agarre_de(clip), true)      # 27/12/2026: cada clip coge el bastón a su altura
		if n_gif > 0:
			# MODO GIF: n fotogramas de tres cuartos, uno por archivo en <carpeta>/gif_fotogramas/<id>_<clip>_NN.png (herramientas/resumen_candidatos_kimodo.py los junta).
			var dir_f: String = ProjectSettings.globalize_path(carpeta).path_join("gif_fotogramas")
			DirAccess.make_dir_recursive_absolute(dir_f)
			pj.rotation_degrees.y = float(GIROS[0])
			var n_f: int = ceili(an.length * float(n_gif))      # gif:<n> = fotogramas por segundo de clip (tiempo real si el GIF va a n fps)
			for c in range(n_f):
				if pj._arbol != null:
					pj._arbol.active = false
				pj._ap.active = true
				pj._ap.play(clip)
				pj._ap.seek(minf(float(c) / float(n_gif), an.length), true)
				pj._ap.pause()
				for _i in 2:
					await process_frame
				var fg: Image = await _foto()
				fg.convert(Image.FORMAT_RGB8)
				fg.resize(LADO_CELDA, LADO_CELDA, Image.INTERPOLATE_LANCZOS)
				fg.save_png(dir_f.path_join("%s_%s_%02d.png" % [a[0], clip.replace("/", "_"), c]))
			print("GIF  %-24s %d fotogramas" % [clip, n_f])
			continue
		var hoja := Image.create_empty(LADO_CELDA * FRACCIONES.size(), LADO_CELDA * GIROS.size(), false, Image.FORMAT_RGB8)
		for r in range(GIROS.size()):
			pj.rotation_degrees.y = float(GIROS[r])
			for c in range(FRACCIONES.size()):
				if pj._arbol != null:
					pj._arbol.active = false
				pj._ap.active = true
				pj._ap.play(clip)
				pj._ap.seek(an.length * float(FRACCIONES[c]), true)
				pj._ap.pause()
				for _i in FOTOGRAMAS_ESPERA:
					await process_frame
				var foto: Image = await _foto()
				foto.convert(Image.FORMAT_RGB8)
				foto.resize(LADO_CELDA, LADO_CELDA, Image.INTERPOLATE_LANCZOS)
				hoja.blit_rect(foto, Rect2i(0, 0, LADO_CELDA, LADO_CELDA), Vector2i(c * LADO_CELDA, r * LADO_CELDA))
		hoja.save_png(ProjectSettings.globalize_path(carpeta).path_join("%s_%s.png" % [a[0], clip.replace("/", "_")]))
		print("CLIP %-24s %.2f s pistas=%d" % [clip, an.length, an.get_track_count()])
	quit()


func _foto() -> Image:
	var dir := Vector3(0.0, -sin(deg_to_rad(CAMARA_PITCH)), -cos(deg_to_rad(CAMARA_PITCH)))
	_cam.size = _tam
	_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(0, _centro_y, 0) - dir * 20.0)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()
