extends SceneTree
## EL MAPA QUE ENSEÑA MARIMANTA, DE BASE EN CUALQUIER NIVEL (22/12/2026, Pablo).
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_mapa_natural.gd
## 1. Los datos: bioma, nombres de lugares (sin las salas de puzle) y salidas de los niveles de la ruta.
## 2. En un nivel que no es el del encargo (la cueva del Canouro) no se apunta nada antes de Marimanta y sí después, andando.
## 3. En Monte Sumicio, sin haber pasado por la Fraga en esta sesión, el mapa que se ve es el del bosque del encargo, y Mid no está en él.
## 4. La senda: una mancha de casillas pisadas se queda en líneas, y dos tramos que se cruzan siguen unidos.

const OTRO := "res://escenas/PruebaPtCanouroJefe.tscn"
const SUMICIO := "res://escenas/PruebaMonteSumicio.tscn"

var _fallos: int = 0


func _initialize() -> void:
	_correr.call_deferred()


func _ok(cond: bool, texto: String) -> void:
	print(("OK    " if cond else "FALLO ") + texto)
	if not cond:
		_fallos += 1


func _esperar(n: int) -> void:
	for _i in range(n):
		await process_frame


func _correr() -> void:
	Flags.nuevo()
	Misiones.nuevo()
	_datos()
	_senda()
	await _otro_nivel()
	await _sumicio()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _datos() -> void:
	for par in [["Cueva_Terrafina", "cueva"], ["Bosque01Prototipo01", "bosque"], ["BosqueProto02", "bosque"], ["BosqueCabana", "bosque"]]:
		_ok(Cartografia.preparar_desde_mapa(par[0]) and Cartografia.bioma == par[1], "1.1 %s se dibuja como %s: %s" % [par[0], par[1], Cartografia.bioma])
	var nombres: Array = Cartografia.lugares.map(func(l: Dictionary) -> String: return l["nombre"])
	_ok(nombres.has("El calvero de los goblins"), "1.2 los claros con rótulo tienen nombre: %s" % str(nombres))
	Cartografia.preparar_desde_mapa("Bosque01Prototipo01")
	_ok(not Cartografia.lugares.any(func(l: Dictionary) -> bool: return String(l["nombre"]).begins_with("La antorcha")), "1.3 las salas de puzle no se rotulan")
	_ok(Cartografia.salidas.any(func(s: Dictionary) -> bool: return s["nombre"] == "Cueva de Terra Fina"), "1.4 las salidas llevan nombre legible: %s" % str(Cartografia.salidas))


func _senda() -> void:
	var mancha: Dictionary = {}
	for y in range(3):
		for x in range(20):
			mancha[Vector2i(x, y)] = true
	for y in range(3, 14):
		mancha[Vector2i(10, y)] = true
	PaginaMapa._adelgazar(mancha)
	var cruces: int = 0
	for c in mancha:
		if PaginaMapa._vecinas(mancha, c).size() >= 3:
			cruces += 1
	_ok(mancha.size() < 36 and mancha.size() > 20, "4.1 una franja de 3 casillas de ancho se queda en una línea: %d casillas" % mancha.size())
	_ok(cruces >= 1, "4.2 el ramal sigue unido a la línea (%d cruce)" % cruces)


func _otro_nivel() -> void:
	change_scene_to_file(OTRO)
	await _esperar(90)
	var nivel: String = String(current_scene.get("nivel"))
	_ok(Cartografia.nivel == nivel and Cartografia.alto() > 0, "2.1 el nivel prepara su mapa: %s" % Cartografia.nivel)
	_ok(not Cartografia.desbloqueado() and Cartografia.porcentaje() == 0, "2.2 antes de Marimanta no se apunta nada (%d %%)" % Cartografia.porcentaje())
	Flags.i().poner(EncargoMarimanta.RECIBIDO)
	await _esperar(45)
	var antes: int = Cartografia.porcentaje()
	_ok(antes > 0 and Cartografia.jugador.x >= 0, "2.3 con la habilidad se dibuja alrededor de Mid (%d %%, casilla %s)" % [antes, Cartografia.jugador])
	var jug: Node3D = current_scene.get("_jugador")
	jug.position = Terreno3D.centro_de(Cartografia.jugador + Vector2i(0, -4))
	await _esperar(45)
	_ok(Cartografia.porcentaje() > antes, "2.4 al andar, crece (%d %% → %d %%)" % [antes, Cartografia.porcentaje()])
	_ok(Cartografia.porcentaje_de(nivel) == int(Flags.i().valor("mapa.%s.porcentaje" % nivel.to_lower(), 0)), "2.5 queda guardado en las flags")


func _sumicio() -> void:
	Cartografia.preparar("", PackedStringArray())
	change_scene_to_file(SUMICIO)
	await _esperar(90)
	_ok(Cartografia.nivel == Cartografia.NIVEL_ENCARGO and Cartografia.alto() > 0, "3.1 en Monte Sumicio se ve el mapa de la Fraga: %s" % Cartografia.nivel)
	_ok(Cartografia.jugador.x < 0 and Cartografia.porcentaje() == 0, "3.2 y Mid no está en él ni apunta nada desde allí")
