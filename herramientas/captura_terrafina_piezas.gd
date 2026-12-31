extends SceneTree
## Fotos de las escenas exportadas de Terra Fina, para comparar las de cajas (arte/terra_fina_pueblo/) con las del ensayo de las piezas de
## Meshy (herramientas/terra_fina_codex/piezas_meshy.py --ensayo). Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_piezas -Ventana
## Con -Extra se puede pedir:
##   --pref=antes|despues   solo una de las dos (sin él, las dos)
##   --escenas=<carpeta>    de dónde cargar (con --pref)
##   --zona=ciudad|valle    solo una zona (sin él, las dos)
##   --vistas=a,b           solo las vistas cuyo nombre contenga alguno de esos trozos
##   --listar               escribe dónde ha quedado cada pieza (coordenadas de maqueta)
## Guarda output/terrafina_piezas/<antes|despues>_<vista>.png (1600x900). No toca partidas ni nada de arte/.

const ACTUAL := "res://arte/terra_fina_pueblo/"
const ENSAYO := "user://terrafina_piezas/"
const SALIDA := "res://output/terrafina_piezas/"
const ESCALA := 1.0 / 2.2
const ZONAS := {
	"ciudad": ["mourindade_plaza", "mourindade_baja", "mourindade_cierre", "mourindade_fondo"],
	"valle": ["valle_aldea", "valle_naturaleza", "valle_titan", "valle_horizonte"],
}
## [nombre, punto al que se mira (maqueta), rumbo (0 = mirando al norte, 90 = mirando al oeste), elevación (°), distancia (u del juego), fov]
## `casa_mid_camara_a` usa el preajuste A4 del juego (55°, 36°, 7 u).
const VISTAS := {
	"ciudad": [
		["casa_mid_camara_a", Vector3(-11.45, 5.4, -10.6), 0.0, 36.0, 7.0, 55.0],
		["casa_mid_cerca", Vector3(-11.45, 6.9, -11.6), 0.0, 12.0, 4.4, 50.0],
		["norte_oeste", Vector3(-12.5, 6.3, -11.8), 0.0, 24.0, 8.5, 55.0],
		["norte_este", Vector3(12.5, 6.3, -12.0), 0.0, 24.0, 8.5, 55.0],
		["galeria_oeste", Vector3(-11.0, 11.4, -12.4), 0.0, 20.0, 7.5, 55.0],
		["galeria_este", Vector3(14.0, 11.4, -12.4), 0.0, 20.0, 7.5, 55.0],
		["galeria_lateral", Vector3(25.0, 9.0, 4.0), -90.0, 24.0, 7.0, 55.0],
		["talud_oeste", Vector3(-13.0, 2.6, 3.4), 0.0, 30.0, 7.5, 55.0],
		["talud_este", Vector3(15.9, 2.6, 3.4), 0.0, 30.0, 7.5, 55.0],
		["mercado", Vector3(12.8, 1.2, 8.0), 0.0, 36.0, 7.0, 55.0],
		["primer_plano_galeria", Vector3(-9.6, 11.6, -12.4), 0.0, 14.0, 3.4, 45.0],
		["primer_plano_puerta_toldo", Vector3(-6.0, 6.0, -11.9), 12.0, 18.0, 3.6, 45.0],
		["primer_plano_toldo_rojo", Vector3(-16.9, 6.0, -12.6), -14.0, 18.0, 3.8, 45.0],
		["primer_plano_balcon", Vector3(-15.72, 3.9, 3.5), 14.0, 20.0, 3.8, 45.0],
		["primer_plano_barandilla", Vector3(16.9, 8.0, -12.0), -12.0, 16.0, 3.8, 45.0],
	],
	"valle": [
		["valle_templo", Vector3(4.0, 7.0, -12.0), 0.0, 18.0, 8.0, 55.0],
		["valle_porton", Vector3(4.0, 5.4, -12.0), 0.0, 8.0, 4.2, 50.0],
		["valle_casas_norte", Vector3(-20.2, 12.2, -17.6), 0.0, 24.0, 8.0, 55.0],
		["valle_casas_norte_este", Vector3(23.4, 11.2, -17.6), 0.0, 24.0, 8.0, 55.0],
		["valle_casa_oeste", Vector3(-27.6, 7.0, -4.6), 75.0, 20.0, 6.5, 55.0],
		["valle_casa_este", Vector3(27.8, 7.0, 2.4), -75.0, 20.0, 6.5, 55.0],
		["valle_bajada", Vector3(19.0, 2.0, 12.0), 0.0, 26.0, 6.0, 55.0],
		["valle_balcon_cerca", Vector3(-22.3, 9.0, -10.8), 12.0, 18.0, 3.8, 45.0],
		["valle_salida_cantera", Vector3(19.0, 2.4, 12.2), 0.0, 14.0, 3.8, 45.0],
		["valle_cantera", Vector3(-18.0, 5.5, -11.0), 0.0, 24.0, 7.0, 55.0],
	],
}

