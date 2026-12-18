class_name ParedAltura3D
extends Node3D
## PARED DE ALTURA (8/12/2026). Decisión C de Pablo («shader y piezas»): el costado de cada cambio de altura deja de ser un plano con una
## textura pegada («papel pintado») y pasa a tener CUATRO capas (docs/CONCEPTO_ALTURAS_2026-12-08.md, 3.3):
##   1. material de roca del bioma con mapa de normales y repetición anclada al nivel (presentacion/pared_altura.gdshader);
##   2. silueta quebrada: la malla se empuja hacia dentro y fuera con ruido, con un LABIO que vuela en la coronación y una FALDA de tierra al pie
##      (labio y falda llevan el material del suelo, así continúan la hierba o la losa de arriba y de abajo);
##   3. sombra de contacto en el suelo bajo (presentacion/sombra_pie_pared.gdshader);
##   4. piezas cada pocas casillas: sillares del piloto V3 (`talud_*`), esquinas y bolos al pie, con el mismo material de roca.
## Es una malla propia del terreno: ninguna pieza de los packs se estira (las de 2 niveles en una pared de 1 se hunden en el suelo).
## Uso: `construir(bordes, bioma, mat_suelo, ...)`. Cada borde: {"c": casilla alta, "v": dirección hacia la casilla baja, "y_alto", "y_bajo"}.
## No tiene colisión: la solidez sigue siendo la de Terreno3D (una altura por casilla).

const RUTA_SHADER: String = "res://presentacion/pared_altura.gdshader"
const RUTA_SOMBRA: String = "res://presentacion/sombra_pie_pared.gdshader"
const HD: String = "res://arte/stylescape_hd/texturas/StylescapeHD__"
## Roca de cada bioma (texturas de packs ya importados). `pieza_*` = material de las piezas (sillares y bolos) si no es el de la pared.
const BIOMAS: Dictionary = {
	"bosque": {"albedo": HD + "T_Granite_Rocks_D.png", "normal": HD + "T_Granite_Rocks_N.png", "dx": true, "tinte": Color(1.0, 0.90, 0.76),
		"brillo": 1.05, "musgo": 0.55, "color_musgo": Color(0.33, 0.45, 0.17), "rep_h": 2.3},
	"cueva": {"albedo": HD + "T_Cliff_D.png", "normal": HD + "T_Cliff_N.png", "dx": true, "tinte": Color(0.42, 0.50, 0.66),
		"brillo": 1.0, "musgo": 0.25, "color_musgo": Color(0.16, 0.34, 0.34), "rep_h": 2.3},
	"ruinas": {"albedo": "res://arte/stylescape/texturas/ruinas_ladrillo_D.res", "normal": "res://arte/stylescape/texturas/ruinas_ladrillo_N.res", "dx": false,
		"tinte": Color(0.86, 0.84, 0.80), "brillo": 1.0, "musgo": 0.35, "color_musgo": Color(0.36, 0.42, 0.20), "rep_h": 2.3,
		"pieza_albedo": HD + "T_Granite_Rocks_D.png", "pieza_normal": HD + "T_Granite_Rocks_N.png", "pieza_tinte": Color(0.66, 0.63, 0.58)},
}
const PILOTO: String = "res://arte/piloto_v3/"
const SILLARES: Array[String] = ["talud_a", "talud_b", "talud_c", "talud_d"]
const PIEZA_BRILLO: float = 0.78
const PIEZA_MUSGO: float = 0.35
const BOLOS: Array[String] = ["bloque_a", "bloque_b", "bloque_c", "bloque_d", "bloque_e", "bloque_f"]

## --- Ajustes (para afinar) ---
@export var muestras_por_casilla: int = 12        ## columnas de la malla por casilla de pared
@export var paso_vertical: float = 0.16           ## u entre filas del cuerpo de la pared
@export var quiebro: float = 0.11                 ## u que entra y sale la pared por ruido
@export var frecuencia_quiebro: float = 0.85
@export var estratos: float = 0.035               ## u de los escalones horizontales (vetas)
@export var labio_vuelo: float = 0.16             ## u que vuela el labio sobre la pared
@export var labio_ruido: float = 0.06
@export var falda_ancho: float = 0.62             ## u que sale la tierra caída al pie
@export var falda_alto: float = 0.16
@export var falda_ruido: float = 0.14
@export var sombra_ancho: float = 1.5             ## u de la franja de sombra en el suelo bajo
@export var sombra_fuerza: float = 0.7
@export var cada_sillar: int = 4                  ## un sillar cada N casillas de pared que mira al sur (0 = ninguno)
@export var prob_bolo: float = 0.3              ## probabilidad de bolo al pie por casilla de pared
@export var semilla: int = 8122026

