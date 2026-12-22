extends "res://presentacion/acabado_bosque/patina_materiales.gd"
## Comparador local de materiales. F8 alterna los dos acabados.
@export_enum("casa","ruina") var sitio: String = "casa"
var preparado:=false
var activo:=false

func _ready() -> void:
	var lugar=get_parent()
	await lugar.ready
	while not Niveles._lista(get_tree(),lugar):
		await get_tree().process_frame
	for i in 12:
		await get_tree().process_frame
	montar(lugar,sitio)
	activo=true
	preparado=true

func _input(e:InputEvent) -> void:
	if preparado and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8:
		get_viewport().set_input_as_handled()
		if activo:
			restaurar()
			capa.queue_free()
		else:
			ultima=-1.
			montar(get_parent(),sitio)
		activo=not activo

func _exit_tree() -> void:
	if activo:
		restaurar()
