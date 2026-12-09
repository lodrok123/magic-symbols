extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · PRUEBA de los PESOS COLGANDO (objetos/peso_colgante_3d.gd) en PtRevisionPeso. Por sala:
##   · cesta: vacía no tira; con la roca mediana (2) aún no; con la pequeña (3 = pide) baja, tira y la reja sube y se abre; sin rocas vuelve a subir y cierra.
##   · cubo: la pila lo llena, baja y abre; gotea y, vacío, sube y la reja se cierra.
##   · contrapeso: la placa lo suelta, cae y abre. Otra vez montado: quemar la retención también lo suelta.
##   · balanza: con la roca en el otro platillo, el de aquí está arriba; con la roca en medio, nivelada; con la roca aquí, baja y abre.
## Las rocas se mueven a mano (se coloca su nodo): lo que se prueba es el peso colgado, no el empuje. Con ventana, además fotos y hoja.
##   godot [--headless] --path . --script res://herramientas/prueba_pesos_colgantes.gd [-- res://docs/capturas/<carpeta>]

const MINI: Vector2i = Vector2i(800, 450)

var _z: Puzle3D = null
var _fotos: Array = []
var _oblicuas: int = 0
var DIR: String = ""
var _con_fotos: bool = false


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_con_fotos = DisplayServer.get_name() != "headless" and args.size() > 0
	if args.size() > 0:
		DIR = args[0]
	if _con_fotos:
		root.get_window().size = Vector2i(1600, 900)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	await cargar("res://escenas/PruebaPtRevisionPeso.tscn", true)
	if maqueta == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("el nivel tiene Puzle3D", _z != null)
	if _z == null:
		return
	lanzador.tinta = null
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var cols: Dictionary = {}
	for n in maqueta.find_children("*", "Area3D", true, false):
		if n is PesoColgante3D:
			cols[String(n.name).get_slice("_", 1)] = n
	_ok("hay cesta, cubo, contrapeso y balanza", cols.has("cs") and cols.has("cb") and cols.has("cp") and cols.has("bz"), str(cols.keys()))
	if cols.has("cs"): await _cesta(cols["cs"])
	if cols.has("cb"): await _cubo(cols["cb"])
	if cols.has("cp"): await _contrapeso(cols["cp"])
	if cols.has("bz"): await _balanza(cols["bz"])
	_hoja()


func _pre(c: PesoColgante3D) -> String:
	return String(c.name).get_slice("_", 0)


func _reja(c: PesoColgante3D) -> Node3D:
	return _z.nodo("%s_rj" % _pre(c)) as Node3D


func _roca(c: PesoColgante3D, id: String) -> Node3D:
	return _z.nodo("%s_%s" % [_pre(c), id]) as Node3D


func _a_casilla(n: Node3D, celda: Vector2i) -> void:
	n.global_position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _reja_sube(rj: Node3D) -> float:
	var losa: Node3D = rj.get("_losa") as Node3D
	return losa.position.y - float(rj.get("_y0")) if losa != null else 0.0


