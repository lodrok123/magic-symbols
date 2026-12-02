extends "res://herramientas/escenario_base.gd"

## ANTES / DESPUÉS de la hierba del terreno (2/12/2026, presentacion/hierba_terreno.gd): carga el bosque de prueba del generador dos veces, con la
## hierba pintada de siempre y con la del terreno de Pure Nature, y hace las mismas fotos con la cámara del juego. NECESITA VENTANA (no --headless):
##   godot --path . --script res://herramientas/captura_hierba_terreno.gd [-- escena=res://escenas/PruebaBosqueGenPrueba.tscn]
## Fotos en docs/capturas/hierba_terreno_2026-12-02/.

const HierbaTerreno = preload("res://presentacion/hierba_terreno.gd")
const ArenaTerreno = preload("res://presentacion/arena_terreno.gd")
const TierraTerreno = preload("res://presentacion/tierra_terreno.gd")
const DIR: String = "res://docs/capturas/hierba_terreno_2026-12-02"
const SITIOS: int = 4


func _escenario() -> void:
	var escena: String = "res://escenas/PruebaBosqueGenPrueba.tscn"
	var capa: String = "hierba"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		if a.begins_with("capa="):
			capa = a.substr(5)
	# `-- capa=arena`: el antes / después de la ARENA del terreno (presentacion/arena_terreno.gd), con la hierba como esté. Fotos en arena_terreno_2026-12-02/.
	# `-- capa=tierra`: lo mismo para la TIERRA (presentacion/tierra_terreno.gd). Fotos en tierra_terreno_2026-12-02/.
	var Capa: GDScript = {"arena": ArenaTerreno, "tierra": TierraTerreno}.get(capa, HierbaTerreno)
	var param: String = {"arena": "usa_normal_arena", "tierra": "tierra_terreno"}.get(capa, "usa_normal_hierba")
	var dir: String = ProjectSettings.globalize_path(DIR.replace("hierba", capa))
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = Vector2i(1600, 900)
	_ok("1 están las texturas de la %s del terreno" % capa, ResourceLoader.exists(Capa.COLOR) and ResourceLoader.exists(Capa.NORMAL))
	var sitios: Array = []
	for caso in [["antes", 0], ["despues", 1]]:
		Capa.forzar = int(caso[1])
		if maqueta != null and is_instance_valid(maqueta):
			maqueta.queue_free()
			await avanzar(5)
		Flags.nuevo()
		Estado.nuevo()
		await cargar(escena, false)
		var mat: ShaderMaterial = maqueta.get("_mat_suelo") as ShaderMaterial
		var usa: Variant = mat.get_shader_parameter(param) if mat != null else null     # sin poner devuelve null
		var con: bool = usa != null and float(usa) > 0.5
		_ok("2 %s: el suelo %s la %s del terreno" % [caso[0], "lleva" if caso[1] == 1 else "no lleva", capa], con == (caso[1] == 1))
		for cl in root.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		if sitios.is_empty():
			sitios = _sitios()
		for i in range(sitios.size()):
			colocar_jugador(sitios[i])
			await avanzar(70)
			var f: String = "%s/%s_%d_%s.png" % [dir, escena.get_file().get_basename(), i + 1, caso[0]]
			root.get_viewport().get_texture().get_image().save_png(f)
			print("captura: ", f, " jugadora en ", sitios[i])
	Capa.forzar = -1


## Casillas de hierba libres y bien repartidas: las que más hierba tienen alrededor, separadas entre sí.
func _sitios() -> Array:
	var cand: Array = []
	var lado: int = int(maqueta.get("_lado"))
	for y in range(4, lado - 4, 2):
		for x in range(4, lado - 4, 2):
			var c := Vector2i(x, y)
			if not ".,v".contains(String(maqueta._letra(c))) or maqueta._bloqueadas.has(c) or String(maqueta._letra(c)) == "":
				continue
			var n: int = 0
			var otro: int = 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var l: String = String(maqueta._letra(c + Vector2i(dx, dy)))
					if ".,v".contains(l) and l != "":
						n += 1
					elif l != "#":
						otro += 1
			cand.append([n, otro, c])
	var res: Array = []
	# dos sitios de hierba pura y dos donde la hierba toca camino, tierra o agua (para ver las juntas)
	for modo in [0, 1]:
		cand.sort_custom(func(a, b): return a[0] > b[0] if modo == 0 else (a[1] > b[1] if a[1] != b[1] else a[0] > b[0]))
		for q in cand:
			if res.size() >= (modo + 1) * SITIOS / 2:
				break
			if modo == 1 and int(q[0]) < 18:
				continue
			var lejos: bool = true
			for r in res:
				if (r as Vector2i).distance_to(q[2]) < 9.0:
					lejos = false
			if lejos:
				res.append(q[2])
	return res
