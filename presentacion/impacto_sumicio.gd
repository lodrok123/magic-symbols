extends Node2D
## Impacto local dibujado en la posición del contacto. No modifica la cámara ni el reloj.
const TINTA := Color("28172f")
const PAPEL := Color("fff9da")
const COLORES := {
	"espada": Color("85e6ff"), "dagas": Color("ff645a"), "flecha": Color("ffbc50"),
	"veneno": Color("acff68"), "maza": Color("ff9445"), "fuego": Color("ff732e"),
	"agua": Color("4fdfff"), "hielo": Color("99edff"), "rayo": Color("ffe963"),
	"viento": Color("77ffd5"), "tierra": Color("ffc083")
}

var centro: Vector3
var direccion: Vector3
var tipo: String
var color: Color
var fuerza: float
var nivel: int
var edad := 0.0
var duracion: float
var completo: bool
var dibujado := false


func iniciar(blanco: Node3D, punto: Vector3, dir: Vector3, estilo: String, fraccion: float, intenso: bool) -> void:
	centro = punto
	direccion = dir.normalized()
	tipo = estilo
	color = COLORES.get(tipo, Color("ffd66c"))
	fuerza = clampf(fraccion / 0.30, 0.0, 1.0)
	nivel = 2 if fraccion >= 0.30 else (1 if fraccion >= 0.15 else 0)
	completo = intenso
	duracion = (0.13 + 0.13 * fuerza) * (1.0 if completo else 0.78)
	z_index = 32
	blanco.get_parent().add_child(self)
	_proyectar()


func _proyectar() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(centro):
		queue_free()
		return
	position = cam.unproject_position(centro)
	var eje := cam.unproject_position(centro + direccion) - position
	rotation = eje.angle() if eje.length_squared() > 0.01 else -0.5
	var unidad := position.distance_to(cam.unproject_position(centro + cam.global_basis.x))
	scale = Vector2.ONE * unidad * (0.29 + 0.34 * fuerza) * (1.0 if completo else 0.78)


func _process(delta: float) -> void:
	if dibujado:
		edad += delta
	if edad >= duracion or not is_visible_in_tree():
		queue_free()
		return
	_proyectar()
	queue_redraw()


func _punta(a: Vector2, b: Vector2, ancho: float, tono: Color) -> void:
	var centro_trazo := a.lerp(b, 0.32)
	var lado := (b - a).normalized().orthogonal() * ancho
	draw_colored_polygon(PackedVector2Array([a, centro_trazo + lado, b, centro_trazo - lado]), tono)


func _draw() -> void:
	dibujado = true
	var t := edad / duracion
	var avance := 1.0 - pow(1.0 - t, 3.0)
	var opacidad := 1.0 - smoothstep(0.30, 1.0, t)
	var tinta := Color(TINTA, opacidad)
	var pigmento := Color(color, opacidad)
	var luz := Color(PAPEL, opacidad)
	# Silueta de tinta durante el contacto. Sin destello de pantalla ni inversión global.
	if completo and fuerza >= 0.30 and edad < 0.035 + nivel * 0.009:
		var estrella := PackedVector2Array()
		for i in 16:
			var r := 0.24 if i % 2 else ((1.0 + 0.38 * fuerza) if i % 4 == 0 else 0.73)
			estrella.append(Vector2.from_angle(i * PI / 8.0 + 0.19) * r * Vector2(1.13, 0.71))
		draw_colored_polygon(estrella, tinta)
		draw_colored_polygon(Transform2D(0.0, Vector2.ZERO).scaled(Vector2.ONE * 0.69) * estrella, luz)
	# Corte afilado, doble estocada, flecha o golpe contundente.
	var eje := Vector2.from_angle(-0.74 if tipo == "espada" else 0.0)
	var largo := 1.48 if tipo in ["espada", "flecha", "dagas"] else 0.78
	var trazos := 2 if tipo == "dagas" else (0 if tipo == "veneno" else 1)
	for k in trazos:
		var offset := eje.orthogonal() * (0.15 if k == 1 else -0.15) if tipo == "dagas" else Vector2.ZERO
		var a := offset + eje * largo * (-0.88 + 1.9 * avance)
		var b := offset + eje * largo * (1.04 + 0.38 * avance)
		_punta(a, b, 0.15 * (1.0 - t), tinta)
		_punta(a, b, 0.11 * (1.0 - t), pigmento)
		_punta(a, b, 0.052 * (1.0 - t), luz)
	var cantidad := (6 if completo else 4) + nivel * 3
	for i in cantidad:
		var angulo := TAU * float(i) / cantidad + 0.27 + 0.16 * sin(i * 7.3)
		var d := Vector2.from_angle(angulo)
		var distancia := (0.36 + avance * (0.73 + 0.21 * sin(i * 3.7))) * (1.0 + 0.18 * d.x)
		var p := d * distancia + Vector2(0.25 * avance, t * t * 0.33)
		var cola := p - d * (0.45 - 0.33 * t)
		if tipo == "veneno":
			draw_circle(p, 0.17 * (1.0 - t), tinta)
			draw_circle(p, 0.13 * (1.0 - t), pigmento)
			draw_circle(p - Vector2.ONE * 0.025, 0.046 * (1.0 - t), luz)
		else:
			_punta(cola, p, 0.064 * (1.0 - t), tinta)
			_punta(cola, p, 0.042 * (1.0 - t), luz if i % 3 == 0 else pigmento)
	if nivel > 0:
		for i in 3:
			var angulo := i * TAU / 3.0 + 0.35 + t * 0.48
			draw_arc(Vector2.ZERO, 0.28 + 0.78 * avance, angulo, angulo + 1.09, 14, pigmento, 0.052 * (1.0 - t), true)
