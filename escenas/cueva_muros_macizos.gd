extends RefCounted
## MUROS MACIZOS Y ANCLAJE DE LA COPIA DE LA CUEVA (29/12/2026, Pablo: «muros macizos que hagan de pared sin huecos» y «que no haya objetos levitando o sin anclar a su
## posición lógica»). Lo usa escenas/cueva_terrafina_concepto.gd; solo aspecto: las casillas `#` ya bloquean y los cuerpos de las rocas (hechizos, cámara) se quedan.
##
## NÚCLEO: las paredes del modo «homogeneo» (presentacion/paredes_lostcave.gd) son rocas sueltas, y los tabiques, tres lajas de pie por casilla: entre ellas se veía el
## otro lado. `nucleo` hace una roca cerrada con todas las casillas `#` a 3 o menos del suelo, y las rocas sueltas se esconden (`esconder_rocas`).
## FORMA (30/12/2026, Pablo: «un aspecto más natural pero estrechos», con un concepto): los tabiques son crestas afiladas, con picos y pliegues, anchas al pie y estrechas
## arriba; los muros gruesos, mesetas escalonadas con el borde biselado y musgo encima. Donde hay una puerta o un muro de ruinas (`rectos`), la cara sube recta.

const N: int = 6                          ## trozos por casilla
const FILAS: int = 4                      ## trozos de alto de cada cara
const ANILLO: int = 3                     ## casillas de muro con núcleo, contando desde el suelo
const CRESTA: Vector2 = Vector2(1.30, 2.50)      ## u: valles y picos de los tabiques (la jugadora mide 1)
const MESETA: Vector2 = Vector2(1.60, 2.30)      ## u: escalones de los muros gruesos
const SUBE: float = 1.25                   ## u que sube cada casilla hacia dentro, donde no tapa ninguna sala
const TALUD_TABIQUE: float = 0.46         ## u que se mete la cara de abajo arriba
const TALUD_MURO: float = 0.34
const FONDO: float = 0.10                 ## brillo de la roca maciza lejos de las galerías (0 = negro)
const METIDO: float = 0.03                ## u: lo mínimo que la cara queda dentro de su casilla (nunca invade el suelo)
const PLIEGUE: float = 0.30               ## u de fondo de los pliegues
const TROZO: int = 12                     ## casillas de lado de cada malla (para no dibujar la cueva entera)
const ROCAS: Array = ["lost_totemrock_a", "lost_stonearray_c"]      ## las piezas sueltas de las paredes
const CAPA_MUROS: int = 5                 ## la de piloto_cueva_v1.gd (luz de contorno)

var mapa: PackedStringArray
var rectos: Dictionary = {}               ## casilla # -> alto (u) hasta el que su cara va recta
var forrados: Dictionary = {}             ## casilla # -> true: lleva delante un muro de ruinas
var mallas: Dictionary = {}               ## trozo -> ArrayMesh
var _tri: Dictionary = {}                 ## trozo -> TriangleMesh
var _suelos: Dictionary = {}              ## casilla # con núcleo -> casillas de suelo cercanas
var _puntos: Dictionary = {}              ## esquina de la cuadrícula fina -> [cima, dirección hacia dentro, talud, borde, recto]
var _ruido := FastNoiseLite.new()
var _bloques := FastNoiseLite.new()
var _grietas := FastNoiseLite.new()


