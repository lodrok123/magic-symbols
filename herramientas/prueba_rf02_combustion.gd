extends SceneTree
## RF02 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): la combustión en cuatro papeles independientes.
##   «puede arder» = inflamable · «propaga» = propaga_llama · «se consume» = se_consume · «deja producto» = deja_producto
## Controles del plan: al quemar madera libre hay UNA transición (un consumo, un producto); la pieza de cruce conserva su solución (arde, no desaparece);
## la fogata no fabrica carbón por mucho que arda.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf02_combustion.gd

const FUEGO := preload("res://nucleo/fire_rune.tres")

var _fallos: int = 0
var _fx: Vfx3D = null
var _fila: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Una pieza en la columna `col` de una fila propia (las filas están lejos: no hay contagio entre casos).
func _pieza(tipo: String, col: int, retoques: Array = []) -> Reactivo3D:
	var r := Reactivo3D.new()
	var p := PackedStringArray()
	for t in retoques:
		p.append(String(t))
	r.papeles = p
	var c := Vector2i(col, _fila * 12)
	r.preparar(tipo, c, "", _fx, null)
	r.position = Vector3(c.x * Terreno3D.casilla, 0.0, c.y * Terreno3D.casilla)
	root.add_child(r)
	return r


func _cuenta(r: Reactivo3D) -> Dictionary:
	var n := {"consumido": 0, "chamuscado": 0, "productos": 0}
	r.consumido.connect(func(_c): n["consumido"] += 1)
	r.chamuscado.connect(func(_c): n["chamuscado"] += 1)
	r.tree_exiting.connect(func(): n["productos"] = r.productos_dados)       # la pieza consumida se libera: se apunta lo que dio al salir del árbol
	return n


## ¿Se ha consumido? (consumida y aún deshaciéndose, o ya liberada)
func _ida(r: Variant) -> bool:
	return not is_instance_valid(r) or r.estado == Reactivo3D.EstadoObj.CONSUMIDO


## Productos que ha dado, siga viva o no.
func _prod(r: Variant, n: Dictionary) -> int:
	return r.productos_dados if is_instance_valid(r) else int(n["productos"])


func _arde(r: Variant) -> bool:
	return is_instance_valid(r) and r.estado == Reactivo3D.EstadoObj.ARDIENDO


## Deja pasar fotogramas hasta que `fin` sea cierto (o `tope` s de juego a 30 fps). Devuelve los segundos pasados.
func _hasta(fin: Callable, tope: float = 20.0) -> float:
	var n := 0
	while n < int(tope * 30.0) and not fin.call():
		await process_frame
		n += 1
	return n / 30.0


