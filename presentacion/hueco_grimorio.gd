class_name HuecoGrimorio
extends RefCounted
## 26/12/2026 (Pablo: «el tercer hueco de glifo es la recompensa del elemental; un cofre legendario con una animación acorde de que aparezca en el grimorio»).
## El dibujo de los huecos de glifo para la ceremonia del cofre (`CeremoniaCofre3D.hueco`) y su lámina: el círculo del conjuro con los huecos que ya hay, el trazo
## del nuevo y el engarce de oro que encaja en él. Todo en una caja de 1 × 1 con la y hacia abajo, como las guías de los glifos; los huecos van en los mismos
## ángulos que en el libro (`Grimorio.dir_corona`). Se pinta por código: el engarce no tiene arte propio.

const R_CIRCULO := 0.47                  ## el círculo del conjuro
const R_CORONA := 0.315                  ## a qué distancia del centro van los huecos
const R_HUECO := 0.115
const R_NUCLEO := 0.12
const R_HALO := 0.21                     ## el destello al encajar
const R_SELLO := 0.36                    ## el círculo del sello de la página, cuando lo que se escribe es un sello
const TINTA := Color(0.20, 0.11, 0.035)
const ORO := Color(0.86, 0.60, 0.16)
const ORO_CLARO := Color(1.0, 0.88, 0.48)
const LADO_PX := 384
const ORDINALES: Array = ["", "Primer", "Segundo", "Tercer", "Cuarto", "Quinto", "Sexto"]

static var _cache: Dictionary = {}


## «Tercer hueco de glifo».
static func nombre(n: int) -> String:
	return "%s hueco de glifo" % (ORDINALES[n] if n >= 1 and n < ORDINALES.size() else "Nuevo")


## Centro del hueco `n` (1 = el primero).
static func centro(n: int) -> Vector2:
	return Vector2(0.5, 0.5) + Grimorio.dir_corona(n - 1) * R_CORONA


## El trazo del hueco `n`, para `LibroCeremonia3D.escribir`: una vuelta entera desde arriba.
static func guia(n: int) -> Array:
	var linea := PackedVector2Array()
	for k in 33:
		var a: float = -PI / 2.0 + TAU * float(k) / 32.0
		linea.append(centro(n) + Vector2(cos(a), sin(a)) * R_HUECO)
	return [linea]


## El círculo del conjuro con `n` huecos ya engarzados.
static func circulo(n: int) -> Texture2D:
	var clave: String = "circulo_%d" % n
	if not _cache.has(clave):
		_cache[clave] = _pintar(func(p: Vector2) -> Color:
			var d: float = p.distance_to(Vector2(0.5, 0.5))
			var c := Color(TINTA, maxf(_aro(d, R_CIRCULO, 0.007), maxf(_aro(d, R_CIRCULO - 0.02, 0.003), _aro(d, R_NUCLEO, 0.005))))
			for i in range(1, n + 1):
				c = _encima(c, _engarce((p - centro(i)) / R_HUECO))
			return c)
	return _cache[clave]


## El círculo del conjuro sin huecos, con el círculo del sello en el centro: donde ella dibuja un sello nuevo.
static func circulo_sello() -> Texture2D:
	if not _cache.has("circulo_sello"):
		_cache["circulo_sello"] = _pintar(func(p: Vector2) -> Color:
			var d: float = p.distance_to(Vector2(0.5, 0.5))
			return Color(TINTA, maxf(_aro(d, R_CIRCULO, 0.007), maxf(_aro(d, R_CIRCULO - 0.02, 0.003), _aro(d, R_SELLO, 0.005)))))
	return _cache["circulo_sello"]


## El engarce solo (lo que sube del cofre y acaba en la página).
static func engarce() -> Texture2D:
	if not _cache.has("engarce"):
		_cache["engarce"] = _pintar(func(p: Vector2) -> Color: return _engarce((p - Vector2(0.5, 0.5)) * 2.0))
	return _cache["engarce"]


static func halo() -> Texture2D:
	if not _cache.has("halo"):
		_cache["halo"] = _pintar(func(p: Vector2) -> Color:
			return Color(ORO_CLARO.lightened(0.4), pow(clampf(1.0 - p.distance_to(Vector2(0.5, 0.5)) * 2.0, 0.0, 1.0), 0.8)))
	return _cache["halo"]


## Un aro de oro con cuatro uñas y el centro vacío, donde irá el glifo. `q` = distancia al centro en radios.
static func _engarce(q: Vector2) -> Color:
	var d: float = q.length()
	if d > 1.0:
		return Color(ORO, 0.0)
	var a: float = _aro(d, 0.80, 0.11)
	var una: float = fposmod(q.angle() - PI / 4.0 + PI / 8.0, PI / 2.0) - PI / 8.0          # las uñas, en las diagonales
	a = maxf(a, (1.0 - smoothstep(0.10, 0.15, absf(una))) * _aro(d, 0.80, 0.19))
	var luz: float = clampf(0.5 - q.normalized().dot(Vector2(0.6, 0.8)) * 0.5, 0.0, 1.0)      # la luz viene de arriba a la izquierda
	var c := ORO.lerp(ORO_CLARO, luz * smoothstep(0.92, 0.72, d))
	return Color(c, maxf(a, 0.16 * (1.0 - smoothstep(0.66, 0.72, d))))


static func _aro(d: float, r: float, medio: float) -> float:
	return 1.0 - smoothstep(medio, medio + 0.006, absf(d - r))


static func _encima(abajo: Color, arriba: Color) -> Color:
	return abajo.blend(arriba) if arriba.a > 0.0 else abajo


static func _pintar(f: Callable) -> Texture2D:
	var img := Image.create(LADO_PX, LADO_PX, true, Image.FORMAT_RGBA8)
	for y in LADO_PX:
		for x in LADO_PX:
			img.set_pixel(x, y, f.call(Vector2((x + 0.5) / LADO_PX, (y + 0.5) / LADO_PX)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
