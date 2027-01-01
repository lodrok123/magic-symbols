extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · PRUEBA DEL CALENTADOR DE SHADERS (presentacion/calentador_shaders.gd). Sin ventana:
##   godot --headless --path . -s res://herramientas/prueba_calentador_shaders.gd
## 1 encuentra los .gdshader del juego (más de 100, todos con su ruta) y los shaders hechos en código de apuntar;
## 2 apagado no cuelga nada;
## 3 en un nivel: se cuelga detrás del velo, retiene los shaders y, cuando el velo se levanta, ya no queda ningún cuadradito en la escena.


func _escenario() -> void:
	var rutas: PackedStringArray = CalentadorShaders.rutas()
	_ok("1.1 encuentra los shaders del juego", rutas.size() >= 100, "%d" % rutas.size())
	var malas: int = 0
	for r in rutas:
		if not r.ends_with(".gdshader") or not ResourceLoader.exists(r):
			malas += 1
	_ok("1.2 todas las rutas son .gdshader que existen", malas == 0, "%d malas" % malas)
	_ok("1.3 incluye los de la carga, la estela, los impactos y el calor", rutas.has("res://presentacion/vfx/toy/halo_toy.gdshader")
		and rutas.has("res://presentacion/vfx/toy/lelu_sprite_add.gdshader") and rutas.has("res://presentacion/vfx/toy/halo_impacto.gdshader")
		and rutas.has("res://presentacion/vfx/shaders/calor.gdshader"))
	_ok("1.4 y los hechos en código de apuntar", CalentadorShaders.shaders_de_codigo().size() >= 5, "%d" % CalentadorShaders.shaders_de_codigo().size())

	CalentadorShaders.ACTIVO = false
	var nada: Node = CalentadorShaders.calentar(root)
	_ok("2 apagado no cuelga nada", nada == null)
	CalentadorShaders.ACTIVO = true

	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtCanouroJefe.tscn", false, 4800)
	if maqueta == null:
		return
	_ok("3.1 retiene los shaders del juego", CalentadorShaders._retenidos.size() >= 100, "%d" % CalentadorShaders._retenidos.size())
	var quedan: Array = root.find_children("CalentadorShaders", "", true, false)
	_ok("3.2 al levantarse el velo no queda ningún cuadradito", quedan.is_empty(), "%d" % quedan.size())
	print("FALLOS: %d" % _fallos)