## `lineas`: las del mapa y su vestido (de ellas salen las puertas y los muros de ruinas).
func _init(p_mapa: PackedStringArray, lineas: PackedStringArray = []) -> void:
	mapa = p_mapa
	_ruido.seed = 2912
	_ruido.frequency = 1.0
	_ruido.fractal_type = FastNoiseLite.FRACTAL_NONE
	_bloques.seed = 3012
	_bloques.noise_type = FastNoiseLite.TYPE_CELLULAR
	_bloques.frequency = 0.36
	_bloques.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_grietas = _bloques.duplicate()
	_grietas.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for l in lineas:
		var t: PackedStringArray = l.trim_prefix(";").strip_edges().split(" ", false)
		if t.size() > 4 and t[0] == "pieza" and t[2] in ["puerta", "cerrojo", "muro"]:
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				_poner_recto(Vector2i(int(t[3]), int(t[4])) + d, 1.7)
		elif t.size() > 3 and t[0] == "atrezo" and (t[1].begins_with("ss_wall_") or t[1].begins_with("tc_muro_")):
			var c := Vector2i(int(t[2]), int(t[3]))
			var alto: float = 0.86 if "half" in t[1] or "bajo" in t[1] else 1.72
			for k in t:
				if k.begins_with("dy="):
					alto += float(k.trim_prefix("dy="))
			_poner_recto(c, alto)
			forrados[c] = true
		elif t.size() > 3 and t[0] == "atrezo" and t[1] == COLGANTES:
			var p: Array = pared_cerca(Vector3((int(t[2]) + 0.5) * Terreno3D.casilla, 0, (int(t[3]) + 0.5) * Terreno3D.casilla) + _desp(t))
			if not p.is_empty():
				_poner_recto(Vector2i(int(t[2]), int(t[3])) + p[0], 1.9)
	for y in mapa.size():
		for x in mapa[y].length():
			var c := Vector2i(x, y)
			if not solido(c):
				continue
			var cerca: Array = []
			for j in range(-ANILLO, ANILLO + 1):
				for i in range(-ANILLO, ANILLO + 1):
					if not solido(c + Vector2i(i, j)):
						cerca.append(c + Vector2i(i, j))
			if not cerca.is_empty():
				_suelos[c] = cerca


static func _desp(t: PackedStringArray) -> Vector3:
	var o := Vector3.ZERO
	for k in t:
		if k.begins_with("dx="): o.x = float(k.trim_prefix("dx="))
		elif k.begins_with("dz="): o.z = float(k.trim_prefix("dz="))
	return o


func _poner_recto(c: Vector2i, alto: float) -> void:
	if solido(c):
		rectos[c] = maxf(alto, rectos.get(c, 0.0))


func solido(c: Vector2i) -> bool:
	return c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= mapa[c.y].length() or mapa[c.y][c.x] == "#" or mapa[c.y][c.x] == " "


## Casillas de grueso de un muro interior (con suelo a los dos lados opuestos), hasta ESTRECHO; 0 si es más grueso. Esos muros van en cresta.
const ESTRECHO: int = 3
var _gruesos: Dictionary = {}

func grueso(c: Vector2i) -> int:
	if _gruesos.has(c):
		return _gruesos[c]
	var mejor: int = 0
	if solido(c):
		for eje in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: int = 1
			for signo in [1, -1]:
				var q: Vector2i = c + eje * signo
				while n <= ESTRECHO and solido(q):
					n += 1
					q += eje * signo
			if n <= ESTRECHO and (mejor == 0 or n < mejor):
				mejor = n
	_gruesos[c] = mejor
	return mejor


## Hay sala justo al norte: este muro queda entre ella y la cámara, así que no crece.
func _tapa(c: Vector2i) -> bool:
	for f: Vector2i in _suelos.get(c, []):
		if f.y < c.y and absi(f.x - c.x) <= 1:
			return true
	return false


