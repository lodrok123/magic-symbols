extends "res://herramientas/escenario_base.gd"
## Muestrario de árboles con la luz del lugar de la cabaña (Pablo, 12/12/2026: «mira si podemos tener árboles distintos, algo que
## encajen con un estilo estilizado»). Pone en fila, en el prado del sur, los árboles de ahora y los candidatos, todos a la misma altura.
##   godot --path . --script res://herramientas/cabana_kit/muestrario_arboles.gd
## Salida: docs/conceptos/cabana_guardabosques/arboles/
const DIR: String = "res://docs/conceptos/cabana_guardabosques/arboles"
const ALTO_ARBOL: float = 9.0
const PN: String = "res://arte/pure_nature/juego/"
const SH: String = "res://arte/stylescape_hd/piezas/"
const PZ: String = "res://arte/piezas/"
## [rótulo, ruta o nombre propio, familia si es propio del piloto]
const FILAS: Dictionary = {
	"1_propios_y_generados": [
		["AHORA roble", "roble_a", "roble"], ["AHORA olmo", "olmo_a", "olmo"], ["AHORA abedul", "abedul_a", "abedul"],
		["castaño (Meshy)", PZ + "castano_trasmocho.tscn", ""], ["árbol redondo (Meshy)", PZ + "arbol_redondo.tscn", ""],
		["árbol viejo (Meshy)", PZ + "arbol_viejo.tscn", ""], ["sauce (Meshy)", PZ + "sauce.tscn", ""],
	],
	"2_stylescape_y_fantasy": [
		["Stylescape roble 1", SH + "shd_oak_01.tscn", ""], ["Stylescape roble 3", SH + "shd_oak_03.tscn", ""], ["Stylescape arce 2", SH + "shd_maple_02.tscn", ""],
		["Stylescape arce 4", SH + "shd_maple_04.tscn", ""], ["Fantasy Env. árbol héroe", "res://arte/fantasy_env/piezas/fe_herotree.tscn", ""],
		["Lost Cave árboles", "res://arte/lostcave/piezas/lost_greentrees.tscn", ""], ["pino (Meshy)", PZ + "pino.tscn", ""],
	],
	"3_pure_nature": [
		["Pure Nature roble 3", PN + "pn_meadows_oak3.tscn", ""], ["Pure Nature roble 5", PN + "pn_meadows_oak5.tscn", ""], ["Pure Nature olmo 2", PN + "pn_meadows_elm2.tscn", ""],
		["Pure Nature abedul 4", PN + "pn_meadows_birch4.tscn", ""], ["Pure Nature árbol grande 2", PN + "pn_fantasyforest_bigtree2.tscn", ""],
		["Pure Nature árbol grande 4", PN + "pn_fantasyforest_bigtree4.tscn", ""], ["árbol redondo 2 (Meshy)", PZ + "arbol_redondo_2.tscn", ""],
	],
}


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.get_window().size = Vector2i(1920, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaCabanaGuardabosques.tscn", false)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(40)
	colocar_jugador(Vector2i(13, 21))
	await avanzar(40)
	var s: float = 2.3
	var centro := Vector3(13.5 * s, 1.04, 17.0 * s)
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.fov = 50.0
	cam.global_position = centro + Vector3(0.0, 13.0, 21.0)
	cam.look_at(centro + Vector3(0.0, 3.6, 0.0))
	cam.current = true
	# Lo que queda entre la cámara y la fila (la masa de bosque del sur) se oculta para ver los árboles enteros.
	var vestido := maqueta.get_node_or_null("VestidoV4")
	if vestido != null:
		for h in vestido.get_children():
			# El vestido va en lotes de todo el mapa: se deja solo el suelo (escenario limpio, con la cabaña detrás).
			if h is Node3D and not String(h.name).begins_with("Suelo") and not String(h.name).begins_with("Fondo"):
				(h as Node3D).visible = false
	for nombre_fondo in ["ArteFondoBosque"]:
		var f := maqueta.get_node_or_null(nombre_fondo)
		if f != null:
			(f as Node3D).visible = false
	var fila := Node3D.new()
	maqueta.add_child(fila)
	for nombre in FILAS:
		for h in fila.get_children():
			h.queue_free()
		await avanzar(2)
		var lista: Array = FILAS[nombre]
		for i in lista.size():
			var d: Array = lista[i]
			var p := centro + Vector3((i - (lista.size() - 1) * 0.5) * 6.2, 0.0, 0.0)
			var n: Node3D
			if d[2] != "":
				n = maqueta.call("_arbol_propio", d[1], p, ALTO_ARBOL, d[2], 0.6) as Node3D
				if n != null:
					n.reparent(fila)
			elif ResourceLoader.exists(d[1]):
				n = (load(d[1]) as PackedScene).instantiate() as Node3D
				fila.add_child(n)
				var caja: AABB = maqueta.call("_caja", n, Transform3D.IDENTITY)
				var esc: float = ALTO_ARBOL / maxf(caja.size.y, 0.001)
				n.scale *= esc
				n.position = p - Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * esc
				print("ARBOL %s: caja %.1f x %.1f x %.1f" % [d[0], caja.size.x, caja.size.y, caja.size.z])
			_ok("se puede poner: " + String(d[0]), n != null)
			var rot := Label3D.new()
			rot.text = d[0]
			rot.font_size = 96
			rot.outline_size = 24
			rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			rot.no_depth_test = true
			rot.position = p + Vector3(0.0, 0.2, 3.6)
			fila.add_child(rot)
		await avanzar(30)
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR) + "/" + nombre + ".png")
		print("captura: ", nombre)
