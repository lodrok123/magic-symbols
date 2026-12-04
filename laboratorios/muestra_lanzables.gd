extends Node3D
## Bocetos VFX deterministas para revisión. No aplica daño, estados ni consume objetos.
## El mismo tiempo produce la misma pose, tanto en el laboratorio como en las capturas.

const IDS: Array[String] = ["bulbo_luz", "bomba_resina", "bola_helada", "fruto_chispa", "bomba_humo", "tarro_baba", "cebo_miel", "odre_rocio", "piedra_repique", "ovillo_raices", "saquito_vendaval", "semilla_imantada"]
const NOMBRES: Array[String] = ["Bulbo de luz", "Bomba de resina", "Bola helada", "Fruto chispa", "Bomba de humo", "Tarro de baba", "Cebo de miel", "Odre de rocío", "Piedra de repique", "Ovillo de raíces", "Saquito de vendaval", "Semilla imantada"]
const NOTAS: Array[String] = ["Luz cálida · esporas en suspensión", "Destello · lenguas de fuego · brasas", "Escarcha radial · agujas de hielo", "Arcos eléctricos · pulsos breves", "Nube expansiva · disipación suave", "Salpicadura viscosa · burbujas", "Miel ámbar · aroma en espiral", "Gotas · ondas · superficie mojada", "Ondas sonoras · núcleo resonante", "Zarcillos que envuelven un objetivo", "Ráfaga espiral · hojas desplazadas", "Campo pulsante · limaduras atraídas"]
var piezas: Array[Dictionary] = []
var vuelo: MeshInstance3D
var automatico: bool = true
var reloj: float = 0.0
var id: String


func preparar_base(objeto: String) -> void:
	id = objeto
	var color: Color = Objetos.color(id)
	vuelo = bola(Vector3.ZERO, Vector3.ONE * 0.12, color, 1.5)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(8, 8)
	suelo.mesh = plano
	suelo.material_override = material(Color("455349"))
	suelo.position.y = -0.045
	add_child(suelo)
	# Disco neutro de referencia para leer el tamaño del impacto.
	disco(Vector3(0, -0.02, 0), 1.65, Color("526353"))


