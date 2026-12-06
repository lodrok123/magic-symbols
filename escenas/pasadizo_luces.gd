extends Node
## Luces naturales del pasadizo de Terra Fina (6/12/2026, Pablo: «una caverna muy oscura solo iluminada con la luz natural de antorchas y los cristales»).
## Lee el mapa del nivel del padre y pone una luz pequeña, sin sombra, en cada `decorado` que brilla (cristales y plantas luminosas del pack Lost Cave).
## Las antorchas son los braseros del mapa (`encendido=si`); aquí no se toca el fuego.

## [trozo del id del modelo, color, energía, alcance (u)]
const BRILLAN: Array = [
	["crystal_blue", Color(0.35, 0.80, 1.0), 2.6, 5.5],
	["singlecrystal_blue", Color(0.35, 0.80, 1.0), 1.8, 4.0],
	["smallcrystals", Color(0.40, 0.85, 0.95), 1.4, 3.4],
	["glowingplant", Color(0.30, 0.90, 0.78), 1.1, 3.2],
	["setas_azules", Color(0.35, 0.75, 1.0), 0.9, 2.8],
]
const ALTO: float = 0.7
const OASIS_COLOR: Color = Color(0.55, 0.95, 0.70)
const OASIS_ENERGIA: float = 2.4
const OASIS_ALCANCE: float = 8.5
const OASIS_ALTO: float = 2.6

## Suelo fuera del camino (6/12/2026, Pablo: «cambia la textura del suelo fuera del camino»): el estilo cueva pinta TODO el suelo con la misma roca.
## Aquí la letra `g` pasa a tierra y las letras `.` y `,` a musgo (capas del terreno de Pure Nature, arte/pure_nature/suelo, fuera de git; si faltan, se queda la roca).
const TIERRA: String = "res://arte/pure_nature/suelo/tierra_terreno.png"
const TIERRA_NORMAL: String = "res://arte/pure_nature/suelo/tierra_terreno_normal.png"
const MUSGO: String = "res://arte/pure_nature/suelo/hierba_terreno.png"
const MUSGO_NORMAL: String = "res://arte/pure_nature/suelo/hierba_terreno_normal.png"
## Tal cual salían tierra naranja y césped de jardín bajo las antorchas, y un tinte (multiplica) no quita saturación: las dos texturas se
## desaturan y oscurecen al cargarlas (`_apagada`: brillo, saturación) y el tinte solo las enfría un poco.
const TIERRA_BS: Vector2 = Vector2(0.80, 0.30)
const MUSGO_BS: Vector2 = Vector2(0.70, 0.45)
const TIERRA_TINTE: Vector3 = Vector3(0.90, 0.92, 1.0)
const MUSGO_TINTE: Vector3 = Vector3(0.85, 1.0, 0.92)

var luces: int = 0
var suelo_cambiado: bool = false
var oasis: int = 0


func _ready() -> void:
	_montar.call_deferred()


func _process(_dt: float) -> void:
	# El material del suelo lo crea la maqueta al montar el nivel: se espera a que exista y se cambia una vez.
	var mat: ShaderMaterial = get_parent().get("_mat_suelo") as ShaderMaterial
	if mat == null:
		return
	set_process(false)
	if not (ResourceLoader.exists(TIERRA) and ResourceLoader.exists(MUSGO)):
		push_warning("pasadizo_luces: faltan las capas de terreno de Pure Nature; el suelo se queda en roca")
		return
	mat.set_shader_parameter("t_tierra", _apagada(TIERRA, TIERRA_BS))
	mat.set_shader_parameter("tinte_tierra", TIERRA_TINTE)
	mat.set_shader_parameter("t_hierba", _apagada(MUSGO, MUSGO_BS))
	mat.set_shader_parameter("tinte_hierba", MUSGO_TINTE)
	if ResourceLoader.exists(TIERRA_NORMAL):
		mat.set_shader_parameter("normal_tierra", load(TIERRA_NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_tierra", 1.0)
		mat.set_shader_parameter("relieve_tierra_tex", 0.6)
	if ResourceLoader.exists(MUSGO_NORMAL):
		mat.set_shader_parameter("normal_hierba", load(MUSGO_NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_hierba", 1.0)
	suelo_cambiado = true
	print("pasadizo_luces: suelo de tierra y musgo")


## Copia de la textura `ruta` con el brillo (`bs.x`) y la saturación (`bs.y`) bajados. Si no se puede leer la imagen, la textura tal cual.
func _apagada(ruta: String, bs: Vector2) -> Texture2D:
	var tex: Texture2D = load(ruta) as Texture2D
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed() and img.decompress() != OK:
		return tex
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(bs.x, 1.0, bs.y)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _montar() -> void:
	var maqueta: Node = get_parent()
	var ruta: String = HorneadorNivel.ruta_mapa(String(maqueta.get("nivel")))
	if ruta == "" or not FileAccess.file_exists(ruta):
		push_warning("pasadizo_luces: no encuentro el mapa de %s" % maqueta.get("nivel"))
		return
	var raiz := Node3D.new()
	raiz.name = "LucesNaturales"
	maqueta.add_child(raiz)
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() == 3 and t[0] == "luz_oasis":
			# El claro verde de un oasis: una luz ancha y suave sobre la poza, para que el verde se vea en la oscuridad.
			var claro := OmniLight3D.new()
			claro.light_color = OASIS_COLOR
			claro.light_energy = OASIS_ENERGIA
			claro.omni_range = OASIS_ALCANCE
			claro.omni_attenuation = 1.1
			claro.light_specular = 0.0
			claro.shadow_enabled = false
			claro.position = Vector3((float(t[1]) + 0.5) * Terreno3D.casilla, Terreno3D.alto_suelo + OASIS_ALTO, (float(t[2]) + 0.5) * Terreno3D.casilla)
			raiz.add_child(claro)
			oasis += 1
			continue
		if t.size() < 6 or t[0] != "pieza" or t[2] != "decorado":
			continue
		var modelo := ""
		var dx := 0.0
		var dz := 0.0
		for i in range(5, t.size()):
			var kv: PackedStringArray = t[i].split("=")
			if kv.size() != 2:
				continue
			match kv[0]:
				"modelo": modelo = kv[1]
				"dx": dx = float(kv[1])
				"dz": dz = float(kv[1])
		for b in BRILLAN:
			if modelo.contains(String(b[0])):
				var luz := OmniLight3D.new()
				luz.light_color = b[1]
				luz.light_energy = b[2]
				luz.omni_range = b[3]
				luz.omni_attenuation = 1.4
				luz.light_specular = 0.0
				luz.shadow_enabled = false
				luz.position = Vector3((float(t[3]) + 0.5 + dx) * Terreno3D.casilla, Terreno3D.alto_suelo + ALTO, (float(t[4]) + 0.5 + dz) * Terreno3D.casilla)
				raiz.add_child(luz)
				luces += 1
				break
	print("pasadizo_luces: %d luces de cristales y plantas, %d oasis" % [luces, oasis])
