extends SceneTree
## PASA UNA PRENDA YA ENCAJADA A UN CUERPO AL OTRO CUERPO, siguiendo el esqueleto (1/1/2027, habitante varón).
##
##   godot --headless --path . --script res://herramientas/pasar_ropa_a_cuerpo.gd -- <prenda.glb> <cuerpo_origen.glb> <cuerpo_destino.glb> <salida.glb> [ancho=<k>] [margen=<m>] [hueso:<Nombre>=<k>]
##
##   p. ej.  -- res://arte/modelos/ropa_int_conjunto.glb res://arte/modelos/jugadora_intermedia.glb res://arte/modelos/habitante_varon.glb arte/modelos/ropa_var_conjunto.glb
##
## Por qué: cada prenda se encaja a mano a UN cuerpo (herramientas/rig/encajar_ropa.py y una config de nudos por alturas). El varón tiene otras proporciones
## (tronco más largo, piernas más cortas, hombros más anchos, cabeza más pequeña, el brazo más caído), así que las configs de ella no le valen y rehacer una por
## prenda es una tarde por prenda. Pero los dos cuerpos llevan el MISMO esqueleto (65 huesos de Mixamo), y la prenda ya sabe de qué hueso cuelga cada vértice:
## basta con llevar cada vértice del sitio que ocupa junto a los huesos de ella al mismo sitio junto a los de él.
##
## Cuenta, por vértice:  v' = Σ peso_i · (Reposo_destino_i · Escala_i · Reposo_origen_i⁻¹) · v
##   · Reposo⁻¹ lo lleva al espacio del hueso de ella; Reposo_destino lo saca en el hueso de él (otra posición y otra dirección: la manga sigue a SU brazo).
##   · Escala_i, en el espacio del hueso (el hueso va a lo largo de su +Y): a lo LARGO, lo que mide el hueso de él entre lo que mide el de ella (la manga llega
##     a su muñeca, el pantalón a su tobillo); a lo ANCHO, el grosor del cuerpo de él entre el de ella alrededor de ese hueso (medido en las dos mallas con sus
##     pesos: media cuadrática de la distancia al eje, por separado en los dos ejes de lado del hueso, así un pecho más ancho que hondo sale más ancho que hondo).
## Las normales giran con la misma cuenta. Los huesos que la prenda trae de más (los muelles de una capa) se llevan con su hueso padre.
##
## A LA MISMA DISTANCIA DE LA PIEL. Con solo esa cuenta la prenda conserva la FORMA de ella (el pecho bajo la camisa, la cintura estrecha, la cadera ancha,
## la curva de su pierna): el primer varón vestido así salía con silueta de mujer y las rodillas hacia dentro. Así que el ancho no es uno por hueso sino uno
## por punto: desde el eje del hueso se lanza un rayo por el vértice en los DOS cuerpos, se mide dónde está la piel de cada uno, y el vértice se pone tan
## lejos de la piel de él como estaba de la de ella (una camisa a 1 cm del pecho queda a 1 cm del suyo; una capa que vuela a 20 cm sigue a 20 cm).
## Si el rayo no da con la piel en alguno de los dos, o las dos medidas no se parecen en nada, vale la escala del hueso.
##
## Y SIEMPRE POR FUERA DE LA PIEL (`margen=`, 2 mm). En ella hay prendas que van POR DENTRO de la piel sin que se note, porque la piel de debajo se apaga
## (`oculta` en ropa.json): el pantalón del conjunto va 2 cm por dentro de su muslo (el muslo se ensanchó después). Llevado tal cual, el varón salía con las
## piernas 2 cm más finas que las suyas. Lo que en ella iba por dentro o pegado, en él queda entre `margen` y `margen` + 12 mm por fuera, sin cambiar el orden
## (lo que iba más adentro sigue más adentro: dos prendas, una sobre otra, no se cruzan); de 12 mm hacia fuera, la distancia se respeta tal cual.
## `ancho=1.05` ensancha todo un 5 % de más alrededor de cada hueso; `hueso:Head=0.9` fija el ancho de un hueso (y de sus hijos sin medida propia).