var mat_pared: ShaderMaterial = null
var mat_pieza: ShaderMaterial = null
var _ruido := FastNoiseLite.new()
var _escenas: Dictionary = {}
var _casilla: float = 2.3
var _alto_nivel: float = 1.035
var _y_ancla: float = 1.035          ## y del suelo: las filas del cuerpo de la pared van en una rejilla común anclada aquí


## Material de pared del bioma (lo usan también otras piezas que quieran la misma roca).
static func crear_material(bioma: String, y_ancla: float, alto_nivel: float, pieza: bool = false) -> ShaderMaterial:
	var b: Dictionary = BIOMAS.get(bioma, BIOMAS["bosque"])
	var m := ShaderMaterial.new()
	m.shader = load(RUTA_SHADER) as Shader
	var ra: String = _repetible(String(b.get("pieza_albedo", b["albedo"])) if pieza else String(b["albedo"]))
	var rn: String = _repetible(String(b.get("pieza_normal", b["normal"])) if pieza else String(b["normal"]))
	if ResourceLoader.exists(ra):
		m.set_shader_parameter("tex_albedo", load(ra))
	if ResourceLoader.exists(rn):
		m.set_shader_parameter("tex_normal", load(rn))
	m.set_shader_parameter("normal_dx", true if pieza and b.has("pieza_normal") else bool(b["dx"]))
	var tinte: Color = b.get("pieza_tinte", b["tinte"]) if pieza else b["tinte"]
	m.set_shader_parameter("tinte", Vector3(tinte.r, tinte.g, tinte.b))
	# Piezas (sillares y bolos): más oscuras y con menos musgo que la pared; sus caras grandes y llanas cogen mucha luz.
	m.set_shader_parameter("brillo", float(b["brillo"]) * (PIEZA_BRILLO if pieza else 1.0))
	m.set_shader_parameter("musgo", float(b["musgo"]) * (PIEZA_MUSGO if pieza else 1.0))
	var cm: Color = b["color_musgo"]
	m.set_shader_parameter("color_musgo", Vector3(cm.r, cm.g, cm.b))
	m.set_shader_parameter("rep_h", float(b["rep_h"]))
	m.set_shader_parameter("rep_v", 2.0 * alto_nivel)
	m.set_shader_parameter("y_ancla", y_ancla)
	m.set_shader_parameter("usa_color", not pieza)
	return m


## 11/12/2026: T_Granite_Rocks no casa por los bordes y dejaba una costura vertical cada 2,3 u. Si existe su copia repetible
## (`*_Rep_D.png`, la hace herramientas/texturas_repetibles.py; fuera de git, como el pack), se usa esa.
static func _repetible(ruta: String) -> String:
	var rep: String = ruta.replace("_D.png", "_Rep_D.png").replace("_N.png", "_Rep_N.png")
	return rep if rep != ruta and ResourceLoader.exists(rep) else ruta


