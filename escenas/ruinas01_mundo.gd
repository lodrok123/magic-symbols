extends "res://presentacion/camara_perspectiva_3d.gd"
## RUINAS 01 · GONDEMUNDE (20/12/2026, Pablo: «primero Gondemunde como Ruinas 01»). El estudio de Gondemunde (escenas/gondemunde.gd) dentro de un
## nivel del juego: jugadora, libro, tinta, hechizos y viajes de verdad. El mapa (mundo/datos_nivel/mapas/Ruinas_01.txt) es una rejilla plana sin
## dibujar: suelo, muros y casas los pone el estudio, y lo que choca lo mide la solidez por colisión (sus topes van en Terreno3D.CAPA_SOLIDO).
## Alineación: la columna COL_EJE del mapa va CENTRADA en x = 0 del estudio (el eje del camino) y la fila 0 empieza en z = -Z_NORTE. Centrada y no
## con el borde en el eje: la puerta de la cárcel mide 2,7 m y, con un borde de casilla en el eje, sus jambas tapaban el centro de las dos casillas
## del paso (cerrado para hechizos, enemigos y el recorrido). Así el portón, la puerta de la cárcel y el arco del patio caen en una casilla libre.
## Primera fase: llegada, barrio, cárcel y patio a pie. La rampa de la Torre da Hedra está cerrada abajo (el juego no tiene alturas de 10 m).
## 21/12/2026: con puzles (solo plantillas aceptadas, ver el mapa) y la torre por dentro; los puzles nuevos del inventario esperan al laboratorio de conceptos.

const Gondemunde = preload("res://escenas/gondemunde.gd")
const Obras = preload("res://escenas/gondemunde_obras.gd")
const Fin = preload("res://escenas/ruinas01_fin.gd")
const COL_EJE: int = 9
const Z_NORTE: float = 36.0
const SUELO_ESTUDIO: float = 0.045      ## cota del suelo del estudio (Hedra.NIVEL)

var estudio: Node3D
var obras: Node3D


## El suelo lo pone el estudio: la rejilla no se dibuja.
func _construir_suelo(_dibujar: bool = true) -> void:
	super._construir_suelo(false)


func _antes_de_cargar_partida() -> void:
	super._antes_de_cargar_partida()
	estudio = Gondemunde.new()
	estudio.name = "Gondemunde"
	estudio.incrustado = true
	estudio.jugador = get_node_or_null("Jugador3D") as Node3D
	estudio.position = origen_estudio()
	add_child(estudio)
	# 21/12/2026 (ruta hasta el pantano, bloque 2): las tres obras, la puerta de la torre y sus plantas (escenas/gondemunde_obras.gd).
	obras = Obras.new()
	add_child(obras)
	obras.preparar(estudio, self)
	_activar_solidez_por_nodos()
	# 22/12/2026 (hito 9, Gondemunde): el final de la build al cruzar la última reja. El objetivo escrito lo monta `maqueta_camara.gd` en los cuatro niveles de la ciudad.
	var fin: Node = Fin.new()
	fin.name = "FinRuinas01"
	add_child(fin)


## Dónde va el origen del estudio en el nivel: x = 0 en el centro de la columna COL_EJE, z = -Z_NORTE en el borde norte de la fila 0, y su
## suelo a la altura de los pies del juego.
static func origen_estudio() -> Vector3:
	var c := Vector2i(COL_EJE, 0)
	var centro: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var medio: float = Terreno3D.casilla * 0.5
	return Vector3(centro.x, centro.y - SUELO_ESTUDIO, centro.z - medio + Z_NORTE)
