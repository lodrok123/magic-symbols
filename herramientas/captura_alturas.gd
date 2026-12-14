extends SceneTree
## REVISIÓN DE ALTURAS (8/12/2026). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_alturas.gd -- <carpeta> [bosque,cueva,ruinas] [antes,despues]
## Abre el laboratorio de alturas de cada estilo (laboratorios/lab_alturas/LabAlturas*.tscn: −1 foso y poza, 0, +1 y +2) y lo fotografía
## con la cámara del juego (ortográfica, mirando al norte): una vista general y tres de cerca, en ANTES (paredes de hoy) y DESPUÉS
## (acabado C, ParedAltura3D). Archivos: <estilo>_<vista>_<antes|despues>.png. Mide también el material del costado de hoy (MEDIDA).
## Trampa: la cámara del juego sigue a la jugadora aunque se le quite `_jugador`; para encuadrar se lleva a la jugadora al foco.
const S: float = 2.3
const ESCENAS: Dictionary = {
	"bosque": "res://laboratorios/lab_alturas/LabAlturasBosque.tscn",
	"cueva": "res://laboratorios/lab_alturas/LabAlturasCueva.tscn",
	"ruinas": "res://laboratorios/lab_alturas/LabAlturasRuinas.tscn",
}
## [casilla x, casilla y, tamaño de cámara, nivel de la y del foco]
const VISTAS: Dictionary = {
	"general": [8.5, 6.0, 15.0, 0],
	"pared_2": [12.5, 4.5, 5.5, 1],
	"escalon_1_2": [5.0, 4.0, 5.5, 1],
	"foso": [4.5, 8.5, 5.0, 0],
	"esquina": [8.5, 5.0, 3.5, 1],            # 11/12: de cerca, la esquina saliente sureste del +1 (casilla 8,5) y el encuentro con el +2
	"esquina_2": [14.5, 3.0, 3.5, 1],         # la esquina saliente del +2 en el este (casilla 15,3)
}


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		push_error("uso: -- <carpeta> [bosque,cueva,ruinas] [antes,despues]")
		quit(2)
		return
	var carpeta: String = a[0]
	var estilos: PackedStringArray = (a[1] if a.size() > 1 else "bosque,cueva,ruinas").split(",")
	var modos: PackedStringArray = (a[2] if a.size() > 2 else "antes,despues").split(",")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(carpeta)
	for est in estilos:
		await _un_estilo(String(est), carpeta, modos)
	quit()


func _un_estilo(est: String, carpeta: String, modos: PackedStringArray) -> void:
	var m: Node3D = (load(ESCENAS[est]) as PackedScene).instantiate() as Node3D
	root.add_child(m)
	for _i in 120:
		await process_frame
	m.call("montar_alturas")
	for _i in 60:        # el labio viejo de los escalones lo rehace la maqueta al sondear alturas (cada 0,5 s)
		await process_frame
	_ocultar_ui(root)
	_medir(m, est)
	var jug: Node3D = m.get("_jugador") as Node3D
	for modo in modos:
		m.call("aplicar_modo", modo == "despues")
		for k in VISTAS.keys():
			var v: Array = VISTAS[k]
			var foco := Vector3((float(v[0]) + 0.5) * S, Terreno3D.alto_suelo + float(int(v[3])) * Terreno3D.ALTO_NIVEL, (float(v[1]) + 0.5) * S)
			if jug != null:
				var cf := Vector2i(int(v[0]), int(v[1]))
				jug.position = Terreno3D.centro_de(cf, Terreno3D.y_pies(cf))
			m.set("_foco", foco)
			m.set("_tam_camara", float(v[2]))
			var cam: Camera3D = m.get("_camara") as Camera3D
			cam.size = float(v[2])
			m.call("_colocar_camara")
			for _i in 40:
				await process_frame
			var img: Image = root.get_viewport().get_texture().get_image()
			var ruta: String = "%s/%s_%s_%s.png" % [carpeta, est, k, modo]
			img.save_png(ruta)
			print("captura ", ruta)
	Jugador3D.tope_niveles_nivel = 0
	m.queue_free()
	for _i in 10:
		await process_frame


## Datos del material de los costados de hoy: textura, repeticiones y cuántos texeles caen en una pared de un nivel.
func _medir(m: Node3D, est: String) -> void:
	var ml: Material = m.get("_mat_lado_suelo") as Material
	if ml is StandardMaterial3D:
		var sm := ml as StandardMaterial3D
		var t: Texture2D = sm.albedo_texture
		var tam: Vector2i = Vector2i(t.get_width(), t.get_height()) if t != null else Vector2i.ZERO
		var rep: Vector3 = sm.uv1_scale
		var u_por_tile: Vector2 = Vector2(1.0 / rep.x, 1.0 / rep.y) if rep.x > 0.0 and rep.y > 0.0 else Vector2.ZERO
		print("MEDIDA %s · costado: %s · %s px · triplanar=%s · una repetición cada %.2f u (horiz.) × %.2f u (vert.) · mapa de normales=%s · pared de 1 nivel (%.3f u) = %.0f %% del alto de la textura" % [
			est, t.resource_path if t != null else "(sin textura)", str(tam), str(sm.uv1_triplanar), u_por_tile.x, u_por_tile.y, str(sm.normal_enabled),
			Terreno3D.ALTO_NIVEL, 100.0 * Terreno3D.ALTO_NIVEL / maxf(u_por_tile.y, 0.001)])
	else:
		print("MEDIDA %s · costado: %s" % [est, str(ml)])


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer and not (h is TiltShift3D) and h.name != "Vineta3D":
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
