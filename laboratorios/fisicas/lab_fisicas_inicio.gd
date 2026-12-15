extends Node
## 15/12/2026 · Escena de entrada del laboratorio general de físicas: asegura el menú (LabFisicas) y, con `-- <id>`, abre ese caso.

static var _arg_usado: bool = false


func _ready() -> void:
	call_deferred("_arrancar")


func _arrancar() -> void:
	var menu: LabFisicas = LabFisicas.asegurar(get_tree())
	if _arg_usado:
		return
	_arg_usado = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and menu.indice_de(args[0]) >= 0:
		menu.abrir(menu.indice_de(args[0]))