func _cesta(c: PesoColgante3D) -> void:
	var rj: Node3D = _reja(c)
	_mirar(c)
	await avanzar_s(1.0)
	await _foto(c, "cesta vacía: arriba")
	await _foto(c, "cesta vacía: arriba (de lado)", true)
	_ok("cesta: vacía no tira y la reja está cerrada", not c.tirando and not bool(rj.get("abierta")) and c.bajada < 0.05, "bajada %.2f" % c.bajada)
	_ok("cesta: la reja está colgada del peso", bool(rj.get("colgada")))
	var r1: Node3D = _roca(c, "r1")
	var r2: Node3D = _roca(c, "r2")
	var lejos1: Vector2i = Terreno3D.celda_de(r1.global_position)
	var lejos2: Vector2i = Terreno3D.celda_de(r2.global_position)
	_a_casilla(r1, c.celda)
	await avanzar_s(1.5)
	_ok("cesta: con 2 de 3 no baja", not c.tirando and c.bajada < 0.05, "carga %.0f bajada %.2f" % [c.carga, c.bajada])
	_a_casilla(r2, c.celda)
	await avanzar_s(0.35)
	await _foto(c, "cesta: bajando con 3")
	# 8/12 · física de los conjuntos: a mitad de camino la hoja ha subido lo que corre la cuerda del torno (carrera 0,40 m -> 1,50 m), no «a ojo»
	var corrida: float = c.sistema.posicion
	_ok("cesta: en marcha, la reja sube exactamente lo que corre la cuerda (relación %.2f)" % PesoColgante3D.RELACION_TORNO,
		corrida > 0.01 and corrida < PesoColgante3D.CARRERA_CARGA - 0.01 and absf(_reja_sube(rj) - corrida * PesoColgante3D.RELACION_TORNO) < 0.02,
		"carga bajó %.3f, reja subió %.3f (esperado %.3f)" % [corrida, _reja_sube(rj), corrida * PesoColgante3D.RELACION_TORNO])
	await avanzar_s(1.5)
	await _foto(c, "cesta: abajo, la reja arriba")
	await _foto(c, "cesta: abajo, la reja arriba (de lado)", true)
	_ok("cesta: con 3 baja y tira", c.tirando and c.bajada > 0.97, "carga %.0f bajada %.2f" % [c.carga, c.bajada])
	_ok("cesta: la reja se abre y sube", bool(rj.get("abierta")) and _reja_sube(rj) > PesoColgante3D.SUBE_REJA * 0.95, "%.2f u" % _reja_sube(rj))
	_ok("cesta: la plataforma ha bajado su carrera de %.2f m" % PesoColgante3D.CARRERA_CARGA, absf((PesoColgante3D.H_ARRIBA - c.get("_plataforma").position.y) - PesoColgante3D.CARRERA_CARGA) < 0.01,
		"bajó %.3f" % (PesoColgante3D.H_ARRIBA - c.get("_plataforma").position.y))
	_ok("cesta: las rocas bajan con la plataforma", absf(r1.global_position.y - (Terreno3D.y_pies(c.celda) + PesoColgante3D.H_ABAJO)) < 0.35, "%.2f" % (r1.global_position.y - Terreno3D.y_pies(c.celda)))
	_cuerdas_tensas(c, "cesta")
	_a_casilla(r1, lejos1)
	_a_casilla(r2, lejos2)
	await avanzar_s(2.0)
	_ok("cesta: sin rocas sube y la reja se cierra", not c.tirando and c.bajada < 0.05 and not bool(rj.get("abierta")), "bajada %.2f" % c.bajada)


func _cubo(c: PesoColgante3D) -> void:
	var rj: Node3D = _reja(c)
	var pila: Node = _z.nodo("%s_pila" % _pre(c))
	_mirar(c)
	await avanzar_s(1.0)
	_ok("cubo: vacío, arriba y cerrado", not c.tirando and not bool(rj.get("abierta")))
	pila.call("pulsar")
	await avanzar_s(0.9)
	await _foto(c, "cubo: se llena")
	_ok("cubo: se está llenando", c.nivel_agua > 0.2 and c.nivel_agua < 0.9, "%.2f" % c.nivel_agua)
	await avanzar_s(2.2)
	await _foto(c, "cubo: lleno, abajo; la reja arriba")
	await _foto(c, "cubo: lleno, abajo (de lado)", true)
	_ok("cubo: lleno pesa 3, baja y abre", c.tirando and bool(rj.get("abierta")), "agua %.2f carga %.1f bajada %.2f" % [c.nivel_agua, c.carga, c.bajada])
	await avanzar_s(4.0)
	await _foto(c, "cubo: gotea y vuelve a subir")
	await avanzar_s(4.5)
	_ok("cubo: al gotear se vacía, sube y la reja se cierra", not c.tirando and not bool(rj.get("abierta")) and c.nivel_agua < 0.6, "agua %.2f bajada %.2f" % [c.nivel_agua, c.bajada])