var _sub: SubViewport
var _cam: Camera3D
var _env: Environment
var _sol: DirectionalLight3D
var _mundo: Node3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var pref := ""
	var escenas := ""
	var zonas: Array = ["ciudad", "valle"]
	var filtro: PackedStringArray = []
	var listar := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pref="):
			pref = a.substr(7)
		elif a.begins_with("--escenas="):
			escenas = a.substr(10).trim_suffix("/") + "/"
		elif a.begins_with("--zona="):
			zonas = [a.substr(7)]
		elif a.begins_with("--vistas="):
			filtro = a.substr(9).split(",", false)
		elif a == "--listar":
			listar = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_montar_estudio()
	var tandas: Array = [["antes", ACTUAL], ["despues", ENSAYO]]
	if pref != "":
		tandas = [[pref, escenas if escenas != "" else (ACTUAL if pref == "antes" else ENSAYO)]]
	var fallos := 0
	for tanda: Array in tandas:
		for zona: String in zonas:
			fallos += await _zona(zona, tanda[0], tanda[1], filtro, listar)
	print("FALLOS: %d" % fallos)
	quit(1 if fallos > 0 else 0)


func _montar_estudio() -> void:
	_sub = SubViewport.new()
	_sub.size = Vector2i(1600, 900)
	_sub.own_world_3d = true
	_sub.msaa_3d = Viewport.MSAA_4X
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	_env = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = _env
	_sub.add_child(we)
	_sol = DirectionalLight3D.new()
	_sub.add_child(_sol)
	_cam = Camera3D.new()
	_sub.add_child(_cam)


## El ambiente de cada nivel (escenas/terra_fina_plaza.gd y terra_fina_valle.gd), sin lo que solo cambia el aspecto a lo lejos.
func _ambiente(zona: String) -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ssao_enabled = true
	if zona == "ciudad":
		_env.background_color = Color(0.030, 0.043, 0.085)
		_env.ambient_light_color = Color(0.42, 0.52, 0.80)
		_env.ambient_light_energy = 0.34
		_env.tonemap_exposure = 0.78
		_sol.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
		_sol.light_color = Color(0.55, 0.68, 1.0)
		_sol.light_energy = 0.12
		_sol.shadow_enabled = false
	else:
		_env.background_color = Color(0.55, 0.70, 0.86)
		_env.ambient_light_color = Color(0.62, 0.70, 0.86)
		_env.ambient_light_energy = 0.55
		_env.tonemap_exposure = 0.8
		_sol.rotation_degrees = Vector3(-41.0, 43.0, 0.0)
		_sol.light_color = Color(1.0, 0.92, 0.78)
		_sol.light_energy = 1.1
		_sol.shadow_enabled = true


func _zona(zona: String, pref: String, carpeta: String, filtro: PackedStringArray, listar: bool) -> int:
	_ambiente(zona)
	_mundo = Node3D.new()
	_mundo.scale = Vector3.ONE * ESCALA
	_sub.add_child(_mundo)
	var cargadas := 0
	var faroles := PackedVector3Array()
	for nombre: String in ZONAS[zona]:
		var ruta: String = carpeta + nombre + ".scn"
		if not FileAccess.file_exists(ruta):
			print("FALLO no está ", ruta)
			continue
		var escena := (load(ruta) as PackedScene).instantiate() as Node3D
		_mundo.add_child(escena)
		faroles.append_array(escena.get_meta("faroles", PackedVector3Array()))
		cargadas += 1
	for luz: OmniLight3D in _mundo.find_children("*", "OmniLight3D", true, false):
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.55 if zona == "ciudad" else 0.5
		luz.light_specular = 0.1
	for f in faroles:
		var luz := OmniLight3D.new()
		luz.position = f * ESCALA
		luz.light_color = Color(1.0, 0.66, 0.32)
		luz.light_energy = 0.55
		luz.light_specular = 0.1
		luz.omni_range = 4.29 * ESCALA
		_sub.add_child(luz)
		luz.add_to_group("farol_foto")
	if listar:
		for n: Node3D in _mundo.find_children("Pieza_*", "Node3D", true, false):
			var m: Vector3 = n.global_position / ESCALA
			print("EN ", n.name, " ", m.snappedf(0.01), " k=%.2f" % (n.global_basis.get_scale().x / ESCALA))
	var fallos := 0 if cargadas == (ZONAS[zona] as Array).size() else 1
	for v: Array in VISTAS[zona]:
		var nombre: String = v[0]
		if not filtro.is_empty() and not Array(filtro).any(func(t: String) -> bool: return nombre.contains(t)):
			continue
		var mira: Vector3 = (v[1] as Vector3) * ESCALA
		var rumbo := deg_to_rad(float(v[2]))
		var el := deg_to_rad(float(v[3]))
		var h := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, rumbo)
		var dir := Vector3(h.x * cos(el), -sin(el), h.z * cos(el))
		_cam.fov = v[5]
		_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mira - dir * float(v[4]))
		_cam.make_current()
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var ruta: String = SALIDA + pref + "_" + nombre + ".png"
		if _sub.get_texture().get_image().save_png(ProjectSettings.globalize_path(ruta)) == OK:
			print("OK foto ", ruta)
		else:
			print("FALLO foto ", ruta)
			fallos += 1
	for luz in get_nodes_in_group("farol_foto"):
		luz.free()
	_mundo.free()
	return fallos
