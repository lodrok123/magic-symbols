class_name GrimorioArticulado3D
extends LibroCeremonia3D
## 9/12/2026: el grimorio del juego (`arte/equipo/grimorio_N.glb`, el mismo del cinto) hecho libro que se abre.
##
## Misma interfaz que LibroCeremonia3D (`izquierda`/`derecha` giran en z, `pagina`, `poner_apertura`, `inscribir`...): abierto mide
## ANCHO_ABIERTO de canto a canto, las páginas miran a +Y y el lomo va a lo largo de Z.
##
## Cómo: la malla NO se deforma. Se recorta por el plano del medio del bloque de páginas (z = 0 del modelo): cada mitad se queda su tapa y
## medio bloque, y gira alrededor del lomo. El corte se tapa con una página plana; la sombra del lomo la pinta su shader.
## El modelo tiene el lomo en −X, el canto de las páginas en +X, la tapa delantera en +Z y el alto en Y.
## Lo recortado se guarda en una caché estática: se hace una vez por grimorio (unos 15 000 triángulos).

const CARPETA := "res://arte/equipo/"
const ANCHO_ABIERTO := 0.96                ## igual que LibroCeremonia3D, para poder cambiar uno por otro
const FILA := 0.002                        ## alto de cada fila de la página (unidades del modelo, que mide 0,34 de alto)
const MARGEN := Vector2(0.014, 0.018)      ## cuánto entra la página respecto al borde de las tapas: x en el canto, y arriba y abajo (unidades del modelo)
const SOBRE_CORTE := 0.0015                ## la página va esta pizca por encima del corte: si no, lo que acaba justo en z = 0 parpadea con ella
                                           ## (9/12: hundirla hacia el lomo dejaba asomar la pluma y el lomo partidos)
static var _cache: Dictionary = {}

var nivel_libro: int = 0
var escala_modelo: float = 1.0             ## escala del modelo dentro del libro (el libro sin escalar mide ANCHO_ABIERTO abierto)
var largo_lomo: float = 0.74               ## largo del lomo en unidades del libro
var _bisagra := Vector3.ZERO               ## punto del modelo que cae en el origen del libro (en el lomo, a media altura de la página)


func preparar(nivel: int = 1) -> void:
	nivel_libro = clampi(nivel, 1, 3)
	var d: Dictionary = partir(nivel_libro)
	if d.is_empty():
		push_warning("GrimorioArticulado3D: no se pudo cargar grimorio_%d.glb; uso el libro de cajas" % nivel_libro)
		super.preparar(nivel)
		return
	var k: float = d["k"]
	escala_modelo = k
	_bisagra = d["bisagra"]
	largo_lomo = float(d["alto"]) * k
	izquierda = Node3D.new()
	izquierda.name = "Izquierda"
	derecha = Node3D.new()
	derecha.name = "Derecha"
	add_child(izquierda)
	add_child(derecha)
	for par: Array in [[derecha, "der", base_mitad(true)], [izquierda, "izq", base_mitad(false)]]:
		var pivote: Node3D = par[0]
		var m: Basis = par[2]
		var t := Transform3D(m.scaled(Vector3.ONE * k), -(m * _bisagra) * k)
		for parte: String in ["tapa", "pagina"]:
			var mi := MeshInstance3D.new()
			mi.name = parte.capitalize()
			mi.mesh = d[parte + "_" + par[1]]
			mi.transform = t
			pivote.add_child(mi)
	pagina = Marker3D.new()
	pagina.name = "DestinoRuna"
	derecha.add_child(pagina)
	var centro: Vector3 = d["centro_pagina"]
	pagina.position = base_mitad(true) * (centro - _bisagra) * k + Vector3(0, 0.006, 0)
	poner_apertura(0.0)