## Monta la pared de todos los bordes. `mat_suelo`: el material del suelo de la maqueta (labio y falda). Borra lo que hubiera.
func construir(bordes: Array, bioma: String, mat_suelo: Material, alto_suelo: float, alto_nivel: float, casilla: float) -> void:
	for h in get_children():
		h.queue_free()
	_casilla = casilla
	_alto_nivel = alto_nivel
	_y_ancla = alto_suelo
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.seed = semilla
	_ruido.frequency = frecuencia_quiebro
	mat_pared = crear_material(bioma, alto_suelo, alto_nivel)
	mat_pieza = crear_material(bioma, alto_suelo, alto_nivel, true)
	var mat_sombra := ShaderMaterial.new()
	mat_sombra.shader = load(RUTA_SOMBRA) as Shader
	mat_sombra.set_shader_parameter("fuerza", sombra_fuerza)
	var conjunto: Dictionary = {}
	for b in bordes:
		conjunto[_clave(b["c"], b["v"])] = b
	var st_falda := SurfaceTool.new()
	var st_pared := SurfaceTool.new()
	var st_labio := SurfaceTool.new()
	var st_sombra := SurfaceTool.new()
	for st in [st_falda, st_pared, st_labio, st_sombra]:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var esquinas: Array = []
	if ContornoAltura.activo:
		# 11/12: la pared sigue el contorno común (esquinas redondeadas) en vez de tira por lado de casilla.
		for ch in ContornoAltura.cadenas(bordes, casilla):
			_una_cadena(ch, st_falda, st_pared, st_labio, st_sombra)
		esquinas = ContornoAltura.esquinas(bordes, casilla)
	else:
		for b in bordes:
			_un_borde(b, conjunto, st_falda, st_pared, st_labio, st_sombra)
	var malla := ArrayMesh.new()
	var mats: Array = []
	for par in [[st_pared, mat_pared], [st_falda, mat_suelo], [st_labio, mat_suelo]]:
		var st: SurfaceTool = par[0]
		st.generate_normals()
		st.commit(malla)
		mats.append(par[1])
	var mi := MeshInstance3D.new()
	mi.name = "ParedAltura"
	mi.mesh = malla
	for i in malla.get_surface_count():
		mi.set_surface_override_material(i, mats[i] if mats[i] != null else mat_pared)
	add_child(mi)
	var ms := MeshInstance3D.new()
	ms.name = "SombraPie"
	ms.mesh = st_sombra.commit()
	ms.material_override = mat_sombra
	ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ms)
	_vestir(bordes, conjunto, esquinas)


static func _clave(c: Vector2i, v: Vector2i) -> String:
	return "%d,%d,%d,%d" % [c.x, c.y, v.x, v.y]


## ¿Sigue la misma pared en la casilla vecina a lo largo (`paso` = ±a)?
func _sigue(conjunto: Dictionary, b: Dictionary, paso: Vector2i) -> bool:
	var o: Variant = conjunto.get(_clave((b["c"] as Vector2i) + paso, b["v"]))
	return o != null and absf(float(o["y_alto"]) - float(b["y_alto"])) < 0.01 and absf(float(o["y_bajo"]) - float(b["y_bajo"])) < 0.01


## 11/12/2026: la vecina a lo largo tiene la misma coronación pero otro pie (una pared de +1 a +2 junto a una de 0 a +2, donde acaba
## un escalón). Devuelve desde qué y la pared sigue igual en las dos (por encima de la falda más alta) o INF si no hay tal vecina.
## Antes esas dos paredes se aplanaban del todo en la junta y el degradado iba por fracción del alto: costura vertical a media pared.
func _y_sigue_arriba(conjunto: Dictionary, b: Dictionary, paso: Vector2i) -> float:
	var o: Variant = conjunto.get(_clave((b["c"] as Vector2i) + paso, b["v"]))
	if o == null or absf(float(o["y_alto"]) - float(b["y_alto"])) >= 0.01:
		return INF
	return maxf(float(o["y_bajo"]), float(b["y_bajo"])) + falda_alto + 0.30


## Perfil del borde: filas [y relativa al pie, salida base, peso del quiebro, superficie (0 falda, 1 pared, 2 labio)].
func _perfil(h: float, y_bajo: float) -> Array:
	var filas: Array = []
	filas.append([-0.05, falda_ancho, 0.0, 0])
	filas.append([falda_alto * 0.45, falda_ancho * 0.55, 0.0, 0])
	filas.append([falda_alto, falda_ancho * 0.28, 0.0, 0])          # frontera falda / pared
	filas.append([falda_alto + 0.14, 0.08, 0.6, 1])
	# 11/12: el cuerpo, en filas de una rejilla común (y_ancla + k·paso), para que dos paredes de distinto pie que se tocan
	# tengan los mismos vértices en la junta y no quede una grieta ni un quiebro distinto a cada lado.
	var k: int = ceili((y_bajo + falda_alto + 0.14 + paso_vertical * 0.5 - _y_ancla) / paso_vertical)
	var y: float = _y_ancla + float(k) * paso_vertical - y_bajo
	while y < h - 0.16 - paso_vertical * 0.3:
		filas.append([y, 0.0, 1.0, 1])
		y += paso_vertical
	filas.append([h - 0.14, 0.0, 1.0, 1])                             # frontera pared / labio
	filas.append([h - 0.06, labio_vuelo, 0.0, 2])
	filas.append([h + 0.03, labio_vuelo * 0.9, 0.0, 2])
	filas.append([h + 0.045, 0.02, 0.0, 2])
	filas.append([h + 0.04, -0.30, 0.0, 2])
	return filas


