extends RefCounted

## VERSIONES NUEVAS DE LA TRAMPA DEL GLIFO DE SUELO (laboratorio; el juego no las usa). Mismo contrato que `GlifoSueloVfx.simbolo / iluminar / apagar`:
##   crear(elemento, version, lado_m)   devuelve el nodo (sin estar en el árbol). Su origen va 3 cm sobre el suelo, como `simbolo`. `lado_m` = lado de la trampa (en el juego, casilla × 0,8).
##   activar(raiz, lado_m)              se dispara: se enciende y se va en ~0,53 s, con su luz, y se libera.
##   apagar(raiz)                       caduca: se desvanece y se libera.
## La "D" es la del juego (presentacion/vfx/glifo_suelo/casilla_viva.gd): aquí solo se pide.
## Versiones: "A" runa viva · "B" suelo abierto · "C" onda · "D" casilla viva (sin runa: fuego bajo o suelo mojado; el centro queda
## libre porque será el pie de columnas de cada elemento: otro elemento = su entrada en `DESTELLO` y su rama en `_montar_casilla`). Elementos: "fuego" · "agua". Solo aspecto: nada de lógica.
## Sin class_name: se carga por ruta (preload / load).

const DIR: String = "res://laboratorios/glifo_suelo/"
const VERSIONES: PackedStringArray = ["A", "B", "C", "D"]
const ELEMENTOS: PackedStringArray = ["fuego", "agua"]
const CasillaViva = preload("res://presentacion/vfx/glifo_suelo/casilla_viva.gd")
const PALETA_AGUA = preload("res://presentacion/vfx/toy/agua_paleta.gd")
const RUTA_SD: String = DIR + "runa_distancia.res"   ## la distancia a la runa, guardada (se genera una vez)
const ALTO_ORIGEN: float = 0.03        ## GlifoSueloVfx.ALTO_CAPA_M
const CAJA_X_LADO: float = 1.8         ## la caja de proyección, × lado (la onda grande pasa del borde)
const CAJA_ALTO: float = 0.62
const CAJA_Y: float = 0.11             ## centro de la caja sobre el origen
const ALTO_RUNA: float = 0.72          ## alto de la runa, × lado
const N_SD: int = 144                  ## resolución de la distancia a la runa

static var _tex_sd: ImageTexture = null
static var _puntos_runa: PackedVector3Array = PackedVector3Array()   ## puntos de dentro de la runa, en lados (para las chispas)


static func crear(elemento: String, version: String, lado_m: float) -> Node3D:
	var v: int = maxi(VERSIONES.find(version), 0)
	if version == "D":
		return CasillaViva.crear(elemento, lado_m)
	var raiz := CasillaViva.Trampa.new()
	raiz.name = "Trampa_%s_%s" % [elemento, version]
	raiz.elemento = elemento
	var m := ShaderMaterial.new()
	m.shader = load(DIR + ("glifo_agua.gdshader" if elemento == "agua" else "glifo_fuego.gdshader")) as Shader
	m.render_priority = -2                       # los efectos (explosión, chispas) se pintan encima
	m.set_shader_parameter("runa_sd", textura_distancia())
	m.set_shader_parameter("lado", lado_m)
	m.set_shader_parameter("version", v)
	m.set_shader_parameter("nace", 0.0)
	m.set_shader_parameter("semilla", randf())
	m.set_shader_parameter("alto_suelo", ALTO_ORIGEN + CAJA_Y)     # el shader lee la posición de la CAJA, no la del origen
	if elemento == "agua":
		var u: Dictionary = PALETA_AGUA.uniforms()
		for k in ["tono_a", "tono_b", "tono_c", "color_causticas", "color_lecho"]:
			m.set_shader_parameter(k, u[k])
	else:
		m.set_shader_parameter("rampa", FuegoToy._rampa_de_bola())
	raiz.mat = m
	CasillaViva._retener(m)
	CasillaViva._proyeccion(raiz, m, lado_m)
	if elemento != "agua" and v == 0:
		textura_distancia()
		var pts := PackedVector3Array()
		for q in _puntos_runa:
			pts.append(q * lado_m)
		raiz.add_child(CasillaViva._chispas(pts, 5))
	return raiz


static func activar(raiz: Node3D, lado_m: float) -> void:
	CasillaViva.activar(raiz, lado_m)


