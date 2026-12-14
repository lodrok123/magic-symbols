extends Node3D
## MAQUETA GRIS del pueblo de Terra Fina (12/12/2026). NO es un nivel: bloques y bultos para decidir si «el titán envuelve el pueblo»
## se lee. Lámina: docs/conceptos/terra_fina_pueblo/lamina_2026-12-12.webp.
## Idea: el titán se sienta al norte y abraza el pueblo. Antebrazos = laderas este y oeste (con casas-cueva), manos junto al río con los
## dedos haciendo de puerta, tres terrazas (0, +1, +2), castillo arriba bajo el pecho, cascada desde la axila oeste.
##   Mover: WASD · Vistas: 1 cámara A (A4) · 2 cámara del juego (orto) · 3 mirador · 4 planta · 5 como la lámina
## Ejes: +Z es el sur (por donde se entra), x=0 el eje del titán. Unidades del juego (casilla = 2,3 u).

const S: float = 2.3
const H: float = 1.5                       ## alto de un nivel de terraza (aproximado, solo para la maqueta)
const Z_T1: float = 8.0                    ## cara sur de la terraza +1
const Z_T2: float = -8.0                   ## cara sur de la terraza +2
const Z_FONDO: float = -24.0
const Z_PUERTA: float = 30.0               ## los dedos
const Z_RIO: float = 37.0
const X_LADO: float = 26.0                 ## cara interior de los antebrazos
const ESCALERA: float = 2.3                ## medio ancho de la escalera central
const LARGO_ESC: float = 4.0

const MUSGO: Color = Color(0.33, 0.44, 0.20)
const ROCA: Color = Color(0.42, 0.40, 0.37)
const PIEDRA: Color = Color(0.62, 0.60, 0.56)
const SUELO: Color = Color(0.50, 0.56, 0.36)
const CASA: Color = Color(0.70, 0.62, 0.50)
const HUECO: Color = Color(0.16, 0.13, 0.11)
const TEJA: Color = Color(0.72, 0.36, 0.22)
const MADERA: Color = Color(0.45, 0.31, 0.20)
const AGUA: Color = Color(0.30, 0.55, 0.75)

## El titán: [nombre, centro, radios, giro (°), musgo arriba (0-1)]. Simétrico en x lo que lleva «true».
const TITAN: Array = [
	["vientre", Vector3(0, 13, -40), Vector3(20, 13, 13), Vector3.ZERO, false],
	["pecho", Vector3(0, 30, -46), Vector3(24, 17, 14), Vector3(-12, 0, 0), false],
	["cuello", Vector3(0, 46, -44), Vector3(7, 6, 7), Vector3.ZERO, false],
	["cabeza", Vector3(0, 54, -38), Vector3(10, 11, 10), Vector3(20, 0, 0), false],
	["hombro", Vector3(27, 38, -44), Vector3(9, 9, 10), Vector3.ZERO, true],
	["brazo", Vector3(35, 25, -33), Vector3(6.5, 6.5, 15), Vector3(50, -15, 0), true],
	["codo", Vector3(38, 10, -20), Vector3(8, 8, 8), Vector3.ZERO, true],
	["antebrazo", Vector3(34, 6, 4), Vector3(7.5, 7, 25), Vector3(0, 6, 0), true],
	["mano", Vector3(25, 3.2, 30), Vector3(8, 3.4, 7), Vector3.ZERO, true],
	["dedo1", Vector3(14, 2.2, 26.5), Vector3(5.5, 1.9, 1.6), Vector3.ZERO, true],
	["dedo2", Vector3(13, 2.3, 30), Vector3(6, 2.0, 1.7), Vector3.ZERO, true],
	["dedo3", Vector3(14, 2.2, 33.5), Vector3(5.5, 1.9, 1.6), Vector3.ZERO, true],
	["pulgar", Vector3(20, 2.4, 22), Vector3(1.9, 1.9, 4.2), Vector3(0, 20, 0), true],
]

var heroe: MeshInstance3D = null
var cam: Camera3D = null
var vista: int = 1


func _ready() -> void:
	_entorno()
	_terreno()
	_titan()
	_pueblo()
	_agua()
	heroe = _caja(self, Vector3(0, 0.6, Z_RIO + 5.0), Vector3(0.5, 1.2, 0.5), Color(0.15, 0.55, 0.2))
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 500.0
	add_child(cam)
	cam.current = true
	poner(1, heroe.position)


