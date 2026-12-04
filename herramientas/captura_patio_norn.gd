extends "res://herramientas/captura_recipientes_materiales.gd"
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
func _escenario() -> void:
	carpeta_capturas="res://docs/capturas/patio_norn_2026-12-02"
	Norn.forzado=1
	await super._escenario()

func capturar(nombre: String) -> void:
	await super.capturar(nombre)
	# El escenario base libera la escena al terminar: comparar antes de su salida.
	if nombre!="06_restaurado": return
	var piezas: Array = get_nodes_in_group("comparacion_norn")
	var estados: Array[Dictionary] = []
	for pieza in piezas: estados.append(pieza.a_dic().duplicate(true))
	var tecla := InputEventKey.new()
	tecla.keycode=KEY_F8
	tecla.pressed=true
	var muestra: Node = maqueta.get_node("Muestra")
	muestra._unhandled_input(tecla)
	_ok("F8 vuelve a la base",not Norn.activo())
	await super.capturar("07_base")
	muestra._unhandled_input(tecla)
	_ok("F8 recupera adaptación Norn",Norn.activo())
	for i in range(piezas.size()): _ok("F8 no cambia cantidades ni recogida "+str(i),piezas[i].a_dic()==estados[i])
	await super.capturar("08_norn")