## Lo que vale para toda la vertical de una esquina de la cuadrícula. Se calcula una vez y lo comparten las casillas vecinas: casan sin rendija.
func _base(i: int, j: int) -> Array:
	var clave := Vector2i(i, j)
	if _puntos.has(clave):
		return _puntos[clave]
	var S: float = Terreno3D.casilla
	var p := Vector2(i, j) * S / float(N)
	var tab: float = 0.0
	var medio: float = 0.0
	var solidas: int = 0
	var hacia := Vector2.ZERO
	var borde: bool = false
	var crece: bool = true
	var recto: float = 0.0
	var d: float = 2.9 * S
	var cerca := Vector2.ZERO
	for dy in [0, -1]:
		for dx in [0, -1]:
			var c := Vector2i(floori(float(i + dx) / N), floori(float(j + dy) / N))
			var q := Vector2(1 if dx == 0 else -1, 1 if dy == 0 else -1)
			if not solido(c):
				borde = true
				hacia -= q
				continue
			solidas += 1
			hacia += q
			var gr: int = grueso(c)
			tab += 1.0 if gr > 0 else 0.0
			medio = maxf(medio, gr * S * 0.5)
			crece = crece and not _tapa(c)
			recto = maxf(recto, rectos.get(c, 0.0))
			for f: Vector2i in _suelos.get(c, []):
				var o := Vector2(clampf(p.x, f.x * S, (f.x + 1) * S), clampf(p.y, f.y * S, (f.y + 1) * S))
				var lejos: float = p.distance_to(o)
				if lejos < d:
					d = lejos
					cerca = o
	var fino: float = tab / maxf(solidas, 1)
	var pico: float = lerpf(CRESTA.x, CRESTA.y, clampf(0.5 + 0.95 * _ruido.get_noise_2d(p.x * 0.55, p.y * 0.55), 0.0, 1.0))
	# Bloques grandes de tapa casi llana, cada uno a su altura, con la junta hundida.
	var bloque: float = clampf(0.5 + 0.5 * _bloques.get_noise_2dv(p), 0.0, 1.0)
	var junta: float = 1.0 - smoothstep(-1.0, -0.72, _grietas.get_noise_2dv(p))
	var meseta: float = lerpf(MESETA.x, MESETA.y, bloque) - 0.32 * junta + 0.06 * _ruido.get_noise_2d(p.x * 0.6, p.y * 0.6 + 90.0)
	if crece:
		meseta += SUBE * (smoothstep(0.75 * S, 1.05 * S, d) + smoothstep(1.7 * S, 2.0 * S, d))
	var hombro: float = lerpf(0.86, 0.50, fino)
	var sube: float = pow(clampf(d / lerpf(0.45, maxf(medio - 0.1, 0.5), fino), 0.0, 1.0), 0.75)
	var cima: float = lerpf(meseta, pico + 0.12 * (medio / S - 0.5), fino) * lerpf(hombro, 1.0, sube)
	if recto > 0.0:
		cima = maxf(cima, recto + 0.08 + 0.12 * _ruido.get_noise_2d(p.x * 2.0, p.y * 2.0))
	var dentro: Vector2 = Vector2(signf(hacia.x), signf(hacia.y)) if borde else (p - cerca) / maxf(d, 0.001)
	# Bajo tierra: lejos de la galería la roca se pierde en lo oscuro, como un corte del terreno. Las crestas estrechas se ven enteras.
	var luz: float = lerpf(1.0, FONDO, smoothstep(0.45 * S, 1.45 * S, d) * (1.0 - fino)) * (1.0 - 0.35 * junta * (1.0 - fino))
	var musgo: float = smoothstep(0.45, 0.65, _ruido.get_noise_2d(p.x * 0.7 + 7.0, p.y * 0.7)) * sube * 0.45
	_puntos[clave] = [cima, dentro, lerpf(TALUD_MURO, TALUD_TABIQUE, fino), clampf(1.0 - d / (S * 0.5), 0.0, 1.0), recto > 0.0, luz, musgo]
	return _puntos[clave]


## Punto de la roca sobre la esquina (i, j), a la fracción `t` del alto de la cara.
func _punto(i: int, j: int, t: float) -> Vector3:
	var b: Array = _base(i, j)
	var x: float = i * Terreno3D.casilla / N
	var z: float = j * Terreno3D.casilla / N
	var y: float = float(b[0]) * t
	# Pliegues casi verticales, inclinados, como estratos levantados; se ensanchan hacia abajo.
	var pliegue: float = absf(_ruido.get_noise_2d((x + z) * 0.5 + y * 0.28, (x - z) * 0.5)) * 1.7
	var entra: float = METIDO + PLIEGUE * clampf(pliegue, 0.0, 1.0) * lerpf(0.5, 1.0, t) + float(b[2]) * pow(t, 1.3)
	if b[4]:
		entra = METIDO + 0.10 * clampf(pliegue, 0.0, 1.0)
	var v: Vector2 = (b[1] as Vector2) * entra * float(b[3])
	return Vector3(x + v.x, Terreno3D.alto_suelo - 0.05 + y, z + v.y)


func _color(i: int, j: int, t: float) -> Color:
	var b: Array = _base(i, j)
	var k: float = lerpf(0.30, 1.0, pow(t, 1.2)) * float(b[5])          # el pie, en sombra y húmedo
	return Color(k, k, k).lerp(Color(0.42, 0.52, 0.24) * float(b[5]), float(b[6]) if t >= 1.0 else 0.0)


