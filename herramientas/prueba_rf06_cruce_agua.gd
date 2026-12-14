extends SceneTree
## RF06 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): entrar, estar, flotar y salir del agua, separados de la salpicadura.
## Controles del plan: una entrada y una salida por cruce; flotar diez segundos no repite la entrada; quitar las salpicaduras no altera la masa.
##   godot --headless --path . --script res://herramientas/prueba_rf06_cruce_agua.gd

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _suelo_plano(raiz: Node, ancho: float, y: float) -> void:
	var cuerpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(ancho, 1.0, ancho)
	col.shape = f
	cuerpo.add_child(col)
	raiz.add_child(cuerpo)
	cuerpo.global_position = Vector3(ancho * 0.5, y - 0.5, ancho * 0.5)


## Un hoyo de 4 × 4 con 0,6 u de agua y un tronco que cae, flota 10 s, se saca y se vuelve a soltar. Devuelve lo medido.
func _recorrido(con_salpicadura: bool) -> Dictionary:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var a := AguaSim3D.new()
	a.configurar(4, 4, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for y in range(4):
		for x in range(4):
			a.llenar_casilla(Vector2i(x, y), 0.6)
	_suelo_plano(raiz, 9.2, 0.0)
	var masa0: float = a.volumen_total()
	var f := Flotador3D.new()
	f.agua = a
	f.salpica = con_salpicadura
	raiz.add_child(f)
	f.global_position = Vector3(4.6, 1.8, 4.6)
	var senales: Array = []
	f.entro_agua.connect(func(): senales.append("entra"))
	f.salio_agua.connect(func(): senales.append("sale"))
	var antes_de_tocar: bool = f.en_agua
	for _i in range(60 * 10):
		await physics_frame
		a.paso(1.0 / 60.0)
	var r: Dictionary = {"antes": antes_de_tocar, "entradas_10s": f.entradas, "salidas_10s": f.salidas, "en_agua_10s": f.en_agua, "flota": f.flota()}
	# Fuera del agua: arriba y quieto.
	f.freeze = false
	f.linear_velocity = Vector3.ZERO
	f.gravity_scale = 0.0
	f.global_position = Vector3(4.6, 4.0, 4.6)
	for _i in range(60):
		await physics_frame
		f.linear_velocity = Vector3.ZERO
		f.global_position = Vector3(4.6, 4.0, 4.6)
		a.paso(1.0 / 60.0)
	r["salidas_fuera"] = f.salidas
	r["en_agua_fuera"] = f.en_agua
	# Otra vez dentro.
	f.gravity_scale = 1.0
	for _i in range(60 * 4):
		await physics_frame
		a.paso(1.0 / 60.0)
	r["entradas_final"] = f.entradas
	r["salidas_final"] = f.salidas
	r["senales"] = senales
	r["masa"] = a.volumen_total() - masa0
	raiz.queue_free()
	await process_frame
	return r


func _initialize() -> void:
	await process_frame
	var con: Dictionary = await _recorrido(true)
	var sin: Dictionary = await _recorrido(false)
	print("con salpicadura: ", con)
	print("sin salpicadura: ", sin)
	_ok("1 antes de tocar el agua no está en el agua", not bool(con["antes"]))
	_ok("2 flotar diez segundos es UNA entrada y ninguna salida", int(con["entradas_10s"]) == 1 and int(con["salidas_10s"]) == 0 and bool(con["en_agua_10s"]) and bool(con["flota"]),
		"entradas %d · salidas %d" % [con["entradas_10s"], con["salidas_10s"]])
	_ok("3 al sacarlo, UNA salida", int(con["salidas_fuera"]) == 1 and not bool(con["en_agua_fuera"]), "salidas %d" % con["salidas_fuera"])
	_ok("4 al volver a caer, la segunda entrada y nada más", int(con["entradas_final"]) == 2 and int(con["salidas_final"]) == 1 and con["senales"] == ["entra", "sale", "entra"], str(con["senales"]))
	_ok("5 sin salpicaduras, los mismos cruces", sin["senales"] == con["senales"] and int(sin["entradas_final"]) == int(con["entradas_final"]) and int(sin["salidas_final"]) == int(con["salidas_final"]), str(sin["senales"]))
	_ok("6 y la misma agua: la presentación no cambia la masa", is_equal_approx(float(sin["masa"]), float(con["masa"])), "con %.5f · sin %.5f" % [con["masa"], sin["masa"]])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
