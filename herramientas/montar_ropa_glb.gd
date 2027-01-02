extends SceneTree
## MONTA una prenda de la jugadora base como .glb con EL MISMO esqueleto: toma lo que escribe `herramientas/rig/encajar_ropa.py` (geometría y pesos en .json,
## texturas en .png) y lo pone sobre una copia de la escena de `jugadora_base.glb` en lugar de su malla, con el Skin de la base (mismos huesos, mismas poses
## de enlace). Así no hay una reexportación de Blender que reoriente huesos. Sin ventana:
##   godot --headless --path . --script res://herramientas/montar_ropa_glb.gd -- <carpeta_blender> <prenda> <glb_salida> [<nombre_malla> [muelles] [doble_cara]]
## Con `muelles` (la capa) añade al esqueleto exportado las cadenas de CapaMuelles3D y les pasa el peso de la mitad baja (ver `_muelles`).
## <prenda> = nombre del .json (capa, tunica, capucha, piernas). Las texturas son las de la carpeta: ropa_basecolor.png y, si las hay, ropa_normal.png y ropa_rm.png
## (sin ellas la prenda va mate y sin relieve).

const GLB_BASE: String = "res://arte/modelos/jugadora_base.glb"
const CALIDAD_JPEG: float = 0.9
const LADO_TEXTURAS: int = 1024
## Rugosidad en el canal verde y metálico en el azul (como el `_rm` de goblin_base).
const ROUGHNESS_MIN: float = 0.0
## 5.º argumento: la prenda lleva las cadenas de muelles de la capa (CapaMuelles3D).
const MUELLES: String = "muelles"
const DOBLE_CARA: String = "doble_cara"     ## 12/11: argumento extra (en cualquier posición tras el 4.º): se dibujan las dos caras (prenda sin forro)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3:
		push_error("uso: -- <carpeta_blender> <prenda> <glb_salida> [<nombre_malla>]")
		quit(2)
		return
	var carpeta: String = a[0]
	var f := FileAccess.open("%s/%s.json" % [carpeta, a[1]], FileAccess.READ)
	if f == null:
		push_error("no se pudo abrir el json de la prenda")
		quit(1)
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	# 2/12: `base=<res://...glb>` (en cualquier posición tras el 3.º) monta la prenda sobre OTRO cuerpo con el mismo esqueleto (jugadora_intermedia).
	var glb_base: String = GLB_BASE
	for x in a:
		if String(x).begins_with("base="):
			glb_base = String(x).substr(5)
	var escena: Node = (load(glb_base) as PackedScene).instantiate()
	var sk: Skeleton3D = escena.find_children("*", "Skeleton3D", true, false)[0]
	var viejo: MeshInstance3D = escena.find_children("*", "MeshInstance3D", true, false)[0]
	var skin: Skin = viejo.skin.duplicate() as Skin
	# Índice de enlace del Skin de cada hueso (los .json llevan los huesos por nombre).
	var enlace_de: Dictionary = {}
	for b in skin.get_bind_count():
		var nombre: String = skin.get_bind_name(b)
		if nombre == "" and skin.get_bind_bone(b) >= 0:
			nombre = sk.get_bone_name(skin.get_bind_bone(b))
		enlace_de[nombre] = b
	var huesos: Array = d["huesos"]
	var al_enlace: Array = []
	for h in huesos:
		if not enlace_de.has(String(h)):
			push_error("el Skin de la base no tiene el hueso %s" % h)
			quit(1)
			return
		al_enlace.append(int(enlace_de[String(h)]))
	var pos: Array = d["pos"]
	var nor: Array = d["nor"]
	var uv: Array = d["uv"]
	var jn: Array = d["joints"]
	var pe: Array = d["weights"]
	var idx: Array = d["idx"]
	if a.size() > 4 and a[4] == MUELLES:
		_muelles(sk, skin, enlace_de, al_enlace, pos, jn, pe, idx)
	# 2/12: `zonas=<ruta .json>` parte la prenda en SUPERFICIES CON NOMBRE (Ropa3D apaga las que tapa otra prenda de encima: `oculta` en ropa.json). El .json es
	# una lista de reglas, la primera que cumple el centro del triángulo gana: {"nombre", "alto": [mín, máx], "x": [mín, máx] (|x|), "fondo": [mín, máx]
	# (− = delante)}, en el espacio de la malla de la base; lo que no cumple ninguna va a la superficie `resto` (la primera). Sin `zonas`, una sola superficie.
	var reglas: Array = []
	for x in a:
		if String(x).begins_with("zonas="):
			var fz := FileAccess.open(String(x).substr(6), FileAccess.READ)
			if fz == null:
				push_error("no se pudo abrir " + String(x).substr(6))
				quit(1)
				return
			reglas = JSON.parse_string(fz.get_as_text())
	var nombres_zona: Array = ["resto"]
	for r in reglas:
		if not nombres_zona.has(String(r["nombre"])):
			nombres_zona.append(String(r["nombre"]))
	var color_zonas: Image = null
	var mapas: Dictionary = {}
	# `mapa_subdivide` (3/12): los triángulos que la máscara corta (unos vértices tapados y otros no) se parten en 4 esas veces ANTES de repartirlos en zonas.
	# La camisa de Meshy tiene triángulos largos y finos: sin partirlos, el borde del recorte salía en dientes de sierra (picos blancos sobre el chaleco).
	for r in reglas:
		if not r.has("mapa") or mapas.has(String(r["mapa"])):
			continue
		var mapa_r: Image = Image.load_from_file(ProjectSettings.globalize_path(String(r["mapa"])))
		mapas[String(r["mapa"])] = mapa_r
		for pasada in int(r.get("mapa_subdivide", 0)):
			var idx2: Array = []
			var medio: Dictionary = {}
			var partidos := 0
			for t in range(0, idx.size(), 3):
				var v: Array = [int(idx[t]), int(idx[t + 1]), int(idx[t + 2])]
				var cen := Vector3.ZERO
				for k in 3:
					cen += Vector3(pos[v[k]][0], pos[v[k]][1], pos[v[k]][2]) / 3.0
				var cuantos := 0
				for k in 3:
					if _tapado(mapa_r, r["mapa_caja"], Vector3(pos[v[k]][0], pos[v[k]][1], pos[v[k]][2]), float(r.get("mapa_margen", 0.01)), cen.z):
						cuantos += 1
				if cuantos == 0 or cuantos == 3:
					idx2.append_array(v)
					continue
				partidos += 1
				var m: Array = []
				for k in 3:
					var i0: int = v[k]
					var i1: int = v[(k + 1) % 3]
					var clave := Vector2i(mini(i0, i1), maxi(i0, i1))
					if not medio.has(clave):
						medio[clave] = pos.size()
						var n := (Vector3(nor[i0][0], nor[i0][1], nor[i0][2]) + Vector3(nor[i1][0], nor[i1][1], nor[i1][2])).normalized()
						pos.append([(pos[i0][0] + pos[i1][0]) * 0.5, (pos[i0][1] + pos[i1][1]) * 0.5, (pos[i0][2] + pos[i1][2]) * 0.5])
						nor.append([n.x, n.y, n.z])
						uv.append([(uv[i0][0] + uv[i1][0]) * 0.5, (uv[i0][1] + uv[i1][1]) * 0.5])
						# pesos: media de los dos extremos, los 4 huesos que más pesan, normalizados
						var suma: Dictionary = {}
						for e in [i0, i1]:
							for j in 4:
								suma[int(jn[e][j])] = float(suma.get(int(jn[e][j]), 0.0)) + float(pe[e][j]) * 0.5
						var orden: Array = suma.keys()
						orden.sort_custom(func(x, y): return suma[x] > suma[y])
						var js: Array = []
						var ps: Array = []
						var total := 0.0
						for j in 4:
							js.append(orden[j] if j < orden.size() else 0)
							ps.append(float(suma[orden[j]]) if j < orden.size() else 0.0)
							total += ps[j]
						for j in 4:
							ps[j] = ps[j] / total if total > 0.0 else 0.0
						jn.append(js)
						pe.append(ps)
					m.append(int(medio[clave]))
				idx2.append_array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]])
			idx = idx2
			print("SUBDIVIDE pasada %d: %d triángulos partidos" % [pasada + 1, partidos])
	var tris_zona: Array = []
	for z in nombres_zona:
		tris_zona.append([])      # Array y no PackedInt32Array: dentro de otro Array, el `append` sobre un Packed se hace sobre una copia
	for t in range(0, idx.size(), 3):
		var cen := Vector3.ZERO
		for k in 3:
			var q: Array = pos[int(idx[t + k])]
			cen += Vector3(q[0], q[1], q[2]) / 3.0
		var zona: int = 0
		for r in reglas:
			# `luz_max` (2/12): además, el color de la textura en el centro del triángulo es más oscuro que eso (0–1). La túnica de Meshy trae las sisas TAPADAS por
			# dentro con una cazoleta casi negra: se manda a una zona que la propia prenda apaga.
			if r.has("luz_max"):
				if color_zonas == null:
					color_zonas = Image.load_from_file("%s/ropa_basecolor.png" % carpeta)
				var uvc := Vector2.ZERO
				for k in 3:
					var w: Array = uv[int(idx[t + k])]
					uvc += Vector2(w[0], w[1]) / 3.0
				var px: Color = color_zonas.get_pixel(clampi(int(uvc.x * color_zonas.get_width()), 0, color_zonas.get_width() - 1),
						clampi(int(uvc.y * color_zonas.get_height()), 0, color_zonas.get_height() - 1))
				if px.get_luminance() > float(r["luz_max"]):
					continue
			# `mapa` (3/12, la camisa bajo el chaleco de la skin roja): además, la mayor parte del triángulo queda TAPADA por otra prenda según
			# la máscara de profundidad de herramientas/rig/mascara_tapado.py (rojo = de frente, verde = de espalda; `mapa_caja` = [x mínima, alto máximo, metros por píxel]).
			# Con `"tapado": false` la regla es la contraria: el triángulo asoma por algún lado (el escote).
			if r.has("mapa"):
				var ruta_mapa := String(r["mapa"])
				if not mapas.has(ruta_mapa):
					mapas[ruta_mapa] = Image.load_from_file(ProjectSettings.globalize_path(ruta_mapa))
				var margen_mapa := float(r.get("mapa_margen", 0.01))
				var tapado := _tapado(mapas[ruta_mapa], r["mapa_caja"], cen, margen_mapa)
				# El centro y `mapa_vertices` vértices (3 si no se dice) tienen que estar tapados.
				var cuantos := 0
				for k in 3:
					var q2: Array = pos[int(idx[t + k])]
					if _tapado(mapas[ruta_mapa], r["mapa_caja"], Vector3(q2[0], q2[1], q2[2]), margen_mapa, cen.z):
						cuantos += 1
				tapado = tapado and cuantos >= int(r.get("mapa_vertices", 3))
				if tapado != bool(r.get("tapado", true)):
					continue
			if _en(r, "alto", cen.y) and _en(r, "x", absf(cen.x)) and _en(r, "fondo", -cen.z):
				zona = nombres_zona.find(String(r["nombre"]))
				break
		(tris_zona[zona] as Array).append(t)
	# 3/12: `espinilla` (jugadora_intermedia, decisión de Pablo «Sí, con espinilla corta»): la prenda se encaja y se parte en zonas sobre el cuerpo SIN acortar
	# (jugadora_intermedia_encaje.glb, donde están medidas las alturas de las configs y de las zonas) y aquí se acorta como el cuerpo del juego.
	# La misma cuenta que herramientas/rig/espinilla_intermedia.py.
	# 3/12: `muslos` (decisión de Pablo «Sí, ×1,20 y ×1,06»): muslos y cadera más anchos con el mismo campo que el cuerpo (herramientas/rig/muslos_intermedia.py),
	# ANTES de acortar (el campo está medido en el cuerpo sin acortar). Las mangas y lo que pesa en el brazo no se mueve.
	if a.has("muslos"):
		var es_brazo: Array = []
		for h in huesos:
			es_brazo.append(String(h).contains("Arm") or String(h).contains("Hand"))
		var movidos := 0
		for i in pos.size():
			var brazo := 0.0
			for j in 4:
				if bool(es_brazo[int(jn[i][j])]):
					brazo += float(pe[i][j])
			# json: [x, alto, −y de Blender] a 1,7 -> Blender a alto 1,0
			var x: float = float(pos[i][0]) / ESPINILLA_ALTO
			var yb: float = -float(pos[i][2]) / ESPINILLA_ALTO
			var z: float = float(pos[i][1]) / ESPINILLA_ALTO
			var q: Vector2 = _ensanchar_muslos(x, yb, z, brazo)
			if absf(q.x - x) > 1e-7 or absf(q.y - yb) > 1e-7:
				pos[i] = [q.x * ESPINILLA_ALTO, pos[i][1], -q.y * ESPINILLA_ALTO]
				movidos += 1
		print("MUSLOS: %d vértices movidos" % movidos)
	if a.has("espinilla"):
		var cambiados := 0
		for i in pos.size():
			var y0: float = float(pos[i][1])
			var y1: float = _acortar_espinilla(y0)
			if y1 != y0:
				pos[i] = [pos[i][0], y1, pos[i][2]]
				cambiados += 1
		print("ESPINILLA: %d vértices acortados" % cambiados)
	var mat := StandardMaterial3D.new()
	var malla := ArrayMesh.new()
	var zonas_hechas: Array = []
	for zi in nombres_zona.size():
		var tris: Array = tris_zona[zi]
		if tris.is_empty():
			continue
		var st := SurfaceTool.new()
		st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nuevo_de: Dictionary = {}
		for t in tris:
			# Godot tiene por cara delantera el sentido horario; Blender y glTF, el antihorario: se invierte cada triángulo.
			for k in [0, 2, 1]:
				var i: int = int(idx[t + k])
				if not nuevo_de.has(i):
					nuevo_de[i] = nuevo_de.size()
					st.set_normal(Vector3(nor[i][0], nor[i][1], nor[i][2]))
					st.set_uv(Vector2(uv[i][0], uv[i][1]))
					var bones := PackedInt32Array()
					var weights := PackedFloat32Array()
					for j in 4:
						bones.append(int(al_enlace[int(jn[i][j])]))
						weights.append(float(pe[i][j]))
					st.set_bones(bones)
					st.set_weights(weights)
					st.add_vertex(Vector3(pos[i][0], pos[i][1], pos[i][2]))
				st.add_index(int(nuevo_de[i]))
		st.generate_tangents()
		st.commit(malla)
		zonas_hechas.append(String(nombres_zona[zi]) if zi > 0 else (a[3] if a.size() > 3 else a[1]))
		print("ZONA %s: %d triángulos" % [zonas_hechas[-1], tris.size()])
	if malla.get_surface_count() == 0:
		push_error("la prenda no tiene triángulos")
		quit(1)
		return
	mat.resource_name = "ropa"
	# 1/1/2027 (cabezas de recambio): `material=<nombre>` da otro nombre al material. Pj3D.colorear solo recolorea los que empiezan por `piel` o
	# `pelo`: una cabeza es cuerpo, no ropa, y tiene que cambiar de pelo y de piel con el resto.
	for x in a:
		if String(x).begins_with("material="):
			mat.resource_name = String(x).substr(9)
	mat.albedo_texture = _textura("%s/ropa_basecolor.png" % carpeta)
	mat.normal_enabled = true
	mat.normal_texture = _textura("%s/ropa_normal.png" % carpeta)
	var rm: Texture2D = _textura("%s/ropa_rm.png" % carpeta)
	if rm != null:
		mat.roughness_texture = rm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = rm
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.metallic = 1.0
	else:
		# 11/11: las prendas de Meshy (uniforme de Sumicio) traen solo el color: lana y cuero mates, nada metálico (con metallic 1,0 y sin textura salían de cromo).
		mat.metallic = 0.0
	mat.roughness = 1.0
	if a.has(DOBLE_CARA):
		# 12/11 (túnica del loberno): sin forro y con las dos caras dibujadas. El forro de Meshy, a los mismos radios que la pared de fuera, peleaba con ella en
		# el cuello y la espalda (bordes desgarrados); sin forro y con una sola cara, por la sisa se veía el hueco. Con luz plana el revés se ve del mismo color.
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Una copia del material por superficie, con el nombre de la zona: al importar el .glb, Godot da a cada superficie el nombre de su material.
	for s in malla.get_surface_count():
		var ms: StandardMaterial3D = mat if s == 0 and malla.get_surface_count() == 1 else (mat.duplicate() as StandardMaterial3D)
		if malla.get_surface_count() > 1:
			ms.resource_name = String(zonas_hechas[s])
		malla.surface_set_name(s, String(zonas_hechas[s]))
		malla.surface_set_material(s, ms)
	var nuevo := MeshInstance3D.new()
	nuevo.name = a[3] if a.size() > 3 else a[1]
	nuevo.mesh = malla
	nuevo.skin = skin
	var padre: Node = viejo.get_parent()
	padre.add_child(nuevo)
	nuevo.owner = escena
	nuevo.skeleton = NodePath("..")
	nuevo.transform = viejo.transform
	padre.remove_child(viejo)
	viejo.free()
	var doc := GLTFDocument.new()
	doc.image_format = "JPEG"
	doc.lossy_quality = CALIDAD_JPEG
	var estado := GLTFState.new()
	var err: int = doc.append_from_scene(escena, estado)
	if err == OK:
		err = doc.write_to_filesystem(estado, a[2])
	print("EXPORTADO %s (err %d): %d vértices, %d triángulos, %d huesos con peso" % [a[2], err, pos.size(), idx.size() / 3, huesos.size()])
	quit(0 if err == OK else 1)


