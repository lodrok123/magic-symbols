extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · CAPTURAS de PtFuegoBosque2 (láminas de fuego del bosque, puzles 9-12): por cada pieza nueva, foto antes y después de activarla.
##   · el molino con resina (antes / resina fundida y girando), el molino de vapor (frío / hirviendo), la pista de sombras (brasero apagado / encendido)
##     y el puente de barro (crudo / moldeado / cocido). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_fuego_bosque2.gd -- [res://docs/capturas/<carpeta>]

var DIR: String = "res://docs/capturas/fuego_bosque_2026-12-08"
var _centro: Vector3 = Vector3.ZERO
var _n: int = 0


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaPtFuegoBosque2.tscn", true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var molinos: Array = maqueta.find_children("*", "Molino3D", true, false)
	var sombras: Array = maqueta.find_children("*", "SombraPista3D", true, false)
	var barros: Array = maqueta.find_children("*", "PuenteBarro3D", true, false)
	_ok("hay dos molinos (resina y vapor)", molinos.size() == 2, str(molinos.size()))
	_ok("hay una pista de sombras", sombras.size() == 1, str(sombras.size()))
	_ok("hay un puente de barro", barros.size() == 1, str(barros.size()))
	for m in molinos:
		var mo: Molino3D = m
		await _mirar(mo.global_position)
		if mo.atasco:
			await _foto("9_resina_antes")
			mo.call("_calor")
			await avanzar_s(4.0)
			_ok("9: la resina se funde y el molino gira", not mo.atasco and mo.activo)
			await _foto("9_resina_despues")
		elif mo.vapor:
			await _foto("10_vapor_frio")
			mo.call("_calor")
			await avanzar_s(2.0)
			_ok("10: el cuenco hierve y el molino gira", mo.activo)
			await _foto("10_vapor_hierve")
	for s in sombras:
		var sp: SombraPista3D = s
		await _mirar(sp.global_position + Vector3(0.0, 0.0, -Terreno3D.casilla * 2.5))
		await _foto("11_sombras_apagado")
		if sp.brasero != null and sp.brasero.has_method("encender_llama"):
			sp.brasero.call("encender_llama")
		await avanzar_s(1.5)
		await _foto("11_sombras_encendido")
		# 8/12 (molde de sombras): se empujan las tres figuras a su hueco, en el orden de la plantilla (reflejada si la flecha va al oeste).
		var o: String = "o" if sp.dir == "e" else "e"
		var e: String = "e" if sp.dir == "e" else "o"
		var plan: Array = [[0, "n"], [0, o], [0, o], [0, o], [0, o], [2, e], [2, e], [2, "n"], [1, e], [1, e], [1, "n"]]
		var dirs: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
		for paso in plan:
			var b: BloqueEmpujable3D = sp.get("_estatuas")[int(paso[0])] as BloqueEmpujable3D
			if b == null:
				break
			b.empujar(dirs[String(paso[1])], true)
			for _i in range(200):
				await avanzar(2)
				if not b.moviendo:
					break
			if int(paso[0]) == 2 and String(paso[1]) == "n":
				await _foto("11_sombras_dos_en_su_sitio")
		await avanzar_s(2.5)
		_ok("11: con las tres figuras en el molde sale la flecha y el cofre", sp.resuelto)
		await _foto("11_sombras_resuelto")
	for b in barros:
		var pb: PuenteBarro3D = b
		await _mirar(pb.global_position)
		await _foto("12_barro_crudo")
		pb.call("_empezar", PuenteBarro3D.EstadoBarro.MOLDEADO, PuenteBarro3D.T_MOLDEAR)
		await avanzar_s(1.0)
		await _foto("12_barro_moldeado")
		pb.call("_empezar", PuenteBarro3D.EstadoBarro.COCIDO, PuenteBarro3D.T_COCER)
		await avanzar_s(2.0)
		_ok("12: el barro cocido queda tendido", pb.tendido)
		await _foto("12_barro_cocido")


func _mirar(p: Vector3) -> void:
	_centro = p
	colocar_jugador(Terreno3D.celda_de(p) + Vector2i(0, 3))
	await avanzar_s(1.5)


func _foto(nombre: String) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.near = cj.near
	amplia.far = cj.far
	amplia.fov = cj.fov
	amplia.size = cj.size
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	var adelante: Vector3 = -cj.global_basis.z
	var ancho: float = Terreno3D.casilla * 8.0
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		amplia.size = ancho * 9.0 / 16.0
		amplia.global_position = _centro - adelante * 40.0
	else:
		var tv: float = tan(deg_to_rad(cj.fov) * 0.5)
		amplia.global_position = _centro - adelante * (ancho * 0.5 / (tv * 16.0 / 9.0))
	amplia.current = true
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	amplia.queue_free()
	cj.current = true
	_n += 1
	img.save_png(ProjectSettings.globalize_path("%s/%02d_%s.png" % [DIR, _n, nombre]))
	print("foto %02d: %s" % [_n, nombre])
