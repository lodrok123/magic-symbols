extends Node
## SALA DE PRUEBA DE LAS PIEZAS DE CUEVA DE MESHY (31/12/2026). Viste la galería de los gatopedros de la Cueva de Terra Fina con los muros de
## la hoja «cueva_piezas». La tecla X alterna entre los muros de ahora y los nuevos.
##
## REGLA: el modo solo cambia lo VISIBLE. Las rocas de ahora se esconden pero conservan su cuerpo y sus casillas; las piezas nuevas no tienen
## cuerpo. Andar, chocar y lanzar es igual en los dos modos.
##
## Partida aparte (user://sala_piezas_cueva/) y sin autoguardado: no toca las partidas de la demo.
##
## cv_roca_zarpazo NO se pone: es la del Canouro.

const TECLA: Key = KEY_X                       ## F7, F8 y F9 están cogidas (ver presentacion/camara_perspectiva_3d.gd)
const DIR_PARTIDA: String = "user://sala_piezas_cueva/"
const SHADER := preload("res://presentacion/pieza_cueva.gdshader")
const GALERIA := Rect2i(20, 34, 12, 9)         ## suelo x 20..31, y 34..42
const ANILLO: int = 2                          ## casillas `#` de alrededor en las que se esconde lo de ahora
const INICIO := Vector2i(22, 40)
const CAPA_MUROS: int = 5

