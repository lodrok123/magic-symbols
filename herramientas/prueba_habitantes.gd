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
	_ok("3 la malla del varón es otra, con los mismos vértices y superficies", cv.mesh != cm.mesh and cv.mesh.get_surface_count() == cm.mesh.get_surface_count()
		and _vertices(cv.mesh) == _vertices(cm.mesh), "%d/%d superficies, %d/%d vértices" % [cv.mesh.get_surface_count(), cm.mesh.get_surface_count(),
		_vertices(cv.mesh), _vertices(cm.mesh)])
	var nombres_ok: bool = true
	for s in cm.mesh.get_surface_count():
		if (cv.mesh as ArrayMesh).surface_get_name(s) != (cm.mesh as ArrayMesh).surface_get_name(s):
			nombres_ok = false
	_ok("3 las superficies conservan el nombre (Ropa3D apaga zonas por nombre)", nombres_ok)
	var reposo_ok: bool = sk_v.get_bone_count() == sk_m.get_bone_count()
	for b in sk_m.get_bone_count():
		if reposo_ok and not sk_v.get_bone_rest(b).is_equal_approx(sk_m.get_bone_rest(b)):
			reposo_ok = false
	_ok("3 el esqueleto es el mismo (huesos y reposo): le valen los mismos clips", reposo_ok and cv.skin == cm.skin)
	var cin_m: float = _semiancho(cm, sk_m, 0.60, 0.66)
	var cin_v: float = _semiancho(cv, sk_v, 0.60, 0.66)
	var cad_m: float = _semiancho(cm, sk_m, 0.42, 0.50)
	var cad_v: float = _semiancho(cv, sk_v, 0.42, 0.50)
	_ok("3 cintura más ancha (×1,2 o más)", cin_v > cin_m * 1.2, "%.3f -> %.3f" % [cin_m, cin_v])
	_ok("3 cadera más estrecha (×0,92 o menos)", cad_v < cad_m * 0.92, "%.3f -> %.3f" % [cad_m, cad_v])
	_ok("3 cadera/cintura: de marcada (> 1,7) a casi recta (< 1,3)", cad_m / cin_m > 1.7 and cad_v / cin_v < 1.3, "%.2f -> %.2f" % [cad_m / cin_m, cad_v / cin_v])
	var caja_m: AABB = cm.mesh.get_aabb()
	var caja_v: AABB = cv.mesh.get_aabb()
	_ok("3 misma altura, pies en el suelo y brazos donde estaban (la caja no cambia de alto ni de ancho)", absf(caja_v.size.y - caja_m.size.y) < 0.001
		and absf(caja_v.position.y - caja_m.position.y) < 0.001 and absf(caja_v.size.x - caja_m.size.x) < 0.001,
		"%s -> %s" % [caja_m.size, caja_v.size])
	_ok("3 por debajo de la rodilla y en la cabeza nada cambia", FormaVaron.deformar(Vector3(0.08, 0.15, 0.01), 0.0, 0.0).is_equal_approx(Vector3(0.08, 0.15, 0.01))
		and FormaVaron.deformar(Vector3(0.05, 0.85, 0.02), 0.0, 1.0).is_equal_approx(Vector3(0.05, 0.85, 0.02)))
	_ok("3 un vértice de brazo no se mueve aunque esté a la altura de la cadera", FormaVaron.deformar(Vector3(0.2, 0.5, 0.0), 1.0, 0.0).is_equal_approx(Vector3(0.2, 0.5, 0.0)))

	# 4 · la ropa del varón
	var rm: MeshInstance3D = Ropa3D.puesta(mujer.get("_modelo") as Node3D, "conjunto_int")
	var rv: MeshInstance3D = Ropa3D.puesta(varon.get("_modelo") as Node3D, "conjunto_int")
	_ok("4 el varón nace vestido y su prenda es otra malla que la de la mujer", rv != null and rm != null and rv.mesh != rm.mesh)
	if rv != null and rm != null:
		var r_cin_v: float = _semiancho(rv, sk_v, 0.60, 0.66)
		var r_cin_m: float = _semiancho(rm, sk_m, 0.60, 0.66)
		_ok("4 la camisa se ensancha con la cintura", r_cin_v > r_cin_m * 1.2, "%.3f -> %.3f" % [r_cin_m, r_cin_v])
		# La holgura de la ropa sobre la piel no puede perderse: la misma cuenta mueve las dos.
		_ok("4 la camisa sigue por fuera de la piel en la cintura (misma holgura o más)", r_cin_v - cin_v >= (r_cin_m - cin_m) - 0.0005,
			"holgura %.4f -> %.4f" % [r_cin_m - cin_m, r_cin_v - cin_v])
	var varon2: Pj3D = _cargar("habitante_varon")
	if varon2 != null:
		var rv2: MeshInstance3D = Ropa3D.puesta(varon2.get("_modelo") as Node3D, "conjunto_int")
		_ok("4 dos varones comparten la malla del cuerpo y la de la prenda (una cuenta por malla y sesión)", _cuerpo(varon2).mesh == cv.mesh
			and rv2 != null and rv != null and rv2.mesh == rv.mesh)
		varon2.queue_free()
	_ok("4 otra prenda puesta después también toma la forma", varon.poner_ropa("tunica_campana_int")
		and Ropa3D.puesta(varon.get("_modelo") as Node3D, "tunica_campana_int").has_meta(FormaVaron.META_FORMA))
	varon.quitar_ropa("tunica_campana_int")
	_ok("4 a la mujer no se le da forma", not cm.has_meta(FormaVaron.META_FORMA) and not rm.has_meta(FormaVaron.META_FORMA))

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
	_ok("5 el varón de partida es más alto y más ancho de hombros que la mujer", float(Complexion.CUERPOS["varon"]["alto"]) > float(Complexion.CUERPOS["mujer"]["alto"])
		and float(Complexion.CUERPOS["varon"]["hombros"]) > float(Complexion.CUERPOS["mujer"]["hombros"]))

	# 6 · aplicar
	var c6: Dictionary = Complexion.de("varon", 3)
	Complexion.aplicar(varon, c6)
	_ok("6 mide lo que dice su complexión", absf(varon.alto_modelo() * varon.scale.y - float(c6["alto"])) < 0.01,
		"%.3f / %.3f" % [varon.alto_modelo() * varon.scale.y, float(c6["alto"])])
	_ok("6 sus proporciones son las de la complexión", varon.proporcion != null and is_equal_approx(varon.proporcion.hombros, float(c6["hombros"]))
		and is_equal_approx(varon.proporcion.cadera, float(c6["cadera"])) and is_equal_approx(varon.proporcion.cabeza, float(c6["cabeza"])))
	var n_color: int = varon.colorear(c6["pelo_color"] as Color, c6["piel_tinte"] as Color)
	_ok("6 el color llega a las 17 superficies del cuerpo (15 de pelo y 2 de piel) y a ninguna de la ropa", n_color == 17, str(n_color))
	var con_recolor: int = 0
	var ropa_con_recolor: int = 0
	for e in (varon.get("_juguete") as Array):
		var activo: bool = float((e[1] as ShaderMaterial).get_shader_parameter("recolor")) > 0.0 if (e[1] as ShaderMaterial).get_shader_parameter("recolor") != null else false
		var nombre: String = (e[0] as StandardMaterial3D).resource_name
		if activo and (nombre.begins_with("piel") or nombre.begins_with("pelo")):
			con_recolor += 1
		elif activo:
			ropa_con_recolor += 1
	var esperado: int = 17 if ((c6["pelo_color"] as Color).a > 0.0 or not (c6["piel_tinte"] as Color).is_equal_approx(Color.WHITE)) else 0
	_ok("6 el shader del cuerpo queda con el recolor encendido y el de la ropa no", con_recolor == esperado and ropa_con_recolor == 0, "%d cuerpo, %d ropa" % [con_recolor, ropa_con_recolor])
	_ok("6 la jugadora no lleva recolor (su shader hace lo de siempre)", jug == null or _sin_recolor(jug))
	# Complexion.crear devuelve al habitante ya coloreado y quien llama lo viste DESPUÉS: el color tiene que sobrevivir a ponerle y quitarle ropa.
	var castano: Color = Color(0.47, 0.30, 0.19)
	varon.colorear(castano, Color.WHITE)
	varon.poner_ropa("tunica_campana_int")
	varon.poner_ropa("capelina_campana_int")
	varon.quitar_ropa("capelina_campana_int")
	_ok("6 el color sigue puesto después de vestirlo y desvestirlo", _con_color(varon, castano) == 17, "%d de 17" % _con_color(varon, castano))
	varon.quitar_ropa("tunica_campana_int")
	var nuevo: Pj3D = Complexion.crear("mujer", 12)
	_ok("6 Complexion.crear devuelve el personaje cargado, con su complexión apuntada", nuevo != null and nuevo.personaje == "habitante_mujer"
		and (nuevo.get_meta("complexion", {}) as Dictionary).get("semilla", -1) == 12)
	if nuevo != null:
		nuevo.free()
