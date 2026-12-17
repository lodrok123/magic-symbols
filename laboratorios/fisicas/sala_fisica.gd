extends "res://presentacion/prueba_test2.gd"
## 15/12/2026 · Sala genérica del laboratorio de físicas: monta el mapa del caso abierto (`LabFisicas.caso_actual.mapa`) con el kit de pruebas,
## agua física y el fuego nuevo, y le cuelga las reglas genéricas (sus piezas y puzles del .txt). Un caso nuevo no necesita ni escena ni guion.

const ReglasFisica = preload("res://laboratorios/fisicas/reglas_fisica.gd")


func _init() -> void:
	nivel = String(LabFisicas.caso_actual.get("mapa", "PuenteTablas"))
	kit = String(LabFisicas.caso_actual.get("kit", "pruebas"))
	# `suelo` en el caso: partes del paquete Interacciones que se encienden SOLO en esta sala (en la campaña están apagadas).
	var suelo: Array = LabFisicas.caso_actual.get("suelo", [])
	EstadosSuelo3D.ascuas_demo = "ascuas" in suelo
	EstadosSuelo3D.busca_charco = "charco" in suelo
	tree_exiting.connect(func():
		EstadosSuelo3D.ascuas_demo = false
		EstadosSuelo3D.busca_charco = false)
	agua_fisica = true
	fuego_nuevo = true
	var reglas_nodo := ReglasFisica.new()
	reglas_nodo.name = "Reglas"
	add_child(reglas_nodo)