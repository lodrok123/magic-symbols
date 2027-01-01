extends SceneTree
## PRUEBA DE LOS CUERPOS DE LOS HABITANTES (1/1/2027, encargo de Pablo: «dos cuerpos, reutiliza jugadora_intermedia y añade cierta varianza sutil»):
## `Pj3D.CUERPO_DE` / `FORMA_DE`, `jugador/forma_varon.gd` y `jugador/complexion.gd`. Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_habitantes.gd
## (1) la mujer: lleva el cuerpo y los clips de jugadora_intermedia pero no su papel (ni grimorio, ni atuendo de viaje, ni rol de jugadora).
## (2) la jugadora sigue igual que antes (rol, equipo, conjunto fijo y atuendo de viaje).
## (3) el varón: misma malla (vértices, superficies, esqueleto) con otra forma; medido: cintura más ancha, cadera y muslo más estrechos, brazos y cabeza
##     donde estaban, pies en el suelo y la misma altura.
## (4) la ropa del varón lleva la misma forma que su piel y no se cuela dentro; dos varones comparten las mallas (caché).
## (5) la complexión: la misma semilla da lo mismo, semillas distintas dan gente distinta, nadie se sale de los rangos y la media se queda en el cuerpo.
## (6) aplicar la complexión: el personaje mide lo que dice y el color de pelo y de piel llega al cuerpo y no a la ropa; la jugadora no cambia.

const ALTO_GLB: float = 1.7

var _fallos: int = 0


func _initialize() -> void:
	await _probar()
	print("FALLOS: %d" % _fallos)
	quit(0 if _fallos == 0 else 1)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if not bien:
		_fallos += 1
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))


func _cargar(personaje: String) -> Pj3D:
	var pj := Pj3D.new()
	root.add_child(pj)
	if not pj.cargar(personaje):
		pj.queue_free()
		return null
	return pj


## La malla del cuerpo (la MeshInstance3D del modelo que no es una prenda).
func _cuerpo(pj: Pj3D) -> MeshInstance3D:
	return Ropa3D.cuerpo(pj.get("_modelo") as Node3D)


## Medidas de una malla con piel, en alto 1,0: semiancho máximo (|x|) de los vértices SIN peso de brazo en la franja [y0, y1], y la caja entera.
func _semiancho(mi: MeshInstance3D, sk: Skeleton3D, y0: float, y1: float) -> float:
	var clase: PackedInt32Array = FormaVaron._clases_de_enlace(mi.skin, sk)
	var res: float = 0.0
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var hue: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pes: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var por_v: int = hue.size() / pos.size()
		for i in pos.size():
			var y: float = pos[i].y / ALTO_GLB
			if y < y0 or y > y1:
				continue
			var brazo: float = 0.0
			for k in por_v:
				if clase[hue[i * por_v + k]] == 1:
					brazo += pes[i * por_v + k]
			if brazo < 0.05:
				res = maxf(res, absf(pos[i].x) / ALTO_GLB)
	return res


func _sin_recolor(pj: Pj3D) -> bool:
	for e in (pj.get("_juguete") as Array):
		var v: Variant = (e[1] as ShaderMaterial).get_shader_parameter("recolor")
		if v != null and float(v) > 0.0:
			return false
	return true


## En cuántas superficies del cuerpo sigue puesto el color de pelo `pelo`.
func _con_color(pj: Pj3D, pelo: Color) -> int:
	var n: int = 0
	for e in (pj.get("_juguete") as Array):
		var nombre: String = (e[0] as StandardMaterial3D).resource_name
		var v: Variant = (e[1] as ShaderMaterial).get_shader_parameter("color_pelo")
		var r: Variant = (e[1] as ShaderMaterial).get_shader_parameter("recolor")
		if (nombre.begins_with("piel") or nombre.begins_with("pelo")) and v != null and (v as Color).is_equal_approx(pelo) and r != null and float(r) > 0.0:
			n += 1
	return n


func _vertices(m: Mesh) -> int:
	var n: int = 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


