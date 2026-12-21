extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · ¿QUÉ SHADER DE UN IMPACTO TARDA SEGUNDOS LA PRIMERA VEZ QUE SE DIBUJA EN JUEGO? CON VENTANA:
##   godot --path . --resolution 1280x720 -s res://herramientas/medir_shader_estreno.gd -- [escena=res://escenas/Bosque01C.tscn] [shaders=calor,aro_choque,abanico_impacto]
## Con el nivel cargado y el velo levantado, pone delante de la cámara un cuadrado con cada shader (uno tras otro, cada uno 12 fotogramas) y dice el peor
## fotograma de cada uno y los pipelines compilados. Si CalentadorShaders los hubiera estrenado de verdad, saldría ~lo normal.

const RUTAS: Dictionary = {
	"calor": "res://presentacion/vfx/shaders/calor.gdshader",
	"aro_choque": "res://presentacion/vfx/toy/aro_choque.gdshader",
	"abanico_impacto": "res://presentacion/vfx/toy/abanico_impacto.gdshader",
	"halo_impacto": "res://presentacion/vfx/toy/halo_impacto.gdshader",
}


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE))


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	var nombres: Array = ["calor", "aro_choque", "abanico_impacto"]
	var tamano: float = 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("shaders="):
			nombres = Array(a.substr(8).split(","))
		elif a.begins_with("tam="):
			tamano = float(a.substr(4))
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	await avanzar_s(2.0)
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	for n in nombres:
		var sh: Shader = load(String(RUTAS[n])) as Shader
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(tamano, tamano)
		mi.mesh = q
		mi.material_override = mat
		maqueta.add_child(mi)
		mi.global_position = jugador.global_position + Vector3(0.0, 1.0, 0.0)
		var peor: float = 0.0
		var pipes0: int = _pipes()
		var t_prev: int = Time.get_ticks_usec()
		for i in 12:
			await process_frame
			var t: int = Time.get_ticks_usec()
			peor = maxf(peor, float(t - t_prev) / 1000.0)
			t_prev = t
		print("@@ESTRENO %-18s peor fotograma %8.1f ms · pipelines compilados %d" % [n, peor, _pipes() - pipes0])
		mi.queue_free()
		await process_frame
	print("@@ESTRENO fin")
