extends "res://herramientas/prueba_camino_transitable.gd"
## Reutiliza el recorrido de precisión con el acabado C y vuelve al inicio real.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_camino_bosque_c.gd


## El nivel es siempre el mismo (el laboratorio monta el Bosque 01), así que no pide argumento como su padre.
func _escenario() -> void:
	await _comprobar("Bosque01Prototipo01")


func cargar(_ruta: String = RUTA_BOSQUE, usar_escena: bool = false, fotogramas_max: int = 600) -> Node:
	var escena := await super.cargar("res://laboratorios/SantuarioABC.tscn",usar_escena,fotogramas_max)
	var lab = escena.get_node("Comparador")
	for i in 300:
		if lab.listo and lab.linde.preparado:
			break
		await process_frame
	_ok("Laboratorio preparado", lab.listo and lab.linde.preparado)
	if lab.listo:
		lab.poner(2)
		colocar_jugador(Vector2i(30,87))
		escena._camara_salto = true
		await avanzar(5)
		_ok("C desde el inicio",lab.modo==2 and celda_jugador()==Vector2i(30,87))
	return escena

