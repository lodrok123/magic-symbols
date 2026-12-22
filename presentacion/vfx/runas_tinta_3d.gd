class_name RunasTinta3D
extends MeshInstance3D
## RUNAS DE TINTA EN EL MUNDO (22/12/2026, «reforzar la identidad»; docs/PROPUESTA_DIBUJO_IDENTIDAD_2026-12-22.md). Una malla plana con los trazos de unas runas: cintas finas en el plano XY
## (miran a +Z). La usa el círculo del conjuro (`TintaConjuro3D`: el hechizo de la página, con la letra de la jugadora). Las runas gastadas de ruinas y cofres son `RunasGastadas3D`.
## Todo son medidas en «unidades de runa» (el círculo entero cabe en radio 1); `radio` las pasa a metros.

const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")
const LADO_SELLO: float = 0.80                    ## el sello, en el centro
const LADO_SELLO_SOLO: float = 1.15               ## el sello cuando la página no tiene glifos
const LADO_GLIFO: float = 0.46
const RADIO_CORONA: float = 0.74                  ## los glifos, alrededor, en el mismo sitio que ocupan en el libro

const CODIGO: String = """
shader_type spatial;
render_mode unshaded, %s, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform vec4 punta : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
uniform float progreso : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	// UV.x = por dónde va la pluma (0..1 en el conjunto); UV.y = a lo ancho del trazo.
	float borde = smoothstep(1.0, 0.55, abs(UV.y * 2.0 - 1.0));
	float escrito = step(UV.x, progreso);
	float cabeza = smoothstep(progreso - 0.06, progreso, UV.x) * step(progreso, 0.999);
	ALBEDO = mix(color.rgb, punta.rgb, cabeza);
	ALPHA = borde * escrito * alfa * color.a;
}
"""

static var _shaders: Dictionary = {}

var _mat: ShaderMaterial = null


## Las runas de una página: [{s: símbolo, sello: bool, t: [PackedVector2Array] centradas, lado mayor 1, dir: Vector2}]. Con la letra de la jugadora si la hay; si no, la de imprenta.
static func de_pagina(lz: Grimorio, indice: int) -> Array:
	var salida: Array = []
	if lz == null or indice < 0 or indice >= lz.pages.size():
		return salida
	var p: Dictionary = lz.pages[indice]
	var sello: String = lz._gesture_name_of(p["element"])
	if sello != "":
		salida.append({"s": sello, "sello": true, "dir": Vector2.ZERO, "t": _trazos(lz, "sello", sello, indice)})
	for comp in (p["components"] as Array):
		var sig: Array = comp["sigils"]
		if not sig.is_empty():
			var dir: Vector2 = comp["direction"]
			salida.append({"s": String(sig[0]), "sello": false, "dir": dir, "t": _trazos(lz, Grimorio.clave_letra(dir), String(sig[0]), indice)})
	return salida


## Lo mismo de una página GUARDADA (`Repertoire.paginas`, `Repertoire.recordados`): los glifos, por orden, en los huecos de la corona.
static func de_receta(p: Dictionary) -> Array:
	var letras: Dictionary = p["letras"] if p.get("letras") is Dictionary else {}
	var de_glifos: Array = letras["glifos"] if letras.get("glifos") is Array else []
	var salida: Array = []
	var sello: String = String(p.get("elemento", ""))
	if sello != "":
		var l: Array = TintaViva.de_numeros(letras["sello"]) if letras.get("sello") is Array else []
		salida.append({"s": sello, "sello": true, "dir": Vector2.ZERO, "t": l if not l.is_empty() else LibroRojo.polilineas(sello)})
	var n: int = 0
	for g in (p.get("glifos", []) as Array):
		var l: Array = TintaViva.de_numeros(de_glifos[n]) if n < de_glifos.size() and de_glifos[n] is Array else []
		salida.append({"s": String(g), "sello": false, "dir": Grimorio.dir_corona(n), "t": l if not l.is_empty() else LibroRojo.polilineas(String(g))})
		n += 1
	return salida


static func _trazos(lz: Grimorio, clave: String, simbolo: String, indice: int) -> Array:
	var l: Array = TintaViva.de_numeros(lz.letra(clave, simbolo, indice))
	return l if not l.is_empty() else LibroRojo.polilineas(simbolo)


## Las coloca como en la página: el sello en el centro y los glifos en su hueco. Devuelve las polilíneas en unidades de runa, con Y hacia arriba.
static func componer(runas: Array) -> Array:
	var con_glifos: bool = runas.any(func(r: Dictionary) -> bool: return not bool(r["sello"]))
	var salida: Array = []
	for r in runas:
		var c: Vector2 = Vector2.ZERO if bool(r["sello"]) else (r["dir"] as Vector2).normalized() * RADIO_CORONA
		var lado: float = (LADO_SELLO if con_glifos else LADO_SELLO_SOLO) if bool(r["sello"]) else LADO_GLIFO
		for linea in (r["t"] as Array):
			var n := PackedVector2Array()
			for q in (linea as PackedVector2Array):
				var v: Vector2 = c + q * lado
				n.append(Vector2(v.x, -v.y))
			if n.size() >= 2:
				salida.append(n)
	return salida


## `aditivo`: luz (el conjuro); si no, pintura. `grosor` = ancho del trazo en metros.
static func crear(polis: Array, radio: float, grosor: float, aditivo: bool) -> RunasTinta3D:
	var r := RunasTinta3D.new()
	r.mesh = _malla(polis, radio, grosor * 0.5)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _shaders.has(aditivo):
		var sh := Shader.new()
		sh.code = CODIGO % ("blend_add" if aditivo else "blend_mix")
		_shaders[aditivo] = sh
	r._mat = ShaderMaterial.new()
	r._mat.shader = _shaders[aditivo]
	r.material_override = r._mat
	return r


func dar(que: String, valor: Variant) -> void:
	_mat.set_shader_parameter(que, valor)


static func _malla(polis: Array, radio: float, semi: float) -> ArrayMesh:
	var total: float = 0.0
	for p in polis:
		total += TintaViva.largo_de(p)
	var am := ArrayMesh.new()
	if total <= 0.0001:
		return am
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hecho: float = 0.0
	for p: PackedVector2Array in polis:
		# El codo se resuelve con la bisectriz (como mucho ×2 de ancho, para que un pico no salga disparado).
		var izq: Array = []
		var der: Array = []
		var us: Array = []
		var u: float = hecho
		for i in range(p.size()):
			var a: Vector2 = (p[i] - p[i - 1]).normalized() if i > 0 else (p[1] - p[0]).normalized()
			var b: Vector2 = (p[i + 1] - p[i]).normalized() if i < p.size() - 1 else a
			var na: Vector2 = a.orthogonal()
			var m: Vector2 = na + b.orthogonal()
			m = m.normalized() if m.length() > 0.001 else na
			var w: float = semi / clampf(m.dot(na), 0.5, 1.0)
			var c: Vector2 = p[i] * radio
			izq.append(c + m * w)
			der.append(c - m * w)
			if i > 0:
				u += p[i].distance_to(p[i - 1])
			us.append(u / total)
		for i in range(p.size() - 1):
			for q in [[izq[i], us[i], 0.0], [der[i], us[i], 1.0], [der[i + 1], us[i + 1], 1.0], [izq[i], us[i], 0.0], [der[i + 1], us[i + 1], 1.0], [izq[i + 1], us[i + 1], 0.0]]:
				st.set_uv(Vector2(q[1], q[2]))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3((q[0] as Vector2).x, (q[0] as Vector2).y, 0.0))
		hecho = u
	return st.commit(am)