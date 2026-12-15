extends "res://herramientas/captura_salas_montados.gd"
## 16/12/2026 · ANTES Y DESPUÉS del fondo con imágenes (interruptor `fondo_imagenes`): las mismas vistas del borde del mapa con los árboles de fondo
## como modelos y como imágenes. La cámara es propia, con el encuadre de la cámara A4 (55° de campo, 36° de elevación, 7 u), mirando hacia fuera
## del mapa, que es donde más se ve el fondo. NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_fondo_imagenes.gd
## Deja output/fondo_imagenes/<vista>_modelos.jpg y <vista>_imagenes.jpg, e imprime los triángulos dibujados en cada una.

const ARTE := preload("res://presentacion/arte_bosque.gd")
## [nombre, casilla de la jugadora, hacia dónde mira la cámara (grados; 0 = norte, 90 = este), elevación, distancia]
const VISTAS: Array = [
	["entrada_este", Vector2i(45, 11), 90.0, 36.0, 7.0],
	["balsa_sureste", Vector2i(45, 18), 135.0, 36.0, 7.0],
	["claro_norte", Vector2i(40, 9), 0.0, 36.0, 7.0],
	["este_rasante", Vector2i(45, 11), 90.0, 20.0, 9.0],
]


func _escenario() -> void:
	kit_de_pruebas = false
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaDemoNovedades.tscn", false, 3000)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	await avanzar_s(3.0)
	_ocultar_paneles()
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 400.0
	maqueta.add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/fondo_imagenes"))
	for modo in [false, true]:
		maqueta.set("fondo_imagenes", modo)
		ARTE._montar_fondo(maqueta)
		if maqueta.has_method("_cerca_camara_decorado"):
			maqueta.call("_cerca_camara_decorado", 5.0)
		var fondo: Node = maqueta.get_node("ArteFondoBosque")
		var tarjetas: int = 0
		var modelos: int = 0
		for n in fondo.get_children():
			if n is MultiMeshInstance3D:
				if String(n.name).begins_with("Imagenes_"):
					tarjetas += (n as MultiMeshInstance3D).multimesh.instance_count
				else:
					modelos += (n as MultiMeshInstance3D).multimesh.instance_count
		print("FONDO %s · %d árboles de modelo · %d de imagen" % ["con imágenes" if modo else "solo modelos", modelos, tarjetas])
		_ok("fondo %s montado" % ("con imágenes" if modo else "solo modelos"), modelos > 0 and (tarjetas > 0) == modo)
		for v in VISTAS:
			var pie: Vector3 = Terreno3D.centro_de(v[1], 0.0)
			if not String(v[0]).begins_with("fuera"):
				colocar_jugador(v[1])
				await avanzar_s(1.0)
				pie = jugador.global_position
			var ang: float = deg_to_rad(float(v[2]))
			var hacia := Vector3(sin(ang), 0.0, -cos(ang))
			var el: float = deg_to_rad(float(v[3]))
			var mira: Vector3 = pie + hacia * 4.0 + Vector3.UP * 0.8
			cam.global_position = mira - hacia * cos(el) * float(v[4]) + Vector3.UP * sin(el) * float(v[4])
			cam.look_at(mira, Vector3.UP)
			await avanzar(20)
			var tris: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			await _foto_normal("res://output/fondo_imagenes/%s_%s.jpg" % [v[0], "imagenes" if modo else "modelos"])
			print("VISTA %s · %s · %d triángulos en el fotograma" % [v[0], "imágenes" if modo else "modelos", tris])
