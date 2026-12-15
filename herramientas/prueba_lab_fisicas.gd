extends SceneTree
## 15/12/2026 · Laboratorio general de físicas: el menú lee los casos, todos apuntan a algo que existe, abre uno de escena y uno de mapa, pasa al siguiente y vuelve.
##   godot --headless --path . --script res://herramientas/prueba_lab_fisicas.gd

var _fallos := 0


func _ok(nombre: String, bien: bool, detalle: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + detalle if detalle != "" else ""))
	if not bien:
		_fallos += 1


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	change_scene_to_file("res://laboratorios/LabFisicas.tscn")
	await _esperar(6)
	var menu := get_first_node_in_group(LabFisicas.GRUPO) as LabFisicas
	_ok("El menú se monta colgado de la raíz", menu != null and menu.get_parent() == root)
	if menu == null:
		print("FALLOS: %d" % _fallos)
		quit(1)
		return
	_ok("Lee los casos", menu.casos.size() >= 10, "%d casos" % menu.casos.size())
	_ok("Todos los casos apuntan a algo que existe", menu.avisos.is_empty(), str(menu.avisos))
	var ids := {}
	for c in menu.casos:
		ids[String(c.get("id", ""))] = true
	_ok("Ids sin repetir", ids.size() == menu.casos.size())
	_ok("Arranca en el menú", menu.indice == -1 and menu._panel.visible and not menu._barra.visible)
	# Un caso de MAPA: la sala genérica.
	var i_mapa := menu.indice_de("puente")
	_ok("Abre el caso de mapa", i_mapa >= 0 and menu.abrir(i_mapa))
	await _esperar(40)
	var sala: Node = current_scene
	_ok("Es la sala genérica con el mapa pedido", sala != null and sala.name == "SalaFisica" and String(sala.get("nivel")) == "PuenteTablas")
	var reglas: Node = sala.get_node_or_null("Reglas") if sala != null else null
	_ok("La sala genérica monta las piezas del mapa sin avisos", reglas != null and reglas.get("puzles") != null and (reglas.get("puzles") as Puzle3D).avisos.is_empty() and (reglas.get("puzles") as Puzle3D).nodo("puente") is PuenteTablas3D)
	_ok("Enseña la pista del caso", reglas != null and String(reglas.estado.text).contains("PUENTE DE TABLAS") and String(reglas.estado.text).contains("foso"))
	_ok("Dentro de un caso se ve la barra y no el menú", not menu._panel.visible and menu._barra.visible and menu._barra.text.contains("Puente de tablas"))
	_ok("El menú sigue vivo tras cambiar de escena", is_instance_valid(menu) and menu.is_inside_tree())
	# Siguiente: un caso de ESCENA.
	_ok("F8 pasa al siguiente", menu.siguiente(1) and menu.indice == i_mapa + 1)
	await _esperar(40)
	_ok("Abre la escena propia del caso", current_scene != null and current_scene.scene_file_path == String(menu.casos[i_mapa + 1]["escena"]), str(current_scene.scene_file_path if current_scene != null else ""))
	_ok("F7 vuelve al anterior", menu.siguiente(-1) and menu.indice == i_mapa)
	await _esperar(20)
	# Vuelta al menú.
	menu.al_menu()
	await _esperar(6)
	_ok("F10 vuelve al menú", menu.indice == -1 and menu._panel.visible and current_scene != null and current_scene.name == "LabFisicas")
	_ok("No se duplica el menú", get_nodes_in_group(LabFisicas.GRUPO).size() == 1)
	_ok("Del último se pasa al primero", menu.abrir(menu.casos.size() - 1) and menu.siguiente(1) and menu.indice == 0)
	await _esperar(20)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)