## Una malla por trozo, con las normales suavizadas entre todas (sin costura de trozo a trozo) y tangentes, para el relieve de la textura.
func hacer_mallas() -> void:
	var trozos: Dictionary = {}               # trozo -> [vértices, uv, colores, ejes con signo]
	var normales: Dictionary = {}             # punto -> suma de las normales de sus caras
	for c: Vector2i in _suelos:
		var k: Vector2i = c / TROZO
		if not trozos.has(k):
			trozos[k] = [PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		var tr: Array = trozos[k]
		var i0: int = c.x * N
		var j0: int = c.y * N
		for j in N:
			for i in N:
				_cuadro(tr, normales, i0 + i, j0 + j, i0 + i + 1, j0 + j + 1, 1.0, 1.0, 1)
		for lado in [[Vector2i.DOWN, 0, N, 1, 0, 0], [Vector2i.UP, N, 0, -1, 0, 10], [Vector2i.RIGHT, N, N, 0, -1, 2], [Vector2i.LEFT, 0, 0, 0, 1, 12]]:
			if _suelos.has(c + lado[0]):             # también se cierra por detrás, donde acaba el macizo
				continue
			for m in N:
				var a := Vector2i(i0 + lado[1] + lado[3] * m, j0 + lado[2] + lado[4] * m)
				for f in FILAS:
					_cuadro(tr, normales, a.x, a.y, a.x + lado[3], a.y + lado[4], float(f + 1) / FILAS, float(f) / FILAS, lado[5])
	for k in trozos:
		var tr: Array = trozos[k]
		var vs: PackedVector3Array = tr[0]
		var ns := PackedVector3Array()
		var ts := PackedFloat32Array()
		var ix := PackedInt32Array()
		ns.resize(vs.size())
		ts.resize(vs.size() * 4)
		for q in vs.size() / 4:
			var eje: int = tr[3][q]
			for v in 4:
				var n: int = q * 4 + v
				ns[n] = (normales[vs[n]] as Vector3).normalized()
				ts[n * 4] = 0.0 if eje % 10 == 2 else 1.0
				ts[n * 4 + 2] = 1.0 if eje % 10 == 2 else 0.0
				ts[n * 4 + 3] = -1.0 if eje == 10 or eje == 2 else 1.0
			for v in [0, 1, 2, 0, 2, 3]:
				ix.append(q * 4 + v)
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TANGENT] = ts
		arr[Mesh.ARRAY_TEX_UV] = tr[1]
		arr[Mesh.ARRAY_COLOR] = tr[2]
		arr[Mesh.ARRAY_INDEX] = ix
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mallas[k] = malla


## Un cuadro de roca. `eje`: hacia dónde mira (1 arriba; 0 sur, 10 norte; 2 este, 12 oeste), para proyectar la textura sin estirarla.
func _cuadro(tr: Array, normales: Dictionary, ia: int, ja: int, ib: int, jb: int, ta: float, tb: float, eje: int) -> void:
	var ps: Array
	var cs: Array
	if eje == 1:
		ps = [_punto(ia, ja, 1.0), _punto(ib, ja, 1.0), _punto(ib, jb, 1.0), _punto(ia, jb, 1.0)]
		cs = [_color(ia, ja, 1.0), _color(ib, ja, 1.0), _color(ib, jb, 1.0), _color(ia, jb, 1.0)]
	else:
		ps = [_punto(ia, ja, ta), _punto(ib, jb, ta), _punto(ib, jb, tb), _punto(ia, ja, tb)]
		cs = [_color(ia, ja, ta), _color(ib, jb, ta), _color(ib, jb, tb), _color(ia, ja, tb)]
	var n: Vector3 = ((ps[3] as Vector3) - ps[1]).cross((ps[0] as Vector3) - ps[2]).normalized()
	for v in 4:
		var p: Vector3 = ps[v]
		tr[0].append(p)
		tr[1].append((Vector2(p.x, p.z) if eje == 1 else Vector2(p.x if eje % 10 == 0 else p.z, -p.y)) / LOSA)
		tr[2].append(cs[v])
		normales[p] = (normales.get(p, Vector3.ZERO) as Vector3) + n
	tr[3].append(eje)


## Rayo contra la roca: el punto donde toca, o null.
func rayo(desde: Vector3, dir: Vector3, c: Vector2i) -> Variant:
	var k: Vector2i = c / TROZO
	if not mallas.has(k):
		return null
	if not _tri.has(k):
		_tri[k] = (mallas[k] as ArrayMesh).generate_triangle_mesh()
	var r: Dictionary = (_tri[k] as TriangleMesh).intersect_ray(desde, dir)
	return null if r.is_empty() else r["position"]


