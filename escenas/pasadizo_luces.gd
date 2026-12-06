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

var luces: int = 0
var oasis: int = 0


func _ready() -> void:
	_montar.call_deferred()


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
