extends "res://herramientas/escenario_base.gd"

## PRUEBA (3/12/2026) de los recogibles con modelo del pack Stylescape HD (objetos/recolectable_3d.gd, MODELO_PACK) y de las plantas nuevas del pantano
## (nenúfar y espadaña). Carga escenas/PruebaRecogiblesPacks.tscn, transforma flores con hechizos, comprueba modelo y objeto de cada una, coge una y saca fotos
## con la cámara del juego. NECESITA VENTANA:   godot --path . --script res://herramientas/captura_recogibles_packs.gd
## Fotos en docs/capturas/packs_2026-12-02/recogibles/.

const DIR: String = "res://docs/capturas/packs_2026-12-02/recogibles"
const DIR_NUEVOS: String = "res://docs/capturas/recogibles_nuevos_2026-12-07"      # 7/12: tronco de resina, ramas, bejín, brote de chispa y cristal de escarcha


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
	await _nuevos(cam, dir)


## 7/12/2026: las cinco fuentes nuevas (tronco de resina, ramas, bejín, brote de chispa, cristal de escarcha). Cada una monta su Recolectable3D con su objeto, recoger() lo mete
## en la mochila; el tronco deja `tronco_sin_resina` hasta rebrotar (rebote corto aquí) y conserva la colisión antes y después. Fotos en DIR_NUEVOS.
func _nuevos(cam: Camera3D, dir: Vector3) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_NUEVOS))
	var casos: Array = [["tronco_resina_1", "tronco_resina", "resina"], ["ramas_1", "ramas", "corteza"], ["bejin_1", "bejin", "esporas"],
		["brote_chispa_1", "brote_chispa", "brote_chispa"], ["cristal_escarcha_1", "cristal_escarcha", "cristal_escarcha"]]
	var hay_lost: bool = ResourceLoader.exists("res://arte/lostcave/piezas/lost_glowingplant_a.tscn") and ResourceLoader.exists("res://arte/lostcave/piezas/lost_singlecrystal_blue_a.tscn")
	print("pack Lost Cave en disco: ", hay_lost)
	var cerca: Array = [Vector2i(1, 1)]
	for c in casos:
		var r: Recolectable3D = _planta(String(c[0]))
		_ok("5 %s existe, es la planta %s y da %s" % [c[0], c[1], c[2]], r != null and r.planta == String(c[1]) and r.objeto == String(c[2]), "%s / %s" % [r.planta if r else "?", r.objeto if r else "?"])
		if r == null:
			continue
		var v: Node3D = r.get_node_or_null("visual") as Node3D
		_ok("5 %s tiene visual visible" % c[0], v != null and r.visible_en_mundo())
		if v != null:
			var caja: AABB = _caja_visual(v)
			print("medida %s: alto %.2f ancho %.2f x %.2f  escala del visual %s" % [c[0], caja.size.y, caja.size.x, caja.size.z, v.scale])
			if String(c[1]) == "ramas":      # pieza de suelo, plana: se lee por su ancho (como la espadaña/nenúfar), no por su alto
				_ok("5 ramas_1 mide 0,8 a 1,5 u de ancho (pieza plana de suelo)", maxf(caja.size.x, caja.size.z) >= 0.8 and maxf(caja.size.x, caja.size.z) <= 1.5, "ancho %.2f" % maxf(caja.size.x, caja.size.z))
			else:
				_ok("5 %s se lee a la altura de la cámara (0,3 a 1,0 u de alto)" % c[0], caja.size.y >= 0.3 and caja.size.y <= 1.0, "alto %.2f" % caja.size.y)
			var primitiva: bool = v.get_child_count() > 0 and v.get_child(0) is MeshInstance3D and (v.get_child(0) as MeshInstance3D).mesh is SphereMesh
			if String(c[1]) in ["brote_chispa", "cristal_escarcha"]:
				_ok("5 %s usa el modelo del pack Lost Cave (si está en esta máquina)" % c[0], primitiva == (not hay_lost), "primitiva=%s lost=%s" % [primitiva, hay_lost])
	# colisión del tronco antes y después de cogerlo
	var tronco: Recolectable3D = _planta("tronco_resina_1")
	await avanzar(4)
	_ok("6 el tronco con resina bloquea el paso (colisión de la escena, capa de mundo)", _bloquea(tronco), "")
	for id in ["ramas_1", "bejin_1", "brote_chispa_1", "cristal_escarcha_1"]:
		_ok("6 %s se pisa (sin colisión)" % id, not _bloquea(_planta(id)))
	# coger cada una: el objeto entra en la mochila
	for c in casos:
		var r: Recolectable3D = _planta(String(c[0]))
		if r == null:
			continue
		r.rebrota = 1.0
		var antes: int = Estado.i().cuenta(String(c[2]))
		var ok_rec: bool = r.recoger()
		_ok("7 %s: recoger() mete %s en la mochila" % [c[0], c[2]], ok_rec and Estado.i().cuenta(String(c[2])) == antes + 1 and r.recogido_ya, "antes %d ahora %d" % [antes, Estado.i().cuenta(String(c[2]))])
		_ok("7 %s: ya no se ve su modelo recogible" % c[0], not r.visible_en_mundo())
	await avanzar(4)
	var res: Node3D = tronco.get_node_or_null("residuo") as Node3D
	_ok("8 el tronco deja el residuo tronco_sin_resina", res != null and res.visible and String(res.get_meta("id", "")) == "tronco_sin_resina", str(res))
	_ok("8 y el residuo sigue bloqueando el paso", _bloquea(tronco))
	_ok("8 solo hay un cuerpo (el tronco con resina ya no está)", tronco.find_children("cuerpo", "StaticBody3D", true, false).size() == 1)
	_foto_n("1_recogidos")
	await avanzar_s(1.5)
	_ok("9 al rebrotar se quita el residuo y vuelve el tronco con resina", tronco.get_node_or_null("residuo") == null and tronco.visible_en_mundo() and not tronco.recogido_ya and tronco.objeto == "resina")
	_ok("9 y vuelve a bloquear", _bloquea(tronco))
	for c in casos:
		var r: Recolectable3D = _planta(String(c[0]))
		_ok("9 %s rebrota" % c[0], r != null and not r.recogido_ya and r.visible_en_mundo())
	await RenderingServer.frame_post_draw
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	colocar_jugador(Vector2i(6, 2))
	await avanzar(40)
	var centro: Vector3 = _planta("bejin_1").global_position + Vector3(0.0, 0.3, 0.8)
	cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), centro - dir * 22.0)
	cam.current = true
	await avanzar(8)
	await RenderingServer.frame_post_draw
	_foto_n("0_general")
	for c in casos:
		var r: Recolectable3D = _planta(String(c[0]))
		colocar_jugador(r.celda + Vector2i(1, 1))
		await avanzar(20)
		var mira: Vector3 = r.global_position + Vector3(0.6, 0.4, 0.5)
		cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mira - dir * 6.0)
		cam.current = true
		await avanzar(8)
		await RenderingServer.frame_post_draw
		_foto_n("cerca_" + String(c[1]))
	# el tronco ya cogido, de cerca
	var rt: Recolectable3D = tronco
	rt.recogido_ya = false
	rt.rebrota = 0.0
	rt.recoger()
	colocar_jugador(rt.celda + Vector2i(1, 1))
	await avanzar(20)
	var mira2: Vector3 = rt.global_position + Vector3(0.6, 0.4, 0.5)
	cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mira2 - dir * 6.0)
	await avanzar(8)
	await RenderingServer.frame_post_draw
	_foto_n("cerca_tronco_sin_resina")


## ¿Hay un cuerpo de colisión de la capa de mundo (la de las piezas sólidas) bajo esta planta? Se mira con un rayo desde arriba, por la física de verdad.
func _bloquea(r: Recolectable3D) -> bool:
	if r == null:
		return false
	var espacio: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(r.global_position + Vector3(0.0, 3.0, 0.0), r.global_position + Vector3(0.0, 0.02, 0.0), Lanzador3D.CAPA_SOLIDO)
	return not espacio.intersect_ray(q).is_empty()


func _caja_visual(n: Node3D) -> AABB:
	var lista: Array = [n] + n.find_children("*", "MeshInstance3D", true, false)
	var caja := AABB()
	var primero: bool = true
	for m in lista:
		if m is MeshInstance3D and (m as MeshInstance3D).visible:
			var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			caja = a if primero else caja.merge(a)
			primero = false
	return caja


func _foto_n(nombre: String) -> void:
	var ruta: String = "%s/%s.png" % [ProjectSettings.globalize_path(DIR_NUEVOS), nombre]
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)


func _foto(nombre: String) -> void:
	var ruta: String = "%s/%s.png" % [ProjectSettings.globalize_path(DIR), nombre]
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
