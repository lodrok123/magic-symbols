extends "res://escenas/pt_gatipedro.gd"
## 31/12/2026 · LA DESPENSA DE LOS GATIPEDROS (nivel PtDespensaGatipedros, tools\probar_despensa_gatipedros.cmd): cuatro capturas aceptadas por Pablo
## (docs/conceptos/gatipedros_terrafina/tanda.json), fuera de la ruta. Todo lo demás (ayuda, teclas, reinicio) es de la sala del Gatipedro; aquí solo
## cambian el mapa y las luces de cada situación.

const MAPA_DESPENSA: String = "res://mundo/datos_nivel/mapas/PtDespensaGatipedros.txt"
## 1 · dormilón · 2 · pasillo de dos bocas · 3 · otra orilla (orilla de Mid y la del gato) · 4 · aguador.
const LUCES_DESPENSA: Array[Vector2i] = [Vector2i(3, 9), Vector2i(7, 9), Vector2i(12, 8), Vector2i(15, 7), Vector2i(18, 8),
	Vector2i(23, 9), Vector2i(22, 4), Vector2i(24, 3), Vector2i(29, 8), Vector2i(32, 7), Vector2i(35, 8)]


func _ready() -> void:
	ruta_mapa = MAPA_DESPENSA
	luces = LUCES_DESPENSA
	super()