## Espinilla corta de jugadora_intermedia (alturas del GLB, 1,7 de alto): copia de herramientas/rig/espinilla_intermedia.py, acortar().
const ESPINILLA_ALTO: float = 1.7
const ESPINILLA_TOBILLO: float = 0.09
const ESPINILLA_RODILLA: float = 0.32
const ESPINILLA_ACORTE: float = 0.03


static func _acortar_espinilla(y: float) -> float:
	var a: float = ESPINILLA_TOBILLO * ESPINILLA_ALTO
	var k: float = ESPINILLA_RODILLA * ESPINILLA_ALTO
	var d: float = ESPINILLA_ACORTE * ESPINILLA_ALTO
	if y <= a:
		return y
	if y >= k:
		return y - d
	return a + (y - a) * (k - d - a) / (k - a)


## Muslos ×1,20 y cadera ×1,06 de jugadora_intermedia: copia de herramientas/rig/muslos_intermedia.py, ensanchar() (Blender a alto 1,0, mirando a −Y).
const MUSLOS_G: Array = [[0.31, 1.0], [0.39, 1.20], [0.45, 1.20], [0.53, 1.0]]
const MUSLOS_H: Array = [[0.42, 1.0], [0.50, 1.06], [0.54, 1.06], [0.62, 1.0]]
const MUSLOS_CADERA: Vector3 = Vector3(0.052, -0.011, 0.525)
const MUSLOS_RODILLA: Vector3 = Vector3(0.068, 0.004, 0.320)
const MUSLOS_DENTRO: float = 0.3
const MUSLOS_R0: float = 0.05
const MUSLOS_DESVANECE: float = 0.06
const MUSLOS_CINTURA: Array = [[0.544, 1.0], [0.602, 1.15], [0.661, 1.15], [0.728, 1.0]]      ## 3/12: cintura ×1,15 (decisión de Pablo)
const MUSLOS_FONDO_CINTURA: float = 0.4


