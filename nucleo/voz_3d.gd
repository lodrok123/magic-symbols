extends AudioStreamPlayer3D
## Reproductor 3D de `Sfx`, `Sfx3D` y `Caminar3D` (22/12/2026, revisión de SFX en partida; Pablo: «Aplícalo»).
##
## Godot sube un sonido 3D al acercarse (`unit_size / distancia`) hasta `max_db`, que por defecto es +3 dB. Sin tocarlo, todo lo que suena en la jugadora salía a
## +3 dB, pidiera −24 o +19 el catálogo. Aquí el techo sigue siempre al `volume_db`: de cerca suena el dB del catálogo más REFUERZO, igual para todos, y el
## equilibrio entre sonidos es el del catálogo. Se mira cada fotograma porque los bucles cambian de volumen mientras suenan (latido, molino, fundidos).

static var REFUERZO: float = 6.0          ## dB que gana de cerca sobre el catálogo, el mismo para todos. Subirlo sube todo el mundo sin cambiar el equilibrio


func _enter_tree() -> void:
	# El filtro de distancia de Godot apaga los agudos según el volumen final, no según la distancia: un sonido flojo sonaría apagado hasta en la mano. 20500 Hz = sin filtro
	# (lo que queda tras una pared ya lo apaga el bus «Ocluido»).
	attenuation_filter_cutoff_hz = 20500.0
	max_db = volume_db + REFUERZO


func _process(_delta: float) -> void:
	var techo: float = volume_db + REFUERZO
	if max_db != techo:
		max_db = techo
