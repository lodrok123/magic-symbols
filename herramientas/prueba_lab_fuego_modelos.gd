extends SceneTree
## Prueba del enchufe de los modelos del laboratorio de fuego (cuerda, contador, seto mojado). Los estados se leen del árbol de nodos.
var fallos: int = 0
func ok(c: bool, m: String) -> void:
	print(("OK    " if c else "FALLO ") + m)
	if not c: fallos += 1
func _init() -> void:
	await process_frame
	var cu := Cuerda3D.new()
	root.add_child(cu)
	await process_frame
	# 27/12/2026: cuerdas rehechas el 17/12: la cuerda tensa y el cabo van dentro de `fibras` y la brasa la lleva `CombustionObjeto3D` (ya no una capa `material_overlay`).
	ok(cu.get_node_or_null("poste") is PiezaFuego3D and cu.get_node_or_null("fibras/cuerda") is PiezaFuego3D and cu.get_node_or_null("fibras/cabo") is PiezaFuego3D, "la cuerda usa los 3 modelos")
	ok(cu.get_node("cuerda_caida") is Node3D and not (cu.get_node("cuerda_caida") as Node3D).visible, "el cabo caído existe y está oculto")
	cu.arder()
	var comb: CombustionObjeto3D = cu._combustion as CombustionObjeto3D
	ok(comb != null and comb.ardiendo and not comb.materiales.is_empty(), "ardiendo: la combustión de la cuerda está prendida")
	cu._apagar()
	ok(comb != null and not comb.ardiendo and comb.calor == 0.0, "apagada: la combustión queda apagada")
	cu.arder()
	cu._romper()
	ok(cu.estado == Cuerda3D.EstadoCuerda.ROTA and not (cu.get_node("fibras/cuerda") as Node3D).visible and not (cu.get_node("fibras/cabo") as Node3D).visible and (cu.get_node("cuerda_caida") as Node3D).visible, "rota: se ocultan tensa y cabo y sale el cabo caído")
	var c2 := Cuerda3D.new(); PiezaFuego3D.usar_modelos = false
	root.add_child(c2); await process_frame
	ok(not (c2.get_node("poste") is PiezaFuego3D), "sin modelos: primitivas")
	c2.arder(); c2._romper()
	ok(c2.rota_ya, "sin modelos la cuerda sigue rompiéndose")
	PiezaFuego3D.usar_modelos = true
	var a := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); a.add_child(m); root.add_child(a)
	PiezaFuego3D.mojado(a, true)
	ok(m.material_overlay != null, "mojado pone capa")
	PiezaFuego3D.mojado(a, false)
	ok(m.material_overlay == null, "mojado la quita")
	var ls: Array = []
	for i in 4:
		var d := Node.new(); d.set_script(null); ls.append(d)
	var ct := ContadorReactivos3D.new()
	ct.preparar([], 0, Vector2i(-1, -1))
	ok(ct._placa == null, "sin casilla no hay placa (pruebas)")
	var luces: Array = []
	for i in 4:
		var q := Node.new(); q.set_script(load("res://herramientas/_luz.gd")); luces.append(q)
	var c3 := ContadorReactivos3D.new()
	c3.preparar(luces, 0, Vector2i(2, 2))
	c3.modelo = "placa"      # 27/12/2026: desde el 24/11 (Pablo: «sí, en todos») el contador por defecto es el tótem; la placa de gemas que se mide aquí se pide con `modelo=placa`
	root.add_child(c3); await process_frame
	ok(c3._placa != null, "con casilla sale la placa")
	var gemas := func() -> int:
		var n := 0
		for i in 4:
			var g := c3._placa.get_node_or_null("gema_%d" % i) as Node3D
			if g != null and g.visible: n += 1
		return n
	ok(gemas.call() == 0, "0 encendidas = 0 gemas")
	luces[0].is_lit = true; luces[1].is_lit = true
	await process_frame
	ok(gemas.call() == 2 and c3.encendidos == 2, "2 encendidas = 2 gemas")
	print("FALLOS: ", fallos)
	quit()
