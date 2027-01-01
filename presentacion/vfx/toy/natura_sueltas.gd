extends Node3D
## HOJAS SUELTAS DEL ESCUDO (27/12/2026): hojas modeladas que se sueltan, giran enseñando haz y envés, caen meciéndose, se quedan en el suelo y se deshacen. Las que van con
## fuego se queman en rojo-naranja. Viven en el mundo (top_level). `emitir(pos, vel, vida, tam, quemada)` · `vivas()` · `suelo_y`.

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")

var suelo_y: float = -1.0e9
var _mm: Array = []
var _s: Array = []
var _cursor: int = 0


func montar(n: int) -> void:
	top_level = true
	transform = Transform3D.IDENTITY
	var m: ShaderMaterial = Paleta.material("pieza", {"por_instancia": true})
	for nombre in ["hoja_a", "hoja_c"]:
		var mi: MultiMeshInstance3D = Mallas.multi(nombre, n, m)
		add_child(mi)
		_mm.append(mi.multimesh)
	_s.clear()
	for i in n:
		_s.append({"vivo": false})


func vivas() -> int:
	var k: int = 0
	for d in _s:
		if bool(d["vivo"]):
			k += 1
	return k


func emitir(pos: Vector3, vel: Vector3, vida: float, tam: float, quemada: bool = false) -> void:
	for k in _s.size():
		var j: int = (_cursor + k) % _s.size()
		if bool((_s[j] as Dictionary)["vivo"]):
			continue
		_cursor = (j + 1) % _s.size()
		_s[j] = {"vivo": true, "pos": pos, "vel": vel, "edad": 0.0, "vida": maxf(vida, 0.05), "tam": tam, "quemada": quemada, "tipo": 1 if randf() < 0.3 else 0,
			"rot": Basis.from_euler(Vector3(randf_range(-1.2, 0.2), randf() * TAU, randf() * TAU)), "giro": Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)).normalized() * randf_range(3.0, 6.5),
			"fase": randf() * TAU}
		return


func _process(delta: float) -> void:
	for i in _s.size():
		var d: Dictionary = _s[i]
		if not bool(d["vivo"]):
			continue
		d["edad"] = float(d["edad"]) + delta
		var u: float = float(d["edad"]) / float(d["vida"])
		if u >= 1.0:
			d["vivo"] = false
			for mm in _mm:
				Mallas.ocultar(mm, i)
			continue
		var v: Vector3 = d["vel"]
		v.y = maxf(v.y - 2.4 * delta, -1.0)
		v.x = lerpf(v.x, 0.0, clampf(1.7 * delta, 0.0, 1.0))
		v.z = lerpf(v.z, 0.0, clampf(1.7 * delta, 0.0, 1.0))
		var f: float = float(d["fase"]) + float(d["edad"]) * 4.5
		var p: Vector3 = (d["pos"] as Vector3) + (v + Vector3(sin(f), 0, cos(f * 0.8)) * 0.28) * delta
		if p.y <= suelo_y + 0.03:
			p = Vector3((d["pos"] as Vector3).x, suelo_y + 0.03, (d["pos"] as Vector3).z)
			v = Vector3.ZERO
			d["rot"] = Basis(Vector3.UP, float(d["fase"])) * Basis(Vector3.RIGHT, -PI * 0.5)
		else:
			var g: Vector3 = d["giro"]
			d["rot"] = (Basis(g.normalized(), g.length() * delta) * (d["rot"] as Basis)).orthonormalized()
		d["vel"] = v
		d["pos"] = p
		var tam: float = float(d["tam"]) * smoothstep(0.0, 0.06, u)
		var rot: Basis = d["rot"]
		var mm: MultiMesh = _mm[int(d["tipo"])]
		mm.set_instance_transform(i, Transform3D(rot * Basis.from_scale(Vector3.ONE * tam), p - rot.y * tam * 0.5))
		var quema: float = smoothstep(0.0, 0.9, u) if bool(d["quemada"]) else 0.0
		mm.set_instance_custom_data(i, Color(1.0, 0.0, smoothstep(0.68, 1.0, u), quema))