## Giro del modelo a cada mitad abierta. Derecha = la mitad de la tapa delantera (z > 0): su canto (+X) va a +X y sus páginas (−Z) miran a +Y.
## Izquierda = la de la tapa de atrás: su canto va a −X y sus páginas (+Z) miran a +Y. En las dos el alto del modelo (Y) va al lomo (+Z).
static func base_mitad(derecha_: bool) -> Basis:
	if derecha_:
		return Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	return Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))


## La transformación que hay que dar al libro para que, CERRADO, quede justo donde está un grimorio_N.glb con transformación global `t_modelo`
## (el del cinto). Así se puede cambiar uno por otro sin que se note.
func desde_modelo(t_modelo: Transform3D) -> Transform3D:
	# Cerrado del todo (90°), la mitad derecha lleva el modelo con Rz(90°) · base_mitad(true): X → +Y, Y → +Z, Z → +X.
	var q := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
	var en_libro := Transform3D(q.scaled(Vector3.ONE * escala_modelo), -(q * _bisagra) * escala_modelo)
	return t_modelo * en_libro.affine_inverse()


## Corta el grimorio `nivel` en dos mitades con su página. Devuelve {} si no existe el modelo.
static func partir(nivel: int) -> Dictionary:
	if _cache.has(nivel):
		return _cache[nivel]
	var ruta: String = CARPETA + "grimorio_%d.glb" % nivel
	if not ResourceLoader.exists(ruta):
		return {}
	var raiz: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
	if nivel == 1:
		preload("res://presentacion/equipo_pintado_3d.gd").aplicar(raiz,false)
	var mallas: Array = raiz.find_children("*", "MeshInstance3D", true, false)
	if mallas.is_empty():
		raiz.free()
		return {}
	var mi: MeshInstance3D = mallas[0]
	var xf := Transform3D()
	var n: Node = mi
	while n != raiz and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var malla: Mesh = mi.mesh
	var arr: Array = malla.surface_get_arrays(0)
	var mat: Material = mi.get_surface_override_material(0) if mi.get_surface_override_material(0) != null else malla.surface_get_material(0)
	raiz.free()

	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var bn: Basis = xf.basis.inverse().transposed()
	var caja := AABB()
	for i in v.size():
		v[i] = xf * v[i]
		caja = AABB(v[i], Vector3.ZERO) if i == 0 else caja.expand(v[i])
	if not nor.is_empty():
		for i in nor.size():
			nor[i] = (bn * nor[i]).normalized()

	var d: Dictionary = {}
	# La cinta botánica sale de la contratapa y se curva cruzando z=0
	# fuera del bloque de hojas. Separar las tapas sin partir la cinta.
	var corte := PackedFloat32Array()
	corte.resize(v.size())
	for i in v.size():
		var desvio := 0.044*smoothstep(0.134,0.158,-v[i].y) if nivel==1 else 0.0
		corte[i] = v[i].z-desvio
	d["tapa_der"] = _recortar(v, nor, uv, idx, 1.0, mat, corte)
	d["tapa_izq"] = _recortar(v, nor, uv, idx, -1.0, mat, corte)
	# La página: un rectángulo del lomo al borde de las tapas. Por dentro cada grimorio está hecho distinto (en el 1 el canto de las hojas
	# no llega al plano del medio, en el 2 la correa cruza por dentro, en el 3 las hojas son láminas sueltas), así que no se saca del corte
	# (probado el 9/12) sino de las tapas: los vértices que miran a ±Z, con percentiles para no contar plumas ni hojas.
	# La bisagra va donde empiezan las tapas (el lado de dentro del lomo): así el lomo queda debajo de las páginas al abrir, como en un libro
	# de verdad. Con la bisagra en el borde de fuera (o en el primer cruce del corte, que en el 3 es la pluma) se abría con un hueco.
	var tx: Array = []
	var ty: Array = []
	for i in v.size():
		if not nor.is_empty() and absf(nor[i].z) > 0.8 and absf(v[i].z) > 0.03:
			tx.append(v[i].x)
			ty.append(v[i].y)
	if tx.size() < 50:
		return {}
	tx.sort()
	ty.sort()
	var x_lomo: float = float(tx[int(tx.size() * 0.03)])
	var x_canto: float = float(tx[int(tx.size() * 0.97)]) - MARGEN.x
	var y_min: float = float(ty[int(ty.size() * 0.03)]) + MARGEN.y
	var y_max: float = float(ty[int(ty.size() * 0.97)]) - MARGEN.y
	var tramos: Array = []
	var yf: float = y_min + FILA * 0.5
	while yf < y_max:
		tramos.append([yf, x_lomo, x_canto])
		yf += FILA
	var mat_pag := _material_pagina(nivel == 1)
	d["pagina_der"] = _hoja(tramos, x_lomo, x_canto, y_min, y_max, 1.0, mat_pag)
	d["pagina_izq"] = _hoja(tramos, x_lomo, x_canto, y_min, y_max, -1.0, mat_pag)
	d["bisagra"] = Vector3(x_lomo, (y_min + y_max) * 0.5, 0.0)
	d["centro_pagina"] = Vector3((x_lomo + x_canto) * 0.5, (y_min + y_max) * 0.5, 0.0)
	d["alto"] = caja.size.y
	d["k"] = ANCHO_ABIERTO / (2.0 * (caja.end.x - x_lomo))
	_cache[nivel] = d
	return d


## Se queda con la parte de cada triángulo que está del lado `lado` del corte entre tapas, cortando los que lo cruzan.
static func _recortar(v: PackedVector3Array, nor: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, lado: float, mat: Material, corte: PackedFloat32Array) -> ArrayMesh:
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var con_n: bool = not nor.is_empty()
	var con_uv: bool = not uv.is_empty()
	var pv: Array = []
	var pn: Array = []
	var pu: Array = []
	for t in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		var da: float = lado * corte[a]
		var db: float = lado * corte[b]
		var dc: float = lado * corte[c]
		if da >= 0.0 and db >= 0.0 and dc >= 0.0:
			for i: int in [a, b, c]:
				ov.append(v[i])
				if con_n:
					on.append(nor[i])
				if con_uv:
					ou.append(uv[i])
			continue
		if da < 0.0 and db < 0.0 and dc < 0.0:
			continue
		pv.clear()
		pn.clear()
		pu.clear()
		var tri: Array = [a, b, c]
		var dist: Array = [da, db, dc]
		for j in 3:
			var i0: int = tri[j]
			var i1: int = tri[(j + 1) % 3]
			var d0: float = dist[j]
			var d1: float = dist[(j + 1) % 3]
			if d0 >= 0.0:
				pv.append(v[i0])
				pn.append(nor[i0] if con_n else Vector3.ZERO)
				pu.append(uv[i0] if con_uv else Vector2.ZERO)
			if (d0 >= 0.0) != (d1 >= 0.0):
				var f: float = d0 / (d0 - d1)
				var p: Vector3 = v[i0].lerp(v[i1], f)
				pv.append(p)
				pn.append(nor[i0].lerp(nor[i1], f).normalized() if con_n else Vector3.ZERO)
				pu.append(uv[i0].lerp(uv[i1], f) if con_uv else Vector2.ZERO)
		for j in range(1, pv.size() - 1):
			for q: int in [0, j, j + 1]:
				ov.append(pv[q])
				if con_n:
					on.append(pn[q])
				if con_uv:
					ou.append(pu[q])
	var s: Array = []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = ov
	if con_n:
		s[Mesh.ARRAY_NORMAL] = on
	if con_uv:
		s[Mesh.ARRAY_TEX_UV] = ou
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	am.surface_set_material(0, mat)
	return am


