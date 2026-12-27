extends "res://herramientas/base_prueba.gd"
## Tope de la cámara lenta (GuardiaTiempo, 13/11/2026): una escala lenta que se queda puesta vuelve a 1 a los 2 s reales;
## los efectos cortos (cámara lenta del último enemigo, ~0,7 s) no se tocan.
##   godot --headless --path . --script res://herramientas/prueba_guardia_tiempo.gd

var _paso := 0
var _f := 0
var _t0 := 0


func _initialize() -> void:
	change_scene_to_file("res://escenas/PruebaBosque02.tscn")


## 27/12/2026: hereda del padre común para esperar las lecturas en segundo plano antes de salir (daba 20 errores de precarga cortada).
## Aquí el orden es (condición, texto); el del padre es (texto, condición).
func _si(c: bool, t: String) -> void:
	_ok(t, c)


func _process(_d: float) -> bool:
	_f += 1
	match _paso:
		0:
			if _f < 120:
				return false
			_si(current_scene.get_node_or_null("GuardiaTiempo") != null, "1 el nivel monta el guardián del tiempo")
			# Un efecto corto como la cámara lenta del último enemigo: 0,7 s a 0,3 y vuelve solo.
			Engine.time_scale = 0.3
			_t0 = Time.get_ticks_msec()
			_paso = 1
		1:
			if Time.get_ticks_msec() - _t0 < 700:
				return false
			_si(is_equal_approx(Engine.time_scale, 0.3) and GuardiaTiempo.correcciones == 0, "2 un efecto de 0,7 s no se corrige")
			Engine.time_scale = 1.0
			_paso = 2
		2:
			# La situación del playtest: la escala se queda a 0,3 sin nadie que la devuelva.
			Engine.time_scale = 0.3
			_t0 = Time.get_ticks_msec()
			_paso = 3
		3:
			if Time.get_ticks_msec() - _t0 < 2600:
				return false
			_si(is_equal_approx(Engine.time_scale, 1.0), "3 la escala atascada a 0,3 vuelve a 1 (%.2f)" % Engine.time_scale)
			_si(GuardiaTiempo.correcciones == 1, "4 el guardián intervino una vez (%d)" % GuardiaTiempo.correcciones)
			_paso = 4          # el cierre espera unos fotogramas: que este paso no se repita
			_cerrar_prueba()
	return false