static func _suave01(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _rampa_muslos(z: float, puntos: Array) -> float:
	if z <= float(puntos[0][0]):
		return float(puntos[0][1])
	for k in range(puntos.size() - 1):
		var za: float = float(puntos[k][0])
		var zb: float = float(puntos[k + 1][0])
		if z <= zb:
			var va: float = float(puntos[k][1])
			return va + (float(puntos[k + 1][1]) - va) * _suave01((z - za) / (zb - za))
	return float(puntos[-1][1])


static func _ensanchar_muslos(x: float, y: float, z: float, peso_brazo: float) -> Vector2:
	var f: float = 1.0 - _suave01(peso_brazo / 0.2)
	if f <= 0.0:
		return Vector2(x, y)
	var g: float = _rampa_muslos(z, MUSLOS_G)
	if g != 1.0:
		var lado: float = 1.0 if x >= 0.0 else -1.0
		var t: float = (z - MUSLOS_RODILLA.z) / (MUSLOS_CADERA.z - MUSLOS_RODILLA.z)
		var ex: float = lado * (MUSLOS_RODILLA.x + (MUSLOS_CADERA.x - MUSLOS_RODILLA.x) * t)
		var ey: float = MUSLOS_RODILLA.y + (MUSLOS_CADERA.y - MUSLOS_RODILLA.y) * t
		var dx: float = x - ex
		var dy: float = y - ey
		var r: float = sqrt(dx * dx + dy * dy)
		if r > 1e-6:
			var d: float = (g - 1.0) * minf(r, MUSLOS_R0) * (1.0 - _suave01((r - MUSLOS_R0) / MUSLOS_DESVANECE))
			var k_dentro: float = MUSLOS_DENTRO if dx * lado < 0.0 else 1.0
			x += dx / r * d * k_dentro * f
			y += dy / r * d * f
	var h: float = _rampa_muslos(z, MUSLOS_H)
	var c: float = _rampa_muslos(z, MUSLOS_CINTURA)
	x *= (1.0 + (h - 1.0) * f) * (1.0 + (c - 1.0) * f)
	y *= 1.0 + (c - 1.0) * MUSLOS_FONDO_CINTURA * f
	return Vector2(x, y)


## ¿Está el punto `p` (espacio de la base) tapado según la máscara? El lado (delante = z positiva) lo decide `z_lado` (el centro del triángulo), para que
## los tres vértices se miren en el mismo canal.
func _tapado(mapa: Image, caja: Array, p: Vector3, margen: float, z_lado: float = INF) -> bool:
	if mapa == null:
		return false
	var i := int(floor((p.x - float(caja[0])) / float(caja[2])))
	var j := int(floor((float(caja[1]) - p.y) / float(caja[2])))
	if i < 0 or j < 0 or i >= mapa.get_width() or j >= mapa.get_height():
		return false
	var c := mapa.get_pixel(i, j)
	# La máscara guarda el FONDO de la prenda (−0,25…0,25, delante negativo). Tapado = la prenda queda por delante del punto, o menos de `margen` por detrás
	# (`mapa_margen` de la regla: la camisa del conjunto es más holgada que el chaleco y lo atraviesa hasta 4 cm; el forro de la espalda, que es lo que se ve
	# por el escote, queda a más de 10).
	var fondo := -p.z
	if (p.z if z_lado == INF else z_lado) > 0.0:
		return c.r < 0.999 and c.r * 0.5 - 0.25 < fondo + margen
	return c.g > 0.001 and c.g * 0.5 - 0.25 > fondo - margen


## ¿Cumple `v` el intervalo [mín, máx] de la regla para `clave`? Sin esa clave, sí.
func _en(regla: Dictionary, clave: String, v: float) -> bool:
	if not regla.has(clave):
		return true
	var r: Array = regla[clave]
	return v >= float(r[0]) and v <= float(r[1])


## Capa con muelles (CapaMuelles3D): añade al esqueleto que se exporta las cadenas `capa_<sector>_1/2/3` (hijas de Spine2, en reposo sobre la malla), mete sus
## binds en el Skin (por nombre: en el juego Ropa3D copia los huesos al esqueleto del cuerpo antes de colgar la malla) y pasa a ellas el peso de la mitad baja
## de la capa (`CapaMuelles3D.pesos_cadena`): el borde, casi entero en `_2`. Reescribe `al_enlace`, `jn` y `pe` (4 influencias, normalizadas).
## 24/10 (segunda versión, ver CapaMuelles3D «REPARTO DE PESOS»): antes de repartir, todo el peso de hombros, brazos, antebrazos y manos que traía Blender pasa a
## Spine2 (en TODA la capa, no solo abajo), y al final se suavizan los pesos con los vecinos (`idx`, soldados por posición) SUAVIZADO_PASADAS veces.
## 25/10 (ver CapaMuelles3D «SIN CABEZA» y «NUCA»): antes de las cadenas se hornea la cabeza encogida y se pega la nuca (reescribe también `pos`), y la capa no
## lleva peso de Head: lo de Head y Neck pasa a Spine2, salvo el anillo del cierre (algo de Neck).
func _muelles(sk: Skeleton3D, skin: Skin, enlace_de: Dictionary, al_enlace: Array, pos: Array, jn: Array, pe: Array, idx: Array) -> void:
	var escala: float = (sk.get_parent() as Node3D).scale.y
	var b_padre: int = int(enlace_de[CapaMuelles3D.HUESO_PADRE])
	var malla_a_esqueleto: Transform3D = sk.get_bone_global_rest(sk.find_bone(CapaMuelles3D.HUESO_PADRE)) * skin.get_bind_pose(b_padre)
	var verts := PackedVector3Array()
	for p in pos:
		verts.append(Vector3(p[0], p[1], p[2]))
	# 0. 25/10 (CapaMuelles3D «SIN CABEZA» y «NUCA»): ANTES de calcular las cadenas, la forma de la parte alta: la cabeza encogida de Pj3D.PROPORCIONES
	# horneada con el peso de Head de Blender y la nuca pegada a la espalda (lo mismo que herramientas/repesar_capa.gd sobre una capa ya montada)
	var nombre_base: Dictionary = {}
	for n in enlace_de:
		nombre_base[int(enlace_de[n])] = String(n)
	var cuello: Vector3 = sk.get_bone_global_rest(sk.find_bone(CapaMuelles3D.HUESO_CUELLO)).origin * escala
	var cabeza: Vector3 = sk.get_bone_global_rest(sk.find_bone("mixamorig_Head")).origin * escala
	var escala_cabeza: float = float((Pj3D.PROPORCIONES.get("jugadora_base", [1.0]) as Array)[0])
	var forma := PackedVector3Array()
	for i in verts.size():
		var h: float = 0.0
		for k in 4:
			var nb: String = String(nombre_base.get(int(al_enlace[int(jn[i][k])]), ""))
			if CapaMuelles3D.es_hueso_cabeza(nb) and nb != CapaMuelles3D.HUESO_CUELLO:
				h += float(pe[i][k])
		forma.append(CapaMuelles3D.encoger_con_cabeza(malla_a_esqueleto * verts[i] * escala, h, cabeza, escala_cabeza))
	forma = CapaMuelles3D.ajustar_nuca(forma, Vector2(cuello.x, cuello.z))
	for i in verts.size():
		verts[i] = malla_a_esqueleto.affine_inverse() * (forma[i] / escala)
		pos[i] = [verts[i].x, verts[i].y, verts[i].z]
	var globales: Dictionary = {}
	for c in CapaMuelles3D.cadenas(sk, verts, malla_a_esqueleto, escala):
		var j: int = sk.get_bone_count()
		sk.add_bone(String(c["nombre"]))
		var padre: int = sk.find_bone(String(c["padre"]))
		sk.set_bone_parent(j, padre)
		var g_padre: Transform3D = globales.get(String(c["padre"]), sk.get_bone_global_rest(padre))
		sk.set_bone_rest(j, g_padre.affine_inverse() * (c["global"] as Transform3D))
		globales[String(c["nombre"])] = c["global"]
		skin.add_named_bind(String(c["nombre"]), (c["global"] as Transform3D).affine_inverse() * malla_a_esqueleto)
		enlace_de[String(c["nombre"])] = skin.get_bind_count() - 1
	sk.reset_bone_poses()
	var pts := PackedVector3Array()
	for v in verts:
		pts.append(malla_a_esqueleto * v * escala)
	var borde: float = INF
	for p in pts:
		borde = minf(borde, p.y)
	var centro: Vector2 = CapaMuelles3D._centro(pts, borde)
	var nombre_de_bind: Dictionary = {}
	for n in enlace_de:
		nombre_de_bind[int(enlace_de[n])] = String(n)
	var bind_cuerpo: int = int(enlace_de[CapaMuelles3D.HUESO_CUERPO_CAPA])
	# 1. pesos por vértice como diccionario {bind: peso}: los de Blender con los brazos pasados a Spine2, mezclados con las cadenas
	var pesos: Array = []
	var hechos: int = 0
	var quitado_brazo: float = 0.0
	for i in verts.size():
		var w: Dictionary = {}
		for k in 4:
			var bind: int = int(al_enlace[int(jn[i][k])])
			var v: float = float(pe[i][k])
			if v <= 0.0:
				continue
			if CapaMuelles3D.es_hueso_brazo(String(nombre_de_bind.get(bind, ""))):
				quitado_brazo += v
				bind = bind_cuerpo
			w[bind] = float(w.get(bind, 0.0)) + v
		# sin cabeza: Head (y Neck) a Spine2, salvo el anillo del cierre, que lleva algo de Neck (CapaMuelles3D.pesos_sin_cabeza)
		var por_nombre: Dictionary = {}
		for bind in w:
			por_nombre[String(nombre_de_bind[bind])] = w[bind]
		por_nombre = CapaMuelles3D.pesos_sin_cabeza(por_nombre, pts[i], cuello)
		w = {}
		for n in por_nombre:
			w[int(enlace_de[n])] = por_nombre[n]
		var r: Dictionary = CapaMuelles3D.pesos_cadena(pts[i], centro, borde)
		var parte: float = float(r["parte"])
		if parte > 0.0:
			for bind in w:
				w[bind] = float(w[bind]) * (1.0 - parte)
			for nombre in (r["pesos"] as Dictionary):
				var bind: int = int(enlace_de[nombre])
				w[bind] = float(w.get(bind, 0.0)) + float(r["pesos"][nombre])
			hechos += 1
		pesos.append(w)
	# 2. suavizado con los vecinos (vértices soldados por posición, aristas de los triángulos)
	var grupo_pos: Dictionary = {}
	var id_de: PackedInt32Array = PackedInt32Array()
	id_de.resize(verts.size())
	for i in verts.size():
		var key: Vector3i = Vector3i((verts[i] * 1e5).round())
		if not grupo_pos.has(key):
			grupo_pos[key] = i
		id_de[i] = int(grupo_pos[key])
	var vecinos: Dictionary = {}
	for t in range(0, idx.size(), 3):
		for e in 3:
			var a: int = id_de[int(idx[t + e])]
			var c: int = id_de[int(idx[t + (e + 1) % 3])]
			if a == c:
				continue
			if not vecinos.has(a):
				vecinos[a] = {}
			if not vecinos.has(c):
				vecinos[c] = {}
			vecinos[a][c] = true
			vecinos[c][a] = true
	for _pasada in CapaMuelles3D.SUAVIZADO_PASADAS:
		var nuevo: Dictionary = {}
		for g in vecinos:
			var media: Dictionary = {}
			var n: int = 0
			for h in vecinos[g]:
				for bind in pesos[h]:
					media[bind] = float(media.get(bind, 0.0)) + float(pesos[h][bind])
				n += 1
			var w: Dictionary = {}
			for bind in pesos[g]:
				w[bind] = float(pesos[g][bind]) * (1.0 - CapaMuelles3D.SUAVIZADO_MEZCLA)
			for bind in media:
				w[bind] = float(w.get(bind, 0.0)) + float(media[bind]) / maxf(n, 1) * CapaMuelles3D.SUAVIZADO_MEZCLA
			nuevo[g] = w
		for g in nuevo:
			pesos[g] = nuevo[g]
	# 3. a 4 influencias, normalizadas; los vértices soldados comparten los pesos de su grupo
	for i in verts.size():
		var w: Dictionary = pesos[id_de[i]]
		var orden: Array = w.keys()
		orden.sort_custom(func(x, y): return float(w[x]) > float(w[y]))
		var js2: Array = []
		var ws: Array = []
		var tot: float = 0.0
		for k in 4:
			js2.append(int(orden[k]) if k < orden.size() else 0)
			ws.append(float(w[orden[k]]) if k < orden.size() else 0.0)
			tot += float(ws[k])
		for k in 4:
			ws[k] = float(ws[k]) / maxf(tot, 1e-9)
		jn[i] = js2
		pe[i] = ws
	# a partir de aquí jn lleva índices de enlace directamente
	al_enlace.clear()
	for b in skin.get_bind_count():
		al_enlace.append(b)
	print("MUELLES %d huesos de capa, %d vértices con peso en las cadenas (borde %.3f), peso de brazo pasado a Spine2: %.0f" % [globales.size(), hechos, borde, quitado_brazo])


func _textura(ruta: String) -> Texture2D:
	var img := Image.load_from_file(ruta)
	if img == null:
		return null
	if img.get_width() > LADO_TEXTURAS:
		img.resize(LADO_TEXTURAS, LADO_TEXTURAS, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	return ImageTexture.create_from_image(img)
