extends Node3D
## BROTES DEL CHAMÁN (27/12/2026): helechos, brotes, zarcillos rastreros y florecillas que BROTAN del suelo de la raíz a la punta, escalonados, y al acabar se marchitan y se
## encogen hacia el suelo. Solo dibujo; se libera solo. El origen del nodo es el centro (en el suelo); las piezas van en local.
##   sello(en, centro, radio)  → en el borde del sello al clavar el bastón
##   pies(en, alto)            → a los pies del aliado curado (hijo de la cura, la sigue)
##   rotos(en, radio)          → el ritual se rompe: brotes que se parten y caen

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")

## Alrededor del sello: [pieza, ángulo (grados; 0 = hacia la cámara, 90 = este), distancia (× radio), tamaño (u con radio 1,9), retraso s, giro propio (grados)]
## Poco y bien puesto: nada alto delante, y el rombo y el chamán quedan libres.
const SELLO: Array = [
	["helecho", 112.0, 1.04, 0.62, 0.00, 0.0], ["helecho", 126.0, 1.07, 0.44, 0.08, 40.0], ["helecho", 101.0, 1.08, 0.34, 0.14, -50.0],
	["helecho", 246.0, 1.04, 0.66, 0.05, 0.0], ["helecho", 232.0, 1.08, 0.42, 0.13, -45.0], ["helecho", 260.0, 1.07, 0.36, 0.20, 48.0],
	["helecho", 168.0, 1.05, 0.50, 0.10, -20.0], ["helecho", 190.0, 1.07, 0.38, 0.18, 30.0],
	["brote", 62.0, 1.05, 0.34, 0.06, 20.0], ["brote", 298.0, 1.05, 0.30, 0.12, -20.0], ["brote", 146.0, 1.09, 0.27, 0.22, 70.0], ["brote", 210.0, 1.09, 0.25, 0.26, -60.0],
	["brote", 34.0, 1.04, 0.20, 0.18, 0.0], ["brote", 327.0, 1.04, 0.22, 0.24, 30.0],
	["flor", 75.0, 1.10, 0.17, 0.30, 0.0], ["flor", 280.0, 1.11, 0.15, 0.34, 40.0], ["flor", 156.0, 1.13, 0.13, 0.38, 80.0],
]
## Zarcillos rastreros sobre el propio borde: [ángulo, retraso s]
const RASTREROS: Array = [[80.0, 0.04], [292.0, 0.10]]
## A los pies del curado: igual que SELLO pero con distancia y tamaño en veces su alto.
const PIES: Array = [
	["brote_curvo", 112.0, 0.24, 0.30, 0.00, 0.0], ["brote_curvo", 140.0, 0.30, 0.17, 0.09, 30.0], ["brote_curvo", 236.0, 0.28, 0.23, 0.04, -20.0],
	["brote_curvo", 305.0, 0.22, 0.15, 0.13, 25.0], ["brote_curvo", 62.0, 0.30, 0.19, 0.07, -35.0], ["brote_curvo", 195.0, 0.24, 0.34, 0.02, 40.0],
	["brote_curvo", 268.0, 0.34, 0.26, 0.10, 20.0], ["flor", 38.0, 0.40, 0.12, 0.20, 0.0], ["flor", 322.0, 0.36, 0.09, 0.27, 0.0],
]
const T_CRECE: float = 0.42

var dura: float = 1.95
var t_marchita: float = 1.20
var _t: float = 0.0
var _piezas: Array = []          ## {n: MeshInstance3D, m: ShaderMaterial, tam, retraso, tipo, base: Basis, vuela: Vector3, vel: Vector3}
var _roto: bool = false


static func sello(en: Node, centro: Vector3, radio: float) -> Node3D:
	var b: Node3D = load("res://presentacion/vfx/toy/natura_brotes_vfx.gd").new()
	b.name = "NaturaBrotes"
	en.add_child(b)
	b.global_position = centro
	var k: float = clampf(radio / 1.9, 0.5, 1.4)
	for d in SELLO:
		b._pieza(d[0], float(d[1]), float(d[2]) * radio, float(d[3]) * k, 0.22 + float(d[4]), float(d[5]))
	for r in RASTREROS:
		b._rastrero(float(r[0]), radio * 1.02, 0.14 + float(r[1]))
	b._avanzar()
	return b


static func pies(en: Node, alto: float) -> Node3D:
	var b: Node3D = load("res://presentacion/vfx/toy/natura_brotes_vfx.gd").new()
	b.name = "NaturaBrotes"
	b.dura = 1.24
	b.t_marchita = 0.86
	en.add_child(b)
	for d in PIES:
		b._pieza(d[0], float(d[1]), float(d[2]) * alto, float(d[3]) * alto, float(d[4]), float(d[5]))
	b._avanzar()
	return b