## [pieza, x (casillas), z (casillas), y (u sobre el suelo; negativo = hundida), giro (grados), alto (u)]. Escala siempre uniforme.
## La casilla (x, z) va de x a x+1: el borde norte del suelo está en z = 34 y el sur en z = 43; el oeste en x = 20 y el este en x = 32.
const TABLA: Array = [
	# Norte, de oeste a este.
	["cv_pilar_roca", 21.55, 33.55, -0.05, 0.0, 3.3],
	["cv_pared_recta", 22.78, 33.60, -0.10, 0.0, 3.0],
	["cv_colada", 24.15, 33.30, -0.05, 0.0, 3.2],
	["cv_pared_recta", 25.50, 33.58, -0.22, 0.0, 3.0],
	["cv_pared_recta", 26.90, 33.58, -0.02, 180.0, 3.0],
	["cv_pared_recta", 28.30, 33.60, -0.33, 0.0, 3.0],
	["cv_pilar_roca", 29.25, 33.50, -0.15, 0.0, 3.3],
	["cv_repisa_musgo", 27.75, 33.83, 1.45, 0.0, 1.7],
	# cv_techo_estalactitas no se pone: sin techo encima se ve colgando en el aire por detrás de la cresta.
	["cv_talud", 22.20, 33.88, -0.12, 8.0, 0.8],
	["cv_talud", 27.60, 33.90, -0.10, -12.0, 0.9],
	["cv_portico_mina", 30.50, 33.97, 0.0, 0.0, 3.4],
	# Jambas de los dos pasos del norte: sin ellas solo quedaba la roca de fondo.
	["cv_pared_recta", 19.60, 33.05, -0.30, 90.0, 3.0],
	["cv_pared_recta", 21.40, 32.30, -0.40, -90.0, 3.0],
	["cv_pared_recta", 29.60, 32.25, -0.45, 90.0, 3.0],
	# Esquina noreste y este.
	["cv_rincon", 32.12, 33.95, -0.05, 0.0, 3.0],
	["cv_pared_recta", 32.38, 35.20, -0.12, -90.0, 3.0],
	["cv_pared_recta", 32.40, 36.65, -0.30, 90.0, 3.0],
	["cv_pared_recta", 32.38, 38.10, -0.05, -90.0, 3.0],
	["cv_pilar_roca", 32.40, 39.30, -0.10, -90.0, 3.3],
	["cv_pared_recta", 32.38, 40.65, -0.20, 90.0, 3.0],
	["cv_pared_recta", 32.38, 42.00, -0.06, -90.0, 3.0],
	["cv_talud", 32.05, 37.40, -0.15, -85.0, 0.8],
	# Oeste, hasta la boca (19, 41).
	["cv_pared_recta", 19.60, 34.75, -0.15, 90.0, 3.0],
	["cv_pared_recta", 19.58, 36.25, -0.02, -90.0, 3.0],
	["cv_pared_recta", 19.60, 37.75, -0.28, 90.0, 3.0],
	["cv_pared_recta", 19.58, 39.35, -0.12, -90.0, 3.0],
	# Jambas de la boca: detrás de cada pilar, metidas en la casilla de muro (el paso queda igual).
	["cv_pilar_roca", 19.22, 40.22, -0.25, 90.0, 3.3],
	["cv_pilar_roca", 19.22, 42.80, -1.20, 90.0, 3.3],
	["cv_pilar_trisquel", 19.85, 40.72, 0.0, 90.0, 2.2],
	["cv_pilar_trisquel", 19.85, 42.28, 0.0, 90.0, 2.2],
	# Sur: muro completo como el del norte, mirando a la galería (mirando al norte, el pasadizo lo abate cerca de la jugadora).
	["cv_rincon", 19.88, 43.10, -0.10, 180.0, 3.0],
	["cv_pared_recta", 21.15, 43.42, -0.10, 180.0, 3.0],
	["cv_pared_recta", 22.50, 43.42, -0.28, 0.0, 3.0],
	["cv_pared_recta", 23.90, 43.42, -0.04, 180.0, 3.0],
	["cv_pilar_roca", 25.08, 43.50, -0.20, 180.0, 3.3],
	["cv_pared_recta", 26.32, 43.42, -0.32, 0.0, 3.0],
	["cv_pared_recta", 27.72, 43.42, -0.12, 180.0, 3.0],
	["cv_pared_recta", 29.10, 43.42, -0.24, 0.0, 3.0],
	["cv_pilar_roca", 30.20, 43.50, -0.08, 180.0, 3.3],
	["cv_pared_recta", 31.05, 43.42, -0.18, 180.0, 3.0],
	["cv_rincon", 32.12, 43.08, -0.12, -90.0, 3.0],
	["cv_talud", 22.05, 43.20, -0.22, 188.0, 1.0],
	["cv_talud", 27.00, 43.18, -0.30, 170.0, 0.9],
	# Vagoneta: x, z, y y giro salen de la vagoneta que ya hay (aquí el giro es el desvío sobre el suyo).
	["cv_vagoneta", 0.0, 0.0, 0.0, 0.0, 1.15],
]
## Sin sombra: las piezas pequeñas y las del sur.
const SIN_SOMBRA: Array = ["cv_talud", "cv_repisa_musgo", "cv_pared_remate"]
const VIEJAS_PROPIAS: Array = ["res://arte/lostcave/piezas/lost_trolley_d.tscn", "res://arte/lostcave/piezas/lost_minearch.tscn"]

## Rocas azules que siguen a la vista (las de la galería y las vecinas): en modo nuevo llevan una COPIA de su material con el gris cálido,
## entero hasta una casilla más allá del anillo escondido y a cero `TINTE_FUNDIDO` casillas más allá. El material compartido no se toca.
const ROCAS_AZULES: Array = ["StoneArray", "TotemRock", "RockArray", "LargeWall", "Stalagmite"]     ## por el nombre de su textura
const TINTE_FUNDIDO: float = 5.5
const TINTE_PLENO: float = 1.0                  ## casillas más allá del anillo con el gris entero
const TINTE_CALIDO: float = 0.95
const TINTE_CLARIDAD: float = 1.15
const TINTE_RAMPA: float = 0.1                  ## cuánto queda del tinte frío de sombra de la cueva (1 = todo)
const MARCA_TINTE: String = "tinte_galeria"

## Parámetros del material (ver presentacion/pieza_cueva.gdshader).
const RELLENO_SUR: float = 0.11
const MAT_PIEZAS: Dictionary = {"gris_calido": Color(0.51, 0.525, 0.53), "calido": 0.92, "claridad": 0.72, "relleno": 0.0, "pie": 0.6, "relieve": 1.0}

var listo: bool = false
var nuevos: bool = false
var puestas: Array = []                        ## [[Node3D, fila de TABLA]]
var cambios: Array = []                        ## [objeto, propiedad, valor de ahora, valor nuevo]
var raiz: Node3D = null                        ## todo lo nuevo cuelga de aquí
var rotulo: Label = null
var _mapa := PackedStringArray()
var _materiales: Dictionary = {}
var _tintados: Dictionary = {}               ## material de ahora -> su copia gris
var _codigos: Dictionary = {}                ## shader de ahora -> shader con el tinte


func _enter_tree() -> void:
	# Antes del _ready de la cueva (los hijos entran en el árbol antes de que el padre esté listo).
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_PARTIDA + "partidas/"))
	Partida.carpeta = DIR_PARTIDA + "partidas/"
	Partida.ruta_flags_v1 = DIR_PARTIDA + "flags.json"
	Partida.ruta_misiones_v1 = DIR_PARTIDA + "misiones.json"
	Partida.AUTOGUARDADO = false
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
	Flags.nuevo().ruta_guardado = DIR_PARTIDA + "flags.json"
	Misiones.nuevo().ruta_guardado = DIR_PARTIDA + "misiones.json"
	Estado.nuevo()


func _ready() -> void:
	var lugar: Node = get_parent()
	var pas: Node = lugar.get_node("Pasadizo")
	var t0: int = Time.get_ticks_msec()
	while not pas.lab_listo:
		if Time.get_ticks_msec() - t0 > 240000:
			push_warning("SalaPiezasCueva: la cueva no está lista; no se montan las piezas")
			return
		await get_tree().process_frame
	await get_tree().process_frame
	_mapa = pas.mapa
	_colocar_jugadora(lugar)
	raiz = Node3D.new()
	raiz.name = "PiezasNuevas"
	add_child(raiz)
	for fila in TABLA:
		_poner_pieza(lugar, fila)
	_relleno_de_roca()
	_apuntar_lo_de_ahora(lugar, pas)
	_tintar_rocas(lugar)
	_montar_rotulo()
	poner(true)
	listo = true


func poner(v: bool) -> void:
	nuevos = v
	for c in cambios:
		if is_instance_valid(c[0]):
			c[0].set(c[1], c[3] if v else c[2])
	raiz.visible = v
	rotulo.text = ("MUROS NUEVOS · X compara" if v else "MUROS DE AHORA · X compara")


func _unhandled_input(ev: InputEvent) -> void:
	if not listo or not ev is InputEventKey or not ev.pressed or ev.echo or ev.keycode != TECLA:
		return
	poner(not nuevos)
	get_viewport().set_input_as_handled()


func _colocar_jugadora(lugar: Node) -> void:
	var p: Vector3 = Terreno3D.centro_de(INICIO, Terreno3D.y_pies(INICIO))
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lanz != null and lanz.jugador != null:
		lanz.jugador.position = p
	lugar._jugador.position = p
	lugar._camara_salto = true


func _montar_rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "Rotulo"
	capa.layer = 96
	add_child(capa)
	rotulo = Label.new()
	capa.add_child(rotulo)
	rotulo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rotulo.offset_left = -150
	rotulo.offset_right = 150
	rotulo.offset_top = -34
	rotulo.offset_bottom = -8
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", 15)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.07, 0.06, 0.05, 0.82)
	rotulo.add_theme_stylebox_override("normal", fondo)


# ---------------------------------------------------------------------------------------------------------------------
#  Las piezas nuevas
# ---------------------------------------------------------------------------------------------------------------------

func _poner_pieza(lugar: Node, fila: Array) -> void:
	var id: String = fila[0]
	var S: float = Terreno3D.casilla
	var pos := Vector3(float(fila[1]) * S, Terreno3D.alto_suelo + float(fila[3]), float(fila[2]) * S)
	var giro: float = deg_to_rad(float(fila[4]))
	if id == "cv_vagoneta":
		var vieja: Array = lugar.get("_v4_lotes").get(VIEJAS_PROPIAS[0], [])
		if vieja.is_empty():
			return
		var xf: Transform3D = vieja[0][0]
		pos = Vector3(xf.origin.x, Terreno3D.alto_suelo + 0.1, xf.origin.z)      # encima del carril
		giro += xf.basis.get_euler().y
	var vis: Node3D = Pieza3D.crear_visual(id)
	if vis == null:
		push_warning("SalaPiezasCueva: falta el modelo de %s" % id)
		return
	var nodo := Node3D.new()
	nodo.name = "%s_%d" % [id, puestas.size()]
	raiz.add_child(nodo)
	nodo.add_child(vis)
	nodo.position = pos
	nodo.rotation.y = giro
	nodo.scale = Vector3.ONE * (float(fila[5]) / float(Pieza3D.MEDIDA[id]))
	var sur: bool = float(fila[2]) >= float(GALERIA.end.y) and id != "cv_vagoneta"
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		mi.material_override = _material_de(mi, id)
		if sur and mi.material_override != null:
			mi.material_override = _del_sur(mi.material_override)
		mi.set_layer_mask_value(CAPA_MUROS, true)
		if sur or SIN_SOMBRA.has(id):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puestas.append([nodo, fila])


func _material_de(mi: MeshInstance3D, id: String) -> Material:
	if _materiales.has(id):
		return _materiales[id]
	var base: BaseMaterial3D = mi.get_active_material(0) as BaseMaterial3D
	if base == null:
		return null
	var m := _material(base.albedo_texture, base.normal_texture)
	if id == "cv_colada":
		# Piedra crema mojada: la crema se queda cálida y sus vetas se acercan a un crema tostado medio; la roca de su base, gris como las demás.
		m.set_shader_parameter("umbral_calida", Vector2(0.03, 0.1))
		m.set_shader_parameter("igualar", 0.55)
		m.set_shader_parameter("brillo_crema", 0.74)
		m.set_shader_parameter("relieve", 0.5)                  # la mitad de sombra en los surcos
		m.set_shader_parameter("relleno", 0.05)                 # los surcos en sombra no se van al azul
		m.set_shader_parameter("rugosidad", 0.5)
	if id == "cv_vagoneta" or id == "cv_portico_mina":
		m.set_shader_parameter("calido", 0.35)                  # madera y hierro: se quedan como son
	if id == "cv_portico_mina":
		m.set_shader_parameter("abatir", 0.0)                   # aplastado se lee roto, y sus dos patas no tapan
	_materiales[id] = m
	return m


## La cara del muro sur mira al norte y las luces de la sala no le llegan: con la cámara girada quedaba casi negro. Algo de luz propia.
func _del_sur(m: ShaderMaterial) -> ShaderMaterial:
	if not _materiales.has(m):
		var copia: ShaderMaterial = m.duplicate()
		copia.set_shader_parameter("relleno", RELLENO_SUR)
		copia.set_shader_parameter("claridad", 0.9)
		_materiales[m] = copia
	return _materiales[m]