func _probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	# 1 · la mujer
	var mujer: Pj3D = _cargar("habitante_mujer")
	_ok("1 habitante_mujer carga", mujer != null)
	if mujer == null:
		return
	_ok("1 lleva el cuerpo de jugadora_intermedia (id) y recuerda quién es (personaje)", mujer.id == "jugadora_intermedia" and mujer.personaje == "habitante_mujer"
		and Pj3D.glb_de("habitante_mujer") == "jugadora_intermedia", "%s / %s" % [mujer.id, mujer.personaje])
	_ok("1 no es la jugadora: rol visual npc", mujer.rol_visual == "npc", mujer.rol_visual)
	_ok("1 no lleva el equipo de la jugadora (grimorio)", (mujer.get("_equipo") as Array).is_empty(), str((mujer.get("_equipo") as Array).size()))
	_ok("1 nace con camisa, pantalón y botas, y se le pueden quitar", mujer.ropa_puesta() == ["conjunto_int"], str(mujer.ropa_puesta()))
	_ok("1 tiene los clips de su cuerpo (idle, walk, run, talk)", mujer.clip_de("idle") != "" and mujer.clip_de("walk") != "" and mujer.clip_de("run") != ""
		and mujer.clip_de("talk") != "", "%s %s %s %s" % [mujer.clip_de("idle"), mujer.clip_de("walk"), mujer.clip_de("run"), mujer.clip_de("talk")])
	_ok("1 se le pone una prenda del cuerpo de la jugadora", mujer.poner_ropa("tunica_campana_int") and mujer.ropa_puesta().has("tunica_campana_int"))
	mujer.quitar_ropa("tunica_campana_int")
	mujer.quitar_ropa("conjunto_int")
	_ok("1 y se queda sin nada puesto si se le quita todo", mujer.ropa_puesta().is_empty(), str(mujer.ropa_puesta()))
	mujer.poner_ropa("conjunto_int")

	# 2 · la jugadora no cambia
	var jug: Pj3D = _cargar("jugadora_intermedia")
	_ok("2 la jugadora sigue siendo la jugadora (rol, id y personaje)", jug != null and jug.rol_visual == "jugadora" and jug.id == "jugadora_intermedia"
		and jug.personaje == "jugadora_intermedia")
	if jug != null:
		_ok("2 con su equipo", not (jug.get("_equipo") as Array).is_empty())
		_ok("2 su atuendo de viaje y el conjunto fijo debajo", jug.ropa_puesta().size() == 2 and Ropa3D.puesta(jug.get("_modelo") as Node3D, "conjunto_int") != null,
			str(jug.ropa_puesta()))
		jug.quitar_ropa("conjunto_int")
		_ok("2 el conjunto de la jugadora sigue siendo fijo", Ropa3D.puesta(jug.get("_modelo") as Node3D, "conjunto_int") != null)

	# 3 · el varón
	var varon: Pj3D = _cargar("habitante_varon")
	_ok("3 habitante_varon carga", varon != null)
	if varon == null:
		return
	var sk_m: Skeleton3D = mujer.get("_modelo").find_children("*", "Skeleton3D", true, false)[0]
	var sk_v: Skeleton3D = varon.get("_modelo").find_children("*", "Skeleton3D", true, false)[0]
	var cm: MeshInstance3D = _cuerpo(mujer)
	var cv: MeshInstance3D = _cuerpo(varon)
	# Desde el 1/1/2027 el varón es un cuerpo de Meshy con malla propia (Pj3D.MALLA_DE), no la malla de ella deformada (FormaVaron).
	_ok("3 lleva su malla y las tablas del cuerpo que comparte", varon.personaje == "habitante_varon" and varon.id == "jugadora_intermedia" and varon.malla == "habitante_varon"
		and mujer.malla == "jugadora_intermedia" and cv.mesh != cm.mesh, "%s / %s / %s" % [varon.personaje, varon.id, varon.malla])
	var zonas_v: Array = []
	for s in cv.mesh.get_surface_count():
		zonas_v.append((cv.mesh as ArrayMesh).surface_get_name(s))
	_ok("3 su cuerpo viene partido en zonas con nombre (piel, piel_cuerpo y el pelo que sobresale de cada capucha)", zonas_v.has("piel") and zonas_v.has("piel_cuerpo")
		and zonas_v.any(func(z): return String(z).begins_with("pelo_fuera_")), str(zonas_v.slice(0, 4)))
	var huesos_ok: bool = sk_v.get_bone_count() == sk_m.get_bone_count()
	for b in sk_m.get_bone_count():
		huesos_ok = huesos_ok and sk_v.find_bone(sk_m.get_bone_name(b)) >= 0
	var cadera_m: float = sk_m.get_bone_global_rest(sk_m.find_bone("mixamorig_LeftUpLeg")).origin.y
	var cadera_v: float = sk_v.get_bone_global_rest(sk_v.find_bone("mixamorig_LeftUpLeg")).origin.y
	_ok("3 los mismos huesos por nombre, con otras medidas (la cadera más baja: piernas más cortas)", huesos_ok and cadera_v < cadera_m - 0.02, "%.3f -> %.3f" % [cadera_m, cadera_v])
	var ap_m: AnimationPlayer = mujer.get("_ap")
	var ap_v: AnimationPlayer = varon.get("_ap")
	# Los clips hechos sobre este esqueleto (Mixamo, Kimodo) valen tal cual para los dos: son giros de hueso. Los que se TRADUCEN de otra familia
	# (ClipsFamilia) dependen de las medidas del esqueleto y cada malla guarda los suyos (ClipsFamilia.variante).
	var propios: int = 0
	if ap_v != null and ap_m != null:
		for n in ap_v.get_animation_list():
			if ap_m.has_animation(n) and ap_v.get_animation(n) != ap_m.get_animation(n):
				propios += 1
	var faltan: Array = []
	if ap_v != null and ap_m != null:
		for n in ap_m.get_animation_list():
			if not ap_v.has_animation(n):
				faltan.append(n)
	# (a ella le pueden sobrar los que se construyen al usarlos por primera vez: esta prueba ya la ha hecho andar y mirar)
	_ok("3 tiene los clips de ella, traducidos a su esqueleto (no los comparte)", ap_v != null and ap_m != null and varon.pose_fija("walk", 0.3) and varon.pose_fija("idle", 0.0)
		and propios > 0 and faltan.size() <= 4, "%d clips, %d propios; de los de ella le faltan %s" % [ap_v.get_animation_list().size() if ap_v != null else 0, propios, faltan])
	var caja_v: AABB = cv.mesh.get_aabb()
	_ok("3 de pie en el suelo y de la estatura del modelo (1,7)", absf(caja_v.position.y) < 0.01 and absf(caja_v.size.y - 1.7) < 0.01, str(caja_v))
	# FormaVaron (el varón provisional, derivado por código) sigue en el proyecto sin usar: sus cuentas puras se siguen comprobando.
	_ok("3 por debajo de la rodilla y en la cabeza nada cambia", FormaVaron.deformar(Vector3(0.08, 0.15, 0.01), 0.0, 0.0).is_equal_approx(Vector3(0.08, 0.15, 0.01))
		and FormaVaron.deformar(Vector3(0.05, 0.85, 0.02), 0.0, 1.0).is_equal_approx(Vector3(0.05, 0.85, 0.02)))
	_ok("3 un vértice de brazo no se mueve aunque esté a la altura de la cadera", FormaVaron.deformar(Vector3(0.2, 0.5, 0.0), 1.0, 0.0).is_equal_approx(Vector3(0.2, 0.5, 0.0)))

	# 4 · la ropa del varón
	var rm: MeshInstance3D = Ropa3D.puesta(mujer.get("_modelo") as Node3D, "conjunto_int")
	var rv: MeshInstance3D = Ropa3D.puesta(varon.get("_modelo") as Node3D, "conjunto_var")
	_ok("4 el varón nace vestido con el conjunto encajado a SU cuerpo", rv != null and rm != null and rv.mesh != rm.mesh
		and Ropa3D.puesta(varon.get("_modelo") as Node3D, "conjunto_int") == null)
	_ok("4 cada prenda es de un cuerpo: la de ella no se le puede poner a él ni la de él a ella", not varon.poner_ropa("tunica_campana_int")
		and not mujer.poner_ropa("tunica_campana_var") and Pj3D.cuerpo_de_ropa("habitante_varon") == "habitante_varon"
		and Pj3D.cuerpo_de_ropa("habitante_mujer") == "jugadora_intermedia" and Pj3D.cuerpo_de_ropa("jugadora_base") == "jugadora_base")
	if rv != null:
		# El conjunto pasado a su cuerpo va por fuera de su piel en el muslo (en ella va por dentro y el primer varón salía con las piernas finas).
		var muslo_v: float = _semiancho(cv, sk_v, 0.58, 0.64)
		var pantalon_v: float = _semiancho(rv, sk_v, 0.58, 0.64)
		_ok("4 el pantalón va por fuera de su muslo", pantalon_v >= muslo_v, "piel %.3f, pantalón %.3f" % [muslo_v, pantalon_v])
	var varon2: Pj3D = _cargar("habitante_varon")
	if varon2 != null:
		var rv2: MeshInstance3D = Ropa3D.puesta(varon2.get("_modelo") as Node3D, "conjunto_var")
		_ok("4 dos varones comparten la malla del cuerpo y la de la prenda", _cuerpo(varon2).mesh == cv.mesh and rv2 != null and rv != null and rv2.mesh == rv.mesh)
		varon2.queue_free()
	_ok("4 una capucha suya le apaga el pelo que sobresale", varon.poner_ropa("capucha_verde_var") and Ropa3D.zonas_tapadas(varon.get("_modelo") as Node3D).any(func(z): return String(z).begins_with("pelo_fuera_")))
	varon.quitar_ropa("capucha_verde_var")
	_ok("4 a nadie se le da ya forma por código", not cm.has_meta(FormaVaron.META_FORMA) and not cv.has_meta(FormaVaron.META_FORMA))

	# 5 · la complexión
	var a: Dictionary = Complexion.de("mujer", 7)
	var b: Dictionary = Complexion.de("mujer", 7)
	_ok("5 la misma semilla da la misma persona", a == b and not a.is_empty())
	_ok("5 un cuerpo que no existe no da nada", Complexion.de("ogro", 1).is_empty() and Complexion.crear("ogro", 1) == null)
	var distintas: Dictionary = {}
	var fuera: Array = []
	var pelos: Dictionary = {}
	var pieles: Dictionary = {}
	var suma: Dictionary = {}
	var extremo: Dictionary = {}
	const N: int = 400
	for cuerpo in Complexion.cuerpos():
		var base: Dictionary = Complexion.CUERPOS[cuerpo]
		for m in Complexion.MEDIDAS:
			suma["%s:%s" % [cuerpo, m]] = 0.0
			extremo["%s:%s" % [cuerpo, m]] = 0.0
		for i in N:
			var c: Dictionary = Complexion.de(String(cuerpo), i)
			distintas["%s %.4f %.4f %.4f %s %s" % [cuerpo, c["alto"], c["hombros"], c["cadera"], c["pelo"], c["piel"]]] = true
			pelos[c["pelo"]] = true
			pieles[c["piel"]] = true
			for m in Complexion.MEDIDAS:
				var d: float = float(c[m]) / float(base[m]) - 1.0
				suma["%s:%s" % [cuerpo, m]] += d
				extremo["%s:%s" % [cuerpo, m]] = maxf(float(extremo["%s:%s" % [cuerpo, m]]), absf(d))
				if absf(d) > float(Complexion.VARIANZA[m]) + 0.0001:
					fuera.append("%s %d %s %.3f" % [cuerpo, i, m, d])
	_ok("5 en %d por cuerpo nadie se sale de su rango" % N, fuera.is_empty(), str(fuera.slice(0, 4)))
	_ok("5 casi todos son distintos entre sí", distintas.size() > int(N * 2 * 0.98), "%d de %d" % [distintas.size(), N * 2])
	_ok("5 salen todos los colores de pelo y de piel", pelos.size() == Complexion.PELOS.size() and pieles.size() == Complexion.PIELES.size(),
		"%d pelos, %d pieles" % [pelos.size(), pieles.size()])
	var sesgo: Array = []
	var sin_usar: Array = []
	for k in suma.keys():
		var m: String = String(k).get_slice(":", 1)
		if absf(float(suma[k]) / N) > float(Complexion.VARIANZA[m]) * 0.15:
			sesgo.append("%s media %.4f" % [k, float(suma[k]) / N])
		if float(extremo[k]) < float(Complexion.VARIANZA[m]) * 0.6:
			sin_usar.append("%s máx %.4f de %.3f" % [k, float(extremo[k]), float(Complexion.VARIANZA[m])])
	_ok("5 la media de cada medida se queda en la del cuerpo", sesgo.is_empty(), str(sesgo))
	_ok("5 el rango se usa (alguien llega al 60 % del extremo)", sin_usar.is_empty(), str(sin_usar))
	_ok("5 el varón de partida es algo más alto que la mujer, y lo demás lo trae su malla (medidas a 1,0)", float(Complexion.CUERPOS["varon"]["alto"]) > float(Complexion.CUERPOS["mujer"]["alto"])
		and is_equal_approx(float(Complexion.CUERPOS["varon"]["hombros"]), 1.0) and is_equal_approx(float(Complexion.CUERPOS["varon"]["cadera"]), 1.0))

	# 6 · aplicar
	var c6: Dictionary = Complexion.de("varon", 3)
	Complexion.aplicar(varon, c6)
	_ok("6 mide lo que dice su complexión", absf(varon.alto_modelo() * varon.scale.y - float(c6["alto"])) < 0.01,
		"%.3f / %.3f" % [varon.alto_modelo() * varon.scale.y, float(c6["alto"])])
	_ok("6 sus proporciones son las de la complexión", varon.proporcion != null and is_equal_approx(varon.proporcion.hombros, float(c6["hombros"]))
		and is_equal_approx(varon.proporcion.cadera, float(c6["cadera"])) and is_equal_approx(varon.proporcion.cabeza, float(c6["cabeza"])))
	var n_color: int = varon.colorear(c6["pelo_color"] as Color, c6["piel_tinte"] as Color)
	var n_zonas: int = cv.mesh.get_surface_count()
	_ok("6 el color llega a todas las superficies del cuerpo (piel y pelo) y a ninguna de la ropa", n_color == n_zonas and n_zonas >= 3, "%d de %d" % [n_color, n_zonas])
	var con_recolor: int = 0
	var ropa_con_recolor: int = 0
	for e in (varon.get("_juguete") as Array):
		var activo: bool = float((e[1] as ShaderMaterial).get_shader_parameter("recolor")) > 0.0 if (e[1] as ShaderMaterial).get_shader_parameter("recolor") != null else false
		var nombre: String = (e[0] as StandardMaterial3D).resource_name
		if activo and (nombre.begins_with("piel") or nombre.begins_with("pelo")):
			con_recolor += 1
		elif activo:
			ropa_con_recolor += 1
	var esperado: int = n_zonas if ((c6["pelo_color"] as Color).a > 0.0 or not (c6["piel_tinte"] as Color).is_equal_approx(Color.WHITE)) else 0
	_ok("6 el shader del cuerpo queda con el recolor encendido y el de la ropa no", con_recolor == esperado and ropa_con_recolor == 0, "%d cuerpo, %d ropa" % [con_recolor, ropa_con_recolor])
	_ok("6 la jugadora no lleva recolor (su shader hace lo de siempre)", jug == null or _sin_recolor(jug))
	# Complexion.crear devuelve al habitante ya coloreado y quien llama lo viste DESPUÉS: el color tiene que sobrevivir a ponerle y quitarle ropa.
	var castano: Color = Color(0.47, 0.30, 0.19)
	varon.colorear(castano, Color.WHITE)
	varon.poner_ropa("tunica_campana_var")
	varon.poner_ropa("capelina_campana_var")
	varon.quitar_ropa("capelina_campana_var")
	_ok("6 el color sigue puesto después de vestirlo y desvestirlo", _con_color(varon, castano) == n_zonas, "%d de %d" % [_con_color(varon, castano), n_zonas])
	varon.quitar_ropa("tunica_campana_var")
	var nuevo: Pj3D = Complexion.crear("mujer", 12)
	_ok("6 Complexion.crear devuelve el personaje cargado, con su complexión apuntada", nuevo != null and nuevo.personaje == "habitante_mujer"
		and (nuevo.get_meta("complexion", {}) as Dictionary).get("semilla", -1) == 12)
	if nuevo != null:
		nuevo.free()