const MIN_VERTICES: int = 40          ## con menos vértices de cuerpo un hueso no da una medida de grosor fiable: hereda la de su padre
const TOPE: Vector2 = Vector2(0.6, 1.7)
const TOPE_PIEL: Vector2 = Vector2(0.45, 2.2)      ## piel de él entre piel de ella a lo largo de un rayo: fuera de esto, el rayo ha dado con otra cosa


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 4:
		push_error("uso: -- <prenda.glb> <cuerpo_origen.glb> <cuerpo_destino.glb> <salida.glb> [ancho=<k>] [margen=<m>] [hueso:<Nombre>=<k>]")
		quit(2)
		return
	var ancho: float = 1.0
	var margen: float = 0.002
	var fijos: Dictionary = {}
	for x in a.slice(4):
		if String(x).begins_with("ancho="):
			ancho = float(String(x).substr(6))
		elif String(x).begins_with("margen="):
			margen = float(String(x).substr(7))
		elif String(x).begins_with("hueso:"):
			var par: PackedStringArray = String(x).substr(6).split("=")
			fijos["mixamorig_" + par[0]] = float(par[1])
	var prenda: Node = (load(a[0]) as PackedScene).instantiate()
	var origen: Node = (load(a[1]) as PackedScene).instantiate()
	var destino: Node = (load(a[2]) as PackedScene).instantiate()
	var mi_p: MeshInstance3D = prenda.find_children("*", "MeshInstance3D", true, false)[0]
	var sk_p: Skeleton3D = prenda.find_children("*", "Skeleton3D", true, false)[0]
	var sk_o: Skeleton3D = origen.find_children("*", "Skeleton3D", true, false)[0]
	var sk_d: Skeleton3D = destino.find_children("*", "Skeleton3D", true, false)[0]
	var cuerpo_o: MeshInstance3D = _cuerpo(origen)
	var cuerpo_d: MeshInstance3D = _cuerpo(destino)

	# 1) Grosor del cuerpo alrededor de cada hueso, en los dos cuerpos.
	var g_o: Dictionary = _grosores(cuerpo_o, sk_o)
	var g_d: Dictionary = _grosores(cuerpo_d, sk_d)

	# 2) La transformación de cada hueso de la PRENDA (los del cuerpo y los que traiga de más).
	var paso: Array[Transform3D] = []          # por índice de hueso del esqueleto de la prenda
	var reposo_nuevo: Array[Transform3D] = []
	var eje_o: Array[Transform3D] = []         # reposo del hueso en el cuerpo origen (identidad si es propio de la prenda)
	var eje_d: Array[Transform3D] = []
	var largos: Array[Vector2] = []            # (largo en origen, largo en destino); 0 = sin rayos para este hueso
	var tramo_o: Array[Vector3] = []           # de la cabeza del hueso a la de su hijo principal, en cada cuerpo
	var tramo_d: Array[Vector3] = []
	var giro_tramo: Array[Basis] = []          # el giro más corto que lleva el tramo de ella al de él
	var escala_de: Dictionary = {}             # nombre -> Vector3 (para el informe)
	var torsion: float = 0.0                   # lo más que difiere el giro propio de un hueso entre los dos esqueletos (grados; para el informe)
	paso.resize(sk_p.get_bone_count())
	reposo_nuevo.resize(sk_p.get_bone_count())
	eje_o.resize(sk_p.get_bone_count())
	eje_d.resize(sk_p.get_bone_count())
	largos.resize(sk_p.get_bone_count())
	tramo_o.resize(sk_p.get_bone_count())
	tramo_d.resize(sk_p.get_bone_count())
	giro_tramo.resize(sk_p.get_bone_count())
	for i in sk_p.get_bone_count():           # los padres van antes que los hijos
		var nombre: String = sk_p.get_bone_name(i)
		var j: int = sk_d.find_bone(nombre)
		var padre: int = sk_p.get_bone_parent(i)
		if j < 0 or sk_o.find_bone(nombre) < 0:
			# Hueso propio de la prenda: va con su padre.
			paso[i] = paso[padre] if padre >= 0 else Transform3D.IDENTITY
			reposo_nuevo[i] = paso[i] * sk_p.get_bone_global_rest(i)
			largos[i] = Vector2.ZERO
			continue
		var r_o: Transform3D = sk_o.get_bone_global_rest(sk_o.find_bone(nombre))
		var r_d: Transform3D = sk_d.get_bone_global_rest(j)
		var largo: float = _largo(sk_d, j) / maxf(_largo(sk_o, sk_o.find_bone(nombre)), 1e-5)
		var e: Vector3 = _escala_de(nombre, sk_o, g_o, g_d, fijos, escala_de)
		if largo <= 0.0:
			largo = float((escala_de.get(sk_p.get_bone_name(padre), Vector3.ONE) as Vector3).y) if padre >= 0 else 1.0
		e = Vector3(e.x * ancho, clampf(largo, TOPE.x, TOPE.y), e.z * ancho)
		escala_de[nombre] = e
		# El hueso de él, con los ejes de lado DE ELLA llevados por el giro más corto que pone su eje en el de él. No vale el reposo de él tal cual: el
		# giro de cada hueso sobre su propio eje (el «roll» que Blender calcula según hacia dónde apunta) no es el mismo en los dos esqueletos, y con él
		# la pernera salía GIRADA alrededor de la pierna: rodillas hacia dentro y el pantalón 2–3 cm fuera de su sitio (primera lámina del varón vestido).
		var eje_ella: Vector3 = r_o.basis.y.normalized()
		var eje_el: Vector3 = r_d.basis.y.normalized()
		var giro: Basis = Basis(Quaternion(eje_ella, eje_el)) if eje_ella.dot(eje_el) < 0.999999 else Basis.IDENTITY
		var r_d2 := Transform3D(giro * r_o.basis.orthonormalized(), r_d.origin)
		var r_o2 := Transform3D(r_o.basis.orthonormalized(), r_o.origin)
		torsion = maxf(torsion, rad_to_deg(r_d2.basis.x.angle_to(r_d.basis.x.normalized())))
		paso[i] = r_d2 * Transform3D(Basis.from_scale(e), Vector3.ZERO) * r_o2.affine_inverse()
		reposo_nuevo[i] = r_d
		# El TRAMO del hueso en cada cuerpo, de su cabeza a la de su hijo principal: el eje desde el que se lanzan los rayos. No es el +Y del reposo: el
		# esqueleto conserva la orientación de los huesos del donante y solo mueve las articulaciones, así que el +Y del muslo se va 3 cm de la rodilla.
		var cola_o: Vector3 = _cola(sk_o, sk_o.find_bone(nombre))
		var cola_d: Vector3 = _cola(sk_d, j)
		eje_o[i] = Transform3D(Basis.IDENTITY, r_o.origin)
		eje_d[i] = Transform3D(Basis.IDENTITY, r_d.origin)
		tramo_o[i] = cola_o - r_o.origin
		tramo_d[i] = cola_d - r_d.origin
		largos[i] = Vector2(tramo_o[i].length(), tramo_d[i].length())
		if _sin_rayos(nombre):
			largos[i] = Vector2.ZERO
		giro_tramo[i] = Basis(Quaternion(tramo_o[i].normalized(), tramo_d[i].normalized())) if tramo_o[i].normalized().dot(tramo_d[i].normalized()) < 0.999999 else Basis.IDENTITY
	var piel_o: TriangleMesh = _piel(cuerpo_o)
	var piel_d: TriangleMesh = _piel(cuerpo_d)
	var rayos: int = 0
	var depura := Vector3(INF, INF, INF)      # DEPURA=x,y,z en el entorno: cuenta qué se hace con los vértices a menos de 12 mm de ese punto (espacio de ella)
	if OS.get_environment("DEPURA") != "":
		var c: PackedStringArray = OS.get_environment("DEPURA").split(",")
		depura = Vector3(float(c[0]), float(c[1]), float(c[2]))
	var rayos_ok: int = 0

	# 3) Los vértices. Los índices de hueso de la malla son enlaces del Skin de la prenda: enlace -> hueso de su esqueleto.
	var skin_p: Skin = mi_p.skin
	var hueso_de_enlace: PackedInt32Array = []
	for b in skin_p.get_bind_count():
		var nb: String = skin_p.get_bind_name(b)
		hueso_de_enlace.append(sk_p.find_bone(nb) if nb != "" else skin_p.get_bind_bone(b))
	# Esqueleto de salida: el del cuerpo destino, más los huesos propios de la prenda.
	var viejo: MeshInstance3D = cuerpo_d
	var skin_n: Skin = viejo.skin.duplicate() as Skin
	var enlace_n: Dictionary = {}              # nombre -> enlace del Skin de salida
	for b in skin_n.get_bind_count():
		var nb2: String = skin_n.get_bind_name(b)
		enlace_n[nb2 if nb2 != "" else sk_d.get_bone_name(skin_n.get_bind_bone(b))] = b
	var propios: int = 0
	for i in sk_p.get_bone_count():
		var nombre2: String = sk_p.get_bone_name(i)
		if sk_d.find_bone(nombre2) >= 0:
			continue
		var nuevo_h: int = sk_d.add_bone(nombre2)
		var padre2: int = sk_d.find_bone(sk_p.get_bone_name(sk_p.get_bone_parent(i)))
		sk_d.set_bone_parent(nuevo_h, padre2)
		var local: Transform3D = (sk_d.get_bone_global_rest(padre2).affine_inverse() if padre2 >= 0 else Transform3D.IDENTITY) * reposo_nuevo[i]
		sk_d.set_bone_rest(nuevo_h, local)
		sk_d.reset_bone_pose(nuevo_h)
		skin_n.add_bind(nuevo_h, reposo_nuevo[i].affine_inverse())
		enlace_n[nombre2] = skin_n.get_bind_count() - 1
		propios += 1
	var malla_p: ArrayMesh = mi_p.mesh as ArrayMesh
	var malla := ArrayMesh.new()
	var a_malla: Transform3D = mi_p.transform          # la malla cuelga del esqueleto
	var movido: float = 0.0
	var total: int = 0
	for s in malla_p.get_surface_count():
		var arr: Array = malla_p.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ts: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var hs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var ps: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var por: int = hs.size() / vs.size()
		var hs_n := PackedInt32Array()
		hs_n.resize(hs.size())
		for v in vs.size():
			var p0: Vector3 = a_malla * vs[v]
			var p1 := Vector3.ZERO
			var n1 := Vector3.ZERO
			var t1 := Vector3.ZERO
			var suma: float = 0.0
			for k in por:
				var w: float = ps[v * por + k]
				var hueso: int = hueso_de_enlace[hs[v * por + k]]
				hs_n[v * por + k] = int(enlace_n[sk_p.get_bone_name(hueso)]) if w > 0.0 else 0
				if w <= 0.0:
					continue
				var t: Transform3D = paso[hueso]
				var llevado: Vector3 = t * p0
				if largos[hueso].x > 0.0:
					# El punto del tramo de ella más cercano al vértice, y del tramo al vértice la dirección y la distancia.
					var u_o: Vector3 = tramo_o[hueso] / largos[hueso].x
					var t_eje: float = clampf((p0 - eje_o[hueso].origin).dot(u_o) / largos[hueso].x, 0.0, 1.0)
					var a_o: Vector3 = eje_o[hueso].origin + tramo_o[hueso] * t_eje
					var radial: Vector3 = p0 - a_o
					var dist: float = radial.length()
					# Más allá de la punta del hueso (el punto más cercano del tramo es un extremo y el vértice queda en su prolongación) no hay rayo que valga:
					# desde el cuello hacia arriba da con la mandíbula, y el cuello de la camisa se le subía a la barbilla como una perilla.
					var en_la_punta: bool = (t_eje <= 0.0 or t_eje >= 1.0) and dist > 1e-4 and absf((radial / dist).dot(u_o)) > 0.6
					if dist > 1e-4 and not en_la_punta:
						rayos += 1
						var d_o: Vector3 = radial / dist
						var a_d: Vector3 = eje_d[hueso].origin + tramo_d[hueso] * t_eje
						var d_d: Vector3 = (giro_tramo[hueso] * d_o).normalized()
						var h_o: Dictionary = piel_o.intersect_ray(a_o, d_o)
						var h_d: Dictionary = piel_d.intersect_ray(a_d, d_d)
						if not h_o.is_empty() and not h_d.is_empty():
							var r_piel_o: float = a_o.distance_to(h_o["position"])
							var r_piel_d: float = a_d.distance_to(h_d["position"])
							var razon: float = r_piel_d / maxf(r_piel_o, 1e-4)
							if razon > TOPE_PIEL.x and razon < TOPE_PIEL.y:
								rayos_ok += 1
								# Cuanto más lejos de la piel va la tela (un faldón, el vuelo de una capa, el bajo de un mandil), menos pinta la piel:
								# entera hasta 3 cm, nada a partir de 10 (ahí manda la cuenta del hueso, que es suave). Y si aun así el rayo se lleva el
								# punto a más de 6 cm de donde lo deja el hueso, es que ha dado con otra parte del cuerpo: no se usa.
								var por_piel: Vector3 = a_d + d_d * (r_piel_d + _fuera_de_la_piel((dist - r_piel_o) * ancho, margen))
								var cuanto: float = 1.0 - smoothstep(0.03, 0.10, dist - r_piel_o)
								if por_piel.distance_to(llevado) < 0.06:
									llevado = llevado.lerp(por_piel, cuanto)
							if depura.distance_to(p0) < 0.012:
								print("DEPURA v %s hueso %s w %.2f t %.2f | a_o %s d_o %s piel_o %.3f dist %.3f | a_d %s d_d %s piel_d %.3f -> %s" % [p0, sk_p.get_bone_name(hueso), w, t_eje, a_o, d_o, r_piel_o, dist, a_d, d_d, r_piel_d, llevado])
				p1 += llevado * w
				n1 += (t.basis.inverse().transposed() * (a_malla.basis * ns[v])) * w
				if ts.size() > 0:
					t1 += (t.basis * (a_malla.basis * Vector3(ts[v * 4], ts[v * 4 + 1], ts[v * 4 + 2]))) * w
				suma += w
			if suma > 0.0:
				p1 /= suma
			else:
				p1 = p0
				n1 = ns[v]
			movido = maxf(movido, p1.distance_to(p0))
			vs[v] = p1
			ns[v] = n1.normalized()
			if ts.size() > 0:
				t1 = t1.normalized()
				ts[v * 4] = t1.x
				ts[v * 4 + 1] = t1.y
				ts[v * 4 + 2] = t1.z
		total += vs.size()
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		if ts.size() > 0:
			arr[Mesh.ARRAY_TANGENT] = ts
		arr[Mesh.ARRAY_BONES] = hs_n
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, malla_p.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		malla.surface_set_name(s, malla_p.surface_get_name(s))
		malla.surface_set_material(s, malla_p.surface_get_material(s))

	# 4) La escena de salida: el esqueleto del cuerpo destino con la prenda en el sitio de su malla.
	var nuevo := MeshInstance3D.new()
	nuevo.name = mi_p.name
	nuevo.mesh = malla
	nuevo.skin = skin_n
	var padre_n: Node = viejo.get_parent()
	padre_n.add_child(nuevo)
	nuevo.owner = destino
	nuevo.skeleton = NodePath("..")
	nuevo.transform = Transform3D.IDENTITY
	for otra in destino.find_children("*", "MeshInstance3D", true, false):
		if otra != nuevo:
			otra.get_parent().remove_child(otra)
			otra.free()
	var doc := GLTFDocument.new()
	doc.image_format = "JPEG"
	doc.lossy_quality = 0.9
	var estado := GLTFState.new()
	var err: int = doc.append_from_scene(destino, estado)
	if err == OK:
		err = doc.write_to_filesystem(estado, a[3])
	var resumen: Array = []
	for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot"]:
		var e2: Vector3 = escala_de.get("mixamorig_" + n, Vector3.ONE)
		resumen.append("%s %.2f/%.2f/%.2f" % [n, e2.x, e2.y, e2.z])
	print("ESCALAS (ancho/largo/fondo): " + ", ".join(resumen))
	print("PASADA %s (err %d): %d vértices en %d superficies, %d huesos propios, movimiento máximo %.3f; rayos a la piel %d de %d; giro propio de hueso corregido hasta %.0f°" % [a[3], err, total, malla.get_surface_count(), propios, movido, rayos_ok, rayos, torsion])
	quit(0 if err == OK else 1)


