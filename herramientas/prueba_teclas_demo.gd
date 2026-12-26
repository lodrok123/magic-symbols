extends "res://herramientas/escenario_base.gd"
## MS-75 (7/12/2026): en los kits de demo no responden las teclas de prueba. Sin ventana:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_teclas_demo.gd
## Carga un nivel con kit de demo (`PruebaPtNuevos1`, kit proto_bosques) y comprueba que F1 no abre la paleta de runas, que P y K no esconden
## los efectos ni los objetos, que F7 no cambia el pigmento y que el zoom (+) sigue valiendo. Después, con `Repertoire.DEPURACION_EN_DEMO = true`,
## que P y F1 vuelven a responder.

const ESCENA_DEMO: String = "res://escenas/PruebaPtNuevos1.tscn"


func _pulsar(k: Key) -> void:
	_tecla(k, true)
	await avanzar(2)
	_tecla(k, false)
	await avanzar(2)


func _paleta() -> Control:
	for n in root.find_children("*", "PanelContainer", true, false):
		var s: Script = (n as Node).get_script()
		if s != null and s.resource_path.ends_with("rune_palette.gd"):
			return n as Control
	return null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false                      # el kit REAL de la escena: de demo
	await cargar(ESCENA_DEMO, false)
	if maqueta == null:
		return
	Repertoire.DEPURACION_EN_DEMO = false
	_ok("0 el kit es de demo", Repertoire.kit_de_demo, "kit %s" % str(maqueta.get("kit")))
	_ok("0 sin teclas de prueba", not Repertoire.teclas_de_prueba())
	var paleta: Control = _paleta()
	_ok("0 la paleta está montada y oculta", paleta != null and not paleta.visible)

	await _pulsar(KEY_F1)
	_ok("1 F1 no abre la paleta", paleta != null and not paleta.visible)

	var efectos: Node3D = maqueta.get("_efectos")
	var props: Node3D = maqueta.get("_props")
	var ef0: bool = efectos.visible
	var pr0: bool = props.visible
	await _pulsar(KEY_P)
	await _pulsar(KEY_K)
	_ok("2 P no esconde los efectos", efectos.visible == ef0)
	_ok("2 K no esconde los objetos", props.visible == pr0)

	var pig0: String = jugador.tinta.nombre_pigmento()
	await _pulsar(KEY_F7)
	_ok("3 F7 no cambia el pigmento", jugador.tinta.nombre_pigmento() == pig0, "%s → %s" % [pig0, jugador.tinta.nombre_pigmento()])

	var cam: Camera3D = maqueta.get("_camara")
	var tam0: float = cam.size
	await _pulsar(KEY_EQUAL)
	_ok("4 el zoom sigue valiendo", cam.size < tam0, "%.2f → %.2f" % [tam0, cam.size])

	Repertoire.DEPURACION_EN_DEMO = true
	await _pulsar(KEY_P)
	_ok("5 con DEPURACION_EN_DEMO, P vuelve a esconder los efectos", efectos.visible != ef0)
	await _pulsar(KEY_P)
	await _pulsar(KEY_F1)
	_ok("5 con DEPURACION_EN_DEMO, F1 abre la paleta", paleta != null and paleta.visible)
	Repertoire.DEPURACION_EN_DEMO = false
	await _cueva()


## 26/12: la cueva de la demo no se teletransporta con Ctrl+número, ni cambia de luz con Alt+número ni de suelo con Alt+flechas.
func _cueva() -> void:
	await cargar("res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn", false)
	if maqueta == null:
		return
	var reglas: Node = maqueta.get_node("Reglas")
	for _i in 200:
		if reglas.get("lab") != null and int(reglas.get("lab").get("actual")) >= 0:
			break
		await avanzar(3)
	_ok("6 cueva: sin teclas de prueba", not Repertoire.teclas_de_prueba())
	var donde: Vector2i = celda_jugador()
	var luz: int = int(reglas.call("luz_actual"))
	var suelo: int = int(reglas.get("lab").get("actual")) if reglas.get("lab") != null else -1
	for k in [KEY_1, KEY_3, KEY_5]:
		await _con(k, false)
		await _con(k, true)
	await _con(KEY_RIGHT, true)
	_ok("6 cueva: Ctrl+número no teletransporta", celda_jugador() == donde, "%s → %s" % [str(donde), str(celda_jugador())])
	_ok("6 cueva: Alt+número no cambia la luz", int(reglas.call("luz_actual")) == luz)
	_ok("6 cueva: Alt+flecha no cambia el suelo", reglas.get("lab") == null or int(reglas.get("lab").get("actual")) == suelo)
	Repertoire.DEPURACION_EN_DEMO = true
	await _con(KEY_5, true)
	_ok("7 cueva: con DEPURACION_EN_DEMO, Alt+5 cambia la luz", int(reglas.call("luz_actual")) == 4, str(reglas.call("luz_actual")))
	Repertoire.DEPURACION_EN_DEMO = false


## Una tecla con Alt (o con Ctrl).
func _con(k: Key, alt: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	ev.alt_pressed = alt
	ev.ctrl_pressed = not alt
	root.push_input(ev)
	await avanzar(2)
