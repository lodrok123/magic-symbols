extends "res://herramientas/escenario_base.gd"
## 02/01/2027 (MS-1184, MS-1185): la cámara A junto a los troncos y setos, con el rayo que la acerca a la cabeza (`anti_pared`) y sin él.
## En cada casilla mira a los cuatro lados y solo saca foto donde el rayo acercaría la cámara. NECESITA VENTANA:
##   tools\gd_claude.ps1 captura_camara_pared -Ventana -ALaVez 1 [-Extra "escena=res://… puntos=29,77;26,74 dir=C:/…"]
##   barrido=1: no saca fotos; recorre todas las casillas pisables y dice contra qué chocaría el rayo, agrupado por cuerpo y letra del mapa.
## Salida: output/camara_pared/<x>_<y>_<giro>_con.jpg y _sin.jpg, y una línea @@ por foto (fracción de la distancia y llamadas de dibujo).

var _escena: String = "res://escenas/Bosque01C.tscn"
var _dir: String = "res://output/camara_pared/"
var _puntos: String = "29,77;29,75;27,74;26,74;24,74;23,73;30,81;31,82;14,43;15,31;16,22;29,9"

var _barrer: bool = false


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="): _escena = a.substr(7)
		elif a.begins_with("puntos="): _puntos = a.substr(7)
		elif a.begins_with("dir="): _dir = a.substr(4) + "/"
		elif a == "barrido=1": _barrer = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	Partida.carpeta = "user://tmp_camara_pared_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	root.get_window().size = Vector2i(1280, 720)
	await cargar(_escena, true, 4800)
	if maqueta == null:
		return
	for n in root.get_tree().get_nodes_in_group("combate3d"):
		(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	maqueta.set("_hud_oculto", true)
	if _barrer:
		_barrido()
		return
	var de_serie: bool = maqueta.get("anti_pared")
	var fotos: int = 0
	for p in _puntos.split(";", false):
		var c := Vector2i(int(p.get_slice(",", 0)), int(p.get_slice(",", 1)))
		for giro in [0, 90, 180, 270]:
			maqueta.set("anti_pared", true)
			colocar_jugador(c)
			maqueta.set("_giro_cam", float(giro))
			maqueta.set("_camara_salto", true)
			await avanzar(4)
			if float(maqueta.get("_fraccion_pared")) > 0.9:
				continue
			for con in [true, false]:
				maqueta.set("anti_pared", con)
				maqueta.set("_camara_salto", true)
				await avanzar(25)
				var nombre: String = "%d_%d_%d_%s" % [c.x, c.y, giro, "con" if con else "sin"]
				root.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(_dir + nombre + ".jpg"), 0.85)
				print("@@%s cam %.2f draw %d" % [nombre, float(maqueta.get("_fraccion_pared")), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
				fotos += 1
	maqueta.set("anti_pared", de_serie)
	_ok("fotos sacadas (%d)" % fotos, fotos > 0)

func _barrido() -> void:
	var mapa: PackedStringArray = maqueta.get("_mapa")
	var espacio: PhysicsDirectSpaceState3D = jugador.get_world_3d().direct_space_state
	var elev: float = float(maqueta.get("cp_elev"))
	var dist: float = float(maqueta.get("cp_dist"))
	var adel: float = float(maqueta.call("_adelanto_encuadre", elev))
	var el: float = deg_to_rad(elev)
	var bola := SphereShape3D.new()
	bola.radius = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.collision_mask = Lanzador3D.CAPA_SOLIDO
	var grupos: Dictionary = {}
	var total: int = 0
	var chocan: int = 0
	for y in mapa.size():
		for x in mapa[y].length():
			if mapa[y][x] == "#":
				continue
			var c := Vector2i(x, y)
			for k in 9:
				var pies := Vector3((x + 0.17 + 0.33 * (k % 3)) * Terreno3D.casilla, Terreno3D.y_pies(c), (y + 0.17 + 0.33 * int(k / 3)) * Terreno3D.casilla)
				q.transform = Transform3D(Basis(), pies + Vector3(0.0, 0.6, 0.0))
				if not espacio.intersect_shape(q, 1).is_empty():
					continue                 # aquí no cabe ella
				for giro in [0, 90, 180, 270]:
					total += 1
					var h: Vector3 = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, deg_to_rad(giro))
					var cabeza: Vector3 = pies + Vector3(0.0, 1.6 * jugador.scale.y, 0.0)
					var fin: Vector3 = pies + h * adel - Vector3(h.x * cos(el), -sin(el), h.z * cos(el)) * dist
					var g: Dictionary = espacio.intersect_ray(PhysicsRayQueryParameters3D.create(cabeza, fin, 1 | Lanzador3D.CAPA_SOLIDO))
					if g.is_empty():
						continue
					chocan += 1
					var clave: String = _de_quien(g)
					if not grupos.has(clave):
						grupos[clave] = []
					grupos[clave].append("%d,%d/%d" % [x, y, giro])
	print("@@barrido: %d de %d vistas chocan" % [chocan, total])
	var ks: Array = grupos.keys()
	ks.sort_custom(func(a, b): return grupos[a].size() > grupos[b].size())
	for k in ks:
		print("@@%4d %s · %s" % [grupos[k].size(), k, " ".join(PackedStringArray(grupos[k].slice(0, 3)))])
	_ok("barrido hecho", total > 0)


## El cuerpo con el que choca: su ruta sin números y su tamaño (los de `Solidos` no tienen nombre).
func _de_quien(g: Dictionary) -> String:
	var n: CollisionObject3D = g["collider"]
	var ruta: String = ""
	for t in str(maqueta.get_path_to(n)).split("/"):
		ruta += "/" + ("·" if t.begins_with("@") else t.rstrip("0123456789"))
	var caja := AABB()
	for cs in n.find_children("*", "CollisionShape3D", true, false):
		if (cs as CollisionShape3D).shape != null:
			caja = caja.merge((cs as CollisionShape3D).shape.get_debug_mesh().get_aabb())
	return "%s %.1f×%.1f×%.1f" % [ruta, caja.size.x, caja.size.y, caja.size.z]
