extends "res://herramientas/escenario_base.gd"
## Comprueba el vacío DESPUÉS del post-paso del lote y un hechizo real del kit demo.
## No automatiza el recorrido completo ni el esquive del mazo.


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (la plataforma quieta sobre la grieta): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	kit_de_pruebas = false
	await cargar("res://escenas/PruebaPtRuinasAssetsCompactas.tscn")
	var puzles: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	var llegada: Node = puzles.nodo("cats5_llegada")
	_ok("la receta incluye la llegada de la sala 6", llegada != null)
	if llegada == null: return
	var destino: Vector2i = llegada.get("celda")
	var hueco: Vector2i = destino + Vector2i(0, 1)
	var borde: Vector2i = destino + Vector2i(0, 2)
	_ok("adaptar_huecos ha creado vacío real", Terreno3D.es_vacio(hueco))
	_ok("el vacío no se pisa, tampoco por el contrato de salto", not Terreno3D.pisable(hueco, 0, true, 2, false))
	_ok("lanza tierra + suelo + flecha", lanzar_a_celda("tierra", ["suelo", "flecha"], destino, borde))
	await avanzar_s(2.0)
	_ok("el hechizo crea plataforma sobre la grieta", Terreno3D.plataformas_tierra.has(hueco))
	_ok("la grieta pasa a ser transitable", Terreno3D.pisable(hueco, 0, true, 2, false))
	colocar_jugador(hueco)
	await avanzar_s(0.5)
	_ok("el jugador se sostiene sin nadar", not jugador.nadando and Terreno3D.celda_de(jugador.position) == hueco and jugador.position.y > -0.5)
	GlifoSuelo.SUELO_AVANZA = avanza_antes
