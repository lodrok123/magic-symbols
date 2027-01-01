extends RefCounted
## Teclado y ratón: traduce cada pulsación a una orden de la sala.

const Mundo = preload("mundo.gd")


static func atender(sala: Node3D, ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and sala.apuntando == "raton":
		sala.cursor = sala.vista.casilla_en(ev.position, sala.estado, sala.cursor)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
		sala.cancelar()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if not ev.pressed:
			if sala.apuntando == "raton":
				sala.cursor = sala.vista.casilla_en(ev.position, sala.estado, sala.cursor)
			sala.soltar("raton")
		elif not sala.panel.tabla_visible():
			sala.empezar("raton")
			if sala.apuntando == "raton":
				sala.cursor = sala.vista.casilla_en(ev.position, sala.estado, sala.cursor)
	elif ev is InputEventKey and not ev.echo:
		_tecla(sala, ev.keycode, ev.pressed)


static func _tecla(sala: Node3D, k: int, baja: bool) -> void:
	if not baja:
		if k == KEY_SPACE:
			sala.soltar("tecla")
		return
	if k >= KEY_F1 and k <= KEY_F4:
		sala.elegir_variante(["A", "B", "C", "D"][k - KEY_F1])
	elif k == KEY_TAB:
		sala.alternar_tabla()
	elif k == KEY_ESCAPE:
		sala.cancelar()
		sala.panel.ocultar_tabla()
	elif k == KEY_R:
		sala.reiniciar()
	elif k == KEY_SPACE and not sala.panel.tabla_visible():
		sala.empezar("tecla")
	elif sala.apuntando != "":
		var i: int = [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP].find(k)
		if i >= 0 and (sala.estado["alturas"] as Dictionary).has(sala.cursor + Mundo.DIRS[i]):
			sala.cursor += Mundo.DIRS[i]
		elif k == KEY_HOME:
			sala.cursor = sala.estado["jugadora"]
	elif k == KEY_Q or k == KEY_E:
		sala.mirada = posmod(sala.mirada + (1 if k == KEY_E else -1), 4)
	elif k >= KEY_1 and k <= KEY_3:
		sala.elemento = ["agua", "fuego", "tierra"][k - KEY_1]
	else:
		var d: int = [KEY_D, KEY_S, KEY_A, KEY_W].find(k)
		if d >= 0 and sala._andando <= 0.0 and not sala.panel.tabla_visible():
			sala.andar(Mundo.DIRS[d])
