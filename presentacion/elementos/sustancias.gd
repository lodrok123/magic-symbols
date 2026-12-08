class_name Sustancias
extends RefCounted
## Fábrica de materiales y mallas de «sustancia» (8/12/2026, decisión de Pablo): un único shader (`sustancia.gdshader`) con los valores de cada materia.
## Hoy solo la RESINA; baba, aceite, barro y escombro seguirán el mismo patrón: una función estática que llama a `_material` con sus colores.
## Las mallas son de revolución generadas en código (una sola pieza, sin juntas): `malla_colgante` (unión al eje + cuello + gota) y `malla_gota` (lágrima).
const SHADER = preload("res://presentacion/elementos/sustancia.gdshader")

static var _cache: Dictionary = {}


## Material de la resina: miel/ámbar dorado con burbujas interiores y reflejos crema. `fundido` (0..1) se anima con `poner_fundido`.
static func resina() -> ShaderMaterial:
	return _material({
		"color_base": Color(0.851, 0.467, 0.169),     # #D9772B, el de objetos.tsv (zonas gruesas)
		"color_miel": Color(0.97, 0.54, 0.08),
		"color_borde": Color(1.0, 0.70, 0.26),
		"color_burbuja": Color(1.0, 0.84, 0.52),
		"color_crema": Color(1.0, 0.93, 0.74),
		"color_emision": Color(1.0, 0.45, 0.08),
	})


## Sube o baja el fundido (0 sólida, 1 fundida) de un material de sustancia.
static func poner_fundido(m: Material, k: float) -> void:
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("fundido", clampf(k, 0.0, 1.0))


static func _material(valores: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for nombre in valores:
		m.set_shader_parameter(nombre, valores[nombre])
	return m


## Masa colgante de una sola pieza: casquete redondeado alrededor del eje (y = 0, radio `r_tope`), cuello estrecho (`r_cuello`) y una gota pesada
## (`r_gota`) en el extremo, a `alto` bajo el eje. COLOR de cada vértice para el shader: r = peso del cuello, g = peso de la gota, b = 0 arriba..1 punta,
## a = peso de la unión de arriba. El centro de la gota está en y = -alto + r_gota (`y_gota`).
static func malla_colgante(alto: float, r_tope: float, r_cuello: float, r_gota: float) -> ArrayMesh:
	var clave: String = "col_%.3f_%.3f_%.3f_%.3f" % [alto, r_tope, r_cuello, r_gota]
	if _cache.has(clave):
		return _cache[clave]
	var y_gc: float = -alto + r_gota     # centro de la gota
	var h_tope: float = r_tope * 0.9
	var ys: Array = []
	var rs: Array = []
	var cs: Array = []
	# casquete de arriba (elipsoide)
	for i in 9:
		var a: float = (PI * 0.5) * float(i) / 8.0
		ys.append(h_tope * cos(a))
		rs.append(r_tope * sin(a))
		cs.append(Color(0.0, 0.0, 0.0, 1.0))
	# tramo central: de la unión al cuello y a la gota
	var n_med: int = 34
	for i in range(1, n_med):
		var t: float = float(i) / float(n_med)
		var y: float = y_gc * t
		var r: float = r_cuello + (r_tope - r_cuello) * (1.0 - smoothstep(0.0, 0.5, t)) + (r_gota - r_cuello) * smoothstep(0.72, 1.0, t)
		var wb: float = smoothstep(0.65, 0.95, t)
		var wn: float = smoothstep(0.0, 0.25, t) * (1.0 - wb)
		var wt: float = 1.0 - smoothstep(0.0, 0.4, t)
		ys.append(y)
		rs.append(r)
		cs.append(Color(wn, wb, clampf(-y / alto, 0.0, 1.0), wt))
	# casquete de abajo (la gota)
	for i in 11:
		var a: float = (PI * 0.5) * float(i) / 10.0
		var y: float = y_gc - r_gota * sin(a)
		ys.append(y)
		rs.append(r_gota * cos(a))
		cs.append(Color(0.0, 1.0, clampf(-y / alto, 0.0, 1.0), 0.0))
	var malla := _revolucion(ys, rs, cs, 20)
	malla.custom_aabb = AABB(Vector3(-r_tope * 2.5, -alto - r_gota, -r_tope * 2.5), Vector3(r_tope * 5.0, alto + r_tope * 2.0 + r_gota, r_tope * 5.0))
	_cache[clave] = malla
	return malla


## Lágrima con la punta hacia arriba (y = +) y el centro de la parte redonda en el origen; `radio` = el de la parte redonda, `punta` = lo que sube la punta.
static func malla_gota(radio: float, punta: float) -> ArrayMesh:
	var clave: String = "gota_%.3f_%.3f" % [radio, punta]
	if _cache.has(clave):
		return _cache[clave]
	var ys: Array = []
	var rs: Array = []
	var cs: Array = []
	for i in 13:    # de la punta al ecuador
		var s: float = 1.0 - float(i) / 12.0
		ys.append(punta * s)
		rs.append(radio * pow(maxf(1.0 - s * s, 0.0), 0.9))
		cs.append(Color(0, 0, 0, 0))
	for i in range(1, 11):    # del ecuador al polo de abajo
		var a: float = (PI * 0.5) * float(i) / 10.0
		ys.append(-radio * sin(a))
		rs.append(radio * cos(a))
		cs.append(Color(0, 0, 0, 0))
	var malla := _revolucion(ys, rs, cs, 16)
	_cache[clave] = malla
	return malla


## Malla de revolución sobre Y: un anillo por cada (y, r) de arriba abajo, `lados` vértices por anillo, normales del perfil (suaves, sin costura).
static func _revolucion(ys: Array, rs: Array, cs: Array, lados: int) -> ArrayMesh:
	var n: int = ys.size()
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var co := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var i0: int = maxi(i - 1, 0)
		var i1: int = mini(i + 1, n - 1)
		var dr: float = float(rs[i1]) - float(rs[i0])
		var dy: float = float(ys[i1]) - float(ys[i0])
		var l: float = maxf(sqrt(dr * dr + dy * dy), 0.00001)
		var nr: float = -dy / l     # normal en el plano (r, y): (-t.y, t.x) con el perfil bajando
		var ny: float = dr / l
		for j in lados + 1:
			var ang: float = TAU * float(j) / float(lados)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			v.append(Vector3(float(rs[i]) * ca, float(ys[i]), float(rs[i]) * sa))
			nm.append(Vector3(nr * ca, ny, nr * sa).normalized())
			co.append(cs[i])
	for i in n - 1:
		for j in lados:
			var a: int = i * (lados + 1) + j
			var b: int = a + lados + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])    # sentido horario visto desde fuera (cara frontal de Godot)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	arrays[Mesh.ARRAY_COLOR] = co
	arrays[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla
