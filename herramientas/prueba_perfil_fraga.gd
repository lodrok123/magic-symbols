extends "res://herramientas/base_prueba.gd"

func _initialize() -> void:
	await process_frame
	var corta := OS.get_cmdline_user_args().has("--fraga")
	_ok("perfil seleccionado", HiloDemo.acaba_en(HiloDemo.FIN_FRAGA) == corta)
	_ok("campaña", HiloDemo.acaba_en(HiloDemo.FIN_RUINAS01) != corta)
	_ok("retorno", HiloDemo.FINALES[HiloDemo.FIN_FRAGA].casilla == Vector2i(82,5))
	HiloDemo.fin_de_prueba = HiloDemo.FIN_SUMICIO
	_ok("precedencia", HiloDemo.acaba_en(HiloDemo.FIN_SUMICIO))
	HiloDemo.fin_de_prueba = ""
	_cerrar_prueba()