## 30/12/2026 (Pablo: «mete la textura de roca del pack; tiene que dar aspecto de túnel subterráneo»): la losa del pack con su relieve, la misma del suelo de la cueva, más
## oscura y con el tostado de las láminas, en el material común del juego (el que se abre alrededor de la jugadora). Sin el pack en la máquina, vetas hechas aquí.
const ROCA: String = "res://arte/lostcave/texturas/suelo_lc_roca.png"
const ROCA_N: String = "res://arte/lostcave/texturas/suelo_lc_roca_n.png"
const LOSA: float = 3.4                   ## u que ocupa la textura
const TONO: Color = Color(0.45, 0.40, 0.34)     ## color medio de la pared: tostado, como las láminas 31, 37 y 38 de Terra-Fina.pdf (la textura se lleva a él)
const TINTE = preload("res://presentacion/tinte_piedra_3d.gd")

func material() -> Material:
	var m := StandardMaterial3D.new()
	m.roughness = 0.88                    # algo húmeda
	m.metallic_specular = 0.35
	m.vertex_color_use_as_albedo = true
	if ResourceLoader.exists(ROCA):
		m.albedo_texture = load(ROCA) as Texture2D
		if ResourceLoader.exists(ROCA_N):
			m.normal_enabled = true
			m.normal_texture = load(ROCA_N) as Texture2D
		print("Cueva concepto: muros con la roca del pack%s" % (" y su relieve" if m.normal_enabled else ", sin relieve"))
	else:
		push_warning("cueva_muros_macizos: falta %s (¿pack Lost Cave sin generar?); se usan vetas hechas por código" % ROCA)
		m.albedo_texture = _vetas()
	var media: Color = TINTE.media(m.albedo_texture)
	m.albedo_color = Color(clampf(TONO.r / maxf(media.r, 0.05), 0.3, 2.5), clampf(TONO.g / maxf(media.g, 0.05), 0.3, 2.5), clampf(TONO.b / maxf(media.b, 0.05), 0.3, 2.5))
	var r: Material = Ocluso3D.convertir(m)
	r.set_meta(TINTE.META, true)          # ya lleva su tono: que el tinte de la cueva no lo cambie otra vez
	return r


func _vetas() -> Texture2D:
	var img := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var v := FastNoiseLite.new()
	v.seed = 7
	v.frequency = 0.012
	var vetas: Image = v.get_seamless_image(256, 256)
	for y in 256:
		for x in 256:
			var k: float = 0.55 + 0.30 * (vetas.get_pixel(x, y).r - 0.5)
			img.set_pixel(x, y, Color(k, k, k))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func nucleo() -> Node3D:
	hacer_mallas()
	var raiz := Node3D.new()
	raiz.name = "NucleoMuros"
	_mat = material()
	for k in mallas:
		_pieza_roca(raiz, mallas[k])
	return raiz


var _mat: Material = null

func _pieza_roca(padre: Node3D, malla: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.set_surface_override_material(0, _mat)
	mi.set_layer_mask_value(CAPA_MUROS, true)
	padre.add_child(mi)
	return mi


## Las rocas sueltas de las paredes dejan de verse (su cuerpo sigue: para los hechizos y el hueco de la cámara).
func esconder_rocas(raiz: Node) -> int:
	var n: int = 0
	for nd in raiz.find_children("*", "Node3D", true, false):
		if String(nd.scene_file_path).get_file().get_basename() in ROCAS and solido(Terreno3D.celda_de((nd as Node3D).global_position)):
			for m in nd.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).visible = false
			n += 1
	return n


## RAÍCES COLGANTES (30/12/2026, Pablo: «mejoraría el punto donde están enganchadas; el techo no se ve»). La pieza está hecha para un techo y enseña el corte de arriba. La
## cámara mira desde arriba: un techo taparía la sala. Salen de una visera de roca de la pared que les esconde el corte; las puntas llegan al suelo.
const COLGANTES: String = "raices_colgantes"
const VISERA: Vector3 = Vector3(1.40, 0.36, 0.78)      ## u: medio largo, medio alto y medio fondo

