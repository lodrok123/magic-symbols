class_name LlamaOrbeDruida
extends Node3D

## LLAMA DEL ORBE DEL DRUIDA (27/12/2026; láminas del druida, viñetas 2, 4 y 5): un orbe lima del tamaño del orbe del bastón con cuatro lenguas rizadas hacia arriba. Pequeña: no tapa la cara.
## API: `LlamaOrbeDruida.crear(en)`; se coloca en la cima del bastón (la mueve quien la usa) y dura hasta que se libera. Solo dibujo: no toca `BloquesVfx.crear_veneno_chaman`.
## El orbe del chamán no lleva llama (se queda blanco perla).

const RADIO_ORBE: float = 0.055        ## u (27/12/2026)
const ALTO_LLAMA: float = 0.12         ## u por encima del orbe (27/12/2026)
## [desplazamiento de lado (u), alto (× ALTO_LLAMA), ancho (u), rizo (u), fase]
const LENGUAS: Array = [[0.000, 1.00, 0.056, 0.026, 0.0], [-0.044, 0.74, 0.042, 0.026, 2.1], [0.046, 0.82, 0.042, 0.026, 4.0], [0.014, 0.55, 0.034, 0.020, 5.4]]
const LIMA: Color = Color(0.62, 0.95, 0.08)
const LIMA_CLARO: Color = Color(0.92, 1.0, 0.45)
const VERDE_PUNTA: Color = Color(0.22, 0.62, 0.02)

var _t: float = 0.0
var _malla: MeshInstance3D = null


static func crear(en: Node) -> LlamaOrbeDruida:
	var l := LlamaOrbeDruida.new()
	l.name = "LlamaOrbeDruida"
	en.add_child(l)
	return l


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 4
	_malla = MeshInstance3D.new()
	_malla.name = "Llama"
	_malla.material_override = m
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla.top_level = true
	add_child(_malla)
	var luz := OmniLight3D.new()
	luz.light_color = LIMA
	luz.light_energy = 0.5
	luz.omni_range = 0.9
	luz.shadow_enabled = false
	add_child(luz)
	_dibujar()


func _process(delta: float) -> void:
	_t += delta
	_dibujar()


func _dibujar() -> void:
	if _malla == null or not is_inside_tree():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var bc: Basis = cam.global_basis if cam != null else Basis.IDENTITY
	var x: Vector3 = bc.x
	var y: Vector3 = bc.y
	_malla.global_transform = Transform3D(Basis.IDENTITY, global_position)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_disco(im, x, y, Vector3.ZERO, RADIO_ORBE * 2.4, Color(LIMA.r, LIMA.g, LIMA.b, 0.45), Color(LIMA.r, LIMA.g, LIMA.b, 0.0))
	var n: int = 10
	for l in LENGUAS:
		var alto: float = ALTO_LLAMA * float(l[1]) * (0.92 + 0.08 * sin(_t * 11.0 + float(l[4])))
		var ant: Array = []
		for i in n + 1:
			var u: float = float(i) / float(n)
			var rizo: float = sin(u * 5.2 - _t * 8.0 + float(l[4])) * float(l[3]) * u
			var c: Vector3 = x * (float(l[0]) * (1.0 + 0.5 * u) + rizo) + y * (RADIO_ORBE * 0.5 + u * (alto + RADIO_ORBE * 0.5))
			var w: float = float(l[2]) * 0.5 * pow(1.0 - u, 0.8) * (0.7 + 0.3 * sin(PI * u))
			var col: Color = LIMA.lerp(VERDE_PUNTA, smoothstep(0.35, 1.0, u))
			col.a = 0.92 - 0.35 * u
			var act: Array = [c - x * w, c + x * w, col]
			if not ant.is_empty():
				for v in [[ant[0], ant[2]], [ant[1], ant[2]], [act[1], act[2]], [ant[0], ant[2]], [act[1], act[2]], [act[0], act[2]]]:
					im.surface_set_color(v[1])
					im.surface_add_vertex(v[0])
			ant = act
	# el orbe, delante de las lenguas: borde lima y corazón claro
	var z: Vector3 = bc.z * 0.01
	_disco(im, x, y, z, RADIO_ORBE, LIMA, Color(0.36, 0.72, 0.03, 1.0))
	_disco(im, x, y, z * 1.5, RADIO_ORBE * 0.62, LIMA_CLARO, LIMA)
	_disco(im, x, y, z * 2.0 - x * 0.016 + y * 0.018, RADIO_ORBE * 0.24, Color(1.0, 1.0, 0.88, 1.0), Color(1.0, 1.0, 0.88, 0.0))
	im.surface_end()
	_malla.mesh = im


func _disco(im: ImmediateMesh, x: Vector3, y: Vector3, c: Vector3, r: float, centro: Color, borde: Color) -> void:
	for i in 20:
		var a0: float = TAU * float(i) / 20.0
		var a1: float = TAU * float(i + 1) / 20.0
		im.surface_set_color(centro)
		im.surface_add_vertex(c)
		im.surface_set_color(borde)
		im.surface_add_vertex(c + (x * cos(a0) + y * sin(a0)) * r)
		im.surface_add_vertex(c + (x * cos(a1) + y * sin(a1)) * r)