## La malla del cuerpo de una escena: la de más vértices con piel.
func _cuerpo(escena: Node) -> MeshInstance3D:
	var mejor: MeshInstance3D = null
	var n_mejor: int = -1
	for m in escena.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		var n: int = 0
		for s in mi.mesh.get_surface_count():
			n += mi.mesh.surface_get_array_len(s)
		if mi.skin != null and n > n_mejor:
			mejor = mi
			n_mejor = n
	return mejor


## Huesos cuyos vértices se llevan solo con la cuenta del hueso (posición, giro y escala), sin medir la piel:
##  · cabeza: un sombrero o una capucha tienen que conservar su forma, y la «piel» ahí es el pelo, que es de picos (cada rayo daría una medida distinta);
##  · cuello: el cuello de la camisa se iba a la barbilla (los rayos desde su cuello, más corto, dan con la mandíbula);
##  · manos y dedos: no hay prenda que se ciña a un dedo.
func _sin_rayos(nombre: String) -> bool:
	return nombre.contains("Head") or nombre.contains("Neck") or nombre.contains("Hand") or nombre == "headfront"


## La distancia a la piel que se le da a un punto que en el cuerpo de origen estaba a `d` de la suya (negativo = por dentro): `d` de margen + 12 mm hacia
## fuera; por debajo, una curva que crece siempre y se acerca a `margen` sin tocarlo.
func _fuera_de_la_piel(d: float, margen: float) -> float:
	var tope: float = margen + 0.012
	return d if d >= tope else margen + (tope - margen) * exp((d - tope) / 0.015)