func _un_borde(b: Dictionary, conjunto: Dictionary, st_falda: SurfaceTool, st_pared: SurfaceTool, st_labio: SurfaceTool, st_sombra: SurfaceTool) -> void:
	var c: Vector2i = b["c"]
	var v: Vector2i = b["v"]
	var y_alto: float = float(b["y_alto"])
	var y_bajo: float = float(b["y_bajo"])
	var h: float = y_alto - y_bajo
	var n := Vector3(float(v.x), 0.0, float(v.y))
	var a := Vector3(n.z, 0.0, -n.x)                 # a lo largo: cross(arriba, n)
	var av := Vector2i(int(a.x), int(a.z))
	var centro := Vector3((float(c.x) + 0.5) * _casilla, y_bajo, (float(c.y) + 0.5) * _casilla) + n * (_casilla * 0.5)
	var sigue_menos: bool = _sigue(conjunto, b, -av)
	var sigue_mas: bool = _sigue(conjunto, b, av)
	var nu: int = maxi(muestras_por_casilla, 2)
	var perfil: Array = _perfil(h, y_bajo)
	var y_arriba_menos: float = INF if sigue_menos else _y_sigue_arriba(conjunto, b, -av)
	var y_arriba_mas: float = INF if sigue_mas else _y_sigue_arriba(conjunto, b, av)
	# rejilla de puntos [fila][columna] y, por punto, lo que sale hacia fuera (para doblar el labio: UV2)
	var puntos: Array = []
	var salidas: Array = []
	var ts: Array = []
	for f in perfil:
		var fila: Array = []
		var fila_s: Array = []
		for i in nu + 1:
			var s: float = float(i) / float(nu) - 0.5          # −0,5 … 0,5 a lo largo
			var base: Vector3 = centro + a * (s * _casilla) + Vector3(0.0, float(f[0]), 0.0)
			# Desvanecido en los extremos que no siguen (esquinas): ahí la pared vuelve al plano y se junta con la de al lado.
			# 11/12: si la vecina tiene la misma coronación y otro pie, por encima de su falda la pared sigue igual: ahí no se aplana.
			var fade: float = 1.0
			var y_abs: float = y_bajo + float(f[0])
			if not sigue_menos and not (int(f[3]) >= 1 and y_abs >= y_arriba_menos):
				fade = minf(fade, smoothstep(0.0, 0.28, s + 0.5))
			if not sigue_mas and not (int(f[3]) >= 1 and y_abs >= y_arriba_mas):
				fade = minf(fade, smoothstep(0.0, 0.28, 0.5 - s))
			var q: Vector3 = Vector3(base.x, base.y, base.z)
			var sale: float = float(f[1])
			match int(f[3]):
				0:
					sale += _ruido.get_noise_3d(q.x * 0.7, 0.0, q.z * 0.7) * falda_ruido
				1:
					sale += (_ruido.get_noise_3d(q.x, q.y * 1.4, q.z) * quiebro + _ruido.get_noise_1d(q.y * 6.0 + 40.0) * estratos) * float(f[2])
				2:
					if float(f[1]) > 0.05:
						sale += _ruido.get_noise_3d(q.x * 0.8, 50.0, q.z * 0.8) * labio_ruido
			fila.append(base + n * (sale * fade))
			fila_s.append(sale * fade)
		puntos.append(fila)
		salidas.append(fila_s)
		# 11/12: degradado en u, no en fracción del alto (dos paredes de distinto alto que se tocan tenían otro tono a la misma y):
		# r = altura sobre el pie y g = distancia a la coronación, las dos en unidades de 2 niveles.
		ts.append(Vector2(clampf(float(f[0]) / (2.0 * _alto_nivel), 0.0, 1.0), clampf((h - float(f[0])) / (2.0 * _alto_nivel), 0.0, 1.0)))
	var doblar := Vector2(n.x, n.z)
	for k in perfil.size() - 1:
		# El tramo entre la fila k y la k+1 es de la superficie de la fila k+1: la franja falda→pared ya es pared y la pared→labio, labio.
		var sup: int = int(perfil[k + 1][3])
		var st: SurfaceTool = [st_falda, st_pared, st_labio][sup]
		for i in nu:
			var idx: Array = [[k, i + 1], [k, i], [k + 1, i], [k, i + 1], [k + 1, i], [k + 1, i + 1]]
			for par in idx:
				var fk: int = par[0]
				var ci: int = par[1]
				if sup == 1:
					st.set_color(Color((ts[fk] as Vector2).x, (ts[fk] as Vector2).y, 0.0))
				else:
					# Material del suelo: COLOR negro = textura con la posición real del mundo; UV2 lleva el TIPO de casilla al sitio correcto
					# (el labio lee la casilla alta aunque vuele sobre la baja; la falda, la baja).
					st.set_color(Color(0.0, 0.0, 0.0))
					var sl: float = float(salidas[fk][ci])
					st.set_uv2(-doblar * (maxf(sl, 0.0) + 0.05) if sup == 2 else doblar * 0.05)
				st.add_vertex(puntos[fk][ci])
	# Sombra de contacto: franja en el suelo bajo, de la pared hacia fuera. Sube por encima de la falda (sigue su perfil, 4 cm por encima;
	# al multiplicar no se nota que flota) para que el pie de la pared también quede oscuro.
	var nd: int = 8
	for i in nu:
		var s0: float = float(i) / float(nu) - 0.5
		var s1: float = float(i + 1) / float(nu) - 0.5
		var g0: float = _fade_sombra(s0, sigue_menos, sigue_mas)
		var g1: float = _fade_sombra(s1, sigue_menos, sigue_mas)
		var a0: Vector3 = centro + a * (s0 * _casilla)
		var a1: Vector3 = centro + a * (s1 * _casilla)
		for j in nd:
			var d0: float = sombra_ancho * pow(float(j) / float(nd), 1.4)
			var d1: float = sombra_ancho * pow(float(j + 1) / float(nd), 1.4)
			var p00: Vector3 = a0 + n * d0 + Vector3(0.0, _alto_falda(d0) + 0.04, 0.0)
			var p10: Vector3 = a1 + n * d0 + Vector3(0.0, _alto_falda(d0) + 0.04, 0.0)
			var p01: Vector3 = a0 + n * d1 + Vector3(0.0, _alto_falda(d1) + 0.04, 0.0)
			var p11: Vector3 = a1 + n * d1 + Vector3(0.0, _alto_falda(d1) + 0.04, 0.0)
			var r0: float = d0 / sombra_ancho
			var r1: float = d1 / sombra_ancho
			_tri_c(st_sombra, p10, Color(r0, g1, 0), p00, Color(r0, g0, 0), p01, Color(r1, g0, 0))
			_tri_c(st_sombra, p10, Color(r0, g1, 0), p01, Color(r1, g0, 0), p11, Color(r1, g1, 0))