## La página que tapa el corte: un plano en z = 0, SOBRE_CORTE hacia la otra mitad.
## UV: x = 0 en el lomo y 1 en el canto; y = 0 abajo y 1 arriba.
## `tramos` = filas [y, xa, xb] de la página; `x_lomo`..`x_canto` y `y0`..`y1` dan las UV.
static func _hoja(tramos: Array, x_lomo: float, x_canto: float, y0: float, y1: float, lado: float, mat: Material) -> ArrayMesh:
	const COLUMNAS := 14
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var pu := PackedVector2Array()
	var normal := Vector3(0, 0, -lado)               # mira hacia la otra mitad
	var ancho: float = maxf(x_canto - x_lomo, 0.001)
	var alto: float = maxf(y1 - y0, 0.001)
	for t: Array in tramos:
		var ya: float = float(t[0]) - FILA * 0.5
		var yb: float = float(t[0]) + FILA * 0.5
		var xa: float = t[1]
		var xb: float = t[2]
		for i in COLUMNAS:
			var quad: Array = [[i, ya], [i + 1, ya], [i + 1, yb], [i, ya], [i + 1, yb], [i, yb]]
			if lado < 0.0:
				quad.reverse()                              # la de la izquierda, con los triángulos al revés: si no, Godot la ve por detrás y la oscurece
			for par: Array in quad:
				var x: float = lerpf(xa, xb, float(par[0]) / COLUMNAS)
				var y: float = par[1]
				var u: float = clampf((x - x_lomo) / ancho, 0.0, 1.0)
				pv.append(Vector3(x, y, -lado * SOBRE_CORTE))
				pn.append(normal)
				pu.append(Vector2(u, clampf((y - y0) / alto, 0.0, 1.0)))
	var s: Array = []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = pv
	s[Mesh.ARRAY_NORMAL] = pn
	s[Mesh.ARRAY_TEX_UV] = pu
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	am.surface_set_material(0, mat)
	return am


static func _material_pagina(botanico: bool = false) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform bool botanico = false;
uniform vec3 papel : source_color = vec3(0.87, 0.78, 0.60);
uniform vec3 sombra_lomo : source_color = vec3(0.55, 0.42, 0.28);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 u = UV;
	float lomo = smoothstep(0.0, 0.22, u.x);                                  // la sombra del lomo
	float borde = smoothstep(0.0, 0.05, u.y) * smoothstep(0.0, 0.05, 1.0 - u.y) * smoothstep(0.0, 0.04, 1.0 - u.x);
	float grano = 0.96 + 0.04 * h(floor(u * vec2(90.0, 120.0)));
	vec3 c = mix(sombra_lomo, papel, lomo) * mix(0.82, 1.0, borde) * grano;
	if (botanico) {
		// El margen exterior de ambas páginas mira hacia u.x=1.
		vec2 p = vec2(1.0-u.x,min(u.y,1.0-u.y)*1.32);
		float aa = max(fwidth(p.x),fwidth(p.y));
		float detalle = 1.0-smoothstep(0.018,0.065,aa);
		float agua = sin(17.0*u.x+3.0*sin(12.0*u.y))*sin(38.0*u.y-9.0*u.x);
		c *= vec3(1.0,1.02,1.08)*(1.0+0.026*agua);
		float margen = min(p.x,p.y);
		float linea = (1.0-smoothstep(0.002,0.003+aa,abs(margen-0.069)))*smoothstep(0.06,0.18,u.x);
		float rombo = abs(p.x-0.07)+abs(p.y-0.07);
		float oro = 1.0-smoothstep(0.021,0.025+aa,rombo);
		vec2 q = p-vec2(0.119);
		vec2 hoja = vec2(q.x+q.y,q.x-q.y);
		float oliva = 1.0-smoothstep(0.84,1.0+aa*10.0,length(hoja/vec2(0.069,0.026)));
		vec2 rama = vec2(min(p.x,p.y)-0.098,max(p.x,p.y)-0.181);
		oliva = max(oliva,1.0-smoothstep(0.84,1.0+aa*10.0,length(rama/vec2(0.013,0.042))));
		c = mix(c,vec3(0.37,0.18,0.044),max(oro,0.62*linea)*detalle);
		c = mix(c,vec3(0.19,0.22,0.075),oliva*detalle*0.84);
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("botanico",botanico)
	return m