func colgar_raices(nd: Node3D, d: Vector2i, padre: Node) -> void:
	var S: float = Terreno3D.casilla
	var c: Vector2i = Terreno3D.celda_de(nd.global_position)
	var cara := Vector3((c.x + 0.5 + d.x * 0.5) * S, Terreno3D.y_pies(c), (c.y + 0.5 + d.y * 0.5) * S)
	var dentro := Vector3(-d.x, 0, -d.y)
	nd.global_transform = Transform3D(Basis(Vector3.UP, atan2(dentro.x, dentro.z)).scaled(nd.global_transform.basis.get_scale()), cara + dentro * 0.35)
	var alto: float = caja_de(nd).end.y
	var esfera := SphereMesh.new()
	esfera.radial_segments = 14
	esfera.rings = 7
	var base: Array = esfera.get_mesh_arrays()
	var vs: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var giro := Basis(Vector3.UP, atan2(dentro.x, dentro.z))
	for i: int in base[Mesh.ARRAY_INDEX]:
		var u: Vector3 = vs[i] * 2.0
		# cuadrada en planta, plana por arriba y mordida por el ruido
		var q := Vector3(signf(u.x) * pow(absf(u.x), 0.7), signf(u.y) * pow(absf(u.y), 0.8), signf(u.z) * pow(absf(u.z), 0.7)) * VISERA
		q *= 1.0 + 0.22 * _ruido.get_noise_3d(q.x * 1.3 + c.x, q.y * 1.3, q.z * 1.3 + c.y)
		var k: float = lerpf(0.4, 0.92, smoothstep(-0.6, 0.8, u.y))
		st.set_color(Color(k, k, k).lerp(Color(0.46, 0.56, 0.22), 0.6 * smoothstep(0.5, 0.95, u.y)))
		st.set_uv(Vector2(q.x + q.y, q.z + q.y) / LOSA)
		st.add_vertex(giro * q)
	st.generate_normals()
	st.generate_tangents()
	var mi: MeshInstance3D = _pieza_roca(padre, st.commit())
	mi.name = "Visera_%d_%d" % [c.x, c.y]
	mi.global_position = Vector3(cara.x, alto + VISERA.y * 0.2, cara.z) + dentro * 0.15


# ---------------------------------------------------------------------------------------------------------------------
#  Anclaje
# ---------------------------------------------------------------------------------------------------------------------

const HOLGURA: float = 0.04               ## u por encima del suelo que aún cuenta como apoyado
const CUELGAN: Array = ["colgante", "hangingivy"]      ## van en la pared, no en el suelo
const AL_PIE: float = 0.22                ## u: lo que se separa de la pared el centro de una pieza que se metía en ella

## Caja (en el mundo) de lo que se ve de un nodo; sin tamaño si no se ve nada.
static func caja_de(nd: Node3D) -> AABB:
	var caja := AABB()
	for m in nd.find_children("*", "MeshInstance3D", true, false) + ([nd] if nd is MeshInstance3D else []):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		caja = a if caja.size == Vector3.ZERO else caja.merge(a)
	return caja


## Hacia la pared más cercana de la casilla: [dirección, distancia del punto a esa cara], o [] si no toca ninguna.
func pared_cerca(p: Vector3) -> Array:
	var c: Vector2i = Terreno3D.celda_de(p)
	var medio: float = Terreno3D.casilla * 0.5
	var q := Vector2(p.x - (c.x + 0.5) * Terreno3D.casilla, p.z - (c.y + 0.5) * Terreno3D.casilla)
	var mejor: Array = []
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		if solido(c + d):
			var lejos: float = medio - q.dot(Vector2(d))
			if mejor.is_empty() or lejos < mejor[1] - 0.01:
				mejor = [d, lejos]
	return mejor


## Pega `nd` a la pared `d`: su parte de atrás entra 3 cm en la roca (o en el muro de ruinas que la forra).
func pegar(nd: Node3D, d: Vector2i) -> void:
	var caja: AABB = caja_de(nd)
	var S: float = Terreno3D.casilla
	var c: Vector2i = Terreno3D.celda_de(nd.global_position)
	var borde: Vector2 = (Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5) * S
	var cara: Vector2 = borde + Vector2(d) * (METIDO + 0.05)
	if forrados.has(c + d):
		cara = borde - Vector2(d) * 0.02
	else:
		var desde := Vector3(nd.global_position.x if d.x == 0 else (c.x + 0.5) * S, minf(caja.get_center().y, Terreno3D.alto_suelo + 1.3), nd.global_position.z if d.y == 0 else (c.y + 0.5) * S)
		var toca: Variant = rayo(desde, Vector3(d.x, 0, d.y), c + d)
		if toca != null and (toca as Vector3).distance_to(desde) < S:
			cara = Vector2(toca.x, toca.z)
	cara += Vector2(d) * 0.03
	if d.x != 0:
		nd.global_position.x += cara.x - (caja.end.x if d.x > 0 else caja.position.x)
	else:
		nd.global_position.z += cara.y - (caja.end.z if d.y > 0 else caja.position.z)