## 11/12: la pared de una CADENA del contorno (ContornoAltura): falda, pared, labio y sombra siguiendo la polilínea redondeada. Mismo perfil y
## mismo ruido (muestreado por posición de mundo, así no tiene salto al doblar la esquina) que `_un_borde`; la salida va a lo largo de la normal
## de cada punto. El desvanecido del ruido y de la sombra se aplica SOLO en los extremos de una cadena abierta, nunca en las esquinas.
## En un arco de RINCÓN la normal apunta al centro del arco (a r = 0,6 u): la falda (0,62) y la sombra (1,5) lo cruzarían y se plegarían, así
## que ahí la salida se limita a `LIMITE_RINCON`·r (la falda y el labio con suavidad: a mitad de arco entera, en las tangentes sin tocar;
## la sombra de golpe, porque el resto del suelo del rincón ya lo cubren las franjas de los dos tramos rectos).
const LIMITE_RINCON: float = 0.9

func _una_cadena(ch: Dictionary, st_falda: SurfaceTool, st_pared: SurfaceTool, st_labio: SurfaceTool, st_sombra: SurfaceTool) -> void:
	var y_alto: float = float(ch["y_alto"])
	var y_bajo: float = float(ch["y_bajo"])
	var h: float = y_alto - y_bajo
	var cerrada: bool = bool(ch["cerrada"])
	var r: Dictionary = _remuestrear(ch)
	var pp: PackedVector2Array = r["p"]
	var pn: PackedVector2Array = r["n"]
	var ptipo: PackedInt32Array = r["tipo"]
	var pu: PackedFloat32Array = r["u"]
	var pdist: PackedFloat32Array = r["dist"]
	var largo: float = float(r["largo"])
	var np: int = pp.size()
	if np < 2:
		return
	var perfil: Array = _perfil(h, y_bajo)           # 15/12: tras la fusión d05844854 esta llamada quedó con la firma antigua (un argumento) y el archivo no compilaba
	var limite: float = ContornoAltura.RADIO_ESQUINA * LIMITE_RINCON
	var puntos: Array = []
	var salidas: Array = []
	var ts: Array = []
	for f in perfil:
		var fila: Array = []
		var fila_s: Array = []
		for i in np:
			var base := Vector3(pp[i].x, y_bajo + float(f[0]), pp[i].y)
			var fade: float = 1.0
			if not cerrada:
				fade = minf(smoothstep(0.0, 0.28 * _casilla, pdist[i]), smoothstep(0.0, 0.28 * _casilla, largo - pdist[i]))
			var sale: float = float(f[1])
			match int(f[3]):
				0:
					sale += _ruido.get_noise_3d(base.x * 0.7, 0.0, base.z * 0.7) * falda_ruido
				1:
					sale += (_ruido.get_noise_3d(base.x, base.y * 1.4, base.z) * quiebro + _ruido.get_noise_1d(base.y * 6.0 + 40.0) * estratos) * float(f[2])
				2:
					if float(f[1]) > 0.05:
						sale += _ruido.get_noise_3d(base.x * 0.8, 50.0, base.z * 0.8) * labio_ruido
			sale *= fade
			if ptipo[i] == ContornoAltura.PUNTO_RINCON:
				sale = lerpf(sale, minf(sale, limite), sin(PI * pu[i]))
			fila.append(base + Vector3(pn[i].x, 0.0, pn[i].y) * sale)
			fila_s.append(sale)
		puntos.append(fila)
		salidas.append(fila_s)
		ts.append(clampf(float(f[0]) / maxf(h, 0.01), 0.0, 1.0))
	var tramos: int = np if cerrada else np - 1
	for k in perfil.size() - 1:
		var sup: int = int(perfil[k + 1][3])
		var st: SurfaceTool = [st_falda, st_pared, st_labio][sup]
		for i in tramos:
			var i0: int = i
			var i1: int = (i + 1) % np
			# La cadena avanza al revés que el `a` de `_un_borde` (deja lo alto a la izquierda): el orden de los triángulos se cambia para
			# conservar la cara que se ve.
			var idx: Array = [[k, i0], [k, i1], [k + 1, i1], [k, i0], [k + 1, i1], [k + 1, i0]]
			for par in idx:
				var fk: int = par[0]
				var ci: int = par[1]
				if sup == 1:
					st.set_color(Color(ts[fk], 0.0, 0.0))
				else:
					st.set_color(Color(0.0, 0.0, 0.0))
					var sl: float = float(salidas[fk][ci])
					var doblar := pn[ci]
					st.set_uv2(-doblar * (maxf(sl, 0.0) + 0.05) if sup == 2 else doblar * 0.05)
				st.add_vertex(puntos[fk][ci])
	# Sombra de contacto (como en `_un_borde`, por tramo de la cadena).
	var nd: int = 8
	for i in tramos:
		var i0: int = i
		var i1: int = (i + 1) % np
		var g0: float = _g_sombra(cerrada, pdist[i1], largo)
		var g1: float = _g_sombra(cerrada, pdist[i0], largo)
		for j in nd:
			var d0: float = sombra_ancho * pow(float(j) / float(nd), 1.4)
			var d1: float = sombra_ancho * pow(float(j + 1) / float(nd), 1.4)
			var p00: Vector3 = _punto_sombra(pp[i1], pn[i1], ptipo[i1], d0, y_bajo, limite)
			var p10: Vector3 = _punto_sombra(pp[i0], pn[i0], ptipo[i0], d0, y_bajo, limite)
			var p01: Vector3 = _punto_sombra(pp[i1], pn[i1], ptipo[i1], d1, y_bajo, limite)
			var p11: Vector3 = _punto_sombra(pp[i0], pn[i0], ptipo[i0], d1, y_bajo, limite)
			var r0: float = d0 / sombra_ancho
			var r1: float = d1 / sombra_ancho
			_tri_c(st_sombra, p10, Color(r0, g1, 0), p00, Color(r0, g0, 0), p01, Color(r1, g0, 0))
			_tri_c(st_sombra, p10, Color(r0, g1, 0), p01, Color(r1, g0, 0), p11, Color(r1, g1, 0))