func _material(color: Texture2D, normal: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("t_color", color)
	m.set_shader_parameter("t_normal", normal)
	m.set_shader_parameter("y_suelo", Terreno3D.alto_suelo)
	for k in MAT_PIEZAS:
		m.set_shader_parameter(k, MAT_PIEZAS[k])
	return m


# Roca de fondo sobre las casillas `#` en las que se esconde lo de ahora: cierra las juntas entre piezas y lo que queda detrás de ellas
# (sin esto se verían huecos negros). Nace en 0 en el borde del suelo; en el sur se queda muy baja.
func _relleno_de_roca() -> void:
	const MUESTRAS := 6
	var S: float = Terreno3D.casilla
	var zona := GALERIA.grow(ANILLO)
	var ruido := FastNoiseLite.new()
	ruido.seed = 3112
	ruido.frequency = 0.3
	ruido.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cz in range(zona.position.y, zona.end.y):
		for cx in range(zona.position.x, zona.end.x):
			if not _es_muro(Vector2i(cx, cz)):
				continue
			for j in MUESTRAS:
				for i in MUESTRAS:
					var q: Array = []
					for d in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						q.append(_vertice_roca(Vector2(cx, cz) + (Vector2(i, j) + d) / MUESTRAS, ruido))
					for k in [0, 1, 2, 0, 2, 3]:
						var v: Vector3 = q[k]
						# Lejos del suelo se apaga, como el fondo de la cueva de ahora.
						var sombra: float = 1.0 - 0.65 * smoothstep(0.7, 2.2, _al_suelo(Vector2(v.x, v.z) / S))
						st.set_color(Color(sombra, sombra, sombra))
						st.set_smooth_group(-1)                  # caras planas: se lee como roca y no como una manta
						st.set_uv(Vector2(v.x, v.z) / (S * 1.7))
						st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "RocaDeFondo"
	mi.mesh = st.commit()
	mi.set_layer_mask_value(CAPA_MUROS, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grano := FastNoiseLite.new()
	grano.seed = 918
	grano.frequency = 0.02
	grano.fractal_octaves = 5
	var color := grano.get_seamless_image(512, 512)
	color.convert(Image.FORMAT_RGB8)
	var base := Color("5c534a")
	for y in 512:
		for x in 512:
			var v: float = color.get_pixel(x, y).r
			color.set_pixel(x, y, base * (0.75 + 0.5 * v))
	color.generate_mipmaps()
	var normal := grano.get_seamless_image(512, 512)
	normal.bump_map_to_normal_map(14.0)
	normal.generate_mipmaps()
	var mat := _material(ImageTexture.create_from_image(color), ImageTexture.create_from_image(normal))
	mat.set_shader_parameter("triplanar", 0.22)
	mat.set_shader_parameter("relieve", 0.6)
	mi.material_override = mat
	raiz.add_child(mi)


## Distancia (casillas) del punto `p` (casillas) al suelo pisable más cercano.
func _al_suelo(p: Vector2) -> float:
	var d2 := 9.0
	var c := Vector2i(p.floor())
	for z in range(c.y - 2, c.y + 3):
		for x in range(c.x - 2, c.x + 3):
			if not _es_muro(Vector2i(x, z)):
				d2 = minf(d2, (p - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_squared_to(Vector2(0.5, 0.5)))
	return sqrt(d2)


func _vertice_roca(p: Vector2, ruido: FastNoiseLite) -> Vector3:
	var S: float = Terreno3D.casilla
	var d: float = _al_suelo(p)
	var n: float = ruido.get_noise_2d(p.x * S, p.y * S)
	var tope: float = 1.5 + 0.35 * n                                      # por debajo de la coronación de las piezas (2,6 a 3,3 u)
	if p.x >= float(GALERIA.end.x) and p.y > 39.6:
		tope = 0.85 + 0.2 * n                                             # junto a los remates bajos del sureste
	if p.y >= float(GALERIA.end.y) - 0.01:
		tope = 0.42 + 0.3 * n
	var h: float = tope * smoothstep(0.12, 0.8 + 0.3 * n, d)
	# Cada vértice se desplaza un poco: rompe la rejilla.
	var desvio := Vector2(ruido.get_noise_2d(p.y * S * 2.3, p.x * S), ruido.get_noise_2d(p.x * S, p.y * S * 2.3)) * 0.1 * smoothstep(0.1, 0.5, d)
	h *= 1.0 + 0.08 * ruido.get_noise_2d(p.x * S * 2.9, p.y * S * 2.9)
	p += desvio
	return Vector3(p.x * S, Terreno3D.alto_suelo - 0.06 + h, p.y * S)


# ---------------------------------------------------------------------------------------------------------------------
#  Lo de ahora que se esconde con los muros nuevos
# ---------------------------------------------------------------------------------------------------------------------

func _es_muro(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < _mapa.size() and c.x >= 0 and c.x < _mapa[c.y].length() and _mapa[c.y][c.x] == "#"


## ¿Este punto del mundo cae en una casilla `#` a ANILLO casillas o menos de la galería?
func _en_anillo(p: Vector3) -> bool:
	var c := Vector2i(int(floor(p.x / Terreno3D.casilla)), int(floor(p.z / Terreno3D.casilla)))
	return GALERIA.grow(ANILLO).has_point(c) and _es_muro(c)


func _cambio(obj: Object, propiedad: String, valor: Variant) -> void:
	cambios.append([obj, propiedad, obj.get(propiedad), valor])


func _apuntar_lo_de_ahora(lugar: Node, pas: Node) -> void:
	var vistos: Dictionary = {}
	# Rocas de muro (cada malla, por la posición de su pieza).
	for mi in lugar._pc_lab._paredes:
		if not is_instance_valid(mi):
			continue
		var pieza: Node = mi
		while pieza.get_parent() != null and pieza.scene_file_path.is_empty():
			pieza = pieza.get_parent()
		if pieza is Node3D and _en_anillo((pieza as Node3D).global_position):
			vistos[mi] = true
			_cambio(mi, "visible", false)
	# Atrezo y suelo de laboratorio metidos en esas casillas (piedras de pie, helechos, tabiques…).
	for grupo in lugar.get_children():
		if grupo != lugar.get("_props") and not String(grupo.name).begins_with("Lab_"):
			continue
		for n in grupo.get_children():
			if n is Node3D and not vistos.has(n) and _en_anillo((n as Node3D).global_position):
				_cambio(n, "visible", false)
	# Bancos de piedra y jambas del pasadizo. El nodo no: el pasadizo le pone `visible` cada fotograma.
	for a in pas.anclas:
		if GALERIA.grow(ANILLO).has_point(a[1]):
			for h in (a[0] as Node).find_children("*", "GeometryInstance3D", true, false):
				_cambio(h, "visible", false)
	# Masas y zócalo del piloto: van en lotes que abarcan toda la cueva; se cambia cada lote por una copia sin esas instancias.
	var propias: Array = []                        # [Transform3D, Mesh] de la vagoneta y del arco de mina de ahora
	var lotes: Dictionary = lugar.get("_v4_lotes")
	for ruta in VIEJAS_PROPIAS:
		if not lotes.has(ruta):
			continue
		var esc: Node = (load(ruta) as PackedScene).instantiate()
		for h in esc.find_children("*", "MeshInstance3D", true, false):
			var rel := Transform3D.IDENTITY
			var n: Node = h
			while n != null and n != esc:
				if n is Node3D:
					rel = (n as Node3D).transform * rel
				n = n.get_parent()
			for xf in lotes[ruta][0]:
				if GALERIA.grow(ANILLO).has_point(Vector2i(int(floor(xf.origin.x / Terreno3D.casilla)), int(floor(xf.origin.z / Terreno3D.casilla)))):
					propias.append([xf * rel, (h as MeshInstance3D).mesh])
		esc.free()
	for h in lugar.find_children("*", "MultiMeshInstance3D", true, false):
		var lote: MultiMeshInstance3D = h
		var ruta_nodo: String = str(lugar.get_path_to(lote))
		if not ruta_nodo.begins_with("VestidoPiloto") or "Sombra" in ruta_nodo or lote.multimesh == null:
			continue
		var mm: MultiMesh = lote.multimesh
		var quedan: Array[Transform3D] = []
		for i in mm.instance_count:
			var xf: Transform3D = mm.get_instance_transform(i)
			var fuera: bool = _en_anillo(lote.global_transform * xf.origin)
			for p in propias:
				if mm.mesh.get_aabb().is_equal_approx((p[1] as Mesh).get_aabb()) and xf.origin.distance_to((p[0] as Transform3D).origin) < 0.05:
					fuera = true
			if not fuera:
				quedan.append(xf)
		if quedan.size() == mm.instance_count:
			continue
		var copia := MultiMesh.new()
		copia.transform_format = MultiMesh.TRANSFORM_3D
		copia.mesh = mm.mesh
		copia.instance_count = quedan.size()
		for i in quedan.size():
			copia.set_instance_transform(i, quedan[i])
		_cambio(lote, "multimesh", copia)


# ---------------------------------------------------------------------------------------------------------------------
#  Gris cálido en las rocas azules que se quedan
# ---------------------------------------------------------------------------------------------------------------------

func _tintar_rocas(lugar: Node) -> void:
	var S: float = Terreno3D.casilla
	var zona := Rect2(GALERIA.grow(ANILLO))
	var escondidas: Dictionary = {}
	for c in cambios:
		if c[1] == "visible":
			escondidas[c[0]] = true
	for h in lugar.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if is_ancestor_of(mi) or mi.mesh == null or escondidas.has(mi):
			continue
		var caja_m: AABB = mi.global_transform * mi.get_aabb()
		var p := Vector2(caja_m.get_center().x, caja_m.get_center().z) / S
		if p.distance_to(p.clamp(zona.position, zona.end)) > TINTE_FUNDIDO + 1.0:
			continue
		# El azul lo pone sobre todo la veladura de color que la cueva les echa encima (`material_overlay`): se apaga con la misma caída.
		var es_azul: bool = false
		for s in mi.mesh.get_surface_count():
			es_azul = es_azul or _copia_gris(mi.get_active_material(s)) != null
		if es_azul and mi.material_overlay is BaseMaterial3D:
			var f: float = 1.0 - smoothstep(TINTE_PLENO, TINTE_FUNDIDO, p.distance_to(p.clamp(zona.position, zona.end)))
			if f > 0.0:
				_cambio(mi, "material_overlay", _velo(mi.material_overlay, f))
		for s in mi.mesh.get_surface_count():
			var propiedad: String = "material_override" if mi.material_override != null else "surface_material_override/%d" % s
			var copia: Material = _copia_gris(mi.get_active_material(s))
			if copia != null:
				_cambio(mi, propiedad, copia)
			if mi.material_override != null:
				break


## Copia de una veladura con su efecto reducido en `f` (1 = sin veladura).
func _velo(m: BaseMaterial3D, f: float) -> Material:
	if f >= 0.999:
		return null
	var copia: BaseMaterial3D = m.duplicate()
	var c: Color = copia.albedo_color
	if copia.blend_mode == BaseMaterial3D.BLEND_MODE_MUL:
		copia.albedo_color = c.lerp(Color.WHITE, f)
	else:
		c.a *= 1.0 - f
		copia.albedo_color = c
	return copia


## El tono no es gris en el albedo: la niebla de la cueva suma azul verdoso, y en pantalla queda gris cálido.
## La copia gris de un material de roca azul; null si no es de una roca azul.
func _copia_gris(m: Material) -> Material:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		return null
	var tex: Variant = sm.get_shader_parameter("tex_albedo")
	if not tex is Texture2D:
		return null
	var nombre: String = (tex as Texture2D).resource_path.get_file()
	if not ROCAS_AZULES.any(func(k): return nombre.contains(k)):
		return null
	if _tintados.has(sm):
		return _tintados[sm]
	if not _codigos.has(sm.shader):
		var sh := Shader.new()
		var codigo: String = sm.shader.code
		var fin: int = codigo.rfind("}", codigo.find("void light()"))          # el cierre de fragment()
		codigo = codigo.insert(fin, """
	{ // gris cálido de la sala de prueba
		vec3 tg_mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 tg_p = tg_mundo.xz / tinte_casilla;
		float tg_f = 1.0 - smoothstep(1.0, tinte_fundido, distance(tg_p, clamp(tg_p, tinte_galeria.xy, tinte_galeria.zw)));
		vec3 tg_s = sqrt(ALBEDO);
		float tg_musgo = smoothstep(0.005, 0.07, tg_s.g - max(tg_s.r * 0.99, tg_s.b));
		vec3 tg_tono = vec3(1.50, 0.91, 0.60);
		vec3 tg_gris = dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722)) * tg_tono * tinte_claridad;
		ALBEDO = mix(ALBEDO, tg_gris, tg_f * tinte_calido * (1.0 - tg_musgo));
	}
""")
		codigo = codigo.insert(codigo.find("void fragment()"), "uniform vec4 tinte_galeria; uniform float tinte_casilla; uniform float tinte_fundido; uniform float tinte_calido; uniform float tinte_claridad;\n")
		sh.code = codigo
		_codigos[sm.shader] = sh
	var copia := ShaderMaterial.new()
	copia.shader = _codigos[sm.shader]
	for u in sm.shader.get_shader_uniform_list():
		var v: Variant = sm.get_shader_parameter(u.name)
		if v != null:
			copia.set_shader_parameter(u.name, v)
	var zona := Rect2(GALERIA.grow(ANILLO))
	copia.set_shader_parameter("tinte_galeria", Vector4(zona.position.x, zona.position.y, zona.end.x, zona.end.y))
	copia.set_shader_parameter("tinte_casilla", Terreno3D.casilla)
	copia.set_shader_parameter("tinte_fundido", TINTE_FUNDIDO)
	copia.set_shader_parameter("tinte_calido", TINTE_CALIDO)
	copia.set_shader_parameter("tinte_claridad", TINTE_CLARIDAD)
	copia.set_shader_parameter("rampa_sombra", TINTE_RAMPA)
	copia.render_priority = sm.render_priority
	copia.next_pass = sm.next_pass
	_tintados[sm] = copia
	return copia


# ---------------------------------------------------------------------------------------------------------------------
#  Medidas (las usan la prueba y la captura)
# ---------------------------------------------------------------------------------------------------------------------

## Cuánto (u) se mete la pieza en el suelo pisable, a la altura del cuerpo (de 0,1 a 1,6 u sobre el suelo), medido sobre sus vértices.
func invasion(nodo: Node3D) -> float:
	var S: float = Terreno3D.casilla
	var peor := 0.0
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		var xf: Transform3D = mi.global_transform
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var w: Vector3 = xf * v
				var alto: float = w.y - Terreno3D.alto_suelo
				if alto < 0.1 or alto > 1.6:
					continue
				var p := Vector2(w.x, w.z) / S
				var c := Vector2i(p.floor())
				if _es_muro(c):
					continue
				var d := 9.0
				for z in range(c.y - 1, c.y + 2):
					for x in range(c.x - 1, c.x + 2):
						if _es_muro(Vector2i(x, z)):
							d = minf(d, (p - Vector2(x + 0.5, z + 0.5)).abs().max(Vector2(0.5, 0.5)).distance_to(Vector2(0.5, 0.5)))
				peor = maxf(peor, d * S)
	return peor


## Caja en el mundo de la pieza.
func caja(nodo: Node3D) -> AABB:
	var r := AABB()
	var primera := true
	for h in nodo.find_children("*", "MeshInstance3D", true, false):
		var c: AABB = (h as MeshInstance3D).global_transform * (h as MeshInstance3D).get_aabb()
		r = c if primera else r.merge(c)
		primera = false
	return r
