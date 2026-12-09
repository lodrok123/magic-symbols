extends "res://laboratorios/piloto_cueva/piloto_cueva_v5.gd"
## ESCENA COMPLETA DE LA CUEVA DE TERRA FINA (9/12/2026). Pablo: «revisa todos los elementos usados para ver si podemos montar una escena con
## terrafina» y, a la pregunta del mapa, «Sí, el rehecho». Plan y estado: docs/ESCENA_TERRAFINA_INVENTARIO_2026-12-09.md.
##
## QUÉ ES. El nivel REHECHO de la ruta (mapa Cueva_Terrafina: pasillo con ramales y 8 puzles aceptados, salidas y gatopedros) con las capas
## de arte aceptadas encima, sin tocar el mapa:
##   1 · muros de Lost Cave homogéneos (lajas finas en los tabiques) y el suelo de la prueba 59 (escenas/cueva_suelo_lab.gd);
##   2 · luz tenue con antorchas y el reparto de sombras del piloto V3 (4 luces con sombra);
##   3 · el vestido del piloto de cueva V5 (zócalo, masas, musgo plano, raíces, hitos, recorrido, oclusión) sobre ESTE mapa;
##   el vestido base (plantas, piedras, antorchas de pared) está en Cueva_Terrafina_vestido.txt (tools/vestido_cueva_terra_fina.py).
## Hereda del piloto V5 (que hereda V4 → V1 → laboratorio de cámara → maqueta). Lo que el piloto ataba a su mapa de prueba (focos, temas,
## hitos, recorrido, pozos de luz) se da aquí con las salas del mapa rehecho, por los ganchos `_pc_*`.
##
## TECLAS: las del piloto (Ctrl+F1 piloto / base, Ctrl+F2 V5 / V3, Ins cámara: arranca en la cámara A de los pilotos, aún sin decidir (MS-309); Ins dos veces = la del juego), las de la prueba de luz
## (Alt+1…8 luces, Ctrl+1…7 salas) y las del laboratorio de suelo (Alt+→ / Alt+← pruebas; arranca en la 59).
##
## PABLO: las salas, temas e hitos se cambian en las constantes de abajo.

## Sala del piloto (nombre de su tabla TEMAS) de cada zona con nombre del mapa rehecho, y casilla de su foco (antorcha de pie de la sala).
## Un mismo nombre en dos salas = mismo tema. «mina» es la galería grande de los gatopedros (sin puzle: ahí van los aperos y el frente).
## Sala del piloto (nombre de su tabla TEMAS) de cada zona del mapa rehecho y casilla de su foco: la antorcha de pie de la sala, JUNTO A UNA
## PARED y lejos de las piezas de puzle (en el centro tapaba a la jugadora y estorbaba en los puzles). La sala se reparte por el suelo desde
## estas casillas. Un mismo nombre en dos salas = mismo tema. «mina» es la galería grande de los gatopedros (sin puzle: aperos y frente).
const SALAS_TF: Array = [
	["boca", Vector2i(10, 46)],              # claro_0 · La entrada
	["galeria_oeste", Vector2i(7, 40)],      # pz_vagoneta_pista · La vía de la vagoneta
	["galeria_este", Vector2i(7, 32)],       # pz_vagoneta_boton · La vagoneta contra el muro
	["mina", Vector2i(25, 34)],              # galería de los gatopedros (sin zona con nombre)
	["santuario", Vector2i(41, 29)],         # pz_rele_braseros · El relé de braseros
	["santuario_este", Vector2i(28, 20)],    # pz_braseros_premio · Tres braseros y la savia
	["charca", Vector2i(20, 27)],            # pz_barril_muro · El muro que suena hueco
	["este", Vector2i(46, 21)],              # pz_braseros_puerta · Dos braseros que abren
	["setas", Vector2i(44, 20)],             # pz_pista_dos_piedras · La pista de las dos piedras
	["cristales", Vector2i(55, 20)],         # pz_cristal_receptor · El cristal dormido
	["setas", Vector2i(66, 14)],             # claro_13 · El cofre de la línea
	["boca", Vector2i(75, 2)],               # claro_15 · Sala de la salida
]
## Hitos (uno por sala elegida): en salas SIN puzle o lejos de sus piezas.
const HITOS_TF: Array = [["mina", "frente", ""], ["boca", "raiz", "barrido"], ["cristales", "cristales", ""]]
## Salas con el desgaste del recorrido pintado en el suelo.
const RECORRIDO_TF: Array = ["mina"]
## Pozos de luz (claraboyas): [casilla x, casilla y, radio en casillas].
## (sin pozo en la sala del cofre de la línea: con la cámara alta la mancha salía blanca y quemada)
const POZOS_TF: Array = [[26.5, 38.5, 1.5]]


## Para el laboratorio de suelo (prueba 59) en ESTE mapa: tres zonas húmedas con causa (rincones; no hay agua en el nivel rehecho) y dos
## grupos de lajas fijos; el tramo de rampa no se usa (sin agua). Formato de cueva_suelo_lab.gd.
const SUELO_TF: Dictionary = {
	"ZONAS_HUMEDAS": [
		[Vector2(20.9, 34.9), Vector2(1.7, 0.9), 0.0, ["lost_fern_a", "helechos_cueva", "lost_wallgrassclump_a", "lost_smallmushrooms_a"]],   # galería: rincón noroeste
		[Vector2(30.6, 41.6), Vector2(1.6, 0.8), 0.0, ["lost_wallgrassclump_b", "lost_roundleaf_cluster", "lost_smallmushrooms_b"]],            # galería: rincón sureste
		[Vector2(61.4, 16.0), Vector2(0.8, 1.7), 0.0, ["lost_fern_a", "shd_fern_01", "lost_smallmushrooms_c"]],                                 # sala del cofre de la línea
	],
	"LAJAS_FIJAS": [Vector2i(21, 40), Vector2i(66, 16)],
	"TRAMO_SUELO": Vector2i(-50, -50),
}
## Salas para Ctrl+1…7 y para las capturas: [nombre, casilla].
const SITIOS_TF: Array = [["entrada", Vector2i(9, 49)], ["galeria_gatopedros", Vector2i(26, 38)], ["rele_braseros", Vector2i(34, 30)],
	["pista_dos_piedras", Vector2i(40, 14)], ["cristal_dormido", Vector2i(55, 18)], ["cofre_linea", Vector2i(64, 15)], ["salida", Vector2i(76, 5)]]


func _ready() -> void:
	var reglas: Node = get_node_or_null("Reglas")
	if reglas != null:
		reglas.set("SITIOS", SITIOS_TF)
		reglas.set("lab_config", SUELO_TF)
	super()
	# Las zonas del mapa real (`; zona … cueva`) ponían la luz azul «cueva» al entrar en cada sala, encima de la del piloto (los mapas de prueba no
	# tienen zonas). Se quedan sin luz (LuzZona3D no hace nada con un nombre que no existe) y conservan su nombre y su rótulo.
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