func _g_sombra(cerrada: bool, dist: float, largo: float) -> float:
	if cerrada:
		return 1.0
	return minf(smoothstep(0.0, 0.3 * _casilla, dist), smoothstep(0.0, 0.3 * _casilla, largo - dist))


func _punto_sombra(p: Vector2, n: Vector2, tipo: int, d: float, y_bajo: float, limite: float) -> Vector3:
	if tipo == ContornoAltura.PUNTO_RINCON:
		d = minf(d, limite)
	return Vector3(p.x + n.x * d, y_bajo + _alto_falda(d) + 0.04, p.y + n.y * d)


## La cadena con más puntos en los tramos rectos (uno cada casilla/muestras_por_casilla), conservando los del arco. Devuelve
## {"p", "n", "tipo", "u", "dist" (a lo largo desde el primer punto), "largo"}.
func _remuestrear(ch: Dictionary) -> Dictionary:
	var ps: PackedVector2Array = ch["puntos"]
	var ns: PackedVector2Array = ch["normales"]
	var ts: PackedInt32Array = ch["tipos"]
	var us: PackedFloat32Array = ch["u"]
	var cerrada: bool = bool(ch["cerrada"])
	var paso: float = _casilla / float(maxi(muestras_por_casilla, 2))
	var rp := PackedVector2Array()
	var rn := PackedVector2Array()
	var rt := PackedInt32Array()
	var ru := PackedFloat32Array()
	var n: int = ps.size()
	for i in n:
		rp.append(ps[i])
		rn.append(ns[i])
		rt.append(ts[i])
		ru.append(us[i])
		var j: int = i + 1
		if j >= n:
			if not cerrada:
				break
			j = 0
		if ts[i] != ContornoAltura.PUNTO_RECTO and ts[j] != ContornoAltura.PUNTO_RECTO:
			continue          # dos puntos del mismo arco: ya van juntos
		var largo: float = ps[i].distance_to(ps[j])
		var m: int = int(ceilf(largo / paso - 0.001))
		for q in range(1, m):
			var k: float = float(q) / float(m)
			rp.append(ps[i].lerp(ps[j], k))
			rn.append(ns[i].lerp(ns[j], k).normalized())
			rt.append(ContornoAltura.PUNTO_RECTO)
			ru.append(0.0)
	var dist := PackedFloat32Array()
	var acum: float = 0.0
	for i in rp.size():
		if i > 0:
			acum += rp[i].distance_to(rp[i - 1])
		dist.append(acum)
	var total: float = acum + (rp[rp.size() - 1].distance_to(rp[0]) if cerrada and rp.size() > 1 else 0.0)
	return {"p": rp, "n": rn, "tipo": rt, "u": ru, "dist": dist, "largo": total}