## Repasa el atrezo del vestido ([nodo, id, casilla]) y las antorchas. Devuelve lo que ha hecho, una línea por pieza.
func anclar(escena: Node, atrezo: Array) -> PackedStringArray:
	var hecho: PackedStringArray = []
	for nd in escena.find_children("*", "Flotador3D", true, false):       # troncos y caja de la cueva de prueba, en casillas de OTRO mapa: aquí caían en medio de un pasillo
		var c: Vector2i = Terreno3D.celda_de((nd as Node3D).global_position)
		if solido(c) or mapa[c.y][c.x] != "~":
			hecho.append("quitado flotador en %s" % c)
			nd.queue_free()
	for a in atrezo:
		if not is_instance_valid(a[0]):
			continue
		var nd: Node3D = a[0] as Node3D
		var id: String = String(a[1])
		var caja: AABB = caja_de(nd)
		var con_altura: bool = absf(nd.global_position.y - Terreno3D.y_pies(a[2])) > 0.01       # `dy=` en el mapa: apilada o puesta ahí a propósito
		if caja.size == Vector3.ZERO or con_altura or solido(a[2]) or id.begins_with("arco_") or id.begins_with("tc_"):              # calcas (sin malla), arcos, el kit del túnel (tc_*, ya en su sitio) y lo que el mapa pone EN la pared
			continue
		if solido(Terreno3D.celda_de(nd.global_position)):                    # se metía en el muro, que ahora es macizo: al pie, por el lado de su casilla
			var suya: Vector2i = a[2]
			var lim: float = Terreno3D.casilla * 0.5 - AL_PIE
			var centro := Vector2((suya.x + 0.5) * Terreno3D.casilla, (suya.y + 0.5) * Terreno3D.casilla)
			nd.global_position.x = clampf(nd.global_position.x, centro.x - lim, centro.x + lim)
			nd.global_position.z = clampf(nd.global_position.z, centro.y - lim, centro.y + lim)
			hecho.append("%s fuera del muro en %s" % [id, suya])
			caja = caja_de(nd)
		if CUELGAN.any(func(k: String) -> bool: return id.contains(k)):
			var p: Array = pared_cerca(nd.global_position)
			if p.is_empty():
				hecho.append("quitado %s en %s: colgaba sin pared" % [id, a[2]])
				nd.queue_free()
			elif id == COLGANTES:
				colgar_raices(nd, p[0], escena)
				hecho.append("%s en %s, de una visera de roca" % [id, a[2]])
			else:
				pegar(nd, p[0])
				hecho.append("%s en %s, a su pared" % [id, a[2]])
			continue
		var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(nd.global_position))
		if caja.position.y > suelo + HOLGURA:
			nd.global_position.y -= caja.position.y - suelo
			hecho.append("%s en %s, bajado %.2f" % [id, a[2], caja.position.y - suelo])
	for nd in escena.find_children("Antorcha_*", "Node3D", true, false):
		var an: Node3D = nd as Node3D
		var c2: Vector2i = Terreno3D.celda_de(an.global_position)
		var off := Vector2(an.global_position.x / Terreno3D.casilla - c2.x - 0.5, an.global_position.z / Terreno3D.casilla - c2.y - 0.5)
		if off.length() < 0.25:
			continue                                                               # de pie, en el centro de su casilla
		var d: Vector2i = Vector2i(int(signf(off.x)), 0) if absf(off.x) > absf(off.y) else Vector2i(0, int(signf(off.y)))
		if solido(c2 + d):
			pegar(an, d)
			hecho.append("antorcha de %s, a su pared" % c2)
		else:
			hecho.append("OJO antorcha de %s sin pared detrás" % c2)
	return hecho
