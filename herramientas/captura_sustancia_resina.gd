extends SceneTree
## CAPTURA del shader de sustancia aplicado a la resina (8/12/2026, 3.ª pasada: ficheros resina_v3*). NECESITA VENTANA (GPU):
##   tools\Godot_v4.7.2-stable_win64.exe --path . --resolution 1600x800 --script res://herramientas/captura_sustancia_resina.gd
## Hace, en la carpeta de revisión, con el icono de referencia (arte/iconos/resina.png) pegado arriba a la izquierda:
##   resina_v2.png          · de izquierda a derecha: esfera con el material ANTIGUO plano, pegote del molino (fase 0.7 del goteo, fundido 0), el mismo a fundido 0.6,
##                            la bola de la bomba de resina (lágrima en vuelo) y un jarrón de resina con su desbordamiento
##   resina_v2_goteo_N.png  · un pegote grande en 4 momentos del ciclo: gota pequeña, gota que crece, gota llena y cuello fino, gota ya suelta cayendo
##   resina_v2_fundido_N.png · el mismo pegote con fundido 0.3, 0.6 y 0.85 (escurre y acumula el charco)
## Los pegotes salen más grandes que en el juego (escala 1,6 y 2,6) para poder verlos.

const DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/"
const ICONO: String = "res://arte/iconos/resina.png"
const ANTIGUO: Color = Color(0.85, 0.45, 0.1)
const CY: float = 0.85       ## altura del eje de un molino sobre el suelo (RADIO + 0.1)

var _cont: Node3D = null
var _cam: Camera3D = null


func _initialize() -> void:
	_montar.call_deferred()


func _montar() -> void:
	root.size = Vector2i(1600, 800)
	DirAccess.make_dir_recursive_absolute(DIR)
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = Color(0.20, 0.22, 0.20)
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.55, 0.58, 0.62)
	entorno.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = entorno
	root.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -30, 0)
	sol.light_energy = 1.4
	root.add_child(sol)
	var relleno := OmniLight3D.new()
	relleno.position = Vector3(0, 2.5, 4)
	relleno.light_energy = 1.0
	relleno.omni_range = 14.0
	root.add_child(relleno)
	_cam = Camera3D.new()
	_cam.fov = 35
	root.add_child(_cam)
	_cam.current = true
	_icono()

	# ---- foto general
	_nueva_escena()
	_esfera(Vector3(-3.4, 0.4, 0), 0.22 * 1.6, _material_antiguo())
	var a: ResinaColgante = _colgante(Vector3(-1.8, CY * 1.6, 0), 1.6, 0.0, 1)
	a.ir_a_fase(0.7)
	var b: ResinaColgante = _colgante(Vector3(-0.2, CY * 1.6, 0), 1.6, 0.0, 2)
	b.ir_a_fase(0.7)
	b.poner_fundido(0.6)
	var lz := Lanzable3D.new()
	lz.objeto = "bomba_resina"
	_cont.add_child(lz)
	lz.position = Vector3(1.6, 0.9, 0)
	lz.set_process(false)
	lz.scale = Vector3.ONE * 2.4
	var jarron := Node3D.new()
	jarron.position = Vector3(3.3, 0, 0)
	jarron.scale = Vector3.ONE * 1.6
	_cont.add_child(jarron)
	var cm := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.3
	cil.bottom_radius = 0.22
	cil.height = 0.5
	cm.mesh = cil
	cm.position = Vector3(0, 0.25, 0)
	var mj := StandardMaterial3D.new()
	mj.albedo_color = Color(0.5, 0.35, 0.25)
	cm.material_override = mj
	jarron.add_child(cm)
	JarronCargado.poner_marca(jarron, "resina", 0.5)
	_cam.position = Vector3(0.0, 1.3, 8.0)
	_cam.look_at(Vector3(0.0, 0.9, 0.0))
	await _foto("resina_v4")

	# ---- fundido: escurre y deja el charco
	for i in 3:
		_nueva_escena()
		var c: ResinaColgante = _colgante(Vector3(0, CY * 2.6, 0), 2.6, 0.0, 1)
		c.ir_a_fase(0.7)
		c.poner_fundido([0.3, 0.6, 0.85][i])
		_cam_solo()
		await _foto("resina_v4_fundido_%d" % (i + 1))

	# ---- primer plano del charco (el mismo encuadre que el de la v3) y de perfil rasante
	_nueva_escena()
	var ch: ResinaColgante = _colgante(Vector3(0, CY * 2.6, 0), 2.6, 0.0, 1)
	ch.ir_a_fase(0.7)
	ch.poner_fundido(0.6)
	_cam.position = Vector3(0.6, 0.9, 3.4)
	_cam.look_at(Vector3(0.0, 0.25, 0.0))
	await _foto("resina_v4_charco")
	_cam.position = Vector3(1.2, 0.16, 3.6)
	_cam.look_at(Vector3(0.0, 0.2, 0.0))
	await _foto("resina_v4_charco_perfil")

	# ---- jarrón de cerca
	_nueva_escena()
	var j2 := Node3D.new()
	j2.scale = Vector3.ONE * 3.0
	_cont.add_child(j2)
	var cm2 := MeshInstance3D.new()
	var cil2 := CylinderMesh.new()
	cil2.top_radius = 0.3
	cil2.bottom_radius = 0.22
	cil2.height = 0.5
	cm2.mesh = cil2
	cm2.position = Vector3(0, 0.25, 0)
	var mj2 := StandardMaterial3D.new()
	mj2.albedo_color = Color(0.5, 0.35, 0.25)
	cm2.material_override = mj2
	j2.add_child(cm2)
	JarronCargado.poner_marca(j2, "resina", 0.5)
	_cam.position = Vector3(0.5, 2.4, 4.6)
	_cam.look_at(Vector3(0.0, 1.0, 0.0))
	await _foto("resina_v4_jarron")
	quit()


func _cam_solo() -> void:
	_cam.position = Vector3(0.0, 1.4, 6.2)
	_cam.look_at(Vector3(0.0, 1.05, 0.0))


func _nueva_escena() -> void:
	if _cont != null:
		_cont.queue_free()
	_cont = Node3D.new()
	root.add_child(_cont)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 6)
	suelo.mesh = pm
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.42, 0.36)
	suelo.material_override = ms
	_cont.add_child(suelo)


func _colgante(pos: Vector3, escala: float, fase: float, semilla: int = 0) -> ResinaColgante:
	var c := ResinaColgante.new()
	c.montar(CY - 0.12, 0.12, fase, true, true, 1.0, semilla)
	c.position = pos
	c.scale = Vector3.ONE * escala
	_cont.add_child(c)
	return c


func _foto(nombre: String) -> void:
	for i in 12:
		await process_frame
	var err: int = root.get_texture().get_image().save_png(DIR + nombre + ".png")
	print("captura: ", nombre, " err=", err)


func _icono() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(ICONO))
	if img == null:
		return
	var capa := CanvasLayer.new()
	root.add_child(capa)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.position = Vector2(10, 10)
	tr.size = Vector2(230, 230)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	capa.add_child(tr)
	var et := Label.new()
	et.text = "referencia: arte/iconos/resina.png"
	et.position = Vector2(14, 240)
	capa.add_child(et)


func _material_antiguo() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ANTIGUO
	mat.roughness = 0.25
	mat.emission_enabled = true
	mat.emission = ANTIGUO * 0.25
	return mat


func _esfera(pos: Vector3, radio: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radio
	sm.height = radio * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	_cont.add_child(mi)
	return mi
