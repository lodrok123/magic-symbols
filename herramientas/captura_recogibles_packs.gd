extends "res://herramientas/escenario_base.gd"

## PRUEBA (3/12/2026) de los recogibles con modelo del pack Stylescape HD (objetos/recolectable_3d.gd, MODELO_PACK) y de las plantas nuevas del pantano
## (nenúfar y espadaña). Carga escenas/PruebaRecogiblesPacks.tscn, transforma flores con hechizos, comprueba modelo y objeto de cada una, coge una y saca fotos
## con la cámara del juego. NECESITA VENTANA:   godot --path . --script res://herramientas/captura_recogibles_packs.gd
## Fotos en docs/capturas/packs_2026-12-02/recogibles/.

const DIR: String = "res://docs/capturas/packs_2026-12-02/recogibles"


func _planta(id: String) -> Recolectable3D:
	for n in get_nodes_in_group("recolectable"):
		if String(n.name) == id:
			return n as Recolectable3D
	return null


func _modelo(r: Recolectable3D) -> String:
	var v: Node = r.get_node_or_null("visual")
	return String(v.get_meta("modelo_pack", "")) if v != null else ""


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaRecogiblesPacks.tscn", false)
	await avanzar(20)
	var esperado: Dictionary = {"flor_blanca": "flor_luna", "lavanda_1": "lavanda", "nenufar_1": "nenufar", "nenufar_2": "nenufar",
		"espadana_1": "espadana", "espadana_2": "espadana"}
	for id in esperado:
		var r: Recolectable3D = _planta(id)
		_ok("1 %s sale con su modelo del pack" % id, r != null and _modelo(r) == esperado[id] and r.objeto == esperado[id], "%s / %s" % [_modelo(r) if r else "?", r.objeto if r else "?"])
	var seco: Recolectable3D = _planta("nenufar_seco")
	_ok("1b un nenúfar puesto a mano lejos del agua sale igual (la regla de la orilla es del reparto al azar)", seco != null and seco.objeto == "nenufar")
	var n1: Recolectable3D = _planta("nenufar_1")
	var v1: Node3D = n1.get_node("visual") as Node3D
	_ok("2 el nenúfar de la orilla flota hacia el agua", v1.position.x > 0.5, "posición del modelo %s" % v1.position)
	# reparto al azar del pantano: en un sitio seco no sale nenúfar
	RecolectablesAzar.semilla_forzada = 11
	var seco_sitios: Array = [Vector2i(3, 2), Vector2i(5, 2), Vector2i(3, 3), Vector2i(5, 3), Vector2i(7, 3)]
	var nen_seco: int = 0
	for i in range(30):
		for r in RecolectablesAzar.sortear(seco_sitios, "pantano", 5, 5, RecolectablesAzar.nuevo_dado("z%d" % i)):
			nen_seco += int(String(r["tipo"]) == "nenufar")
	var orilla: Array = [Vector2i(10, 4), Vector2i(10, 5), Vector2i(10, 6)]
	var nen_orilla: int = 0
	for i in range(30):
		for r in RecolectablesAzar.sortear(orilla, "pantano", 3, 3, RecolectablesAzar.nuevo_dado("o%d" % i)):
			nen_orilla += int(String(r["tipo"]) == "nenufar")
	RecolectablesAzar.semilla_forzada = -1
	_ok("3 el reparto del pantano no pone nenúfares en sitios secos", nen_seco == 0, "%d en 30 repartos" % nen_seco)
	_ok("3b y sí en la orilla", nen_orilla > 0, "%d en 30 repartos" % nen_orilla)
	await RenderingServer.frame_post_draw
	_foto("1_antes")
	# transformar con hechizos: fuego (flor roja), viento (pétalos), agua (flor de rocío: sin modelo propio, se tiñe)
	for par in [["flor_fuego", "fuego", "flor_ardiente", "flor_ardiente"], ["flor_viento", "viento", "petalos", "petalos"], ["flor_agua", "agua", "flor_rocio", "flor_luna"]]:
		var r: Recolectable3D = _planta(par[0])
		lanzar_a_celda(String(par[1]), ["flecha"], r.celda, r.celda + Vector2i(0, 2))
		await avanzar_s(1.5)
		_ok("4 %s + %s da %s con el modelo de %s" % par, r.objeto == par[2] and _modelo(r) == par[3], "%s / %s" % [r.objeto, _modelo(r)])
	colocar_jugador(Vector2i(7, 4))
	await avanzar(60)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	_foto("2_despues")
	colocar_jugador(Vector2i(9, 4))
	await avanzar(60)
	await RenderingServer.frame_post_draw
	_foto("3_orilla")
	# de cerca, una a una, con la inclinación de la cámara del juego (y la jugadora al lado para la escala)
	var cam := Camera3D.new()
	cam.fov = 30.0
	maqueta.add_child(cam)
	var dir := Vector3(0.0, -sin(deg_to_rad(60.0)), -cos(deg_to_rad(60.0)))
	for id in ["flor_blanca", "flor_fuego", "flor_viento", "flor_agua", "lavanda_1", "musgo_1", "nenufar_1", "espadana_1"]:
		var r: Recolectable3D = _planta(id)
		colocar_jugador(r.celda + Vector2i(1, 1))
		await avanzar(20)
		var mira: Vector3 = r.global_position + Vector3(0.6, 0.4, 0.5)
		cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mira - dir * 6.0)
		cam.current = true
		await avanzar(8)
		await RenderingServer.frame_post_draw
		_foto("cerca_" + id)


func _foto(nombre: String) -> void:
	var ruta: String = "%s/%s.png" % [ProjectSettings.globalize_path(DIR), nombre]
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