func _contrapeso(c: PesoColgante3D) -> void:
	var rj: Node3D = _reja(c)
	_mirar(c)
	await avanzar_s(1.0)
	await _foto(c, "contrapeso: sujeto en alto")
	await _foto(c, "contrapeso: sujeto en alto (de lado)", true)
	_ok("contrapeso: sujeto, cerrado", not c.tirando and not bool(rj.get("abierta")))
	_ok("contrapeso: tiene la cuerda por el aire hasta la placa", c.get("_fuentes").size() == 1)
	var placa: Node = _z.nodo("%s_placa" % _pre(c))
	# la placa se pisa: la regla `cuando=placa.pulsado hace=cp.soltar`
	if placa.has_signal("pulsado"):
		placa.emit_signal("pulsado", null)
	await avanzar_s(0.25)
	await _foto(c, "contrapeso: cae")
	await avanzar_s(1.2)
	await _foto(c, "contrapeso: abajo; la reja arriba")
	await _foto(c, "contrapeso: abajo (de lado)", true)
	_ok("contrapeso: la placa lo suelta, cae y abre", c.suelto and c.tirando and bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
	# 8/12 · cuerda continua 1:1: lo que baja la piedra es lo que sube la reja (antes bajaba 1,59 m y la reja subía 1,50 m)
	var cae: float = PesoColgante3D.Y_CONTRAPESO_ARRIBA - (c.get("_piedra") as Node3D).position.y
	_ok("contrapeso: la piedra baja exactamente lo que sube la reja", absf(cae - _reja_sube(rj)) < 0.01 and absf(cae - PesoColgante3D.SUBE_REJA) < 0.01,
		"piedra bajó %.3f, reja subió %.3f" % [cae, _reja_sube(rj)])
	# fuego: otro contrapeso igual, montado aparte
	var otro := PesoColgante3D.new()
	otro.name = "cpfuego"
	otro.preparar(c.celda + Vector2i(-3, 0), {"tipo": "contrapeso", "lado": "n"})
	maqueta.add_child(otro)
	await avanzar(2)
	_ok("contrapeso: su retención puede arder", otro.can_burn())
	otro.ignite()
	await avanzar_s(0.5)
	_ok("contrapeso: mientras arde aún lo sujeta", not otro.suelto)
	await avanzar_s(1.5)
	_ok("contrapeso: quemada la retención, cae", otro.suelto and otro.bajada > 0.97, "bajada %.2f" % otro.bajada)
	otro.queue_free()


func _balanza(c: PesoColgante3D) -> void:
	var rj: Node3D = _reja(c)
	var r1: Node3D = _roca(c, "r1")
	_mirar(c)
	await avanzar_s(1.5)
	await _foto(c, "balanza: la roca en el otro platillo")
	_ok("balanza: con la roca en el otro, este arriba", c.bajada < 0.05 and not bool(rj.get("abierta")), "bajada %.2f (%.0f / %.0f)" % [c.bajada, c.carga, c.carga_otra])
	_a_casilla(r1, Vector2i((c.celda.x + c.otra.x) / 2, c.celda.y))
	await avanzar_s(1.5)
	await _foto(c, "balanza: sin peso en ningún platillo")
	# 8/12 · CAMBIO A PROPÓSITO: antes «nivelada» (media carrera, reja a medio subir) porque la reja iba atada a la cuerda sin pesar. Ahora el torno de la
	# reja va en el eje y su peso cuenta: con los platillos vacíos o iguales gana el contrapeso de la reja y el de aquí queda arriba.
	_ok("balanza: sin peso en ninguno, la reja pesa y el de aquí queda arriba", c.bajada < 0.05 and not bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
	_a_casilla(r1, c.celda)
	await avanzar_s(1.8)
	await _foto(c, "balanza: la roca aquí; baja y la reja sube")
	await _foto(c, "balanza: la roca aquí (de lado)", true)
	_ok("balanza: con la roca aquí baja y abre", c.tirando and bool(rj.get("abierta")), "bajada %.2f" % c.bajada)
	# la cuerda de los dos platillos es la misma: lo que baja uno lo sube el otro, y la reja sube lo que corre el torno
	var pa: float = PesoColgante3D.H_ARRIBA - (c.get("_plataforma") as Node3D).position.y
	var pb: float = (c.get("_plataforma_b") as Node3D).position.y - PesoColgante3D.H_ABAJO
	_ok("balanza: lo que baja un platillo lo sube el otro", absf(pa - pb) < 0.01 and pa > PesoColgante3D.CARRERA_CARGA - 0.02, "baja %.3f, sube %.3f" % [pa, pb])
	_ok("balanza: la reja sube lo que corre el torno, sin ramal de más", absf(_reja_sube(rj) - pa * PesoColgante3D.RELACION_TORNO) < 0.02, "reja %.3f esperado %.3f" % [_reja_sube(rj), pa * PesoColgante3D.RELACION_TORNO])
	_cuerdas_tensas(c, "balanza")


## Ninguna cuerda atraviesa el suelo y todas tienen largo.
func _cuerdas_tensas(c: PesoColgante3D, n: String) -> void:
	var malas: int = 0
	var cs: Array = c.cuerdas_globales()
	for l in cs:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var y0: float = Terreno3D.y_pies(Terreno3D.celda_de(a))
		if minf(a.y, b.y) < y0 - 0.02 or a.distance_to(b) < 0.02:
			malas += 1
	_ok("%s: %d cuerdas, ninguna bajo el suelo" % [n, cs.size()], malas == 0 and cs.size() >= 3, "%d mal" % malas)


func _mirar(c: PesoColgante3D) -> void:
	colocar_jugador(c.celda + Vector2i(0, 3))


func _foto(c: PesoColgante3D, rotulo: String, oblicua: bool = false) -> void:
	if not _con_fotos:
		return
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	if oblicua:
		# 8/12 · vista de revisión (no es la del juego, que es cenital): la mecánica vista de lado, para comprobar poleas, torno, cajón y cuerdas
		var obl := Camera3D.new()
		obl.fov = 38.0
		obl.near = cj.near
		obl.far = cj.far
		maqueta.add_child(obl)
		var rj_o: Node3D = _reja(c)
		var foco: Vector3 = (c.global_position + rj_o.global_position) * 0.5 + Vector3(0.0, 1.8, 0.0)
		obl.global_position = foco + Vector3(2.5, 5.0, 11.0)
		obl.look_at(foco)
		obl.current = true
		await avanzar(4)
		var img_o: Image = root.get_viewport().get_texture().get_image()
		obl.queue_free()
		cj.current = true
		var no: int = _oblicuas + 1
		_oblicuas = no
		img_o.save_png(ProjectSettings.globalize_path("%s/obl_%02d.png" % [DIR, no]))
		print("foto oblicua %02d: %s" % [no, rotulo])
		return
	var amplia := Camera3D.new()
	amplia.projection = cj.projection
	amplia.fov = cj.fov
	amplia.size = cj.size
	amplia.near = cj.near
	amplia.far = cj.far
	maqueta.add_child(amplia)
	amplia.global_transform = cj.global_transform
	var rj: Node3D = _reja(c)
	var centro: Vector3 = (c.global_position + rj.global_position) * 0.5 + Vector3(0.0, 1.0, 0.0)
	var adelante: Vector3 = -cj.global_basis.z
	var d: float = maxf(c.global_position.distance_to(rj.global_position) * 1.3 + 6.0, 9.0)
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		amplia.size = d
		amplia.global_position = centro - adelante * 40.0
	else:
		amplia.global_position = centro - adelante * (d * 0.5 / tan(deg_to_rad(cj.fov) * 0.5))
	amplia.current = true
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	amplia.queue_free()
	cj.current = true
	var n: int = _fotos.size() + 1
	img.save_png(ProjectSettings.globalize_path("%s/%02d.png" % [DIR, n]))
	_fotos.append([img, rotulo])
	print("foto %02d: %s" % [n, rotulo])


func _hoja() -> void:
	if _fotos.is_empty():
		return
	var cols: int = 3
	var filas: int = int(ceil(_fotos.size() / float(cols)))
	var hoja := Image.create(MINI.x * cols, MINI.y * filas, false, Image.FORMAT_RGB8)
	hoja.fill(Color(0.06, 0.06, 0.07))
	for i in range(_fotos.size()):
		var m: Image = (_fotos[i][0] as Image).duplicate()
		m.convert(Image.FORMAT_RGB8)
		m.resize(MINI.x, MINI.y, Image.INTERPOLATE_LANCZOS)
		hoja.blit_rect(m, Rect2i(Vector2i.ZERO, MINI), Vector2i((i % cols) * MINI.x, (i / cols) * MINI.y))
	hoja.save_jpg(ProjectSettings.globalize_path(DIR + "/hoja.jpg"), 0.85)
	print("hoja: ", ProjectSettings.globalize_path(DIR + "/hoja.jpg"))
