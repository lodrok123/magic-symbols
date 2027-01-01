extends SceneTree
## Prueba del recorrido de Monte Sumicio (13/11/2026): salida norte de Bosque 02, encargo de Marimanta y runa de agua.
## 16/12/2026 (ruta de la demo): el bosque del encargo es el de la ruta, BosqueProto02 (`Cartografia.NIVEL_ENCARGO`), con el nodo
## `EncargoMarimanta` (escenas/encargo_marimanta_bosque.gd) que monta la maqueta. Antes era el Bosque_02 antiguo, que ya no está en la ruta.
##   godot --headless --path . --script res://herramientas/prueba_encargo_marimanta.gd
## 1. Bosque 02: la salida a Monte Sumicio está en (82,2) y la entrada de vuelta en (82,5); desde ella se llega a pie a la planta y al nido.
## 2. Los puntos del encargo (planta y nido, en dos claros desde el 11/12, MS-362) no anotan nada antes de recibirlo.
## 3. Monte Sumicio: la audiencia (textos del PPTX) admite a Mid; tras el uniforme, Marimanta da el encargo.
## 4. En Bosque 02 se anotan hito, planta y criatura; la misión pasa a 3/4.
## 5. Marimanta recibe el trabajo y da el tintero. 22/12/2026: el cofre legendario aparece con el uniforme y da el sello de agua (antes aparecía aquí y daba el tintero); el encargo es opcional.

var _fallos := 0
var _f := 0
var _paso := 0
var _mundo: Node
const ESCENA_BOSQUE := "res://escenas/PruebaBosqueProto02.tscn"
const SALIDA := Vector2i(82, 2)
const ENTRADA := Vector2i(82, 5)


func _initialize() -> void:
	Flags.nuevo()
	Misiones.nuevo()
	change_scene_to_file(ESCENA_BOSQUE)


func _ok(cond: bool, texto: String) -> void:
	print(("OK    " if cond else "FALLO ") + texto)
	if not cond:
		_fallos += 1


func _process(_d: float) -> bool:
	_f += 1
	if _f < 90:
		return false
	_f = 0
	match _paso:
		0:
			_bosque_antes()
		1:
			_mundo = current_scene
			change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
		2:
			_sumicio_audiencia_y_encargo()
			change_scene_to_file(ESCENA_BOSQUE)
		3:
			_bosque_encargo()
			change_scene_to_file("res://escenas/PruebaMonteSumicio.tscn")
		4:
			_sumicio_entrega()
		5:
			if String(_visita()._cofre_agua.estado_nombre()) == "apareciendo":
				return false              # la aparición dura ~0,9 s reales; sin ventana los fotogramas van mucho más rápido
			_sumicio_cofre()
			print("FALLOS: %d" % _fallos)
			quit(1 if _fallos > 0 else 0)
	_paso += 1
	return false


func _reglas() -> Node:
	return current_scene.get_node("EncargoMarimanta")


func _bosque_antes() -> void:
	var salida: SalidaNivel3D = null
	var entrada: Node = null
	for n in current_scene.find_children("*", "", true, false):
		if n is SalidaNivel3D and String(n.get("destino")).begins_with("MonteSumicio"):
			salida = n
		if n.is_in_group("entrada_nivel") and String(n.get("nombre")) == "desde_proto02":
			entrada = n
	_ok(salida != null, "1.1 hay salida a MonteSumicio:desde_fraga en Bosque 02")
	if salida != null:
		_ok(Terreno3D.celda_de(salida.global_position) == SALIDA, "1.2 la salida está en %s: %s" % [SALIDA, Terreno3D.celda_de(salida.global_position)])
	_ok(entrada != null and Terreno3D.celda_de((entrada as Node3D).global_position) == ENTRADA, "1.3 la entrada desde_proto02 está en %s" % ENTRADA)
	var reglas := _reglas()
	_ok(reglas != null and (reglas.get("marcas") as Array).size() == 2, "1.4 el nodo del encargo está y ha puesto el helecho y el nido")
	var a_pie: Dictionary = _a_pie(ENTRADA)
	_ok(a_pie.has(reglas.celda_planta) and a_pie.has(reglas.celda_criatura), "1.5 desde la entrada se llega a pie a la planta %s y al nido %s" % [reglas.celda_planta, reglas.celda_criatura] + "  (planta %s · nido %s)" % [a_pie.has(reglas.celda_planta), a_pie.has(reglas.celda_criatura)])
	var planta: Vector2i = reglas.celda_planta
	var p := Terreno3D.centro_de(planta, Terreno3D.y_pies(planta)) + Vector3(1.2, 0, 0)
	_ok(reglas.encargo_cercano(p) == 1, "2.1 junto a la planta, E apunta al encargo")
	_ok(EncargoMarimanta.anotar(1) == String(EncargoMarimanta.SIN_ENCARGO[1]) and not Flags.i().tiene(EncargoMarimanta.PLANTA),
		"2.2 sin encargo no se anota nada")
	_ok(Cartografia.nivel == "BosqueProto02" and Cartografia.alto() == 84 and Cartografia.ancho() == 96, "2.3 el mapa de Bosque 02 está preparado (96×84): %s %d×%d" % [Cartografia.nivel, Cartografia.ancho(), Cartografia.alto()])
	_ok(not Cartografia.registrar(ENTRADA) and Cartografia.porcentaje() == 0, "2.4 sin encargo el mapa está bloqueado y no registra")
	_ok(Cartografia.salidas.any(func(s: Dictionary) -> bool: return s["celda"] == SALIDA and s["nombre"] == "Monte Sumicio"),
		"2.5 el mapa marca la salida como «Monte Sumicio»: %s" % str(Cartografia.salidas))


