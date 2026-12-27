extends "res://presentacion/vfx/toy/carga_gotas_toy.gd"

## CASTEO DEL HIELO (2/11/2026; el equivalente de carga_agua_toy.gd y carga_toy.gd). Lo que rodea a la mano mientras se carga el hechizo, sutil y SIN brillo (no hay halo, ni luz, ni aditivo):
##   · ESQUIRLAS pequeñas que aparecen en una esfera de ~0,6-1 m alrededor de la mano y CONVERGEN hacia el bloque de hielo que se va formando, en espiral y acelerando, girando sobre sí mismas.
##     Cuanto más avanza la carga, más esquirlas hay a la vez. Son un MultiMesh movido por la CPU: no cuentan como GPUParticles3D y son deterministas (hash) para medirlas con `estado_gotas()`.
##   · ÓRBITAS: tres cristales pequeños que giran alrededor de la mano y se van cerrando.
##   · ESCARCHA en el suelo bajo los pies: un disco blanco azulado que se extiende con la carga.
## Cuelga del nodo «Carga» de HieloToy (que no escala con la bola). HieloToy avisa cada fotograma con `poner(escala, progreso)`; `salir(t)` lo desvanece y se libera.

const HieloMallas = preload("res://presentacion/vfx/toy/hielo_mallas.gd")
const HieloEsquirlas = preload("res://presentacion/vfx/toy/hielo_esquirlas.gd")
const N_ORBITAS: int = 3

var _orb: MultiMeshInstance3D = null
var _suelo: MeshInstance3D = null


func montar(r_final: float, n_gotas: int, brillo: float = 1.0, radio_mult: float = 1.0, pies: Vector3 = Vector3(0, -0.7, 0.5)) -> void:
	_r_final = r_final
	_n = clampi(n_gotas, 0, MAX_GOTAS)
	_brillo = brillo
	_radio_mult = radio_mult
	_pies = pies
	_mm = HieloEsquirlas.crear_mm("Esquirlas", MAX_GOTAS)
	add_child(_mm)
	_orb = HieloMallas.crear_mm("Orbitas", N_ORBITAS, HieloMallas.cristal(6, 3.0), 0.7, 2)
	add_child(_orb)
	_suelo = HieloMallas.escarcha("Escarcha", 0.6, randf())
	_suelo.position = _pies
	add_child(_suelo)
	actualizar(0.0, 0.12, 0.0)


func actualizar(delta: float, escala: float, progreso: float) -> void:
	_t += delta
	_esc = escala
	_prog = progreso
	if not _avanzar_salida(delta):
		return
	var p: float = clampf(progreso, 0.0, 1.0)
	var k: float = _r_final / 0.4
	var mm: MultiMesh = _mm.multimesh
	var nv: int = n_visibles()
	for i in MAX_GOTAS:
		if i >= nv:
			HieloMallas.ocultar(mm, i)
			continue
		var e: Dictionary = _gotita(i, _t, p)
		var u: float = float(e["u"])
		var alfa: float = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.86, 1.0, u)) * _vida * 0.9 * clampf(_brillo, 0.0, 1.0)
		var tam: float = (0.07 + 0.05 * _hash(float(i) * 3.7)) * sqrt(k) * (1.0 - 0.35 * smoothstep(0.5, 1.0, u))
		var rot: Basis = Basis(Quaternion(Vector3.UP, e["mov"])) * Basis(Vector3.UP, _t * 4.0 + float(i))
		HieloEsquirlas.poner(mm, i, e["pos"], rot, tam, alfa, 0.35 + 0.5 * _hash(float(i) * 5.1))
	# órbitas: tres cristales pequeños girando alrededor de la mano, cada vez más cerca
	var mo: MultiMesh = _orb.multimesh
	var vis: float = smoothstep(0.05, 0.4, p) * _vida * clampf(_brillo, 0.0, 1.0)
	for j in N_ORBITAS:
		var ang: float = _t * lerpf(2.2, 4.2, p) + TAU * float(j) / float(N_ORBITAS)
		var rr: float = _r_final * lerpf(1.9, 1.35, p)
		var pos2: Vector3 = Vector3(cos(ang) * rr, sin(ang * 0.7 + float(j)) * rr * 0.35, sin(ang) * rr)
		var rot2: Basis = Basis(Vector3(0, 0, 1), -PI * 0.5 + 0.3 * sin(_t * 3.0 + float(j))) * Basis(Vector3.UP, -ang)
		HieloMallas.poner(mo, j, pos2, rot2, _r_final * 0.14, _r_final * 0.62, _r_final * 0.14, 0.5, 0.85 * vis, float(j) * 0.31)
	# escarcha bajo los pies: se extiende con la carga
	var d: float = _r_final * lerpf(2.2, 3.4, p) * 2.0
	_suelo.scale = Vector3(d, 1.0, d)
	var ms: ShaderMaterial = _suelo.material_override as ShaderMaterial
	ms.set_shader_parameter("u", smoothstep(0.0, 0.8, p))
	ms.set_shader_parameter("vida", smoothstep(0.0, 0.25, p) * _vida * clampf(_brillo, 0.0, 1.0) * 0.8)
