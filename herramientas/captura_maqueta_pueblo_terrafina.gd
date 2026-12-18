extends SceneTree
## Capturas de la maqueta gris del pueblo de Terra Fina (12/12/2026). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_maqueta_pueblo_terrafina.gd -- <carpeta>
## [archivo, vista (1 A4, 2 orto, 3 mirador, 4 planta, 5 lámina), x, z del héroe]
const TOMAS: Array = [
	["01_mirador", 3, 0.0, 40.0],
	["02_como_lamina", 5, 0.0, 44.0],
	["03_planta", 4, 0.0, 40.0],
	["04_A_puente", 1, 0.0, 41.0],
	["05_A_puerta_dedos", 1, 0.0, 33.0],
	["06_A_plaza", 1, 0.0, 18.0],
	["07_A_plaza_oeste", 1, -18.0, 16.0],
	["08_A_terraza1", 1, 10.0, 3.0],
	["09_A_castillo", 1, 0.0, -11.0],
	["10_orto_puerta_dedos", 2, 0.0, 33.0],
	["11_orto_plaza", 2, 0.0, 18.0],
	["12_orto_plaza_oeste", 2, -18.0, 16.0],
	["13_orto_castillo", 2, 0.0, -11.0],
]


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var carpeta: String = a[0] if a.size() > 0 else "user://maqueta_pueblo"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var m: Node3D = (load("res://laboratorios/terra_fina_pueblo/MaquetaPuebloTerraFina.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(m)
	for _i in 30:
		await process_frame
	for t in TOMAS:
		m.call("poner", int(t[1]), Vector3(float(t[2]), 0.0, float(t[3])))
		for _i in 12:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [carpeta, t[0]])
		print("captura ", t[0])
	quit()
