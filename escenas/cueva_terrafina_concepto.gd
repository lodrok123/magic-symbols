extends "res://laboratorios/piloto_cueva/piloto_cueva_v5.gd"
## COPIA JUGABLE del concepto de GRAFOS de la Cueva de Terra Fina (29/12/2026; Pablo: «si, monta la copia jugable de la cueva»).
## Es escenas/cueva_terra_fina.gd con las salas de ESTE plano (CuevaTerrafinaConcepto01, que escribe tools/montar_cueva_concepto.py). No está en la ruta.
##
## PARTIDA APARTE: guarda y lee en `CARPETA_PARTIDAS`, así que ni pisa ni usa las partidas de la demo. El kit es el de la cueva de la ruta (fuego y flecha,
## dos huecos de glifo) y lo pone la escena (`kit`).
const NIVEL_COPIA: String = "CuevaTerrafinaConcepto01"
const CARPETA_PARTIDAS: String = "user://partidas_cueva_concepto"

## Tema y casilla de la antorcha de pie de cada sala (junto a una pared y lejos de sus piezas), como en cueva_terra_fina.gd.
const SALAS_TF: Array = [
	["boca", Vector2i(10, 116)],             # La entrada
	["mina", Vector2i(30, 110)],             # Galería de los gatopedros
	["este", Vector2i(32, 97)],              # Cruce de los braseros
	["galeria_este", Vector2i(12, 93)],      # La vagoneta contra el muro
	["charca", Vector2i(43, 86)],            # El muro que suena hueco
	["santuario_este", Vector2i(40, 83)],    # El secreto de las sombras
	["galeria_oeste", Vector2i(21, 84)],     # La vía de la vagoneta
	["cristales", Vector2i(9, 57)],          # Cruce de las lesmas
	["setas", Vector2i(14, 55)],             # Cruce de las piedras
	["santuario", Vector2i(14, 43)],         # La pista de las dos piedras
	["setas", Vector2i(27, 36)],             # Las raíces de dos
	["santuario", Vector2i(25, 17)],         # Peso de la piedra
	["galeria_este", Vector2i(23, 12)],      # La galería cortada
	["boca", Vector2i(12, 18)],              # Salida al bosque
]
const HITOS_TF: Array = [["mina", "frente", ""], ["boca", "raiz", "barrido"], ["cristales", "cristales", ""]]
const RECORRIDO_TF: Array = ["mina"]
const POZOS_TF: Array = [[25.0, 113.0, 1.5]]
const SUELO_TF: Dictionary = {
	"ZONAS_HUMEDAS": [
		[Vector2(19.9, 109.9), Vector2(1.7, 0.9), 0.0, ["lost_fern_a", "helechos_cueva", "lost_wallgrassclump_a", "lost_smallmushrooms_a"]],
		[Vector2(32.4, 91.8), Vector2(0.8, 1.6), 0.0, ["lost_wallgrassclump_b", "lost_roundleaf_cluster", "lost_smallmushrooms_b"]],
	],
	"LAJAS_FIJAS": [Vector2i(21, 115), Vector2i(23, 97)],
	"TRAMO_SUELO": Vector2i(-50, -50),
}
const SITIOS_TF: Array = [["entrada", Vector2i(13, 114)], ["gatopedros", Vector2i(24, 115)], ["sala_haz", Vector2i(20, 72)], ["lesmas", Vector2i(10, 61)],
	["rostro", Vector2i(27, 46)], ["raices_de_dos", Vector2i(23, 34)], ["arena", Vector2i(23, 27)]]


func _enter_tree() -> void:
	Partida.carpeta = CARPETA_PARTIDAS
	Niveles.registrar(NIVEL_COPIA, "res://escenas/PruebaCuevaTerrafinaConcepto01.tscn")        # para reaparecer y volver del bosque


func _ready() -> void:
	var reglas: Node = get_node_or_null("Reglas")
	if reglas != null:
		reglas.set("SITIOS", SITIOS_TF)
		reglas.set("lab_config", SUELO_TF)
	super()
	# Como en cueva_terra_fina.gd: la luz es la del piloto; las zonas del mapa se quedan con su nombre y su rótulo.
	var z: Node = get_node_or_null("Zonas3D")
	if z != null:
		for zona in z.get("zonas"):
			zona["luz"] = ""
		z.set("_defecto", "")


func _pc_focos() -> Array:
	return SALAS_TF


func _pc_hitos() -> Array:
	return HITOS_TF


func _pc_recorrido() -> Array:
	return RECORRIDO_TF


func _pc_pozos() -> Array:
	return POZOS_TF


func _pc_pozos_v3() -> Array:
	return []
