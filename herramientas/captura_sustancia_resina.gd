extends SceneTree
## CAPTURA del shader de sustancia aplicado a la resina (8/12/2026). NECESITA VENTANA (GPU):
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_sustancia_resina.gd
## De izquierda a derecha: esfera con el material ANTIGUO plano, pegote del molino (esfera + hilo) a fundido 0, otro a fundido 0.6,
## la bola de la bomba de resina y la marca (aro + tapón) de un jarrón cargado de resina.
## Salida: C:\Users\pablo\Documents\magic-symbols\revision_resina_2026-12-08\resina.png

const SALIDA: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/resina.png"
const ANTIGUO: Color = Color(0.85, 0.45, 0.1)


func _initialize() -> void:
	_montar.call_deferred()


func _montar() -> void:
	root.size = Vector2i(1600, 800)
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
	relleno.position = Vector3(0, 2, 3)
	relleno.light_energy = 1.0
	relleno.omni_range = 12.0
	root.add_child(relleno)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 6)
	suelo.mesh = pm
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.42, 0.36)
	suelo.material_override = ms
	suelo.position = Vector3(0, -0.5, 0)
	root.add_child(suelo)

	# 1 · material antiguo
	_esfera(Vector3(-2.5, 0, 0), 0.22, _material_antiguo())
	# 2 y 3 · pegote del molino (esfera + hilo) a fundido 0 y 0.6
	_pegote(Vector3(-1.2, 0, 0), 0.0)
	_pegote(Vector3(0.1, 0, 0), 0.6)
	# 4 · bola de la bomba de resina (el lanzable de verdad)
	var lz := Lanzable3D.new()
	lz.objeto = "bomba_resina"
	root.add_child(lz)
	lz.position = Vector3(1.2, 0, 0)
	lz.set_process(false)
	lz.scale = Vector3.ONE * 1.7
	# 5 · marca de un jarrón de resina
	var jarron := Node3D.new()
	jarron.position = Vector3(2.5, -0.3, 0)
	root.add_child(jarron)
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
	var marca: Node3D = JarronCargado.poner_marca(jarron, "resina", 0.5)
	marca.scale = Vector3.ONE * 1.0

	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.3, 4.4)
	cam.fov = 40
	root.add_child(cam)
	cam.look_at(Vector3(0, -0.05, 0))
	cam.current = true

	for i in 20:
		await process_frame
	await create_timer(1.0).timeout
	DirAccess.make_dir_recursive_absolute(SALIDA.get_base_dir())
	var err: int = root.get_texture().get_image().save_png(SALIDA)
	print("captura: ", SALIDA, " err=", err)
	quit()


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
	root.add_child(mi)
	return mi


## Igual que `Molino3D._montar_resina`: esfera de 0,22 y el hilo que cuelga.
func _pegote(pos: Vector3, fundido: float) -> void:
	var mat := Sustancias.resina()
	Sustancias.poner_fundido(mat, fundido)
	var bola := _esfera(pos, 0.22, mat)
	bola.mesh.height = 0.36
	var hilo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.09
	cm.height = 0.5
	hilo.mesh = cm
	hilo.material_override = mat
	hilo.position = pos + Vector3(0.0, -cm.height * 0.5, 0.0)
	root.add_child(hilo)
