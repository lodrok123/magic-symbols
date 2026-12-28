extends "res://herramientas/prueba_pt_cebo.gd"
## 28/12/2026 · PtCebo: la solución vale pille donde pille al goblin en su patrulla. Primero lo deja patrullar y apunta hasta dónde llega de verdad por cada lado; luego lo
## retiene en cada extremo hasta que el vigía lo lanza, y hace la jugada tardando poco o mucho en lanzar. Si sale de demasiado lejos se rinde antes de llegar al fuego (pasaba con 7 casillas hasta el fuego; ahora son 6).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_cebo_patrulla.gd

const PATRULLA_S: float = 16.0
const ESPERAS: Array = [0.3, 1.0, 1.5]


func _escenario() -> void:
	if not await _montar():
		return
	br = z.pieza("cebo_br").nodo as Reactivo3D
	rj = z.pieza("cebo_rj").nodo
	Combate3D.DIST_DORMIR = 1000.0             # sin ventana no hay cámara que lo despierte: a más de 16 u dormiría y no patrullaría
	colocar_jugador(Vector2i(10, 3))
	var oeste: float = 99.0
	var este: float = 0.0
	var t: float = reloj.t
	while reloj.t - t < PATRULLA_S:
		await process_frame
		oeste = minf(oeste, _x(_gob()))
		este = maxf(este, _x(_gob()))
	_ok("1 patrulla a los dos lados de su casilla", oeste < 17.0 and este > 18.0, "de x=%.2f a x=%.2f" % [oeste, este])
	for x in _salidas(oeste, este):
		for espera in ESPERAS:
			await _alt(KEY_F6)
			_retener(_gob(), x)
			await _jugada("2 sale de x=%.2f y ella tarda %.1f s en lanzar" % [x, espera], 0, espera)


func _salidas(oeste: float, este: float) -> Array:
	return [oeste, este]

## Lo tiene clavado en `x` (casillas) hasta que el vigía lo lanza a por ella.
func _retener(g: Combate3D, x: float) -> void:
	while is_instance_valid(g) and g.objetivo == null:
		g.position.x = x * Terreno3D.casilla
		await process_frame
