extends "res://herramientas/captura_niveles_cueva_ruinas.gd"
## 7/12/2026 (Pablo: «mira cómo queda en las ruinas del juego»): la opción A (musgo menos saturado y madera más oscura en el material del pack) en las
## ruinas del juego. Fotos del modo `completo` (cámara del juego, un sitio por foto) de RuinasGlifos y la Cárcel sumicia, con el material de ahora
## o, con `antes`, con los valores del pack de antes del 7/12 puestos en memoria (los .tres no se tocan).
##   godot --path . --script res://herramientas/captura_ruinas_material.gd -- [antes] [nivel=RuinasGlifos|CarcelSumicia]
## Salida: output/ruinas_material_2026-12-07/<antes|ahora>/<nivel>/.
const MATS: String = "res://arte/stylescape/materiales/"
const NIVELES_JUEGO: Array = ["RuinasGlifos", "CarcelSumicia"]


func _escenario() -> void:
	var antes: bool = OS.get_cmdline_user_args().has("antes")
	var solo_nivel: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			solo_nivel = a.substr(6)
	if antes:
		for f in DirAccess.get_files_at(MATS):
			if not f.ends_with(".tres"):
				continue
			var m: ShaderMaterial = load(MATS + f) as ShaderMaterial
			if m == null:
				continue
			m.set_shader_parameter("capa_desaturacion", 0.0)
			m.set_shader_parameter("capa_tinte", Color.WHITE)
			if f == "MI_Wall_Wood.tres":
				m.set_shader_parameter("desaturacion", 0.0)
				m.set_shader_parameter("tinte", Color.WHITE)
				m.set_shader_parameter("capa_opacidad", 1.0)
		print("MATERIAL  valores de antes del 7/12")
	_completo = true
	_dir_sueltas = ProjectSettings.globalize_path("user://capturas_sueltas")
	DirAccess.make_dir_recursive_absolute(_dir_sueltas)
	root.get_window().size = Vector2i(1600, 900)
	for n in NIVELES_JUEGO:
		if solo_nivel != "" and solo_nivel != n:
			continue
		_dir = ProjectSettings.globalize_path("res://output/ruinas_material_2026-12-07/%s/%s" % ["antes" if antes else "ahora", n])
		DirAccess.make_dir_recursive_absolute(_dir)
		await _nivel(n)
