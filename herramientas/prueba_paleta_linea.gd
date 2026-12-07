extends "res://herramientas/escenario_base.gd"
## LA LÍNEA EN LA PALETA DE PRUEBAS (28/11; Pablo: «mira cómo no sale el muro»: con Tierra + «Línea» de la paleta F1 salía la losa «Plataforma de tierra»). La paleta ponía el sello del REPERTORIO (`linea`),
## que no es un glifo de la receta (los de la receta son `linea_z`, vertical, y `linea_x`, horizontal: los pone el trazo dibujado según su orientación), así que el hechizo se quedaba en tierra sola.
## Aquí, en tierra firme (Sala de la Coca), con la jugadora en (12,8) mirando al norte:
##   1. la paleta ofrece DOS botones de línea, vertical y horizontal, y ninguno pone `linea` a secas;
##   2. tierra + el botón VERTICAL levanta el muro de tierra (bloque con altura), no la losa;
##   3. tierra + el botón HORIZONTAL son las púas (un haz: ni bloque ni losa);
##   4. el sello `linea` a secas (lo que ponía antes la paleta) sigue dando la losa: por eso se quita de la paleta.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_paleta_linea.gd

const DESDE: Vector2i = Vector2i(12, 8)
const DELANTE: Vector2i = Vector2i(12, 6)
const PALETA: Script = preload("res://presentacion/ui/rune_palette.gd")


func _limpiar() -> void:
	for pl in lanzador._plataformas_tierra.duplicate():
		lanzador._deshacer_plataforma_tierra(pl)
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for sv in lanzador._solideces_v2.duplicate():
		if is_instance_valid(sv):
			lanzador._solideces_v2.erase(sv)
			(sv as Node).queue_free()
	await avanzar_s(0.6)


## Compone tierra + `glifo` como la paleta (place_element / place_sigil) y lo lanza hacia el norte. Devuelve {salio, bloques, altura, losas}.
func _lanzar(glifo: String) -> Dictionary:
	await _limpiar()
	colocar_jugador(DESDE)
	await avanzar_s(0.2)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil(glifo)
	lanzador.cooldown_left[0] = 0.0
	var salio: bool = lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(DELANTE, Terreno3D.y_pies(DELANTE)), Vector3(0, 0, -1))
	await avanzar_s(0.8)
	var altura: int = 0
	for y in range(4, 9):
		for x in range(10, 15):
			altura = maxi(altura, Terreno3D.altura_en(Vector2i(x, y)))
	return {"salio": salio, "bloques": lanzador._bloques.size(), "altura": altura, "losas": Terreno3D.plataformas_tierra.size()}


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaCoca.tscn", true)
	if maqueta == null or lanzador == null:
		return
	Repertoire.activate_all()
	Hechizo.MURO_POR_GEOMETRIA = true
	var co: Coca3D = get_first_node_in_group("coca") as Coca3D
	if co != null:
		co.set_physics_process(false)
	# 1 · los botones de la paleta
	var paleta: Control = PALETA.new()
	root.add_child(paleta)
	await avanzar_s(0.3)
	var glifos_paleta: Array = paleta.call("glifos_que_pone") if paleta.has_method("glifos_que_pone") else []
	_ok("1 la paleta ofrece la línea VERTICAL (`linea_z`) y la HORIZONTAL (`linea_x`), y no el sello `linea` a secas", glifos_paleta.has("linea_z") and glifos_paleta.has("linea_x") and not glifos_paleta.has("linea"), str(glifos_paleta))
	paleta.queue_free()
	# 2 · vertical = muro
	var v: Dictionary = await _lanzar("linea_z")
	_ok("2 tierra + línea VERTICAL levanta el muro de tierra (bloque con altura) y no la losa", bool(v["salio"]) and int(v["bloques"]) >= 1 and int(v["altura"]) >= 1 and int(v["losas"]) == 0, str(v))
	# 3 · horizontal = púas
	var hz: Dictionary = await _lanzar("linea_x")
	_ok("3 tierra + línea HORIZONTAL son las púas: ni bloque ni losa", bool(hz["salio"]) and int(hz["bloques"]) == 0 and int(hz["altura"]) == 0 and int(hz["losas"]) == 0, str(hz))
	# 4 · el sello a secas (lo de antes) = la losa
	var s: Dictionary = await _lanzar("linea")
	# 7/12/2026 (Pablo): la tierra sola ya no es la losa sino la piedra escudo que levita (sin plataformas); lo que importa sigue igual: NO es el muro.
	_ok("4 el sello `linea` a secas (lo que ponía antes la paleta) se queda en tierra sola (la piedra que levita), no el muro: por eso sale de la paleta", lanzador.piedra_tierra() != null and int(s["losas"]) == 0 and int(s["bloques"]) == 0, str(s))
	await _limpiar()
