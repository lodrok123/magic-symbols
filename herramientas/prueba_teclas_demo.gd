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