func _process(delta: float) -> void:
	var d := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): d.z -= 1.0
	if Input.is_key_pressed(KEY_S): d.z += 1.0
	if Input.is_key_pressed(KEY_A): d.x -= 1.0
	if Input.is_key_pressed(KEY_D): d.x += 1.0
	if d != Vector3.ZERO:
		var p: Vector3 = heroe.position + d.normalized() * 5.0 * delta
		p.x = clampf(p.x, -X_LADO + 1.0, X_LADO - 1.0)
		p.z = clampf(p.z, Z_FONDO + 6.0, Z_RIO + 10.0)
		heroe.position = p
	heroe.position.y = alto_en(heroe.position.x, heroe.position.z) + 0.6
	_colocar_camara()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k: int = (ev as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_5:
			vista = k - KEY_1 + 1
			_colocar_camara()


## Altura del suelo: terrazas con una escalera central entre cada una.
func alto_en(x: float, z: float) -> float:
	var en_esc: bool = absf(x) <= ESCALERA
	if z >= Z_T1 + (LARGO_ESC if en_esc else 0.0):
		return 0.0
	if z >= Z_T1:
		return H * (Z_T1 + LARGO_ESC - z) / LARGO_ESC
	if z >= Z_T2 + (LARGO_ESC if en_esc else 0.0):
		return H
	if z >= Z_T2:
		return H + H * (Z_T2 + LARGO_ESC - z) / LARGO_ESC
	return 2.0 * H


## Lo usan las teclas y las capturas: pone la vista y, si se da, lleva al héroe.
func poner(v: int, pos_heroe: Variant = null) -> void:
	vista = v
	if pos_heroe != null:
		var p: Vector3 = pos_heroe
		heroe.position = Vector3(p.x, alto_en(p.x, p.z) + 0.6, p.z)
	_colocar_camara()


func _colocar_camara() -> void:
	if cam == null:
		return
	var foco: Vector3 = heroe.position + Vector3(0, 0.4, 0)
	match vista:
		1:      # cámara A4: perspectiva, 55°, 36° sobre la horizontal, a 7 u, mirando al norte
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 55.0
			var e: float = deg_to_rad(36.0)
			cam.position = foco + Vector3(0, sin(e), cos(e)) * 7.0
			cam.look_at(foco + Vector3(0, 0, -1.2), Vector3.UP)
		2:      # cámara del juego: ortográfica, 30° sobre el suelo
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 14.0
			var e2: float = deg_to_rad(30.0)
			cam.position = foco + Vector3(0, sin(e2), cos(e2)) * 60.0
			cam.look_at(foco, Vector3.UP)
		3:      # mirador: todo el abrazo desde el sur
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 50.0
			cam.position = Vector3(0, 55, 120)
			cam.look_at(Vector3(0, 20, -10), Vector3.UP)
		4:      # planta
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 120.0
			cam.position = Vector3(0, 200, 0)
			cam.rotation_degrees = Vector3(-90, 0, 0)
		5:      # como la lámina: desde el camino, abajo a la izquierda
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 55.0
			cam.position = Vector3(-22, 12, 78)
			cam.look_at(Vector3(4, 24, -20), Vector3.UP)


func _entorno() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.80, 0.89, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.95, 1.0)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_color = Color(1, 0.96, 0.88)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 400.0
	add_child(sol)


func _terreno() -> void:
	_caja(self, Vector3(0, -0.5, 20), Vector3(260, 1.0, 260), SUELO)
	# terrazas (+1 y +2), de lado a lado entre los antebrazos, con el hueco de la escalera relleno por los peldaños
	_caja(self, Vector3(0, H * 0.5, (Z_T1 + Z_FONDO) * 0.5), Vector3(X_LADO * 2.0 + 6.0, H, Z_T1 - Z_FONDO), PIEDRA)
	_caja(self, Vector3(0, H * 1.5, (Z_T2 + Z_FONDO) * 0.5), Vector3(X_LADO * 2.0 + 6.0, H, Z_T2 - Z_FONDO), PIEDRA)
	for base in [[Z_T1, 0.0], [Z_T2, H]]:
		for i in 4:
			var alto: float = H * (4 - i) / 4.0
			_caja(self, Vector3(0, float(base[1]) + alto * 0.5, float(base[0]) + 0.5 + i), Vector3(ESCALERA * 2.0, alto, 1.0), Color(0.72, 0.70, 0.66))
	# camino empedrado: del puente a la escalera
	_caja(self, Vector3(0, 0.03, (Z_T1 + LARGO_ESC + Z_RIO + 12.0) * 0.5), Vector3(3.2, 0.06, Z_RIO + 12.0 - Z_T1 - LARGO_ESC), Color(0.66, 0.63, 0.58))


func _titan() -> void:
	var raiz := Node3D.new()
	raiz.name = "Titan"
	add_child(raiz)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var n: int = 0
	for t in TITAN:
		for sx in ([1.0, -1.0] if t[4] else [1.0]):
			var c: Vector3 = t[1]
			var g: Vector3 = t[3]
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [t[0], "e" if sx > 0.0 else "o"]
			mi.mesh = Titan3D.malla_blob(t[2], 40 + n, 0.12, 36, MUSGO, ROCA)
			mi.material_override = mat
			mi.position = Vector3(c.x * sx, c.y, c.z)
			mi.rotation_degrees = Vector3(g.x, g.y * sx, g.z * sx)
			raiz.add_child(mi)
			n += 1
	# la máscara de entrelazado: una losa clara inclinada hacia el pueblo
	var m := MeshInstance3D.new()
	m.name = "mascara"
	m.mesh = Titan3D.malla_blob(Vector3(8.5, 3.0, 9.5), 99, 0.2, 36, Color(0.78, 0.76, 0.70), Color(0.70, 0.68, 0.62))
	m.material_override = mat
	m.position = Vector3(0, 52, -29.5)
	m.rotation_degrees = Vector3(70, 0, 0)
	raiz.add_child(m)


