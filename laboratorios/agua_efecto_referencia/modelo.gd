extends RefCounted
## Parámetros y ondas propios del ensayo. La misma función alimenta la malla y
## las sondas: cambiar el material nunca cambia cantidades ni densidades.
const OLAS: Array[Vector4] = [Vector4(0.94, 0.34, 0.015, 4.8), Vector4(-0.3, 0.954, 0.009, 2.7), Vector4(0.6, -0.8, 0.004, 1.65)]
const VELOCIDADES = Vector3(1.25, 1.7, 2.1)
var tiempo: float = 0.0
var olas: bool = true

func altura_gradiente(p: Vector2) -> Vector3:
	if not olas: return Vector3.ZERO
	var resultado := Vector3.ZERO
	for i in OLAS.size():
		var o: Vector4 = OLAS[i]
		var k: float = TAU / o.w
		var fase: float = k * Vector2(o.x, o.y).dot(p) - tiempo * VELOCIDADES[i]
		resultado += Vector3(o.z * sin(fase), o.z * k * o.x * cos(fase), o.z * k * o.y * cos(fase))
	return resultado

static func crear_normal(semilla: int, tam: int = 256) -> ImageTexture:
	# Harmónicos periódicos enteros: la textura y su derivada cierran en ambos
	# bordes. No se utilizan texturas ni código extraídos del ejecutable.
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var armonicos: Array[Vector4] = []
	for i in range(14):
		var x: float = float(azar.randi_range(1, 10))
		var y: float = float(azar.randi_range(-9, 9))
		armonicos.append(Vector4(x, y, azar.randf() * TAU, 0.12 / sqrt(x*x+y*y)))
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	for y in tam:
		for x in tam:
			var pendiente := Vector2.ZERO
			var uv := Vector2(float(x), float(y)) / float(tam)
			for a in armonicos:
				var c: float = cos(TAU * Vector2(a.x, a.y).dot(uv) + a.z) * a.w
				pendiente += Vector2(a.x, a.y) * c
			var n := Vector3(-pendiente.x, -pendiente.y, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x*0.5+0.5, n.y*0.5+0.5, n.z*0.5+0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func perfil(id: int) -> Dictionary:
	var p := {"absorcion": Vector3(0.42, 0.075, 0.035), "tinte": Color(0.025,0.17,0.25), "turbidez": 0.0, "rugosidad": 0.055, "micro": 0.18}
	if id == 1:
		p.absorcion = Vector3(0.09,0.045,0.025)
		p.tinte = Color(0.035,0.1,0.13)
	elif id == 2:
		p.absorcion = Vector3(0.9,0.68,1.15)
		p.tinte = Color(0.21,0.24,0.13)
		p.turbidez = 0.6
		p.rugosidad = 0.16
	return p