static func rotos(en: Node, radio: float) -> Node3D:
	var b: Node3D = load("res://presentacion/vfx/toy/natura_brotes_vfx.gd").new()
	b.name = "NaturaBrotesRotos"
	b.dura = 0.7
	b.t_marchita = 0.12
	b._roto = true
	en.add_child(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2712
	for i in 9:
		var a: float = float(i) / 9.0 * 360.0 + rng.randf_range(-18.0, 18.0)
		var tipo: String = "brote" if i % 3 == 0 else ("hoja_a" if i % 3 == 1 else "hoja_c")
		b._pieza(tipo, a, radio * rng.randf_range(0.95, 1.1), (0.21 if tipo == "brote" else 0.15) * rng.randf_range(0.8, 1.15), 0.0, rng.randf_range(-90.0, 90.0))
		var p: Dictionary = b._piezas.back()
		var fuera := Vector3(sin(deg_to_rad(a)), 0.0, cos(deg_to_rad(a)))
		p["vel"] = fuera * rng.randf_range(0.5, 1.1) + Vector3(0, rng.randf_range(0.9, 1.7), 0)
		p["gira"] = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(4.0, 9.0)
	b._avanzar()
	return b


func _pieza(tipo: String, ang: float, dist: float, tam: float, retraso: float, giro: float) -> void:
	var m: ShaderMaterial = Paleta.material("pieza", {"crece": 0.0, "brillo": -0.14})
	var n: MeshInstance3D = Mallas.instancia(tipo, m)
	var a: float = deg_to_rad(ang)
	var fuera := Vector3(sin(a), 0.0, cos(a))
	# el helecho se arquea hacia +X: se vuelve hacia fuera del círculo (con su giro propio)
	var base: Basis = Basis(Vector3.UP, a - PI * 0.5 + deg_to_rad(giro)) if tipo == "helecho" or tipo == "brote_curvo" else Basis(Vector3.UP, deg_to_rad(giro))
	if tipo == "flor":
		base = Basis(Vector3.RIGHT, 0.45) * base                       # la cara algo vuelta a la cámara
	add_child(n)
	n.position = fuera * dist + (Vector3(0, tam * 0.42, 0) if tipo == "flor" else Vector3(0, 0.02, 0))
	_piezas.append({"n": n, "m": m, "tam": tam, "retraso": retraso, "tipo": tipo, "base": base, "vel": Vector3.ZERO, "gira": Vector3.ZERO})


## El zarcillo rastrero es un arco de radio 1: se escala entero (sin deformar) para que caiga sobre el borde.
func _rastrero(ang: float, radio: float, retraso: float) -> void:
	var m: ShaderMaterial = Paleta.material("pieza", {"crece": 0.0, "brillo": -0.14})
	var n: MeshInstance3D = Mallas.instancia("zarcillo_rastrero", m)
	var base := Basis(Vector3.UP, deg_to_rad(ang))
	add_child(n)
	n.position = Vector3(0, 0.02, 0)
	_piezas.append({"n": n, "m": m, "tam": radio, "retraso": retraso, "tipo": "rastrero", "base": base, "vel": Vector3.ZERO, "gira": Vector3.ZERO})


func _process(delta: float) -> void:
	_t += delta
	if _t >= dura:
		queue_free()
		return
	if _roto:
		for p in _piezas:
			var v: Vector3 = p["vel"]
			v.y -= 5.5 * delta
			var n: Node3D = p["n"]
			n.position += v * delta
			if n.position.y < 0.03:
				n.position.y = 0.03
				v = Vector3.ZERO
				p["gira"] = Vector3.ZERO
			p["vel"] = v
			var g: Vector3 = p["gira"]
			if g.length() > 0.01:
				p["base"] = Basis(g.normalized(), g.length() * delta) * (p["base"] as Basis)
	_avanzar()


func _avanzar() -> void:
	for p in _piezas:
		var n: MeshInstance3D = p["n"]
		var m: ShaderMaterial = p["m"]
		var tipo: String = p["tipo"]
		var u: float = 1.0 if _roto else clampf((_t - float(p["retraso"])) / T_CRECE, 0.0, 1.0)
		var sale: float = 1.0 - pow(1.0 - u, 2.2)
		var marcha: float = clampf((_t - t_marchita - float(p["retraso"]) * 0.3) / maxf(dura - t_marchita - 0.15, 0.1), 0.0, 1.0)
		var tam: float = float(p["tam"])
		if tipo != "rastrero":
			tam *= (0.45 + 0.55 * sale + 0.10 * sin(u * PI)) * (1.0 - 0.70 * smoothstep(0.35, 1.0, marcha))
		var vaiven := Basis(Vector3.FORWARD, 0.05 * sin(_t * 2.6 + tam * 9.0) * sale)
		n.basis = vaiven * (p["base"] as Basis) * Basis.from_scale(Vector3.ONE * maxf(tam, 0.001))
		n.visible = u > 0.0
		m.set_shader_parameter("crece", 1.0 if _roto else sale)
		m.set_shader_parameter("marchito", 0.0 if tipo == "rastrero" else smoothstep(0.0, 0.75, marcha))
		m.set_shader_parameter("erosion", smoothstep(0.78, 1.0, marcha))
		if tipo == "helecho":
			_desenrollar(n, sale * (1.0 - 0.6 * smoothstep(0.0, 0.8, marcha)))


## El helecho: cayado cerrado (0) → medio (0,5) → abierto (1), con las formas modeladas.
func _desenrollar(n: MeshInstance3D, a: float) -> void:
	var cayado: int = n.find_blend_shape_by_name("cayado")
	var medio: int = n.find_blend_shape_by_name("medio")
	if cayado < 0 or medio < 0:
		return
	n.set_blend_shape_value(cayado, clampf(1.0 - a * 2.0, 0.0, 1.0))
	n.set_blend_shape_value(medio, clampf(1.0 - absf(a * 2.0 - 1.0), 0.0, 1.0))


func estado() -> Dictionary:
	return {"t": _t, "piezas": _piezas.size(), "roto": _roto}