## Las casillas a las que se llega a pie desde `inicio` sin abrir puertas ni resolver puzles (sin agua).
func _a_pie(inicio: Vector2i) -> Dictionary:
	var cola: Array = [inicio]
	var vistas := {inicio: true}
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if not vistas.has(n) and not Terreno3D.bloqueada(n) and not Terreno3D.es_vacio(n) and not Terreno3D.es_agua(n):
				vistas[n] = true
				cola.append(n)
	return vistas


func _visita() -> Node:
	return current_scene.get_node("Visita")


func _sumicio_audiencia_y_encargo() -> void:
	var v := _visita()
	var maq := current_scene.get_node("Maqueta")
	for i in range(v.AUDIENCIA.size()):
		v._hablar_con_marimanta()
	_ok(Flags.i().tiene(v.ADMISION), "3.1 tras la audiencia (%d líneas del PPTX) Mid queda admitida" % v.AUDIENCIA.size())
	v._marimanta_despues()
	_ok(not EncargoMarimanta.recibido(), "3.2 sin el uniforme Marimanta no da el encargo")
	var mid: Node3D = v._mid
	mid.position = maq.cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	_ok(Flags.i().tiene(v.COFRE_UNIFORME), "3.3 se recoge el uniforme")
	# 22/12/2026: el cofre legendario aparece con el uniforme y da el agua; el encargo (opcional) va después. Abrirlo de verdad: prueba_sumicio_agua.gd; aquí se da por abierto.
	_ok(not v._cofre_agua.esta_oculto(), "3.3b con el uniforme aparece el cofre legendario")
	v._marimanta_despues()
	_ok(not EncargoMarimanta.recibido(), "3.3c antes del agua, Marimanta manda al cofre y no da el encargo")
	EncargoMarimanta.dar_sello_agua()
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	for i in range(v.ENCARGO.size()):
		v._marimanta_despues()
	_ok(EncargoMarimanta.recibido(), "3.4 Marimanta da el encargo")
	_ok(Misiones.i().estado(EncargoMarimanta.MISION) == "activa", "3.5 la misión «Trabajo de campo» está activa en el diario")
	_ok(v._cofre_agua != null and not v._cofre_agua.esta_oculto(), "3.6 el cofre legendario (el agua) ya está a la vista desde el uniforme")


func _bosque_encargo() -> void:
	var reglas := _reglas()
	for c in [reglas.celda_planta, reglas.celda_criatura]:
		var p := Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3(1.2, 0, 0)
		var j: int = reglas.encargo_cercano(p)
		if j >= 0:
			print("   ", EncargoMarimanta.anotar(j))
	_ok(EncargoMarimanta.pasos_hechos() == 2 and not EncargoMarimanta.listo_para_entregar(), "4.1 planta y criatura anotadas; falta el mapa")
	# Andar por todo lo que se pisa HOY desde la entrada norte (sin abrir puertas ni resolver puzles) y cartografiar.
	var vistas: Dictionary = _a_pie(ENTRADA)
	for c in vistas:
		Cartografia.registrar(c)
	print("   casillas a pie: %d  · cartografiado: %d %%" % [vistas.size(), Cartografia.porcentaje()])
	_ok(Cartografia.porcentaje() >= Cartografia.META, "4.0 andando por lo accesible sin puzles se llega al %d %% (hay %d %%)" % [Cartografia.META, Cartografia.porcentaje()])
	EncargoMarimanta.sincronizar()
	_ok(Flags.i().tiene(EncargoMarimanta.MAPA), "4.1b el objetivo del mapa queda cumplido")
	_ok(Misiones.i().progreso(EncargoMarimanta.MISION) == Vector2i(3, 4), "4.2 la misión va 3/4: %s" % Misiones.i().progreso(EncargoMarimanta.MISION))
	_ok(EncargoMarimanta.listo_para_entregar(), "4.3 listo para entregar")


func _sumicio_entrega() -> void:
	var v := _visita()
	for i in range(v.ENTREGA.size()):
		v._marimanta_despues()
	_ok(Flags.i().tiene(EncargoMarimanta.ENTREGADO), "5.1 Marimanta recibe el trabajo de campo")
	_ok(Misiones.i().estado(EncargoMarimanta.MISION) == "completa", "5.2 la misión se completa")
	_ok(Flags.i().tiene(EncargoMarimanta.TINTERO), "5.3 Marimanta da el tintero en mano (22/12: premio del encargo opcional; ya no hay cofre para él)")


func _sumicio_cofre() -> void:
	var v := _visita()
	var mid: Node3D = v._mid
	mid.position = v._nodo_cofre_agua.global_position + Vector3(0, 0, 1.0)
	_ok(not v._ante_cofre_agua(), "5.4 el cofre del agua ya estaba abierto: no hay nada que abrir")
	_ok(Flags.i().tiene(EncargoMarimanta.COFRE_AGUA) and Repertoire.element_active("agua"), "5.5 el agua sigue en el libro al volver a Sumicio (la rearma la visita)")
	_ok(Mejoras.nivel(Tinta.MEJORA_TINTERO) >= 1, "5.6 el tintero entró en las mejoras")