## La piel de un cuerpo en reposo, para lanzarle rayos (espacio del esqueleto).
func _piel(cuerpo: MeshInstance3D) -> TriangleMesh:
	var caras := PackedVector3Array()
	for s in cuerpo.mesh.get_surface_count():
		var arr: Array = cuerpo.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			caras.append(cuerpo.transform * vs[i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(caras)
	return tm


## Dónde acaba el tramo de un hueso (espacio del esqueleto): la cabeza de su hijo principal, o 2 cm a lo largo de su +Y si no tiene hijos.
func _cola(sk: Skeleton3D, hueso: int) -> Vector3:
	var mejor: float = 0.0
	var hijo: int = -1
	for h in sk.get_bone_children(hueso):
		var o: Vector3 = sk.get_bone_rest(h).origin
		if o.y > mejor:
			mejor = o.y
			hijo = h
	var g: Transform3D = sk.get_bone_global_rest(hueso)
	return sk.get_bone_global_rest(hijo).origin if hijo >= 0 else g.origin + g.basis.y.normalized() * 0.02


## Lo que mide un hueso: la distancia a su hijo principal (el que más sigue su eje +Y). 0 si no tiene hijos.
func _largo(sk: Skeleton3D, hueso: int) -> float:
	var mejor: float = 0.0
	for h in sk.get_bone_children(hueso):
		var o: Vector3 = sk.get_bone_rest(h).origin
		if o.y > mejor:
			mejor = o.y
	return mejor


## nombre de hueso -> [media cuadrática de x, de z, n.º de vértices] de los vértices del cuerpo que rodean ese hueso, en el espacio del hueso.
## «Rodean» por GEOMETRÍA, no por pesos: cada vértice va al hueso cuyo tramo (de su cabeza a la de su hijo principal) le queda más cerca, y solo cuenta si cae
## en el 70 % central del tramo (junto a las articulaciones manda el hueso vecino). Primera versión, por pesos (el hueso que más pesa en el vértice): daba un
## brazo 1,40 veces más grueso y un pecho 0,72, porque los pesos de los dos cuerpos no reparten el hombro igual; la medida tiene que depender solo de la forma.
func _grosores(cuerpo: MeshInstance3D, sk: Skeleton3D) -> Dictionary:
	var tramos: Array = []          # [hueso, cabeza, cola]
	for i in sk.get_bone_count():
		var largo: float = _largo(sk, i)
		if largo > 1e-4:
			var g: Transform3D = sk.get_bone_global_rest(i)
			tramos.append([i, g.origin, g * Vector3(0.0, largo, 0.0)])
	var inv: Array[Transform3D] = []
	for i in sk.get_bone_count():
		inv.append(sk.get_bone_global_rest(i).affine_inverse())
	var acum: Dictionary = {}
	for s in cuerpo.mesh.get_surface_count():
		var vs: PackedVector3Array = cuerpo.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in vs.size():
			var p: Vector3 = cuerpo.transform * vs[v]
			var mejor: int = -1
			var d_mejor: float = INF
			var t_mejor: float = 0.0
			for k in tramos.size():
				var a0: Vector3 = tramos[k][1]
				var ab: Vector3 = (tramos[k][2] as Vector3) - a0
				var t: float = clampf((p - a0).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var d: float = p.distance_squared_to(a0 + ab * t)
				if d < d_mejor:
					d_mejor = d
					mejor = k
					t_mejor = t
			if mejor < 0 or t_mejor < 0.15 or t_mejor > 0.85:
				continue
			var hueso: int = tramos[mejor][0]
			var q: Vector3 = inv[hueso] * p
			var nombre: String = sk.get_bone_name(hueso)
			var d0: Array = acum.get(nombre, [0.0, 0.0, 0])
			acum[nombre] = [float(d0[0]) + q.x * q.x, float(d0[1]) + q.z * q.z, int(d0[2]) + 1]
	var res: Dictionary = {}
	for nombre in acum:
		var d2: Array = acum[nombre]
		res[nombre] = [sqrt(float(d2[0]) / int(d2[2])), sqrt(float(d2[1]) / int(d2[2])), int(d2[2])]
	return res


## Escala a lo ancho (x, z del hueso) de un hueso: destino entre origen, o la de su padre si no hay vértices bastantes, o la fijada a mano.
func _escala_de(nombre: String, sk_o: Skeleton3D, g_o: Dictionary, g_d: Dictionary, fijos: Dictionary, hechas: Dictionary) -> Vector3:
	if fijos.has(nombre):
		return Vector3(float(fijos[nombre]), 1.0, float(fijos[nombre]))
	if g_o.has(nombre) and g_d.has(nombre) and int(g_o[nombre][2]) >= MIN_VERTICES and int(g_d[nombre][2]) >= MIN_VERTICES:
		return Vector3(clampf(float(g_d[nombre][0]) / float(g_o[nombre][0]), TOPE.x, TOPE.y), 1.0, clampf(float(g_d[nombre][1]) / float(g_o[nombre][1]), TOPE.x, TOPE.y))
	var padre: int = sk_o.get_bone_parent(sk_o.find_bone(nombre))
	if padre >= 0 and hechas.has(sk_o.get_bone_name(padre)):
		var e: Vector3 = hechas[sk_o.get_bone_name(padre)]
		return Vector3(e.x, 1.0, e.z)
	return Vector3.ONE
