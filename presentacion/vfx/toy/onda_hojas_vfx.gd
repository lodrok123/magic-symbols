class_name OndaHojas
extends Node3D

## ESTELA GIRATORIA DEL SELLO (27/12/2026; lámina del chamán, viñeta 3, «clava el bastón»): tres anillos de jirones modelados (velos translúcidos con hebras claras
## que corren por dentro), que giran alrededor del sello, con unas pocas hojas de verdad que vuelan con el giro volteándose (haz y envés). Sin disco en el suelo. Solo dibujo.
## API: `OndaHojas.crear(en, centro, radio, duracion = DURA)`; se libera solo. Señal `terminada`; `estado()`.
## `RunaSuelo3D.activar()` la cuelga de la runa (interruptor `RunaSuelo3D.HOJAS_AL_ACTIVAR`) con radio = 1,25 × el del sello: los anillos quedan a 1,3 · 1,7 · 2,1 veces el sello.

signal terminada

const Mallas := preload("res://presentacion/vfx/toy/natura_mallas.gd")
const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const DURA: float = 1.18                ## s (27/12/2026): la runa activa vive ~1,25 s
const T_EXPANDE: float = 0.45           ## s en los que los anillos se abren
const N_GRANDES: int = 7                ## hojas (27/12/2026: pocas)
const N_PEQUENAS: int = 0
## [radio (× radio), ancho (× el de la malla a radio 1,3 u), opacidad, giro rad/s, fase, malla]
const ANILLOS: Array = [[1.04, 1.25, 0.95, 1.5, 0.3, "jiron_a"], [1.36, 1.20, 0.80, 1.1, 2.2, "jiron_b"], [1.68, 1.10, 0.64, 0.8, 4.3, "jiron_c"]]

var radio: float = 1.6
var dura: float = DURA
var centro: Vector3 = Vector3.ZERO
var _t: float = 0.0
var _hojas: Array = []                  ## un MultiMesh por tipo de hoja
var _manchas: NaturalezaManchas = null
var _orb: Array = []                    ## {a, r, y, tam, w, gira, tipo}
var _jirones: Array = []                ## {n, m, anillo, desfase}
var _acum: float = 0.0


static func crear(en: Node, p_centro: Vector3, p_radio: float = 1.6, p_dura: float = DURA) -> OndaHojas:
	var o := OndaHojas.new()
	o.name = "OndaHojas"
	o.centro = p_centro
	o.radio = maxf(p_radio, 0.4)
	o.dura = maxf(p_dura, 0.5)
	en.add_child(o)
	return o


func _ready() -> void:
	global_position = centro
	var mh: ShaderMaterial = Paleta.material("pieza", {"por_instancia": true, "brillo": -0.08}, 3)
	for nombre in ["hoja_a", "hoja_b"]:
		var mi: MultiMeshInstance3D = Mallas.multi(nombre, N_GRANDES + N_PEQUENAS, mh)
		mi.name = "Hojas_" + nombre
		add_child(mi)
		_hojas.append(mi.multimesh)
	_manchas = NaturalezaManchas.new()
	add_child(_manchas)
	_manchas.montar(32, 0.5, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 27122026
	for i in N_GRANDES + N_PEQUENAS:
		var anillo: Array = ANILLOS[i % ANILLOS.size()]
		_orb.append({"a": float(i) * TAU / float(N_GRANDES + N_PEQUENAS) + rng.randf_range(-0.3, 0.3), "r": float(anillo[0]) * rng.randf_range(0.90, 1.08), "w": float(anillo[3]),
			"y": rng.randf_range(0.08, 0.34), "tam": rng.randf_range(0.32, 0.44), "gira": rng.randf_range(2.5, 5.0), "tipo": i % 2})
	for k in ANILLOS.size():
		var fila: Array = ANILLOS[k]
		for arco in 2:                                   # dos jirones enfrentados por anillo
			var m: ShaderMaterial = Paleta.material("jiron", {}, 1)
			var n: MeshInstance3D = Mallas.instancia(fila[5], m)
			n.name = "Jiron%d_%d" % [k, arco]
			add_child(n)
			_jirones.append({"n": n, "m": m, "anillo": k, "desfase": float(fila[4]) + PI * float(arco)})
	_pintar()


func _expansion() -> float:
	return 1.0 - pow(1.0 - clampf(_t / T_EXPANDE, 0.0, 1.0), 2.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= dura:
		terminada.emit()
		queue_free()
		return
	_acum += delta * 9.0
	while _acum >= 1.0 and _t < dura - 0.4:
		_acum -= 1.0
		var a: float = randf() * TAU
		var r: float = radio * _expansion() * randf_range(0.8, 1.7)
		_manchas.emitir(centro + Vector3(cos(a) * r, randf_range(0.05, 0.25), sin(a) * r), Vector3(0, randf_range(0.1, 0.35), 0), randf_range(0.25, 0.4), 0.032, 0.012,
			Paleta.CREMA, Paleta.HOJA, 0.9)
	_pintar()


func _pintar() -> void:
	var e: float = _expansion()
	var fin: float = smoothstep(dura - 0.5, dura, _t)
	for i in _orb.size():
		var d: Dictionary = _orb[i]
		var a: float = float(d["a"]) + float(d["w"]) * _t
		var r: float = radio * float(d["r"]) * lerpf(0.55, 1.0, e)
		var pos := Vector3(sin(a) * r, float(d["y"]) + 0.05 * sin(_t * 5.0 + float(i)), cos(a) * r)
		var eje := Vector3(cos(a), 0.14, -sin(a)).normalized()          # la punta, hacia donde gira
		var cara := Vector3(0.0, 1.0, 0.7)                                # el haz hacia la cámara del juego
		cara = (cara - eje * cara.dot(eje)).normalized()
		var plano := Basis(eje.cross(cara).normalized(), eje, cara)
		# volteándose sobre su nervio: enseña el haz y el envés
		var giro := Basis(Vector3.UP, sin(_t * float(d["gira"]) + float(i) * 2.1) * 1.25)
		var tam: float = float(d["tam"]) * maxf(e, 0.01) * maxf(1.0 - fin * fin, 0.01)     # al final se encogen, sin desmigarse
		for tipo in 2:
			var mm: MultiMesh = _hojas[tipo]
			if tipo != int(d["tipo"]):
				continue
			mm.set_instance_transform(i, Transform3D(plano * giro * Basis.from_scale(Vector3.ONE * tam), pos - eje * tam * 0.5))
			mm.set_instance_custom_data(i, Color(1.0, 0.0, 0.0, 0.0))
	for j in _jirones:
		var fila: Array = ANILLOS[int(j["anillo"])]
		var r2: float = radio * float(fila[0]) * lerpf(0.55, 1.0, e)
		var n: MeshInstance3D = j["n"]
		n.transform = Transform3D(Basis(Vector3.UP, float(j["desfase"]) + float(fila[3]) * _t) * Basis.from_scale(Vector3.ONE * r2), Vector3(0, 0.07, 0))
		var m: ShaderMaterial = j["m"]
		m.set_shader_parameter("ancho_k", clampf(1.35 * float(fila[1]) / maxf(r2, 0.1), 0.2, 1.2))
		m.set_shader_parameter("opacidad", float(fila[2]) * clampf(_t / 0.12, 0.0, 1.0))
		m.set_shader_parameter("erosion", smoothstep(dura - 0.55, dura, _t))


func estado() -> Dictionary:
	return {"t": _t, "radio": radio, "dura": dura, "hojas": _orb.size(), "expansion": _expansion()}