## Alto (sobre el pie) de la falda a `d` u de la pared, sin su ruido: el mismo perfil que `_perfil` (filas 0–2) y la pared por dentro.
func _alto_falda(d: float) -> float:
	var x0: float = falda_ancho * 0.28
	var x1: float = falda_ancho * 0.55
	if d <= x0:
		return lerpf(falda_alto + 0.14, falda_alto, d / maxf(x0, 0.001))
	if d <= x1:
		return lerpf(falda_alto, falda_alto * 0.45, (d - x0) / maxf(x1 - x0, 0.001))
	if d <= falda_ancho + falda_ruido:
		return maxf(lerpf(falda_alto * 0.45, -0.05, (d - x1) / maxf(falda_ancho - x1, 0.001)), 0.0)
	return 0.0


func _fade_sombra(s: float, sigue_menos: bool, sigue_mas: bool) -> float:
	var g: float = 1.0
	if not sigue_menos:
		g = minf(g, smoothstep(-0.5, -0.2, s))
	if not sigue_mas:
		g = minf(g, smoothstep(0.5, 0.2, s))
	return g


func _tri_c(st: SurfaceTool, p0: Vector3, c0: Color, p1: Vector3, c1: Color, p2: Vector3, c2: Color) -> void:
	st.set_color(c0)
	st.add_vertex(p0)
	st.set_color(c1)
	st.add_vertex(p1)
	st.set_color(c2)
	st.add_vertex(p2)