func _pueblo() -> void:
	# casas-cueva en las caras de las terrazas (miran al sur)
	for fila in [[Z_T1, 0.0], [Z_T2, H]]:
		var k: int = 0
		for x in [-21.0, -14.5, -8.0, 8.0, 14.5, 21.0]:
			_casa_cueva(Vector3(x, float(fila[1]), float(fila[0])), 0.0, k % 2 == 0)
			k += 1
	# casas-cueva excavadas en los antebrazos (miran hacia dentro), en la plaza baja
	for z in [13.0, 19.0]:
		_casa_cueva(Vector3(-X_LADO, 0, z), 90.0, z > 15.0)
		_casa_cueva(Vector3(X_LADO, 0, z), -90.0, z < 15.0)
	# castillo arriba, bajo el pecho
	var y2: float = 2.0 * H
	_caja(self, Vector3(0, y2 + 2.5, -19), Vector3(20, 5, 3), PIEDRA)
	_caja(self, Vector3(0, y2 + 1.6, -17.4), Vector3(3, 3.2, 0.3), HUECO)
	for sx in [-1.0, 1.0]:
		_caja(self, Vector3(sx * 6.0, y2 + 4.5, -20), Vector3(4, 9, 4), PIEDRA)
		_tejado(Vector3(sx * 6.0, y2 + 10.2, -20), 3.4, 2.6)
		_caja(self, Vector3(sx * 3.2, y2 + 3.0, -17.4), Vector3(0.9, 2.2, 0.1), Color(0.65, 0.16, 0.14))     # estandartes
	# huertos en la plaza baja, al este
	for i in 3:
		_caja(self, Vector3(12.0 + i * 4.0, 0.2, 24.5), Vector3(3.0, 0.4, 2.2), Color(0.30, 0.42, 0.18))
	# puente de tres ojos sobre el río
	_caja(self, Vector3(0, 0.9, Z_RIO), Vector3(3.6, 0.5, 9.0), PIEDRA)
	for sx in [-1.0, 1.0]:
		_caja(self, Vector3(sx * 1.7, 1.4, Z_RIO), Vector3(0.3, 0.6, 9.0), PIEDRA)
	for kz in [-3.0, 0.0, 3.0]:
		_caja(self, Vector3(0, 0.3, Z_RIO + kz * 0.5 * 2.0), Vector3(3.4, 1.0, 0.8), ROCA)


## Arco de sillería en la cara de un muro con hueco oscuro; `balcon` añade el balcón de madera con tejadillo.
func _casa_cueva(pie: Vector3, giro: float, balcon: bool) -> void:
	var n := Node3D.new()
	n.position = pie
	n.rotation_degrees = Vector3(0, giro, 0)
	add_child(n)
	_caja(n, Vector3(0, 1.3, 0.25), Vector3(4.2, 2.6, 0.5), CASA)
	_caja(n, Vector3(0, 0.9, 0.52), Vector3(1.4, 1.8, 0.1), HUECO)
	if balcon:
		_caja(n, Vector3(0, 2.3, 1.0), Vector3(3.6, 0.2, 1.4), MADERA)
		_caja(n, Vector3(0, 3.5, 0.9), Vector3(4.4, 0.25, 2.0), TEJA)


func _tejado(pos: Vector3, radio: float, alto: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radio
	c.height = alto
	c.radial_segments = 4
	mi.mesh = c
	mi.material_override = _mat(TEJA)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, 45, 0)
	add_child(mi)


func _agua() -> void:
	_caja(self, Vector3(0, 0.05, Z_RIO), Vector3(260, 0.1, 6.0), AGUA)                          # el río, por fuera de las manos
	_caja(self, Vector3(-24, 14, -27), Vector3(3.0, 22.0, 0.6), AGUA)                           # cascada desde la axila oeste
	_caja(self, Vector3(-22, 2.0 * H + 0.05, -20), Vector3(7.0, 0.1, 6.0), AGUA)                # poza de arriba
	_caja(self, Vector3(-24.5, 2.0 * H + 0.04, -12.5), Vector3(1.6, 0.1, 9.0), AGUA)            # regato que baja por el lado oeste
	_caja(self, Vector3(-24.5, H + 0.04, 0), Vector3(1.6, 0.1, 16.0), AGUA)
	_caja(self, Vector3(-24.5, 0.04, 22.5), Vector3(1.6, 0.1, 29.0), AGUA)                      # y sale bajo la mano oeste al río


func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m


func _caja(padre: Node, pos: Vector3, tam: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = _mat(col)
	mi.position = pos
	padre.add_child(mi)
	return mi
