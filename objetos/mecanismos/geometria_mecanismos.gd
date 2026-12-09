extends RefCounted
## Geometría auxiliar de los conjuntos; la física no depende de las mallas.

## 8/12 · Tonos de las piezas de unión, tomados de los atlas de los modelos de ruinas (pilar_guia, balsa, poste_brazo, polea): piedra clara
## con musgo, madera parda y hierro gris mate. Un metal puro sin reflejos que mirar salía NEGRO en la revisión (travesaño, válvula, postes).
const TONO_PIEDRA: Color = Color(0.47, 0.46, 0.44)
const TONO_MADERA: Color = Color(0.41, 0.28, 0.17)
const TONO_HIERRO: Color = Color(0.31, 0.32, 0.34)
const TONO_BRONCE: Color = Color(0.55, 0.38, 0.22)

static var _comunes: Dictionary = {}


static func material(color: Color, metal: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75 if metal else 0.9
	m.metallic = 0.12 if metal else 0.0
	return m


## Materiales comunes (uno por familia, compartidos): «piedra», «madera», «hierro» o «bronce».
static func comun(familia: String) -> StandardMaterial3D:
	if _comunes.has(familia) and is_instance_valid(_comunes[familia]):
		return _comunes[familia]
	var m: StandardMaterial3D
	match familia:
		"piedra":
			m = material(TONO_PIEDRA)
			m.roughness = 0.95
		"madera":
			m = material(TONO_MADERA)
		"bronce":
			m = material(TONO_BRONCE, true)
		_:
			m = material(TONO_HIERRO, true)
	if familia != "bronce":
		# Textura propia de pocos píxeles (sillares, tablas, hierro picado), proyectada en triplanar: las cajas no se estiran y se leen como ruinas.
		m.albedo_texture = _textura(familia)
		m.albedo_color = Color.WHITE          # el tono ya está en la textura
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (0.8 if familia == "piedra" else 1.2)
	_comunes[familia] = m
	return m


const LADO_TEXTURA: int = 128

static func _textura(familia: String) -> ImageTexture:
	var img := Image.create(LADO_TEXTURA, LADO_TEXTURA, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(familia)
	var tonos: Array = []
	for i in range(64):
		tonos.append(rng.randf_range(-0.07, 0.07))
	for y in range(LADO_TEXTURA):
		for x in range(LADO_TEXTURA):
			var v: float = rng.randf_range(-0.025, 0.025)
			var c: Color
			match familia:
				"piedra":
					# Sillares de 64 × 32 px, las hiladas desplazadas media pieza; junta oscura de 2 px y algo de musgo en el borde de arriba.
					var fila: int = y / 32
					var xx: int = (x + (32 if fila % 2 == 1 else 0)) % LADO_TEXTURA
					var junta: bool = (y % 32) < 2 or (xx % 64) < 2
					var t: float = float(tonos[(fila * 2 + xx / 64) % 64])
					c = Color(TONO_PIEDRA.r + t + v, TONO_PIEDRA.g + t + v, TONO_PIEDRA.b + t + v)
					if junta:
						c = c.darkened(0.35)
					elif (y % 32) < 7 and tonos[(fila + xx / 64 * 3) % 64] > 0.03:
						c = c.lerp(Color(0.43, 0.5, 0.25), 0.35)
				"madera":
					# Tablas verticales de 32 px con veta y una junta oscura.
					var tabla: int = x / 32
					var t2: float = float(tonos[tabla % 64])
					var veta: float = 0.06 * sin(float(x) * 1.9 + float(tonos[(y / 16) % 64]) * 40.0)
					c = Color(TONO_MADERA.r + t2 + veta + v, TONO_MADERA.g + t2 + veta + v, TONO_MADERA.b + t2 + veta + v)
					if (x % 32) < 2:
						c = c.darkened(0.4)
				_:
					var t3: float = float(tonos[(x / 8 + y / 8 * 3) % 64]) * 0.6
					c = Color(TONO_HIERRO.r + t3 + v * 2.0, TONO_HIERRO.g + t3 + v * 2.0, TONO_HIERRO.b + t3 + v * 2.0)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func caja(padre: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	m.position = pos
	padre.add_child(m)
	return m


## 8/12 · CAJÓN DEL RASTRILLO: la hoja de una reja SUBE más que el marco (la carrera es de 1,50 m) y asomaba por encima del dintel como un
## cartel flotante. Este cajón de piedra, sobre el dintel y algo más ancho y fondo que la hoja, la esconde mientras sube (los modelos no se tocan).
## `centro` es el punto del suelo bajo el marco, en coordenadas de `padre`; `y_dintel` la altura de arriba del marco, `y_tope` la de lo más alto que llega la hoja.
const ALTO_MARCO_REJA: float = 2.4          ## alto del marco de la reja modelada (PiezaPuzle3D: «reja» 2,2 × 2,4 × 0,42)
const ANCHO_CAJON: float = 1.62             ## la hoja mide 1,33: sobra algo a cada lado
const FONDO_CAJON: float = 0.34             ## algo más que la hoja (0,10) y menos que el marco (0,42)

static func cajon_rastrillo(padre: Node3D, centro: Vector3, y_dintel: float, y_tope: float) -> Node3D:
	var cajon := Node3D.new()
	cajon.name = "CajonRastrillo"
	padre.add_child(cajon)
	cajon.position = centro
	var alto: float = maxf(y_tope - y_dintel, 0.1)
	caja(cajon, Vector3(ANCHO_CAJON, alto, FONDO_CAJON), Vector3(0, y_dintel + alto * 0.5, 0), comun("piedra"))
	caja(cajon, Vector3(ANCHO_CAJON + 0.14, 0.12, FONDO_CAJON + 0.1), Vector3(0, y_tope + 0.06, 0), comun("piedra"))     # remate
	caja(cajon, Vector3(ANCHO_CAJON + 0.08, 0.1, FONDO_CAJON + 0.06), Vector3(0, y_dintel + 0.05, 0), comun("piedra"))  # arranque sobre el dintel
	return cajon


static func tubo(padre: Node3D, a: Vector3, b: Vector3, radio: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = 1.0
	c.radial_segments = 12
	m.mesh = c
	m.material_override = mat
	padre.add_child(m)
	colocar_tubo(m, a, b)
	return m


static func colocar_tubo(m: Node3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	m.visible = d.length() > 0.001
	if not m.visible:
		return
	var y: Vector3 = d.normalized()
	var x: Vector3 = Vector3.UP.cross(y)
	if x.length_squared() < 0.001:
		x = Vector3.RIGHT
	x = x.normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3(1, d.length(), 1)), (a + b) * 0.5)


static func cuerda(puntos: PackedVector3Array, radio: float = 0.025) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, puntos.size()):
		var a: Vector3 = puntos[i - 1]
		var b: Vector3 = puntos[i]
		var d: Vector3 = (b - a).normalized()
		var x: Vector3 = d.cross(Vector3.FORWARD).normalized()
		if x.length_squared() < 0.001:
			x = Vector3.RIGHT
		var z: Vector3 = x.cross(d).normalized()
		for j in range(8):
			var n0: Vector3 = x * cos(TAU * j / 8.0) + z * sin(TAU * j / 8.0)
			var n1: Vector3 = x * cos(TAU * (j + 1) / 8.0) + z * sin(TAU * (j + 1) / 8.0)
			for par in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				st.set_normal(par[1])
				st.add_vertex((par[0] as Vector3) + (par[1] as Vector3) * radio)
	return st.commit()


## Rueda Meshy centrada por su garganta medida, sin escalar su soporte.
## El eje X del GLB pasa al Z del conjunto. La cuerda corre en el plano XY.
static func polea(padre: Node3D, centro: Vector3, radio: float, mat: Material, modelos: bool = true) -> Node3D:
	var portador := Node3D.new()
	portador.name = "Polea"
	padre.add_child(portador)
	portador.position = centro
	if modelos and AcueductoMeshy.hay("polea"):
		var modelo: Node3D = AcueductoMeshy.pieza("polea")
		var rueda: Node3D = modelo.find_child("rueda", true, false) as Node3D
		if rueda != null:
			var k: float = (radio - 0.025) / float(AcueductoMeshy.m("polea").garganta_radio)
			var base := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * k)
			var fijo := Node3D.new()
			fijo.name = "SoportePoleaMeshy"
			fijo.set_meta("soporte_polea", true)
			padre.add_child(fijo)
			fijo.transform = Transform3D(base, centro - base * AcueductoMeshy.v3(AcueductoMeshy.m("polea").rueda_centro))
			fijo.add_child(modelo)
			# Solo se separa la RUEDA. El soporte conserva su transformación;
			# girarlo con el portador hacía rotar también el marco de la polea.
			rueda.owner = null
			rueda.reparent(portador, true)
			return portador
		modelo.free()
	# Mismo radio efectivo si faltan los modelos, con radios visibles para leer el giro.
	var rueda_falsa := Node3D.new()
	portador.add_child(rueda_falsa)
	for i in range(6):
		var a: float = TAU * float(i) / 6.0
		var r := caja(rueda_falsa, Vector3(radio * 1.8, 0.035, 0.05), Vector3.ZERO, mat)
		r.rotation.z = a
	return portador


## Conducto de cobre con ventana longitudinal para inspeccionar el caudal.
## Se conserva el espesor de la pared; no se pinta agua sobre la superficie.
static func tuberia(padre: Node3D, a: Vector3, b: Vector3, radio: float, mat: Material) -> void:
	var eje: Vector3 = (b - a).normalized()
	var frente: Vector3 = Vector3(0, 0.4, 1)
	var u: Vector3 = (frente - eje * frente.dot(eje)).normalized()
	var v: Vector3 = eje.cross(u).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(18):
		var t0: float = lerpf(0.85, TAU - 0.85, float(j) / 18.0)
		var t1: float = lerpf(0.85, TAU - 0.85, float(j + 1) / 18.0)
		var n0: Vector3 = u * cos(t0) + v * sin(t0)
		var n1: Vector3 = u * cos(t1) + v * sin(t1)
		for r in [radio, radio + 0.035]:
			for par in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				st.set_normal(par[1])
				st.add_vertex((par[0] as Vector3) + (par[1] as Vector3) * float(r))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	padre.add_child(mi)