static func apagar(raiz: Node3D) -> void:
	CasillaViva.apagar(raiz)


## Distancia con signo (en lados de la trampa, negativa dentro) a la runa real `Sigils.GLYPHS["suelo"]`, centrada y de alto `ALTO_RUNA`.
## Se calcula una vez y queda guardada en `RUTA_SD` (si cambia la runa, `ALTO_RUNA` o `N_SD`, borrar ese archivo). La D no la usa.
static func textura_distancia() -> ImageTexture:
	if _tex_sd != null:
		return _tex_sd
	var sd: Image = load(RUTA_SD) as Image if ResourceLoader.exists(RUTA_SD) else null
	if sd == null or sd.get_width() != N_SD:
		sd = _calcular_distancia()
		ResourceSaver.save(sd, RUTA_SD)
	_puntos_runa.clear()                      # puntos de dentro, para las chispas de A
	for y in range(0, N_SD, 3):
		for x in range(0, N_SD, 3):
			if sd.get_pixel(x, y).r < -0.004:
				_puntos_runa.append(Vector3((float(x) + 0.5) / float(N_SD) - 0.5, 0.0, (float(y) + 0.5) / float(N_SD) - 0.5))
	_tex_sd = ImageTexture.create_from_image(sd)
	return _tex_sd


static func _calcular_distancia() -> Image:
	var img: Image = (Sigils.GLYPHS["suelo"] as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var usado: Rect2i = img.get_used_rect()
	var tam: Vector2 = Vector2(img.get_size())
	var centro: Vector2 = (Vector2(usado.position) + Vector2(usado.size) * 0.5) / tam
	var escala: float = (float(usado.size.y) / tam.y) / ALTO_RUNA      # uv del glifo por cada lado de trampa
	var n: int = N_SD
	var dentro := PackedByteArray()
	dentro.resize(n * n)
	for y in range(n):
		for x in range(n):
			var q := Vector2((float(x) + 0.5) / float(n) - 0.5, (float(y) + 0.5) / float(n) - 0.5)
			var uv: Vector2 = q * escala + centro
			dentro[y * n + x] = 1 if _alfa(img, uv * tam - Vector2(0.5, 0.5)) > 0.5 else 0
	var fuera_d: PackedFloat32Array = _distancias(dentro, n, 1)
	var dentro_d: PackedFloat32Array = _distancias(dentro, n, 0)
	var sd: Image = Image.create(n, n, false, Image.FORMAT_RF)
	for y in range(n):
		for x in range(n):
			var i: int = y * n + x
			var d: float = (fuera_d[i] - 0.5) if dentro[i] == 0 else -(dentro_d[i] - 0.5)
			sd.set_pixel(x, y, Color(d / float(n), 0.0, 0.0))
	return sd


static func _alfa(img: Image, p: Vector2) -> float:
	var x0: int = floori(p.x)
	var y0: int = floori(p.y)
	var f := Vector2(p.x - float(x0), p.y - float(y0))
	var v: Array = []
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var x: int = x0 + d.x
		var y: int = y0 + d.y
		v.append(img.get_pixel(x, y).a if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() else 0.0)
	return lerpf(lerpf(v[0], v[1], f.x), lerpf(v[2], v[3], f.x), f.y)


## Distancia (en píxeles) de cada píxel al más cercano con `dentro == objetivo` (dos pasadas, pasos 1 y √2).
static func _distancias(dentro: PackedByteArray, n: int, objetivo: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(n * n)
	for i in range(n * n):
		d[i] = 0.0 if dentro[i] == objetivo else 1.0e6
	for pasada in [1, -1]:
		for j in range(n):
			var y: int = j if pasada == 1 else n - 1 - j
			for k in range(n):
				var x: int = k if pasada == 1 else n - 1 - k
				var i: int = y * n + x
				var mejor: float = d[i]
				var xa: int = x - pasada
				var ya: int = y - pasada
				if xa >= 0 and xa < n:
					mejor = minf(mejor, d[y * n + xa] + 1.0)
				if ya >= 0 and ya < n:
					mejor = minf(mejor, d[ya * n + x] + 1.0)
					if xa >= 0 and xa < n:
						mejor = minf(mejor, d[ya * n + xa] + 1.4142)
					var xb: int = x + pasada
					if xb >= 0 and xb < n:
						mejor = minf(mejor, d[ya * n + xb] + 1.4142)
				d[i] = mejor
	return d