func preparar(objeto: String) -> void:
	preparar_base(objeto)
	match id:
		"bulbo_luz":
			registrar(bola(Vector3(0, 0.22, 0), Vector3.ONE * 0.16, Color("fff5b5"), 3), "nucleo")
			particulas(18, Color("ffe895"), "orbita")
			for j in 3: registrar(aro(0.3 + j * 0.25, Color("e5d487")), "pulso", j * 0.22)
		"bomba_resina":
			for j in 9:
				var a: float = j * TAU / 9
				var p := Vector3(sin(a) * 0.48, 0.02, cos(a) * 0.48)
				var n := punta(p, 0.23, 1.0 + sin(j * 3.1) * 0.2, Color("f48230"))
				registrar(n, "llama", float(j))
				registrar(punta(p, 0.14, 0.6, Color("ffe08a")), "llama", float(j))
			registrar(bola(Vector3(0, 0.28, 0), Vector3(0.42, 0.45, 0.42), Color("ffe08a"), 2.0), "flash")
			particulas(24, Color("ffb346"), "brasa")
		"bola_helada":
			registrar(disco(Vector3(0, 0.015, 0), 1.15, Color("91cbd6")), "placa")
			for j in 12:
				var a: float = TAU * j / 12
				var n := punta(Vector3(sin(a) * 0.75, 0.05, cos(a) * 0.75), 0.11, 0.55 + 0.2 * sin(j * 3.1), Color("bdeff5"))
				n.rotation = Vector3(cos(a) * 0.5, a, -sin(a) * 0.5)
				registrar(n, "cristal", float(j) * 0.015)
			particulas(18, Color("d2fbff"), "esquirla")
		"fruto_chispa":
			for j in 7:
				var a: float = j * TAU / 7
				var previo := Vector3(0, 0.2, 0)
				for k in range(1, 6):
					var p := Vector3(sin(a) * k * 0.24 + sin(k * 5.7 + j) * 0.13, 0.15 + absf(sin(k * 2.1 + j)) * 0.4, cos(a) * k * 0.24)
					registrar(trazo(previo, p, 0.022, Color("fff397"), 2), "rayo", float(j) * 0.07)
					previo = p
			registrar(bola(Vector3(0, 0.16, 0), Vector3.ONE * 0.2, Color("fffbd7"), 3), "flash")
		"bomba_humo":
			for j in 14:
				var a: float = j * 2.4
				var n := bola(Vector3(sin(a) * 0.7, 0.35 + (j % 4) * 0.2, cos(a) * 0.7), Vector3.ONE * (0.42 + (j % 3) * 0.09), Color("89909b"))
				var m: StandardMaterial3D = n.material_override as StandardMaterial3D
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.78
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				registrar(n, "humo", float(j))
		"tarro_baba":
			for j in 8:
				var a: float = j * 2.4
				registrar(disco(Vector3(sin(a) * 0.62, 0.01 + j * 0.002, cos(a) * 0.62), 0.5, Color("82a93d")), "charco")
			particulas(16, Color("b4d65a"), "gota")
			for j in 6: registrar(bola(Vector3(sin(j * 2.4) * 0.65, 0.06, cos(j * 2.4) * 0.65), Vector3.ONE * 0.13, Color("c1df70")), "burbuja", float(j))
		"cebo_miel":
			registrar(disco(Vector3(0, 0.01, 0), 0.45, Color("bb7829")), "charco")
			for j in 7: registrar(bola(Vector3(sin(j * 2.4) * 0.23, 0.14, cos(j * 2.4) * 0.23), Vector3.ONE * 0.14, Color("e9b44c")), "nucleo")
			particulas(14, Color("ffe1a0"), "aroma")
		"odre_rocio":
			registrar(disco(Vector3(0, 0.008, 0), 1.2, Color("477c8a")), "charco")
			particulas(30, Color("9be4ef"), "gota")
			for j in 3: registrar(aro(0.5, Color("bcf0f5")), "onda", j * 0.19)
		"piedra_repique":
			registrar(bola(Vector3(0, 0.16, 0), Vector3(0.22, 0.18, 0.2), Color("b8a8d5"), 0.5), "nucleo")
			for j in 4:
				var n := aro(0.5, Color("d1bee8"))
				n.rotation.x = PI / 2
				n.position.y = 0.38
				registrar(n, "onda", j * 0.24)
		"ovillo_raices":
			var objetivo := bola(Vector3(0, 0.52, 0), Vector3(0.25, 0.52, 0.25), Color("8c8b80"))
			objetivo.mesh = CapsuleMesh.new()
			objetivo.scale = Vector3(0.5, 0.65, 0.5)
			for j in 5:
				var previo := Vector3(sin(j * TAU / 5) * 1.2, 0.025, cos(j * TAU / 5) * 1.2)
				for k in range(1, 13):
					var u: float = k / 12.0
					var a: float = j * TAU / 5 + u * 4.2
					var r: float = lerpf(1.2, 0.3, minf(u * 1.7, 1))
					var p := Vector3(sin(a) * r, maxf(0.02, (u - 0.35) * 1.6), cos(a) * r)
					registrar(trazo(previo, p, 0.033, Color("68884a")), "raiz", u * 0.6)
					previo = p
		"saquito_vendaval":
			for j in 3:
				var previo := Vector3.ZERO
				for k in 32:
					var u: float = k / 31.0
					var a: float = u * TAU * 1.5 + j * TAU / 3
					var p := Vector3(sin(a) * (0.2 + u), 0.1 + u * 0.8, cos(a) * (0.2 + u))
					if k > 0: registrar(trazo(previo, p, 0.015, Color("d0ece1"), 0.4), "viento", float(j))
					previo = p
			particulas(16, Color("a5c67d"), "hoja")
		"semilla_imantada":
			registrar(bola(Vector3(0, 0.14, 0), Vector3(0.15, 0.2, 0.15), Color("a39cce"), 1), "nucleo")
			for j in 3: registrar(aro(0.4 + j * 0.32, Color("a09bd1")), "pulso", j * 0.3)
			particulas(22, Color("bbc0ce"), "limadura")
	mostrar_tiempo(0)