## --- Capa 4: piezas ---
func _pieza(nombre: String) -> Node3D:
	var ruta: String = PILOTO + nombre + ".glb"
	if not _escenas.has(ruta):
		_escenas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	if _escenas[ruta] == null:
		return null
	var n: Node3D = (_escenas[ruta] as PackedScene).instantiate() as Node3D
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, mat_pieza)
	add_child(n)
	return n


func _vestir(bordes: Array, conjunto: Dictionary, esquinas: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for b in bordes:
		var c: Vector2i = b["c"]
		var v: Vector2i = b["v"]
		var y_alto: float = float(b["y_alto"])
		var y_bajo: float = float(b["y_bajo"])
		var n := Vector3(float(v.x), 0.0, float(v.y))
		var a := Vector3(n.z, 0.0, -n.x)
		var av := Vector2i(int(a.x), int(a.z))
		var linea := Vector3((float(c.x) + 0.5) * _casilla, y_bajo, (float(c.y) + 0.5) * _casilla) + n * (_casilla * 0.5)
		var giro: float = atan2(n.x, n.z)
		var h_casilla: int = absi(c.x * 73856093 ^ c.y * 19349663 ^ (v.x + 2) * 83492791 ^ (v.y + 2) * 2654435)
		# Sillar (2,8 u de ancho, 2,1 u de alto): solo en paredes que miran al sur, con pared a los dos lados para no asomar por la esquina.
		# En una pared de 1 nivel se hunde en el suelo (no se escala ni se aplasta): la coronación queda a ras del labio.
		# 11/12: solo en paredes de 2 niveles o más. En una de 1 asomaban sus dos hiladas de arriba como un panel rectangular pegado, con un
		# canto recto que cortaba la roca (era la «costura» de la revisión del 11/12).
		if cada_sillar > 0 and v == Vector2i(0, 1) and h_casilla % cada_sillar == 0 and _sigue(conjunto, b, av) and _sigue(conjunto, b, -av) \
				and (y_alto - y_bajo) >= 2.0 * _alto_nivel - 0.01:
			var s: Node3D = _pieza(SILLARES[h_casilla % SILLARES.size()])
			if s != null:
				s.position = linea + n * 0.24 + Vector3(0.0, (y_alto - y_bajo) - 2.07, 0.0)
				s.rotation.y = giro
		# Esquina saliente: la pared no sigue a lo largo y la casilla de al lado es más baja.
		for lado in ([] if ContornoAltura.activo else [1, -1]):      # con el contorno, las esquinas van sobre el arco (abajo)
			var paso: Vector2i = av * lado
			if _sigue(conjunto, b, paso):
				continue
			if conjunto.has(_clave(c, paso)):           # la pared gira en la misma casilla: esquina saliente
				var e: Node3D = _pieza("talud_esquina")
				if e != null:
					var esquina: Vector3 = linea + a * (float(lado) * _casilla * 0.5)
					e.position = esquina + (n + a * float(lado)) * 0.12 + Vector3(0.0, (y_alto - y_bajo) - 2.07, 0.0)
					e.rotation.y = giro + rng.randf_range(-0.2, 0.2)
		# Bolos caídos al pie.
		if rng.randf() < prob_bolo:
			var bo: Node3D = _pieza(BOLOS[rng.randi() % BOLOS.size()])
			if bo != null:
				bo.position = linea + n * rng.randf_range(0.45, 0.85) + a * rng.randf_range(-0.8, 0.8) + Vector3(0.0, -0.06, 0.0)
				bo.rotation.y = rng.randf() * TAU
				bo.scale = Vector3.ONE * rng.randf_range(0.55, 0.95)
	# Con el contorno suavizado: un talud de esquina por cada esquina saliente, sobre el punto medio del arco y girado según su normal.
	for e in esquinas:
		if String(e["tipo"]) != "saliente":
			continue
		var arco: PackedVector2Array = e["arco"]
		var nor: PackedVector2Array = e["normales"]
		var mitad: int = arco.size() / 2
		var pieza: Node3D = _pieza("talud_esquina")
		if pieza != null:
			var alto: float = float(e["y_alto"]) - float(e["y_bajo"])
			pieza.position = Vector3(arco[mitad].x + nor[mitad].x * 0.12, float(e["y_bajo"]) + alto - 2.07, arco[mitad].y + nor[mitad].y * 0.12)
			pieza.rotation.y = atan2(nor[mitad].x, nor[mitad].y) + rng.randf_range(-0.2, 0.2)