func _segundos(s: float) -> void:
	for i in range(int(s * 30.0)):
		await process_frame


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)

	# A · madera libre: una sola transición.
	var a := _pieza("tronco", 0)
	var na := _cuenta(a)
	_ok("A el tronco de serie puede arder, propaga, se consume y deja producto",
		a.tiene_papel(Reactivo3D.P_INFLAMABLE) and a.tiene_papel(Reactivo3D.P_PROPAGA_LLAMA) and a.tiene_papel(Reactivo3D.P_SE_CONSUME) and a.tiene_papel(Reactivo3D.P_DEJA_PRODUCTO))
	a.on_spell_hit(FUEGO)
	_ok("A el fuego lo prende", _arde(a))
	var ta: float = await _hasta(func(): return _ida(a))
	var reacciona_a := is_instance_valid(a) and a.spell_reacts(FUEGO)
	await _segundos(3.0)
	_ok("A se consume UNA vez y da producto UNA vez", na["consumido"] == 1 and na["chamuscado"] == 0 and _prod(a, na) == 1, "%.1f s · consumido %d · productos %d" % [ta, na["consumido"], _prod(a, na)])
	_ok("A consumido, ya no reacciona al fuego", not reacciona_a)

	# B · pieza de cruce: arde y se queda.
	_fila += 1
	var b := _pieza("tronco", 0, ["-se_consume"])
	var nb := _cuenta(b)
	var capa := b.collision_layer
	b.on_spell_hit(FUEGO)
	_ok("B el tronco de cruce (-se_consume) también prende", _arde(b))
	var tb: float = await _hasta(func(): return not _arde(b))
	await _segundos(2.0)
	_ok("B acaba de arder y sigue en pie: no se consume ni libera la casilla", b.estado == Reactivo3D.EstadoObj.SANO and nb["consumido"] == 0 and nb["chamuscado"] == 1 and b.collision_layer == capa and capa != 0,
		"%.1f s · consumido %d · chamuscado %d" % [tb, nb["consumido"], nb["chamuscado"]])
	_ok("B no deja producto (no hubo consumo)", b.productos_dados == 0)
	_ok("B chamuscado ya no es combustible: el fuego no lo vuelve a prender", b.agotado and not b.tiene_papel(Reactivo3D.P_INFLAMABLE) and not b.spell_reacts(FUEGO))
	b.on_spell_hit(FUEGO)
	await _segundos(1.0)
	_ok("B un segundo impacto no hace nada", not _arde(b) and nb["chamuscado"] == 1)

	# C · propagar no depende de consumirse.
	_fila += 1
	var c1 := _pieza("tronco", 0, ["-se_consume"])
	var c2 := _pieza("seto", 1)
	c1.on_spell_hit(FUEGO)
	await _hasta(func(): return _arde(c2) or not _arde(c1))
	_ok("C el tronco que no se consume sí pasa la llama al seto vecino", _arde(c2) or _ida(c2))

	# D · consumirse no depende de propagar.
	_fila += 1
	var d1 := _pieza("tronco", 0, ["-propaga_llama"])
	var nd := _cuenta(d1)
	var d2 := _pieza("seto", 1)
	d1.on_spell_hit(FUEGO)
	await _hasta(func(): return _ida(d1))
	await _segundos(3.0)
	_ok("D el tronco que no propaga se consume y deja producto, y el seto vecino queda sano", _ida(d1) and _prod(d1, nd) == 1 and is_instance_valid(d2) and d2.estado == Reactivo3D.EstadoObj.SANO)

	# E · dejar producto no depende de consumirse.
	_fila += 1
	var e := _pieza("tronco", 0, ["-deja_producto"])
	var ne := _cuenta(e)
	e.on_spell_hit(FUEGO)
	await _hasta(func(): return _ida(e))
	await _segundos(3.0)
	_ok("E el tronco sin producto se consume y no suelta nada", _ida(e) and ne["consumido"] == 1 and _prod(e, ne) == 0)
	var tela := _pieza("telarana", 3)
	_ok("E la telaraña se consume pero no deja producto de serie", tela.tiene_papel(Reactivo3D.P_SE_CONSUME) and not tela.tiene_papel(Reactivo3D.P_DEJA_PRODUCTO))

	# F · la fogata no fabrica nada.
	_fila += 1
	var f := _pieza("fogata", 0)
	var nf := _cuenta(f)
	if not f.is_lit:
		f.on_spell_hit(FUEGO)
	_ok("F la fogata se enciende", f.is_lit)
	await _segundos(12.0)
	for i in range(5):
		f.on_spell_hit(FUEGO)
		await _segundos(0.5)
	_ok("F tras 14 s encendida y cinco impactos más: sigue encendida, sin consumo y sin producto", f.is_lit and f.estado != Reactivo3D.EstadoObj.CONSUMIDO and nf["consumido"] == 0 and f.productos_dados == 0)
	_ok("F la fogata no tiene papeles de consumo ni de producto", not f.tiene_papel(Reactivo3D.P_SE_CONSUME) and not f.tiene_papel(Reactivo3D.P_DEJA_PRODUCTO))

	# G · mapas de antes: lo que gana +inflamable se sigue consumiendo salvo que diga lo contrario.
	_fila += 1
	var g1 := _pieza("puente", 0, ["+inflamable"])
	var g2 := _pieza("puente", 4, ["+inflamable", "-se_consume"])
	_ok("G +inflamable en un tipo que no arde de serie trae se_consume (como antes)", g1.tiene_papel(Reactivo3D.P_SE_CONSUME) and not g1.tiene_papel(Reactivo3D.P_DEJA_PRODUCTO))
	_ok("G y con -se_consume no lo trae", g2.tiene_papel(Reactivo3D.P_INFLAMABLE) and not g2.tiene_papel(Reactivo3D.P_SE_CONSUME))

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