func material(col: Color, brillo: float = 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.75
	if brillo > 0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = brillo
	return m


func bola(p: Vector3, tam: Vector3, col: Color, brillo: float = 0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1
	m.height = 2
	m.radial_segments = 12
	m.rings = 6
	return malla(m, p, tam, col, brillo)


func malla(mesh: Mesh, p: Vector3, tam: Vector3, col: Color, brillo: float = 0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = p
	n.scale = tam
	n.material_override = material(col, brillo)
	add_child(n)
	return n


func disco(p: Vector3, radio: float, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radio
	m.bottom_radius = radio
	m.height = 0.025
	m.radial_segments = 40
	return malla(m, p, Vector3.ONE, col)


func aro(radio: float, col: Color) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = radio - 0.012
	m.outer_radius = radio + 0.012
	m.rings = 40
	m.ring_segments = 6
	return malla(m, Vector3(0, 0.04, 0), Vector3.ONE, col, 0.6)


func punta(p: Vector3, radio: float, alto: float, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0
	m.bottom_radius = radio
	m.height = alto
	m.radial_segments = 5
	return malla(m, p + Vector3.UP * alto * 0.5, Vector3.ONE, col, 0.25)


func trazo(a: Vector3, b: Vector3, ancho: float, col: Color, brillo: float = 0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = ancho
	m.bottom_radius = ancho
	m.height = a.distance_to(b)
	m.radial_segments = 5
	var n := malla(m, (a + b) * 0.5, Vector3.ONE, col, brillo)
	var eje: Vector3 = (b - a).normalized()
	var lateral: Vector3 = eje.cross(Vector3.RIGHT).normalized()
	if lateral.length() < 0.01: lateral = eje.cross(Vector3.FORWARD).normalized()
	n.basis = Basis(lateral, eje, lateral.cross(eje)).orthonormalized()
	return n


func registrar(n: MeshInstance3D, modo: String, semilla: float = 0) -> void:
	piezas.append({"n":n, "modo":modo, "s":semilla, "p":n.position, "tam":n.scale, "base":n.basis})


func particulas(cantidad: int, col: Color, modo: String) -> void:
	for j in cantidad:
		var tam := Vector3.ONE * (0.035 + (j % 3) * 0.015)
		if modo == "hoja": tam = Vector3(0.035, 0.015, 0.12)
		if modo == "limadura": tam = Vector3(0.025, 0.025, 0.08)
		registrar(bola(Vector3.ZERO, tam, col, 0.6 if modo != "hoja" else 0), modo, float(j))


func _process(delta: float) -> void:
	if automatico:
		reloj = fmod(reloj + delta, 4.0)
		mostrar_tiempo(reloj)


func mostrar_tiempo(t: float) -> void:
	var edad: float = t - 0.8
	vuelo.visible = t < 0.8
	var u: float = clampf(t / 0.8, 0, 1)
	vuelo.position = Vector3(-1.8 * (1 - u), 0.15 + 4 * 1.25 * u * (1-u), 0.6 * (1-u))
	for d in piezas:
		var n: MeshInstance3D = d.n
		var s: float = d.s
		var a: float = s * 2.39996
		n.visible = edad >= 0
		if edad < 0: continue
		n.position = d.p
		n.basis = d.base
		var crece: float = clampf(edad / 0.2, 0.001, 1)
		var desvanece: float = clampf((3.15 - edad) / 0.6, 0.001, 1)
		var k: float = crece * desvanece
		match String(d.modo):
			"nucleo": k *= 1.0 + 0.06 * sin(edad * 5)
			"flash": k = maxf(0.001, 1.0 - edad / 0.35) * (1 + edad * 3)
			"llama":
				k = maxf(0.001, 1.0 - edad / 1.2)
				n.position.y += edad * 0.7
				n.scale = d.tam * Vector3(k, k * (1.2 + sin(edad * 14 + s) * 0.3), k)
				continue
			"placa", "cristal": k = clampf((edad - s) * 5, 0.001, 1) * desvanece
			"rayo": n.visible = edad < 0.9 and sin((edad + s) * 32) > -0.2
			"humo":
				n.position += Vector3(sin(s) * edad * 0.06, edad * 0.12, 0)
				k = clampf(edad * 3, 0.001, 1) * (1 + edad * 0.15) * desvanece
			"charco": k = clampf(edad * 3, 0.001, 1) * desvanece
			"burbuja":
				k *= 0.5 + 0.5 * sin(edad * 4 + s)
				n.position.y += 0.1 * k
			"pulso", "onda":
				var fase: float = fmod(maxf(0, edad - s), 1.4) / 1.4
				n.visible = edad > s
				k = (0.4 + fase * 2.3) * desvanece
				var m: StandardMaterial3D = n.material_override as StandardMaterial3D
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = (1 - fase) * 0.8
			"raiz": k = clampf((edad - s) * 5, 0.001, 1) * desvanece
			"viento":
				n.position = (Basis(Vector3.UP, edad * 2.0) * Vector3(d.p))
				n.basis = Basis(Vector3.UP, edad * 2.0) * Basis(d.base)
				k *= clampf(1.5 - edad, 0.001, 1)
			"orbita": n.position = Vector3(sin(a + edad) * 0.7, 0.35 + fmod(s * 0.17 + edad * 0.2, 1), cos(a + edad) * 0.7)
			"aroma":
				var h: float = fmod(s * 0.2 + edad * 0.45, 1.3)
				n.position = Vector3(sin(a + h * 3) * (0.2 + h * 0.4), 0.2 + h, cos(a + h * 3) * (0.2 + h * 0.4))
			"limadura":
				var r: float = maxf(0.15, 1.4 - fmod(edad * 0.65 + s * 0.07, 1.3))
				n.position = Vector3(sin(a) * r, 0.1, cos(a) * r)
			"hoja": n.position = Vector3(sin(a + edad * 5) * 1.2, 0.2 + fmod(s * 0.1 + edad * 0.7, 1.4), cos(a + edad * 5) * 1.2)
			"gota", "brasa", "esquirla":
				var v: float = 0.7 + fmod(s * 0.37, 0.9)
				n.position = Vector3(sin(a) * edad * v, maxf(0.04, 0.12 + edad * 2.5 - edad * edad * 3.2), cos(a) * edad * v)
				k *= clampf(1.2 - edad, 0.001, 1)
		n.scale = Vector3(d.tam) * maxf(0.001, k)
